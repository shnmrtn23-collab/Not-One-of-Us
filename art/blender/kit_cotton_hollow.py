"""Cotton Hollow, 1956: the modular town kit.

Every function builds one piece in an empty scene (Godot axes, metres).
build_kit.py bakes and exports each one to models/kit/<name>.glb.

Grid (see art/README.md):
  - Wall modules are 4 m wide and 3.5 m tall (one floor). Pivot: bottom
    centre of the street face. The wall runs x -2..2, y 0..3.5 and goes back
    from z 0 to z -0.25. Stack floors at y 3.5, 7.0.
  - Roofs sit on top of the wall (pivot at the wall top, street face) and
    cover a building 8 m deep.
  - Props: pivot at the bottom centre.
"""
import math

from kit_lib import box, cyl, gable

W = 4.0     # module width
H = 3.5     # floor height
T = 0.25    # wall thickness
DEPTH = 8.0  # building depth the roofs cover


# --- shared bits --------------------------------------------------------------

def _gaps(x0, x1, y0, y1, holes):
    """Split the rectangle x0..x1, y0..y1 into boxes that avoid `holes`
    (each (hx0, hx1, hy0, hy1)). Returns [(x0, x1, y0, y1), ...]."""
    xs = sorted({x0, x1, *[h[0] for h in holes], *[h[1] for h in holes]})
    xs = [x for x in xs if x0 <= x <= x1]
    out = []
    for a, b in zip(xs, xs[1:]):
        mid = (a + b) / 2
        cover = sorted((h[2], h[3]) for h in holes if h[0] < mid < h[1])
        y = y0
        for hy0, hy1 in cover:
            if hy0 > y:
                out.append((a, b, y, min(hy0, y1)))
            y = max(y, hy1)
        if y < y1:
            out.append((a, b, y, y1))
    return [r for r in out if r[1] - r[0] > 0.01 and r[3] - r[2] > 0.01]


def _slab(holes, material, z0=0.0, z1=-T, y0=0.0, y1=H, x0=-W / 2, x1=W / 2, uv=1.0):
    for (a, b, c, d) in _gaps(x0, x1, y0, y1, holes):
        box((b - a, d - c, abs(z1 - z0)), ((a + b) / 2, (c + d) / 2, (z0 + z1) / 2), material, bevel=0.0, uv_scale=uv)


def _siding(holes):
    """Lapped clapboards over a backing slab, cut around openings."""
    _slab(holes, "Siding", z0=-0.07, z1=-T)
    board = 0.2
    n = int(H / board)
    for i in range(n):
        y = i * board
        for (a, b, c, d) in _gaps(-W / 2, W / 2, y, y + board, holes):
            box((b - a, board + 0.02, 0.035), ((a + b) / 2, (c + d) / 2, -0.045), "Siding", bevel=0.006, rot=(-5, 0, 0))
    # Corner boards and a frieze under the eaves.
    for x in (-W / 2 + 0.08, W / 2 - 0.08):
        box((0.16, H, 0.06), (x, H / 2, -0.02), "Trim")
    box((W, 0.22, 0.06), (0, H - 0.11, -0.02), "Trim")


def _window(x, y0, w, h, z_glass=-0.14, shutters=True, frame="Trim", sill="Trim"):
    xc, yc = x, y0 + h / 2
    box((w, h, 0.02), (xc, yc, z_glass), "K_Glass", bevel=0.0)
    # Sash bars: a six-over-six feel without the triangles.
    box((0.04, h, 0.04), (xc, yc, z_glass + 0.02), frame, bevel=0.0)
    box((w, 0.05, 0.05), (xc, yc, z_glass + 0.02), frame, bevel=0.0)
    for t in (-1, 1):
        box((0.11, h + 0.2, 0.08), (xc + t * (w / 2 + 0.055), yc, -0.02), frame)
    box((w + 0.22, 0.14, 0.08), (xc, y0 + h + 0.07, -0.02), frame)
    box((w + 0.34, 0.06, 0.18), (xc, y0 - 0.03, 0.03), sill)
    if shutters:
        for t in (-1, 1):
            sx = xc + t * (w / 2 + 0.11 + 0.22)
            box((0.42, h, 0.04), (sx, yc, 0.0), "Shutter", bevel=0.006)
            for k in range(7):
                box((0.36, 0.035, 0.03), (sx, y0 + 0.12 + k * (h - 0.24) / 6, 0.03), "Shutter", bevel=0.0, rot=(25, 0, 0))


