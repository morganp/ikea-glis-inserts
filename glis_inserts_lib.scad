// glis_inserts_lib.scad
// Library for IKEA GLIS box tray inserts.
// Include this file in project files to build full tray sets.
//
// Slice geometry can be specified two ways:
//   slices          - equal-depth division of the box into N slices
//   slice_sizes     - array of per-tray heights. Each entry is either
//                       v <= 0      -> auto: take remaining height
//                       0 < v <= 1  -> fraction of total GLIS height
//                       v > 1       -> absolute mm
//                     When provided, overrides `slices`. Multiple auto entries
//                     share the remainder equally. Use one auto entry for
//                     100 % utilisation when other trays are in mm.
//
// Key parameters per tray:
//   slice_idx       - which slice to render (0-indexed into slices/slice_sizes)
//   x_cuts, y_cuts  - number of divider walls in X and Y
//   x_off, y_off    - spacing between divider walls (mm)
//   outer_thickness - inset the outer shell walls by this amount (mm)
//   wall_thickness  - divider wall thickness (mm)
//
// STL assets expected at: <lib_dir>/scad tools/main.stl
//                         <lib_dir>/scad tools/infill.stl
//                         <lib_dir>/scad tools/preview.stl

_GLIS_H = 62.9;

// -- Slice size resolution ----------------------------------------------------

function _glis_sum_to(v, n, i = 0, acc = 0) =
    i >= n ? acc : _glis_sum_to(v, n, i + 1, acc + v[i]);

// Resolve one entry to mm. 0 (or negative) = auto-fill sentinel, deferred.
function _glis_resolve_one(s) =
    s <= 0 ? 0 : (s <= 1 ? s * _GLIS_H : s);

// Normalise slice_sizes to absolute mm. Entries <=0 are "auto" placeholders;
// they share the remaining height (GLIS_H minus fixed entries) equally.
function _glis_norm_sizes(slice_sizes) =
    let (
        n         = len(slice_sizes),
        fixed     = [for (s = slice_sizes) _glis_resolve_one(s)],
        used      = _glis_sum_to(fixed, n),
        auto_cnt  = len([for (s = slice_sizes) if (s <= 0) 1]),
        remain    = max(_GLIS_H - used, 0),
        auto_h    = auto_cnt > 0 ? remain / auto_cnt : 0
    )
    [for (i = [0:n-1])
        slice_sizes[i] <= 0 ? auto_h : fixed[i]];

function _glis_resolve_sizes(slices, slice_sizes) =
    slice_sizes == undef
        ? [for (i = [0:slices-1]) _GLIS_H / slices]
        : _glis_norm_sizes(slice_sizes);

function _glis_z0(sizes, idx) = _glis_sum_to(sizes, idx);

// -- Internal helpers ---------------------------------------------------------

module _glis_slicer(slice_h, z0) {
    translate([0, 0, z0 + slice_h / 2])
        cube([200, 90, slice_h], center = true);
}

module _glis_remover(slice_h, z0) {
    difference() {
        translate([0, 0, _GLIS_H / 2])
            cube([201, 93, _GLIS_H + 0.05], center = true);
        _glis_slicer(slice_h, z0);
    }
}

