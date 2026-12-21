library(shinytest2)

test_that("medidor app performs free measurements and calibration", {
  wd <- new_temp_workdir("medidor_free_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  app_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "medidor_gui_test",
                       seed = 567, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app$set_inputs(app_mode = "free", wait_ = FALSE)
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
    plot_brush = list(xmin = 759.7, xmax = 2067.0,
                      ymin = 532.0, ymax = 1117.8),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))

  free_file <- file.path(wd, "Free_measurements", "Free_Measurements.xlsx")
  dist2 <- function(a, b) sqrt((b$x - a$x)^2 + (b$y - a$y)^2)

  # First feature
  app_click_idle(app, "new_free_measure")
  app$set_inputs(free_measure_id = "TIP-ROSTRUM", wait_ = FALSE)
  app_click_idle(app, "start_free_measure")

  p1 <- list(x = 776.6, y = 813.4)
  p2 <- list(x = 994.3, y = 838.4)
  app$set_inputs(plot_click = p1, allow_no_input_binding_ = TRUE,
                 priority_ = "event", wait_ = FALSE)
  app_wait(app)
  app$set_inputs(plot_click = p2, allow_no_input_binding_ = TRUE,
                 priority_ = "event", wait_ = FALSE)
  app_wait(app)

  app_click_idle(app, "saveBtn", duration = 500)

  d1 <- readxl::read_xlsx(free_file)
  expect_identical(nrow(d1), 1L)
  expect_identical(d1$ID, "2022-08-01-RW-1-23")
  expect_identical(d1$Frame_Score, "Good")
  expect_identical(d1$Segments, "TIP-ROSTRUM")
  expect_equal(d1$Pixel, dist2(p1, p2), tolerance = 1e-2)
  expect_true(is.na(d1$cGSD))
  expect_true(is.na(d1$EstLength))
  expect_match(app$get_value(output = "add_status")$html, "saved")

  # Continue on the same image with a second feature
  app_click_idle(app, "continue_free", duration = 500)
  expect_match(app$get_value(output = "add_status")$html, "Step 2")
  app$set_inputs(free_measure_id = "MID-GIRTH", wait_ = FALSE)
  app_click_idle(app, "start_free_measure")

  p3 <- list(x = 1247.0, y = 718.4)
  p4 <- list(x = 1248.3, y = 970.4)
  app$set_inputs(plot_click = p3, allow_no_input_binding_ = TRUE,
                 priority_ = "event", wait_ = FALSE)
  app_wait(app)
  app$set_inputs(plot_click = p4, allow_no_input_binding_ = TRUE,
                 priority_ = "event", wait_ = FALSE)
  app_wait(app)

  app_click_idle(app, "saveBtn", duration = 500)

  d2 <- readxl::read_xlsx(free_file)
  expect_identical(nrow(d2), 2L)
  expect_identical(d2$ID, rep("2022-08-01-RW-1-23", 2L))
  expect_identical(d2$Segments, c("TIP-ROSTRUM", "MID-GIRTH"))
  expect_equal(d2$Pixel[2], dist2(p3, p4), tolerance = 1e-2)

  app_click_idle(app, "finish_free", duration = 500)
  expect_match(app$get_value(output = "add_status")$html, "saved")

  app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
  app_wait(app)

  app$set_inputs(main_tabs = "Calibration", wait_ = FALSE)
  app_wait(app)
  calib_data_path <- system.file("extdata", "medidor_test", "calib.xlsx",
                                 package = "MedidoR")
  app$set_inputs(calib_path = calib_data_path, wait_ = FALSE)
  app_click_idle(app, "calib", duration = 500, timeout = 60000)

  calibrated <- readxl::read_xlsx(free_file)
  expect_identical(nrow(calibrated), 2L)
  expect_true(all(is.finite(calibrated$cGSD)))
  expect_true(all(is.finite(calibrated$EstLength)))
  expect_equal(calibrated$EstLength,
               calibrated$cGSD * calibrated$Pixel,
               tolerance = 1e-8)

  app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
  app_wait(app)
  expect_app_snapshot(
    app,
    input = metadata_inputs,
    output = c("crop_status", "add_status")
  )
})
