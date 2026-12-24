"""The rest of Cotton Hollow's props and set pieces, built to the old
grey-box scripts' sizes (same pivots), so each script swaps its boxes for
a piece and keeps its labels, lights, hit zones and moving parts:

  cypress            scenery/tree.gd          9 m tall, scaled to `height`
  billboard, road_sign   scenery/roadside.gd
  log                scenery/logjam.gd        10 m long, scaled
  dynamite_box       scenery/dynamite_crate.gd
  boiler_body        scenery/boiler.gd
  blast_door_frame, blast_door_disc   scenery/blast_door.gd
  radio_mast, radio_shack             scenery/radio_tower.gd (mast 32 m)
  neon_board         scenery/neon_sign.gd
"""
import math
import random

from kit_lib import blob, box, cone, cyl


def cypress():
    """A bald cypress for the creek: a flared, fluted trunk, knees round the
    base, a flat layered crown and long grey moss."""
    rnd = random.Random(21)
    h = 9.0
    cone(0.95, 0.4, 2.2, (0, 0, 0), "Bark", verts=10)  # flared buttress
    cone(0.45, 0.3, h - 2.0, (0, 2.0, 0), "Bark", verts=9)
    for i in range(7):  # flutes
        a = i * math.tau / 7
        box((0.18, 2.0, 0.3), (math.cos(a) * 0.7, 0.9, math.sin(a) * 0.7), "Bark", bevel=0.0,
            rot=(0, -math.degrees(a), math.degrees(0.35) * (1 if i % 2 else -1)))
    for i in range(6):  # knees
        a = i * math.tau / 6 + rnd.uniform(-0.3, 0.3)
        r = rnd.uniform(1.3, 2.0)
        cone(0.18, 0.04, rnd.uniform(0.5, 0.9), (math.cos(a) * r, 0, math.sin(a) * r), "Bark", verts=6)
    for i, (x, y, z, s) in enumerate([(0, h, 0, 3.0), (1.3, h - 1.0, 0.8, 2.1), (-1.2, h - 1.4, -0.6, 2.0),
                                      (0.4, h - 2.4, -1.4, 1.6), (-0.6, h + 0.6, 0.6, 1.7)]):
        blob(s, (x, y, z), "Leaf", scale=(1.0, 0.4, 1.0), seed=200 + i)
        cone(0.12, 0.05, s * 0.9, (0, y - 1.2, 0), "Bark", verts=5, rot=(70, math.degrees(math.atan2(x, z + 0.01)), 0))
    for i in range(16):  # Spanish moss
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.8, 2.6)
        ln = rnd.uniform(1.0, 2.4)
        cone(0.16, 0.01, ln, (math.cos(a) * r, h - 1.0 + rnd.uniform(-0.8, 0.4), math.sin(a) * r), "Moss", verts=3,
             rot=(180, rnd.uniform(0, 360), 0))


def billboard():
    """A roadside billboard: the board (letters are a label), two posts,
    cross bracing, a catwalk and two gooseneck lamps."""
    for x in (-3.0, 3.0):
        box((0.3, 7.4, 0.3), (x, 3.7, -0.3), "Wood", bevel=0.02)
        for s in (-1, 1):
            box((0.1, 3.0, 0.1), (x + s * 0.7, 1.6, -0.3), "Wood", bevel=0.0, rot=(0, 0, s * 25))
    box((9.0, 3.6, 0.2), (0, 5.6, 0), "Sign", bevel=0.03)
    box((9.3, 0.18, 0.28), (0, 7.45, 0), "Trim", bevel=0.0)
    box((9.3, 0.18, 0.28), (0, 3.75, 0), "Trim", bevel=0.0)
    for x in (-4.6, 4.6):
        box((0.18, 3.9, 0.28), (x, 5.6, 0), "Trim", bevel=0.0)
    box((9.0, 0.08, 0.7), (0, 3.65, 0.4), "Metal", bevel=0.0)  # catwalk
    for k in range(10):
        box((0.04, 0.6, 0.04), (-4.5 + k, 3.95, 0.72), "Metal", bevel=0.0)
    box((9.0, 0.04, 0.04), (0, 4.25, 0.72), "Metal", bevel=0.0)
    for x in (-2.5, 2.5):
        box((0.06, 0.06, 1.1), (x, 7.55, 0.55), "Metal", bevel=0.0)
        cone(0.25, 0.08, 0.2, (x, 7.4, 1.1), "Metal", verts=10, rot=(180, 0, 0))
        cyl(0.12, 0.04, (x, 7.38, 1.1), "K_Bulb", verts=8)