def _door(x, w=1.0, h=2.2, z=-0.14, glass=True, frame="Trim"):
    box((w, h, 0.06), (x, h / 2, z), "Door")
    # Raised panels.
    for (py, ph) in ((0.25, 0.7), (1.05, 0.55)):
        for t in (-1, 1):
            box((w * 0.32, ph, 0.03), (x + t * w * 0.21, py + ph / 2, z + 0.04), "Door", bevel=0.008)
    if glass:
        box((w * 0.7, 0.45, 0.02), (x, 1.85, z + 0.035), "K_Glass", bevel=0.0)
    box((0.05, 0.05, 0.08), (x + w * 0.38, 1.0, z + 0.07), "Metal", bevel=0.0)  # knob
    for t in (-1, 1):
        box((0.12, h + 0.12, 0.08), (x + t * (w / 2 + 0.06), (h + 0.12) / 2, -0.02), frame)
    box((w + 0.24, 0.16, 0.09), (x, h + 0.08, -0.02), frame)


# --- walls --------------------------------------------------------------------

def wall_siding():
    _siding([])


def wall_siding_window():
    hole = (-0.55, 0.55, 0.9, 2.4)
    _siding([hole])
    _window(0.0, 0.9, 1.1, 1.5)


def wall_siding_door():
    hole = (-0.5, 0.5, 0.0, 2.2)
    _siding([hole])
    _door(0.0)
    box((1.5, 0.18, 0.45), (0.0, 0.09, 0.22), "Concrete")


def wall_brick():
    _slab([], "Brick")
    box((W, 0.14, 0.05), (0, H - 0.3, 0.02), "Concrete")  # belt course
    box((W, 0.3, 0.04), (0, 0.15, 0.015), "Concrete")    # water table


def wall_brick_upper():
    holes = [(-1.35, -0.55, 0.8, 2.6), (0.55, 1.35, 0.8, 2.6)]
    _slab(holes, "Brick")
    for (a, b, c, d) in holes:
        x = (a + b) / 2
        w = b - a
        box((w, d - c, 0.02), (x, (c + d) / 2, -0.16), "K_Glass", bevel=0.0)
        box((0.05, d - c, 0.05), (x, (c + d) / 2, -0.14), "Trim", bevel=0.0)
        box((w, 0.05, 0.05), (x, c + (d - c) * 0.55, -0.14), "Trim", bevel=0.0)
        box((w + 0.2, 0.18, 0.06), (x, d + 0.09, 0.02), "Concrete")   # lintel
        box((w + 0.16, 0.08, 0.14), (x, c - 0.04, 0.05), "Concrete")  # sill
    box((W, 0.14, 0.05), (0, H - 0.3, 0.02), "Concrete")


