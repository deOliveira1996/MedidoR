# Pure helper functions shared by the package API and the Shiny apps.

safe_char <- function(x) {
  if (is.null(x) || length(x) == 0) {
    return(NA_character_)
  }
  x <- as.character(x)
  if (length(x) != 1 || is.na(x) || trimws(x) == "") {
    return(NA_character_)
  }
  x
}

safe_num <- function(x) {
  if (is.null(x) || length(x) == 0) {
    return(NA_real_)
  }
  val <- suppressWarnings(as.numeric(x))
  if (length(val) != 1 || is.na(val)) {
    return(NA_real_)
  }
  val
}

is_empty_value <- function(x) {
  is.null(x) || length(x) == 0 || is.na(x) ||
    trimws(as.character(x)) == ""
}

polyline_length <- function(x, y) {
  n <- min(length(x), length(y))
  if (n < 2) {
    return(0)
  }
  sum(sqrt(diff(x[seq_len(n)])^2 + diff(y[seq_len(n)])^2))
}

pairwise_distances <- function(x, y) {
  n <- min(length(x), length(y))
  if (n < 2) {
    return(numeric())
  }
  idx <- seq(1, n - 1, by = 2)
  sqrt((x[idx + 1] - x[idx])^2 + (y[idx + 1] - y[idx])^2)
}

# --- Rotation helpers (free-angle view rotation, in memory only) --------------
# The display transform maps coordinates between the original image and the
# rotated view of a cropped region. Convention (verified empirically against
# imager::imrotate): p' = c_to + R(angle) * (p - c_from), with
# c = (dim + 1) / 2 and R the standard 2-D rotation matrix. User coordinates
# of plot.cimg are treated as pixel indices: the round-trip (click -> stored
# value -> overlay) is exact and lengths are preserved (rotation is an
# isometry).

# Integer pixel indices covering a coordinate range, clamped to the image and
# always at least 2 pixels wide so the crop can be rotated.
crop_indices <- function(limits, max_index) {
  stopifnot(length(limits) == 2L, all(is.finite(limits)),
            length(max_index) == 1L, is.finite(max_index), max_index >= 2)
  lo <- as.integer(floor(min(limits)))
  hi <- as.integer(ceiling(max(limits)))
  lo <- max(1L, min(lo, as.integer(max_index) - 1L))
  hi <- min(as.integer(max_index), max(hi, lo + 1L))
  seq.int(lo, hi)
}

rotation_center <- function(width, height) {
  c((width + 1) / 2, (height + 1) / 2)
}

rotate_coords <- function(x, y, angle, from, to) {
  a <- angle * pi / 180
  dx <- x - from[[1]]
  dy <- y - from[[2]]
  list(
    x = to[[1]] + cos(a) * dx - sin(a) * dy,
    y = to[[2]] + sin(a) * dx + cos(a) * dy
  )
}

# Build the original <-> display mapping for a crop window that is rotated by
# `angle` degrees. `display_width`/`display_height` are the dimensions of the
# rotated bitmap (imager::imrotate bounding box). `forward` maps original
# coordinates to display coordinates, `inverse` maps back.
display_transform <- function(xi, yi, angle, display_width, display_height) {
  stopifnot(length(xi) >= 2L, length(yi) >= 2L,
            length(angle) == 1L, is.finite(angle),
            length(display_width) == 1L, display_width >= 1,
            length(display_height) == 1L, display_height >= 1)
  from <- rotation_center(length(xi), length(yi))
  to <- rotation_center(display_width, display_height)
  list(
    forward = function(x, y) {
      rotate_coords(x - xi[[1]] + 1, y - yi[[1]] + 1, angle, from, to)
    },
    inverse = function(x, y) {
      p <- rotate_coords(x, y, -angle, to, from)
      list(x = p$x + xi[[1]] - 1, y = p$y + yi[[1]] - 1)
    }
  )
}

# Image extensions accepted by the apps' file input.
frame_file_pattern <- function() {
  "\\.(png|jpe?g|bmp|gif|tiff)$"
}

# List the image frames contained in a directory (sorted, relative names).
list_frame_files <- function(dir) {
  if (is.null(dir) || length(dir) != 1 || is.na(dir) ||
      !nzchar(dir) || !dir.exists(dir)) {
    return(character())
  }
  files <- list.files(dir, all.files = FALSE, no.. = TRUE)
  files[grepl(frame_file_pattern(), files, ignore.case = TRUE)]
}

