"""Farm buildings for Cotton Hollow: the barn, windmill, silo and water tower.

Pivots and sizes match the old grey-box scripts (scenery/barn.gd,
windmill.gd, silo.gd, water_tower.gd), so they only swap their boxes for
these. Moving parts are separate pieces: barn_door, windmill_rotor.

Barn is the barn red (mid-dark grey on film), Trim the white boards.
"""
import math

import bpy

from kit_lib import box, cone, cyl, g2b, mat


def prism(pts, x0, x1, material, name="prism"):
    """A flat shape `pts` [(z, y), ...] in the z-y plane, extruded from x0 to x1."""
    me = bpy.data.meshes.new(name)
    n = len(pts)
    verts = [g2b(x0, y, z) for z, y in pts] + [g2b(x1, y, z) for z, y in pts]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    me.from_pydata(verts, [], faces)
    me.update()
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(mat(material))
    for p in me.polygons:
        p.use_smooth = False
    return ob


def _slab(z0, y0, z1, y1, length, thick, material):
    """A roof slab from (z0, y0) to (z1, y1), running `length` along x."""
    ln = math.hypot(z1 - z0, y1 - y0)
    ang = math.degrees(math.atan2(y1 - y0, z1 - z0))
    box((length, thick, ln), (0, (y0 + y1) / 2, (z0 + z1) / 2), material, bevel=0.03, rot=(-ang, 0, 0))


# --- Barn ---------------------------------------------------------------------
W, L, H = 9.0, 12.0, 5.0   # depth (x), length (z), wall height
DOOR_W, DOOR_H = 4.4, 4.0
GAMBREL = [(-L / 2, H), (L / 2, H), (L / 2 - 2.1, H + 2.6), (0, H + 4.0), (-L / 2 + 2.1, H + 2.6)]


def barn_shell():
    """A gambrel-roofed barn: board-and-batten walls, white corner boards,
    a big doorway on the +X gable (the doors are barn_door) with a hayloft
    door above it."""
    t = 0.3
    # Long walls (z = +-L/2) and the back gable wall (x = -W/2).
    for s in (-1, 1):
        box((W, H, t), (0, H / 2, s * L / 2), "Barn", bevel=0.02)
    box((t, H, L), (-W / 2, H / 2, 0), "Barn", bevel=0.02)
    # Front gable wall with the doorway cut out.
    side = (L - DOOR_W) / 2
    for s in (-1, 1):
        box((t, H, side), (W / 2, H / 2, s * (DOOR_W + side) / 2), "Barn", bevel=0.02)
    box((t, H - DOOR_H, DOOR_W), (W / 2, DOOR_H + (H - DOOR_H) / 2, 0), "Barn", bevel=0.02)
    # Gable triangles above the walls.
    for x in (-W / 2, W / 2):
        prism(GAMBREL, x - t / 2, x + t / 2, "Barn")
    # Battens.
    k = 0
    z = -L / 2 + 0.6
    while z < L / 2 - 0.3:
        for x in (-W / 2 - 0.17,):
            box((0.05, H, 0.08), (x, H / 2, z), "Barn", bevel=0.0)
        if abs(z) > DOOR_W / 2 + 0.2:
            box((0.05, H, 0.08), (W / 2 + 0.17, H / 2, z), "Barn", bevel=0.0)
        z += 0.9
    x = -W / 2 + 0.6
    while x < W / 2 - 0.3:
        for s in (-1, 1):
            box((0.08, H, 0.05), (x, H / 2, s * (L / 2 + 0.17)), "Barn", bevel=0.0)
        x += 0.9
    # Gambrel roof: steep lower slabs, shallow upper ones, along x.
    for s in (-1, 1):
        _slab(s * (L / 2 + 0.35), H - 0.25, s * (L / 2 - 2.1), H + 2.6, W + 0.7, 0.22, "Roof")
        _slab(s * (L / 2 - 2.15), H + 2.58, 0, H + 4.02, W + 0.7, 0.22, "Roof")
    box((W + 0.75, 0.2, 0.35), (0, H + 4.1, 0), "Roof", bevel=0.04)  # ridge cap
    # White trim: corner boards, door frame, eave line on the gables.
    for x in (-W / 2, W / 2):
        for s in (-1, 1):
            box((0.42, H, 0.42), (x, H / 2, s * L / 2), "Trim", bevel=0.02)
    for s in (-1, 1):
        box((0.12, DOOR_H + 0.2, 0.22), (W / 2 + 0.17, (DOOR_H + 0.2) / 2, s * (DOOR_W / 2 + 0.11)), "Trim", bevel=0.0)
    box((0.12, 0.22, DOOR_W + 0.44), (W / 2 + 0.17, DOOR_H + 0.11, 0), "Trim", bevel=0.0)
    box((0.1, 0.14, L), (W / 2 + 0.18, H, 0), "Trim", bevel=0.0)
    # Hayloft door with its white X, and the hay hood over it.
    box((0.1, 1.6, 1.4), (W / 2 + 0.17, H + 1.3, 0), "K_Dark", bevel=0.0)
    for a in (48, -48):
        box((0.06, 0.14, 2.0), (W / 2 + 0.23, H + 1.3, 0), "Trim", bevel=0.0, rot=(a, 0, 0))
    box((0.9, 0.15, 0.3), (W / 2 + 0.45, H + 3.5, 0), "Wood", bevel=0.02)  # hay hood beam
    # A cupola on the ridge.
    box((1.2, 1.0, 1.2), (0, H + 4.6, 0), "Trim", bevel=0.03)
    for s in (-1, 1):
        box((1.4, 0.1, 0.9), (0, H + 5.35, s * 0.35), "Roof", bevel=0.02, rot=(s * 30, 0, 0))
    cyl(0.03, 0.9, (0, H + 6.0, 0), "Metal", verts=6)
    box((0.6, 0.04, 0.04), (0, H + 6.3, 0), "Metal", bevel=0.0)


