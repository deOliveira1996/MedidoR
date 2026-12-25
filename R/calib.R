# Normalize calibration tables only, never measurement tables containing Pixel.
# The legacy real-object length is in centimetres; the current one is in metres.
# This function operates in memory and preserves unrelated metadata columns.
normalize_calibration_data <- function(data) {
  current <- c("OBJ_P", "OBJ_L", "F_Alt")
  legacy <- c("Pixel", "ObjLength", "GPSAlt")
  if (!is.data.frame(data) || anyDuplicated(names(data))) {
    stop("Calibration data must be a table with unique column names.")
  }
  is_current <- all(current %in% names(data))
  is_legacy <- all(legacy %in% names(data))
  if (!is_current && (!is_legacy || any(current %in% names(data)))) {
    stop("Calibration file must contain columns OBJ_P, OBJ_L and F_Alt ",
         "or the complete legacy schema Pixel, ObjLength and GPSAlt; ",
         "partial mixtures are not supported.")
  }

  required <- c("Date", if (is_current) current else legacy,
                "TO_Alt", "Laser_Alt")
  missing <- setdiff(required, names(data))
  if (length(missing)) {
    stop("Calibration file is missing required columns: ",
         paste(missing, collapse = ", "), ".")
  }
  for (column in setdiff(required, "Date")) {
    value <- data[[column]]
    if (is.numeric(value)) {
      number <- as.numeric(value)
    } else {
      text <- trimws(as.character(value))
      number <- suppressWarnings(as.numeric(text))
      if (any(!is.na(value) & nzchar(text) & is.na(number))) {
        stop("Calibration column ", column, " contains non-numeric values.")
      }
    }
    if (any(!is.na(number) & !is.finite(number))) {
      stop("Calibration column ", column, " contains non-finite values.")
    }
    data[[column]] <- number
  }
  if (!is_current) {
    data$OBJ_P <- data$Pixel
    data$OBJ_L <- data$ObjLength / 100
    data$F_Alt <- data$GPSAlt
  }
  # Complete current columns take precedence if both complete schemas exist.
  # Remove aliases so subsequent Calib saves cannot create mixed-schema rows.
  data <- data[, setdiff(names(data), legacy), drop = FALSE]
  data$C_Alt <- data$F_Alt + data$TO_Alt
  data
}

#' @title calib
#' @description
#' Import calibration data
#' @importFrom readxl read_excel
#' @importFrom dplyr select mutate across
#' @import tidyverse
#' @param file Path to the input file.
calib <- function(file = "") {
  raw <- normalize_calibration_data(readxl::read_excel(file))

  raw |>
    dplyr::select(Date, OBJ_P, OBJ_L,
                  F_Alt, TO_Alt, Laser_Alt) |>
    dplyr::mutate(
      Date = as.factor(Date),
      dplyr::across(c(OBJ_P, OBJ_L,
                      F_Alt, TO_Alt, Laser_Alt), as.numeric),
      C_Alt = F_Alt + TO_Alt,
      eGSD = round((OBJ_L)/OBJ_P, 4)
    )
}
