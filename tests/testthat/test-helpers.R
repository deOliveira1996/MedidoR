test_that("safe coercion helpers normalise empty and missing values", {
  expect_identical(MedidoR:::safe_char(NULL), NA_character_)
  expect_identical(MedidoR:::safe_char(character()), NA_character_)
  expect_identical(MedidoR:::safe_char("  "), NA_character_)
  expect_identical(MedidoR:::safe_char(NA_character_), NA_character_)
  expect_identical(MedidoR:::safe_char(" A "), " A ")

  expect_identical(MedidoR:::safe_num(NULL), NA_real_)
  expect_identical(MedidoR:::safe_num(character()), NA_real_)
  expect_identical(MedidoR:::safe_num("  "), NA_real_)
  expect_identical(MedidoR:::safe_num(NA), NA_real_)
  expect_identical(MedidoR:::safe_num("2.5"), 2.5)

  expect_true(MedidoR:::is_empty_value("  "))
  expect_true(MedidoR:::is_empty_value(NULL))
  expect_true(MedidoR:::is_empty_value(NA))
  expect_false(MedidoR:::is_empty_value("x"))
})

test_that("geometry helpers compute distances and polyline lengths", {
  expect_equal(
    MedidoR:::polyline_length(c(0, 3, 3), c(0, 0, 4)),
    7
  )
  expect_equal(
    MedidoR:::polyline_length(c(0, 1, 2), c(0, 1, 0)),
    sqrt(2) + sqrt(2)
  )
  expect_identical(MedidoR:::polyline_length(numeric(), numeric()), 0)

  expect_equal(
    MedidoR:::pairwise_distances(c(0, 3, 10, 10), c(0, 0, 0, 4)),
    c(3, 4)
  )
  expect_identical(
    MedidoR:::pairwise_distances(1, 1),
    numeric()
  )
})

test_that("measurement IDs and frame scores are built consistently", {
  expect_identical(
    MedidoR:::build_measurement_id("2022-08-01", "RW-1", 23),
    "2022-08-01-RW-1-23"
  )
  expect_identical(
    MedidoR:::build_measurement_id("2022-08-01", "RW-1", NA_real_),
    "2022-08-01-RW-1"
  )
  expect_identical(
    MedidoR:::build_measurement_id("", "", 16.2),
    "16.2"
  )
  expect_identical(
    MedidoR:::build_measurement_id(NA, NA, NA),
    NA_character_
  )

  expect_identical(MedidoR:::map_frame_score(1), "Good")
  expect_identical(MedidoR:::map_frame_score("2"), "Moderate")
  expect_identical(MedidoR:::map_frame_score(3), "Bad")
  expect_identical(MedidoR:::map_frame_score(4), "Not assigned")
})

test_that("morphometric entry builder keeps the existing schema", {
  entry <- MedidoR:::build_morpho_entry(
    segments = 1,
    drone = "MA2", resolution = "2.7k", id = "2022-08-01-RW-1-23",
    observer = "Observer 1", species = "Eubalaena australis",
    date = "2022-08-01", measured_date = "2022-08-01 10:00:00",
    to_alt = 0.5, f_alt = 22.5, c_alt = 23, laser_alt = 0,
    frame_score = "Good", sw = 6.4, iw = 4000, flen = 7.6,
    imid = "example_whale.png", comments = "",
    bl = 100, widths = 1:9, fw = 5
  )

  expect_identical(
    names(entry),
    c("Drone", "Resolution", "ID", "Obs", "Species", "Date", "Measured_Date",
      "TO_Alt", "F_Alt", "C_Alt", "Laser_Alt", "Frame_Score", "sw", "iw",
      "flen", "imid", "cGSD", "EstLength", "Comments", "BL",
      paste0("WD_", seq(10, 90, 10)), "WD_F")
  )
  expect_equal(entry$C_Alt, 23)
  expect_equal(entry$BL, 100)
  expect_true(is.na(entry$Comments))
  expect_equal(as.numeric(entry[, paste0("WD_", seq(10, 90, 10))]), 1:9)
  expect_equal(entry$WD_F, 5)
  expect_true(is.na(entry$cGSD))
  expect_true(is.na(entry$EstLength))

  entry05 <- MedidoR:::build_morpho_entry(
    segments = 2,
    drone = "MA2", resolution = "2.7k", id = "id",
    observer = "O", species = "S", date = "2022-01-01",
    measured_date = "2022-01-01 10:00:00",
    to_alt = 0.5, f_alt = 10, c_alt = 10.5, laser_alt = 0,
    frame_score = "Bad", sw = 6.4, iw = 4000, flen = 7.6,
    imid = "a.png", comments = "ok",
    bl = 50, widths = 1:19, fw = 2
  )
  expect_identical(ncol(entry05), 40L)
  expect_identical(
    names(entry05)[21:40],
    c(paste0("WD_", sprintf("%02d", seq(5, 95, 5))), "WD_F")
  )
  expect_equal(as.numeric(entry05[, 21:39]), 1:19)
  expect_equal(entry05$WD_F, 2)
})

