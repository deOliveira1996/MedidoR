test_that("frame changes and resets invalidate pending view events in both apps", {
  root <- new_temp_workdir("frame_isolation_")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  image <- imager::as.cimg(array(0.5, dim = c(40, 30, 1, 3)))
  for (name in c("a.png", "b.png")) {
    imager::save.image(image, file.path(root, name))
  }
  for (app_name in c("MedidoR", "Calib")) {
    shiny::testServer(load_app_server(app_name), {
      session$setInputs(app_mode = "morpho", segments = "1",
                        Date = "2022-01-01", ImageID = "ID",
                        alt = 20, takeof = 0.5, objL = 2)
      set_frames_directory(root)
      session$flushReact()
      rv[["main_data"]] <- data.frame(saved = 123)
      # Even an inconsistent stale angle with crop already FALSE is reset.
      rv[["rotation_angle"]] <- 30
      if (app_name == "MedidoR") {
        rv[["current_free_id"]] <- "old"
        rv[["free_points"]] <- data.frame(x = 5, y = 5)
        rv[["bl_active"]] <- TRUE
        rv[["new_bl"]] <- 9
      } else {
        rv[["new_objP"]] <- 9
      }
      session$setInputs(plot_brush = list(xmin = 5, xmax = 20,
                                          ymin = 5, ymax = 20))
      session$elapse(100)
      step_frame(1)
      session$flushReact()
      session$elapse(500)
      expect_false(rv[["crop_status"]])
      expect_equal(rv[["rotation_angle"]], 0)
      expect_null(rv[["plot_ranges_x"]])
      expect_null(rv[["plot_ranges_y"]])
      expect_identical(rv[["main_data"]], data.frame(saved = 123))
      expect_identical(input$ImageID, "ID")
      expect_equal(input$objL, 2)
      expect_identical(rv[["new_imid"]], "b.png")
      if (app_name == "MedidoR") {
        expect_identical(rv[["current_free_id"]], character())
        expect_equal(nrow(rv[["free_points"]]), 0)
        expect_false(rv[["bl_active"]])
        expect_length(rv[["new_bl"]], 0)
      } else {
        expect_length(rv[["new_objP"]], 0)
      }
      # RESET must also win against a pending brush.
      session$setInputs(plot_brush = list(xmin = 6, xmax = 21,
                                          ymin = 6, ymax = 21))
      session$elapse(100)
      session$setInputs(reset_view = 1)
      session$elapse(500)
      expect_false(rv[["crop_status"]])
      expect_null(rv[["plot_ranges_x"]])
      # A fresh brush still works, but a pending rotation cannot survive CLEAR.
      session$setInputs(plot_brush = list(xmin = 7, xmax = 22,
                                          ymin = 7, ymax = 22))
      session$elapse(500)
      expect_true(rv[["crop_status"]])
      session$setInputs(rotation_angle = 90)
      session$elapse(100)
      session$setInputs(confirm_reset = 1)
      session$elapse(500)
      expect_false(rv[["crop_status"]])
      expect_equal(rv[["rotation_angle"]], 0)
      expect_null(rv[["plot_ranges_x"]])
    })
  }
})
