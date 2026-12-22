library(shinytest2)

test_that("responsive and expanded plots preserve coordinate mapping in both apps", {
  root <- new_temp_workdir("viewer_layout_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  frames <- file.path(root, "frames")
  dir.create(frames)
  img <- imager::as.cimg(array(0.5, dim = c(200, 160, 1, 3)))
  imager::save.image(img, file.path(frames, "frame.png"))
  for (app_name in c("MedidoR", "Calib")) {
    app_dir <- file.path(root, app_name)
    dir.create(app_dir)
    source_dir <- system.file("shiny-apps", app_name, package = "MedidoR")
    file.copy(list.files(source_dir, full.names = TRUE), app_dir)
    # Read-only test export in the temporary copy; no diagnostic hook ships.
    server_path <- file.path(app_dir, "server.R")
    server_lines <- readLines(server_path)
    server_lines <- append(server_lines, if (app_name == "MedidoR") {
      "shiny::exportTestValues(view_points = list(x = rv$length_measurements$Length_X, y = rv$length_measurements$Length_Y))"
    } else {
      "shiny::exportTestValues(view_points = list(x = rv$scale_measurements$Length_X, y = rv$scale_measurements$Length_Y))"
    }, after = grep("^server <- function", server_lines)[[1]])
    writeLines(server_lines, server_path)
    local_app_support(app_dir)
    app <- AppDriver$new(app_dir, name = paste0("viewer_layout_", app_name),
                          width = 1400, height = 900, load_timeout = 30000)
    on.exit(app$stop(), add = TRUE)
    app_select_frames_dir_idle(app, frames)
    app$set_inputs(plot_brush = list(xmin = 20, xmax = 180,
                                    ymin = 20, ymax = 140),
                   allow_no_input_binding_ = TRUE, wait_ = FALSE)
    app_wait(app, duration = 600)
    app$set_inputs(rotation_angle = 30, wait_ = FALSE)
    app_wait(app, duration = 700)
    if (app_name == "MedidoR") app_click_idle(app, "bl_toggle")
    before <- app$get_value(output = "imagePlot")
    panel <- before$coordmap$panels[[1]]
    expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))
    initial <- app$get_js(paste0(
      "(function(){var p=document.getElementById('imagePlot').getBoundingClientRect(),",
      "v=document.getElementById('plot_viewer').getBoundingClientRect(),",
      "m=document.querySelector('.app-main-scroll').getBoundingClientRect();",
      "return {width:p.width,viewerWidth:v.width,right:p.right,panelRight:m.right};})()"
    ))
    expect_equal(initial$width, initial$viewerWidth, tolerance = 1)
    expect_gte(initial$panelRight - initial$right, 20)
    if (app_name == "MedidoR") {
      bl <- app$get_js(paste0(
        "(function(){var b=document.getElementById('bl_toggle').getBoundingClientRect(),",
        "n=document.getElementById('next_frame').getBoundingClientRect();",
        "return {height:b.height,width:b.width,nextWidth:n.width};})()"
      ))
      expect_gte(bl$height, 44)
      expect_gt(bl$width / bl$nextWidth, 0.8)
      expect_lt(bl$width / bl$nextWidth, 1.3)
    }
    # Same plot binding stays in the DOM; only its available size changes.
    app$click(selector = "#plot_fullscreen")
    app_wait(app, duration = 700)
    expect_true(app$get_js("document.getElementById('plot_fullscreen').getAttribute('aria-pressed')==='true'"))
    expanded <- app$get_value(output = "imagePlot")
    # imager uses a fixed aspect ratio: a wider plot adds blank domain space,
    # but its centre and the underlying image coordinates must not change.
    expanded_domain <- expanded$coordmap$panels[[1]]$domain
    expect_equal(mean(c(expanded_domain$left, expanded_domain$right)),
                  mean(c(panel$domain$left, panel$domain$right)))
    expect_equal(mean(c(expanded_domain$top, expanded_domain$bottom)),
                  mean(c(panel$domain$top, panel$domain$bottom)))
    expect_equal(app$get_value(input = "rotation_angle"), 30)
    expect_gt(app$get_js("document.getElementById('imagePlot').clientWidth"),
              initial$width)

    # A real mouse click at the data-domain centre must yield the same plot
    # coordinates after expansion (rather than reusing stale image dimensions).
    click_centre <- function(plot) {
      p <- plot$coordmap$panels[[1]]
      x <- mean(c(p$range$left, p$range$right))
      y <- mean(c(p$range$top, p$range$bottom))
      app$run_js("document.getElementById('imagePlot').scrollIntoView({block:'center'});")
      point <- app$get_js(sprintf(paste0(
        "(function(){var r=document.querySelector('#imagePlot img').getBoundingClientRect();",
        "return {x:r.left+%f*r.width/%f,y:r.top+%f*r.height/%f};})()"
      ), x, plot$width, y, plot$height))
      browser <- app$get_chromote_session()
      browser$Input$dispatchMouseEvent(type = "mousePressed", x = point$x,
                                       y = point$y, button = "left", clickCount = 1)
      browser$Input$dispatchMouseEvent(type = "mouseReleased", x = point$x,
                                       y = point$y, button = "left", clickCount = 1)
      app_wait(app)
      app$get_value(export = "view_points")
    }
    expanded_click <- click_centre(expanded)
    expect_equal(as.numeric(expanded_click$x), 100, tolerance = 0.5)
    expect_equal(as.numeric(expanded_click$y), 80, tolerance = 0.5)
    app$run_js("document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true}));")
    app_wait(app, duration = 700)
    expect_false(app$get_js("document.querySelector('.plot-viewer').classList.contains('is-expanded')"))
    restored <- app$get_value(output = "imagePlot")
    normal_click <- click_centre(restored)
    expect_length(normal_click$x, 2)
    expect_length(normal_click$y, 2)
    expect_equal(as.numeric(normal_click$x), rep(100, 2), tolerance = 0.5)
    expect_equal(as.numeric(normal_click$y), rep(80, 2), tolerance = 0.5)
    expect_equal(app$get_value(input = "rotation_angle"), 30)
    expect_true(grepl("Area selected", app$get_value(output = "crop_status")$html))

    # Reach the entire sidebar footer, not merely the top of its button.
    footer <- app$get_js(paste0(
      "(function(){var s=document.querySelector('.app-sidebar-scroll');s.scrollTop=s.scrollHeight;",
      "var b=document.getElementById('closeBtn').getBoundingClientRect(),r=s.getBoundingClientRect();",
      "return {bottom:b.bottom,viewportBottom:r.bottom,right:b.right,viewportRight:r.right};})()"
    ))
    expect_lte(footer$bottom, footer$viewportBottom)
    expect_lte(footer$right, footer$viewportRight)
    if (app_name == "MedidoR") {
      app$set_inputs(main_tabs = "Calibration", wait_ = FALSE)
      app_wait(app)
      options <- app$get_js(paste0(
        "(function(){var a=document.getElementById('save_plot').getBoundingClientRect(),",
        "b=document.getElementById('alt_data').getBoundingClientRect();",
        "return {topA:a.top,topB:b.top,leftA:a.left,leftB:b.left};})()"
      ))
      expect_equal(options$topA, options$topB, tolerance = 1)
      expect_gt(options$leftB, options$leftA)
    }
    # Every tab leaves a gutter before the main-panel scrollbar, also on mobile.
    tabs <- if (app_name == "MedidoR") {
      c("Instructions", "Image plot", "Dataframe", "Calibration", "Measured Whales")
    } else {
      c("Instructions", "Image plot", "Dataframe")
    }
    for (width in c(1400, 600)) {
      app$set_window_size(width = width, height = 900)
      app_wait(app)
      for (tab in tabs) {
        app$set_inputs(main_tabs = tab, wait_ = FALSE)
        app_wait(app)
        gutter <- app$get_js(paste0(
          "(function(){var m=document.querySelector('.app-main-scroll'),",
          "p=m.querySelector('.tab-pane.active'),r=m.getBoundingClientRect(),",
          "s=getComputedStyle(m);return {right:r.right-p.getBoundingClientRect().right,",
          "padding:parseFloat(s.paddingRight),horizontalOverflow:m.scrollWidth-m.clientWidth};})()"
        ))
        expect_gte(gutter$right, if (width >= 768) 24 else 16)
        expect_gte(gutter$padding, if (width >= 768) 24 else 16)
        expect_lte(gutter$horizontalOverflow, 1)
      }
    }
    app$stop()
  }
})