module _glis_flooring(z0, outer_thickness, is_bottom) {
    if (!is_bottom)
        intersection() {
            translate([-100, -45, z0]) cube([200, 90, outer_thickness + 1]);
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
// Provide either `slices` (equal split) or `slice_sizes` (per-tray heights,
// mm > 1 or fraction <= 1). fill_level: 0=off, <=1=fraction of slice, >1=mm.
//
// Usage:
//   glis_tray(slices=3, slice_idx=0, x_cuts=2, y_cuts=1);
//   glis_tray(slice_sizes=[20, 15, 0.4], slice_idx=2);  // 20mm, 15mm, 40%
module glis_tray(
    slices          = 3,
    slice_idx       = 0,
    slice_sizes     = undef,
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
    sizes = _glis_resolve_sizes(slices, slice_sizes);
    n     = len(sizes);
    assert(slice_idx >= 0 && slice_idx < n,
        str("slice_idx ", slice_idx, " out of range for ", n, " slices"));

    slice_h = sizes[slice_idx];
    z0      = _glis_z0(sizes, slice_idx);
    z_top   = z0 + slice_h;
    is_top  = slice_idx == n - 1;
    fill_h  = fill_level <= 0 ? 0
            : fill_level <= 1 ? fill_level * slice_h
            : fill_level;

    difference() {
        import("scad tools/main.stl");
        _glis_outer_shell(outer_thickness);
        _glis_remover(slice_h, z0);
        // Funnel the inside top rim so the next tray's lip self-centres.
        // Skip on the topmost slice (nothing stacks above it).
        if (!is_top && stack_lip_h > 0 && stack_chamfer > 0)
            _glis_stack_chamfer_at(z_top, wall_thickness, stack_chamfer);
    }

    _glis_flooring(z0, outer_thickness, slice_idx == 0);

    intersection() {
        _glis_cutting(x_cuts, y_cuts, x_off, y_off, wall_thickness);
        difference() {
            import("scad tools/infill.stl");
            _glis_remover(slice_h, z0);
        }
    }

    if (fill_h > 0)
        intersection() {
            translate([-100, -45, z0]) cube([200, 90, fill_h]);
            import("scad tools/infill.stl");
        }

    if (slice_idx > 0 && stack_lip_h > 0)
        _glis_stack_lip_at(z0, wall_thickness, stack_lip_h, stack_chamfer);

    if (show_glis)
        color("GhostWhite", 0.5) import("scad tools/preview.stl");
}

// Downward-protruding stacking lip for a tray. Sized to the GLIS cross-section
// at the slice base and inset in X/Y by `inset` mm on each side so the lip
// drops into the top opening of the tray below when stacked outside the box.
//
// Uses projection(cut=true) for a true 2D slice at z_ref, then offset(delta=-inset)
// to inset horizontally by a literal mm distance. Previous scale-based math
// treated `inset` as a Z taper distance and produced ~3mm of horizontal inset
// per 1.2mm of wall thickness on a wide cross-section.
module _glis_xy_section(z_ref, inset, slab_h = 0.05) {
    translate([0, 0, z_ref])
        linear_extrude(height = slab_h)
            offset(delta = -inset)
                projection(cut = true)
                    translate([0, 0, -z_ref])
                        import("scad tools/infill.stl");
}

// Lip/chamfer placed at absolute z. Public wrappers below take slice_idx and
// resolve z from slices/slice_sizes.
module _glis_stack_lip_at(z0, wall_thickness, height, chamfer) {
    eps = 0.05;
    c   = min(chamfer, height - eps);
    hull() {
        translate([0, 0, -eps])
            _glis_xy_section(z0, wall_thickness, eps);
        translate([0, 0, -height])
            _glis_xy_section(z0, wall_thickness + c, eps);
    }
}

module _glis_stack_chamfer_at(z_top, wall_thickness, chamfer) {
    eps   = 0.05;
    inner = wall_thickness;
    outer = max(wall_thickness - chamfer, 0);
    hull() {
        translate([0, 0, -chamfer])
            _glis_xy_section(z_top, inner, eps);
        translate([0, 0, eps])
            _glis_xy_section(z_top, outer, eps);
    }
}

module glis_stack_lip(
    slices         = undef,
    slice_idx      = 0,
    slice_sizes    = undef,
    wall_thickness = 1,
    height         = 1.0,
    chamfer        = 0.4
) {
    sizes = _glis_resolve_sizes(slices, slice_sizes);
    assert(slice_idx >= 0 && slice_idx < len(sizes),
        str("slice_idx ", slice_idx, " out of range for ", len(sizes), " slices"));
    _glis_stack_lip_at(_glis_z0(sizes, slice_idx), wall_thickness, height, chamfer);
}

module glis_stack_chamfer(
    slices         = undef,
    slice_idx      = 0,
    slice_sizes    = undef,
    wall_thickness = 1,
    chamfer        = 0.4
) {
    sizes = _glis_resolve_sizes(slices, slice_sizes);
    assert(slice_idx >= 0 && slice_idx < len(sizes),
        str("slice_idx ", slice_idx, " out of range for ", len(sizes), " slices"));
    z_top = _glis_z0(sizes, slice_idx) + sizes[slice_idx];
    _glis_stack_chamfer_at(z_top, wall_thickness, chamfer);
}

// Render a full set of GLIS trays spread out for preview.
//
// tray_configs: array of per-tray overrides. Each entry is a vector:
//   [slice_idx]
//   [slice_idx, x_cuts]
//   [slice_idx, x_cuts, y_cuts]
//   [slice_idx, x_cuts, y_cuts, x_off]
//   [slice_idx, x_cuts, y_cuts, x_off, y_off]
//   [slice_idx, x_cuts, y_cuts, x_off, y_off, fill_level]
// Fields not supplied fall back to the defaults below.
//
// Provide either `slices` or `slice_sizes` (per-tray heights, mm or fraction).
//
// Usage:
//   glis_tray_set(slices=3, tray_configs=[[0,2,1],[1,0,0],[2,3,1]]);
//   glis_tray_set(slice_sizes=[0.25, 0.25, 0.5], tray_configs=[[0],[1],[2]]);
module glis_tray_set(
    slices          = undef,
    slice_sizes     = undef,
    tray_configs    = [],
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
    eff_slices = slices == undef ? 3 : slices;
    for (i = [0:len(tray_configs)-1]) {
        cfg = tray_configs[i];
        translate([i * spread_x, 0, 0])
            glis_tray(
                slices          = eff_slices,
                slice_sizes     = slice_sizes,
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
