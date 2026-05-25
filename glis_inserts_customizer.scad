// glis_inserts_customizer.scad
// Single-tray customizer. Use the OpenSCAD Customizer panel to adjust parameters.
// For full tray sets, use glis_tray_set_example.scad instead.

include <glis_inserts_lib.scad>

// How many slices to divide the box into?
c = 3; // [1:6]
// Which slice to render? (0-indexed, must be < c)
g = 0; // [0:1, 1:2, 2:3, 3:4, 4:5, 5:6]
// Cuts in X axis
x = 2; // [0:8]
// Cuts in Y axis
y = 1; // [0:8]
// X cut spacing (mm)
x_off = 30; // [10:80]
// Y cut spacing (mm)
y_off = 15; // [10:40]
// Outer wall inset (mm)
thickness = 0; // [0:0.5:2]
// Divider wall thickness (mm)
thickness_2 = 1; // [1:0.5:2]
// Show GLIS box preview
var = false;

glis_tray(
    slices          = c,
    slice_idx       = g,
    x_cuts          = x,
    y_cuts          = y,
    x_off           = x_off,
    y_off           = y_off,
    outer_thickness = thickness,
    wall_thickness  = thickness_2,
    show_glis       = var
);
