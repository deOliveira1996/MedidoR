# Shared helpers for hermetic shinytest2 tests.

load_app_server <- function(app) {
  env <- new.env(parent = globalenv())
  sys.source(
    system.file("shiny-apps", app, "server.R", package = "MedidoR"),
    envir = env
  )
  get("server", envir = env)
}

new_temp_workdir <- function(prefix = "medidor_wd_") {
  path <- tempfile(prefix)
  dir.create(path, recursive = TRUE)
  path
}

write_test_calibration <- function(path) {
  altitude <- seq(10, 40, length.out = 30)
  writexl::write_xlsx(data.frame(
    Date = "2022-01-01", OBJ_L = 2,
    OBJ_P = 2 / (0.0005 * altitude + 0.001 + sin(altitude) * 0.0001),
    F_Alt = altitude, TO_Alt = 0.5, Laser_Alt = altitude
  ), path)
  path
}

new_temp_frame_dir <- function(files, prefix = "medidor_frames_") {
  path <- new_temp_workdir(prefix)
  copied <- file.copy(files, path, overwrite = TRUE)
  if (!all(copied)) stop("Could not copy image fixtures into temp frame directory")
  path
}

# Snapshot a small, path-independent slice of the app state. Screenshots are
# disabled because image/plot hashes depend on the R graphics device, and
# file paths are not included because tests run in temporary directories.
expect_app_snapshot <- function(app, input, output) {
  app$expect_values(
    input = input,
    output = output,
    export = FALSE,
    screenshot_args = FALSE
  )
}

# Wait for Shiny to be idle with a timeout generous enough for image plots and
# model calibration. shinytest2's default 4-second timeout is too short for
# rendering large images and caret cross-validation on slow machines.
app_wait <- function(app, duration = 300, timeout = 30000) {
  app$wait_for_idle(duration = duration, timeout = timeout)
}

app_click_idle <- function(app, input, duration = 300, timeout = 30000) {
  app$click(input, timeout_ = timeout)
  app_wait(app, duration = duration, timeout = timeout)
}

app_select_frames_dir_idle <- function(app, path, duration = 300,
                                       timeout = 30000) {
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  app$set_inputs(main_tabs = "Image plot", wait_ = FALSE)
  app_wait(app, duration = duration, timeout = timeout)
  app_click_idle(app, "frames_dir_btn", duration = duration, timeout = timeout)
  app$wait_for_js("$('#frames_dir_btn-modal').length === 1", timeout = timeout)
  app$wait_for_js(
    "$('#frames_dir_btn-modal').data('currentData') !== undefined",
    timeout = timeout
  )

  # Use shinyFiles' typed-path feature so tests can select hermetic tempdirs
  # without relying on the machine's directory tree or native file dialogs.
  path_json <- encodeString(path, quote = "\"")
  app$run_js(paste0(
    "(function(){var m=$('#frames_dir_btn-modal');",
    "m.find('.sF-textChoice').addClass('open');",
    "var i=m.find('.sF-textChoice input');i.val(", path_json,
    ");m.find('.sF-textChoice ul button').prop('disabled',false).trigger('click');})();"
  ))
  app_wait(app, duration = max(500, duration), timeout = timeout)
  app$run_js("$('#frames_dir_btn-modal #sF-selectButton').trigger('click');")
  app$wait_for_js(
    paste0(
      "$('#frames_dir_status').text().indexOf(",
      encodeString(basename(path), quote = "\""), ") >= 0"
    ),
    timeout = timeout
  )
  app$wait_for_js(
    "$('#current_frame_label').text().indexOf('Current frame:') === 0",
    timeout = timeout
  )
  app$wait_for_js(
    "$('#frame_select option:selected').val() !== ''",
    timeout = timeout
  )
}

metadata_inputs <- c(
  "Species", "ImageID", "ImageRES", "alt", "laser_alt", "takeof", "score",
  "sw", "flen", "drone", "Date", "obs", "comments", "app_mode", "segments",
  "main_tabs", "save_plot", "alt_data"
)
