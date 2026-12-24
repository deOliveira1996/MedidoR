library(MedidoR)

options(shiny.maxRequestSize = 50 * 1024^2)

# Define server
server <- function(input, output, session) {

  calib_log <- reactiveVal(data.frame(Timestamp = character(),
                                      Message = character()))

  # Reactive values ----
  rv <- shiny::reactiveValues(
    # Controle de segmentos
    segments = NULL,

    length_measurements = data.frame(Length_X = numeric(),
                                     Length_Y = numeric()),
    width_measurements = data.frame(Width_X = numeric(),
                                    Width_Y = numeric()),
    fw_measurements = data.frame(Width_X = numeric(),
                                 Width_Y = numeric()),

    main_data = NULL,
    current_data = NULL,
    main = NULL,
    secondary = NULL,
    dir_path = NULL,

    user_dir = getwd(),
    current_dir = getwd(),

    new_id = character(),
    new_score = "Not assigned",
    new_date = character(),
    new_f_alt = numeric(),
    new_to_alt = numeric(),
    new_calti = numeric(),
    new_laser_alt = numeric(),
    new_bl = numeric(),
    new_widths = numeric(),
    new_fw = numeric(),
    new_drone = character(),
    new_sw = numeric(),
    new_iw = numeric(),
    new_flen = numeric(),
    new_objL = numeric(),
    new_imid = character(),

    current_image = NULL,
    current_image_name = "",
    current_image_path = "",
    frames_dir = "",
    frame_files = character(),
    crop_status = FALSE,
    rotation_angle = 0,
    view_epoch = 0L,
    add_status = TRUE,
    click_save = FALSE,
    bl_active = FALSE,
    bl_finalized = FALSE,

    img_width = 0,
    img_height = 0,
    plot_ranges_x = NULL,
    plot_ranges_y = NULL,


    calib_path = NULL,
    calib_data = NULL,
    calib_model = NULL,
    calib_train = NULL,

    free_points = data.frame(x = numeric(), y = numeric()),
    current_free_id = character()
  )

  ############################ Path  block ############################

  # Directory handling ----
  shiny::observeEvent(input$path, {
    shiny::showModal(
      shiny::modalDialog(
        title = "Set Working Directory",
        shiny::textInput("wd", "Enter directory path:", value = getwd()),
        footer = tagList(
          shiny::actionButton("confirmBtn", "Confirm", class = "btn-primary"),
          shiny::modalButton("Cancel")
        )
      )
    )
  })

  # Assign segments dynamically
  observeEvent(c(input$segments, input$app_mode), {
    if (input$app_mode == "free") {
      rv$segments <- 3
    } else {
      rv$segments <- input$segments
    }
  })

  # Confirmation  block

  shiny::observeEvent(input$confirmBtn, {
    req(input$wd)
    setwd(input$wd)
    rv$user_dir <- input$wd
    shiny::removeModal()
  })

  # Create  block

  # Data frame management
  shiny::observeEvent(input$create, {
    tryCatch({
      req(rv$user_dir, rv$segments)

      dir_path <- MedidoR:::get_directory_path(rv$segments, rv$user_dir)
      paths <- MedidoR:::get_file_paths(dir_path, rv$segments)

      rv$main <- paths$main
      rv$secondary <- paths$secondary
      rv$dir_path <- dir_path

      if (!dir.exists(dir_path)) {
        dir.create(dir_path)

        if (rv$segments == 3) {
          MedidoR:::create_data_free(path = rv$main, path2 = rv$secondary)
          modal_msg <- "Free measurements dataframe created"
        } else {
          MedidoR:::create_data(
            segments = rv$segments,
            path = rv$main,
            path2 = rv$secondary
          )
          modal_msg <- paste(
            ifelse(rv$segments == 1, "10%", "5%"),
            "interval dataframe created"
          )
        }
        # -------------------------------------

        shiny::showModal(shiny::modalDialog(
          title = "Success",
          modal_msg,
          footer = shiny::modalButton("OK")
        ))

        rv$current_dir <- dir_path

        rv$main_data <- readxl::read_xlsx(path = rv$main, col_names = T)

        output$mTable <- DT::renderDataTable({
          MedidoR:::update_data_table(rv$secondary)
        })

      } else {
        shiny::showModal(
          shiny::modalDialog(
            title = "Info",
            "Dataframe already exists, please IMPORT instead",
            footer = shiny::modalButton("OK")
          )
        )
      }
      return(TRUE)
    }, error = function(e){
      showNotification(paste("Error:", e$message), type = "error")
      return(FALSE)
    })
  })

  # Import  block

  shiny::observeEvent(input$import, {
   tryCatch({
     req(rv$user_dir, rv$segments)
     dir_path <- MedidoR:::get_directory_path(rv$segments, rv$user_dir)
     paths <- MedidoR:::get_file_paths(dir_path, rv$segments)

     rv$main <- paths$main
     rv$secondary <- paths$secondary
     rv$dir_path <- dir_path

     if (file.exists(rv$secondary)) {
       rv$main_data <- readxl::read_xlsx(rv$main)

       shiny::showModal(
         shiny::modalDialog(
           title = "Success",
           "Dataframe imported",
           footer = shiny::modalButton("OK")
         )
       )

       output$mTable <- DT::renderDataTable({
         MedidoR:::update_data_table(rv$secondary)
       })

     } else {
       shiny::showModal(
         shiny::modalDialog(
           title = "Error",
           "Dataframe not found, please CREATE instead",
           footer = shiny::modalButton("OK")
         )
       )
     }
     return(TRUE)
   }, error = function(e) {
     showNotification(paste("Error:", e$message), type = "error")
     return(FALSE)
   })
  })

  shiny::observeEvent(input$score, {
    rv$new_score <- MedidoR:::map_frame_score(input$score)
  })

  ############################ Image block ############################

  # Reset the measurement state when the visible frame changes, so points
  # from one frame are never mixed with another (metadata is preserved).
  reset_measurement_state <- function() {
    rv$length_measurements <- data.frame(Length_X = numeric(),
                                         Length_Y = numeric())
    rv$width_measurements <- data.frame(Width_X = numeric(),
                                        Width_Y = numeric())
    rv$fw_measurements <- data.frame(Width_X = numeric(),
                                     Width_Y = numeric())
    rv$free_points <- data.frame(x = numeric(), y = numeric())
    rv$current_free_id <- character()
    rv$new_bl <- numeric()
    rv$new_widths <- numeric()
    rv$new_fw <- numeric()
    rv$crop_status <- FALSE
    rv$rotation_angle <- 0
    rv$view_epoch <- rv$view_epoch + 1L
    rv$plot_ranges_x <- NULL
    rv$plot_ranges_y <- NULL
    rv$add_status <- TRUE
    rv$click_save <- FALSE
    rv$bl_active <- FALSE
    rv$bl_finalized <- FALSE
    shiny::updateActionButton(
      session, "bl_toggle", label = "Body Length",
      icon = shiny::icon("ruler")
    )
  }

  # Roots are resolved at runtime so newly mounted drives/volumes are visible.
  frame_roots <- MedidoR:::frame_directory_roots
  shinyFiles::shinyDirChoose(
    input, "frames_dir_btn", roots = frame_roots, session = session
  )

  # Load an image from disk into the viewer (never modifies the file).
  load_frame <- function(path) {
    path <- normalizePath(path, winslash = "/", mustWork = TRUE)
    name <- basename(path)
    if (identical(path, rv$current_image_path) &&
        !is.null(rv$current_image)) {
      return(invisible(TRUE))
    }
    img <- tryCatch(
      imager::load.image(path),
      error = function(e) {
        shiny::showNotification(
          paste("Could not load frame:", conditionMessage(e)),
          type = "error", duration = NULL
        )
        NULL
      }
    )
    if (is.null(img)) return(invisible(FALSE))

    reset_measurement_state()
    rv$current_image <- img
    rv$current_image_path <- path
    rv$img_width <- imager::width(img)
    rv$img_height <- imager::height(img)
    rv$current_image_name <- name
    invisible(TRUE)
  }

  notify_body_length_start <- function() {
    if (identical(input$app_mode, "morpho")) {
      shiny::showNotification(
        "Frame changed. Click Body Length above the image to start the new trace.",
        type = "message", duration = 5
      )
    }
  }

  clear_current_frame <- function() {
    reset_measurement_state()
    rv$current_image <- NULL
    rv$current_image_path <- ""
    rv$current_image_name <- ""
    rv$img_width <- 0
    rv$img_height <- 0
  }

  # Choosing a frame directory is independent of the Working Directory used
  # for xlsx outputs. The selected folder is never applied with setwd().
  set_frames_directory <- function(selected_dir) {
    if (length(selected_dir) != 1L || is.na(selected_dir) ||
        !nzchar(selected_dir) || !dir.exists(selected_dir)) {
      shiny::showNotification("Select a valid frames directory.",
                              type = "error", duration = 4)
      return(invisible(FALSE))
    }

    selected_dir <- normalizePath(selected_dir, winslash = "/", mustWork = TRUE)
    rv$frames_dir <- selected_dir
    files <- MedidoR:::list_frame_files(selected_dir)
    rv$frame_files <- files

    if (length(files) == 0L) {
      clear_current_frame()
      shiny::updateSelectInput(
        session, "frame_select", choices = c("No frames found" = ""),
        selected = ""
      )
      shiny::showNotification(
        "No supported image frames were found in that directory.",
        type = "warning", duration = 4
      )
      return(invisible(TRUE))
    }

    load_frame(file.path(selected_dir, files[[1]]))
    shiny::updateSelectInput(
      session, "frame_select",
      choices = stats::setNames(files, files), selected = files[[1]]
    )
    invisible(TRUE)
  }

  shiny::observeEvent(input$frames_dir_btn, {
    selected_dir <- MedidoR:::parse_frame_directory(
      frame_roots(), input$frames_dir_btn
    )
    set_frames_directory(selected_dir)
  }, ignoreInit = TRUE)

  output$frames_dir_status <- shiny::renderText({
    if (!nzchar(rv$frames_dir)) return("No frames directory selected.")
    if (length(rv$frame_files) == 0L) {
      return(paste("No supported frames in:", rv$frames_dir))
    }
    paste("Frames directory:", rv$frames_dir)
  })

  # Frame viewer: select a frame from the selected frames directory.
  shiny::observeEvent(input$frame_select, {
    sel <- input$frame_select
    req(sel, nzchar(sel), rv$frames_dir)
    path <- file.path(rv$frames_dir, sel)
    req(file.exists(path))
    previous_path <- rv$current_image_path
    loaded <- load_frame(path)
    if (isTRUE(loaded) && !identical(previous_path, rv$current_image_path)) {
      notify_body_length_start()
    }
  }, ignoreInit = TRUE)

  # Frame viewer: previous/next navigation
  step_frame <- function(step) {
    files <- rv$frame_files
    if (length(files) == 0L || !nzchar(rv$frames_dir)) {
      shiny::showNotification("Select a frames directory first.",
                              type = "message", duration = 2)
      return(invisible(NULL))
    }
    idx <- match(rv$current_image_name, files)
    if (is.na(idx)) {
      idx <- if (step > 0) 0L else length(files) + 1L
    }
    new_idx <- idx + step
    if (new_idx < 1L || new_idx > length(files)) {
      shiny::showNotification("No more frames in this direction.",
                              type = "message", duration = 1.5)
      return(invisible(NULL))
    }
    previous_path <- rv$current_image_path
    loaded <- load_frame(file.path(rv$frames_dir, files[[new_idx]]))
    if (isTRUE(loaded) && !identical(previous_path, rv$current_image_path)) {
      notify_body_length_start()
    }
    shiny::updateSelectInput(session, "frame_select",
                             selected = files[[new_idx]])
    invisible(NULL)
  }

  shiny::observeEvent(input$prev_frame, step_frame(-1), ignoreInit = TRUE)
  shiny::observeEvent(input$next_frame, step_frame(1), ignoreInit = TRUE)

  # Traceability label: always shows the frame currently displayed.
  output$current_frame_label <- shiny::renderText({
    if (is.null(rv$current_image) || !nzchar(rv$current_image_name)) {
      return("No frame loaded.")
    }
    paste("Current frame:", rv$current_image_name)
  })

  # Crop  block

  # Reactive zoom: brushing the plot zooms immediately (no extra click).
  # Debounced so large images do not re-render on every brush movement.
  # Capture the view that produced the event, not the view at debounce expiry.
  # Reading the epoch inside eventReactive is isolated: resetting the view
  # invalidates pending events without replaying the previous input.
  brush_event <- shiny::eventReactive(input$plot_brush, {
    list(brush = input$plot_brush, epoch = rv$view_epoch,
         transform = view_transform())
  }, ignoreNULL = FALSE)
  zoom_brush <- shiny::debounce(brush_event, 300)

  shiny::observeEvent(zoom_brush(), {
    req(rv$current_image)
    event <- zoom_brush()
    req(identical(event$epoch, rv$view_epoch))
    # Once the view is zoomed, further brushes are ignored: only RESET
    # restores the full image and re-enables zooming.
    req(!isTRUE(rv$crop_status))
    b <- event$brush
    req(b$xmin, b$xmax, b$ymin, b$ymax)

    transform <- event$transform
    # Always inverse-map the brush to original image coordinates for
    # the visual preview, while preserving normalized ranges for
    # the underlying measurement logic.
    if (!is.null(transform)) {
      corners <- transform$inverse(
        c(b$xmin, b$xmax, b$xmin, b$xmax),
        c(b$ymin, b$ymin, b$ymax, b$ymax)
      )
      rv$plot_ranges_x <- range(corners$x)
      rv$plot_ranges_y <- rev(range(corners$y))
    } else {
      rv$plot_ranges_x <- c(b$xmin, b$xmax)
      rv$plot_ranges_y <- c(b$ymax, b$ymin)
    }
    rv$crop_status <- TRUE
    rv$view_epoch <- rv$view_epoch + 1L
  }, ignoreInit = TRUE)

  # RESET restores the full view of the image
  shiny::observeEvent(input$reset_view, {
    rv$view_epoch <- rv$view_epoch + 1L
    rv$rotation_angle <- 0
    rv$crop_status <- FALSE
    rv$plot_ranges_x <- NULL
    rv$plot_ranges_y <- NULL
    shiny::showNotification("View reset to full image.",
                            type = "message", duration = 2)
  }, ignoreInit = TRUE)

  # Rotation: the angle is only meaningful while an area is selected, so it
  # resets whenever the view returns to the full image (RESET, new frame,
  # new image and confirm reset all clear crop_status).
  shiny::observeEvent(rv$crop_status, {
    if (!isTRUE(rv$crop_status)) {
      rv$rotation_angle <- 0
    }
  }, ignoreInit = TRUE)

  # Debounced rotation input: the slider only exists while crop_status is
  # TRUE, and the angle is applied in memory to the cropped view only.
  rotation_event <- shiny::eventReactive(input$rotation_angle, {
    list(angle = input$rotation_angle, epoch = rv$view_epoch)
  }, ignoreNULL = FALSE)
  rotation_angle_in <- shiny::debounce(rotation_event, 300)

  shiny::observeEvent(rotation_angle_in(), {
    req(rv$crop_status)
    event <- rotation_angle_in()
    req(identical(event$epoch, rv$view_epoch))
    angle <- event$angle
    req(is.numeric(angle), length(angle) == 1L, is.finite(angle))
    rv$rotation_angle <- max(-180, min(180, angle))
    rv$view_epoch <- rv$view_epoch + 1L
  }, ignoreInit = TRUE)

  # UI feedback for crop state
  output$crop_status <- shiny::renderUI({
    req(rv$current_image)
    if (!rv$crop_status == TRUE) {
      div(
        class = "alert alert-info",
        "Step 1: Select the area of interest by dragging a box on the image (the view zooms automatically)"
      )
    } else {
      div(class = "alert alert-success",
          "Area selected!")
    }
  })

  # Rotation control: rendered only once an area of interest is selected.
  # The slider always appears at 0 degrees (the angle resets with crop_status).
  output$rotation_control <- shiny::renderUI({
    req(isTRUE(rv$crop_status))
    shiny::sliderInput(
      inputId = "rotation_angle",
      label = "Rotate view (degrees)",
      min = -180, max = 180, value = 0, step = 1,
      width = "100%"
    )
  })

  ############################ Image plot  block ############################

  # Rotated view of the cropped region: NULL whenever no rotation applies.
  # Only evaluated when a rotation is actually active, so coordinate mapping
  # (clicks, brushes) never depends on the rendered image being available.
  rotated_view <- shiny::reactive({
    angle <- rv$rotation_angle
    if (!isTRUE(rv$crop_status) || is.null(rv$plot_ranges_x) ||
        is.null(angle) || !is.finite(angle) || angle == 0) {
      return(NULL)
    }
    req(rv$current_image)

    xi <- MedidoR:::crop_indices(rv$plot_ranges_x, rv$img_width)
    yi <- MedidoR:::crop_indices(rv$plot_ranges_y, rv$img_height)
    raw <- as.array(rv$current_image)[xi, yi, 1, , drop = FALSE]
    display <- imager::imrotate(imager::as.cimg(raw), angle)
    list(image = display, xi = xi, yi = yi, angle = angle)
  })

  # Transform from original image coordinates to display coordinates.
  # NULL (identity) unless the view is rotated.
  view_transform <- shiny::reactive({
    view <- rotated_view()
    if (is.null(view)) {
      return(NULL)
    }
    dims <- dim(view$image)
    MedidoR:::display_transform(view$xi, view$yi, view$angle,
                                dims[[1]], dims[[2]])
  })

  # Display image plus transform, for the plot renderer.
  view_state <- shiny::reactive({
    req(rv$current_image)
    view <- rotated_view()
    list(
      image = if (is.null(view)) rv$current_image else view$image,
      transform = view_transform()
    )
  })

  # Map stored original coordinates into the current display coordinates.
  map_points <- function(x, y) {
    transform <- view_transform()
    if (is.null(transform)) {
      list(x = x, y = y)
    } else {
      transform$forward(x, y)
    }
  }

  # Measurement line drawer functions

  process_measurements <- function() {
    coords <- rv$width_measurements

    # Garantir que há um número par de pontos
    if (nrow(coords) %% 2 != 0) {
      showNotification("Odd number of stitches for widths!", type = "error")
      return()
    }

    widths <- MedidoR:::pairwise_distances(coords$Width_X, coords$Width_Y)
    rv$new_widths <- widths[1:(length(widths))]
    rv$new_fw <- as.numeric(
      MedidoR:::pairwise_distances(rv$fw_measurements$Width_X,
                                   rv$fw_measurements$Width_Y)[1]
    )
    rv$new_date = input$Date
    rv$new_f_alt = input$alt
    rv$new_to_alt = input$takeof
    rv$new_calti = input$alt + input$takeof
    rv$new_laser_alt = input$laser_alt
    rv$new_bl = MedidoR:::polyline_length(
      rv$length_measurements$Length_X,
      rv$length_measurements$Length_Y
    )
  }

  #  Length measurements: body polyline + perpendicular width guides
  #  distributed along the arc length (works for any number of BL points).
  draw_measurement_lines <- function() {
    req(rv$current_image, rv$length_measurements, rv$segments)

    lp <- rv$length_measurements
    if (nrow(lp) < 3)
      return()

    x <- lp$Length_X
    y <- lp$Length_Y

    # Main lines: the full body polyline
    main_pts <- map_points(x, y)
    graphics::lines(main_pts$x, main_pts$y, col = "red", lwd = 1.65)

    # Interval parameters (unchanged: 9 guides at 10%, 19 at 5%)
    intervals <- ifelse(rv$segments == 1, 9, 19)

    total_length <- MedidoR:::polyline_length(x, y)

    perps <- MedidoR:::perpendiculars_along_polyline(x, y, intervals)
    half_length <- total_length

    for (i in seq_len(intervals)) {
      offset_x <- perps[i, "nx"] * half_length
      offset_y <- perps[i, "ny"] * half_length

      # Draw perpendicular lines (endpoints mapped to display coordinates)
      ends <- map_points(
        c(perps[i, "x"] - offset_x, perps[i, "x"] + offset_x),
        c(perps[i, "y"] - offset_y, perps[i, "y"] + offset_y)
      )
      graphics::segments(
        ends$x[1],
        ends$y[1],
        ends$x[2],
        ends$y[2],
        col = "#FF7518",
        lty = "dashed",
        lwd = 1.1
      )
    }
  }

  # Width measurements
  handle_width_measurement <- function(x, y) {
    target <- ifelse(rv$segments == 1, 18, 38)

    if (nrow(rv$width_measurements) < target) {
      rv$width_measurements <- rbind(rv$width_measurements,
                                     data.frame(Width_X = x, Width_Y = y))
    }

    if (nrow(rv$width_measurements) == target) {
      MedidoR:::show_measurement_modal("Width measurements completed. Take Fluke width.")
    }
  }

  # Fluke measurements
  handle_fluke_measurements <- function(x, y) {
    if (nrow(rv$fw_measurements) < 2) {
      rv$fw_measurements <- rbind(rv$fw_measurements,
                                  data.frame(Width_X = x, Width_Y = y))
    }

    if (nrow(rv$fw_measurements) == 2) {
      MedidoR:::show_measurement_modal("Measurements complete")
      process_measurements()
    }
  }

  # --- Free Measurement Logic ---
  shiny::observeEvent(input$new_free_measure, {
    shiny::showModal(shiny::modalDialog(
      title = "New Free Measurement",
      shiny::textInput("free_measure_id", "Enter Measurement Name/ID (e.g., Pectoral_Fin):"),
      footer = shiny::tagList(
        shiny::actionButton("start_free_measure", "Confirm", class = "btn-primary"),
        shiny::modalButton("Cancel")
      )
    ))
  })

  shiny::observeEvent(input$start_free_measure, {
    req(input$free_measure_id)
    rv$current_free_id <- input$free_measure_id
    rv$free_points <- data.frame(x = numeric(), y = numeric())
    shiny::removeModal()
  })

  # Rendering plot
  output$imagePlot <- shiny::renderPlot({
    req(rv$current_image, rv$segments)
    view <- view_state()

    if (rv$crop_status == TRUE) {
      if (is.null(view$transform)) {
        plot(
          rv$current_image,
          xlim = rv$plot_ranges_x,
          ylim = rv$plot_ranges_y,
          main = rv$current_image_name,
          axes = T
        )
      } else {
        # Rotated view of the cropped region (in-memory only)
        plot(view$image, main = rv$current_image_name, axes = T)
      }

      if (nrow(rv$length_measurements) > 0) {
        pts <- map_points(rv$length_measurements$Length_X,
                          rv$length_measurements$Length_Y)
        graphics::points(pts$x,
                         pts$y,
                         col = "red",
                         cex = 1.65,
                         lwd = 1.1)
      }

      if (nrow(rv$width_measurements) > 0) {
        pts <- map_points(rv$width_measurements$Width_X,
                          rv$width_measurements$Width_Y)
        graphics::points(
          pts$x,
          pts$y,
          col = "yellow",
          pch = 4,
          cex = 2.2,
          lwd = 1.1
        )
      }

      if (nrow(rv$fw_measurements) > 0) {
        pts <- map_points(rv$fw_measurements$Width_X,
                          rv$fw_measurements$Width_Y)

        graphics::points(
          pts$x,
          pts$y,
          col = "purple3",
          pch = 4,
          cex = 2.2,
          lwd = 1.1
        )

        graphics::segments(
          pts$x[1],
          pts$y[1],
          pts$x[2],
          pts$y[2],
          col = "purple",
          lwd = 1.65
        )
      }

      if (isTRUE(rv$bl_active) && nrow(rv$length_measurements) > 1) {
        # Live preview of the body polyline while tracing
        pts <- map_points(rv$length_measurements$Length_X,
                          rv$length_measurements$Length_Y)
        graphics::lines(pts$x,
                        pts$y,
                        col = "red",
                        lwd = 1.65)
      }

      if (isTRUE(rv$bl_finalized)) {
        draw_measurement_lines()
      }
    } else {
      plot(rv$current_image, main = "Select area of interest", axes = T)
    }

    if (input$app_mode == "free" && nrow(rv$free_points) > 0) {
      fp <- map_points(rv$free_points$x, rv$free_points$y)
      graphics::points(fp$x, fp$y, col = "cyan", pch = 16, cex = 1.65)
      if (nrow(rv$free_points) > 1) {
        graphics::lines(fp$x, fp$y, col = "cyan", lwd = 2.2)
      }
    }
  })

  ############################ Plot click  block ############################
  # Measurement handling ----
  shiny::observeEvent(input$plot_click, {
    req(rv$crop_status)

    # Display coordinates are mapped back to original image coordinates so
    # stored measurements (and iw) never depend on zoom or rotation.
    transform <- view_transform()
    if (is.null(transform)) {
      click_x <- input$plot_click$x
      click_y <- input$plot_click$y
    } else {
      pt <- transform$inverse(input$plot_click$x, input$plot_click$y)
      click_x <- pt$x
      click_y <- pt$y
    }

    if (input$app_mode == "free") {
      if (length(rv$current_free_id) > 0 && rv$current_free_id != "") {
        rv$free_points <- rbind(rv$free_points, data.frame(x = click_x, y = click_y))

        if (nrow(rv$free_points) > 1) {
          rv$new_bl <- MedidoR:::polyline_length(rv$free_points$x,
                                                rv$free_points$y)
          rv$add_status <- FALSE      # Libera o botão ADD-IN

          shiny::showNotification(
            sprintf("Points: %d | Total Length: %.2f pixels", nrow(rv$free_points), rv$new_bl),
            type = "message",
            duration = 2
          )
        }
      } else {
        shiny::showNotification("Please click 'New Measurement' first to assign an ID.", type = "warning")
      }
    } else {
      if (isTRUE(rv$bl_active)) {
        # Body Length ON: accumulate points (unlimited, > 2 to finalize)
        rv$length_measurements <- rbind(
          rv$length_measurements,
          data.frame(
            Length_X = click_x,
            Length_Y = click_y
          )
        )
        shiny::showNotification(
          sprintf("Body Length points: %d", nrow(rv$length_measurements)),
          type = "message",
          duration = 1.5
        )
      } else if (isTRUE(rv$bl_finalized)) {
        # Width/fluke phase (unchanged behavior after BL finalization)
        target <- ifelse(rv$segments == 1, 18, 38)
        if (nrow(rv$width_measurements) < target) {
          handle_width_measurement(click_x, click_y)
        } else {
          handle_fluke_measurements(click_x, click_y)
          rv$add_status <- FALSE
        }
      } else {
        shiny::showNotification(
          "Click 'Body Length' to start tracing the body.",
          type = "warning",
          duration = 2
        )
      }
    }
  })

  ############################ Body Length toggle block ############################
  # Single button toggles the BL tracing state: ON accumulates points
  # (> 2 required, unlimited count), OFF finalizes and hands over to the
  # pre-existing width/fluke workflow.
  shiny::observeEvent(input$bl_toggle, {
    if (!isTRUE(rv$bl_active)) {
      if (isTRUE(rv$bl_finalized) && nrow(rv$width_measurements) > 0) {
        shiny::showNotification(
          "Width measurement in progress: finish it or click CLEAR first.",
          type = "warning",
          duration = 3
        )
        return(NULL)
      }
      rv$length_measurements <- data.frame(Length_X = numeric(),
                                           Length_Y = numeric())
      rv$bl_active <- TRUE
      rv$bl_finalized <- FALSE
      shiny::updateActionButton(
        session, "bl_toggle", label = "Body Length [ON]",
        icon = shiny::icon("ruler")
      )
      shiny::showNotification(
        "Body Length ON: click points along the body (more than 2), then click the button again to finish.",
        type = "message",
        duration = 4
      )
    } else {
      n <- nrow(rv$length_measurements)
      if (n <= 2) {
        shiny::showNotification(
          sprintf("Body Length needs more than 2 points (currently %d).", n),
          type = "error",
          duration = 3
        )
        return(NULL)
      }
      rv$bl_active <- FALSE
      rv$bl_finalized <- TRUE
      shiny::updateActionButton(
        session, "bl_toggle", label = "Body Length [DONE]",
        icon = shiny::icon("ruler")
      )
      MedidoR:::show_measurement_modal("Length measurements completed. Take widths.")
      shiny::showModal(
        shiny::modalDialog(
          title = "Measurement Progress",
          HTML(
            "<b>Length measurement complete!</b><br>
             Click along the perpendicular lines to measure widths."
          ),
          footer = shiny::modalButton("Continue"),
          easyClose = TRUE
        )
      )
    }
  }, ignoreInit = TRUE)

  shiny::observe({
    req(rv$current_image)

    if (rv$add_status == TRUE) {
      shiny::updateActionButton(session, "saveBtn", disabled = TRUE)
    } else {
      shiny::updateActionButton(session, "saveBtn", disabled = FALSE)
    }

    rv$new_res = as.character(input$ImageRES)
    rv$new_iw = as.numeric(rv$img_width)
    rv$new_sw = as.numeric(input$sw)
    rv$new_flen = as.numeric(input$flen)
    calti_val <- as.numeric(input$alt) + as.numeric(input$takeof)
    rv$new_id = MedidoR:::build_measurement_id(input$Date, input$ImageID,
                                              calti_val)
    rv$new_date = as.character(input$Date)
    rv$new_f_alt = as.numeric(input$alt)
    rv$new_to_alt = as.numeric(input$takeof)
    rv$new_calti = calti_val
    rv$new_laser_alt = as.numeric(input$laser_alt)
    rv$new_drone = as.character(input$drone)
    rv$new_objL = as.numeric(input$objL)
    rv$new_imid = as.character(rv$current_image_name)
  })

  ############################ Save  block ############################

  # Create New Entry function
  create_new_entry <- function(segments) {
    req(input$saveBtn)

    MedidoR:::build_morpho_entry(
      segments = segments,
      drone = input$drone,
      resolution = input$ImageRES,
      id = rv$new_id,
      observer = input$obs,
      species = input$Species,
      date = rv$new_date,
      measured_date = format(as.POSIXct(Sys.time()), "%Y-%m-%d %H:%M:%S"),
      to_alt = rv$new_to_alt,
      f_alt = rv$new_f_alt,
      c_alt = rv$new_calti,
      laser_alt = rv$new_laser_alt,
      frame_score = rv$new_score,
      sw = rv$new_sw,
      iw = rv$new_iw,
      flen = rv$new_flen,
      imid = rv$new_imid,
      comments = input$comments,
      bl = rv$new_bl,
      widths = rv$new_widths,
      fw = rv$new_fw
    )
  }

  # Save data function
  save_data <- function(new_entry) {
    tryCatch({

      rv$main_data <- readxl::read_xlsx(rv$main, col_names = T) |>
        dplyr::mutate(
          dplyr::across(c(F_Alt, TO_Alt, C_Alt, Laser_Alt, sw, iw, flen,
                          BL, starts_with("WD_"),
                          cGSD, EstLength), as.numeric),
          dplyr::across(c(Drone, Obs, Species, Date, Measured_Date, ID,
                          Frame_Score, Comments, Resolution, imid), as.character)
        )

      rv$current_data <- dplyr::bind_rows(rv$main_data, new_entry)

      writexl::write_xlsx(rv$current_data, rv$main)

      filtered_data <- MedidoR::dtfilter(rv$current_data)

      writexl::write_xlsx(x = filtered_data, path = rv$secondary)

      rv$add_status <- TRUE

      shiny::showModal(
        modalDialog(
          title = "Saved",
          "Measurements stored successfully",
          footer = modalButton("OK")
        )
      )
      return(TRUE)
    }, error = function(e) {
      showNotification(paste("Error when saving:", e$message), type = "error")
      return(FALSE)
    })
  }

  # ==========================================
  # Save system ----
  # ==========================================

  execute_save <- function() {
    tryCatch({
      req(rv$main_data)

      if (input$app_mode == "free") {
        req(rv$new_bl, rv$current_free_id)

        new_entry <- MedidoR:::build_free_entry(
          drone = input$drone,
          resolution = input$ImageRES,
          id = rv$new_id,
          observer = input$obs,
          species = input$Species,
          date = rv$new_date,
          measured_date = format(as.POSIXct(Sys.time()), "%Y-%m-%d %H:%M:%S"),
          to_alt = rv$new_to_alt,
          f_alt = rv$new_f_alt,
          c_alt = rv$new_calti,
          laser_alt = rv$new_laser_alt,
          frame_score = rv$new_score,
          sw = rv$new_sw,
          iw = rv$new_iw,
          flen = rv$new_flen,
          imid = rv$new_imid,
          measurement_id = rv$current_free_id,
          pixel = rv$new_bl,
          comments = input$comments
        )

        rv$main_data <- readxl::read_xlsx(rv$main, col_names = TRUE) |>
          dplyr::mutate(
            dplyr::across(c(TO_Alt, F_Alt, C_Alt, Laser_Alt, sw, iw, flen, Pixel,
                            cGSD, EstLength), as.numeric),
            dplyr::across(c(Drone, Resolution, ID, Obs, Species, Date, Measured_Date,
                            Frame_Score, imid, Segments, Comments), as.character)
          )

        rv$current_data <- dplyr::bind_rows(rv$main_data, new_entry)
        writexl::write_xlsx(rv$current_data, rv$main)
        writexl::write_xlsx(rv$current_data, rv$secondary) # Estrutura plana

        rv$main_data <- rv$current_data
        rv$click_save <- TRUE

        shiny::showModal(shiny::modalDialog(
          title = "Measurement Saved",
          "Would you like to continue collecting free measurements on this image or finish?",
          footer = shiny::tagList(
            shiny::actionButton("continue_free", "Continue"),
            shiny::actionButton("finish_free", "Finish")
          ),
          easyClose = FALSE
        ))

      } else {
        # Rotina para Morphometrics
        new_entry <- create_new_entry(rv$segments)
        if (!isTRUE(save_data(new_entry = new_entry))) {
          return(FALSE)
        }
        rv$click_save <- TRUE
      }

      output$mTable <- DT::renderDataTable({ MedidoR:::update_data_table(rv$secondary) })
      return(TRUE)

    }, error = function(e) {
      shiny::showNotification(paste("Error when saving:", e$message), type = "error")
      return(FALSE)
    })
  }

  shiny::observeEvent(input$saveBtn, {

    missing_fields <- c()
    if (MedidoR:::is_empty_value(input$Species)) missing_fields <- c(missing_fields, "Species name")
    if (MedidoR:::is_empty_value(input$ImageID)) missing_fields <- c(missing_fields, "Image-ID")
    if (MedidoR:::is_empty_value(input$ImageRES)) missing_fields <- c(missing_fields, "Image Resolution")
    if (MedidoR:::is_empty_value(input$alt)) missing_fields <- c(missing_fields, "Flight Altitude")
    if (MedidoR:::is_empty_value(input$laser_alt)) missing_fields <- c(missing_fields, "Laser Altitude")
    if (MedidoR:::is_empty_value(input$Date)) missing_fields <- c(missing_fields, "Date")
    if (MedidoR:::is_empty_value(input$obs)) missing_fields <- c(missing_fields, "Observer")
    if (MedidoR:::is_empty_value(input$sw)) missing_fields <- c(missing_fields, "Sensor width (sw)")
    if (MedidoR:::is_empty_value(input$flen)) missing_fields <- c(missing_fields, "Focal length (flen)")
    if (MedidoR:::is_empty_value(input$drone)) missing_fields <- c(missing_fields, "Drone model")

    if (length(missing_fields) > 0) {
      shiny::showModal(shiny::modalDialog(
        title = "Missing Information",
        shiny::HTML(
          paste0(
            "<p>The following fields are empty:</p><ul>",
            paste0("<li><b>", missing_fields, "</b></li>", collapse = ""),
            "</ul><p>Do you want to proceed and save anyway? Empty variables will be saved as NA.</p>"
          )
        ),
        footer = shiny::tagList(
          shiny::actionButton("force_save", "Proceed Anyway", class = "btn-warning"),
          shiny::modalButton("Cancel")
        ),
        easyClose = TRUE
      ))
    } else {
      execute_save()
    }
  })

  shiny::observeEvent(input$force_save, {
    shiny::removeModal()
    execute_save()
  })

  shiny::observeEvent(input$continue_free, {
    rv$free_points <- data.frame(x = numeric(), y = numeric())
    rv$new_bl <- numeric()
    rv$click_save <- FALSE
    rv$add_status <- TRUE
    shiny::removeModal()

    # Aciona a janela de nova medida imediatamente
    shiny::showModal(shiny::modalDialog(
      title = "New Free Measurement",
      shiny::textInput("free_measure_id", "Enter Measurement Name/ID:"),
      footer = shiny::tagList(
        shiny::actionButton("start_free_measure", "Confirm", class = "btn-primary"),
        shiny::modalButton("Cancel")
      )
    ))
  })

  shiny::observeEvent(input$finish_free, {
    rv$free_points <- data.frame(x = numeric(), y = numeric())
    rv$new_bl <- numeric()
    rv$current_free_id <- character()
    rv$add_status <- TRUE
    shiny::removeModal()
  })

  # UI feedback for add state
  output$add_status <- shiny::renderUI({
    req(rv$current_image)
    if (rv$click_save == FALSE) {
      div(
        class = "alert alert-info",
        "Step 2: After completing the measurements, click on 'Add-IN button' to save"
      )
    } else {
      div(class = "alert alert-success",
          "The measurements have been saved!")
    }
  })

  # Clear  block

  # Measurement Reset Warning
  shiny::observeEvent(input$clearBtn, {
    shiny::showModal(
      shiny::modalDialog(
        title = "Confirm Reset",
        "Are you sure you want to clear all current measurements?",
        footer = tagList(
          shiny::actionButton("confirm_reset", "Yes", class = "btn-danger"),
          shiny::modalButton("Cancel")
        )
      )
    )
  })

  shiny::observeEvent(input$confirm_reset, {
    reset_measurement_state()
    # Novos dados
    rv$new_id = character()
    rv$new_imid = character()
    rv$new_score = "Not assigned"
    rv$new_date = character()
    rv$new_f_alt = numeric()
    rv$new_calti = numeric()
    rv$new_laser_alt = numeric()
    rv$new_bl = numeric()
    rv$new_widths = numeric()
    rv$new_fw = numeric()
    rv$crop_status = FALSE
    rv$add_status = TRUE
    rv$click_save = FALSE
    rv$bl_active = FALSE
    rv$bl_finalized = FALSE
    shiny::updateActionButton(
      session, "bl_toggle", label = "Body Length",
      icon = shiny::icon("ruler")
    )
    shiny::updateActionButton(session, "saveBtn", disabled = TRUE)
    shiny::updateTextInput(inputId = "comments", value = "")
    shiny::updateTextInput(inputId = "ImageID", value = "")
    shiny::updateRadioButtons(inputId = "score", selected = 4)
    shiny::updateNumericInput(inputId = "alt", value = 20)
    shiny::updateNumericInput(inputId = "laser_alt", value = 0)
    rv$plot_ranges_x = NULL
    rv$plot_ranges_y = NULL

    shiny::removeModal()
  })

  #################################### Calibration  block ####################################

  # Calibration Handler
  shiny::observeEvent(input$calib, {
    req(input$calib_path, rv$main, rv$secondary)

    if (input$alt_data == 1 || input$alt_data == 0) {
      predictor <- if (input$alt_data == 1) "C_Alt" else "Laser_Alt"
      tryCatch({
        rv$calib_path <- input$calib_path

        fit <- MedidoR:::fit_calibration(rv$calib_path, predictor)
        rv$calib_data <- fit$data
        rv$calib_train <- fit$train
        rv$calib_model <- fit$model

        if (input$app_mode == "free") {
          df_free <- readxl::read_xlsx(rv$main)
          df_free <- MedidoR:::apply_free_calibration(
            df_free,
            rv$calib_model,
            predictor
          )

          writexl::write_xlsx(df_free, rv$main)
          writexl::write_xlsx(df_free, rv$secondary)

          rv$main_data <- df_free
          updated <- TRUE
        } else {
          updated <- MedidoR:::update_measurements(
            main_path = rv$main,
            secondary_path = rv$secondary,
            model = rv$calib_model,
            calib_data = rv$calib_data,
            current_data = NULL
          )
        }

        if (!is.null(updated)) {
          output$mTable <- DT::renderDataTable({
            MedidoR:::update_data_table(rv$secondary)
          })
          shiny::showNotification("Calibration applied successfully", type = "message")
        }

      }, error = function(e) {
        shiny::showNotification(paste("Calibration failed:", e$message), type = "error")
      })
    }

    if (input$save_plot == "Y") {
      plot_dir <- file.path(rv$user_dir, "Model-Plots")
      if (!dir.exists(plot_dir)) {
        dir.create(plot_dir)
      }
    }
  })

  #################################### Model Plot Block ####################################

  output$checkm <- shiny::renderPlot({
    req(input$calib, rv$calib_model)

    tryCatch({
      old_par <- par(no.readonly = TRUE)
      on.exit(par(old_par))
      par(mfrow = c(2, 2))

      plot(rv$calib_model)

      if (input$save_plot == "Y") {
        png(file.path(rv$user_dir,"Model-Plots", "Diagnostic_plot.png"),
            width = 10, height = 6, units = "in", res = 300)
        par(mfrow = c(2, 2))
        plot(rv$calib_model)
        dev.off()
      }

    }, error = function(e) {
      showNotification(paste("Erro ao gerar gráficos de diagnóstico:", e$message),
                       type = "error")
      return(NULL)
    })
  })

  output$variance <- shiny::renderPlot({
    req(input$calib, rv$calib_data, rv$calib_train)

    tryCatch({
      if (!"C_Alt" %in% names(rv$calib_data) || !"LcGSD" %in% names(rv$calib_data) || !"OBJ_L" %in% names(rv$calib_data)) {
        stop("Calibration data does not contain required columns")
      }

      mean_p_obj <- rv$calib_data |>
        dplyr::group_by(OBJ_L) |>
        dplyr::summarise(mean_LcGSD = mean(LcGSD, na.rm = TRUE), .groups = "drop")

      real_intercepts <- mean_p_obj$OBJ_L
      real_labels <- paste("Real length:", round(real_intercepts, 2), "m")
      real_colors <- rep("blue", length(real_intercepts))
      real_linetypes <- rep(1, length(real_intercepts))

      est_intercepts <- mean_p_obj$mean_LcGSD
      est_labels <- paste("Mean est. for", round(real_intercepts, 2), "m:", round(est_intercepts, 2), "m")
      est_colors <- rep("red", length(est_intercepts))
      est_linetypes <- rep(2, length(est_intercepts)) 

      df_lines <- data.frame(
        intercepts = c(real_intercepts, est_intercepts),
        labels = c(real_labels, est_labels),
        colors = c(real_colors, est_colors),
        linetypes = c(real_linetypes, est_linetypes)
      )

      p <- ggplot2::ggplot(
        as.data.frame(rv$calib_data),
        ggplot2::aes(x = as.factor(round(C_Alt, 0)), y = LcGSD)
      ) +
        ggplot2::stat_summary(
          fun.data = "mean_sdl",
          fun.args = list(mult = 1),
          geom = "errorbar",
          color = "black",
          width = 0.1
        ) +
        ggplot2::stat_summary(
          fun = mean,
          geom = "point",
          color = "black"
        ) +
        ggplot2::theme_classic(base_family = "serif", base_size = 14) +
        ggplot2::labs(x = "Altitude (m)", y = "Measurements (meters)") +
        ggplot2::ggtitle(
          "Mean and RMSE values estimated",
          subtitle = sprintf(
            "RMSE = %.3f, R² = %.3f, MAE = %.3f",
            rv$calib_train$results$RMSE,
            rv$calib_train$results$Rsquared,
            rv$calib_train$results$MAE
          )
        ) +
        ggplot2::geom_hline(
          data = df_lines,
          ggplot2::aes(yintercept = intercepts, linetype = labels, color = labels),
          linewidth = 1
        ) +
        ggplot2::scale_linetype_manual(
          name = "Reference Lines",
          values = setNames(df_lines$linetypes, df_lines$labels)
        ) +
        ggplot2::scale_color_manual(
          name = "Reference Lines",
          values = setNames(df_lines$colors, df_lines$labels)
        ) +
        ggplot2::theme(
          legend.position = "bottom",
          legend.direction = "vertical",
          legend.title = ggplot2::element_text(face = "bold")
        )

      if (input$save_plot == "Y") {
        ggplot2::ggsave(filename = "Variance_plot.png",
                        plot = p,
                        path = file.path(rv$user_dir, "Model-Plots"),
                        width = 10,
                        height = 6)
      }

      print(p)

    }, error = function(e) {
      showNotification(paste("Error generating variance graph:", e$message), type = "error")
      return(NULL)
    })
  })

  output$mplot <- shiny::renderPlot({
    req(input$calib, rv$calib_data)

    tryCatch({
      if (!"C_Alt" %in% names(rv$calib_data) || !"eGSD" %in% names(rv$calib_data)) {
        stop("Dados de calibração não contêm colunas necessárias")
      }

      p <- ggplot2::ggplot(
        as.data.frame(rv$calib_data),
        ggplot2::aes(x = as.numeric(C_Alt), y = eGSD)
      ) +
        ggplot2::geom_point() +
        ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = TRUE) +
        ggplot2::theme_classic() +
        ggplot2::labs(x = "Altitude (m)", y = "eGSD")

      # Salvar o gráfico se necessário
      if (input$save_plot == "Y") {
        ggplot2::ggsave(filename = "Regression_plot.png",
                        plot = p,
                        path = file.path(rv$user_dir, "Model-Plots"),
                        width = 10,
                        height = 6)
      }

      print(p)

    }, error = function(e) {
      showNotification(paste("Error generating regression graph:", e$message), type = "error")
      return(NULL)
    })
  })

  shiny::observeEvent(input$n_whales, {
    req(rv$segments, rv$user_dir)

    if (input$n_whales != 0) {
      tryCatch({
        file_name <- ifelse(rv$segments == 1,
                            "Measurements_10_1.xlsx",
                            "Measurements_05_1.xlsx")
        file_path <- file.path(rv$dir_path, file_name)

        if (!file.exists(file_path)) {
          stop("Measurement file not found")
        }

        measurements <- readxl::read_excel(path = file_path,
                                           col_names = TRUE) |>
          dplyr::mutate(
            Date_mmd = format(as.Date(Date), "%m-%d"),
            ID_combined = paste(ID, " (", Date_mmd, ") ",
                                format(lubridate::as_datetime(Measured_Date), "%H:%M:%S"), sep = "")
          )

        if (!"ID" %in% names(measurements) || !"Date" %in% names(measurements)) {
          stop("Columns 'ID' or 'Date' not found in data")
        }

        unique_ids <- unique(measurements$ID_combined)

        if (length(unique_ids) == 0) {
          stop("No data available for display")
        }

        selected_ids <- unique_ids[1:min(input$n_whales, length(unique_ids))]
        filtered_data <- measurements[measurements$ID_combined %in% selected_ids, ]

        output$lplot <- shiny::renderPlot({
          ggplot2::ggplot(filtered_data,
                          ggplot2::aes(x = Segments, y = Pixel, fill = ID_combined)) +
            ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.8),
                              show.legend = TRUE) +
            ggplot2::theme_classic() +
            ggplot2::labs(title = "Pixel Measurements per Segment",
                          x = "Segments", y = "Pixels",
                          fill = "ID (Date)") +
            ggplot2::scale_fill_viridis_d() +
            ggplot2::theme(legend.position = "bottom")
        })

        output$mwhale <- shiny::renderPlot({
          ggplot2::ggplot(filtered_data,
                          ggplot2::aes(x = Segments, y = EstLength, fill = ID_combined)) +
            ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.8),
                              show.legend = TRUE) +
            ggplot2::theme_classic() +
            ggplot2::labs(title = "Estimated Lengths (meters)",
                          x = "Segments", y = "Length (m)",
                          fill = "ID (Date)") +
            ggplot2::scale_fill_viridis_d() +
            ggplot2::theme(legend.position = "bottom")
        })

      }, error = function(e) {
        showNotification(paste("Error generating graphs:", e$message),
                         type = "error")
      })
    }
  })

  shiny::observeEvent(input$undo, {
    tryCatch({

      if (input$app_mode == "free") {

        if (nrow(rv$free_points) > 0) {
          rv$free_points <- rv$free_points[-nrow(rv$free_points), , drop = FALSE]

          if (nrow(rv$free_points) > 1) {
            rv$new_bl <- MedidoR:::polyline_length(rv$free_points$x,
                                                  rv$free_points$y)
            rv$add_status <- FALSE

            shiny::showNotification(
              sprintf("Point removed. Points: %d | Total Length: %.2f pixels", nrow(rv$free_points), rv$new_bl),
              type = "message", duration = 2
            )
          } else {
            rv$new_bl <- numeric(0)
            rv$add_status <- TRUE
          }
        }

      } else {

        if (nrow(rv$length_measurements) > 0 & nrow(rv$width_measurements) == 0) {
          rv$length_measurements <- rv$length_measurements[-nrow(rv$length_measurements), , drop = FALSE]
        }

        if (nrow(rv$width_measurements) > 0 & nrow(rv$fw_measurements) == 0) {
          rv$width_measurements <- rv$width_measurements[-nrow(rv$width_measurements), , drop = FALSE]
        }

        if (nrow(rv$fw_measurements) > 0 & nrow(rv$fw_measurements) < 2) {
          rv$fw_measurements <- rv$fw_measurements[-nrow(rv$fw_measurements), , drop = FALSE]
        }
      }

      return(TRUE)

    }, error = function(e) {
      shiny::showNotification(paste("Error:", e$message), type = "error")
      return(FALSE)
    })
  })

  ################
  # Close button #
  ################

  shiny::observeEvent(input$closeBtn, {
    shiny::stopApp()
  })
}
