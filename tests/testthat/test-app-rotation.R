library(shinytest2)

test_that("rotation angle resets whenever the view returns to the full image", {
  srv <- load_app_server("MedidoR")
  shiny::testServer(srv, {
    session$setInputs(app_mode = "morpho", segments = "1")
    rv[["crop_status"]] <- TRUE
    rv[["rotation_angle"]] <- 30
    session$flushReact()
    expect_identical(rv[["rotation_angle"]], 30)

    rv[["crop_status"]] <- FALSE
    session$flushReact()
    expect_identical(rv[["rotation_angle"]], 0)
  })

  srv_calib <- load_app_server("Calib")
  shiny::testServer(srv_calib, {
    rv[["crop_status"]] <- TRUE
    rv[["rotation_angle"]] <- -45
    session$flushReact()
    expect_identical(rv[["rotation_angle"]], -45)

    rv[["crop_status"]] <- FALSE
    session$flushReact()
    expect_identical(rv[["rotation_angle"]], 0)
  })
})

test_that("plot clicks are mapped back to original coordinates when rotated", {
  srv <- load_app_server("MedidoR")
  shiny::testServer(srv, {
    session$setInputs(app_mode = "morpho", segments = "1")
    rv[["current_image"]] <- imager::as.cimg(array(0.5, dim = c(100, 80, 1, 3)))
    rv[["img_width"]] <- 100
    rv[["img_height"]] <- 80
    rv[["crop_status"]] <- TRUE
    rv[["plot_ranges_x"]] <- c(20, 80)
    rv[["plot_ranges_y"]] <- c(10, 60)

    xi <- MedidoR:::crop_indices(c(20, 80), 100)
    yi <- MedidoR:::crop_indices(c(10, 60), 80)
    # At 90 degrees imrotate swaps the crop dimensions
    tr <- MedidoR:::display_transform(xi, yi, 90, length(yi), length(xi))

    rv[["rotation_angle"]] <- 90
    session$setInputs(bl_toggle = 1)

    orig <- list(x = 30, y = 25)
    disp <- tr$forward(orig$x, orig$y)
    session$setInputs(plot_click = list(x = disp$x, y = disp$y))

    expect_equal(rv[["length_measurements"]]$Length_X, orig$x,
                 tolerance = 1e-9)
    expect_equal(rv[["length_measurements"]]$Length_Y, orig$y,
                 tolerance = 1e-9)

    # A second click at another display position maps independently
    orig2 <- list(x = 55, y = 40)
    disp2 <- tr$forward(orig2$x, orig2$y)
    session$setInputs(plot_click = list(x = disp2$x, y = disp2$y))
    expect_equal(rv[["length_measurements"]]$Length_X, c(30, 55),
                 tolerance = 1e-9)
    expect_equal(rv[["length_measurements"]]$Length_Y, c(25, 40),
                 tolerance = 1e-9)
  })
})

