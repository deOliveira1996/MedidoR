#' @title update_measurements
#' @description
#' Update the data with calibration model estimates
#' @keywords internal
#' @importFrom writexl write_xlsx
#' @importFrom readxl read_xlsx
#' @importFrom dplyr mutate across

# Update measurements with model predictions
update_measurements <- function(main_path, secondary_path,
         model, calib_data,
         current_data = NULL) {
  if (file.exists(main_path)) {
    if (is.null(current_data)) {
      current_data <- readxl::read_xlsx(main_path)
      current_data_1 <- MedidoR:::dtfilter(current_data)
    }

    current_data_1$cGSD <- stats::predict(model, current_data_1)
    current_data_1$EstLength <- current_data_1$cGSD * current_data_1$Pixel

    fill_data <- current_data_1 |>
      dplyr::group_by(imid) |>
      dplyr::filter(Segments == "BL") |>
      dplyr::summarise(cGSD = dplyr::first(cGSD),
                       EstLength = dplyr::first(EstLength))

    current_data <- current_data |>
      dplyr::select(-cGSD, -EstLength) |>
      dplyr::left_join(fill_data, by = "imid")

    # CORREÇÃO: ObjLength removido da seleção
    measurements_1 <- current_data_1 |>
      dplyr::mutate(
        dplyr::across(
          c(Pixel, C_Alt, TO_Alt, F_Alt, Laser_Alt,
            sw, iw, flen, EstLength, cGSD),
          \(x) round(as.numeric(x), digits = 2)
        )
      )

    writexl::write_xlsx(x = current_data, path = main_path,
                        col_names = TRUE)
    writexl::write_xlsx(x = measurements_1, path = secondary_path,
                        col_names = TRUE)

    return(current_data)
  }
  return(NULL)
}
