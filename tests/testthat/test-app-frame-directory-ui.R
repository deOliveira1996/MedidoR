library(shinytest2)

test_that("both apps show long selected frame paths in a readable box", {
  root <- new_temp_workdir("directory_ui_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  frames <- file.path(root, "long directory name with spaces",
                      "another long descriptive directory", "image frames")
  dir.create(frames, recursive = TRUE)
  img <- imager::as.cimg(array(0.5, dim = c(16, 16, 1, 3)))
  imager::save.image(img, file.path(frames, "frame.png"))
  for (app_name in c("MedidoR", "Calib")) {
    app_dir <- file.path(root, app_name)
    dir.create(app_dir)
    source_dir <- system.file("shiny-apps", app_name, package = "MedidoR")
    file.copy(list.files(source_dir, full.names = TRUE), app_dir)
    local_app_support(app_dir)
    app <- AppDriver$new(app_dir, name = paste0("directory_ui_", app_name),
                          width = 1000, height = 800, load_timeout = 30000)
    on.exit(app$stop(), add = TRUE)
    app_select_frames_dir_idle(app, frames)
    expect_match(app$get_value(output = "frames_dir_status"),
                 normalizePath(frames, winslash = "/"), fixed = TRUE)
    for (width in c(1000, 600)) {
      app$set_window_size(width = width, height = 800)
      app_wait(app)
      box <- app$get_js(paste0(
        "(function(){var p=document.getElementById('frames_dir_status'),",
        "b=document.getElementById('frames_dir_btn'),s=getComputedStyle(p);",
        "return {height:p.clientHeight,width:p.clientWidth,scrollWidth:p.scrollWidth,",
        "heightButton:b.getBoundingClientRect().height,",
        "select:s.userSelect,wrap:s.whiteSpace};})()"
      ))
      expect_gte(box$height, 60)
      expect_gt(box$width, 250)
      expect_lte(box$scrollWidth, box$width + 1)
      expect_gte(box$heightButton, 44)
      expect_identical(box$select, "text")
      expect_identical(box$wrap, "pre-wrap")
    }
    app$stop()
  }
})
