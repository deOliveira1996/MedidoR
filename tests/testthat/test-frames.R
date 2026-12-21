# Frame viewer (Feature 1): directory listing, frame switching and the
# measurement-state reset that guarantees frame traceability.

test_that("list_frame_files lists only images and handles invalid input", {
  wd <- new_temp_workdir("medidor_list_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)

  file.create(file.path(wd, "notes.txt"))
  file.create(file.path(wd, "calib.xlsx"))
  file.create(file.path(wd, "b.JPG"))
  file.create(file.path(wd, "a.png"))
  file.create(file.path(wd, "c.tiff"))
  file.create(file.path(wd, "d.jpeg"))

  frames <- MedidoR:::list_frame_files(wd)
  expect_identical(frames, c("a.png", "b.JPG", "c.tiff", "d.jpeg"))

  expect_identical(MedidoR:::list_frame_files(file.path(wd, "missing")),
                   character())
  expect_identical(MedidoR:::list_frame_files(NA_character_), character())
  expect_identical(MedidoR:::list_frame_files(NULL), character())
  expect_identical(MedidoR:::list_frame_files(character()), character())
})

test_that("frame viewer loads frames, updates identification and resets state", {
  wd <- new_temp_workdir("medidor_frames_")
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)
  old_wd <- getwd()
  on.exit(setwd(old_wd), add = TRUE)

  img <- imager::as.cimg(array(seq(0, 1, length.out = 8 * 8 * 3),
                               dim = c(8, 8, 1, 3)))
  imager::save.image(img, file.path(wd, "frame_a.png"))
  imager::save.image(img * 0.5, file.path(wd, "frame_b.png"))

  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    session$setInputs(path = 1, wd = wd, confirmBtn = 1)

    # Setting the directory auto-loads the first frame when none is loaded
    expect_identical(rv[["current_image_name"]], "frame_a.png")
    expect_identical(output$current_frame_label,
                     "Current frame: frame_a.png")
    expect_false(rv[["crop_status"]])

    # Seed measurement state on frame A
    rv[["length_measurements"]] <- data.frame(Length_X = 1:3, Length_Y = 1:3)
    rv[["width_measurements"]] <- data.frame(Width_X = 1:2, Width_Y = 1:2)
    rv[["crop_status"]] <- TRUE

    # Switching frames resets measurements and identification follows
    session$setInputs(frame_select = "frame_b.png")
    expect_identical(rv[["current_image_name"]], "frame_b.png")
    expect_identical(output$current_frame_label,
                     "Current frame: frame_b.png")
    expect_identical(nrow(rv[["length_measurements"]]), 0L)
    expect_identical(nrow(rv[["width_measurements"]]), 0L)
    expect_false(rv[["crop_status"]])

    # Metadata is preserved across frame switches
    session$setInputs(Species = "Megaptera")
    session$setInputs(frame_select = "frame_a.png")
    expect_identical(rv[["current_image_name"]], "frame_a.png")
    expect_identical(input$Species, "Megaptera")
    expect_identical(rv[["new_imid"]], "frame_a.png")

    # Prev/next navigation walks the directory listing
    session$setInputs(next_frame = 1)
    expect_identical(rv[["current_image_name"]], "frame_b.png")
    session$setInputs(prev_frame = 1)
    expect_identical(rv[["current_image_name"]], "frame_a.png")
  })
})
