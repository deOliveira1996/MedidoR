library(shinytest2)

test_that("medidor app browses frames interactively in the viewer", {
  wd <- new_temp_workdir("medidor_viewer_wd_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  img <- imager::as.cimg(array(seq(0, 1, length.out = 16 * 16 * 3),
                               dim = c(16, 16, 1, 3)))
  imager::save.image(img, file.path(wd, "frame_a.png"))
  imager::save.image(img * 0.5, file.path(wd, "frame_b.png"))

  app_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  local_app_support(app_dir)
  app <- AppDriver$new(app_dir, name = "medidor_viewer_test",
                       seed = 321, height = 911, width = 1619,
                       load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)

  app_click_idle(app, "path")
  app$set_inputs(wd = wd, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")

  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)

  # Setting the directory auto-loads the first frame and identifies it
  expect_identical(app$get_value(input = "frame_select"), "frame_a.png")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_a.png")
  expect_true(grepl("Step 1", app$get_value(output = "crop_status")$html))

  # Selecting another frame updates the identification (traceability)
  app$set_inputs(frame_select = "frame_b.png", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_b.png")

  # Prev/next buttons walk the frames
  app_click_idle(app, "prev_frame")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_a.png")
  app_click_idle(app, "next_frame")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_b.png")
})