def road_sign():
    """A small roadside sign on a post (the letters are a label)."""
    box((0.12, 2.4, 0.12), (0, 1.2, -0.06), "Wood", bevel=0.01)
    box((1.4, 1.0, 0.08), (0, 2.6, 0), "Sign", bevel=0.02)
    box((1.48, 0.06, 0.1), (0, 3.12, 0), "Wood", bevel=0.0)
    box((1.48, 0.06, 0.1), (0, 2.08, 0), "Wood", bevel=0.0)


def log():
    """A 10 m log lying along x: bark, pale cut ends, a few broken limbs."""
    rnd = random.Random(31)
    cyl(0.38, 10.0, (0, 0, 0), "Bark", verts=10, rot=(0, 0, 90))
    for x in (-5.0, 5.0):
        cyl(0.34, 0.04, (x, 0, 0), "Wood", verts=10, rot=(0, 0, 90))
    for i in range(5):
        x = rnd.uniform(-4.0, 4.0)
        cone(0.1, 0.02, rnd.uniform(0.6, 1.2), (x, 0.2, 0), "Bark", verts=5, rot=(rnd.uniform(-60, 60), rnd.uniform(0, 360), 0))
    for i in range(6):
        x = rnd.uniform(-4.5, 4.5)
        box((0.6, 0.05, 0.1), (x, 0.39, rnd.uniform(-0.1, 0.1)), "Moss", bevel=0.0)


def dynamite_box():
    """The dynamite crate: slatted pine with corner battens and a stencil
    plank (the glowing bands, sticks and the label stay in code)."""
    box((1.36, 0.96, 0.96), (0, 0.5, 0), "Wood", bevel=0.03)
    for y in (0.15, 0.5, 0.85):
        for z in (-0.49, 0.49):
            box((1.4, 0.24, 0.03), (0, y, z), "Wood", bevel=0.01)
    for x in (-0.69, 0.69):
        for z in (-0.47, 0.47):
            box((0.06, 1.0, 0.06), (x, 0.5, z), "Wood", bevel=0.0)
    box((0.7, 0.3, 0.02), (0, 0.5, 0.51), "Sign", bevel=0.0)
    box((1.4, 0.05, 1.0), (0, 0.99, 0), "Wood", bevel=0.0)  # lid


def boiler_body():
    """The mill's old boiler: a riveted horizontal drum on saddles, a firebox
    door at the front, a banded smokestack and pipe runs. The gauge and the
    shootable valve stay in boiler.gd."""
    cyl(2.2, 7.0, (0, 2.6, 0), "Metal", verts=24, rot=(90, 0, 0))
    for z in (-3.0, -1.0, 1.0, 3.0):
        cyl(2.25, 0.12, (0, 2.6, z), "Rock", verts=24, rot=(90, 0, 0))  # riveted seams
    for z in (-3.55, 3.55):
        cyl(2.0, 0.1, (0, 2.6, z), "Rock", verts=24, rot=(90, 0, 0))
    box((4.6, 0.6, 7.2), (0, 0.3, 0), "Concrete", bevel=0.04)
    for z in (-2.4, 2.4):
        box((3.6, 1.0, 0.4), (0, 0.9, z), "Metal", bevel=0.03)  # saddles
    box((1.2, 1.0, 0.15), (0, 1.6, 3.6), "K_Dark", bevel=0.0)  # firebox door
    box((1.4, 1.2, 0.08), (0, 1.6, 3.55), "Metal", bevel=0.02)
    cyl(0.4, 9.0, (0, 9.0, -2.5), "Metal", verts=12)
    for y in (6.0, 9.0, 12.0):
        cyl(0.46, 0.15, (0, y, -2.5), "Rock", verts=12)
    cone(0.7, 0.4, 0.5, (0, 13.5, -2.5), "Metal", verts=12)
    cyl(0.15, 4.0, (1.6, 4.5, 0.5), "Metal", verts=8, rot=(90, 0, 0))  # pipe run
    cyl(0.15, 2.2, (1.6, 5.6, 2.5), "Metal", verts=8)
    box((0.5, 0.5, 0.5), (-1.6, 4.6, 1.5), "Metal", bevel=0.05)  # steam dome
    cyl(0.6, 0.6, (0, 4.95, 1.5), "Metal", verts=12)


