# Art pipeline: Not One of Us

The full art bible (style, character sheets, ComfyUI prompts) lives in the
Claude Doc "Not One of Us: Art Bible". This file covers the conventions
the code relies on.

## The look in one line
1956 noir in black-and-white. The film shader turns everything grey, so
**silhouette, value and edge light** carry the image. Colour still matters,
because it decides the grey. See `reference/value_guide.png`.

## Folders
| Path | What |
|---|---|
| `art/blender/kit_lib.py` | helpers: boxes in Godot axes, named materials, bake, export |
| `art/blender/kit_cotton_hollow.py` | one function per kit piece (`PIECES`) |
| `art/blender/build_kit.py` | builds and exports pieces to `models/kit/*.glb` |
| `art/blender/textures/` | tiling textures picked up by material name (`brick.png` = `Brick`) |
| `art/reference/` | cast lineup, value guide, style frames (use these as ComfyUI references) |
| `models/kit/` | exported pieces (Godot imports these) |
| `models/characters/` | finished characters from the ComfyUI pipeline (create when the first one lands) |
| `scenery/kit.gd` | `Kit.place(piece, parent, pos, rot_y, colors)` and `Kit.recolor()` |
| `scenery/kit_building.gd` | `KitBuilding`: house / store / brick buildings from modules |
| `scenes/kit_preview.tscn` | the style-test block (F6 it; arrow keys orbit, mouse wheel zooms) |

## Building the kit
- **Blender UI or the blender-lab MCP:**
  `import sys; sys.path.insert(0, r"C:\Users\shnmr\Documents\SaucerDriveIn\art\blender"); import build_kit; build_kit.run()`
- **One piece:** `build_kit.run(only=["wall_storefront"])`
- **Shell:** `python art/blender/build_kit.py` (needs `pip install bpy`)
- `run()` starts each piece from an empty scene, so save your open .blend first.

## Grid and pivots
- Godot axes: x right, y up, the street is +z, the building goes back toward -z.
- Wall modules are **4 m wide and 3.5 m tall**. The pivot is the bottom centre of the street face. A wall spans x -2..2, y 0..3.5, z 0..-0.25. Stack floors at y 3.5 and 7.0.
- Roofs sit on the wall top (pivot at the wall top, street face) and cover an 8 m deep building.
- Props: pivot at the bottom centre, front facing +z.

## Material names = the contract
Godot recolours by material name, so a ComfyUI or hand-made replacement
must use the same names:

`Siding Trim Brick Roof Door Shutter Awning Sign Wood Metal Concrete Cotton Canvas`

Names starting with `K_` keep their own colour: `K_Glass`, `K_Bulb` (emissive), `K_Dark`, `K_Hay`.

## Swapping in better art
Any piece can be replaced by a better model, as long as it keeps the same
file name, pivot, size and material names. The tests (`tests/kit_test.tscn`)
check width, height, depth and names, so run them after a swap.

## Characters (ComfyUI → Blender → Godot)
1. Generate a front-view A-pose image with the prompts in the art bible, using `reference/cast_lineup.png` for proportions.
2. Turn it into a mesh with image-to-3D (Hunyuan3D / TRELLIS nodes).
3. In Blender, remesh or decimate to **5-15k triangles** and bake a normal map from the high-poly. Scale to the lineup height and put the feet at the origin, facing +z (Godot forward is -z; turn it 180°).
4. Rig it (Mixamo, or Rigify) and export as `.glb` with animations: `idle`, `walk`, `run`, `panic_run`, `stiff_walk` (pods), `turn` (the reveal), `hit`, `die`.
5. Townsfolk: keep the head as a separate bone named `head`, so the stare and the head snap tells work.
