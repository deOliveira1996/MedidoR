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
    app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
    app_wait(app)
    app_click_idle(app, "frames_dir_btn")
    app$wait_for_js("$('#frames_path_entry').length === 1", timeout = 30000)
    entry <- app$get_js(paste0(
      "(function(){var i=document.getElementById('frames_path_entry'),",
      "b=$('#frames_dir_btn-modal .sF-textChoice ul button')[0],",
      "s=getComputedStyle(i),o=document.querySelector('#frames_dir_btn-modal option');",
      "function rgb(c){return c.match(/[\\d.]+/g).map(Number)}",
      "function bg(e){var c=rgb(getComputedStyle(e).backgroundColor);",
      "if(c.length<4||c[3]===1)return c.slice(0,3);",
      "var p=e.parentElement?bg(e.parentElement):[255,255,255];",
      "return p.map(function(v,j){return c[j]*c[3]+v*(1-c[3])})}",
      "function lum(c){var v=c.map(function(x){x/=255;return x<=0.04045?",
      "x/12.92:Math.pow((x+0.055)/1.055,2.4)});",
      "return v[0]*0.2126+v[1]*0.7152+v[2]*0.0722}",
      "function contrast(e){var f=lum(rgb(getComputedStyle(e).color).slice(0,3)),",
      "b=lum(bg(e));return (Math.max(f,b)+0.05)/(Math.min(f,b)+0.05)}",
      "return {width:i.getBoundingClientRect().width,height:i.getBoundingClientRect().height,",
      "visible:i.getBoundingClientRect().height>0,label:i.labels[0].textContent,",
      "contrast:contrast(i),bgLuminance:lum(bg(i)),optionContrast:contrast(o),",
      "optionBgLuminance:lum(bg(o)),button:b.textContent};})()"
    ))
    expect_true(entry$visible)
    expect_gt(entry$width, 300)
    expect_gte(entry$height, 44)
    expect_match(entry$label, "Paste or type")
    expect_identical(entry$button, "Go to path")
    expect_gte(entry$contrast, 4.5)
    expect_lt(entry$bgLuminance, 0.2)
    expect_gte(entry$optionContrast, 4.5)
    expect_lt(entry$optionBgLuminance, 0.2)
    # Simulate a paste (input event, no keyboard event). The button must enable.
    app$run_js(paste0(
      "$('#frames_path_entry').val(",
      encodeString(normalizePath(frames, winslash = "/"), quote = "\""),
      ").trigger('input');"
    ))
    expect_false(app$get_js(
      "$('#frames_dir_btn-modal .sF-textChoice ul button').prop('disabled')"
    ))
    app$run_js("$('#frames_dir_btn-modal .sF-textChoice ul button').trigger('click');")
    app_wait(app, duration = 600)
    app$run_js("$('#frames_dir_btn-modal #sF-selectButton').trigger('click');")
    app$wait_for_js(
      "$('#current_frame_label').text().indexOf('Current frame:') === 0",
      timeout = 30000
    )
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
        "select:s.userSelect,wrap:s.whiteSpace,",
        "labelColor:getComputedStyle(document.querySelector('label[for=\"frames_dir_status\"]')).color,",
        "frameColor:getComputedStyle(document.getElementById('current_frame_label')).color};})()"
      ))
      expect_gte(box$height, 60)
      expect_gt(box$width, 250)
      expect_lte(box$scrollWidth, box$width + 1)
      expect_gte(box$heightButton, 44)
      expect_identical(box$select, "text")
      expect_identical(box$wrap, "pre-wrap")
      expect_identical(box$labelColor, "rgb(36, 55, 70)")
      expect_identical(box$frameColor, "rgb(36, 55, 70)")
    }
    app$stop()
  }
})