def blast_door_frame():
    """The bunker's blast wall: poured concrete with a heavy round frame and
    yellow-and-black hazard chevrons (they read light-dark on film)."""
    box((12, 4.5, 0.6), (0, 2.25, -0.4), "Concrete", bevel=0.04)
    cyl(2.45, 0.4, (0, 2.2, -0.05), "Metal", verts=28, rot=(90, 0, 0))
    cyl(2.1, 0.45, (0, 2.2, -0.04), "K_Dark", verts=28, rot=(90, 0, 0))
    for k in range(10):
        x = -5.4 + k * 0.6
        if abs(x) < 2.8:
            continue
        box((0.3, 4.5, 0.04), (x, 2.25, -0.08), "Trim" if k % 2 else "Roof", bevel=0.0, rot=(0, 0, 25))
    for x in (-3.2, 3.2):
        box((0.5, 0.3, 0.3), (x, 4.2, 0.0), "Metal", bevel=0.02)  # hinge blocks
        cyl(0.18, 0.3, (x, 4.0, 0.05), "K_Bulb", verts=10, rot=(90, 0, 0))  # cage lamps


def blast_door_disc():
    """The round door itself (radius 2), turning on its hinge in code."""
    cyl(2.0, 0.5, (0, 0, 0), "Metal", verts=28, rot=(90, 0, 0))
    cyl(1.6, 0.56, (0, 0, 0), "Concrete", verts=24, rot=(90, 0, 0))
    for i in range(12):
        a = i * math.tau / 12
        box((0.25, 0.25, 0.6), (math.cos(a) * 1.75, math.sin(a) * 1.75, 0), "K_Dark", bevel=0.02)
    cyl(0.25, 0.7, (0, 0, 0.0), "Metal", verts=10, rot=(90, 0, 0))


MAST_H = 32.0


def radio_mast():
    """A tapering lattice radio mast, 32 m (scaled to the script's height),
    with zig-zag bracing, a ladder and a beacon cage at the top."""
    for x in (-1, 1):
        for z in (-1, 1):
            box((0.16, MAST_H, 0.16), (x * 1.3, MAST_H / 2, z * 1.3), "Metal", bevel=0.0, rot=(-z * 2.2, 0, x * 2.2))
    for i in range(16):
        y = 1.0 + i * 2.0
        w = 2.6 - (y / MAST_H) * 2.0
        for s in (-1, 1):
            box((w, 0.08, 0.08), (0, y, s * w / 2), "Metal", bevel=0.0, rot=(0, 0, 35 if i % 2 == 0 else -35))
            box((0.08, 0.08, w), (s * w / 2, y, 0), "Metal", bevel=0.0, rot=(35 if i % 2 == 0 else -35, 0, 0))
    for y in range(1, int(MAST_H), 3):
        box((0.4, 0.05, 0.05), (0, y, 1.3 - (y / MAST_H) * 1.0), "Metal", bevel=0.0)
    cyl(0.25, 0.6, (0, MAST_H + 0.1, 0), "Metal", verts=8)
    for s in (-1, 1):  # guy-wire anchors
        box((0.6, 0.4, 0.6), (s * 14.0, 0.2, 0), "Concrete", bevel=0.03)
        box((0.03, 0.03, math.hypot(14.0, 20.0)), (s * 7.0, 10.0, 0), "Metal", bevel=0.0,
            rot=(0, 90, s * -math.degrees(math.atan2(20.0, 14.0))))


def radio_shack():
    """The transmitter shack at the foot of the mast (4 x 3 x 4)."""
    box((4, 3, 4), (0, 1.5, 0), "Siding", bevel=0.04)
    box((4.5, 0.25, 4.6), (0, 3.15, 0), "Roof", bevel=0.03, rot=(4, 0, 0))
    box((1.0, 2.1, 0.08), (0, 1.05, 2.02), "Door", bevel=0.0)
    box((1.0, 0.7, 0.08), (-1.3, 1.9, 2.02), "K_Lit", bevel=0.0)
    for s in (-1, 1):
        cyl(0.08, 1.2, (1.6 * s, 3.8, -1.4), "Metal", verts=6)  # aerial stubs
    cyl(0.05, 4.0, (-2.0, 1.6, 0), "Metal", verts=6, rot=(0, 0, 90))  # feeder cable