# Provide only filesystem roots that can be resolved by this R process. This
# keeps the shinyFiles browser usable when a mapped drive is disconnected.
frame_directory_roots <- function() {
  roots <- suppressWarnings(shinyFiles::getVolumes()())
  valid <- vapply(unname(roots), function(root) {
    isTRUE(tryCatch({
      withCallingHandlers(
        normalizePath(root, winslash = "/", mustWork = TRUE),
        warning = function(w) stop(w)
      )
      dir.exists(root)
    }, error = function(e) FALSE))
  }, logical(1))
  roots[valid]
}

parse_frame_directory <- function(roots, selection) {
  selected <- tryCatch(
    shinyFiles::parseDirPath(roots, selection),
    error = function(e) character()
  )
  as.character(selected)
}

# Point at a given fraction (0..1) of the total arc length of a polyline,
# together with the unit normal of the local segment. Used to distribute
# perpendicular width guides along a body outline of any shape.
point_at_arc_fraction <- function(x, y, fraction) {
  n <- min(length(x), length(y))
  if (n < 2) {
    stop("point_at_arc_fraction needs at least 2 points")
  }
  fraction <- max(0, min(1, as.numeric(fraction)[1]))
  seg <- sqrt(diff(x[seq_len(n)])^2 + diff(y[seq_len(n)])^2)
  total <- sum(seg)
  if (!is.finite(total) || total == 0) {
    return(c(x = x[1], y = y[1], nx = 0, ny = 0))
  }
  target <- fraction * total
  cum <- cumsum(seg)
  idx <- which(cum >= target)[1]
  if (is.na(idx)) {
    idx <- n - 1
  }
  # Skip zero-length segments (repeated points) for the tangent
  while (idx < n && seg[idx] == 0) {
    idx <- idx + 1
  }
  if (seg[idx] == 0) {
    return(c(x = x[idx], y = y[idx], nx = 0, ny = 0))
  }
  prev_cum <- if (idx > 1) cum[idx - 1] else 0
  t <- (target - prev_cum) / seg[idx]
  t <- max(0, min(1, t))
  dx <- x[idx + 1] - x[idx]
  dy <- y[idx + 1] - y[idx]
  c(x = x[idx] + t * dx,
    y = y[idx] + t * dy,
    nx = -dy / seg[idx],
    ny = dx / seg[idx])
}

# Frames (x, y, nx, ny) for n perpendicular guides distributed evenly along
# the arc length of a polyline, at fractions 1/(n+1), ..., n/(n+1).
perpendiculars_along_polyline <- function(x, y, n) {
  if (length(n) != 1 || is.na(n) || n < 1) {
    stop("perpendiculars_along_polyline needs n >= 1")
  }
  fracs <- seq_len(as.integer(n)) / (as.integer(n) + 1)
  out <- vapply(fracs, function(f) point_at_arc_fraction(x, y, f),
                numeric(4))
  out <- t(out)
  colnames(out) <- c("x", "y", "nx", "ny")
  out
}

build_measurement_id <- function(date, image_id, c_alt) {
  parts <- c(safe_char(date), safe_char(image_id), safe_num(c_alt))
  parts <- parts[!is.na(parts)]
  if (length(parts) == 0) {
    return(NA_character_)
  }
  paste(parts, collapse = "-")
}

map_frame_score <- function(score) {
  score <- as.character(score)
  if (identical(score, "1")) {
    return("Good")
  }
  if (identical(score, "2")) {
    return("Moderate")
  }
  if (identical(score, "3")) {
    return("Bad")
  }
  "Not assigned"
}

build_morpho_entry <- function(segments, drone, resolution, id, observer,
                               species, date, measured_date, to_alt, f_alt,
                               c_alt, laser_alt, frame_score, sw, iw, flen,
                               imid, comments, bl, widths, fw) {
  base_df <- data.frame(
    Drone = safe_char(drone),
    Resolution = safe_char(resolution),
    ID = safe_char(id),
    Obs = safe_char(observer),
    Species = safe_char(species),
    Date = safe_char(date),
    Measured_Date = measured_date,
    TO_Alt = safe_num(to_alt),
    F_Alt = safe_num(f_alt),
    C_Alt = safe_num(c_alt),
    Laser_Alt = safe_num(laser_alt),
    Frame_Score = safe_char(frame_score),
    sw = safe_num(sw),
    iw = safe_num(iw),
    flen = safe_num(flen),
    imid = safe_char(imid),
    cGSD = NA_real_,
    EstLength = NA_real_,
    Comments = safe_char(comments),
    BL = safe_num(bl),
    stringsAsFactors = FALSE
  )

  if (segments == 1) {
    width_list <- stats::setNames(
      as.list(widths[1:9]),
      paste0("WD_", seq(10, 90, by = 10))
    )
  } else {
    width_list <- stats::setNames(
      as.list(widths[1:19]),
      paste0("WD_", sprintf("%02d", seq(5, 95, by = 5)))
    )
  }
  width_list <- lapply(width_list, as.numeric)
  width_list$WD_F <- fw

  cbind(base_df, as.data.frame(width_list))
}

