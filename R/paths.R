#' @title get_directory_path
#' @description
#' Get the directory paths
#' @keywords internal
get_directory_path <- function(segments, user_dir) {
  dir_name <- if (segments == 1) {
    "10%_interval"
  } else if (segments == 2) {
    "05%_interval"
  } else if (segments == 3) {
    "Free_measurements"
  }
  normalizePath(file.path(user_dir, dir_name), mustWork = FALSE)
}

#' @title get_file_paths
#' @description
#' Generate the file paths for data
#' @keywords internal
get_file_paths <- function(dir_path, segments) {
  base_name <- if (segments == 1) {
    "Measurements_10"
  } else if (segments == 2) {
    "Measurements_05"
  } else if (segments == 3) {
    "Free_Measurements"
  }

  list(
    main = file.path(dir_path, paste0(base_name, ".xlsx")),
    secondary = file.path(dir_path, paste0(base_name, "_1.xlsx"))
  )
}