test_that("free and calibration entry builders keep their existing schemas", {
  free_entry <- MedidoR:::build_free_entry(
    drone = "MA2", resolution = "2.7k", id = "2022-08-01-RW-1-23",
    observer = "Observer 1", species = "Eubalaena australis",
    date = "2022-08-01", measured_date = "2022-08-01 10:00:00",
    to_alt = 0.5, f_alt = 22.5, c_alt = 23, laser_alt = 0,
    frame_score = "Good", sw = 6.4, iw = 4000, flen = 7.6,
    imid = "example_whale.png", measurement_id = "TIP-ROSTRUM",
    pixel = 42.5, comments = ""
  )
  expect_identical(
    names(free_entry),
    c("Drone", "Resolution", "ID", "Obs", "Species", "Date", "Measured_Date",
      "TO_Alt", "F_Alt", "C_Alt", "Laser_Alt", "Frame_Score", "sw", "iw",
      "flen", "imid", "Segments", "Pixel", "cGSD", "EstLength", "Comments")
  )
  expect_identical(free_entry$Segments, "TIP-ROSTRUM")
  expect_equal(free_entry$Pixel, 42.5)
  expect_true(is.na(free_entry$Comments))

  calib_entry <- MedidoR:::build_calib_entry(
    drone = "P4P", resolution = "4k", id = "2019-08-13-15m_1-16.2",
    observer = "Observer 1", date = "2019-08-13",
    measured_date = "2020-01-01 10:00:00",
    to_alt = 1.5, f_alt = 14.7, c_alt = 16.2, laser_alt = 0,
    obj_l = 2, obj_p = 315.0441, sw = 13.2, iw = 4000, flen = 8.8,
    imid = "Calib_15M_1.png", comments = ""
  )
  expect_identical(
    names(calib_entry),
    c("Drone", "Resolution", "ID", "Obs", "Date", "Measured_Date", "TO_Alt",
      "F_Alt", "C_Alt", "Laser_Alt", "OBJ_L", "OBJ_P", "sw", "iw", "flen",
      "imid", "Comments")
  )
  expect_equal(calib_entry$OBJ_P, 315.04)
  expect_true(is.na(calib_entry$Comments))

  calib_missing_objp <- MedidoR:::build_calib_entry(
    drone = "P4P", resolution = "4k", id = "id", observer = "O",
    date = "2019-08-13", measured_date = "2020-01-01 10:00:00",
    to_alt = 1.5, f_alt = 14.7, c_alt = 16.2, laser_alt = 0,
    obj_l = 2, obj_p = numeric(), sw = 13.2, iw = 4000, flen = 8.8,
    imid = "a.png", comments = NA
  )
  expect_true(is.na(calib_missing_objp$OBJ_P))
})