def wall_storefront():
    """Brick piers, two display windows, a recessed door, transom, sign band
    and a striped awning. The sign is blank: Godot puts the words on."""
    # Piers and the sign band.
    for t in (-1, 1):
        box((0.4, H, T), (t * 1.8, H / 2, -T / 2), "Brick", bevel=0.0)
    box((3.2, 0.9, T), (0, 3.05, -T / 2), "Brick", bevel=0.0)
    box((3.0, 0.62, 0.05), (0, 3.02, 0.03), "Sign")
    box((3.1, 0.06, 0.08), (0, 2.68, 0.03), "Trim")
    # Display windows, kickplates and the transom.
    for t in (-1, 1):
        x = t * 1.075
        box((1.05, 0.5, 0.12), (x, 0.25, -0.06), "Wood")
        box((1.05, 1.75, 0.02), (x, 1.375, -0.1), "K_Glass", bevel=0.0)
        box((1.05, 0.05, 0.06), (x, 2.27, -0.08), "Trim", bevel=0.0)
        box((0.05, 2.1, 0.08), (t * 0.575, 1.3, -0.08), "Trim", bevel=0.0)
    box((3.2, 0.3, 0.02), (0, 2.45, -0.1), "K_Glass", bevel=0.0)
    for k in range(-3, 4):
        box((0.04, 0.3, 0.05), (k * 0.45, 2.45, -0.08), "Trim", bevel=0.0)
    # The recessed door: floor, side glass, the door itself.
    box((1.1, 0.04, 0.7), (0, 0.02, -0.35), "Concrete", bevel=0.0)
    for t in (-1, 1):
        box((0.02, 2.2, 0.7), (t * 0.55, 1.1, -0.35), "K_Glass", bevel=0.0)
    _door(0.0, w=0.9, h=2.2, z=-0.72, glass=True)
    # Awning: alternating stripes, sloped out over the sidewalk.
    n = 8
    sw = 3.4 / n
    slope = math.degrees(math.atan2(0.45, 1.4))
    for i in range(n):
        x = -1.7 + sw * (i + 0.5)
        m = "Awning" if i % 2 == 0 else "Canvas"
        box((sw, 0.03, 1.46), (x, 2.42, 0.7), m, bevel=0.0, rot=(slope, 0, 0))
        box((sw, 0.28, 0.02), (x, 2.08, 1.42), m, bevel=0.0)
    for t in (-1, 1):
        box((0.03, 0.03, 1.5), (t * 1.7, 2.42, 0.7), "Metal", bevel=0.0, rot=(slope, 0, 0))


# --- roofs and corners --------------------------------------------------------

def roof_gable():
    """Ridge runs along x; covers one 4 m module of an 8 m deep building.
    Pivot at the wall top, street face. Shingles in overlapping rows."""
    rise = 2.4
    over = 0.35
    k = rise / (DEPTH / 2)
    ang = math.degrees(math.atan(k))
    run = DEPTH / 2 + over
    seg = math.hypot(run, run * k)
    rows = 12
    for side in (1, -1):  # 1 = street side, -1 = back
        for r in range(rows):
            f = (r + 0.5) / rows
            dz = run * (1 - f)              # distance from the ridge line
            z = -DEPTH / 2 + side * dz
            y = rise - dz * k + 0.1
            box((W + 0.02, 0.05, seg / rows + 0.1), (0, y, z), "Roof", bevel=0.0, rot=(side * ang, 0, 0))
        box((W + 0.02, 0.2, 0.04), (0, -over * k + 0.02, -DEPTH / 2 + side * (run + 0.02)), "Trim", bevel=0.0)
    box((W + 0.02, 0.14, 0.22), (0, rise + 0.14, -DEPTH / 2), "Roof", bevel=0.0)  # ridge cap


def roof_gable_end():
    """The siding triangle that closes the end of a gable run, with a vent.
    Sits at x 0 facing +x; place it at the end of the run."""
    gable(DEPTH, 2.4, 0.2, (0, 0, -DEPTH / 2), "Siding")
    box((0.06, 0.5, 0.5), (0.12, 1.0, -DEPTH / 2), "Trim")


def roof_flat():
    """Parapet, coping and a tar roof behind it. Pivot at the wall top."""
    box((W, 0.7, T), (0, 0.35, -T / 2), "Brick", bevel=0.0)
    box((W + 0.04, 0.12, T + 0.12), (0, 0.76, -T / 2), "Concrete")
    box((W, 0.1, DEPTH - T), (0, 0.15, -T - (DEPTH - T) / 2), "K_Dark", bevel=0.0)


def corner_post():
    """Siding corner board for where two runs meet at 90 degrees."""
    box((0.3, H, 0.3), (0, H / 2, -0.15), "Trim")


# --- porch and steps ----------------------------------------------------------

