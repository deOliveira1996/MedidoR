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

app_upload_idle <- function(app, file, duration = 300, timeout = 30000) {
  app$upload_file(file = file, timeout_ = timeout)
  app_wait(app, duration = duration, timeout = timeout)
}

metadata_inputs <- c(
  "Species", "ImageID", "ImageRES", "alt", "laser_alt", "takeof", "score",
  "sw", "flen", "drone", "Date", "obs", "comments", "app_mode", "segments",
  "main_tabs", "save_plot", "alt_data"
)