test_that("free calibration preserves precision with either altitude predictor", {
  model <- stats::lm(
    eGSD ~ C_Alt,
    data = data.frame(C_Alt = c(10, 20), eGSD = c(0.1, 0.2))
  )
  model_laser <- stats::lm(
    eGSD ~ Laser_Alt,
    data = data.frame(Laser_Alt = c(10, 20), eGSD = c(0.2, 0.4))
  )
  base <- data.frame(
    Drone = "D", Resolution = "2.7k", ID = "id", Obs = "O", Species = "S",
    Date = "2022-01-01", Measured_Date = "2022-01-01 10:00:00",
    TO_Alt = "0.5", F_Alt = 14.5, C_Alt = "15", Laser_Alt = "7.5",
    Frame_Score = "Good", sw = "6.4", iw = "4000", flen = "7.6",
    imid = "a.png", Segments = "TIP", Pixel = "100",
    cGSD = NA_real_, EstLength = NA_real_, Comments = NA_character_,
    stringsAsFactors = FALSE
  )

  out_c <- MedidoR:::apply_free_calibration(base, model, "C_Alt")
  expect_equal(out_c$cGSD, 0.15)
  expect_equal(out_c$EstLength, 15)
  expect_identical(out_c$C_Alt, 15)
  expect_identical(out_c$Pixel, 100)

  base$Pixel <- "100.126"
  out_l <- MedidoR:::apply_free_calibration(base, model_laser, "Laser_Alt")
  expect_equal(out_l$cGSD, 0.15)
  expect_equal(out_l$Pixel, 100.126)
  expect_equal(out_l$EstLength, 0.15 * 100.126)
  expect_equal(out_l$EstLength, out_l$cGSD * out_l$Pixel)
})