def porch():
    """A 4 m front porch: deck, posts, rail with a gap for the steps, shed roof."""
    d = 2.4
    box((W, 0.15, d), (0, 0.5, d / 2), "Wood")
    box((W, 0.43, 0.05), (0, 0.215, d - 0.03), "Trim")
    posts = (-1.85, 1.85)
    for x in posts:
        box((0.16, 2.6, 0.16), (x, 1.85, d - 0.12), "Trim")
    box((W, 0.2, 0.16), (0, 3.2, d - 0.12), "Trim")
    box((W + 0.3, 0.1, d + 0.4), (0, 3.4, d / 2 + 0.1), "Roof", rot=(-8, 0, 0))
    for (a, b) in ((-1.85, -0.6), (0.6, 1.85)):
        box((b - a, 0.08, 0.08), ((a + b) / 2, 1.5, d - 0.12), "Trim")
        box((b - a, 0.06, 0.06), ((a + b) / 2, 0.7, d - 0.12), "Trim")
        n = int((b - a) / 0.15)
        for k in range(1, n):
            box((0.04, 0.8, 0.04), (a + k * (b - a) / n, 1.1, d - 0.12), "Trim", bevel=0.0)


def steps():
    for i in range(3):
        box((1.4, 0.18, 0.32), (0, 0.09 + i * 0.18, 0.96 - i * 0.32 - 0.16), "Concrete")


# --- fences, poles, street furniture -------------------------------------------

def fence_picket():
    """2 m of white picket fence, a post at each end."""
    for x in (-1.0, 1.0):
        box((0.1, 1.15, 0.1), (x, 0.575, 0), "Trim")
        box((0.13, 0.06, 0.13), (x, 1.17, 0), "Trim")
    for y in (0.3, 0.8):
        box((2.0, 0.08, 0.03), (0, y, -0.05), "Trim", bevel=0.0)
    for k in range(11):
        x = -0.9 + k * 0.18
        box((0.08, 0.9, 0.025), (x, 0.5, -0.025), "Trim", bevel=0.0)
        box((0.057, 0.057, 0.025), (x, 0.95, -0.025), "Trim", bevel=0.0, rot=(0, 0, 45))


def fence_rail():
    """4 m of split-rail farm fence."""
    for x in (-2.0, 0.0, 2.0):
        box((0.14, 1.3, 0.14), (x, 0.65, 0), "Wood", bevel=0.02)
    for y in (0.4, 0.75, 1.1):
        box((4.0, 0.1, 0.07), (0, y, 0.09), "Wood", bevel=0.015)


def telephone_pole():
    cyl(0.13, 9.0, (0, 4.5, 0), "Wood", verts=10)
    box((2.2, 0.12, 0.12), (0, 8.3, 0), "Wood")
    for t in (-1, 1):
        box((0.05, 0.6, 0.05), (t * 0.45, 8.05, 0), "Wood", bevel=0.0, rot=(0, 0, t * 35))
    for x in (-0.95, -0.55, 0.55, 0.95):
        cyl(0.045, 0.14, (x, 8.43, 0), "K_Dark", verts=8)
    cyl(0.22, 0.6, (0, 7.3, 0.3), "Metal", verts=12)


def street_lamp():
    cyl(0.09, 4.8, (0, 2.4, 0), "Concrete", verts=10)
    cyl(0.16, 0.5, (0, 0.25, 0), "Concrete", verts=10)
    box((0.07, 0.07, 1.1), (0, 4.75, 0.5), "Metal", bevel=0.0)
    box((0.07, 0.3, 0.07), (0, 4.65, 1.02), "Metal", bevel=0.0)
    cyl(0.32, 0.18, (0, 4.45, 1.02), "Metal", verts=14)
    cyl(0.18, 0.06, (0, 4.34, 1.02), "K_Bulb", verts=12)


def mailbox():
    box((0.1, 1.05, 0.1), (0, 0.525, 0), "Wood")
    box((0.22, 0.18, 0.48), (0, 1.14, 0), "Metal")
    cyl(0.11, 0.48, (0, 1.23, 0), "Metal", verts=12, rot=(90, 0, 0))
    box((0.03, 0.22, 0.05), (0.13, 1.3, -0.12), "Shutter", bevel=0.0)


