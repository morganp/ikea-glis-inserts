// glis_tray_set_example.scad
// Example project file: defines a full 3-tray insert set for an IKEA GLIS box.
//
// Workflow:
//   1. Set RENDER_TRAY = -1 to preview all trays side by side.
//   2. Set RENDER_TRAY = 0, 1, 2 ... to isolate one tray for STL export.

include <glis_inserts_lib.scad>

// Total number of vertical slices dividing the GLIS box.
SLICES = 3;

// Set to -1 to show all trays. Set to tray index (0-based) to export one.
RENDER_TRAY = -1; // [-1, 0, 1, 2]

// Shared wall settings.
OUTER_THICKNESS = 0;   // outer shell inset (mm)
WALL_THICKNESS  = 1;   // divider wall thickness (mm)

// Tray layout definitions: [slice_idx, x_cuts, y_cuts, x_off, y_off]
// Omit trailing fields to use defaults (x_off=30, y_off=15).
TRAYS = [
    [0, 2, 1, 30, 15],  // tray 0: 3 cols x 2 rows
    [1, 0, 0],          // tray 1: single compartment
    [2, 3, 1, 25, 15],  // tray 2: 4 cols x 2 rows (narrower x spacing)
];

// -- Render -------------------------------------------------------------------

if (RENDER_TRAY == -1) {
    glis_tray_set(
        slices          = SLICES,
        tray_configs    = TRAYS,
        outer_thickness = OUTER_THICKNESS,
        wall_thickness  = WALL_THICKNESS
    );
} else {
    cfg = TRAYS[RENDER_TRAY];
    glis_tray(
        slices          = SLICES,
        slice_idx       = cfg[0],
        x_cuts          = len(cfg) > 1 ? cfg[1] : 0,
        y_cuts          = len(cfg) > 2 ? cfg[2] : 0,
        x_off           = len(cfg) > 3 ? cfg[3] : 30,
        y_off           = len(cfg) > 4 ? cfg[4] : 15,
        outer_thickness = OUTER_THICKNESS,
        wall_thickness  = WALL_THICKNESS
    );
}
