#' @title calib
#' @description
#' Import calibration data
#' @importFrom readxl read_excel
#' @importFrom dplyr select mutate across
#' @import tidyverse
#' @param file Path to the input file.


calib <- function(file = "") {
  raw <- readxl::read_excel(file)

  # Backward compatibility with legacy calibration spreadsheets, which stored
  # pixel length as `Pixel`, real length in centimetres as `ObjLength` and
  # flight altitude as `GPSAlt` (without the `OBJ_P`/`OBJ_L`/`F_Alt` names
  # written by the current Calib application).
  if (!all(c("OBJ_P", "OBJ_L", "F_Alt") %in% names(raw))) {
    legacy_cols <- c("Pixel", "ObjLength", "GPSAlt")
    if (all(legacy_cols %in% names(raw))) {
      raw <- raw |>
        dplyr::mutate(
          OBJ_P = as.numeric(Pixel),
          OBJ_L = as.numeric(ObjLength) / 100,
          F_Alt = as.numeric(GPSAlt)
        )
    } else {
      stop(
        "Calibration file must contain columns OBJ_P, OBJ_L and F_Alt ",
        "(or legacy Pixel, ObjLength and GPSAlt)."
      )
    }
  }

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
