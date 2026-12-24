# MedidoR: Aerial Photogrammetry Analysis Tool

<img src="man/figures/logo.png" align="right" width="80"/>

[![Version: 1.2.3](https://img.shields.io/badge/version-1.2.3-blue.svg)](https://github.com/deOliveira1996/MedidoR/tree/add_new_feat) [![License: LGPL v3](https://img.shields.io/badge/License-LGPL_v3-blue.svg)](https://www.gnu.org/licenses/lgpl-3.0) [![DOI: 10.5281/zenodo.15865769](https://img.shields.io/badge/DOI-10.5281/zenodo.15865769-green.svg)](https://doi.org/10.5281/zenodo.15865769)

`MedidoR` is an R package developed to optimize drone-based aerial photogrammetry for marine megafauna (eg., whales, dolphins, dugongs, and sharks). It provides interactive Shiny Graphical User Interfaces (GUIs) that seamlessly bridge the gap between empirical scale calibration modeling and automated morphometric body segmentation.

## Key Features

- **Integrated Scale Calibration:** Build linear regression models from reference flights over objects of known sizes to automatically correct drone barometric/altitude biases.
- **Statistical Validation:** Real-time generation of model diagnostic plots (Residuals vs Fitted, Q-Q Plot, Homogeneity of Variance) and accuracy metrics ($R^2$, RMSE, MAE).
- **Proportional Body Segmentation:** Automatically extracts body widths at 5% or 10% vertical intervals along the centerline for precise Body Condition Index (BCI) analysis.
- **Free Measurement Mode:** Flexible pixel-to-meter extraction for specific landmarks, body injuries, dorsal fins, or fluke widths.

## What's New in 1.2.3 (`add_new_feat`)

- **Independent frame directory:** Browse images above the plot using the frame
  selector and Prev / Next, without changing the spreadsheet working directory.
  In the chooser, paste a full path into the large **Paste or type a directory
  path** field, click **Go to path**, then **Select**. The full selected path
  remains visible and can be copied.
- **Responsive, expandable plot:** The plot fills the available panel width.
  **Expand plot** opens a window-filling view; **Exit expanded view** or **Esc**
  returns to the normal layout. This does not require native browser fullscreen.
- **Reactive zoom and visual rotation:** Drag a box to zoom automatically, use
  **RESET** for the full image, and **Rotate view** to align a selected region.
  After the first zoom, further drags are ignored until **RESET**. Source images
  and original-coordinate measurements are unchanged.
- **Body Length tracing:** The enlarged **Body Length** toggle starts/stops an
  N-point centerline (more than two points required), with perpendicular width
  guides distributed along the trace. The same toggle stays available in the
  expanded view. Zoom drags do not record measurement points.
- **More visible measurements:** Both viewers use 10% thicker measurement
  strokes and 10% larger markers. MedidoR's perpendicular width guides are
  dashed orange (`#FF7518`).
- **Fresh frame state:** Switching frames clears pending measurements, zoom and
  rotation, while preserving metadata and saved rows. cGSD is displayed with
  four decimal places; calibrated workbook values retain their precision.
- **Legacy calibration workbooks:** The apps accept `Pixel`/`ObjLength`/`GPSAlt`
  calibration data, converting object length from centimetres to metres and
  normalizing to `OBJ_P`/`OBJ_L`/`F_Alt`. Import is read-only; saving in Calib
  writes the current format. Measurement workbooks do not need this conversion.
- **Readable controls and safer layout:** Improved frame-panel and chooser
  contrast, larger buttons, main-panel margins, and a reachable sidebar footer.
  Both apps use near-black text in the **Show entries** selector and a dark
  directory dialog with readable fields, selection, and keyboard focus.
  Desktop panels scroll independently; narrow screens stack the panels.
  **Save plots** and **Laser or Barometer** are side by side on desktop.
- **Dataframe horizontal scrolling:** Both apps use the same table layout.
  Calib's last columns are reachable on desktop and narrow screens, and the
  table shows the current data after **CREATE**, **IMPORT**, and **ADD-IN**.
- **Regression fixes and instructions:** Zoom without rotation is guarded in
  both apps; free-measurement CLEAR resets pending state after confirmation.
  Saved spreadsheet rows are not deleted. Calib's instructions use the same
  header and step-card layout as MedidoR, with calibration-specific content.
  In-app guides and the workflow vignette describe the new controls.

See [NEWS-features.md](NEWS-features.md) for details. Exports, measurement
formulas and xlsx schemas (including `ImageID`) are preserved. These UI fixes
add no dependencies.

## Installation

Version **1.2.3** is on branch **`add_new_feat`**. Restart R before installing,
so that Windows does not lock an already loaded package. Do not load MedidoR
until installation finishes; removing the old package is not necessary.

``` r
if (!requireNamespace("pak", quietly = TRUE)) {
  install.packages("pak")
}

# Install the branch without requesting unrelated dependency upgrades
pak::pkg_install("deOliveira1996/MedidoR@add_new_feat", upgrade = FALSE)

library(MedidoR)
packageVersion("MedidoR") # expected: 1.2.3
```

## Usage

Launching the Application To start the MedidoR Shiny application:

``` r
library(MedidoR)

calib_GUI() # Calibration interface

medidor_GUI() # Morphometrics interface
```

Start with the **Instructions** tab. The complete workflow guide is available
through `vignette("medidor-workflow", package = "MedidoR")`.
Save pending measurements before switching frames. Body Length is available in
both viewer layouts; exit the expanded plot to access save controls.

## Contributing

- Contributing to `MedidoR`

Thank you for your interest in helping improve `MedidoR`! We welcome contributions from marine biologists, data analysts, and software engineers alike.

- Ways to Contribute

1.  **Report Bugs:** Submit an issue on our GitHub repository describing the error with a minimal reproducible example (`reprex`).
2.  **Feature Requests:** Open an issue to discuss new photogrammetric routines or support for novel drone sensors.
3.  **Code Contributions:** Fix open issues or implement features via Pull Requests.

- Pull Request Guidelines

- **Branching:** Always create a descriptive feature branch from the `develop` branch (e.g., `git checkout -b feature-gimbal-correction`). Do not push directly to `main`.

- **Code Style:** Follow the [tidyverse style guide](https://style.tidyverse.org/). Keep code clean and well-commented.

- **Testing:** `MedidoR` utilizes `testthat` and `shinytest2` to validate graphical interfaces. Before submitting any PR, execute `devtools::test()` locally to ensure all GUI states, image uploads, and crop functions are stable. If you introduce new features, you are expected to add corresponding tests.

- **Documentation:** Update functions documentation using `roxygen2` tags and regenerate package files using `devtools::document()`.

## Citation

If you use MedidoR in your research, please cite it as:

de Oliveira, L. L. (2026). MedidoR: Precision Aerial Photogrammetry for Marine Megafauna Research. Zenodo. <https://doi.org/10.5281/zenodo.15865769>

## License

This project is licensed under the GNU LGPL 3 - see the LICENSE file for details.

## Contact

For questions or support, please contact:

Lucas Lima de Oliveira - [oceano2014lucas\@gmail.com](mailto:oceano2014lucas@gmail.com)

GitHub issues: <https://github.com/deOliveira1996/MedidoR/issues>
