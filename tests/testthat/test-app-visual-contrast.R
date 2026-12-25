library(shinytest2)

# Inspect rendered colours, including transparent surfaces and disabled opacity,
# rather than locking either app to a particular palette.
visual_contrast_install <- function(app) {
  app$run_js(paste(c(
    "window.visualContrast = (function(){",
    "function rgb(s){var a=s.match(/[\\d.]+/g).map(Number);",
    "if(a.length===3)a.push(1);return a;}",
    "function mix(a,b,opacity){var t=(a.length>3?a[3]:1)*opacity;",
    "return b.map(function(v,i){return a[i]*t+v*(1-t)});}",
    "function lum(a){var c=a.map(function(v){v/=255;",
    "return v<=0.04045?v/12.92:Math.pow((v+0.055)/1.055,2.4)});",
    "return c[0]*0.2126+c[1]*0.7152+c[2]*0.0722;}",
    "function ratio(a,b){var x=lum(a),y=lum(b);",
    "return (Math.max(x,y)+0.05)/(Math.min(x,y)+0.05);}",
    "function probe(el,pseudo){",
    "var chain=[],backdrops=[],e=el,bg=[255,255,255];",
    "while(e){chain.unshift(e);e=e.parentElement;}",
    "chain.forEach(function(n){backdrops.push(bg);",
    "bg=mix(rgb(getComputedStyle(n).backgroundColor),bg,1);});",
    "var s=getComputedStyle(el,pseudo||null),fg=mix(rgb(s.color),bg,",
    "pseudo?Number(s.opacity):1);",
    "for(var i=chain.length-1;i>=0;i--){",
    "var opacity=Number(getComputedStyle(chain[i]).opacity);",
    "fg=mix(fg,backdrops[i],opacity);bg=mix(bg,backdrops[i],opacity);}",
    "var outline=rgb(s.outlineColor),border=rgb(s.borderTopColor),",
    "shadow=s.boxShadow.match(/rgba?\\([^)]+\\)/);",
    "return {text:el.textContent.trim(),contrast:ratio(fg,bg),",
    "foregroundLuminance:lum(fg),backgroundLuminance:lum(bg),",
    "foreground:fg,background:bg,color:s.color,bg:s.backgroundColor,",
    "border:s.borderTopColor,outlineWidth:parseFloat(s.outlineWidth),",
    "outlineStyle:s.outlineStyle,outlineContrast:ratio(mix(outline,bg,1),bg),",
    "borderWidth:parseFloat(s.borderTopWidth),",
    "borderContrast:ratio(mix(border,bg,1),bg),",
    "shadowContrast:shadow?ratio(mix(rgb(shadow[0]),bg,1),bg):1};}",
    "return {probe:probe,ratio:ratio};})();"
  ), collapse = "\n"))
}

visual_contrast_probe <- function(app, selector, pseudo = NULL) {
  app$get_js(paste0(
    "Array.from(document.querySelectorAll(",
    encodeString(selector, quote = "\""), ")).map(function(e){",
    "return window.visualContrast.probe(e,",
    if (is.null(pseudo)) "null" else encodeString(pseudo, quote = "\""),
    ");})"
  ))
}

expect_visual_contrast <- function(app, selector, dark = FALSE,
                                   light = FALSE, pseudo = NULL) {
  samples <- visual_contrast_probe(app, selector, pseudo)
  expect_gt(length(samples), 0, label = selector)
  for (sample in samples) {
    expect_gte(sample$contrast, 4.5,
               label = paste(selector, pseudo, sample$text, "contrast"))
    if (dark) expect_lt(sample$backgroundLuminance, 0.2,
                         label = paste(selector, "dark surface"))
    if (light) {
      expect_gt(sample$backgroundLuminance, 0.7,
                 label = paste(selector, "light surface"))
      expect_lt(sample$foregroundLuminance, 0.1,
                 label = paste(selector, "near-black text"))
    }
  }
  invisible(samples)
}

