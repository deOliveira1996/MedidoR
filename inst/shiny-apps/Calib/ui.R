# Define the UI

ui <- shiny::fluidPage(
  htmltools::includeCSS("photogrammetry.css"),
  htmltools::includeScript("viewer.js"),
  shiny::titlePanel("MedidoR 1.2.3 - Scale measurements API"),
  shiny::sidebarLayout(
    shiny::sidebarPanel(
      shiny::div(
        class = "app-sidebar-scroll",
        shiny::wellPanel(
        shiny::fluidRow(shiny::strong("Input Data")),
        width = 2,
        shiny::actionButton("path",
                            "Change working directory",
                            width = "100%"),
        shiny::fluidRow(
          shiny::column(width = 6,
                 actionButton("create",
                              "CREATE",
                              width = "100%")),
          shiny::column(width = 6,
                 actionButton("import",
                              "IMPORT",
                              width = "100%")),
          shiny::helpText("The", strong("CREATE"),
                          "button creates a calib.xlsx data frame"),
          shiny::helpText("The", strong("IMPORT"),
                          "button imports a existing calib.xlsx data frame already existing
                          in the directory.")
        )
      ),
      shiny::wellPanel(
        shiny::fluidRow(
          shiny::strong("Scale parameters"),
          shiny::p(),
          shiny::column(
            width = 6,
            shiny::textInput("objL", "Scale length (m):",
                             placeholder = "True scale length (m)",
                             value = NULL),
            shiny::textInput("ImageID", "Image-ID:",
                             placeholder = "Given the Image-ID",
                             value = NULL),
            shiny::textInput("ImageRES", "Image Resolution:",
                             placeholder = "Given the Resolution",
                             value = NULL)
          ),
          shiny::column(
            width = 6,
            shiny::textInput("sw", "Camera sensor width (mm):",
                             placeholder = "Sensor width (mm)",
                             value = NULL),
            shiny::textInput("flen", "Camera focal length (mm):",
                             placeholder = "Focal length (mm)",
                             value = NULL),
            shiny::textInput("drone",
                             "Drone model:",
                             value = NULL)
          )
        )
      ),
      shiny::fluidRow(
        shiny::column(
          width = 6,
          shiny::numericInput(
            "alt",
            "Fligth Altitude (m)",
            10,
            min = 5,
            max = 150,
            step = 5
          ),
          shiny::numericInput(
            "laser_alt",
            "Laser Altitude (m)",
            0,
            min = 0,
            max = 150,
            step = 5
          ),
          shiny::br(),
          shiny::numericInput("takeof",
                              "Take-off Altitude (m)",
                              value = 0)
        ),
        shiny::column(
          width = 6,
          shiny::textInput("Date",
                           "Image collection date: YYYY-MM-DD",
                           value = ""),
          shiny::textInput("obs",
                           "Observer:",
                           value = "")
        )
      ),
      shiny::fluidRow(
        shiny::column(
          width = 12,
          shiny::textAreaInput(
            "comments",
            "Comments here:",
            value = "",
            resize = "none"
          )
        )
      ),
      shiny::actionButton("closeBtn",
                          "Close application",
                          width = "100%")
      )
      ),

    shiny::mainPanel(
        width = 8,
        shiny::div(
          class = "app-main-scroll",
          shiny::tabsetPanel(
          id = "main_tabs",
          type = "tabs",
          shiny::tabPanel(
            "Instructions",
            shiny::div(
              class = "workflow-guide", style = "padding: 10px 20px;",

              shiny::div(
                class = "workflow-guide-header",
                shiny::h2("MedidoR Scale Measurements User Guide"),
                shiny::p("This application helps you measure calibration objects in aerial images to establish accurate scale references for photogrammetric analysis.")
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("folder-open"), " 1. Set Working Directory"),
                shiny::tags$ol(
                  shiny::tags$li("Click 'Change working directory'"),
                  shiny::tags$li("Enter the path where your calibration file will be stored/accessed"),
                  shiny::tags$li("Confirm your selection")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("database"), " 2. Initialize Data"),
                shiny::tags$ul(
                  shiny::tags$li(shiny::strong("Create:"), "Click to create a new calibration file (if none exists)"),
                  shiny::tags$li(shiny::strong("Import:"), "Click to import an existing calibration file")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("image"), " 3. Load and Process Image"),
                shiny::tags$ol(
                  shiny::tags$li("In Image plot, click Select frames directory. Browse folders or paste a full path into Paste or type a directory path, click Go to path, then Select. Verify the displayed path. This directory is separate from the Working Directory used for calib.xlsx."),
                  shiny::tags$li("Select an image with the frame selector or Prev/Next. Switching frame discards pending measurements, not saved spreadsheet rows."),
                  shiny::tags$li("Select the area containing your calibration object by clicking and dragging on the image (the view zooms automatically; once zoomed, further drags are ignored until RESET)"),
                  shiny::tags$li("Use the 'Rotate view' slider to align the image (rotation is visual only: measurements stay in the original pixel coordinates)"),
                  shiny::tags$li("Click Expand plot for a window-filling measurement view. Exit expanded view or press Esc to return to the save controls; zoom, rotation and measurement points are retained.")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("ruler-combined"), " 4. Measure Calibration Object"),
                shiny::tags$ol(
                  shiny::tags$li("Click on both ends of your known-length calibration object (e.g., scale bar)"),
                  shiny::tags$li("A red line will appear connecting your measurement points"),
                  shiny::tags$li("Verify the measurement matches the physical object length")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("clipboard-list"), " 5. Enter Metadata"),
                shiny::p("Fill in all required information:"),
                shiny::tags$ul(
                  shiny::tags$li("Image ID and date"),
                  shiny::tags$li("Drone model and camera specifications"),
                  shiny::tags$li("Flight altitude and ground sampling distance"),
                  shiny::tags$li("Actual length of the calibration object (in meters)")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("save"), " 6. Save Measurements"),
                shiny::tags$ol(
                  shiny::tags$li("Click 'Add-IN' to save your measurements to the calibration file"),
                  shiny::tags$li("Verify the data appears in the table below"),
                  shiny::tags$li("Add any additional comments if needed")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("tools"), " Additional Features"),
                shiny::tags$ul(
                  shiny::tags$li(shiny::strong("RESET:"), "Restore the full image view before selecting another area"),
                  shiny::tags$li(shiny::strong("CLEAR:"), "Discard current measurements after confirmation; Cancel keeps them. Saved spreadsheet rows are not deleted."),
                  shiny::tags$li("Sidebar and main panel scroll independently on desktop. Scroll to the bottom of the sidebar for Comments and Close application. Narrow screens use page scrolling."),
                  shiny::tags$li(shiny::strong("Close:"), "Exit the application")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("check-circle"), " Best Practices"),
                shiny::tags$ul(
                  shiny::tags$li("Use high-contrast calibration objects for better measurement accuracy"),
                  shiny::tags$li("Measure objects that are on the same plane as your subject"),
                  shiny::tags$li("Include multiple scale measurements in different image locations"),
                  shiny::tags$li("Verify your camera parameters (focal length, sensor width) are accurate")
                )
              ),

              shiny::div(
                class = "workflow-guide-card",
                shiny::h3(shiny::icon("question-circle"), " Troubleshooting"),
                shiny::tags$ul(
                  shiny::tags$li("If measurements don't appear, make sure you've zoomed into a region of interest first"),
                  shiny::tags$li("Check that your working directory has write permissions"),
                  shiny::tags$li("Verify image format compatibility (JPEG, PNG, TIFF)")
                )
              )
            )
          ) ,
          shiny::tabPanel(
            "Image plot",
            shiny::div(
              class = "frame-viewer-controls frame-dir-box",
              shiny::fluidRow(
                shiny::column(
                  width = 12,
                  shinyFiles::shinyDirButton(
                    "frames_dir_btn", "Select frames directory",
                    "Choose the folder containing image frames",
                    icon = shiny::icon("folder-open"),
                    class = "btn-primary frame-directory-button"
                  ),
                  shiny::tags$label(`for` = "frames_dir_status",
                                    "Selected frames directory"),
                  shiny::textOutput("frames_dir_status",
                                    container = shiny::tags$pre)
                )
              ),
              shiny::fluidRow(
                shiny::column(
                  width = 6,
                  shiny::selectInput(
                    "frame_select", "Frame:", choices = NULL, width = "100%"
                  )
                ),
                shiny::column(
                  width = 3,
                  shiny::actionButton("prev_frame", "\u25C0 Prev", width = "100%")
                ),
                shiny::column(
                  width = 3,
                  shiny::actionButton("next_frame", "Next \u25B6", width = "100%")
                )
              ),
              shiny::textOutput("current_frame_label")
            ),
            uiOutput("crop_status"),
            uiOutput("rotation_control"),
            shiny::div(
              id = "plot_viewer", class = "plot-viewer",
              shiny::div(
                class = "plot-toolbar",
                shiny::tags$button(
                  id = "plot_fullscreen", type = "button",
                  class = "btn btn-default", `aria-pressed` = "false",
                  `aria-controls` = "plot_viewer",
                  "Expand plot"
                ),
                shiny::span("Drag to zoom. Click to measure. Esc exits expanded view.",
                            class = "plot-viewer-help")
              ),
              shiny::plotOutput(
                "imagePlot",
                height = "75vh",
                width = "100%",
                click = "plot_click",
                brush = brushOpts(
                  id = "plot_brush",
                  resetOnNew = T,
                  opacity = 0.1,
                  clip = T
                )
              )),
            uiOutput("add_status"),
            # Modified button layout
            div(style = "margin-top: 20px;",
                shiny::actionButton("reset_view", "RESET", width = "32%"),
                shiny::actionButton("saveBtn", "ADD IN", width = "32%"),
                shiny::actionButton("clearBtn", "CLEAR", width = "32%")
            )
          ),
          shiny::tabPanel(
            "Dataframe",
            shiny::p(),
            shinycssloaders::withSpinner(
              DT::dataTableOutput("mTable", width = "100%"),
              type = getOption("spinner.type",
                               default = 4)
            )
          )
        )
      )
    )
  )
)
