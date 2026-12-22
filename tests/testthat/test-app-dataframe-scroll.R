library(shinytest2)

test_that("the dataframe widget enables scrolling at its source", {
  path <- tempfile(fileext = ".xlsx")
  on.exit(unlink(path), add = TRUE)
  data <- as.data.frame(setNames(as.list(seq_len(21)),
                                sprintf("Column_%02d", seq_len(21))))
  writexl::write_xlsx(data, path)
  widget <- MedidoR:::update_data_table(path)
  expect_true(widget$x$options$scrollX)
  expect_length(widget$x$data, 22L) # includes DT's row-name column
  expect_identical(names(widget$x$data)[-1], names(data))
  expect_equal(as.data.frame(readxl::read_xlsx(path)), data)
})

test_that("MedidoR exposes all 21 imported columns through horizontal scrolling", {
  root <- new_temp_workdir("dataframe_scroll_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  app_dir <- file.path(root, "app")
  dir.create(app_dir)
  source_dir <- system.file("shiny-apps", "MedidoR", package = "MedidoR")
  file.copy(list.files(source_dir, full.names = TRUE), app_dir)
  local_app_support(app_dir)
  wd <- file.path(root, "data")
  dir.create(wd)
  dir_path <- MedidoR:::get_directory_path(1, wd)
  dir.create(dir_path)
  paths <- MedidoR:::get_file_paths(dir_path, 1)
  data <- as.data.frame(setNames(
    lapply(seq_len(21), function(i) rep(paste("Measurement value", i), 2)),
    sprintf("Measurement_column_%02d", seq_len(21))
  ))
  names(data)[1] <- "cGSD"
  data$cGSD <- c(1.2, 0.005123456789)
  writexl::write_xlsx(data, paths$main)
  writexl::write_xlsx(data, paths$secondary)
  app <- AppDriver$new(app_dir, name = "dataframe_horizontal_scroll",
                        width = 1000, height = 800, load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)
  app_click_idle(app, "path")
  app$set_inputs(wd = wd, segments = "1", wait_ = FALSE)
  app_click_idle(app, "confirmBtn")
  app_click_idle(app, "import")
  app$run_js("$('#shiny-modal').modal('hide');")
  app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
  app$wait_for_js(
    "$('#mTable table').length > 0 && $.fn.dataTable.isDataTable($('#mTable table').last())",
    timeout = 30000
  )
  app_wait(app)
  displayed <- app$get_js(paste0(
    "(function(){var t=$('#mTable table').last().DataTable();",
    "return [t.cell(0,1).render('display'),t.cell(1,1).render('display')];})()"
  ))
  expect_identical(as.character(displayed), c("1.2000", "0.0051"))
  expect_equal(readxl::read_xlsx(paths$secondary)$cGSD, data$cGSD,
                tolerance = 1e-12)
  for (width in c(1000, 600)) {
    app$set_window_size(width = width, height = 800)
    app_wait(app)
    geometry <- app$get_js(paste0(
      "(function(){var t=$('#mTable table').last().DataTable();",
      "t.columns.adjust();var b=document.querySelector('#mTable .dataTables_scrollBody');",
      "b.scrollLeft=b.scrollWidth;var last=b.querySelector('tbody tr td:last-child');",
      "var r=last.getBoundingClientRect(),v=b.getBoundingClientRect();",
      "var p=document.querySelector('.app-main-scroll').getBoundingClientRect();",
      "return {enabled:t.settings()[0].oScroll.sX,columns:t.columns().count(),",
      "headers:t.columns().header().toArray().map(function(e){return e.textContent}),",
      "scrollWidth:b.scrollWidth,clientWidth:b.clientWidth,left:b.scrollLeft,",
      "lastRight:r.right,viewportRight:v.right,panelRight:p.right,",
      "lastText:last.textContent};})()"
    ))
    expect_identical(geometry$enabled, "100%")
    expect_equal(geometry$columns, 22)
    expect_true(all(names(data) %in% unlist(geometry$headers)))
    expect_gt(geometry$scrollWidth, geometry$clientWidth)
    expect_gt(geometry$left, 0)
    expect_lte(geometry$lastRight, geometry$viewportRight + 2)
    expect_lte(geometry$viewportRight, geometry$panelRight + 2)
    expect_identical(geometry$lastText, "Measurement value 21")
  }
})