def barn_door():
    """One barn door leaf, 2.2 m wide, standing on its bottom edge, centred:
    board-and-batten with the white X on both faces."""
    box((0.15, DOOR_H, DOOR_W / 2), (0, DOOR_H / 2, 0), "Barn", bevel=0.02)
    for sx in (-1, 1):
        for zz in (-0.75, 0.0, 0.75):
            box((0.04, DOOR_H, 0.07), (sx * 0.09, DOOR_H / 2, zz), "Barn", bevel=0.0)
        box((0.05, 0.18, DOOR_W / 2), (sx * 0.1, DOOR_H - 0.12, 0), "Trim", bevel=0.0)
        box((0.05, 0.18, DOOR_W / 2), (sx * 0.1, 0.12, 0), "Trim", bevel=0.0)
        for a in (52, -52):
            box((0.05, 0.18, DOOR_W * 0.62), (sx * 0.11, DOOR_H / 2, 0), "Trim", bevel=0.0, rot=(a, 0, 0))


# --- Windmill -----------------------------------------------------------------
MILL_H = 11.0


def windmill_tower():
    """An Aermotor-style farm windmill: a four-leg lattice tower, its head
    and the tail vane. The wheel is windmill_rotor."""
    lean = math.degrees(math.atan2(0.75, MILL_H))
    for x in (-1, 1):
        for z in (-1, 1):
            box((0.12, MILL_H + 0.1, 0.12), (x * 0.52, MILL_H / 2, z * 0.52), "Metal", bevel=0.0,
                rot=(-z * lean, 0, x * lean))
    for i in range(5):
        y = 1.0 + i * 2.2
        w = 1.9 - (y / MILL_H) * 1.5
        for s in (-1, 1):
            box((w, 0.07, 0.07), (0, y, s * w / 2), "Metal", bevel=0.0)
            box((0.07, 0.07, w), (s * w / 2, y, 0), "Metal", bevel=0.0)
            box((0.04, 2.6, 0.04), (0, y + 1.1, s * w / 2), "Metal", bevel=0.0, rot=(0, 0, s * 40))
    box((0.7, 0.1, 0.7), (0, MILL_H, 0), "Wood", bevel=0.02)  # platform
    box((0.5, 0.5, 1.2), (0, MILL_H + 0.3, 0.1), "Metal", bevel=0.05)  # gearbox
    cyl(0.06, 1.0, (0, MILL_H + 0.3, -0.6), "Metal", verts=6, rot=(90, 0, 0))  # tail boom
    box((0.06, 1.0, 2.6), (0, MILL_H + 0.3, -1.6), "Trim", bevel=0.02)  # tail vane
    box((0.07, 0.3, 2.0), (0.04, MILL_H + 0.3, -1.6), "K_Dark", bevel=0.0)  # lettering band
    cyl(0.03, MILL_H, (0, MILL_H / 2, 0), "Metal", verts=6)  # pump rod
    box((0.5, 1.0, 0.5), (0.7, 0.5, 0.7), "Metal", bevel=0.04)  # pump at the foot
    cyl(0.5, 0.7, (1.6, 0.35, 0.9), "Concrete", verts=14)  # stock tank