def neon_board():
    """The Main Street neon sign's board (7.5 x 2.6): a steel box with a
    lettering panel and conduit (the neon tubes, glow strips and letters stay
    in neon_sign.gd so they can flicker)."""
    box((7.5, 2.6, 0.45), (0, 0, 0), "Roof", bevel=0.06)
    box((7.0, 2.1, 0.06), (0, 0, 0.24), "K_Dark", bevel=0.0)
    for x in (-3.0, -1.5, 0.0, 1.5, 3.0):
        cyl(0.04, 0.3, (x, 1.45, 0.0), "Metal", verts=6)  # conduit stubs
    box((7.6, 0.1, 0.1), (0, 1.55, -0.1), "Metal", bevel=0.0)


PIECES = [cypress, billboard, road_sign, log, dynamite_box, boiler_body, blast_door_frame,
          blast_door_disc, radio_mast, radio_shack, neon_board]


# --- Second batch: fair rides, meteors, bunker furniture -----------------------

def shooting_gallery_body():
    """The shooting gallery booth (10 m): dark back wall, striped awning,
    counter, the sign board (letters are a label) and a bulb string. The
    ducks and their rails stay in shooting_gallery.gd."""
    box((10, 5, 0.2), (0, 2.5, -4.1), "K_Dark", bevel=0.0)
    for s in (-1, 1):
        box((0.2, 5, 4), (s * 5.0, 2.5, -2.2), "Wood", bevel=0.02)
        box((0.3, 6.6, 0.3), (s * 4.9, 3.3, 0.3), "Trim", bevel=0.03)
    box((10.4, 0.4, 4.4), (0, 5.1, -2.0), "Wood", bevel=0.03)
    box((10, 1.0, 0.6), (0, 0.5, 0.3), "Wood", bevel=0.03)
    box((10.1, 0.1, 0.75), (0, 1.03, 0.3), "Trim", bevel=0.02)
    for i in range(10):
        box((1.0, 0.95, 0.05), (-4.5 + i, 0.5, 0.62), "Canvas" if i % 2 else "Trim", bevel=0.0)
    for i in range(14):
        box((0.74, 0.08, 1.8), (-4.8 + i * 0.74, 5.4, 0.8), "Canvas" if i % 2 == 0 else "Trim", bevel=0.0, rot=(-18, 0, 0))
    box((8, 1.1, 0.15), (0, 6.5, -0.1), "Trim", bevel=0.03)
    box((8.3, 1.4, 0.1), (0, 6.5, -0.2), "Canvas", bevel=0.0)
    for i in range(21):
        cyl(0.08, 0.1, (-5 + i * 0.5, 7.15, 0.0), "K_Bulb", verts=6)
    for k in range(3):  # painted targets on the back wall
        cyl(0.5, 0.05, (-3 + k * 3, 3.9, -3.98), "Trim", verts=14, rot=(90, 0, 0))
        cyl(0.3, 0.06, (-3 + k * 3, 3.9, -3.97), "Canvas", verts=14, rot=(90, 0, 0))


def coaster_station_body():
    """The coaster's loading station: plank platform, white posts, a roof
    with a valance and the sign board (letters are a label)."""
    box((6, 0.6, 24), (-4.5, 0.3, -6), "Wood", bevel=0.03)
    for k in range(40):
        box((6.02, 0.02, 0.06), (-4.5, 0.61, -17.8 + k * 0.6), "Bark", bevel=0.0)
    for z in (-16.0, -6.0, 4.0):
        for x in (-7.0, -2.0):
            box((0.3, 4.5, 0.3), (x, 2.25, z), "Trim", bevel=0.03)
            box((0.06, 1.6, 1.4), (x, 3.8, z), "Trim", bevel=0.0, rot=(45, 0, 0))  # knee braces
    box((9, 0.3, 24), (-4.5, 4.6, -6), "Roof", bevel=0.03)
    for i in range(24):
        box((9.1 / 24 * 1.0 + 0.01, 0.6, 0.05), (-9.0 + 0.19 + i * 0.375, 4.2, 6.03), "Canvas" if i % 2 else "Trim", bevel=0.0)
    box((9, 2.2, 0.3), (-2.5, 6.2, 6.2), "Trim", bevel=0.04)
    box((9.3, 2.5, 0.2), (-2.5, 6.2, 6.05), "Canvas", bevel=0.0)
    for i in range(19):
        cyl(0.08, 0.1, (-7 + i * 0.5, 7.4, 6.4), "K_Bulb", verts=6)
    for z in range(-16, 6, 2):  # railing along the platform edge
        box((0.06, 1.0, 0.06), (-7.4, 1.1, z), "Metal", bevel=0.0)
    box((0.06, 0.06, 22), (-7.4, 1.6, -6), "Metal", bevel=0.0)


