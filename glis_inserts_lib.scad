// glis_inserts_lib.scad
// Library for IKEA GLIS box tray inserts.
// Include this file in project files to build full tray sets.
//
// Key parameters per tray:
//   slices          - how many vertical slices to divide the box into
//   slice_idx       - which slice to render (0-indexed)
//   x_cuts, y_cuts  - number of divider walls in X and Y
//   x_off, y_off    - spacing between divider walls (mm)
//   outer_thickness - inset the outer shell walls by this amount (mm)
//   wall_thickness  - divider wall thickness (mm)
//
// STL assets expected at: <lib_dir>/scad tools/main.stl
//                         <lib_dir>/scad tools/infill.stl
//                         <lib_dir>/scad tools/preview.stl

_GLIS_H = 62.9;

// -- Internal helpers ---------------------------------------------------------

module _glis_slicer(slices) {
    translate([0, 0, (_GLIS_H / 2) / slices])
        cube([200, 90, _GLIS_H / slices], center = true);
}

module _glis_selector(slices, slice_idx) {
    translate([0, 0, slice_idx * (_GLIS_H / slices)])
        _glis_slicer(slices);
}

module _glis_remover(slices, slice_idx) {
    difference() {
        translate([0, 0, _GLIS_H / 2])
            cube([201, 93, _GLIS_H + 0.05], center = true);
        _glis_selector(slices, slice_idx);
    }
}

module _glis_flooring(slices, slice_idx, outer_thickness) {
    f = slice_idx * (_GLIS_H / slices);
    if (slice_idx >= 1)
        intersection() {
            translate([-100, -45, f]) cube([200, 90, outer_thickness + 1]);
            import("scad tools/infill.stl");
        }
}

module _glis_outer_shell(outer_thickness) {
    step_x = outer_thickness / 2 * 0.026;
    step_y = outer_thickness / 2 * 0.0462;
    translate([0, 0, outer_thickness])
        scale([1 - step_x, 1 - step_y, 1])
            import("scad tools/infill.stl");
}

// Returns cut positions for an even number of cuts centered around origin.
function _glis_cut_pos_even(n, off) = [
    for (l = [0:n-1]) (l % 2 == 0 ? 1 : -1) * (floor(l / 2) * off + off / 2)
];

// Returns cut positions for an odd number of cuts centered around origin.
function _glis_cut_pos_odd(n, off) = [
    for (l = [0:n-1]) l == 0 ? 0 : (l % 2 == 1 ? 1 : -1) * floor((l + 1) / 2) * off
];

module _glis_cutting(x_cuts, y_cuts, x_off, y_off, wall_t) {
    if (x_cuts > 0) {
        xpos = x_cuts % 2 == 0
            ? _glis_cut_pos_even(x_cuts, x_off)
            : _glis_cut_pos_odd(x_cuts, x_off);
        for (p = xpos)
            translate([p, 0, 0]) cube([wall_t, 100, 200], center = true);
    }
    if (y_cuts > 0) {
        ypos = y_cuts % 2 == 0
            ? _glis_cut_pos_even(y_cuts, y_off)
            : _glis_cut_pos_odd(y_cuts, y_off);
        for (p = ypos)
            translate([0, p, 0]) cube([200, wall_t, 200], center = true);
    }
}

// -- Public API ---------------------------------------------------------------

// Render a single GLIS tray insert.
//
// Usage:
//   glis_tray(slices=3, slice_idx=0, x_cuts=2, y_cuts=1);
module glis_tray(
    slices          = 3,
    slice_idx       = 0,
    x_cuts          = 0,
    y_cuts          = 0,
    x_off           = 30,
    y_off           = 15,
    outer_thickness = 0,
    wall_thickness  = 1,
    show_glis       = false
) {
    assert(slice_idx >= 0 && slice_idx < slices,
        str("slice_idx ", slice_idx, " out of range for slices=", slices));

    difference() {
        import("scad tools/main.stl");
        _glis_outer_shell(outer_thickness);
        _glis_remover(slices, slice_idx);
    }

    _glis_flooring(slices, slice_idx, outer_thickness);

    intersection() {
        _glis_cutting(x_cuts, y_cuts, x_off, y_off, wall_thickness);
        difference() {
            import("scad tools/infill.stl");
            _glis_remover(slices, slice_idx);
        }
    }

    if (show_glis)
        color("GhostWhite", 0.5) import("scad tools/preview.stl");
}

// Render a full set of GLIS trays spread out for preview.
//
// tray_configs: array of per-tray overrides. Each entry is a vector:
//   [slice_idx]
//   [slice_idx, x_cuts]
//   [slice_idx, x_cuts, y_cuts]
//   [slice_idx, x_cuts, y_cuts, x_off]
//   [slice_idx, x_cuts, y_cuts, x_off, y_off]
// Fields not supplied fall back to the defaults below.
//
// Usage:
//   glis_tray_set(3, [[0,2,1],[1,0,0],[2,3,1]]);
module glis_tray_set(
    slices,
    tray_configs,
    x_cuts_default  = 0,
    y_cuts_default  = 0,
    x_off_default   = 30,
    y_off_default   = 15,
    outer_thickness = 0,
    wall_thickness  = 1,
    spread_x        = 110
) {
    for (i = [0:len(tray_configs)-1]) {
        cfg = tray_configs[i];
        translate([i * spread_x, 0, 0])
            glis_tray(
                slices          = slices,
                slice_idx       = cfg[0],
                x_cuts          = len(cfg) > 1 ? cfg[1] : x_cuts_default,
                y_cuts          = len(cfg) > 2 ? cfg[2] : y_cuts_default,
                x_off           = len(cfg) > 3 ? cfg[3] : x_off_default,
                y_off           = len(cfg) > 4 ? cfg[4] : y_off_default,
                outer_thickness = outer_thickness,
                wall_thickness  = wall_thickness
            );
    }
}