def windmill_rotor():
    """The wheel: 18 curved sails between two rings, turning about local z."""
    n = 18
    for i in range(n):
        a = i * 360.0 / n
        r = math.radians(a)
        box((0.34, 1.5, 0.03), (-math.sin(r) * 1.45, math.cos(r) * 1.45, 0), "Trim", bevel=0.0, rot=(0, 18, a))
    for rr in (0.7, 2.2):
        steps = 18
        for i in range(steps):
            a = (i + 0.5) * 360.0 / steps
            r = math.radians(a)
            ln = 2 * rr * math.sin(math.pi / steps)
            box((ln, 0.05, 0.05), (-math.sin(r) * rr, math.cos(r) * rr, 0.03), "Metal", bevel=0.0, rot=(0, 0, a + 90))
    cyl(0.18, 0.3, (0, 0, 0.05), "Metal", verts=10, rot=(90, 0, 0))


# --- Silo ---------------------------------------------------------------------
SILO_R, SILO_H = 4.0, 16.0


def silo():
    """A corrugated steel grain bin: ribbed walls, cone roof with a vent cap,
    a caged ladder on the -Z side and a small door at the foot."""
    cyl(SILO_R, SILO_H, (0, SILO_H / 2, 0), "Metal", verts=32)
    y = 0.6
    while y < SILO_H:
        cyl(SILO_R + 0.04, 0.12, (0, y, 0), "Trim", verts=32)  # corrugation seams
        y += 1.2
    for i in range(16):  # vertical stiffeners
        a = i * math.tau / 16
        box((0.1, SILO_H, 0.1), (math.cos(a) * (SILO_R + 0.03), SILO_H / 2, math.sin(a) * (SILO_R + 0.03)), "Metal", bevel=0.0,
            rot=(0, -math.degrees(a), 0))
    cone(SILO_R + 0.35, 0.5, 2.6, (0, SILO_H, 0), "Roof", verts=32)
    cyl(0.6, 0.5, (0, SILO_H + 2.75, 0), "Metal", verts=12)  # vent
    cone(0.8, 0.05, 0.4, (0, SILO_H + 3.0, 0), "Roof", verts=12)
    # Ladder and cage on the -Z side.
    z = -(SILO_R + 0.35)
    for x in (-0.25, 0.25):
        box((0.05, SILO_H, 0.05), (x, SILO_H / 2, z), "Metal", bevel=0.0)
    y = 0.4
    while y < SILO_H:
        box((0.5, 0.04, 0.04), (0, y, z), "Metal", bevel=0.0)
        y += 0.4
    for y in range(3, int(SILO_H), 2):
        cyl(0.42, 0.05, (0, y, z - 0.15), "Metal", verts=10)
    box((1.0, 2.0, 0.1), (0, 1.0, SILO_R - 0.02), "K_Dark", bevel=0.0)  # door
    box((1.2, 0.12, 0.15), (0, 2.05, SILO_R), "Trim", bevel=0.0)
    cyl(SILO_R + 0.4, 0.3, (0, 0.15, 0), "Concrete", verts=32)  # pad