def hydrant():
    cyl(0.14, 0.6, (0, 0.3, 0), "Metal", verts=12)
    cyl(0.18, 0.07, (0, 0.035, 0), "Metal", verts=12)
    cyl(0.16, 0.06, (0, 0.62, 0), "Metal", verts=12)
    cyl(0.08, 0.12, (0, 0.71, 0), "Metal", verts=8)
    for t in (-1, 1):
        cyl(0.055, 0.12, (t * 0.18, 0.42, 0), "Metal", verts=8, rot=(0, 0, 90))
    cyl(0.07, 0.1, (0, 0.42, 0.17), "Metal", verts=8, rot=(90, 0, 0))


def bench():
    for k in range(3):
        box((1.8, 0.04, 0.12), (0, 0.45, 0.14 - k * 0.15), "Wood", bevel=0.006)
    for k in range(2):
        box((1.8, 0.12, 0.04), (0, 0.62 + k * 0.17, -0.21), "Wood", bevel=0.006, rot=(-10, 0, 0))
    for t in (-1, 1):
        box((0.05, 0.45, 0.4), (t * 0.75, 0.225, 0.0), "Metal", bevel=0.0)
        box((0.05, 0.5, 0.05), (t * 0.75, 0.7, -0.22), "Metal", bevel=0.0)


def trash_can():
    cyl(0.28, 0.85, (0, 0.425, 0), "Metal", verts=14)
    for y in (0.2, 0.45, 0.7):
        cyl(0.29, 0.04, (0, y, 0), "Metal", verts=14)
    cyl(0.31, 0.06, (0, 0.88, 0), "Metal", verts=14)
    box((0.16, 0.05, 0.05), (0, 0.94, 0), "Metal", bevel=0.0)


def crate():
    box((0.9, 0.9, 0.9), (0, 0.45, 0), "Wood", bevel=0.02)
    for t in (-1, 1):
        box((0.92, 0.12, 0.92), (0, 0.45 + t * 0.36, 0), "Wood", bevel=0.01)
        box((0.12, 0.92, 0.92), (t * 0.36, 0.45, 0), "Wood", bevel=0.01)


def barrel():
    cyl(0.32, 0.95, (0, 0.475, 0), "Wood", verts=16)
    cyl(0.35, 0.6, (0, 0.475, 0), "Wood", verts=16)
    for y in (0.12, 0.83, 0.35, 0.6):
        cyl(0.345 if y in (0.35, 0.6) else 0.325, 0.04, (0, y, 0), "Metal", verts=16)


def cotton_bale():
    """A wrapped 1950s gin bale: lumpy white with canvas and steel bands."""
    box((1.4, 0.9, 0.7), (0, 0.45, 0), "Cotton", bevel=0.08)
    for x in (-0.45, 0.0, 0.45):
        box((0.05, 0.94, 0.74), (x, 0.45, 0), "Metal", bevel=0.0)
    box((1.42, 0.5, 0.72), (0, 0.45, 0), "Canvas", bevel=0.04)


def hay_bale():
    box((1.0, 0.45, 0.5), (0, 0.225, 0), "K_Hay", bevel=0.05)
    for x in (-0.25, 0.25):
        box((0.03, 0.47, 0.52), (x, 0.225, 0), "Wood", bevel=0.0)


def sign_board():
    """A blank 2 m roadside sign; Godot writes on it."""
    for t in (-1, 1):
        box((0.1, 2.2, 0.1), (t * 0.85, 1.1, 0), "Wood")
    box((2.0, 0.9, 0.06), (0, 1.75, 0.07), "Sign")
    box((2.06, 0.96, 0.03), (0, 1.75, 0.03), "Wood", bevel=0.0)


PIECES = [
    wall_siding, wall_siding_window, wall_siding_door,
    wall_brick, wall_brick_upper, wall_storefront,
    roof_gable, roof_gable_end, roof_flat, corner_post,
    porch, steps,
    fence_picket, fence_rail, telephone_pole, street_lamp,
    mailbox, hydrant, bench, trash_can,
    crate, barrel, cotton_bale, hay_bale, sign_board,
]
