library(shinytest2)

test_that("calib app records a new scale measurement end to end", {
  wd <- new_temp_workdir("medidor_calib_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  app_dir <- system.file("shiny-apps", "Calib", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "calib_gui_test",
                       seed = 123, height = 911, width = 1619,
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
  frames_dir <- new_temp_frame_dir(img_calib_path)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)
  expect_true(file.copy(
    img_calib_path, file.path(frames_dir, "Calib_15M_2.png"), overwrite = TRUE
  ))
  app_select_frames_dir_idle(app, frames_dir, timeout = 30000)

  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)
  expect_identical(app$get_value(input = "frame_select"), "Calib_15M_1.png")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: Calib_15M_1.png")
  app_click_idle(app, "next_frame")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: Calib_15M_2.png")
  app_click_idle(app, "prev_frame")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: Calib_15M_1.png")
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
  # Let the image plot finish rendering before defining the brush. The brush
  # has resetOnNew = TRUE, so a late render would clear a brush set too early.
  app_wait(app, duration = 500, timeout = 30000)

  app$set_inputs(
    plot_brush = list(
      xmin = 1851.803847202,
      xmax = 2587.5414925509,
      ymin = 1002.9866290425,
      ymax = 1457.6559604379
    ),
    allow_no_input_binding_ = TRUE,
    wait_ = FALSE
  )
  app_wait(app, duration = 600, timeout = 30000)
  expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))

  p1 <- list(x = 2054.38, y = 1206.52)
  p2 <- list(x = 2369.4, y = 1202.8)
  app$set_inputs(plot_click = p1,
                 allow_no_input_binding_ = TRUE, priority_ = "event",
                 wait_ = FALSE)
  app_wait(app)
  app$set_inputs(plot_click = p2,
                 allow_no_input_binding_ = TRUE, priority_ = "event",
                 wait_ = FALSE)
  app_wait(app)

  plot_output <- app$get_value(output = "imagePlot")
  expect_false(is.null(plot_output))

  app_click_idle(app, "saveBtn", duration = 500)

  calib_file <- file.path(wd, "calib.xlsx")
  d <- readxl::read_xlsx(calib_file)
  expect_identical(nrow(d), 1L)
  expect_identical(
    names(d),
    c("Drone", "Resolution", "ID", "Obs", "Date", "Measured_Date", "TO_Alt",
      "F_Alt", "C_Alt", "Laser_Alt", "OBJ_L", "OBJ_P", "sw", "iw", "flen",
      "imid", "Comments")
  )
  expect_identical(d$Drone, "P4P")
  expect_identical(d$Resolution, "4k")
  expect_identical(d$ID, "2019-08-13-15m_1-16.2")
  expect_identical(d$Obs, "Observer 1")
  expect_equal(d$TO_Alt, 1.5)
  expect_equal(d$F_Alt, 14.7)
  expect_equal(d$C_Alt, 16.2)
  expect_equal(d$Laser_Alt, 0)
  expect_equal(d$OBJ_L, 2)
  expect_equal(
    d$OBJ_P,
    sqrt((p2$x - p1$x)^2 + (p2$y - p1$y)^2),
    tolerance = 1e-2
  )
  expect_equal(d$sw, 13.2)
  expect_equal(d$flen, 8.8)
  expect_identical(d$imid, "Calib_15M_1.png")

  calib_inputs <- c("objL", "ImageID", "ImageRES", "sw", "flen", "drone",
                    "alt", "laser_alt", "takeof", "Date", "obs", "comments",
                    "main_tabs")
  expect_app_snapshot(app, input = calib_inputs, output = c("crop_status", "add_status"))

  app_click_idle(app, "clearBtn")
  app_click_idle(app, "confirm_reset")
  app_wait(app, duration = 500, timeout = 30000)

  # Clearing resets the canvas, not previously saved measurements.
  expect_equal(nrow(readxl::read_xlsx(calib_file)), 1L)
  expect_identical(app$get_value(input = "ImageID"), "")
  expect_match(app$get_value(output = "add_status")$html, "Step 2")

  app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
  app_wait(app)
})
