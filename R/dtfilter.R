#' @title dtfilter
#' @description
#' Function to filter the data for the data.table output
#' @importFrom tidyr gather
#' @importFrom dplyr arrange
#' @export
#' @param x Dataframe to filter.

dtfilter <- function(x) {
  x <- x |>
    tidyr::gather(
      key = "Segments",
      value = "Pixel",
      -c(
        ID,
        Frame_Score,
        F_Alt,
        TO_Alt,
        C_Alt,
        Laser_Alt,
        Measured_Date,
        Species,
        cGSD,
        EstLength,
        Obs,
        Comments,
        Drone,
        Date,
        sw,
        iw,
        flen,
        Resolution,
        imid
      )
    ) |>
    dplyr::arrange(Measured_Date, ID)
  return(x)
}
