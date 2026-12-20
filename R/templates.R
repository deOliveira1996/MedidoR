#' @title Create free measurement template
#' @description Generates free measurement templates
#' @importFrom writexl write_xlsx
#' @keywords internal
create_data_free <- function(path, path2) {
  dt <- data.frame(
    Drone = character(0), Resolution = character(0), ID = character(0),
    Obs = character(0), Species = character(0), Date = character(0),
    Measured_Date = character(0), TO_Alt = numeric(0), F_Alt = numeric(0),
    C_Alt = numeric(0), Laser_Alt = numeric(0), Frame_Score = character(0),
    sw = numeric(0), iw = numeric(0), flen = numeric(0), imid = character(0),
    Segments = character(0), Pixel = numeric(0),
    cGSD = numeric(0), EstLength = numeric(0), Comments = character(0)
  )
  writexl::write_xlsx(dt, path)
  writexl::write_xlsx(dt, path2) # Mantido para padronização de pipeline
}

#' @title create_data
#' @description Generates interval measurement templates
#' @importFrom writexl write_xlsx
#' @keywords internal

create_data <- function(segments, path, path2) {
  if (segments == 1) {
    dt <- data.frame(
      Drone = character(0), Resolution = character(0), ID = character(0),
      Obs = character(0), Species = character(0), Date = character(0),
      Measured_Date = character(0), TO_Alt = numeric(0), F_Alt = numeric(0),
      C_Alt = numeric(0), Laser_Alt = numeric(0), Frame_Score = character(0),
      sw = numeric(0), iw = numeric(0), flen = numeric(0), imid = character(0),
      BL = numeric(0),
      WD_10 = numeric(0), WD_20 = numeric(0), WD_30 = numeric(0),
      WD_40 = numeric(0), WD_50 = numeric(0), WD_60 = numeric(0),
      WD_70 = numeric(0), WD_80 = numeric(0), WD_90 = numeric(0),
      WD_F = numeric(0), cGSD = numeric(0), EstLength = numeric(0),
      Comments = character(0)
    )
    writexl::write_xlsx(dt, path)
    writexl::write_xlsx(dtfilter(dt), path2)

  } else {
    dt <- data.frame(
      Drone = character(0), Resolution = character(0), ID = character(0),
      Obs = character(0), Species = character(0), Date = character(0),
      Measured_Date = character(0), TO_Alt = numeric(0), F_Alt = numeric(0),
      C_Alt = numeric(0), Laser_Alt = numeric(0),Frame_Score = character(0),
      sw = numeric(0), iw = numeric(0), flen = numeric(0), imid = character(0),
      BL = numeric(0),
      WD_05 = numeric(0), WD_10 = numeric(0), WD_15 = numeric(0),
      WD_20 = numeric(0), WD_25 = numeric(0), WD_30 = numeric(0),
      WD_35 = numeric(0), WD_40 = numeric(0), WD_45 = numeric(0),
      WD_50 = numeric(0), WD_55 = numeric(0), WD_60 = numeric(0),
      WD_65 = numeric(0), WD_70 = numeric(0), WD_75 = numeric(0),
      WD_80 = numeric(0), WD_85 = numeric(0), WD_90 = numeric(0),
      WD_95 = numeric(0), WD_F = numeric(0), cGSD = numeric(0),
      EstLength = numeric(0), Comments = character(0)
    )
    writexl::write_xlsx(dt, path)
    writexl::write_xlsx(dtfilter(dt), path2)
  }
}

#' @title Create measurement template
#' @description Generates interval measurement templates
#' @importFrom writexl write_xlsx
#' @keywords internal

create_data2 <- function(path) {
  dt <- data.frame(
    Drone = character(0), Resolution = character(0), ID = character(0),
    Obs = character(0), Date = character(0), Measured_Date = character(0),
    TO_Alt = numeric(0), F_Alt = numeric(0), C_Alt = numeric(0), Laser_Alt = numeric(0),
    OBJ_L = numeric(0), OBJ_P = numeric(0), sw = numeric(0), iw = numeric(0),
    flen = numeric(0), imid = character(0), Comments = character(0)
  )
  writexl::write_xlsx(dt, path, col_names = T)
}
