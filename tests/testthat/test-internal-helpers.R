# Characterization tests for internal helpers (Sprint 0).
# These tests lock the current public and internal contracts.

test_that("public API exports are available", {
  ns <- getNamespace("MedidoR")
  expect_true(all(c("calib_GUI", "medidor_GUI", "dtfilter") %in% getNamespaceExports(ns)))
  expect_true(is.function(MedidoR::calib_GUI))
  expect_true(is.function(MedidoR::medidor_GUI))
  expect_true(is.function(MedidoR::dtfilter))
})

test_that("get_directory_path maps measurement modes to fixed folder names", {
  root <- tempfile("medidor_paths_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  expect_identical(basename(MedidoR:::get_directory_path(1, root)), "10%_interval")
  expect_identical(basename(MedidoR:::get_directory_path(2, root)), "05%_interval")
  expect_identical(basename(MedidoR:::get_directory_path(3, root)), "Free_measurements")
})

test_that("get_file_paths returns the fixed main and secondary file names", {
  root <- tempfile("medidor_files_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  p10 <- MedidoR:::get_file_paths(root, 1)
  expect_identical(basename(p10$main), "Measurements_10.xlsx")
  expect_identical(basename(p10$secondary), "Measurements_10_1.xlsx")

  p05 <- MedidoR:::get_file_paths(root, 2)
  expect_identical(basename(p05$main), "Measurements_05.xlsx")
  expect_identical(basename(p05$secondary), "Measurements_05_1.xlsx")

  pfree <- MedidoR:::get_file_paths(root, 3)
  expect_identical(basename(pfree$main), "Free_Measurements.xlsx")
  expect_identical(basename(pfree$secondary), "Free_Measurements_1.xlsx")
})

test_that("create_data2 writes the calibration template schema", {
  root <- tempfile("medidor_calib_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  path <- file.path(root, "calib.xlsx")
  MedidoR:::create_data2(path)
  expect_true(file.exists(path))

  d <- readxl::read_xlsx(path)
  expect_identical(nrow(d), 0L)
  expect_identical(
    names(d),
    c("Drone", "Resolution", "ID", "Obs", "Date", "Measured_Date",
      "TO_Alt", "F_Alt", "C_Alt", "Laser_Alt", "OBJ_L", "OBJ_P",
      "sw", "iw", "flen", "imid", "Comments")
  )
})

test_that("create_data writes the 10% and 5% morphometric templates", {
  root <- tempfile("medidor_templates_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  main10 <- file.path(root, "m10.xlsx")
  sec10 <- file.path(root, "m10_1.xlsx")
  MedidoR:::create_data(segments = 1, path = main10, path2 = sec10)
  d10 <- readxl::read_xlsx(main10)
  expect_identical(nrow(d10), 0L)
  expect_identical(ncol(d10), 30L)
  expect_identical(
    names(d10)[17:27],
    c("BL", "WD_10", "WD_20", "WD_30", "WD_40", "WD_50", "WD_60",
      "WD_70", "WD_80", "WD_90", "WD_F")
  )
  expect_identical(
    names(readxl::read_xlsx(sec10)),
    c("Drone", "Resolution", "ID", "Obs", "Species", "Date", "Measured_Date",
      "TO_Alt", "F_Alt", "C_Alt", "Laser_Alt", "Frame_Score", "sw", "iw",
      "flen", "imid", "cGSD", "EstLength", "Comments", "Segments", "Pixel")
  )

  main05 <- file.path(root, "m05.xlsx")
  sec05 <- file.path(root, "m05_1.xlsx")
  MedidoR:::create_data(segments = 2, path = main05, path2 = sec05)
  d05 <- readxl::read_xlsx(main05)
  expect_identical(nrow(d05), 0L)
  expect_identical(ncol(d05), 40L)
  expect_identical(
    names(d05)[17:37],
    c("BL", paste0("WD_", sprintf("%02d", seq(5, 95, 5))), "WD_F")
  )
})

test_that("create_data_free writes the free measurement template", {
  root <- tempfile("medidor_free_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  main <- file.path(root, "Free_Measurements.xlsx")
  sec <- file.path(root, "Free_Measurements_1.xlsx")
  MedidoR:::create_data_free(main, sec)

  expected <- c("Drone", "Resolution", "ID", "Obs", "Species", "Date",
                "Measured_Date", "TO_Alt", "F_Alt", "C_Alt", "Laser_Alt",
                "Frame_Score", "sw", "iw", "flen", "imid", "Segments",
                "Pixel", "cGSD", "EstLength", "Comments")
  for (p in c(main, sec)) {
    d <- readxl::read_xlsx(p)
    expect_identical(nrow(d), 0L)
    expect_identical(names(d), expected)
  }
})

test_that("dtfilter gathers width columns into Segments/Pixel and sorts by Measured_Date", {
  d <- data.frame(
    Drone = "D", Resolution = "2.7k", ID = "W1", Obs = "O", Species = "S",
    Date = "2022-01-01", Measured_Date = "2022-01-01 10:00:00",
    TO_Alt = 0.5, F_Alt = 20, C_Alt = 20.5, Laser_Alt = 0,
    Frame_Score = "Good", sw = 6.4, iw = 4000, flen = 7.6, imid = "a.png",
    BL = 100, WD_10 = 10, WD_20 = 20, WD_F = 5, Comments = NA_character_,
    cGSD = NA_real_, EstLength = NA_real_, stringsAsFactors = FALSE
  )
  d_late <- d
  d_late$Measured_Date <- "2022-01-02 10:00:00"
  d_late$ID <- "W2"

  out <- MedidoR::dtfilter(rbind(d_late, d))

  expect_identical(nrow(out), 8L)
  expect_identical(
    unique(out$Segments),
    c("BL", "WD_10", "WD_20", "WD_F")
  )
  expect_identical(out$Pixel[out$ID == "W1"], c(100, 10, 20, 5))
  # Output is ordered by Measured_Date and then ID; the segment order within
  # each measurement is preserved.
  expect_identical(unique(out$ID), c("W1", "W2"))
})

test_that("dtfilter orders same-day measurements by ID and keeps segments together", {
  make_row <- function(id, measured_date, bl, wd10, wdf) {
    data.frame(
      Drone = "D", Resolution = "2.7k", ID = id, Obs = "O", Species = "S",
      Date = "2022-01-01", Measured_Date = measured_date,
      TO_Alt = 0.5, F_Alt = 20, C_Alt = 20.5, Laser_Alt = 0,
      Frame_Score = "Good", sw = 6.4, iw = 4000, flen = 7.6, imid = "a.png",
      BL = bl, WD_10 = wd10, WD_F = wdf,
      cGSD = NA_real_, EstLength = NA_real_, Comments = NA_character_,
      stringsAsFactors = FALSE
    )
  }

  d <- rbind(
    make_row("B", "2022-01-01 10:00:00", 1, 2, 3),
    make_row("A", "2022-01-01 10:00:00", 10, 20, 30),
    make_row("A", "2022-01-02 10:00:00", 100, 200, 300)
  )
  out <- MedidoR::dtfilter(d)

  expect_identical(
    out$ID,
    c(rep("A", 3L), rep("B", 3L), rep("A", 3L))
  )
  expect_identical(
    out$Segments,
    rep(c("BL", "WD_10", "WD_F"), 3L)
  )
  expect_identical(out$Pixel, c(10, 20, 30, 1, 2, 3, 100, 200, 300))
})

test_that("calib reads the current calibration schema without migration", {
  path <- tempfile(fileext = ".xlsx")
  on.exit(unlink(path), add = TRUE)
  writexl::write_xlsx(data.frame(
    Date = "2022-01-01", OBJ_P = 396.01, OBJ_L = 2.02,
    F_Alt = 10, TO_Alt = 0.5, Laser_Alt = 0
  ), path)
  out <- MedidoR:::calib(path)
  expect_identical(nrow(out), 1L)
  expect_equal(out$C_Alt[1], 10.5, tolerance = 1e-8)
  expect_equal(out$OBJ_L[1], 2.02, tolerance = 1e-8)
  expect_equal(out$OBJ_P[1], 396.01, tolerance = 1e-8)
  expect_equal(out$eGSD[1], 0.0051, tolerance = 1e-8)
  expect_true(all(c("C_Alt", "eGSD", "Laser_Alt") %in% names(out)))
})

test_that("calib rejects files without the required calibration columns", {
  root <- tempfile("medidor_bad_calib_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  path <- file.path(root, "calib.xlsx")
  writexl::write_xlsx(data.frame(Date = "2022-01-01", Foo = 1), path)
  expect_error(MedidoR:::calib(path), "OBJ_P")
  writexl::write_xlsx(data.frame(
    Date = "2022-01-01", Pixel = 100, ObjLength = 200, GPSAlt = 20
  ), path)
  expect_error(MedidoR:::calib(path), "OBJ_P, OBJ_L and F_Alt")
})

test_that("calib derives C_Alt and eGSD from calibration columns", {
  root <- tempfile("medidor_calib_calc_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  path <- file.path(root, "calib.xlsx")
  writexl::write_xlsx(
    data.frame(
      Date = as.Date(c("2022-01-01", "2022-01-02")),
      OBJ_P = c(100, 200),
      OBJ_L = c(2, 2),
      F_Alt = c(10, 20),
      TO_Alt = c(0.5, 0.5),
      Laser_Alt = c(0, 0)
    ),
    path
  )

  out <- MedidoR:::calib(path)
  expect_s3_class(out$Date, "factor")
  expect_equal(out$C_Alt, c(10.5, 20.5))
  expect_equal(out$eGSD, c(0.02, 0.01))
  expect_identical(
    names(out),
    c("Date", "OBJ_P", "OBJ_L", "F_Alt", "TO_Alt", "Laser_Alt", "C_Alt", "eGSD")
  )
})

test_that("update_measurements predicts cGSD/EstLength and writes both spreadsheets", {
  root <- tempfile("medidor_update_")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  main_path <- file.path(root, "Measurements_10.xlsx")
  secondary_path <- file.path(root, "Measurements_10_1.xlsx")
  MedidoR:::create_data(1, main_path, secondary_path)

  main_df <- data.frame(
    Drone = "D", Resolution = "2.7k", ID = "W1", Obs = "O", Species = "S",
    Date = "2022-01-01", Measured_Date = "2022-01-01 10:00:00",
    TO_Alt = 0.5, F_Alt = 20, C_Alt = 20.5, Laser_Alt = 0,
    Frame_Score = "Good", sw = 6.4, iw = 4000, flen = 7.6, imid = "a.png",
    BL = 100.123456, WD_10 = 10, WD_20 = 20, WD_30 = 30, WD_40 = 40,
    WD_50 = 50, WD_60 = 60, WD_70 = 70, WD_80 = 80, WD_90 = 90,
    WD_F = 5, Comments = NA_character_, cGSD = NA_real_,
    EstLength = NA_real_, stringsAsFactors = FALSE
  )
  writexl::write_xlsx(main_df, main_path)

  calib_path <- file.path(root, "calib.xlsx")
  writexl::write_xlsx(
    data.frame(
      Date = as.Date(c("2022-01-01", "2022-01-02")),
      OBJ_P = c(100, 200),
      OBJ_L = c(2, 2),
      F_Alt = c(10, 20),
      TO_Alt = c(0.5, 0.5),
      Laser_Alt = c(0, 0)
    ),
    calib_path
  )
  calib_data <- MedidoR:::calib(calib_path)
  model <- stats::lm(as.numeric(eGSD) ~ as.numeric(C_Alt), data = calib_data)
  calib_data$cGSD <- stats::predict(model, calib_data)
  calib_data$LcGSD <- calib_data$cGSD * calib_data$OBJ_P

  updated <- MedidoR:::update_measurements(
    main_path = main_path,
    secondary_path = secondary_path,
    model = model,
    calib_data = calib_data
  )

  pred_gsd <- unname(stats::predict(model, newdata = data.frame(C_Alt = 20.5)))

  expect_s3_class(updated, "data.frame")
  expect_equal(nrow(updated), 1L)
  expect_equal(updated$cGSD, pred_gsd, tolerance = 1e-8)
  expect_equal(updated$EstLength, pred_gsd * 100.123456, tolerance = 1e-8)

  sec <- readxl::read_xlsx(secondary_path)
  expect_identical(nrow(sec), 11L)
  expect_identical(
    sec$Segments,
    c("BL", "WD_10", "WD_20", "WD_30", "WD_40", "WD_50", "WD_60",
      "WD_70", "WD_80", "WD_90", "WD_F")
  )
  expect_equal(sec$cGSD, rep(pred_gsd, 11), tolerance = 1e-8)
  expect_equal(
    sec$EstLength,
    pred_gsd * c(100.123456, 10, 20, 30, 40, 50, 60, 70, 80, 90, 5),
    tolerance = 1e-8
  )
  expect_equal(sec$Pixel, c(100.123456, 10, 20, 30, 40, 50, 60, 70, 80, 90, 5))
  expect_equal(sec$EstLength, sec$cGSD * sec$Pixel, tolerance = 1e-12)
})
