library(shinytest2)

test_that("real zoom drags never measure and expanded views keep their region", {
  root <- new_temp_workdir("viewer_gestures_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  frames <- file.path(root, "frames")
  dir.create(frames)
  image <- imager::as.cimg(array(0.5, dim = c(200, 160, 1, 3)))
  for (name in c("a.png", "b.png")) {
    imager::save.image(image, file.path(frames, name))
  }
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
    mouse <- app$get_chromote_session()$Input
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
    drag <- function(x0, y0, x1, y1) {
      a <- screen_point(x0, y0)
      b <- screen_point(x1, y1)
      mouse$dispatchMouseEvent(type = "mousePressed", x = a$x, y = a$y,
                                button = "left", clickCount = 1)
      for (fraction in seq(0.2, 1, by = 0.2)) {
        mouse$dispatchMouseEvent(
          type = "mouseMoved", x = a$x + fraction * (b$x - a$x),
          y = a$y + fraction * (b$y - a$y), buttons = 1
        )
      }
      mouse$dispatchMouseEvent(type = "mouseReleased", x = b$x, y = b$y,
                                button = "left", clickCount = 1)
      app_wait(app, duration = 800)
    }
    expand <- function() {
      app$click(selector = "#plot_fullscreen")
      app_wait(app, duration = 700)
    }
    collapse <- function() {
      app$run_js("document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true}));")
      app_wait(app, duration = 700)
    }
    drag(20, 20, 180, 140)
    if (app_name == "MedidoR") app_click_idle(app, "bl_toggle")
    expand()
    if (app_name == "MedidoR") {
      expect_true(app$get_js(paste0(
        "(function(){var b=document.getElementById('bl_toggle'),r=b.getBoundingClientRect();",
        "return b.closest('#plot_viewer')!==null && r.top>=0 && r.bottom<=innerHeight;",
        "})()"
      )))
    }
    # Reverse-direction drag after crop is active used to add a point.
    drag(150, 120, 50, 40)
    state <- app$get_value(export = "view")
    expect_length(state$points$Length_X, 0)
    expect_equal(as.numeric(state$x), c(50, 150), tolerance = 0.6)
    expect_equal(as.numeric(state$y), c(120, 40), tolerance = 0.6)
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
    # Brush inside the rotated expanded view, then reopen that smaller region.
    domain <- app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain
    cx <- mean(c(domain$left, domain$right))
    cy <- mean(c(domain$top, domain$bottom))
    drag(cx + 10, cy + 15, cx - 10, cy - 15)
    rotated_zoom <- app$get_value(export = "view")
    expect_length(rotated_zoom$points$Length_X, 0)
    expect_lt(diff(as.numeric(rotated_zoom$y)), 0)
    expect_equal(mean(as.numeric(rotated_zoom$x)), 100, tolerance = 1)
    expect_equal(mean(as.numeric(rotated_zoom$y)), 80, tolerance = 1)
    collapse()
    expand()
    reopened <- app$get_value(export = "view")
    expect_equal(reopened$x, rotated_zoom$x)
    expect_equal(reopened$y, rotated_zoom$y)
    # A click with small hand jitter is still a click, not a zoom.
    count <- if (app_name == "MedidoR") 3L else 1L
    for (i in seq_len(count)) {
      domain <- app$get_value(output = "imagePlot")$coordmap$panels[[1]]$domain
      a <- screen_point(mean(c(domain$left, domain$right)),
                         mean(c(domain$top, domain$bottom)))
      mouse$dispatchMouseEvent(type = "mousePressed", x = a$x, y = a$y,
                                button = "left", clickCount = 1)
      mouse$dispatchMouseEvent(type = "mouseMoved", x = a$x + 2, y = a$y + 1,
                                buttons = 1)
      mouse$dispatchMouseEvent(type = "mouseReleased", x = a$x + 2, y = a$y + 1,
                                button = "left", clickCount = 1)
      app_wait(app, duration = 700)
    }
    state <- app$get_value(export = "view")
    expect_length(state$points$Length_X, count)
    expect_equal(as.numeric(state$points$Length_X), rep(100, count), tolerance = 1)
    expect_equal(as.numeric(state$points$Length_Y), rep(80, count), tolerance = 1)
    if (app_name == "MedidoR") {
      app_click_idle(app, "bl_toggle")
      state <- app$get_value(export = "view")
      expect_false(state$active)
      expect_true(state$finalized)
      app$run_js("$('#shiny-modal .modal-footer button').trigger('click');")
      app_wait(app)
    }
    collapse()
    app_click_idle(app, "reset_view")
    state <- app$get_value(export = "view")
    expect_false(state$crop)
    expect_null(state$x)
    expect_null(state$y)
    expect_equal(state$angle, 0)
    app_click_idle(app, "next_frame")
    expand()
    state <- app$get_value(export = "view")
    expect_length(state$points$Length_X, 0)
    expect_false(state$crop)
    expect_equal(state$angle, 0)
    expect_identical(app$get_value(input = "ImageID"), "kept")
    app$stop()
  }
})
