# MedidoR 1.2.3 — New Features (branch `add_new_feat`)

This release consolidates the frame viewer, zoom, Body Length tracing and visual
rotation features with readability, layout and regression fixes for the
**MedidoR** and **Calib** Shiny apps on top of `origin/main @ 32c937c`.
All measurements remain in **original image pixel coordinates**. Zoom, rotation
and measurement never overwrite source images.

## 1. Interactive frame viewer (MedidoR + Calib)

- **Frame viewer** selector plus **Prev / Next** buttons above the image browse
  frames from a directory selected independently of the data working directory.
- A full-width directory button and a selectable, wrapping path box make long
  directory paths readable on desktop and narrow screens.
- A label always shows the frame currently on screen.
- Switching frames **resets the pending measurements** (traceable state) while
  keeping the metadata already entered.
- Works together with the existing upload flow; `inst/extdata` is never touched.

## 2. Reactive zoom with RESET (MedidoR + Calib)

- Dragging a box on the image now **zooms reactively** (debounced at 300 ms)
  instead of requiring a separate confirmation click.
- The legacy **CROP** button was **removed**; a **RESET** button restores the
  full-image view at any time.
- Plot clicks are ignored until an area of interest is selected.
- Once zoomed in, further brushes are ignored until **RESET**, including in the
  expanded view and after rotation. Measurement clicks remain available.

## 3. N-point Body Length tracing (MedidoR)

- A single **Body Length** toggle button starts/stops centerline tracing.
- Click consecutive points along the body axis (tip of rostrum, mid-body, fluke
  notch — **more than two points are allowed**).
- A live red polyline previews the trace while active; finishing the trace draws
  the perpendicular width guides distributed along the polyline by arc length
  (helpers `point_at_arc_fraction()` / `perpendiculars_along_polyline()`).
- Final measurements follow the existing `EstLength = cGSD * Pixel` contract.

## 4. Free-angle view rotation (MedidoR + Calib)

- After an area of interest is selected, a **Rotate view** slider
  (−180° … +180°, 1° steps) appears.
- The rotation is applied **in memory, only to the cropped region**
  (`imager::imrotate`, ~0.4 s on 4000×3000, debounced 300 ms).
- **Rotation is visual only**: clicks and brush selections are inverse-mapped to
  original image coordinates, so stored measurements, `iw` and all xlsx schemas
  are byte-identical to a non-rotated session.
- The angle **resets to 0°** whenever the view returns to the full image
  (RESET, frame switch, upload, or confirmed CLEAR).
- Pure helpers added: `crop_indices()`, `rotation_center()`, `rotate_coords()`,
  `display_transform()` (forward/inverse closures, empirically validated against
  `imrotate` within 2 px at arbitrary angles).

## Dataframe scrolling and zoom regression fixes

- Horizontal scrolling is configured in the `DT::datatable()` helper, not in
  `renderDataTable()` (which ignores options when given an existing widget).
  The Calib and MedidoR tabs share the same table options. Calib keeps the last
  column reachable and refreshes the table after **CREATE**, **IMPORT**, and
  **ADD-IN**, without rewriting imports or rounding stored numbers.
- The Calib brush observer now handles an unrotated view without calling the
  inverse transform on `NULL`, matching the existing MedidoR guard.
- Restored three value snapshots deleted during an earlier failing test run;
  their contents match the previous baselines exactly.

## Readability and responsive viewer

- Measurement strokes and markers are 10% larger than in the original 1.2.3
  viewer. MedidoR's perpendicular guides keep their dashed pattern and now use
  orange (`#FF7518`). Measurement geometry and units are unchanged.
- Explicit foreground/background colours fix labels on the light frame controls.
  Both apps' **Show entries** controls use near-black text on a light surface,
  including native dropdown options.
- The directory chooser uses dark surfaces and readable text, with distinct
  selection, hover, disabled, and keyboard-focus states. Native volume options,
  path fields, directory trees, and empty-content messages follow this palette.
- The chooser shows a large, labelled path field: paste a path, click **Go to
  path**, then **Select**. It reuses shinyFiles' path resolution.
- The image plot uses the main-panel width, with a window-filling **Expand plot**
  view (exit button or Esc). This works without the native browser fullscreen API;
  it preserves the same Shiny plot binding, original-coordinate measurements,
  zoom and rotation.
- Body Length is enlarged to match frame navigation controls. Sidebar footer
  padding and main-panel gutters prevent clipping. Calibration options are
  arranged side by side on desktop and stack on narrow screens.
- In-app instructions and the workflow vignette describe the current controls.
- Calib's instructions match MedidoR's header, step cards, typography, and
  spacing while retaining the calibration workflow and troubleshooting content.
  Browser regression tests check guide parity and rendered text contrast in
  both apps, as well as directory selection and focus/hover behaviour.
- Package metadata, application titles, README and this release document now
  identify version **1.2.3**. Install from GitHub branch `add_new_feat`; no merge
  into `main` is part of this release.

