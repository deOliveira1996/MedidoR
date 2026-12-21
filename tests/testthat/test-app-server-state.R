# Focused server-state tests for the Shiny apps. These exercise reactive state
# transitions directly with shiny::testServer() instead of through a browser.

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

test_that("MedidoR server gates body length points behind the toggle", {
  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    session$setInputs(app_mode = "morpho", segments = "1")
    rv[["crop_status"]] <- TRUE

    # Clicks before the toggle do not accumulate points
    session$setInputs(plot_click = list(x = 0.5, y = 0.5))
    expect_identical(nrow(rv[["length_measurements"]]), 0L)

    # Toggle ON starts tracing
    session$setInputs(bl_toggle = 1)
    expect_true(rv[["bl_active"]])
    expect_false(rv[["bl_finalized"]])

    # Finalizing with only 2 points is rejected and tracing stays active
    session$setInputs(plot_click = list(x = 1, y = 1))
    session$setInputs(plot_click = list(x = 5, y = 1))
    session$setInputs(bl_toggle = 2)
    expect_true(rv[["bl_active"]])
    expect_false(rv[["bl_finalized"]])
    expect_identical(nrow(rv[["length_measurements"]]), 2L)

    # Points keep accumulating beyond 3 (N is not limited)
    session$setInputs(plot_click = list(x = 10, y = 1))
    session$setInputs(plot_click = list(x = 15, y = 2))
    expect_identical(nrow(rv[["length_measurements"]]), 4L)

    # Toggle OFF finalizes and hands over to the width workflow
    session$setInputs(bl_toggle = 3)
    expect_false(rv[["bl_active"]])
    expect_true(rv[["bl_finalized"]])
    expect_equal(MedidoR:::polyline_length(
      rv[["length_measurements"]]$Length_X,
      rv[["length_measurements"]]$Length_Y
    ), sqrt(16) + sqrt(25) + sqrt(26), tolerance = 1e-9)

    # Width clicks now accumulate (10% interval target: 18)
    session$setInputs(plot_click = list(x = 2, y = 3))
    expect_identical(nrow(rv[["width_measurements"]]), 1L)

    # CLEAR resets the whole body length state
    session$setInputs(confirm_reset = 1)
    expect_false(rv[["bl_active"]])
    expect_false(rv[["bl_finalized"]])
    expect_identical(nrow(rv[["length_measurements"]]), 0L)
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
