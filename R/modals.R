#' @title show_measurement_modal
#' @description
#' Is a helper functions to generate modal dialog
#' @importFrom shiny showModal modalDialog
#' @keywords internal

show_measurement_modal <- function(message) {
  shiny::showModal(
    shiny::modalDialog(
      title = "Measurement Update",
      message,
      footer = shiny::modalButton("OK"),
      easyClose = TRUE
    )
  )
}

#' @title update_data_table
#' @description
#' Update the data table in UI
#' @importFrom DT datatable
#' @keywords internal

update_data_table <- function(path) {
  if (file.exists(path)) {
    measurement_data_table(readxl::read_xlsx(path))
  }
}

measurement_data_table <- function(data) {
  table <- DT::datatable(
    data,
    class = "display nowrap",
    options = list(
      pageLength = 11,
      autoWidth = TRUE,
      scrollX = TRUE,
      serverSide = TRUE
    )
  )
  if ("cGSD" %in% names(data)) {
    # Formatting only: retain numeric values for sorting and export.
    table <- DT::formatRound(table, columns = "cGSD", digits = 4)
  }
  table
}