test_that("medidor rotation control appears after the crop and changes only the view", {
  wd <- new_temp_workdir("medidor_rot_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  app_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "medidor_gui_test",
                       seed = 424, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app$set_inputs(app_mode = "free", wait_ = FALSE)
  app_wait(app)
  app_click_idle(app, "create")
  app_click_idle(app, "import")

  img_path <- system.file("extdata", "medidor_test", "example_whale.png",
                          package = "MedidoR")
  expect_true(nzchar(img_path))
  img_mtime <- file.mtime(img_path)
  frames_dir <- new_temp_frame_dir(img_path)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)
  app_select_frames_dir_idle(app, frames_dir, timeout = 30000)

  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)

  ctrl_html <- function() {
    paste(unlist(app$get_value(output = "rotation_control")), collapse = " ")
  }

  # The rotation control is blocked until an area is selected
  expect_false(grepl("rotation_angle", ctrl_html()))

  brush <- list(xmin = 759.7, xmax = 2067.0, ymin = 532.0, ymax = 1117.8)
  app$set_inputs(plot_brush = brush, allow_no_input_binding_ = TRUE,
                 wait_ = FALSE)
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))
  expect_true(grepl("rotation_angle", ctrl_html()))

  # Rotating changes the rendered view but never the source file
  plot_before <- app$get_value(output = "imagePlot", hash_images = TRUE)
  expect_false(is.null(plot_before))
  app$set_inputs(rotation_angle = 90, wait_ = FALSE)
  app_wait(app, duration = 700, timeout = 30000)
  expect_equal(app$get_value(input = "rotation_angle"), 90)
  plot_after <- app$get_value(output = "imagePlot", hash_images = TRUE)
  expect_false(identical(plot_before, plot_after))
  expect_identical(file.mtime(img_path), img_mtime)

  # RESET hides the control and clears the angle
  app_click_idle(app, "reset_view")
  expect_false(grepl("rotation_angle", ctrl_html()))

  # Re-selecting the area starts from 0 degrees again
  app$set_inputs(plot_brush = brush, allow_no_input_binding_ = TRUE,
                 wait_ = FALSE)
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("rotation_angle", ctrl_html()))
  expect_equal(app$get_value(input = "rotation_angle"), 0)
})

test_that("medidor free measurements keep original coordinates when rotated", {
  wd <- new_temp_workdir("medidor_rotfree_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  app_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "medidor_gui_test",
                       seed = 777, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app$set_inputs(app_mode = "free", wait_ = FALSE)
  app_wait(app)
  app_click_idle(app, "create")
  app_click_idle(app, "import")

  img_path <- system.file("extdata", "medidor_test", "example_whale.png",
                          package = "MedidoR")
  expect_true(nzchar(img_path))
  frames_dir <- new_temp_frame_dir(img_path)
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

  brush <- list(xmin = 759.7, xmax = 2067.0, ymin = 532.0, ymax = 1117.8)
  app$set_inputs(plot_brush = brush, allow_no_input_binding_ = TRUE,
                 wait_ = FALSE)
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))

  # Rotate the view by 90 degrees (applied in memory to the cropped region)
  app$set_inputs(rotation_angle = 90, wait_ = FALSE)
  app_wait(app, duration = 700, timeout = 30000)

  # Rebuild the same display transform the server uses
  img <- imager::load.image(img_path)
  xi <- MedidoR:::crop_indices(c(brush$xmin, brush$xmax), imager::width(img))
  yi <- MedidoR:::crop_indices(c(brush$ymin, brush$ymax), imager::height(img))
  raw <- as.array(img)[xi, yi, 1, , drop = FALSE]
  rot <- imager::imrotate(imager::as.cimg(raw), 90)
  tr <- MedidoR:::display_transform(xi, yi, 90, dim(rot)[[1]], dim(rot)[[2]])

  p1 <- list(x = 776.6, y = 813.4)
  p2 <- list(x = 994.3, y = 838.4)
  d1 <- tr$forward(p1$x, p1$y)
  d2 <- tr$forward(p2$x, p2$y)

  app_click_idle(app, "new_free_measure")
  app$set_inputs(free_measure_id = "TIP-ROSTRUM", wait_ = FALSE)
  app_click_idle(app, "start_free_measure")

  app$set_inputs(plot_click = list(x = d1$x, y = d1$y),
                 allow_no_input_binding_ = TRUE, priority_ = "event",
                 wait_ = FALSE)
  app_wait(app)
  app$set_inputs(plot_click = list(x = d2$x, y = d2$y),
                 allow_no_input_binding_ = TRUE, priority_ = "event",
                 wait_ = FALSE)
  app_wait(app)

  app_click_idle(app, "saveBtn", duration = 500)

  free_file <- file.path(wd, "Free_measurements", "Free_Measurements.xlsx")
  expect_true(file.exists(free_file))
  d <- readxl::read_xlsx(free_file)
  expect_identical(nrow(d), 1L)
  expect_identical(d$Segments, "TIP-ROSTRUM")
  # The stored pixel distance equals the ORIGINAL-coordinate distance
  expected <- sqrt((p2$x - p1$x)^2 + (p2$y - p1$y)^2)
  expect_equal(d$Pixel, expected, tolerance = 1e-6)
  # iw is the original image width (rotation never touches it)
  expect_equal(d$iw, imager::width(img))
})

