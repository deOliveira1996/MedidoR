# Focused server-state tests for the Shiny apps. These exercise reactive state
# transitions directly with shiny::testServer() instead of through a browser.

load_app_server <- function(app) {
  env <- new.env(parent = globalenv())
  sys.source(
    system.file("shiny-apps", app, "server.R", package = "MedidoR"),
    envir = env
  )
  get("server", envir = env)
}

test_that("MedidoR server keeps the combined measurement ID", {
  srv <- load_app_server("MedidoR")
  img <- system.file("extdata", "medidor_test", "example_whale.png",
                     package = "MedidoR")

  shiny::testServer(srv, {
    session$setInputs(
      file = list(name = "example_whale.png", datapath = img,
                  size = 1, type = "image/png"),
      Date = "2022-08-01",
      ImageID = "RW-1",
      alt = 22.5,
      takeof = 0.5,
      ImageRES = "2.7k",
      sw = 6.4,
      flen = 7.6,
      laser_alt = 0,
      drone = "MA2",
      objL = 2,
      score = 1,
      app_mode = "morpho",
      segments = "1"
    )
    expect_identical(rv[["new_id"]], "2022-08-01-RW-1-23")

    rv[["length_measurements"]] <- data.frame(
      Length_X = c(0, 10, 20),
      Length_Y = c(0, 0, 0)
    )
    rv[["width_measurements"]] <- data.frame(Width_X = c(0, 10),
                                             Width_Y = c(0, 0))
    rv[["fw_measurements"]] <- data.frame(Width_X = c(0, 5),
                                          Width_Y = c(0, 0))
    process_measurements()

    expect_identical(rv[["new_id"]], "2022-08-01-RW-1-23")
    expect_equal(rv[["new_bl"]], 20)
    expect_equal(rv[["new_widths"]], 10)
    expect_equal(rv[["new_fw"]], 5)
  })
})

test_that("MedidoR server resets score and save status on reset", {
  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    expect_identical(rv[["new_score"]], "Not assigned")
    expect_false(rv[["click_save"]])

    session$setInputs(score = 1)
    expect_identical(rv[["new_score"]], "Good")
    session$setInputs(score = 2)
    expect_identical(rv[["new_score"]], "Moderate")
    session$setInputs(score = 3)
    expect_identical(rv[["new_score"]], "Bad")
    session$setInputs(score = 4)
    expect_identical(rv[["new_score"]], "Not assigned")

    session$setInputs(score = 1)
    rv[["click_save"]] <- TRUE
    rv[["new_bl"]] <- 42
    session$setInputs(confirm_reset = 1)

    expect_false(rv[["click_save"]])
    expect_identical(rv[["new_score"]], "Not assigned")
    expect_identical(rv[["new_bl"]], numeric())
    expect_identical(rv[["current_free_id"]], character())
  })
})

test_that("MedidoR server clears free measurement state after saving", {
  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    rv[["free_points"]] <- data.frame(x = c(1, 2), y = c(1, 2))
    rv[["new_bl"]] <- 42
    rv[["current_free_id"]] <- "TIP-ROSTRUM"
    rv[["click_save"]] <- TRUE
    rv[["add_status"]] <- FALSE

    session$setInputs(continue_free = 1)
    expect_identical(rv[["free_points"]], data.frame(x = numeric(), y = numeric()))
    expect_identical(rv[["new_bl"]], numeric())
    expect_false(rv[["click_save"]])
    expect_true(rv[["add_status"]])

    rv[["free_points"]] <- data.frame(x = c(3, 4), y = c(3, 4))
    rv[["new_bl"]] <- 7
    rv[["current_free_id"]] <- "MID-GIRTH"
    rv[["click_save"]] <- TRUE
    rv[["add_status"]] <- FALSE

    session$setInputs(finish_free = 1)
    expect_identical(rv[["free_points"]], data.frame(x = numeric(), y = numeric()))
    expect_identical(rv[["new_bl"]], numeric())
    expect_identical(rv[["current_free_id"]], character())
    expect_true(rv[["add_status"]])
  })
})

test_that("Calib server resets save status on reset", {
  srv <- load_app_server("Calib")

  shiny::testServer(srv, {
    expect_false(rv[["click_save"]])
    rv[["click_save"]] <- TRUE
    session$setInputs(confirm_reset = 1)
    expect_false(rv[["click_save"]])
  })
})

test_that("MedidoR server does not mark a failed save as successful", {
  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    session$setInputs(
      app_mode = "morpho",
      segments = "1",
      saveBtn = 1,
      drone = "MA2", ImageRES = "2.7k", obs = "O", Species = "S",
      alt = 20, takeof = 0.5, laser_alt = 0, Date = "2022-01-01",
      score = 1, sw = 6.4, flen = 7.6, comments = "ok"
    )
    rv[["segments"]] <- 1
    rv[["new_bl"]] <- 10
    rv[["new_widths"]] <- 1:9
    rv[["new_fw"]] <- 2
    rv[["main_data"]] <- data.frame(x = 1)
    rv[["main"]] <- tempfile(fileext = ".xlsx")
    rv[["secondary"]] <- tempfile(fileext = ".xlsx")
    rv[["click_save"]] <- FALSE

    expect_false(isTRUE(execute_save()))
    expect_false(rv[["click_save"]])
  })
})

test_that("Calib server does not mark a failed save as successful", {
  srv <- load_app_server("Calib")

  shiny::testServer(srv, {
    rv[["main_data"]] <- data.frame(x = 1)
    rv[["main"]] <- tempfile(fileext = ".xlsx")
    rv[["current_data"]] <- NULL
    rv[["new_objP"]] <- 100
    rv[["click_save"]] <- FALSE
    session$setInputs(
      saveBtn = 1,
      drone = "P4P", ImageRES = "4k", obs = "O", comments = "ok",
      alt = 15, takeof = 1, laser_alt = 0, Date = "2019-08-13"
    )

    expect_false(rv[["click_save"]])
  })
})
