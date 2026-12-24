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

test_that("Calib keeps its dataframe scrollable through CREATE, IMPORT and ADD IN", {
  root <- new_temp_workdir("calib_dataframe_scroll_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  app_dir <- file.path(root, "app")
  dir.create(app_dir)
  source_dir <- system.file("shiny-apps", "Calib", package = "MedidoR")
  expect_true(all(file.copy(list.files(source_dir, full.names = TRUE), app_dir)))
  local_app_support(app_dir)
  path <- file.path(root, "calib.xlsx")
  fixture <- system.file("extdata", "calib_test", package = "MedidoR")
  frames <- new_temp_frame_dir(file.path(fixture, "Calib_15M_1.png"))
  on.exit(unlink(frames, recursive = TRUE), add = TRUE)

  schema <- c("Drone", "Resolution", "ID", "Obs", "Date", "Measured_Date",
              "TO_Alt", "F_Alt", "C_Alt", "Laser_Alt", "OBJ_L", "OBJ_P",
              "sw", "iw", "flen", "imid", "Comments")
  app <- AppDriver$new(app_dir, name = "calib_dataframe_horizontal_scroll",
                       width = 1000, height = 800, load_timeout = 30000)
  on.exit(app$stop(), add = TRUE)
  dismiss_modal <- function() app$run_js("$('#shiny-modal').modal('hide');")
  table_js <- "var el=$('#mTable table').last();"
  table_ready_js <- "el.length && $.fn.dataTable.isDataTable(el)"
  eval_table <- function(js) {
    app$get_js(paste0("(function(){", table_js, "var t=el.DataTable();", js, "})()"))
  }
  expect_table <- function(data, stage) {
    app$set_inputs(main_tabs = "Dataframe", wait_ = FALSE)
    app$wait_for_js(paste0(
      "(function(){", table_js, "return ", table_ready_js,
      " && el.DataTable().page.info().recordsTotal===", nrow(data),
      " && el.DataTable().columns().header().toArray().slice(-1)[0].textContent===",
      encodeString(tail(names(data), 1), quote = "\""), ";})()"
    ), timeout = 30000)
    app_wait(app)
    widget <- eval_table(paste0(
      "var s=t.settings()[0];return {scrollX:s.oScroll.sX,",
      "autoWidth:s.oFeatures.bAutoWidth,serverSide:s.oFeatures.bServerSide,",
      "pageLength:t.page.len(),nowrap:t.table().node().classList.contains('nowrap'),",
      "headers:t.columns().header().toArray().slice(1).map(e=>e.textContent),",
      "rows:t.rows().data().toArray().map(r=>r.slice(1))};"
    ))
    expect_equal(widget[c("scrollX", "autoWidth", "serverSide", "pageLength", "nowrap")],
                 list(scrollX = "100%", autoWidth = TRUE, serverSide = TRUE,
                      pageLength = 11, nowrap = TRUE), info = stage)
    expect_identical(unlist(widget$headers), names(data), info = stage)
    expected_rows <- lapply(seq_len(nrow(data)), function(i) unname(as.list(data[i, ])))
    expect_equal(lapply(widget$rows, as.list), expected_rows,
                 tolerance = 1e-12, info = stage)
  }

  app_click_idle(app, "path")
  app$set_inputs(wd = root, wait_ = FALSE)
  app_click_idle(app, "confirmBtn")
  app_click_idle(app, "create")
  dismiss_modal()
  created <- readxl::read_xlsx(path)
  expect_identical(names(created), schema)
  expect_equal(nrow(created), 0)
  expect_table(created, "CREATE")

  prior <- readxl::read_xlsx(file.path(fixture, "calib.xlsx"), n_max = 1)
  prior$OBJ_P <- 1000.0123456789
  prior$Comments <- "Prior observer's scale measurement and metadata must be retained"
  writexl::write_xlsx(prior, path)
  app_click_idle(app, "import")
  dismiss_modal()
  expect_table(prior, "IMPORT (current)")

  legacy <- prior[, setdiff(schema, "C_Alt")]
  legacy$OBJ_L <- 202
  names(legacy)[match(c("OBJ_P", "OBJ_L", "F_Alt"), names(legacy))] <-
    c("Pixel", "ObjLength", "GPSAlt")
  writexl::write_xlsx(legacy, path)
  legacy_hash <- tools::md5sum(path)
  normalized <- prior[, c(setdiff(schema, c("OBJ_P", "OBJ_L", "F_Alt", "C_Alt")),
                          "OBJ_P", "OBJ_L", "F_Alt", "C_Alt")]
  normalized$OBJ_L <- 2.02
  app_click_idle(app, "import")
  dismiss_modal()
  expect_table(normalized, "IMPORT (legacy)")
  expect_identical(tools::md5sum(path), legacy_hash)

  app_select_frames_dir_idle(app, frames)
  app$set_inputs(objL = "2", ImageID = "new_scale", ImageRES = "4k",
                 sw = "13.2", flen = "8.8", drone = "P4P", alt = 20.65,
                 laser_alt = 0, takeof = 1.5, Date = "2019-08-14",
                 obs = "New observer", comments = "New scale measurement",
                 wait_ = FALSE)
  app_wait(app, duration = 500)
  app$set_inputs(
    plot_brush = list(xmin = 1851.803847202, xmax = 2587.5414925509,
                      ymin = 1002.9866290425, ymax = 1457.6559604379),
    allow_no_input_binding_ = TRUE, wait_ = FALSE
  )
  app_wait(app, duration = 600)
  expect_match(app$get_value(output = "crop_status")$html, "Area selected")
  for (point in list(list(x = 2054.38, y = 1206.52), list(x = 2369.4, y = 1202.8))) {
    app$set_inputs(plot_click = point, allow_no_input_binding_ = TRUE,
                   priority_ = "event", wait_ = FALSE)
    app_wait(app)
  }
  dismiss_modal()
  app_click_idle(app, "saveBtn", duration = 500)
  dismiss_modal()
  saved <- readxl::read_xlsx(path)
  expect_identical(names(saved), names(normalized))
  expect_equal(nrow(saved), 2)
  expect_equal(saved[1, ], normalized, tolerance = 1e-12)
  expect_identical(saved$Comments[2], "New scale measurement")
  expect_equal(saved$OBJ_P[2],
               round(sqrt((2369.4 - 2054.38)^2 + (1202.8 - 1206.52)^2), 2))
  expect_table(saved, "ADD IN")

  # Verify numeric rather than lexicographic ordering using the real DT header.
  pixel_column <- match("OBJ_P", names(saved)) # DT prepends row names at index 0
  sorted <- eval_table(sprintf(paste0(
    "var c=t.column(%d);return new Promise(resolve=>{",
    "$(t.table().node()).one('draw.dt',()=>resolve(c.data().toArray()));",
    "c.header().click();});"
  ), pixel_column))
  expect_equal(unlist(sorted), sort(saved$OBJ_P),
               tolerance = 1e-12)

  for (width in c(1000, 600)) {
    app$set_window_size(width = width, height = 800)
    app_wait(app)
    geometry <- eval_table(paste0(
      "var b=document.querySelector('#mTable .dataTables_scrollBody');",
      "if (!b) return {hasScrollBody:false};",
      # The narrow layout stacks the controls above the table.
      "b.scrollIntoView({block:'center',inline:'nearest',behavior:'instant'});",
      "b.scrollLeft=b.scrollWidth;",
      "var last=b.querySelector('tbody tr td:last-child');",
      "var r=last.getBoundingClientRect(),v=b.getBoundingClientRect();",
      "var p=document.querySelector('.app-main-scroll').getBoundingClientRect();",
      "var hit=document.elementFromPoint((r.left+r.right)/2,(r.top+r.bottom)/2);",
      "return {hasScrollBody:true,scrollWidth:b.scrollWidth,clientWidth:b.clientWidth,",
      "left:b.scrollLeft,lastLeft:r.left,lastRight:r.right,viewportLeft:v.left,",
      "viewportRight:v.left+b.clientLeft+b.clientWidth,",
      "visibleRight:Math.min(p.right,document.documentElement.clientWidth),",
      "hitLast:last.contains(hit),lastText:last.textContent};"
    ))
    expect_true(geometry$hasScrollBody, info = paste("window width", width))
    if (!isTRUE(geometry$hasScrollBody)) next
    expect_gt(geometry$scrollWidth, geometry$clientWidth)
    expect_gt(geometry$left, 0)
    expect_gte(geometry$lastLeft, geometry$viewportLeft - 2)
    expect_lte(geometry$lastRight, geometry$viewportRight + 2)
    expect_lte(geometry$viewportRight, geometry$visibleRight + 2)
    expect_true(geometry$hitLast)
    expect_equal(as.numeric(geometry$lastText), saved$C_Alt[which.min(saved$OBJ_P)])
  }
})
