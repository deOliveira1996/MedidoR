# Define the UI

ui <- shiny::fluidPage(
  htmltools::includeCSS("photogrammetry.css"),
  htmltools::includeScript("viewer.js"),
  shiny::titlePanel("MedidoR 1.2.3"),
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
        shiny::radioButtons(
          "app_mode",
          "Select Measurement Mode:",
          choices = list("Morphometrics" = "morpho", "Free Measurements" = "free"),
          selected = "morpho"
        ),
        shiny::conditionalPanel(
          condition = "input.app_mode == 'morpho'",
          shiny::radioButtons(
            "segments",
            "Select the desired width interval to CREATE or IMPORT the dataset:",
            choices = list("10% interval" = 1, "05% interval" = 2),
            selected = 2
          )
        ),
        shiny::fluidRow(
          column(width = 6,
                 actionButton("create",
                              "CREATE",
                              width = "100%")),
          column(width = 6,
                 actionButton("import",
                              "IMPORT",
                              width = "100%")),
          shiny::helpText("The", strong("CREATE"), "button creates a data frame
                        (for measurements every 5% or 10% of the body length)"),
          shiny::helpText("The", strong("IMPORT"), "button imports a data frame
                        (for measurements every 5% or 10% of the body length)
                        already existing in the directory.")
        )
      ),
      shiny::wellPanel(
        shiny::fluidRow(
          shiny::strong("Image parameters"),
          shiny::p(),
          shiny::textInput("Species", "Species name:",
                           placeholder = "Given Species name"),
          shiny::textInput("ImageID", "Image-ID:",
                           placeholder = "Given the Image-ID"),
          shiny::textInput("ImageRES", "Image Resolution:",
                           placeholder = "Given the Image Resolution")
        )
      ),
        shiny::fluidRow(
          shiny::column(
            width = 6,
            shiny::numericInput(
              "alt",
              "Fligth Altitude (m)",
              20,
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
                                value = 0),
            shiny::textInput("Date",
                             "Image collection date: YYYY-MM-DD",
                             value = ""),
            shiny::textInput("obs",
                             "Observer:",
                             value = "")
          ),
          shiny::column(
            width = 6,
            shiny::radioButtons(
              "score",
              "Frame Score:",
              choices =
                list(
                  "Good" = 1,
                  "Moderate" = 2,
                  "Bad" = 3,
                  "Not assingned" = 4
                ),
              selected = 4
            ),
            shiny::textInput("sw", "Camera sensor width (mm):",
                             placeholder = "Sensor width (mm)",
                             value = NULL),
            shiny::textInput("flen", "Camera focal length (mm):",
                             placeholder = "Focal length (mm)",
                             value = NULL),
            shiny::textInput("drone",
                             "Drone model:",
                             value = NULL)
          ),
        ),

        shiny::fluidRow(
          shiny::column(width = 12,
          shiny::textAreaInput(
            "comments",
            "Comments here:",
            value = "",
            resize = "none"
          ))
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
          shiny::div(class = "workflow-guide", style = "padding: 10px 20px;",

                     # Main Header
                     shiny::div(
                       style = "background-color: #e2e6ea; padding: 20px 25px; border-radius: 8px; margin-bottom: 30px; box-shadow: 0 2px 5px rgba(0,0,0,0.1);",
                       shiny::h2("MedidoR: Photogrammetry Workflow Guide",
                                 style = "color: #0047AB; font-weight: bold; margin-top: 0; margin-bottom: 8px;"),
                       shiny::p("Standardized protocol for extracting morphometric measurements and biological condition indices from aerial drone imagery.",
                                style = "color: #333333; font-size: 1.1em; margin-bottom: 0;")
                     ),

                     # STEP 1: Setup
                     shiny::div(
                       style = "background-color: #f0f3f5; border-radius: 8px; box-shadow: 0 4px 8px rgba(0,0,0,0.05); padding: 20px; border-left: 6px solid #0047AB; margin-bottom: 25px;",
                       shiny::h3(shiny::icon("folder-open"), " 1. Initialization & Data Management", style = "color: #333333; margin-top: 0;"),
                       shiny::tags$ul(style = "color: #444444; font-size: 1.05em; line-height: 1.6;",
                                      shiny::tags$li(shiny::strong("Set Working Directory:"), " Define the folder where measurement spreadsheets will be created or imported."),
                                        shiny::tags$li(shiny::strong("Browse Frames:"), " In Image plot, click Select frames directory. Browse the folders or paste a full path into Paste or type a directory path, click Go to path, then Select. Verify the displayed path before using the frame selector or Prev/Next. Changing frame discards pending measurements but keeps saved spreadsheet rows."),
                                      shiny::tags$li(shiny::strong("Select Mode:"), " Choose between ", shiny::em("Morphometrics"), " (proportional body segmentation) or ", shiny::em("Free Measurements"), " (custom anatomical traits)."),
                                      shiny::tags$li(shiny::strong("Database Setup:"), " Click ", shiny::strong("CREATE"), " to initialize a new dataset, or ", shiny::strong("IMPORT"), " to load an existing analytical spreadsheet.")
                       )
                     ),

                     # STEP 2: Image & Metadata
                     shiny::div(
                       style = "background-color: #f0f3f5; border-radius: 8px; box-shadow: 0 4px 8px rgba(0,0,0,0.05); padding: 20px; border-left: 6px solid #0047AB; margin-bottom: 25px;",
                       shiny::h3(shiny::icon("image"), " 2. Image Processing & Metadata", style = "color: #333333; margin-top: 0;"),
                       shiny::tags$ul(style = "color: #444444; font-size: 1.05em; line-height: 1.6;",
                                      shiny::tags$li(shiny::strong("Select Frames:"), " Choose a directory in the Image plot tab; the frame viewer loads its supported images. This directory is independent of the Working Directory used for spreadsheets."),
                                      shiny::tags$li(shiny::strong("Flight Parameters:"), " Strictly fill all required metadata (Flight Altitude, Camera Sensor Width, Focal Length, and Species). "),
                                       shiny::tags$li(shiny::strong("Region of Interest:"), " Draw a bounding box around the target animal; the view zooms reactively; once zoomed, further drags are ignored until ", shiny::strong("RESET"), " restores the full image. After selecting the area, use the ", shiny::strong("Rotate view"), " slider to align the image (rotation is visual only: measurements stay in the original pixel coordinates)."),
                                       shiny::tags$li(shiny::strong("Expand Plot:"), " The image plot follows the available panel width. Click Expand plot to measure in a window-filling view; click Exit expanded view or press Esc to return. Zoom, rotation and measurement points are retained. Body Length remains available in the plot toolbar; exit the expanded view to reach save controls. Dragging to zoom does not record a measurement point.")
                       )
                     ),

                     # STEP 3: Measurement Protocol
                     shiny::div(
                       style = "background-color: #f0f3f5; border-radius: 8px; box-shadow: 0 4px 8px rgba(0,0,0,0.05); padding: 20px; border-left: 6px solid #0047AB; margin-bottom: 25px;",
                       shiny::h3(shiny::icon("ruler-combined"), " 3. Measurement Protocols", style = "color: #333333; margin-top: 0;"),

                       shiny::h4("Path A: Proportional Morphometrics", style = "color: #0047AB; margin-top: 15px;"),
                       shiny::tags$ol(style = "color: #444444; font-size: 1.05em; line-height: 1.6;",
                                      shiny::tags$li(shiny::strong("Trace Centerline:"), " Click ", shiny::strong("Body Length"), " to start tracing, then click consecutive points along the body axis (tip of rostrum, mid-body, fluke notch; more than 2 points allowed). Click ", shiny::strong("Body Length"), " again to finish and generate the perpendicular width guides."),
                                      shiny::tags$li(shiny::strong("Width Segments:"), " Click on the body boundaries where the perpendicular dashed guides intersect the animal's margins."),
                                      shiny::tags$li(shiny::strong("Fluke Width:"), " Complete the extraction by clicking on both outer tips of the tail fluke.")
                       ),

                       shiny::h4("Path B: Free Measurements", style = "color: #0047AB; margin-top: 15px;"),
                       shiny::tags$ol(style = "color: #444444; font-size: 1.05em; line-height: 1.6;",
                                      shiny::tags$li(shiny::strong("Initialize:"), " Click ", shiny::strong("New Measurement"), " and assign a biological ID (e.g., 'Dorsal-Fin', 'Scar-Length')."),
                                      shiny::tags$li(shiny::strong("Extract:"), " Click exactly two points on the image to compute the linear distance in pixels."),
                                       shiny::tags$li(shiny::strong("Iterate:"), " Save the trait and click ", shiny::strong("Continue"), " for additional features, or ", shiny::strong("Finish"), " to conclude."),
                                       shiny::tags$li(shiny::strong("Undo and Clear:"), " Undo removes the latest measurement point. CLEAR asks for confirmation before discarding current measurements; Cancel keeps them. Previously saved spreadsheet rows are not deleted.")
                       )
                     ),

                     # STEP 4: Calibration
                     shiny::div(
                       style = "background-color: #f0f3f5; border-radius: 8px; box-shadow: 0 4px 8px rgba(0,0,0,0.05); padding: 20px; border-left: 6px solid #0047AB; margin-bottom: 25px;",
                       shiny::h3(shiny::icon("chart-line"), " 4. Scale Calibration & Export", style = "color: #333333; margin-top: 0;"),
                       shiny::tags$ul(style = "color: #444444; font-size: 1.05em; line-height: 1.6;",
                                      shiny::tags$li(shiny::strong("Integrate Model:"), " Navigate to the ", shiny::strong("Calibration"), " tab and provide the ", shiny::em("calib.xlsx"), " spreadsheet generated by the MedidoR Scale module."),
                                       shiny::tags$li(shiny::strong("Run Validation:"), " Choose Save plots (Yes/No) and Laser or Barometer side by side, matching your altitude source, then click ", shiny::strong("RUN Calibration"), " to fit the linear regression model correcting altitude biases."),
                                      shiny::tags$li(shiny::strong("Evaluate Accuracy:"), " Inspect the generated diagnostic plots (Homogeneity, Residuals) and statistical metrics (RMSE, R²)."),
                                       shiny::tags$li(shiny::strong("Final Export:"), " Transformed metric estimates (meters) are automatically saved to your dataset, ready for analysis in the ", shiny::strong("Dataframe"), " tab. Use the table's horizontal scrollbar to reach all columns. Sidebar and main panel scroll independently on desktop; narrow screens use page scrolling.")
                       )
                     ),

                     # Methodological Note
                     shiny::div(
                       style = "background-color: #e6f0ff; border-radius: 5px; padding: 15px; margin-top: 10px; border: 1px solid #cce0ff;",
                       shiny::h4(shiny::icon("info-circle"), " Methodological Note", style = "color: #0047AB; margin-top: 0;"),
                       shiny::p("Ensure maximum contrast during pixel selection. All extracted measurements remain in pixel units until the dynamic Ground Sample Distance (cGSD) calibration is executed in Step 4.",
                                style = "color: #333333; font-size: 0.95em; margin-bottom: 0;")
                     )
          )
        ),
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
              shiny::conditionalPanel(
                condition = "input.app_mode == 'morpho'",
                shiny::div(
                  class = "body-length-control-row",
                  shiny::actionButton(
                    "bl_toggle", "Body Length",
                    icon = shiny::icon("ruler"),
                    class = "btn-info body-length-control",
                    title = "Start or finish the Body Length centerline trace",
                    `aria-label` = "Body Length: start or finish centerline tracing"
                  )
                )
              ),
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

          shiny::conditionalPanel(
            condition = "input.app_mode == 'free'",
            shiny::actionButton("new_free_measure", "New Measurement", width = "100%", style = "margin-bottom: 10px; background-color: #28a745; border-color: #28a745;")
          ),
          shiny::actionButton("saveBtn", "ADD IN", width = "100%"),
          # Modified button layout
          div(style = "margin-top: 20px;",
              shiny::actionButton("reset_view", "RESET", width = "32%"),
              shiny::actionButton("undo", "Undo", width = "32%"),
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
        ),

        shiny::tabPanel(
          "Calibration",
          shiny::textInput(inputId = "calib_path",
                           label = "Calibration data path",
                           value = "",
                           placeholder = "Set the desired calibration data path (.xlsx)",
                           width = "75%"
                           ),
          shiny::p(),
          shiny::actionButton("calib",
                              "RUN Calibration",
                              width = "50%"),
          shiny::fluidRow(
            class = "calibration-options",
            shiny::column(
              width = 6,
              shiny::radioButtons("save_plot",
                                  "Save plots ?",
                                  choices = list("Yes" = "Y", "No" = "N"),
                                  selected = "Y")
            ),
            shiny::column(
              width = 6,
              shiny::radioButtons("alt_data",
                                  "Laser or Barometer ?",
                                  choices = list("Laser" = "0", "Barometer" = "1"),
                                  selected = "1")
            )
          ),
          shiny::p(),
          shiny::wellPanel(
            shiny::fluidRow(shiny::strong("Diagnostic plot")),
            shiny::p(),
            shinycssloaders::withSpinner(
              shiny::plotOutput("checkm",
                                height = "600"),
              type = getOption("spinner.type",
                               default = 4)
            )
          ),
          shiny::p(),
          shiny::wellPanel(
            shiny::fluidRow(shiny::strong("Accuracy plot")),
            shiny::p(),
            shinycssloaders::withSpinner(
              shiny::plotOutput("variance",
                                height = "600"),
              type = getOption("spinner.type",
                               default = 4)
            )
          ),
          shiny::wellPanel(
            shiny::fluidRow(shiny::strong("Regression plot")),
            shiny::p(),
            shinycssloaders::withSpinner(
              shiny::plotOutput("mplot",
                                height = "600"),
              type = getOption("spinner.type",
                               default = 4)
            )
          )
        ),

        shiny::tabPanel(
          "Measured Whales",
          shiny::h1("Measurement distribution histogram"),
          shiny::sliderInput(
            "n_whales",
            "How many samples to show ?",
            min = 0,
            max = 100,
            value = 0
          ),
          shiny::p(),
          shiny::wellPanel(
            shiny::fluidRow(
              shiny::strong("Pixel measurements")),
            shiny::p(),
            shinycssloaders::withSpinner(
              shiny::plotOutput("lplot"),
              type = getOption("spinner.type",
                               default = 4)
              )
          ),
          shiny::wellPanel(
            shiny::fluidRow(
              shiny::strong("Estimated lengths (meters)")),
            shiny::p(),
            shinycssloaders::withSpinner(
              shiny::plotOutput("mwhale"),
              type = getOption("spinner.type",
                               default = 4)
            )
          )
        )
      )
      )
    )
  )
)