build_free_entry <- function(drone, resolution, id, observer, species, date,
                             measured_date, to_alt, f_alt, c_alt, laser_alt,
                             frame_score, sw, iw, flen, imid, measurement_id,
                             pixel, comments) {
  data.frame(
    Drone = safe_char(drone),
    Resolution = safe_char(resolution),
    ID = safe_char(id),
    Obs = safe_char(observer),
    Species = safe_char(species),
    Date = safe_char(date),
    Measured_Date = measured_date,
    TO_Alt = safe_num(to_alt),
    F_Alt = safe_num(f_alt),
    C_Alt = safe_num(c_alt),
    Laser_Alt = safe_num(laser_alt),
    Frame_Score = safe_char(frame_score),
    sw = safe_num(sw),
    iw = safe_num(iw),
    flen = safe_num(flen),
    imid = safe_char(imid),
    Segments = safe_char(measurement_id),
    Pixel = safe_num(pixel),
    cGSD = NA_real_,
    EstLength = NA_real_,
    Comments = safe_char(comments),
    stringsAsFactors = FALSE
  )
}

build_calib_entry <- function(drone, resolution, id, observer, date,
                              measured_date, to_alt, f_alt, c_alt, laser_alt,
                              obj_l, obj_p, sw, iw, flen, imid, comments) {
  data.frame(
    Drone = safe_char(drone),
    Resolution = safe_char(resolution),
    ID = safe_char(id),
    Obs = safe_char(observer),
    Date = safe_char(date),
    Measured_Date = measured_date,
    TO_Alt = safe_num(to_alt),
    F_Alt = safe_num(f_alt),
    C_Alt = safe_num(c_alt),
    Laser_Alt = safe_num(laser_alt),
    OBJ_L = safe_num(obj_l),
    OBJ_P = if (is.null(obj_p) || length(obj_p) == 0) {
      NA_real_
    } else {
      round(as.numeric(obj_p), 2)
    },
    sw = safe_num(sw),
    iw = safe_num(iw),
    flen = safe_num(flen),
    imid = safe_char(imid),
    Comments = safe_char(comments),
    stringsAsFactors = FALSE
  )
}

fit_calibration <- function(calib_path, predictor = c("C_Alt", "Laser_Alt")) {
  predictor <- match.arg(predictor)
  calib_data <- calib(calib_path) |>
    stats::na.omit()

  form <- stats::as.formula(
    paste0("as.numeric(eGSD) ~ as.numeric(", predictor, ")")
  )
  train <- caret::train(
    form,
    data = calib_data,
    method = "lm",
    trControl = caret::trainControl(method = "repeatedcv",
                                    number = 10,
                                    repeats = 5)
  )
  model <- stats::lm(formula = form, data = calib_data)

  calib_data$cGSD <- stats::predict(model, calib_data)
  calib_data$LcGSD <- calib_data$cGSD * calib_data$OBJ_P

  list(data = calib_data, train = train, model = model)
}

apply_free_calibration <- function(data, model,
                                   predictor = c("C_Alt", "Laser_Alt")) {
  predictor <- match.arg(predictor)
  data$C_Alt <- as.numeric(data$C_Alt)
  if (predictor == "Laser_Alt") {
    data$Laser_Alt <- as.numeric(data$Laser_Alt)
  }
  data$Pixel <- as.numeric(data$Pixel)

  newdata <- stats::setNames(data.frame(data[[predictor]]), predictor)
  data$cGSD <- stats::predict(model, newdata = newdata)
  data$EstLength <- data$cGSD * data$Pixel

  # Preserve the existing rounding of the laser calibration branch.
  if (predictor == "Laser_Alt") {
    round_cols <- c("Pixel", "C_Alt", "TO_Alt", "F_Alt", "Laser_Alt",
                    "sw", "iw", "flen", "EstLength")
    for (col in round_cols) {
      data[[col]] <- round(as.numeric(data[[col]]), digits = 2)
    }
  }

  data
}
