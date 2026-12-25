# Frame viewer (Feature 1): directory listing, frame switching and the
# measurement-state reset that guarantees frame traceability.

test_that("frame directory roots are valid and malformed selections are safe", {
  roots <- MedidoR:::frame_directory_roots()
  expect_type(roots, "character")
  expect_true(length(roots) > 0L)
  expect_named(roots)
  expect_true(all(dir.exists(unname(roots))))
  expect_identical(MedidoR:::parse_frame_directory(roots, NULL), character())
})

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
  wd <- new_temp_workdir("medidor_frames_wd_")
  frames_dir <- new_temp_workdir("medidor_frames_images_")
  old_wd <- getwd()
  on.exit(setwd(old_wd), add = TRUE)
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)

  img <- imager::as.cimg(array(seq(0, 1, length.out = 8 * 8 * 3),
                               dim = c(8, 8, 1, 3)))
  imager::save.image(img, file.path(frames_dir, "frame_a.png"))
  imager::save.image(img * 0.5, file.path(frames_dir, "frame_b.png"))

  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    session$setInputs(path = 1, wd = wd, confirmBtn = 1)
    expect_null(rv[["current_image"]])
    expect_length(rv[["frame_files"]], 0L)
    set_frames_directory(frames_dir)

    # Selecting the independent frames directory auto-loads the first frame
    expect_identical(rv[["current_image_name"]], "frame_a.png")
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
    expect_identical(normalizePath(rv[["user_dir"]]), normalizePath(wd))
    expect_identical(normalizePath(rv[["frames_dir"]]), normalizePath(frames_dir))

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

test_that("Calib frame viewer is independent from its spreadsheet directory", {
  wd <- new_temp_workdir("medidor_calib_wd_")
  frames_dir <- new_temp_workdir("medidor_calib_frames_")
  old_wd <- getwd()
  on.exit(setwd(old_wd), add = TRUE)
  on.exit(unlink(wd, recursive = TRUE), add = TRUE)
  on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)

  img <- imager::as.cimg(array(0.7, dim = c(12, 10, 1, 3)))
  imager::save.image(img, file.path(frames_dir, "scale_a.png"))
  imager::save.image(img * 0.4, file.path(frames_dir, "scale_b.png"))

  srv <- load_app_server("Calib")
  shiny::testServer(srv, {
    session$setInputs(path = 1, wd = wd, confirmBtn = 1)
    expect_null(rv[["current_image"]])
    expect_length(rv[["frame_files"]], 0L)
    set_frames_directory(frames_dir)

    expect_identical(normalizePath(rv[["user_dir"]]), normalizePath(wd))
    expect_identical(normalizePath(rv[["frames_dir"]]), normalizePath(frames_dir))
    expect_identical(rv[["current_image_name"]], "scale_a.png")
    rv[["scale_measurements"]] <- data.frame(Length_X = c(1, 2),
                                              Length_Y = c(3, 4))
    rv[["crop_status"]] <- TRUE
    session$setInputs(objL = "2", alt = 10, takeof = 0)
    load_frame(file.path(frames_dir, "scale_b.png"))
    expect_identical(rv[["current_image_name"]], "scale_b.png")
    expect_identical(nrow(rv[["scale_measurements"]]), 0L)
    expect_false(rv[["crop_status"]])
    expect_identical(input$objL, "2")
  })
})

test_that("selecting an empty frames directory clears stale frame state", {
  empty_dir <- new_temp_workdir("medidor_empty_frames_")
  on.exit(unlink(empty_dir, recursive = TRUE), add = TRUE)
  srv <- load_app_server("MedidoR")

  shiny::testServer(srv, {
    rv[["current_image"]] <- imager::as.cimg(array(0.5, dim = c(8, 8, 1, 3)))
    rv[["current_image_name"]] <- "previous.png"
    set_frames_directory(empty_dir)

    expect_identical(rv[["frames_dir"]], normalizePath(empty_dir, winslash = "/"))
    expect_length(rv[["frame_files"]], 0L)
    expect_null(rv[["current_image"]])
    expect_identical(rv[["current_image_name"]], "")
  })
})