test_that("calib scale measurements keep original coordinates when rotated", {
  wd <- new_temp_workdir("medidor_calibrot_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  app_dir <- system.file("shiny-apps", "Calib", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "calib_gui_test",
                       seed = 999, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app_click_idle(app, "create")
  expect_true(file.exists(file.path(wd, "calib.xlsx")))
  app_click_idle(app, "import")

  img_calib_path <- system.file("extdata", "calib_test", "Calib_15M_1.png",
                                package = "MedidoR")
  expect_true(nzchar(img_calib_path))
  img_mtime <- file.mtime(img_calib_path)
  frames_dir <- new_temp_frame_dir(img_calib_path)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)
  app_select_frames_dir_idle(app, frames_dir, timeout = 30000)

  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app$set_inputs(
    objL = "2",
    ImageID = "15m_1",
    ImageRES = "4k",
    sw = "13.2",
    flen = "8.8",
    drone = "P4P",
    alt = 14.7,
    laser_alt = 0,
    takeof = 1.5,
    Date = "2019-08-13",
    obs = "Observer 1",
    wait_ = FALSE
  )
  app_wait(app, duration = 500, timeout = 30000)

  ctrl_html <- function() {
    paste(unlist(app$get_value(output = "rotation_control")), collapse = " ")
  }
  expect_false(grepl("rotation_angle", ctrl_html()))

  brush <- list(xmin = 1851.803847202, xmax = 2587.5414925509,
                ymin = 1002.9866290425, ymax = 1457.6559604379)
  app$set_inputs(plot_brush = brush, allow_no_input_binding_ = TRUE,
                 wait_ = FALSE)
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))
  expect_true(grepl("rotation_angle", ctrl_html()))

  # Rotate the view by 90 degrees
  app$set_inputs(rotation_angle = 90, wait_ = FALSE)
  app_wait(app, duration = 700, timeout = 30000)
  expect_equal(app$get_value(input = "rotation_angle"), 90)
  expect_identical(file.mtime(img_calib_path), img_mtime)

  # Rebuild the same display transform the server uses
  img <- imager::load.image(img_calib_path)
  xi <- MedidoR:::crop_indices(c(brush$xmin, brush$xmax), imager::width(img))
  yi <- MedidoR:::crop_indices(c(brush$ymin, brush$ymax), imager::height(img))
  raw <- as.array(img)[xi, yi, 1, , drop = FALSE]
  rot <- imager::imrotate(imager::as.cimg(raw), 90)
  tr <- MedidoR:::display_transform(xi, yi, 90, dim(rot)[[1]], dim(rot)[[2]])

  p1 <- list(x = 2054.38, y = 1206.52)
  p2 <- list(x = 2369.4, y = 1202.8)
  d1 <- tr$forward(p1$x, p1$y)
  d2 <- tr$forward(p2$x, p2$y)

  app$set_inputs(plot_click = list(x = d1$x, y = d1$y),
                 allow_no_input_binding_ = TRUE, priority_ = "event",
                 wait_ = FALSE)
  app_wait(app)
  app$set_inputs(plot_click = list(x = d2$x, y = d2$y),
                 allow_no_input_binding_ = TRUE, priority_ = "event",
                 wait_ = FALSE)
  app_wait(app)

  app_click_idle(app, "saveBtn", duration = 500)

  calib_file <- file.path(wd, "calib.xlsx")
  d <- readxl::read_xlsx(calib_file)
  expect_identical(nrow(d), 1L)
  # OBJ_P equals the ORIGINAL-coordinate distance between the two points
  expect_equal(
    d$OBJ_P,
    sqrt((p2$x - p1$x)^2 + (p2$y - p1$y)^2),
    tolerance = 1e-2
  )
  expect_equal(d$iw, imager::width(img))
})