## Compatibility & guarantees

- Frame changes and CLEAR reset rotation and pending measurement state directly.
  Debounced brushes/rotations are tied to their originating view and are ignored
  after a reset or frame change. Frame metadata and saved rows are preserved.
- Body Length is in the plot toolbar in normal and expanded layouts, using one
  button and the same tracing state. A zoom drag no longer records a point.
- cGSD has four decimal places in the Dataframe tab without rounding stored
  calibrated values in the main or secondary workbook.
- Calibration import accepts the current `OBJ_P`/`OBJ_L`/`F_Alt` schema and the
  historical `Pixel`/`ObjLength`/`GPSAlt` schema. Legacy object length in
  centimetres is converted to metres; unrelated metadata is retained.
  Reading/importing does not overwrite the input workbook. An explicit save in
  Calib writes the normalized rows and new measurements using current columns.
  Missing required columns, partial schema mixtures and invalid numeric values
  are rejected. Existing missing measurements remain missing, not fabricated.
- Repeated expansion, real brushes, resize and rotation are regression-tested.
  The reported excessive zoom and inverted selection were not reproduced in
  the diagnostic runs; these observations are not claims of a confirmed fix.

- **No changes** to `NAMESPACE` or exported API
  (`calib_GUI()`, `medidor_GUI()`, `dtfilter()`).
- Formulas unchanged: `C_Alt = F_Alt + TO_Alt`, `eGSD = round(OBJ_L/OBJ_P, 4)`,
  `LcGSD = cGSD * OBJ_P`, `EstLength = cGSD * Pixel`.
- xlsx schemas/names unchanged (`ImageID` column preserved).
- Only removed UI ID: `crop` (replaced by `reset_view`).
- Cross-platform design (Windows / Linux / macOS); `shinyFiles` was added for
  directory selection. These regression fixes add no package dependencies.
- Validation results must refer to the current run; earlier reports of a clean
  check after failing browser tests were incorrect.

## Validation of frame-state and gesture fixes

- Full local suite: 703 passing expectations, no failures or skips. Three
  environment warnings reported dependencies built under R 4.6.2 when running
  R 4.6.1 (`caret`, `ggplot2`, `lattice`).
- Real-browser tests cover both apps, reverse brushes, repeated expansion,
  resize, 0/30/90-degree rotation, rotated brushes and clicks with hand jitter.
- An additional diagnostic resized the window during a held brush in both apps:
  Shiny cancelled the interrupted selection; reopening kept the full view and
  a fresh brush worked normally. Excessive zoom/inversion was not reproduced.
- `git diff --check` and the staged whitespace check passed.
- `devtools::check(manual = FALSE, error_on = "warning")`: 0 errors,
  0 warnings, 0 notes (Windows, R 4.6.1; tests and vignette rebuild included).

## Validation of legacy calibration compatibility

- Targeted compatibility, internal-helper and server-state tests: 134 passing
  expectations, no failures, test warnings or skips.
- Full local suite: 739 passing expectations, no failures, test warnings or
  skips. Dependencies were loaded before the tests; installed-package
  R-version warnings remain environment-specific.
- Tests cover unit conversion, metadata preservation, idempotence, malformed
  schemas/numbers, non-destructive reads, the historical 351-row workbook, and
  importing/appending/saving in Calib without mixed legacy/current columns.
- No measurement schemas, calibration formulas or bundled fixtures changed.
- `devtools::check(manual = FALSE, error_on = "warning")`: 0 errors,
  0 warnings, 0 notes; tests and vignette rebuild passed on Windows / R 4.6.1.

## Regression coverage for this branch update

- On desktop (1000 px) and narrow (600 px) viewports, Calib's last Dataframe
  column is visible after horizontal scrolling. Tests cover creating an empty
  table, importing current and legacy workbooks, numeric ordering, and
  appending a measurement while preserving prior rows and metadata in Excel.
- Real-browser tests exercise both apps with distinct frames: zoom lock,
  expansion and collapse, RESET or frame switches while a drag is held,
  jittered clicks, and confirmation or cancellation of CLEAR.
- The visual comparison uses identical images, viewports, zoom, and points
  for the previous and current stroke sizes.

## Sprints & commits

| Sprint | Commit  | Feature                                   |
|--------|---------|-------------------------------------------|
| S1     | `cea1a2f` | Interactive frame viewer                |
| S2     | `93a5225` | Reactive zoom + RESET (CROP removed)    |
| S3     | `4d2f2ba` | N-point Body Length toggle              |
| S4     | `2bddea1` | Free-angle view rotation                |

Follow-up adjustments: `298753b` (independent frames directory), `c4f4210`
(responsive scrolling), `e1429e6` (compact Body Length control and frame
notification), `4ac29c9` (CLEAR state changes), `e4dfc13` (MedidoR zoom guard
and ineffective renderer scroll options), `55e4c23` (UI class/width changes).