test_that("both apps render readable selectors, dark directory dialogs and matching guides", {
  root <- new_temp_workdir("visual_contrast_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  empty <- file.path(root, "empty frames")
  dir.create(empty)
  guides <- list()
  for (app_name in c("MedidoR", "Calib")) {
    app_dir <- file.path(root, app_name)
    dir.create(app_dir)
    source_dir <- system.file("shiny-apps", app_name, package = "MedidoR")
    expect_true(all(file.copy(list.files(source_dir, full.names = TRUE), app_dir)))
    local_app_support(app_dir)
    app <- AppDriver$new(app_dir, name = paste0("visual_contrast_", app_name),
                         width = 1000, height = 800, load_timeout = 30000)
    on.exit(app$stop(), add = TRUE)
    visual_contrast_install(app)

    app$set_inputs(main_tabs = "Instructions", wait_ = FALSE)
    app_wait(app)
    guide <- app$get_js(paste0(
      "(function(){var g=document.querySelector('.workflow-guide');",
      "if(!g)return null;var h=g.querySelector('h2'),c=g.querySelector('h3');",
      "function style(e){var s=getComputedStyle(e);return {bg:s.backgroundColor,",
      "padding:s.padding,borderRadius:s.borderRadius,borderLeft:s.borderLeft,",
      "color:s.color,fontSize:s.fontSize,fontWeight:s.fontWeight};}",
      "return {h1:g.querySelectorAll('h1').length,h2:g.querySelectorAll('h2').length,",
      "h3:g.querySelectorAll('h3').length,text:g.textContent,",
      "header:h?style(h.parentElement):null,card:c?style(c.parentElement):null,",
      "heading:h?style(h):null,subheading:c?style(c):null};})()"
    ))
    expect_false(is.null(guide), info = paste(app_name, "workflow guide"))
    if (!is.null(guide)) {
      expect_equal(guide$h1, 0)
      expect_equal(guide$h2, 1)
      expect_gte(guide$h3, 2)
      expect_visual_contrast(app, ".workflow-guide h2, .workflow-guide h3, .workflow-guide li, .workflow-guide p, .workflow-guide strong")
      if (app_name == "Calib") {
        for (content in c("calib.xlsx", "calibration object", "Go to path",
                          "Rotate view", "Expand plot", "RESET", "CLEAR",
                          "Best Practices", "Troubleshooting")) {
          expect_match(guide$text, content, fixed = TRUE)
        }
      }
      guides[[app_name]] <- guide[c("header", "card", "heading", "subheading")]
    }

    # CREATE makes a temporary, empty workbook through the real app workflow.
    wd <- file.path(root, paste0(app_name, "-data"))
    dir.create(wd)
    app_click_idle(app, "path")
    app$set_inputs(wd = wd, wait_ = FALSE)
    app_click_idle(app, "confirmBtn")
    if (app_name == "MedidoR") {
      app$set_inputs(app_mode = "morpho", segments = "1", wait_ = FALSE)
      app_wait(app)
    }
    app_click_idle(app, "create")
    app$run_js("$('#shiny-modal').modal('hide');")
    app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
    app$wait_for_js(
      "document.querySelectorAll('#mTable .dataTables_length select option').length > 0",
      timeout = 30000
    )
    app_wait(app)
    expect_visual_contrast(app,
      "#mTable .dataTables_length select, #mTable .dataTables_length select option",
      light = TRUE)

    app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
    app_wait(app)
    app_click_idle(app, "frames_dir_btn")
    app$wait_for_js(
      "$('#frames_dir_btn-modal').data('currentData') !== undefined && $('#frames_path_entry').length === 1",
      timeout = 30000
    )
    app_wait(app)
    modal <- "#frames_dir_btn-modal "
    for (selector in c(".modal-content", ".modal-header", ".modal-body",
                       ".modal-footer", "select", "option", "#frames_path_entry",
                       "label", ".sF-dirWindow", ".sF-dirInfo h6",
                       ".sF-dirList .sF-file-name > div",
                       ".sF-dirContent.message > div")) {
      expect_visual_contrast(app, paste0(modal, selector), dark = TRUE)
    }
    expect_visual_contrast(app, paste0(modal, ".modal-title, ",
      modal, ".close, ", modal, ".btn"))
    expect_visual_contrast(app, "#frames_path_entry", pseudo = "::placeholder")
    expect_true(app$get_js(
      "$('#frames_dir_btn-modal .sF-textChoice ul button').prop('disabled')"))
    expect_visual_contrast(app, paste0(modal, ".sF-textChoice ul button:disabled"))

    # Real focus and hover, not synthetic classes: keep keyboard/mouse states readable.
    app$run_js("document.getElementById('frames_path_entry').focus();")
    focus <- visual_contrast_probe(app, "#frames_path_entry")[[1]]
    expect_true(
      (focus$outlineWidth >= 2 && focus$outlineStyle != "none" &&
         focus$outlineContrast >= 3) || focus$shadowContrast >= 3 ||
        (focus$borderWidth >= 2 && focus$borderContrast >= 3),
      info = paste(app_name, "visible keyboard focus"))
    cancel_selector <- paste0(modal, "#sF-cancelButton")
    app$run_js(paste0("document.querySelector('", cancel_selector,
      "').scrollIntoView({block:'center'});"))
    app$get_chromote_session()$Input$dispatchMouseEvent(
      type = "mouseMoved", x = 0, y = 0)
    app_wait(app)
    normal <- visual_contrast_probe(app, cancel_selector)[[1]]
    center <- app$get_js(paste0(
      "(function(){var r=document.querySelector('", cancel_selector,
      "').getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2};})()"))
    app$get_chromote_session()$Input$dispatchMouseEvent(
      type = "mouseMoved", x = center$x, y = center$y)
    app_wait(app)
    expect_true(app$get_js(paste0(
      "document.querySelector('", cancel_selector, "').matches(':hover')")),
      info = paste(app_name, "pointer reaches Cancel"))
    hovered <- expect_visual_contrast(app, cancel_selector)[[1]]
    expect_false(identical(normal[c("color", "bg", "border")],
                           hovered[c("color", "bg", "border")]),
                 info = paste(app_name, "visible button hover"))

    app$run_js(paste0(
      "$('#frames_path_entry').val(",
      encodeString(normalizePath(empty, winslash = "/"), quote = "\""),
      ").trigger('input');",
      "$('#frames_dir_btn-modal .sF-textChoice ul button').trigger('click');"))
    app$wait_for_js(
      "$('#frames_dir_btn-modal .sF-dirList .selected').length > 0 && $('#frames_dir_btn-modal .sF-dirContent.message > div').length > 0",
      timeout = 30000
    )
    app_wait(app)
    selected <- expect_visual_contrast(app, paste0(modal,
      ".sF-dirList .selected > .sF-file-name > div"))[[1]]
    surface <- visual_contrast_probe(app, paste0(modal, ".sF-dirWindow"))[[1]]
    difference <- app$get_js(paste0(
      "window.visualContrast.ratio([", paste(selected$background, collapse = ","),
      "],[", paste(surface$background, collapse = ","), "])"))
    expect_gte(difference, 1.5, label = paste(app_name, "selection visibility"))
    expect_visual_contrast(app, paste0(modal, ".sF-dirContent.message > div"),
                           dark = TRUE)
    app$stop()
  }
  expect_length(guides, 2)
  if (length(guides) == 2) expect_equal(guides$Calib, guides$MedidoR)
})
