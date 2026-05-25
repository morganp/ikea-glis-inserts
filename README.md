# IKEA GLIS Inserts - OpenSCAD Library

OpenSCAD library for generating custom tray inserts for IKEA GLIS boxes.
Define a full set of trays in one project file and render/export each one individually.

## Attribution

This project is a remix of **"Ikea GLIS inserts"** by **leperos**.

- Original: https://www.printables.com/model/1088153-ikea-glis-inserts
- Author: leperos (https://www.printables.com/@leperos)
- License: [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/)

This remix adds a reusable library interface and project-file workflow.
The STL geometry assets (`scad tools/`) are unchanged from the original.

## Files

| File | Purpose |
|------|---------|
| `glis_inserts_lib.scad` | Library -- include this in your project files |
| `glis_inserts_customizer.scad` | Single-tray customizer (OpenSCAD Customizer panel) |
| `glis_tray_set_example.scad` | Example project file for a full tray set |
| `scad tools/` | STL geometry assets from the original design |

## Quick Start

### OpenSCAD library install

Copy `glis_inserts_lib.scad` and the `scad tools/` folder to your OpenSCAD libraries directory:

- macOS: `~/Documents/OpenSCAD/libraries/glis-inserts/`
- Linux: `~/.local/share/OpenSCAD/libraries/glis-inserts/`
- Windows: `My Documents\OpenSCAD\libraries\glis-inserts\`

Then in your project file:

```scad
include <glis-inserts/glis_inserts_lib.scad>
```

### Defining a tray set

Copy `glis_tray_set_example.scad` and edit the `TRAYS` array:

```scad
include <glis_inserts_lib.scad>

SLICES = 3;       // divide the GLIS box into 3 vertical sections
RENDER_TRAY = -1; // -1 = preview all, 0/1/2 = export that tray

TRAYS = [
    [0, 2, 1, 30, 15],  // slice 0: x_cuts=2, y_cuts=1, x_off=30, y_off=15
    [1, 0, 0],          // slice 1: no dividers
    [2, 3, 1, 25, 15],  // slice 2: x_cuts=3, y_cuts=1, narrower x spacing
];
```

Each entry: `[slice_idx, x_cuts, y_cuts, x_off, y_off]`  
Trailing fields default to `x_cuts=0, y_cuts=0, x_off=30, y_off=15`.

Set `RENDER_TRAY = 0` (or 1, 2...) then **Render + Export STL** for each tray.

### Library API

```scad
// Single tray
glis_tray(
    slices          = 3,    // total slices dividing the box
    slice_idx       = 0,    // which slice (0-indexed)
    x_cuts          = 0,    // divider walls along X
    y_cuts          = 0,    // divider walls along Y
    x_off           = 30,   // X divider spacing (mm)
    y_off           = 15,   // Y divider spacing (mm)
    outer_thickness = 0,    // outer shell inset (mm)
    wall_thickness  = 1,    // divider wall thickness (mm)
    show_glis       = false // show transparent GLIS box for preview
);

// Full set spread out for overview
glis_tray_set(
    slices       = 3,
    tray_configs = [[0,2,1],[1,0,0],[2,3,1]],
    spread_x     = 110      // mm between trays in preview
);
```

## License

This remix is licensed under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) --
Attribution-NonCommercial, same as the original work.