test_that("update_measurements uses a supplied current_data frame", {
  root <- tempfile("medidor_update_current_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  main_path <- file.path(root, "main.xlsx")
  secondary_path <- file.path(root, "secondary.xlsx")
  writexl::write_xlsx(data.frame(dummy = 1), main_path)

  calib_data <- data.frame(
    C_Alt = c(10, 20),
    eGSD = c(0.1, 0.2)
  )
  model <- stats::lm(eGSD ~ C_Alt, data = calib_data)
  current_data <- data.frame(
    Drone = "D", Resolution = "2.7k", ID = "W1", Obs = "O", Species = "S",
    Date = "2022-01-01", Measured_Date = "2022-01-01 10:00:00",
    TO_Alt = 0.5, F_Alt = 20, C_Alt = 20.5, Laser_Alt = 0,
    Frame_Score = "Good", sw = 6.4, iw = 4000, flen = 7.6, imid = "a.png",
    BL = 100, WD_10 = 10, WD_F = 5,
    cGSD = NA_real_, EstLength = NA_real_, Comments = NA_character_,
    stringsAsFactors = FALSE
  )

  updated <- MedidoR:::update_measurements(
    main_path = main_path,
    secondary_path = secondary_path,
    model = model,
    calib_data = calib_data,
    current_data = current_data
  )

  predicted <- unname(stats::predict(model, data.frame(C_Alt = 20.5)))
  expect_equal(updated$cGSD, predicted)
  expect_equal(updated$EstLength, predicted * 100)
  expect_true(file.exists(secondary_path))
  expect_identical(names(readxl::read_xlsx(main_path)),
                   names(updated))
})

test_that("fit_calibration fits the requested altitude predictor", {
  root <- tempfile("medidor_fit_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  make_calib <- function(path, predictor) {
    x <- seq(10, 30, length.out = 40)
    c_alt <- if (predictor == "C_Alt") x else seq(20, 40, length.out = 40)
    laser_alt <- if (predictor == "Laser_Alt") x else seq(0, 5, length.out = 40)
    egsd <- if (predictor == "C_Alt") 0.01 * c_alt else 0.02 * laser_alt
    obj_l <- round(egsd * 100, 6)
    writexl::write_xlsx(
      data.frame(
        Date = rep(as.Date("2022-01-01"), 40),
        OBJ_P = rep(100, 40),
        OBJ_L = obj_l,
        F_Alt = c_alt - 0.5,
        TO_Alt = rep(0.5, 40),
        Laser_Alt = laser_alt
      ),
      path
    )
  }

  c_path <- file.path(root, "calib_c.xlsx")
  make_calib(c_path, "C_Alt")
  fit_c <- MedidoR:::fit_calibration(c_path, "C_Alt")
  expect_s3_class(fit_c$model, "lm")
  expect_s3_class(fit_c$train, "train")
  expect_equal(unname(stats::coef(fit_c$model)), c(0, 0.01), tolerance = 1e-3)
  expect_equal(unname(fit_c$data$cGSD), fit_c$data$eGSD, tolerance = 1e-3)
  expect_equal(fit_c$data$LcGSD, fit_c$data$cGSD * fit_c$data$OBJ_P)

  l_path <- file.path(root, "calib_l.xlsx")
  make_calib(l_path, "Laser_Alt")
  fit_l <- MedidoR:::fit_calibration(l_path, "Laser_Alt")
  expect_s3_class(fit_l$model, "lm")
  expect_s3_class(fit_l$train, "train")
  expect_equal(unname(stats::coef(fit_l$model)), c(0, 0.02), tolerance = 1e-3)
  expect_equal(unname(fit_l$data$cGSD), fit_l$data$eGSD, tolerance = 1e-3)
})

test_that("point_at_arc_fraction walks the polyline by arc length", {
  # Straight horizontal line: arc fraction maps linearly
  p <- MedidoR:::point_at_arc_fraction(0:10, rep(0, 11), 0.5)
  expect_equal(unname(p[c("x", "y")]), c(5, 0), tolerance = 1e-12)
  expect_equal(unname(p[c("nx", "ny")]), c(0, 1), tolerance = 1e-12)

  # L-shape: (0,0) -> (10,0) -> (10,10), total = 20
  lx <- c(0, 10, 10)
  ly <- c(0, 0, 10)
  q1 <- MedidoR:::point_at_arc_fraction(lx, ly, 0.25)  # target 5
  expect_equal(unname(q1[c("x", "y")]), c(5, 0), tolerance = 1e-12)
  expect_equal(unname(q1[c("nx", "ny")]), c(0, 1), tolerance = 1e-12)
  q2 <- MedidoR:::point_at_arc_fraction(lx, ly, 0.75)  # target 15
  expect_equal(unname(q2[c("x", "y")]), c(10, 5), tolerance = 1e-12)
  expect_equal(unname(q2[c("nx", "ny")]), c(-1, 0), tolerance = 1e-12)

  # Endpoints are reachable and normals stay unit length
  first <- MedidoR:::point_at_arc_fraction(lx, ly, 0)
  last <- MedidoR:::point_at_arc_fraction(lx, ly, 1)
  expect_equal(unname(first[c("x", "y")]), c(0, 0), tolerance = 1e-12)
  expect_equal(unname(last[c("x", "y")]), c(10, 10), tolerance = 1e-12)
  expect_equal(sum(unname(last[c("nx", "ny")])^2), 1, tolerance = 1e-12)

  # Degenerate polyline (all repeated points) does not produce NaN
  d <- MedidoR:::point_at_arc_fraction(c(3, 3), c(4, 4), 0.5)
  expect_true(all(is.finite(d)))
  expect_equal(unname(d[c("nx", "ny")]), c(0, 0))

  expect_error(MedidoR:::point_at_arc_fraction(1, 1, 0.5))
})

test_that("perpendiculars_along_polyline distributes guides along the arc", {
  # Straight line: matches the historical linear distribution
  x <- 0:10
  y <- rep(0, 11)
  perps <- MedidoR:::perpendiculars_along_polyline(x, y, 9)
  expect_identical(dim(perps), c(9L, 4L))
  expect_equal(unname(perps[, "x"]), (1:9), tolerance = 1e-12)
  expect_equal(unname(perps[, "y"]), rep(0, 9), tolerance = 1e-12)
  expect_equal(unname(perps[, "nx"]), rep(0, 9), tolerance = 1e-12)
  expect_equal(unname(perps[, "ny"]), rep(1, 9), tolerance = 1e-12)

  # 19 guides for the 5% interval, all finite with unit normals
  p19 <- MedidoR:::perpendiculars_along_polyline(x, y, 19)
  expect_identical(dim(p19), c(19L, 4L))
  expect_true(all(is.finite(p19)))
  norms <- rowSums(p19[, c("nx", "ny"), drop = FALSE]^2)
  expect_equal(unname(norms), rep(1, 19), tolerance = 1e-12)

  # L-shape with 7 points: guides alternate between segment normals
  lx <- c(0, 10, 10)
  ly <- c(0, 0, 10)
  perps_l <- MedidoR:::perpendiculars_along_polyline(lx, ly, 7)
  expect_true(all(is.finite(perps_l)))
  # First 3 guides (targets 2.5, 5, 7.5 <= 10) lie on the horizontal arm
  expect_equal(unname(perps_l[1:3, "y"]), rep(0, 3), tolerance = 1e-12)
  expect_equal(unname(perps_l[1:3, "ny"]), rep(1, 3), tolerance = 1e-12)
  # Last 3 guides (targets 12.5, 15, 17.5 > 10) lie on the vertical arm
  expect_equal(unname(perps_l[5:7, "x"]), rep(10, 3), tolerance = 1e-12)
  expect_equal(unname(perps_l[5:7, "nx"]), rep(-1, 3), tolerance = 1e-12)

  # Monotone along-arc positions for a 7-point zigzag
  zx <- c(0, 2, 4, 6, 8, 10, 12)
  zy <- c(0, 1, 0, 1, 0, 1, 0)
  pz <- MedidoR:::perpendiculars_along_polyline(zx, zy, 7)
  expect_true(all(is.finite(pz)))
  expect_true(all(diff(pz[, "x"]) > 0))

  expect_error(MedidoR:::perpendiculars_along_polyline(x, y, 0))
})

test_that("crop_indices clamps ranges and keeps at least two pixels", {
  expect_identical(MedidoR:::crop_indices(c(10.2, 30.7), 100), 10:31)
  expect_identical(MedidoR:::crop_indices(c(0.5, 1000), 50), 1:50)
  expect_identical(MedidoR:::crop_indices(c(-20, -5), 50), 1:2)
  # Degenerate (tiny) ranges always yield at least two pixels
  expect_identical(MedidoR:::crop_indices(c(10.1, 10.2), 100), 10:11)
  expect_identical(MedidoR:::crop_indices(c(99.9, 100), 100), 99:100)

  expect_error(MedidoR:::crop_indices(c(1, 2, 3), 100))
  expect_error(MedidoR:::crop_indices(c(1, NA), 100))
  expect_error(MedidoR:::crop_indices(c(10, 20), 1))
})

test_that("display_transform round-trips and matches imrotate's convention", {
  xi <- 5:30    # 26 px wide crop
  yi <- 10:20   # 11 px tall crop

  # 90 degrees: the display bitmap swaps the crop dimensions
  tr90 <- MedidoR:::display_transform(xi, yi, 90, 11, 26)
  expect_equal(tr90$forward(5, 10)$x, 11, tolerance = 1e-9)
  expect_equal(tr90$forward(5, 10)$y, 1, tolerance = 1e-9)

  pts_x <- c(5, 30, 17.5, 100, -3)
  pts_y <- c(10, 20, 15, 7, 42)
  for (angle in c(90, -90, 37, -12.5)) {
    tr <- MedidoR:::display_transform(xi, yi, angle, 40, 35)
    fwd <- tr$forward(pts_x, pts_y)
    inv <- tr$inverse(fwd$x, fwd$y)
    expect_equal(inv$x, pts_x, tolerance = 1e-9)
    expect_equal(inv$y, pts_y, tolerance = 1e-9)
  }

  # Rotation is an isometry: distances survive the mapping
  tr <- MedidoR:::display_transform(xi, yi, 37, 40, 35)
  fwd <- tr$forward(pts_x, pts_y)
  d_orig <- sqrt(diff(pts_x[1:2])^2 + diff(pts_y[1:2])^2)
  d_disp <- sqrt(diff(fwd$x[1:2])^2 + diff(fwd$y[1:2])^2)
  expect_equal(d_orig, d_disp, tolerance = 1e-9)

  # Empirical agreement with imager::imrotate: a marker at original pixel
  # (5, 10) must land where the forward mapping predicts (within 2 px).
  # Constant background so the marker is unambiguously the brightest pixel
  # after interpolation.
  img <- imager::as.cimg(array(0.1, dim = c(61, 41, 1, 3)))
  img[5, 10, 1, ] <- 1
  xi2 <- 5:30
  yi2 <- 10:20
  cropped <- imager::as.cimg(array(as.numeric(img[xi2, yi2, 1, ]),
                                   dim = c(length(xi2), length(yi2), 1, 3)))
  rotated <- imager::imrotate(cropped, 37)
  d <- dim(rotated)
  ch <- as.array(rotated)[, , 1, 1]
  idx <- which(ch == max(ch), arr.ind = TRUE)[1, ]
  pred <- MedidoR:::display_transform(xi2, yi2, 37, d[[1]], d[[2]])
  pred <- pred$forward(5, 10)
  expect_lt(abs(pred$x - idx[[1]]), 2)
  expect_lt(abs(pred$y - idx[[2]]), 2)
})
