# MedidoR 1.2.2 — New Features (branch `add_new_feat`)

Four UI/UX improvements for the **MedidoR** and **Calib** Shiny apps, developed in
six gated sprints on top of `origin/main @ 32c937c`. All measurements remain in
**original image pixel coordinates**; nothing on disk is ever modified except the
output xlsx files.

## 1. Interactive frame viewer (MedidoR)

- New **Frame viewer** selector plus **Prev / Next** buttons in the sidebar to
  browse the image frames found in the working directory.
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
- Zooming while rotated maps the brushed box back through the inverse transform
  and zooms to its bounding box in original coordinates.
- The angle **resets to 0°** whenever the view returns to the full image
  (RESET, frame switch, upload, area re-selection).
- Pure helpers added: `crop_indices()`, `rotation_center()`, `rotate_coords()`,
  `display_transform()` (forward/inverse closures, empirically validated against
  `imrotate` within 2 px at arbitrary angles).

## Compatibility & guarantees

- **No changes** to `DESCRIPTION`, `NAMESPACE`, or exported API
  (`calib_GUI()`, `medidor_GUI()`, `dtfilter()`).
- Formulas unchanged: `C_Alt = F_Alt + TO_Alt`, `eGSD = round(OBJ_L/OBJ_P, 4)`,
  `LcGSD = cGSD * OBJ_P`, `EstLength = cGSD * Pixel`.
- xlsx schemas/names unchanged (`ImageID` column preserved).
- Only removed UI ID: `crop` (replaced by `reset_view`).
- Cross-platform (Windows / Linux / macOS); no new package dependencies.
- Test suite: **359 expectations, 0 failures**; `R CMD check`:
  **0 errors / 0 warnings / 0 notes**.

## Sprints & commits

| Sprint | Commit  | Feature                                   |
|--------|---------|-------------------------------------------|
| S1     | `cea1a2f` | Interactive frame viewer                |
| S2     | `93a5225` | Reactive zoom + RESET (CROP removed)    |
| S3     | `4d2f2ba` | N-point Body Length toggle              |
| S4     | `c4f4210` | Brush ROI direction fix via inverse mapping |
| S5     | `e1429e6` | Compact Body Length control + CLEAR     |