# --- Water tower ----------------------------------------------------------------
LEG_H, TANK_R, TANK_H = 9.0, 3.2, 4.5


def water_tower():
    """The Cotton Hollow water tower: four legs with X-bracing, a catwalk
    with railings round the tank, a ladder, the cone roof and a finial.
    The three shootable braces and the lettering stay in water_tower.gd."""
    for x in (-2.2, 2.2):
        for z in (-2.2, 2.2):
            box((0.35, LEG_H, 0.35), (x, LEG_H / 2, z), "Metal", bevel=0.03, rot=(-z * 1.2, 0, x * 1.2))
            cyl(0.4, 0.5, (x, 0.25, z), "Concrete", verts=8)  # footing
    for y in (3.0, 6.0):
        for s in (-1, 1):
            box((4.6, 0.18, 0.18), (0, y, s * 2.2), "Metal", bevel=0.0)
            box((0.18, 0.18, 4.6), (s * 2.2, y, 0), "Metal", bevel=0.0)
    for y0 in (0.2, 3.0, 6.0):  # X-bracing rods
        for s in (-1, 1):
            for d in (-1, 1):
                box((0.05, 0.05, 5.4), (s * 2.2, y0 + 1.4, 0), "Metal", bevel=0.0, rot=(d * 32, 0, 0))
                box((5.4, 0.05, 0.05), (0, y0 + 1.4, s * 2.2), "Metal", bevel=0.0, rot=(0, 0, d * 32))
    cyl(TANK_R, TANK_H, (0, LEG_H + TANK_H / 2, 0), "Paint", verts=28)
    cyl(TANK_R + 0.03, 0.15, (0, LEG_H + 0.3, 0), "Metal", verts=28)
    cyl(TANK_R + 0.03, 0.15, (0, LEG_H + TANK_H - 0.2, 0), "Metal", verts=28)
    cone(TANK_R + 0.3, 0.2, 1.6, (0, LEG_H + TANK_H, 0), "Roof", verts=28)
    cone(0.25, 0.02, 0.8, (0, LEG_H + TANK_H + 1.55, 0), "Metal", verts=8)  # finial
    # Catwalk and railing.
    cyl(TANK_R + 0.8, 0.1, (0, LEG_H + 0.05, 0), "Wood", verts=28)
    for i in range(20):
        a = i * math.tau / 20
        box((0.05, 1.0, 0.05), (math.cos(a) * (TANK_R + 0.75), LEG_H + 0.55, math.sin(a) * (TANK_R + 0.75)), "Metal", bevel=0.0)
    for y in (0.6, 1.05):
        steps = 28
        for i in range(steps):
            a = (i + 0.5) * math.tau / steps
            rr = TANK_R + 0.75
            ln = 2 * rr * math.sin(math.pi / steps)
            box((ln, 0.04, 0.04), (math.cos(a) * rr, LEG_H + y, math.sin(a) * rr), "Metal", bevel=0.0,
                rot=(0, -math.degrees(a) + 90, 0))
    # Ladder up the back-left leg.
    for x in (-2.55, -2.05):
        box((0.05, LEG_H, 0.05), (x, LEG_H / 2, -2.6), "Metal", bevel=0.0)
    y = 0.5
    while y < LEG_H:
        box((0.5, 0.04, 0.04), (-2.3, y, -2.6), "Metal", bevel=0.0)
        y += 0.45


PIECES = [barn_shell, barn_door, windmill_tower, windmill_rotor, silo, water_tower]