def gallery_duck_cutout():
    """A tin gallery duck: a flat cut-out body, head and bill, painted on
    both faces, around the same pivot as gallery_duck.gd."""
    blob(0.32, (0, 0.22, 0), "Trim", scale=(1.0, 0.62, 0.12), subdiv=1, jitter=0.0, seed=1)
    blob(0.14, (0.26, 0.5, 0), "Trim", scale=(1.0, 1.0, 0.25), subdiv=1, jitter=0.0, seed=2)
    box((0.2, 0.06, 0.06), (0.45, 0.48, 0), "Paint", bevel=0.0)
    box((0.3, 0.08, 0.13), (-0.05, 0.28, 0), "Canvas", bevel=0.0)  # painted wing
    cyl(0.03, 0.14, (0.3, 0.54, 0), "K_Dark", verts=6, rot=(90, 0, 0))  # eye
    box((0.12, 0.12, 0.1), (0, 0.0, 0), "Metal", bevel=0.0)  # rail clip


def crater_rim():
    """A meteor crater rim at radius 14: a ring of torn-up earth and broken
    rock, with clods thrown outward (scaled to the crater's radius)."""
    rnd = random.Random(41)
    r = 14.0
    n = 26
    for i in range(n):
        a = i * math.tau / n + rnd.uniform(-0.05, 0.05)
        blob(rnd.uniform(1.8, 2.6), (math.cos(a) * r, 0.2, math.sin(a) * r), "Bark",
             scale=(1.3, rnd.uniform(0.45, 0.7), 1.0), subdiv=1, jitter=0.25, seed=300 + i, flat_bottom=True)
    for i in range(18):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(r - 1.5, r + 1.5)
        blob(rnd.uniform(0.4, 1.0), (math.cos(a) * rr, 1.0, math.sin(a) * rr), "Rock", scale=(1, 0.7, 1), seed=400 + i, flat_bottom=True)
    for i in range(30):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(r + 2.5, r + 7.0)
        blob(rnd.uniform(0.2, 0.5), (math.cos(a) * rr, 0.05, math.sin(a) * rr), "Bark", scale=(1, 0.5, 1), seed=500 + i, flat_bottom=True)


def meteor_shell():
    """One half of the meteor's charred shell (radius 0.5, scaled to the rock):
    pitted and lumpy, it splits open in meteor_crater.gd."""
    blob(0.5, (0, 0, 0), "Rock", scale=(0.55, 0.8, 1.0), subdiv=2, jitter=0.12, seed=77)
    rnd = random.Random(78)
    for i in range(7):
        a = rnd.uniform(0, math.tau)
        blob(0.08, (0.27, math.cos(a) * 0.3, math.sin(a) * 0.35), "K_Dark", scale=(0.4, 1, 1), subdiv=0, jitter=0.1, seed=79 + i)


def bunk():
    """A civil-defence double bunk: steel frame, two canvas cots, a blanket."""
    for x in (-0.95, 0.95):
        for z in (-0.4, 0.4):
            box((0.06, 2.2, 0.06), (x, 1.1, z), "Metal", bevel=0.0)
    for y in (0.6, 1.9):
        box((2.0, 0.08, 0.9), (0, y, 0), "Metal", bevel=0.0)
        box((1.9, 0.12, 0.85), (0, y + 0.1, 0), "Canvas", bevel=0.03)
        box((0.4, 0.12, 0.7), (-0.75, y + 0.2, 0), "Trim", bevel=0.04)  # pillow
    box((1.2, 0.05, 0.9), (0.3, 0.73, 0.02), "Trim", bevel=0.0)  # folded blanket


def water_drum():
    """A Civil Defense drinking-water drum (1 x 0.8 x 0.8 box footprint)."""
    cyl(0.38, 0.78, (0, 0.39, 0), "Paint", verts=14)
    for y in (0.12, 0.66):
        cyl(0.4, 0.05, (0, y, 0), "Metal", verts=14)
    cyl(0.08, 0.04, (0.15, 0.8, 0), "Metal", verts=8)


PIECES += [shooting_gallery_body, coaster_station_body, gallery_duck_cutout, crater_rim,
           meteor_shell, bunk, water_drum]


# --- Cocoons and the last seed pod ----------------------------------------------

