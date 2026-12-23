library(MedidoR)

options(shiny.maxRequestSize = 50 * 1024^2)

# Define server
server <- function(input, output, session) {

  # Reactive values ----
  rv <- shiny::reactiveValues(

    scale_measurements = data.frame(Length_X = numeric(),
                                    Length_Y = numeric()),

    main_data = NULL,
    main = NULL,
    dir_path = NULL,

    user_dir = getwd(),

    new_id = character(),
    new_res = character(),
    new_date = character(),
    new_f_alt = numeric(),
    new_to_alt = numeric(),
    new_calti = numeric(),
    new_laser_alt = numeric(),
    new_objL = numeric(),
    new_objP = numeric(),
    new_iw = numeric(),
    new_sw = numeric(),
    new_flen = numeric(),
    new_drone = character(),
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

    img_width = 0,
    img_height = 0,
    plot_ranges_x = NULL,
    plot_ranges_y = NULL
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

  # Confirmation  block
  shiny::observeEvent(input$confirmBtn, {
    req(input$wd)
    setwd(input$wd)
    rv$user_dir <- input$wd
    shiny::removeModal()
  })

  # Create  block
  shiny::observeEvent(input$create, {
    req(rv$user_dir)

    dir_path <- file.path(rv$user_dir)
    paths <- file.path(dir_path, paste0("calib", ".xlsx"))

    rv$main <- paths
    rv$dir_path <- dir_path

    tryCatch({
      if (!file.exists(rv$main)) {
        MedidoR:::create_data2(path = rv$main)
        shiny::showModal(shiny::modalDialog(
          title = "Success",
          "Scale calibration dataframe created",
          footer = shiny::modalButton("OK")
        ))

        rv$main_data <- readxl::read_xlsx(path = rv$main, col_names = T)

        output$mTable <- DT::renderDataTable({
          rv$main_data
        })

      } else {
        shiny::showModal(
          modalDialog(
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
    req(rv$user_dir)

    dir_path <- file.path(rv$user_dir)
    paths <- file.path(dir_path, paste0("calib", ".xlsx"))

    rv$main <- paths
    rv$dir_path <- dir_path

    tryCatch({
      if (file.exists(rv$main)) {
        rv$main_data <- MedidoR:::normalize_calibration_data(
          readxl::read_xlsx(rv$main)
        )

        shiny::showModal(
          shiny::modalDialog(
            title = "Success",
            "Scale calibration dataframe imported",
            footer = shiny::modalButton("OK")
          )
        )

        output$mTable <- DT::renderDataTable({
          rv$main_data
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

  ############################ Image block ############################

  # Roots are resolved at runtime so newly mounted drives/volumes are visible.
  frame_roots <- MedidoR:::frame_directory_roots
  shinyFiles::shinyDirChoose(
    input, "frames_dir_btn", roots = frame_roots, session = session
  )

  reset_frame_measurements <- function() {
    rv$scale_measurements <- data.frame(Length_X = numeric(),
                                        Length_Y = numeric())
    rv$crop_status <- FALSE
    rv$rotation_angle <- 0
    rv$view_epoch <- rv$view_epoch + 1L
    rv$new_objP <- numeric()
    rv$plot_ranges_x <- NULL
    rv$plot_ranges_y <- NULL
    rv$add_status <- TRUE
    rv$click_save <- FALSE
  }

  load_frame <- function(path) {
    path <- normalizePath(path, winslash = "/", mustWork = TRUE)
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

    reset_frame_measurements()
    rv$current_image <- img
    rv$current_image_name <- basename(path)
    rv$current_image_path <- path
    rv$img_width <- imager::width(img)
    rv$img_height <- imager::height(img)
    invisible(TRUE)
  }

  clear_current_frame <- function() {
    reset_frame_measurements()
    rv$current_image <- NULL
    rv$current_image_name <- ""
    rv$current_image_path <- ""
    rv$img_width <- 0
    rv$img_height <- 0
  }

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

  shiny::observeEvent(input$frame_select, {
    sel <- input$frame_select
    req(sel, nzchar(sel), rv$frames_dir)
    path <- file.path(rv$frames_dir, sel)
    req(file.exists(path))
    load_frame(path)
  }, ignoreInit = TRUE)

  step_frame <- function(step) {
    files <- rv$frame_files
    if (length(files) == 0L || !nzchar(rv$frames_dir)) {
      shiny::showNotification("Select a frames directory first.",
                              type = "message", duration = 2)
      return(invisible(NULL))
    }
    idx <- match(rv$current_image_name, files)
    if (is.na(idx)) idx <- if (step > 0) 0L else length(files) + 1L
    new_idx <- idx + step
    if (new_idx < 1L || new_idx > length(files)) {
      shiny::showNotification("No more frames in this direction.",
                              type = "message", duration = 1.5)
      return(invisible(NULL))
    }
    load_frame(file.path(rv$frames_dir, files[[new_idx]]))
    shiny::updateSelectInput(session, "frame_select",
                             selected = files[[new_idx]])
    invisible(NULL)
  }

  shiny::observeEvent(input$prev_frame, step_frame(-1), ignoreInit = TRUE)
  shiny::observeEvent(input$next_frame, step_frame(1), ignoreInit = TRUE)

  output$current_frame_label <- shiny::renderText({
    if (is.null(rv$current_image) || !nzchar(rv$current_image_name)) {
      return("No frame loaded.")
    }
    paste("Current frame:", rv$current_image_name)
  })

  # Reactive zoom: brushing the plot zooms immediately (no extra click).
  # Debounced so large images do not re-render on every brush movement.
  # Snapshot the originating view; pending events cannot cross a view reset.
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

    # Always inverse-map the brush to original image coordinates for
    # the visual preview, while preserving normalized ranges for
    # the underlying measurement logic.
    transform <- event$transform
    if (is.null(transform)) {
      rv$plot_ranges_x <- c(b$xmin, b$xmax)
      rv$plot_ranges_y <- c(b$ymax, b$ymin)
    } else {
      corners <- transform$inverse(
        c(b$xmin, b$xmax, b$xmin, b$xmax),
        c(b$ymin, b$ymin, b$ymax, b$ymax)
      )
      rv$plot_ranges_x <- range(corners$x)
      rv$plot_ranges_y <- rev(range(corners$y))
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
  # resets whenever the view returns to the full image.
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

  output$crop_status <- shiny::renderUI({
    req(rv$current_image)
    if (!rv$crop_status == TRUE) {
      div(
        class = "alert alert-info",
        "Step 1: Select the area of interest by dragging a box on the image (the view zooms automatically)"
      )
    } else {
      div(class = "alert alert-success", "Area selected!")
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

  draw_measurement_lines <- function() {
    req(rv$current_image, rv$scale_measurements)

    lp <- rv$scale_measurements
    if (nrow(lp) < 2) return()

    start <- data.frame(x = lp$Length_X[1], y = lp$Length_Y[1])
    end <- data.frame(x = lp$Length_X[2], y = lp$Length_Y[2])

    # Main lines
    ends <- map_points(c(start$x, end$x), c(start$y, end$y))
    graphics::segments(ends$x[1], ends$y[1], ends$x[2], ends$y[2],
                       col = "red", lwd = 1.5)
  }

  output$imagePlot <- shiny::renderPlot({
    req(rv$current_image)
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

      if (nrow(rv$scale_measurements) > 0) {
        pts <- map_points(rv$scale_measurements$Length_X,
                          rv$scale_measurements$Length_Y)
        graphics::points(pts$x, pts$y, col = "red", cex = 1.5)
      }

      if (nrow(rv$scale_measurements) == 2) {
        draw_measurement_lines()
      }
    } else {
      plot(rv$current_image, main = "Select area of interest", axes = T)
    }
  })

  ############################ Plot click  block ############################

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

    tryCatch({
      if (nrow(rv$scale_measurements) != 2) {
        rv$scale_measurements <- rbind(
          rv$scale_measurements,
          data.frame(
            Length_X = click_x,
            Length_Y = click_y
          )
        )
        if (nrow(rv$scale_measurements) == 2) {
          pts <- rv$scale_measurements
          rv$new_objP <- as.numeric(
            MedidoR:::pairwise_distances(pts$Length_X, pts$Length_Y)[1]
          )
          MedidoR:::show_measurement_modal("Length measurements completed.")
          shiny::showModal(
            shiny::modalDialog(
              title = "Measurement Progress",
              HTML(
                "<b>Scale measurement complete!</b><br>
             Click on ADD-IN button to proceed."
              ),
              footer = shiny::modalButton("Continue"),
              easyClose = TRUE
            )
          )
          rv$add_status <- FALSE
        }
      }
      return(TRUE)
    }, error = function(e){
      showNotification(paste("Error:", e$message), type = "error")
      return(FALSE)
    })
  })

  shiny::observe({
    req(rv$current_image)

    if (rv$add_status == TRUE) {
      shiny::updateActionButton(session, "saveBtn", disabled = TRUE)
    } else {
      shiny::updateActionButton(session, "saveBtn", disabled = FALSE)
    }

    alt_val <- as.numeric(input$alt)
    takeof_val <- as.numeric(input$takeof)

    calti_val <- sum(c(alt_val, takeof_val), na.rm = TRUE)
    if (is.na(alt_val) && is.na(takeof_val)) calti_val <- NA_real_

    date_str <- MedidoR:::safe_char(input$Date)
    img_id_str <- MedidoR:::safe_char(input$ImageID)
    new_id_str <- MedidoR:::build_measurement_id(date_str, img_id_str, calti_val)

    rv$new_res = MedidoR:::safe_char(input$ImageRES)
    rv$new_iw = MedidoR:::safe_num(rv$img_width)
    rv$new_sw = MedidoR:::safe_num(input$sw)
    rv$new_flen = MedidoR:::safe_num(input$flen)
    rv$new_id = new_id_str
    rv$new_date = date_str
    rv$new_f_alt = alt_val
    rv$new_to_alt = takeof_val
    rv$new_calti = calti_val
    rv$new_laser_alt = MedidoR:::safe_num(input$laser_alt)
    rv$new_drone = MedidoR:::safe_char(input$drone)
    rv$new_objL = MedidoR:::safe_num(input$objL)
    rv$new_imid = MedidoR:::safe_char(rv$current_image_name)
  })

  ############################ Save  block ############################

  create_new_entry2 <- function() {
    MedidoR:::build_calib_entry(
      drone = rv$new_drone,
      resolution = rv$new_res,
      id = rv$new_id,
      observer = input$obs,
      date = rv$new_date,
      measured_date = as.character(format(as.POSIXct(Sys.time()), "%Y-%m-%d %H:%M:%S")),
      to_alt = rv$new_to_alt,
      f_alt = rv$new_f_alt,
      c_alt = rv$new_calti,
      laser_alt = rv$new_laser_alt,
      obj_l = rv$new_objL,
      obj_p = rv$new_objP,
      sw = rv$new_sw,
      iw = rv$new_iw,
      flen = rv$new_flen,
      imid = rv$new_imid,
      comments = input$comments
    )
  }

  save_data <- function(new_entry) {
    tryCatch({
      rv$main_data <- MedidoR:::normalize_calibration_data(
        readxl::read_xlsx(rv$main, col_names = T)
      ) |>
        dplyr::mutate(
          dplyr::across(tidyselect::any_of(c("F_Alt", "TO_Alt", "C_Alt", "Laser_Alt", "OBJ_L",
                                             "OBJ_P", "sw", "iw", "flen")), as.numeric),
          dplyr::across(tidyselect::any_of(c("Drone", "Obs", "Resolution", "Date",
                                             "Measured_Date", "ID", "Comments", "imid")), as.character)
        )

      rv$current_data <- dplyr::bind_rows(rv$main_data, new_entry)

      writexl::write_xlsx(rv$current_data, rv$main)

      rv$add_status <- TRUE

      shiny::showModal(
        shiny::modalDialog(
          title = "Saved",
          "Scale measurements stored successfully",
          footer = shiny::modalButton("OK")
        )
      )
      return(TRUE)
    }, error = function(e) {
      showNotification(paste("Error when saving:", e$message), type = "error")
      return(FALSE)
    })
  }

  shiny::observeEvent(input$saveBtn, {
    req(rv$main_data)
    tryCatch({
      new_entry <- create_new_entry2()
      if (!isTRUE(save_data(new_entry = new_entry))) {
        return(FALSE)
      }
      rv$click_save <- TRUE
      output$mTable <- DT::renderDataTable({
        rv$current_data
      })
      return(TRUE)
    }, error = function(e) {
      showNotification(paste("Error when saving:", e$message), type = "error")
      return(FALSE)
    })
  })

  output$add_status <- shiny::renderUI({
    req(rv$current_image)
    if (rv$click_save == FALSE) {
      div(
        class = "alert alert-info",
        "Step 2: After completing the measurements, click on 'Add-IN button' to save"
      )
    } else {
      div(class = "alert alert-success",
          "The scale measurements have been saved!")
    }
  })

  # Clear  block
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
    reset_frame_measurements()

    rv$new_id = character()
    rv$new_imid = character()
    rv$new_objL = numeric()
    rv$new_objP = numeric()
    rv$new_date = character()
    rv$new_f_alt = numeric()
    rv$new_calti = numeric()
    rv$new_laser_alt = numeric()
    rv$new_sw = numeric()
    rv$new_iw = numeric()
    rv$new_flen = numeric()
    rv$crop_status = FALSE
    rv$add_status = TRUE
    rv$click_save = FALSE

    shiny::updateActionButton(session, "saveBtn", disabled = TRUE)
    shiny::updateTextInput(inputId = "comments", value = "")
    shiny::updateTextInput(inputId = "ImageID", value = "")
    shiny::updateNumericInput(inputId = "alt", value = 20)

    rv$plot_ranges_x = NULL
    rv$plot_ranges_y = NULL

    shiny::removeModal()
  })

  ################
  # Close button #
  ################

  shiny::observeEvent(input$closeBtn, {
    shiny::stopApp()
  })
}
