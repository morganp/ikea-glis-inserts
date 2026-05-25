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
// fill_level: 0 = no fill, 0 < v <= 1 = fraction of slice height, v > 1 = mm
//
// Usage:
//   glis_tray(slices=3, slice_idx=0, x_cuts=2, y_cuts=1);
//   glis_tray(slices=3, slice_idx=0, fill_level=0.5);         // 50% fill
module glis_tray(
    slices          = 3,
    slice_idx       = 0,
    x_cuts          = 0,
    y_cuts          = 0,
    x_off           = 30,
    y_off           = 15,
    outer_thickness = 0,
    wall_thickness  = 1,
    fill_level      = 0,
    show_glis       = false,
    stack_lip_h     = 1.0,
    stack_chamfer   = 0.4
) {
    assert(slice_idx >= 0 && slice_idx < slices,
        str("slice_idx ", slice_idx, " out of range for slices=", slices));

    slice_h = _GLIS_H / slices;
    z0      = slice_idx * slice_h;
    fill_h  = fill_level <= 0 ? 0
            : fill_level <= 1 ? fill_level * slice_h
            : fill_level;

    difference() {
        import("scad tools/main.stl");
        _glis_outer_shell(outer_thickness);
        _glis_remover(slices, slice_idx);
        // Funnel the inside top rim so the next tray's lip self-centres.
        // Skip on the topmost slice (nothing stacks above it).
        if (slice_idx < slices - 1 && stack_lip_h > 0 && stack_chamfer > 0)
            glis_stack_chamfer(
                slices         = slices,
                slice_idx      = slice_idx,
                wall_thickness = wall_thickness,
                chamfer        = stack_chamfer
            );
    }

    _glis_flooring(slices, slice_idx, outer_thickness);

    intersection() {
        _glis_cutting(x_cuts, y_cuts, x_off, y_off, wall_thickness);
        difference() {
            import("scad tools/infill.stl");
            _glis_remover(slices, slice_idx);
        }
    }

    if (fill_h > 0)
        intersection() {
            translate([-100, -45, z0]) cube([200, 90, fill_h]);
            import("scad tools/infill.stl");
        }

    if (slice_idx > 0 && stack_lip_h > 0)
        glis_stack_lip(
            slices         = slices,
            slice_idx      = slice_idx,
            wall_thickness = wall_thickness,
            height         = stack_lip_h,
            chamfer        = stack_chamfer
        );

    if (show_glis)
        color("GhostWhite", 0.5) import("scad tools/preview.stl");
}

// Downward-protruding stacking lip for a tray. Sized to the GLIS cross-section
// at the slice base and inset in X/Y by wall_thickness so the lip drops into
// the top opening of the tray below when stacked outside the box.
//
// Reuses the per-mm taper rates from _glis_outer_shell:
//   X: 0.026 / 2 = 0.013 per mm
//   Y: 0.0462 / 2 = 0.0231 per mm
// Inset on each side = wall_thickness, so total scale reduction = 2*wall_t*rate.
// Thin XY cross-section of the GLIS infill at z_ref, scaled around origin to
// inset by `inset` mm on each side. Used by lip / chamfer builders below.
module _glis_xy_section(z_ref, inset, slab_h = 0.05) {
    sx = 2 * inset * 0.013;
    sy = 2 * inset * 0.0231;
    scale([1 - sx, 1 - sy, 1])
        intersection() {
            translate([-100, -45, z_ref])
                cube([200, 90, slab_h]);
            import("scad tools/infill.stl");
        }
}

module glis_stack_lip(
    slices,
    slice_idx,
    wall_thickness = 1,
    height         = 1.0,
    chamfer        = 0.4
) {
    assert(slice_idx >= 0 && slice_idx < slices,
        str("slice_idx ", slice_idx, " out of range for slices=", slices));

    z0  = slice_idx * (_GLIS_H / slices);
    eps = 0.05;
    c   = min(chamfer, height - eps);   // can't exceed lip height

    hull() {
        // Top of lip (sits flush against tray base): inset = wall_thickness.
        translate([0, 0, -eps])
            _glis_xy_section(z0, wall_thickness, eps);
        // Bottom of lip: extra `chamfer` inset for 45-degree print-friendly bevel.
        translate([0, 0, -height])
            _glis_xy_section(z0, wall_thickness + c, eps);
    }
}

// Reciprocal funnel cut from the interior top rim of a tray so an upper tray's
// chamfered stack lip self-centres on drop-in. Subtract from the tray body.
module glis_stack_chamfer(
    slices,
    slice_idx,
    wall_thickness = 1,
    chamfer        = 0.4
) {
    assert(slice_idx >= 0 && slice_idx < slices,
        str("slice_idx ", slice_idx, " out of range for slices=", slices));

    z_top = (slice_idx + 1) * (_GLIS_H / slices);
    eps   = 0.05;
    inner = wall_thickness;
    outer = max(wall_thickness - chamfer, 0);  // wider opening at the rim

    hull() {
        // Narrow base of funnel, `chamfer` below the rim: matches inner wall.
        translate([0, 0, -chamfer])
            _glis_xy_section(z_top, inner, eps);
        // Wide mouth at the rim, with eps overshoot for clean cut.
        translate([0, 0, eps])
            _glis_xy_section(z_top, outer, eps);
    }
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
// tray_configs entry format (all fields after slice_idx are optional):
//   [slice_idx]
//   [slice_idx, x_cuts]
//   [slice_idx, x_cuts, y_cuts]
//   [slice_idx, x_cuts, y_cuts, x_off]
//   [slice_idx, x_cuts, y_cuts, x_off, y_off]
//   [slice_idx, x_cuts, y_cuts, x_off, y_off, fill_level]
module glis_tray_set(
    slices,
    tray_configs,
    x_cuts_default  = 0,
    y_cuts_default  = 0,
    x_off_default   = 30,
    y_off_default   = 15,
    outer_thickness = 0,
    wall_thickness  = 1,
    fill_level      = 0,
    spread_x        = 110,
    stack_lip_h     = 1.0,
    stack_chamfer   = 0.4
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
                fill_level      = len(cfg) > 5 ? cfg[5] : fill_level,
                outer_thickness = outer_thickness,
                wall_thickness  = wall_thickness,
                stack_lip_h     = stack_lip_h,
                stack_chamfer   = stack_chamfer
            );
    }
}