def _silk_bands(rnd, y0, y1, r, n):
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        rr = r * (1.0 - abs((y - (y0 + y1) / 2) / ((y1 - y0) / 2)) ** 2 * 0.55)
        cyl(rr + 0.04, 0.05, (0, y, 0), "Silk", verts=10, rot=(rnd.uniform(-14, 14), 0, rnd.uniform(-14, 14)))


def cocoon_body():
    """A person sealed in silk, about 2.1 m, centred on the origin: an
    elongated lumpy wrap with the shape of a head, shoulders and a hand
    pressed against the inside, bound round with tighter bands and trailing
    threads. The Silk material is swapped for cocoon.gd's pulsing glow."""
    rnd = random.Random(51)
    blob(0.5, (0, -0.05, 0), "Silk", scale=(0.9, 2.05, 0.85), subdiv=2, jitter=0.07, seed=52)
    blob(0.26, (0, 0.78, 0.04), "Silk", scale=(1.0, 1.15, 1.0), subdiv=1, jitter=0.05, seed=53)  # head
    for s in (-1, 1):
        blob(0.2, (s * 0.3, 0.45, 0.0), "Silk", scale=(1.2, 0.8, 1.0), subdiv=1, jitter=0.06, seed=54 + s)  # shoulders
    blob(0.12, (0.18, 0.1, 0.4), "Silk", scale=(1.0, 1.3, 0.5), subdiv=1, jitter=0.05, seed=57)  # a hand pushing out
    for k in range(4):
        cyl(0.018, 0.12, (0.12 + k * 0.05, 0.26, 0.42), "Silk", verts=4, rot=(80, 0, 0))  # fingers
    _silk_bands(rnd, -0.95, 0.65, 0.46, 7)
    for i in range(6):  # threads
        a = rnd.uniform(0, math.tau)
        cone(0.012, 0.002, rnd.uniform(0.25, 0.6), (math.cos(a) * 0.25, -0.9, math.sin(a) * 0.25), "Silk", verts=3,
             rot=(180 + rnd.uniform(-15, 15), rnd.uniform(0, 360), 0))
    cone(0.12, 0.04, 0.5, (0, 1.0, 0), "Silk", verts=6)  # where it's spun to the strand


def cocoon_torn():
    """The empty cocoon after it's cut open: two shredded flaps peeled back
    from a dark slit, threads hanging, goo inside."""
    rnd = random.Random(61)
    for s in (-1, 1):
        blob(0.48, (s * 0.2, -0.1, -0.05), "Silk", scale=(0.45, 1.9, 0.75), subdiv=1, jitter=0.12, seed=62 + s)
    blob(0.4, (0, -0.1, -0.1), "K_Dark", scale=(0.5, 1.7, 0.5), subdiv=1, jitter=0.05, seed=65)
    for i in range(8):
        cone(0.02, 0.003, rnd.uniform(0.3, 0.8), (rnd.uniform(-0.35, 0.35), rnd.uniform(-0.9, 0.3), 0.25), "Silk", verts=3,
             rot=(180 + rnd.uniform(-25, 25), rnd.uniform(0, 360), 0))
    cone(0.12, 0.04, 0.5, (0, 0.85, 0), "Silk", verts=6)


def cocoon_strand():
    """The silk rope the cocoon hangs from: 1 m (scaled to the hang),
    twisted from three threads, top at the origin, hanging down."""
    for k in range(3):
        a = k * math.tau / 3
        box((0.03, 1.0, 0.03), (math.cos(a) * 0.03, -0.5, math.sin(a) * 0.03), "Silk", bevel=0.0, rot=(0, k * 40, 4))


def seed_pod_half():
    """One half of a seed pod's husk: ribbed, veined and leathery, split down
    the middle (the glowing core stays in code). Radius ~0.55."""
    blob(0.55, (0, 0, 0), "Husk", scale=(0.5, 1.0, 1.0), subdiv=2, jitter=0.08, seed=71)
    for i in range(6):  # ribs
        a = (i - 2.5) * 0.45
        box((0.06, 0.95, 0.05), (0.27 - 0.02 * abs(i - 2.5), 0, math.sin(a) * 0.45), "Bark", bevel=0.0,
            rot=(0, 0, math.degrees(a) * 0.2))
    blob(0.12, (0, 0.55, 0), "Husk", scale=(0.6, 1.4, 0.6), subdiv=1, jitter=0.1, seed=72)  # stem stub


PIECES += [cocoon_body, cocoon_torn, cocoon_strand, seed_pod_half]
