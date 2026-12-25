library(shinytest2)

test_that("medidor app browses frames interactively in the viewer", {
  wd <- new_temp_workdir("medidor_viewer_wd_")
  frames_dir <- new_temp_workdir("medidor_viewer_frames_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)

  img <- imager::as.cimg(array(seq(0, 1, length.out = 16 * 16 * 3),
                               dim = c(16, 16, 1, 3)))
  imager::save.image(img, file.path(frames_dir, "frame_a.png"))
  imager::save.image(img * 0.5, file.path(frames_dir, "frame_b.png"))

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

  # The Working Directory is for data files; frames come from a separately
  # selected directory in the central Image plot panel.
  expect_true(grepl("No frame loaded", app$get_value(output = "current_frame_label")))
  app_select_frames_dir_idle(app, frames_dir)
  expect_match(app$get_html("#frame_select"),
               'selected="selected">frame_a.png')
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_a.png")
  expect_match(app$get_html("#plot_viewer .plot-toolbar"), 'id="bl_toggle"')
  bl_html <- app$get_html("#bl_toggle")
  expect_match(bl_html, "Body Length")
  expect_match(bl_html, 'title="Start or finish the Body Length')
  expect_true(grepl("Step 1", app$get_value(output = "crop_status")$html))
  notifications <- app$get_js(
    "$('.shiny-notification').map(function(){return $(this).text()}).get().join(' ')"
  )
  expect_false(grepl("Frame changed", notifications))

  # Selecting another frame updates the identification (traceability)
  app$set_inputs(frame_select = "frame_b.png", wait_ = FALSE)
  app_wait(app, duration = 500, timeout = 30000)
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_b.png")
  notifications <- app$get_js(
    "$('.shiny-notification').map(function(){return $(this).text()}).get().join(' ')"
  )
  expect_match(notifications, "Frame changed")
  expect_match(notifications, "Body Length")

  # Prev/next buttons walk the frames
  app_click_idle(app, "prev_frame")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_a.png")
  app_click_idle(app, "next_frame")
  expect_identical(app$get_value(output = "current_frame_label"),
                   "Current frame: frame_b.png")
})
