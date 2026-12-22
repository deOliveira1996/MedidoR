#' @title calib
#' @description
#' Import calibration data
#' @importFrom readxl read_excel
#' @importFrom dplyr select mutate across
#' @import tidyverse
#' @param file Path to the input file.


calib <- function(file = "") {
  raw <- readxl::read_excel(file)

  if (!all(c("OBJ_P", "OBJ_L", "F_Alt") %in% names(raw))) {
    stop("Calibration file must contain columns OBJ_P, OBJ_L and F_Alt.")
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
