legacy_calibration <- function() {
  data.frame(
    Date = c("2022-01-01", "2022-01-02"), Pixel = c(396.01, 200),
    ObjLength = c(202, 200), GPSAlt = c(10, 20),
    TO_Alt = c(0.5, 1), Laser_Alt = c(9.5, 19.5),
    Obs = c("observer A", "observer B"), Comments = c("keep", NA_character_)
  )
}

test_that("legacy calibration is normalized without changing input or metadata", {
  original <- legacy_calibration()
  converted <- MedidoR:::normalize_calibration_data(original)
  expect_identical(original, legacy_calibration())
  expect_equal(converted$OBJ_P, original$Pixel)
  expect_equal(converted$OBJ_L, c(2.02, 2))
  expect_equal(converted$F_Alt, original$GPSAlt)
  expect_equal(converted$C_Alt, c(10.5, 21))
  expect_identical(converted$Obs, original$Obs)
  expect_identical(converted$Comments, original$Comments)
  expect_false(any(c("Pixel", "ObjLength", "GPSAlt") %in% names(converted)))
  expect_identical(MedidoR:::normalize_calibration_data(converted), converted)
})

test_that("normalization validates schemas and numbers without guessing missing fields", {
  normal <- MedidoR:::normalize_calibration_data(legacy_calibration())
  expect_identical(MedidoR:::normalize_calibration_data(normal), normal)
  legacy <- legacy_calibration()
  legacy$Pixel <- c("396.01", " 200 ")
  expect_equal(MedidoR:::normalize_calibration_data(legacy)$OBJ_P, c(396.01, 200))
  legacy$Pixel[1] <- "not a measurement"
  expect_error(MedidoR:::normalize_calibration_data(legacy), "non-numeric")
  legacy$Pixel <- c(Inf, 200)
  expect_error(MedidoR:::normalize_calibration_data(legacy), "non-finite")
  legacy$Pixel <- c(NA_real_, 200)
  expect_true(is.na(MedidoR:::normalize_calibration_data(legacy)$OBJ_P[1]))
  legacy$TO_Alt <- NULL
  expect_error(MedidoR:::normalize_calibration_data(legacy), "TO_Alt")
  partial <- legacy_calibration()
  partial$OBJ_L <- 2
  expect_error(MedidoR:::normalize_calibration_data(partial), "partial mixtures")
  names(partial)[2] <- "Date"
  expect_error(MedidoR:::normalize_calibration_data(partial), "unique column")
  # Never reinterpret a measurement table's Pixel column as calibration data.
  expect_error(MedidoR:::normalize_calibration_data(data.frame(
    Segments = "BL", Pixel = 200
  )), "complete legacy schema")
  # If both complete schemas exist, explicit current values win (no /100 twice).
  normal$Pixel <- 999
  normal$ObjLength <- 999
  normal$GPSAlt <- 999
  expect_equal(MedidoR:::normalize_calibration_data(normal)$OBJ_L, c(2.02, 2))
  expect_equal(MedidoR:::normalize_calibration_data(normal)$OBJ_P, c(396.01, 200))
})

test_that("calib reads legacy files non-destructively and matches current results", {
  root <- new_temp_workdir("legacy_read_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  path <- file.path(root, "legacy.xlsx")
  current <- file.path(root, "current.xlsx")
  writexl::write_xlsx(legacy_calibration(), path)
  hash <- tools::md5sum(path)
  legacy <- MedidoR:::calib(path)
  writexl::write_xlsx(
    MedidoR:::normalize_calibration_data(legacy_calibration()), current
  )
  expect_equal(legacy, MedidoR:::calib(current))
  expect_equal(legacy$eGSD, round(c(2.02 / 396.01, 2 / 200), 4))
  expect_identical(tools::md5sum(path), hash)
  # Exercise the historical 351-row example via a temporary copy only.
  fixture <- file.path(root, "example.xlsx")
  expect_true(file.copy(system.file("extdata", "medidor_test", "calib.xlsx",
                                   package = "MedidoR"), fixture))
  out <- MedidoR:::calib(fixture)
  expect_equal(nrow(out), 351)
  expect_equal(out$OBJ_L[1], 2.02)
  expect_equal(out$C_Alt[1], 10.5)
})

test_that("Calib imports legacy rows and saves one consistent current schema", {
  root <- new_temp_workdir("legacy_calib_app_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  path <- file.path(root, "calib.xlsx")
  writexl::write_xlsx(legacy_calibration(), path)
  hash <- tools::md5sum(path)
  shiny::testServer(load_app_server("Calib"), {
    rv[["user_dir"]] <- root
    session$setInputs(import = 1)
    expect_equal(rv[["main_data"]]$OBJ_L, c(2.02, 2))
    expect_identical(tools::md5sum(path), hash)
    new_entry <- data.frame(
      Date = "2022-01-03", OBJ_P = 100, OBJ_L = 2,
      F_Alt = 30, TO_Alt = 0.5, C_Alt = 30.5, Laser_Alt = 29,
      Obs = "new observer", Comments = "new row"
    )
    expect_true(save_data(new_entry))
    saved <- readxl::read_xlsx(path)
    expect_equal(nrow(saved), 3)
    expect_equal(saved$OBJ_L, c(2.02, 2, 2))
    expect_equal(saved$OBJ_P, c(396.01, 200, 100))
    expect_false(any(c("Pixel", "ObjLength", "GPSAlt") %in% names(saved)))
    expect_equal(saved$Comments, c("keep", NA, "new row"))
    expect_equal(nrow(MedidoR:::calib(path)), 3)
  })
})
