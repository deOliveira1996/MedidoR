library(shinytest2)

# Feature 2: zoom is applied reactively by brushing (no CROP click) and
# RESET restores the full view. Runs for both Shiny apps.

test_that("medidor app zooms reactively and resets the view", {
  wd <- new_temp_workdir("medidor_zoom_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  img_path <- system.file("extdata", "medidor_test", "example_whale.png",
                          package = "MedidoR")
  expect_true(nzchar(img_path))

  app_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "medidor_zoom_test",
                       seed = 321, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  frames_dir <- new_temp_frame_dir(img_path)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)
  app_select_frames_dir_idle(app, frames_dir, timeout = 30000)

  # Before any brush: full view is offered
  expect_true(grepl("Step 1", app$get_value(output = "crop_status")$html))

  # Brushing alone (no CROP click) applies the zoom after the debounce
  app$set_inputs(
    plot_brush = list(xmin = 748.9, xmax = 2075.1,
                      ymin = 556.4, ymax = 1155.8),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected",
                    app$get_value(output = "crop_status")$html))

  # Once zoomed, another brush is ignored until RESET.
  zoomed <- app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain
  app$set_inputs(
    plot_brush = list(xmin = 100, xmax = 500, ymin = 100, ymax = 500),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_equal(app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain,
               zoomed)

  # RESET restores the full view and re-enables zooming
  app_click_idle(app, "reset_view")
  expect_true(grepl("Step 1", app$get_value(output = "crop_status")$html))
  app$set_inputs(
    plot_brush = list(xmin = 100, xmax = 500, ymin = 100, ymax = 500),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_false(identical(
    app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain,
    zoomed
  ))
})

test_that("calib app zooms reactively and resets the view", {
  wd <- new_temp_workdir("calib_zoom_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  img_path <- system.file("extdata", "calib_test", "Calib_15M_1.png",
                          package = "MedidoR")
  expect_true(nzchar(img_path))

  app_dir <- system.file("shiny-apps", "Calib", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "calib_zoom_test",
                       seed = 123, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  frames_dir <- new_temp_frame_dir(img_path)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)
  app_select_frames_dir_idle(app, frames_dir, timeout = 30000)
  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)

  expect_true(grepl("Step 1", app$get_value(output = "crop_status")$html))

  app$set_inputs(
    plot_brush = list(xmin = 1851.8, xmax = 2587.5,
                      ymin = 1003.0, ymax = 1457.7),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected",
                    app$get_value(output = "crop_status")$html))

  # Once zoomed, another brush is ignored until RESET.
  zoomed <- app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain
  app$set_inputs(
    plot_brush = list(xmin = 100, xmax = 500, ymin = 100, ymax = 500),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_equal(app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain,
               zoomed)

  # RESET restores the full view and re-enables zooming
  app_click_idle(app, "reset_view")
  expect_true(grepl("Step 1", app$get_value(output = "crop_status")$html))
  app$set_inputs(
    plot_brush = list(xmin = 100, xmax = 500, ymin = 100, ymax = 500),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_false(identical(
    app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain,
    zoomed
  ))
})
