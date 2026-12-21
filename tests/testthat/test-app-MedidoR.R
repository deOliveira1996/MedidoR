library(shinytest2)

test_that("medidor app performs morphometric measurements and calibration", {
  wd <- new_temp_workdir("medidor_morpho_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  app_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "medidor_gui_test",
                       seed = 321, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app$set_inputs(app_mode = "morpho", wait_ = FALSE)
  app$set_inputs(segments = "1", wait_ = FALSE)
  app_wait(app)

  app_click_idle(app, "create")
  app_click_idle(app, "import")

  img_medidor_path <- system.file("extdata", "medidor_test", "example_whale.png",
                                  package = "MedidoR")
  expect_true(nzchar(img_medidor_path))
  frames_dir <- new_temp_frame_dir(img_medidor_path)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)
  app_select_frames_dir_idle(app, frames_dir, timeout = 30000)

  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)
  app$set_inputs(
    Species = "Eubalaena australis",
    ImageID = "RW-1",
    ImageRES = "2.7k",
    alt = 22.5,
    takeof = 0.5,
    score = "1",
    sw = "6.4",
    flen = "7.6",
    Date = "2022-08-01",
    obs = "Observer 1",
    drone = "MA2",
    wait_ = FALSE
  )
  app_wait(app, duration = 500, timeout = 30000)

  app$set_inputs(
    plot_brush = list(xmin = 748.9, xmax = 2075.1,
                      ymin = 556.4, ymax = 1155.8),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))

  length_points <- list(
    list(x = 775.4, y = 810.9),
    list(x = 1200.0, y = 830.0),
    list(x = 1527.7, y = 851.1),
    list(x = 1945.4, y = 831.0)
  )
  width_clicks <- list(
    list(x = 892.5, y = 741.3), list(x = 891.2, y = 902.0),
    list(x = 1011.6, y = 727.9), list(x = 1009.0, y = 948.8),
    list(x = 1130.8, y = 705.2), list(x = 1124.1, y = 968.9),
    list(x = 1245.9, y = 715.9), list(x = 1239.2, y = 980.9),
    list(x = 1362.4, y = 731.9), list(x = 1358.4, y = 975.6),
    list(x = 1477.5, y = 761.4), list(x = 1474.8, y = 948.8),
    list(x = 1595.3, y = 785.5), list(x = 1594.0, y = 908.7),
    list(x = 1711.8, y = 814.9), list(x = 1710.4, y = 876.5),
    list(x = 1828.2, y = 800.2), list(x = 1826.9, y = 876.5)
  )
  fluke_clicks <- list(
    list(x = 1991.5, y = 591.4),
    list(x = 2045.1, y = 1055.9)
  )

  # Body Length tracing is gated by the toggle button: ON, add points
  # (4 points here to cover N > 3), OFF to finalize and start widths.
  app_click_idle(app, "bl_toggle")
  for (pt in length_points) {
    app$set_inputs(plot_click = pt, allow_no_input_binding_ = TRUE,
                   priority_ = "event", wait_ = FALSE)
    app_wait(app, duration = 200, timeout = 30000)
  }
  app_click_idle(app, "bl_toggle")

  for (pt in c(width_clicks, fluke_clicks)) {
    app$set_inputs(plot_click = pt, allow_no_input_binding_ = TRUE,
                   priority_ = "event", wait_ = FALSE)
    app_wait(app, duration = 200, timeout = 30000)
  }

  app_click_idle(app, "saveBtn", duration = 500)

  main_path <- file.path(wd, "10%_interval", "Measurements_10.xlsx")
  secondary_path <- file.path(wd, "10%_interval", "Measurements_10_1.xlsx")
  expect_true(file.exists(main_path))
  expect_true(file.exists(secondary_path))

  main <- readxl::read_xlsx(main_path)
  expect_identical(nrow(main), 1L)
  expect_identical(ncol(main), 30L)
  expect_identical(main$ID, "2022-08-01-RW-1-23")
  expect_identical(main$Species, "Eubalaena australis")
  expect_identical(main$Frame_Score, "Good")
  expect_equal(main$C_Alt, 23)
  expect_equal(main$Laser_Alt, 0)

  dist2 <- function(a, b) sqrt((b$x - a$x)^2 + (b$y - a$y)^2)
  expected_bl <- sum(vapply(
    seq_len(length(length_points) - 1),
    \(i) dist2(length_points[[i]], length_points[[i + 1]]),
    numeric(1)
  ))
  expect_equal(main$BL, expected_bl, tolerance = 1e-2)

  expected_widths <- vapply(
    seq(1, length(width_clicks), by = 2),
    \(i) dist2(width_clicks[[i]], width_clicks[[i + 1]]),
    numeric(1)
  )
  expect_equal(
    as.numeric(main[, paste0("WD_", seq(10, 90, 10))]),
    expected_widths,
    tolerance = 1e-2
  )
  expect_equal(main$WD_F,
               dist2(fluke_clicks[[1]], fluke_clicks[[2]]),
               tolerance = 1e-2)

  tidy <- readxl::read_xlsx(secondary_path)
  expect_identical(nrow(tidy), 11L)
  expect_identical(tidy$ID, rep("2022-08-01-RW-1-23", 11L))
  expect_identical(
    tidy$Segments,
    c("BL", "WD_10", "WD_20", "WD_30", "WD_40", "WD_50", "WD_60",
      "WD_70", "WD_80", "WD_90", "WD_F")
  )

  app_click_idle(app, "clearBtn")
  app_click_idle(app, "confirm_reset")
  app_wait(app, duration = 500, timeout = 30000)

  expect_identical(app$get_value(input = "ImageID"), "")
  expect_identical(as.character(app$get_value(input = "score")), "4")
  expect_match(app$get_value(output = "add_status")$html, "Step 2")

  app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
  app_wait(app)

  app$set_inputs(main_tabs = "Calibration", wait_ = FALSE)
  app_wait(app)

  calib_data_path <- system.file("extdata", "medidor_test", "calib.xlsx",
                                 package = "MedidoR")
  app$set_inputs(calib_path = calib_data_path, wait_ = FALSE)
  app_click_idle(app, "calib", duration = 500, timeout = 60000)

  for (out in c("checkm", "variance", "mplot", "imagePlot")) {
    expect_false(is.null(app$get_value(output = out)))
  }

  plot_dir <- file.path(wd, "Model-Plots")
  expect_true(all(file.exists(file.path(
    plot_dir, c("Diagnostic_plot.png", "Variance_plot.png", "Regression_plot.png")
  ))))

  calibrated <- readxl::read_xlsx(main_path)
  expect_true(is.finite(calibrated$cGSD))
  expect_true(is.finite(calibrated$EstLength))
  expect_equal(calibrated$EstLength, calibrated$cGSD * calibrated$BL,
               tolerance = 1e-6)

  tidy_cal <- readxl::read_xlsx(secondary_path)
  expect_identical(nrow(tidy_cal), 11L)
  expect_true(all(is.finite(tidy_cal$cGSD)))
  expect_equal(tidy_cal$EstLength,
               round(calibrated$cGSD * tidy_cal$Pixel, 2),
               tolerance = 0.02)

  app$set_inputs(main_tabs = "Measured Whales", wait_ = FALSE)
  app$set_inputs(n_whales = 50, wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)
  expect_false(is.null(app$get_value(output = "lplot")))
  expect_false(is.null(app$get_value(output = "mwhale")))

  app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
  app_wait(app)
  expect_app_snapshot(
    app,
    input = metadata_inputs,
    output = c("crop_status", "add_status")
  )
})
