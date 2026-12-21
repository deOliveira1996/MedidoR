library(shinytest2)

test_that("both apps scroll sidebar and main content independently on desktop", {
  for (app_name in c("MedidoR", "Calib")) {
    app_dir <- system.file("shiny-apps", app_name, package = "MedidoR")
    local_app_support(app_dir)
    app <- AppDriver$new(
      app_dir,
      name = paste0("medidor_scroll_", tolower(app_name)),
      seed = 126,
      height = 900,
      width = 1500,
      load_timeout = 30000
    )
    on.exit(app$stop(), add = TRUE)

    desktop <- app$get_js(paste0(
      "(function(){var s=document.querySelector('.app-sidebar-scroll');",
      "var m=document.querySelector('.app-main-scroll');",
      "return {sideOverflow:getComputedStyle(s).overflowY,",
      "mainOverflow:getComputedStyle(m).overflowY,",
      "sideHeight:s.clientHeight,sideScroll:s.scrollHeight,",
      "mainHeight:m.clientHeight,mainScroll:m.scrollHeight,",
      "bodyOverflow:getComputedStyle(document.body).overflowY};})()"
    ))
    expect_identical(desktop$sideOverflow, "auto")
    expect_identical(desktop$mainOverflow, "auto")
    expect_gt(desktop$sideScroll, desktop$sideHeight)
    expect_gt(desktop$mainScroll, desktop$mainHeight)
    expect_identical(desktop$bodyOverflow, "hidden")

    # Narrow screens stack the panels and return scrolling to the document.
    app$set_window_size(width = 600, height = 800)
    app_wait(app, duration = 300, timeout = 30000)
    mobile <- app$get_js(paste0(
      "(function(){var s=document.querySelector('.app-sidebar-scroll');",
      "var m=document.querySelector('.app-main-scroll');",
      "var side=s.closest('.col-sm-4');var main=m.closest('.col-sm-8');",
      "return {sideOverflow:getComputedStyle(s).overflowY,",
      "mainOverflow:getComputedStyle(m).overflowY,",
      "bodyOverflow:getComputedStyle(document.body).overflowY,",
      "sideTop:side.getBoundingClientRect().top,",
      "mainTop:main.getBoundingClientRect().top};})()"
    ))
    expect_identical(mobile$sideOverflow, "visible")
    expect_identical(mobile$mainOverflow, "visible")
    expect_true(mobile$bodyOverflow %in% c("auto", "visible"))
    expect_gt(mobile$mainTop, mobile$sideTop)
  }
})
