library(shinytest2)

test_that("real viewer gestures keep zoom and measurement state scoped to the frame", {
  root <- new_temp_workdir("viewer_gestures_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  frames <- file.path(root, "frames")
  dir.create(frames)
  imager::save.image(imager::as.cimg(array(0.5, c(200, 160, 1, 3))),
                    file.path(frames, "a.png"))
  imager::save.image(imager::as.cimg(array(0.75, c(256, 120, 1, 3))),
                    file.path(frames, "b.png"))
  for (app_name in c("MedidoR", "Calib")) {
    app_dir <- file.path(root, app_name)
    dir.create(app_dir)
    file.copy(list.files(system.file("shiny-apps", app_name,
                                     package = "MedidoR"), full.names = TRUE),
              app_dir)
    server_path <- file.path(app_dir, "server.R")
    code <- readLines(server_path)
    points <- if (app_name == "MedidoR") "length_measurements" else "scale_measurements"
    code <- append(code, sprintf(paste0(
      "shiny::exportTestValues(view = list(x = rv$plot_ranges_x, ",
      "y = rv$plot_ranges_y, angle = rv$rotation_angle, crop = rv$crop_status, ",
      "points = rv$%s, active = rv$bl_active, finalized = rv$bl_finalized))"
    ), points), after = grep("^server <- function", code)[[1]])
    writeLines(code, server_path)
    local_app_support(app_dir)
    app <- AppDriver$new(app_dir, name = paste0("gestures_", app_name),
                          width = 1400, height = 900, load_timeout = 30000)
    on.exit(app$stop(), add = TRUE)
    app_select_frames_dir_idle(app, frames)
    app$set_inputs(ImageID = "kept", wait_ = FALSE)
    app_wait(app)
    device <- app$get_chromote_session()$Input
    expect_identical(app$get_value(output = "current_frame_label"),
                     "Current frame: a.png")

    plot_center <- function() {
      domain <- app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain
      c(mean(c(domain$left, domain$right)), mean(c(domain$top, domain$bottom)))
    }
    expect_pixels <- function(actual, expected) {
      actual <- as.numeric(actual)
      expect_length(actual, length(expected))
      if (length(actual) == length(expected)) {
        expect_lte(max(abs(actual - expected)), 1)
      }
    }
    screen_point <- function(x, y) {
      plot <- app$get_value(output = "imagePlot")$coordmap
      p <- plot$panels[[1]]
      app$run_js("document.getElementById('imagePlot').scrollIntoView({block:'center'});")
      rect <- app$get_js(paste0(
        "(function(){var r=document.querySelector('#imagePlot img').getBoundingClientRect();",
        "return {x:r.left,y:r.top,w:r.width,h:r.height};})()"
      ))
      list(
        x = rect$x + rect$w / plot$dims$width *
          (p$range$left + (x - p$domain$left) /
             (p$domain$right - p$domain$left) * (p$range$right - p$range$left)),
        y = rect$y + rect$h / plot$dims$height *
          (p$range$top + (y - p$domain$top) /
             (p$domain$bottom - p$domain$top) * (p$range$bottom - p$range$top))
      )
    }
    press <- function(a) {
      device$dispatchMouseEvent(type = "mousePressed", x = a$x, y = a$y,
                                button = "left", buttons = 1, clickCount = 1)
    }
    move <- function(x, y) {
      device$dispatchMouseEvent(type = "mouseMoved", x = x, y = y, buttons = 1)
    }
    release <- function(b) {
      device$dispatchMouseEvent(type = "mouseReleased", x = b$x, y = b$y,
                                button = "left", buttons = 0, clickCount = 1)
    }
    start_drag <- function(x0, y0, x1, y1) {
      a <- screen_point(x0, y0)
      b <- screen_point(x1, y1)
      press(a)
      for (fraction in seq(0.2, 1, by = 0.2)) {
        move(a$x + fraction * (b$x - a$x), a$y + fraction * (b$y - a$y))
      }
      b
    }
    drag <- function(x0, y0, x1, y1) {
      release(start_drag(x0, y0, x1, y1))
      app_wait(app, duration = 800)
    }
    jitter_click <- function() {
      center <- plot_center()
      a <- screen_point(center[[1]], center[[2]])
      press(a)
      move(a$x + 2, a$y + 1)
      release(list(x = a$x + 2, y = a$y + 1))
      app_wait(app, duration = 700)
    }
    key <- function(name, code, virtual_code) {
      device$dispatchKeyEvent(type = "rawKeyDown", key = name, code = code,
                              windowsVirtualKeyCode = virtual_code)
      device$dispatchKeyEvent(type = "keyUp", key = name, code = code,
                              windowsVirtualKeyCode = virtual_code)
    }
    activate_during_drag <- function(id, endpoint) {
      # Keyboard activation is possible while the primary pointer is still down.
      expect_true(app$get_js(sprintf(paste0(
        "(function(){var button=document.getElementById('%s');",
        "button.focus({preventScroll:true});return document.activeElement===button;})()"
      ), id)))
      key(" ", "Space", 32L)
      release(endpoint)
      app_wait(app, duration = 800)
    }
    expand <- function() {
      app$click(selector = "#plot_fullscreen")
      app$wait_for_js("$('#plot_fullscreen').attr('aria-pressed') === 'true'")
      app_wait(app, duration = 700)
    }
    collapse <- function() {
      key("Escape", "Escape", 27L)
      app$wait_for_js("$('#plot_fullscreen').attr('aria-pressed') === 'false'")
      app_wait(app, duration = 700)
    }
    expect_pixels(plot_center(), c(100, 80))
    drag(20, 20, 180, 140)
    first_zoom <- app$get_value(export = "view")
    expect_true(first_zoom$crop)
    expect_pixels(first_zoom$x, c(20, 180))
    expect_pixels(first_zoom$y, c(140, 20))
    expect_length(first_zoom$points$Length_X, 0)
    if (app_name == "MedidoR") app_click_idle(app, "bl_toggle")
    expand()
    if (app_name == "MedidoR") {
      expect_true(app$get_js(paste0(
        "(function(){var b=document.getElementById('bl_toggle'),r=b.getBoundingClientRect();",
        "return b.closest('#plot_viewer')!==null && r.top>=0 && r.bottom<=innerHeight;",
        "})()"
      )))
    }
    # A reversed brush cannot change a locked zoom or register a point.
    drag(150, 120, 50, 40)
    state <- app$get_value(export = "view")
    expect_length(state$points$Length_X, 0)
    expect_identical(state$x, first_zoom$x)
    expect_identical(state$y, first_zoom$y)
    for (angle in c(0, 30, 90)) {
      if (angle != 0) {
        collapse()
        app$set_inputs(rotation_angle = angle, wait_ = FALSE)
        app_wait(app, duration = 700)
        expand()
      }
      before <- app$get_value(export = "view")
      for (i in 1:2) {
        collapse()
        app$set_window_size(width = if (i == 1) 1000 else 1400, height = 900)
        app_wait(app, duration = 500)
        expand()
        after <- app$get_value(export = "view")
        expect_equal(after$x, before$x)
        expect_equal(after$y, before$y)
        expect_equal(after$angle, angle)
        expect_length(after$points$Length_X, 0)
      }
    }
    # Rotation does not unlock zoom, even in the expanded view.
    cx <- plot_center()[[1]]
    cy <- plot_center()[[2]]
    rotated_before <- app$get_value(export = "view")
    drag(cx + 10, cy + 15, cx - 10, cy - 15)
    rotated_zoom <- app$get_value(export = "view")
    expect_length(rotated_zoom$points$Length_X, 0)
    expect_identical(rotated_zoom$x, rotated_before$x)
    expect_identical(rotated_zoom$y, rotated_before$y)
    collapse()
    expand()
    reopened <- app$get_value(export = "view")
    expect_equal(reopened$x, rotated_zoom$x)
    expect_equal(reopened$y, rotated_zoom$y)
    # A click with small hand jitter is still a click, not a zoom.
    count <- if (app_name == "MedidoR") 3L else 1L
    for (i in seq_len(count)) jitter_click()
    state <- app$get_value(export = "view")
    expect_length(state$points$Length_X, count)
    expect_pixels(state$points$Length_X, rep(100, count))
    expect_pixels(state$points$Length_Y, rep(80, count))
    if (app_name == "MedidoR") {
      app_click_idle(app, "bl_toggle")
      state <- app$get_value(export = "view")
      expect_false(state$active)
      expect_true(state$finalized)
      app$run_js("$('#shiny-modal .modal-footer button').trigger('click');")
      app_wait(app)
    }
    collapse()
    center <- plot_center()
    endpoint <- start_drag(center[[1]] - 15, center[[2]] - 10,
                           center[[1]] + 15, center[[2]] + 10)
    activate_during_drag("reset_view", endpoint)
    state <- app$get_value(export = "view")
    expect_false(state$crop)
    expect_null(state$x)
    expect_null(state$y)
    expect_equal(state$angle, 0)
    expect_length(state$points$Length_X, count)

    drag(40, 30, 160, 130)
    state <- app$get_value(export = "view")
    expect_true(state$crop)
    expect_pixels(state$x, c(40, 160))
    expect_length(state$points$Length_X, count)

    endpoint <- start_drag(55, 45, 145, 115)
    app_wait(app, duration = 500)
    expect_length(app$get_value(export = "view")$points$Length_X, count)
    activate_during_drag("next_frame", endpoint)
    expand()
    state <- app$get_value(export = "view")
    expect_identical(app$get_value(output = "current_frame_label"),
                     "Current frame: b.png")
    expect_pixels(plot_center(), c(128, 60))
    expect_length(state$points$Length_X, 0)
    expect_false(state$crop)
    expect_equal(state$angle, 0)
    expect_identical(app$get_value(input = "ImageID"), "kept")
    if (app_name == "MedidoR") app_click_idle(app, "bl_toggle")
    jitter_click()
    expect_length(app$get_value(export = "view")$points$Length_X, 0)
    drag(38, 20, 218, 100)
    state <- app$get_value(export = "view")
    expect_true(state$crop)
    expect_length(state$points$Length_X, 0)
    jitter_click()
    draft <- app$get_value(export = "view")
    expect_pixels(draft$points$Length_X, 128)
    expect_pixels(draft$points$Length_Y, 60)

    collapse()
    app_click_idle(app, "clearBtn")
    app$wait_for_js("$('#shiny-modal #confirm_reset').is(':visible')")
    app$click(selector = "#shiny-modal [data-dismiss='modal']")
    app_wait(app)
    expect_identical(app$get_value(export = "view"), draft)
    app_click_idle(app, "clearBtn")
    app$wait_for_js("$('#shiny-modal #confirm_reset').is(':visible')")
    app_click_idle(app, "confirm_reset")
    cleared <- app$get_value(export = "view")
    expect_length(cleared$points$Length_X, 0)
    expect_false(cleared$crop)
    expect_identical(app$get_value(output = "current_frame_label"),
                     "Current frame: b.png")
    app$stop()
  }
})
