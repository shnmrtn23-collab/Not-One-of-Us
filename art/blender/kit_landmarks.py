"""Cotton Hollow's one-off buildings, built to the same footprints as their
old grey-box scripts so the scripts only swap boxes for these pieces:

  diner_body        scenery/diner.gd           Mabel's chrome diner
  cinema_body       scenery/cinema.gd          the Bijou
  church_body       scenery/church.gd          (the bell swings, stays in code)
  gas_station_body  scenery/gas_station.gd     (pumps stay GasPump nodes)
  depot_body        scenery/depot.gd           station, platform, tracks
  boxcar            scenery/depot.gd
  hangar_body       scenery/hangar.gd          Hatcher's quonset hangar
  sheriff_station_body  scenery/sheriff_station.gd  (the cell door swings)
  covered_bridge    scenery/covered_bridge.gd  built 22 m x 5 m, scaled

Signs, lettering, lights and moving parts stay in the scripts. K_Lit is a
window lit from inside (warm, glowing).
"""
import math

from kit_lib import box, cone, cyl, wedge
from kit_farm import prism


def _lit_window(x, y, z, w, h, axis="z", mull=True):
    """A lit window with a frame and (optionally) a cross mullion, in a wall
    facing +z (axis z) or +-x (axis x, at x)."""
    if axis == "z":
        box((w, h, 0.08), (x, y, z), "K_Lit", bevel=0.0)
        box((w + 0.2, 0.12, 0.14), (x, y - h / 2 - 0.06, z + 0.03), "Trim", bevel=0.0)
        if mull:
            box((0.06, h, 0.1), (x, y, z + 0.03), "Trim", bevel=0.0)
            box((w, 0.06, 0.1), (x, y + h * 0.15, z + 0.03), "Trim", bevel=0.0)
    else:
        box((0.08, h, w), (x, y, z), "K_Lit", bevel=0.0)
        box((0.14, 0.12, w + 0.2), (x, y - h / 2 - 0.06, z), "Trim", bevel=0.0)
        if mull:
            box((0.1, h, 0.06), (x, y, z), "Trim", bevel=0.0)


def _sidewalk(w, d, z=0.0, x=0.0):
    box((w, 0.18, d), (x, 0.09, z + d / 2), "Concrete", bevel=0.02)
    box((w, 0.2, 0.25), (x, 0.1, z + d), "Concrete", bevel=0.03)  # curb


# --- Diner ---------------------------------------------------------------------

def diner_body():
    """A '40s streamline dining car: fluted stainless sides, a barrel roof,
    a band of lit windows, rounded ends, an entry vestibule and the rooftop
    sign board (the letters are a label)."""
    box((15.0, 3.6, 7.0), (0, 2.3, -3.5), "Metal", bevel=0.25)
    for e in (-1, 1):  # rounded ends
        cyl(3.5, 3.6, (e * 7.5, 2.3, -3.5), "Metal", verts=20)
    for i in range(30):  # flutes below the windows
        box((0.06, 1.0, 0.06), (-7.2 + i * 0.5, 1.15, 0.03), "Trim", bevel=0.0)
    box((15.4, 0.12, 0.12), (0, 1.75, 0.04), "Trim", bevel=0.0)
    box((15.4, 0.12, 0.12), (0, 3.2, 0.04), "Trim", bevel=0.0)
    box((16.2, 0.5, 7.2), (0, 0.35, -3.5), "Roof", bevel=0.05)  # skirt
    box((16.2, 0.32, 0.18), (0, 1.0, 0.06), "Roof", bevel=0.0)  # enamel stripe
    cyl(3.6, 15.6, (0, 4.0, -3.5), "Roof", verts=28, rot=(0, 0, 90))  # barrel roof
    box((16.0, 0.2, 7.4), (0, 4.15, -3.5), "Trim", bevel=0.03)  # roof edge
    for i in range(7):
        x = -6.6 + i * 2.2
        if abs(x) < 1.5:
            continue
        _lit_window(x, 2.45, 0.03, 1.8, 1.3, mull=False)
    # Vestibule with the door.
    box((2.6, 3.6, 2.0), (0, 1.8, 0.9), "Metal", bevel=0.2)
    box((2.8, 0.25, 2.2), (0, 3.7, 0.9), "Roof", bevel=0.05)
    box((1.3, 2.4, 0.1), (0, 1.3, 1.92), "K_Lit", bevel=0.0)
    box((1.5, 0.12, 0.14), (0, 2.55, 1.95), "Trim", bevel=0.0)
    box((2.0, 0.25, 0.8), (0, 0.12, 2.3), "Concrete", bevel=0.03)  # step
    # Rooftop sign board on two posts.
    box((8.0, 1.5, 0.3), (0, 7.6, -2.0), "Roof", bevel=0.05)
    box((8.2, 0.12, 0.35), (0, 8.4, -2.0), "Trim", bevel=0.0)
    box((8.2, 0.12, 0.35), (0, 6.8, -2.0), "Trim", bevel=0.0)
    for x in (-3.0, 3.0):
        box((0.15, 1.8, 0.15), (x, 6.0, -2.2), "Metal", bevel=0.0)
    _sidewalk(16.0, 3.4)


# --- Cinema --------------------------------------------------------------------

def cinema_body():
    """The Bijou: an Art Deco front with a stepped parapet and fluted pilasters,
    the vertical blade sign, the marquee with its chaser bulbs, a ticket
    booth and lit doors."""
    box((12, 9, 10), (0, 4.5, -5), "Brick", bevel=0.02, uv_scale=1.0)
    box((12.2, 9.2, 0.4), (0, 4.6, -0.1), "Concrete", bevel=0.04)  # facade
    for x, h in ((0, 2.2), (-2.5, 1.4), (2.5, 1.4), (-4.8, 0.7), (4.8, 0.7)):  # stepped parapet
        box((2.4 if x == 0 else 2.2, h, 0.45), (x, 9.2 + h / 2, -0.1), "Concrete", bevel=0.04)
    for x in (-5.5, -3.2, 3.2, 5.5):  # pilasters
        box((0.6, 8.8, 0.3), (x, 4.6, 0.2), "Trim", bevel=0.04)
        for k in (-0.15, 0.15):
            box((0.06, 8.4, 0.06), (x + k, 4.6, 0.36), "Concrete", bevel=0.0)
    for x in (-4.35, 4.35):  # tall windows above the marquee
        _lit_window(x, 7.4, 0.12, 1.3, 2.4)
    # Blade sign (letters are labels).
    box((0.4, 6, 1.6), (0, 9.5, 0.6), "Roof", bevel=0.05)
    box((0.5, 6.2, 0.12), (0, 9.5, 1.42), "Trim", bevel=0.0)
    box((0.5, 0.3, 1.8), (0, 12.6, 0.6), "Trim", bevel=0.03)
    # Marquee.
    box((10, 1.8, 2.4), (0, 4.6, 1.2), "Roof", bevel=0.06)
    box((9.4, 1.3, 0.1), (0, 4.6, 2.42), "K_Lit", bevel=0.0)
    for sx in (-1, 1):
        box((0.1, 1.3, 2.0), (sx * 5.02, 4.6, 1.2), "K_Lit", bevel=0.0)
    for i in range(21):
        for y in (5.55, 3.65):
            cyl(0.08, 0.08, (-4.9 + i * 0.49, y, 2.44), "K_Bulb", verts=6, rot=(90, 0, 0))
    box((10.4, 0.15, 2.6), (0, 3.65, 1.2), "Trim", bevel=0.0)
    # Ticket booth and doors.
    box((1.6, 2.6, 1.4), (0, 1.3, 0.9), "Trim", bevel=0.15)
    box((1.2, 1.0, 0.06), (0, 1.7, 1.61), "K_Lit", bevel=0.0)
    cone(0.9, 0.1, 0.5, (0, 2.6, 0.9), "Roof", verts=8)
    for x in (-3.0, -1.7, 1.7, 3.0):
        box((1.1, 2.4, 0.08), (x, 1.3, 0.12), "K_Lit", bevel=0.0)
        box((0.08, 2.4, 0.1), (x, 1.3, 0.16), "Trim", bevel=0.0)
    for side in (-1, 1):  # poster cases
        box((0.9, 1.4, 0.12), (side * 4.4, 1.6, 0.36), "Trim", bevel=0.02)
        box((0.7, 1.2, 0.05), (side * 4.4, 1.6, 0.42), "Sign", bevel=0.0)
    _sidewalk(12, 3.0)


# --- Church --------------------------------------------------------------------

def church_body():
    """A white clapboard church: steep gable roof, a square steeple over the
    door with louvred belfry openings and a spire, tall lit windows."""
    box((12, 7, 18), (0, 3.5, -9), "Siding", bevel=0.03)
    for k in range(14):  # clapboard lines
        box((12.06, 0.04, 18.06), (0, 0.5 + k * 0.5, -9), "Trim", bevel=0.0)
    wedge(12.0, 5.2, 18.0, (0, 7.0, -9.0), "Siding")  # attic: the gable ends
    for s in (-1, 1):
        ln = math.hypot(6.4, 5.2)
        box((ln, 0.3, 19.0), (s * 3.2, 9.55, -9), "Roof", bevel=0.03, rot=(0, 0, -s * math.degrees(math.atan2(5.2, 6.4))))
    box((12.6, 0.2, 0.3), (0, 7.0, 0.05), "Trim", bevel=0.0)  # eave line
    # Steeple.
    box((4, 8, 4), (0, 10, -1.5), "Siding", bevel=0.03)
    box((4.4, 0.3, 4.4), (0, 14.1, -1.5), "Trim", bevel=0.03)
    box((4.4, 0.3, 4.4), (0, 10.9, -1.5), "Trim", bevel=0.03)
    for sx in (-1, 1):  # belfry openings with louvres on all four sides
        box((2.6, 2.6, 0.1), (0, 12.4, -1.5 + sx * 2.02), "K_Dark", bevel=0.0)
        box((0.1, 2.6, 2.6), (sx * 2.02, 12.4, -1.5), "K_Dark", bevel=0.0)
        for k in range(5):
            y = 11.4 + k * 0.45
            box((2.6, 0.06, 0.14), (0, y, -1.5 + sx * 2.06), "Trim", bevel=0.0, rot=(sx * 30, 0, 0))
    cone(3.0, 0.05, 7.0, (0, 14.2, -1.5), "Roof", verts=4, rot=(0, 45, 0))  # spire
    box((0.08, 1.2, 0.08), (0, 21.6, -1.5), "Metal", bevel=0.0)  # cross
    box((0.6, 0.08, 0.08), (0, 21.8, -1.5), "Metal", bevel=0.0)
    # Doors and windows.
    box((2.4, 3.4, 0.1), (0, 1.7, 0.55), "K_Lit", bevel=0.0)
    box((2.8, 0.3, 0.3), (0, 3.55, 0.55), "Trim", bevel=0.0)
    wedge(3.0, 0.8, 0.3, (0, 3.7, 0.55), "Trim")  # pediment
    box((4.0, 0.3, 2.0), (0, 0.15, 1.2), "Concrete", bevel=0.03)  # steps
    box((3.4, 0.3, 1.4), (0, 0.45, 0.9), "Concrete", bevel=0.03)
    for z in (-5.0, -9.0, -13.0):
        for x in (-6.05, 6.05):
            box((0.1, 3.2, 1.4), (x, 3.6, z), "K_Lit", bevel=0.0)
            cone(0.7, 0.05, 0.6, (x, 5.2, z), "Trim", verts=4, rot=(0, 45, 0))  # pointed head
            box((0.2, 0.12, 1.6), (x, 1.95, z), "Trim", bevel=0.0)


# --- Gas station ---------------------------------------------------------------

def gas_station_body():
    """Hollow Gas & Oil: a white box station with a service bay, a flat canopy
    on posts over the pump island, and the tall roadside sign pole."""
    box((9, 4.2, 6), (0, 2.1, -6), "Siding", bevel=0.05)
    box((9.4, 0.4, 6.4), (0, 4.4, -6), "Roof", bevel=0.04)
    box((9.4, 0.25, 0.2), (0, 3.6, -2.95), "Roof", bevel=0.0)  # enamel stripe
    box((3.0, 1.8, 0.1), (-2, 1.7, -2.96), "K_Lit", bevel=0.0)
    for k in (-0.75, 0.75):
        box((0.06, 1.8, 0.12), (-2 + k, 1.7, -2.92), "Trim", bevel=0.0)
    box((1.2, 2.4, 0.1), (2.2, 1.2, -2.96), "Door", bevel=0.0)
    box((3.4, 3.4, 0.1), (5.6, 1.7, -4.5), "K_Dark", bevel=0.0)  # (side bay door, unseen)
    for k in range(4):
        box((3.2, 0.05, 0.12), (5.6, 0.6 + k * 0.8, -4.42), "Metal", bevel=0.0)
    # Canopy.
    box((8, 0.5, 5), (0, 5.0, 1.5), "Siding", bevel=0.08)
    box((8.2, 0.15, 5.2), (0, 4.7, 1.5), "K_Lit", bevel=0.0)
    box((8.3, 0.2, 0.2), (0, 5.25, 4.05), "Roof", bevel=0.0)
    for x in (-3.5, 3.5):
        box((0.3, 4.8, 0.3), (x, 2.4, 1.5), "Roof", bevel=0.03)
    box((6.5, 0.25, 1.2), (0, 0.12, 1.5), "Concrete", bevel=0.04)  # pump island
    box((9.5, 0.06, 8.0), (0, 0.03, 0.5), "Concrete", bevel=0.0)  # forecourt
    # Sign pole.
    cyl(0.18, 7.0, (6, 3.5, 3), "Metal", verts=10)
    box((3.2, 1.8, 0.2), (6, 7.4, 3), "Trim", bevel=0.05)
    box((3.0, 1.6, 0.06), (6, 7.4, 3.1), "K_Lit", bevel=0.0)
    for k in (-1, 1):  # oil cans stacked by the door
        cyl(0.18, 0.5, (3.2 + k * 0.4, 0.25, -2.6), "Paint", verts=10)


# --- Depot ---------------------------------------------------------------------

def depot_body():
    """The Cotton Hollow depot: board-and-batten station house with deep eaves
    on brackets, the platform, the tracks and ties behind it."""
    box((34, 0.3, 6), (0, 0.15, -3), "Concrete", bevel=0.03)
    box((34, 0.1, 0.3), (0, 0.32, -0.1), "Trim", bevel=0.0)  # platform edge stripe
    box((12, 4.5, 6), (-6, 3.25, -9), "Wood", bevel=0.03)
    for k in range(25):
        box((0.06, 4.5, 0.06), (-11.8 + k * 0.5, 3.25, -5.97), "Wood", bevel=0.0)
    box((12.1, 1.0, 6.1), (-6, 1.5, -9), "Roof", bevel=0.0)  # wainscot
    # Hip-ish roof with deep eaves and brackets.
    for s in (-1, 1):
        box((13.5, 0.35, 5.0), (-6, 6.05, -9 + s * 2.1), "Roof", bevel=0.03, rot=(s * 22, 0, 0))
        for x in (-11.0, -6.0, -1.0):
            box((0.15, 1.0, 0.15), (x, 5.0, -9 + s * 3.2), "Wood", bevel=0.0, rot=(s * 40, 0, 0))
    box((13.6, 0.25, 0.4), (-6, 6.9, -9), "Roof", bevel=0.02)  # ridge
    for x in (-10.0, -7.0, -2.0):
        _lit_window(x, 3.2, -5.95, 1.4, 1.6)
    box((1.4, 2.4, 0.1), (-4.5, 2.3, -5.95), "Door", bevel=0.0)
    box((7, 1.0, 0.15), (-6, 6.4, -4.6), "Sign", bevel=0.02)  # name board (label in code)
    box((7.2, 0.12, 0.2), (-6, 6.95, -4.6), "Trim", bevel=0.0)
    box((7.2, 0.12, 0.2), (-6, 5.85, -4.6), "Trim", bevel=0.0)
    for x in (-10.5, -1.5):
        box((0.15, 4.5, 0.15), (x, 3.7, -4.6), "Wood", bevel=0.0)  # sign posts
    # Freight cart and cotton bales on the platform.
    box((2.4, 0.15, 1.2), (6, 0.85, -2.5), "Wood", bevel=0.02)
    for x in (5.2, 6.8):
        cyl(0.35, 0.1, (x, 0.65, -1.85), "K_Dark", verts=10, rot=(90, 0, 0))
        cyl(0.35, 0.1, (x, 0.65, -3.15), "K_Dark", verts=10, rot=(90, 0, 0))
    # Tracks.
    for z in (-13.3, -14.7):
        box((80, 0.15, 0.12), (0, 0.22, z), "Metal", bevel=0.0)
    for i in range(53):
        box((0.3, 0.12, 2.4), (-39 + i * 1.5, 0.07, -14), "Wood", bevel=0.0)
    box((80, 0.1, 3.6), (0, 0.02, -14), "Rock", bevel=0.0)  # ballast
    # Water column by the tracks.
    cyl(0.2, 4.0, (-16, 2.0, -12.0), "Metal", verts=10)
    box((0.2, 0.2, 2.2), (-16, 3.8, -13.0), "Metal", bevel=0.0)


def boxcar():
    """A Southern Cotton Line boxcar with its door rolled open (black inside)."""
    box((14, 3.6, 3.2), (0, 2.8, 0), "Wood", bevel=0.05)
    for k in range(27):
        box((0.06, 3.5, 3.26), (-6.5 + k * 0.5, 2.8, 0), "Wood", bevel=0.0)
    box((14.3, 0.25, 3.5), (0, 4.7, 0), "Roof", bevel=0.05)
    box((14.0, 0.1, 0.5), (0, 4.88, 0), "Wood", bevel=0.0)  # running board
    box((3.0, 3.0, 0.1), (0, 2.6, 1.62), "K_Dark", bevel=0.0)
    box((3.2, 3.1, 0.12), (-3.1, 2.6, 1.7), "Wood", bevel=0.02)  # rolled-back door
    box((14.2, 0.4, 3.0), (0, 0.85, 0), "Metal", bevel=0.0)  # underframe
    for x in (-5.0, 5.0):
        box((2.4, 0.5, 2.6), (x, 0.6, 0), "K_Dark", bevel=0.0)  # trucks
        for z in (-1.2, 1.2):
            for dx in (-0.6, 0.6):
                cyl(0.45, 0.2, (x + dx, 0.45, z), "Metal", verts=12, rot=(90, 0, 0))
    for e in (-1, 1):
        box((0.2, 3.4, 0.08), (e * 7.05, 2.8, 1.0), "Metal", bevel=0.0)  # ladders
        box((0.5, 0.3, 0.4), (e * 7.2, 0.9, 0), "Metal", bevel=0.0)  # couplers


# --- Hangar --------------------------------------------------------------------

def hangar_body():
    """A corrugated quonset hangar: ribbed half-round shell, end wall, dark
    open front, and a lit sign board over the door."""
    n = 18
    for i in range(n + 1):
        a = math.pi * i / n
        box((8.0 * math.pi / n + 0.05, 0.25, 20.0), (math.cos(a) * 8.0, math.sin(a) * 8.0, 0), "Metal", bevel=0.0,
            rot=(0, 0, math.degrees(a) + 90))
    for k in range(6):  # ribs
        z = -9.5 + k * 3.8
        for i in range(n):
            a = math.pi * (i + 0.5) / n
            box((8.0 * math.pi / n + 0.05, 0.12, 0.2), (math.cos(a) * 8.15, math.sin(a) * 8.15, z), "Trim", bevel=0.0,
                rot=(0, 0, math.degrees(a) + 90))
    box((15, 7.5, 0.3), (0, 3.7, -10), "Metal", bevel=0.0)
    box((14, 7, 19), (0, 3.5, -0.5), "K_Dark", bevel=0.0)
    box((9, 1.2, 0.2), (0, 8.6, 10.1), "K_Lit", bevel=0.0)
    box((9.3, 1.5, 0.15), (0, 8.6, 10.0), "Roof", bevel=0.02)
    for x in (-7.6, 7.6):  # door tracks
        box((0.3, 7.0, 0.3), (x, 3.5, 10.0), "Metal", bevel=0.0)
    box((15.6, 0.3, 0.3), (0, 7.0, 10.0), "Metal", bevel=0.0)
    for x in (-10.0, 10.0):  # rolled-back doors
        box((4.0, 6.8, 0.2), (x, 3.4, 10.0), "Metal", bevel=0.0)
        for k in range(5):
            box((4.0, 0.08, 0.26), (x, 0.8 + k * 1.4, 10.0), "Trim", bevel=0.0)


# --- Sheriff's station --------------------------------------------------------------

def sheriff_station_body():
    """The county sheriff's office and jail: brick, a white cornice, lit office
    windows, the jail wing with barred windows. The cell door and the name
    boards' letters stay in sheriff_station.gd."""
    box((12, 5, 9), (-4, 2.5, 0), "Brick", bevel=0.02, uv_scale=1.0)
    box((12.4, 0.5, 9.4), (-4, 5.2, 0), "Trim", bevel=0.04)
    box((12.2, 0.2, 9.2), (-4, 0.15, 0), "Concrete", bevel=0.0)
    box((4.2, 1.2, 0.2), (-4, 6.2, 4.6), "Trim", bevel=0.03)
    box((1.6, 2.6, 0.1), (-4, 1.3, 4.52), "Door", bevel=0.0)
    box((2.4, 0.25, 1.0), (-4, 2.85, 5.0), "Trim", bevel=0.03)  # door hood
    for x in (-4.9, -3.1):
        cyl(0.1, 2.6, (x, 1.45, 5.3), "Trim", verts=8)
    box((3.0, 0.3, 1.6), (-4, 0.15, 5.3), "Concrete", bevel=0.03)
    for x in (-8.0, -6.3, -1.7, 0.0):
        _lit_window(x, 2.4, 4.52, 1.2, 1.4)
        box((1.4, 0.15, 0.2), (x, 3.2, 4.58), "Trim", bevel=0.0)
    cyl(0.07, 7.0, (-9.5, 8.5, 0), "Metal", verts=8)  # flag pole
    cyl(0.15, 0.1, (-9.5, 12.05, 0), "Trim", verts=8)
    # Jail wing.
    box((9, 4.4, 8), (6.5, 2.2, -0.5), "Brick", bevel=0.02, uv_scale=1.0)
    box((9.3, 0.4, 8.3), (6.5, 4.6, -0.5), "Trim", bevel=0.04)
    for x in (3.5, 9.5):
        box((1.4, 1.0, 0.06), (x, 2.8, 3.52), "K_Lit", bevel=0.0)
        for i in range(5):
            box((0.06, 1.1, 0.12), (x - 0.56 + i * 0.28, 2.8, 3.58), "Metal", bevel=0.0)
        box((1.6, 0.15, 0.2), (x, 2.2, 3.6), "Concrete", bevel=0.0)
    box((2.0, 3.0, 0.12), (6.5, 1.5, 3.5), "K_Dark", bevel=0.0)
    box((2.4, 0.25, 0.25), (6.5, 3.1, 3.6), "Concrete", bevel=0.0)


# --- Covered bridge ------------------------------------------------------------------
SPAN, BH = 22.0, 5.0


def covered_bridge():
    """Pruitt's Crossing: a red-board covered bridge on stone abutments, with
    a portal arch at each end and diagonal truss timbers."""
    box((SPAN, 0.5, 5.0), (0, BH, 0), "Wood", bevel=0.02)  # deck
    for s in (-1, 1):
        box((SPAN, 3.4, 0.2), (0, BH + 1.95, s * 2.4), "Barn", bevel=0.02)
        x = -SPAN / 2 + 0.3
        while x < SPAN / 2:
            box((0.06, 3.4, 0.08), (x, BH + 1.95, s * 2.52), "Barn", bevel=0.0)  # battens
            x += 0.6
        for k in range(4):  # a slit window per bay
            box((1.2, 0.4, 0.08), (-7.5 + k * 5.0, BH + 2.8, s * 2.5), "K_Dark", bevel=0.0)
    for s in (-1, 1):
        box((SPAN + 0.8, 0.2, 3.2), (0, BH + 4.0, s * 1.3), "Roof", bevel=0.02, rot=(s * 32.0, 0, 0))
    for e in (-1, 1):  # portals
        prism([(-2.6, BH + 3.6), (2.6, BH + 3.6), (0, BH + 5.2)], e * SPAN / 2 - 0.1, e * SPAN / 2 + 0.1, "Barn")
        box((0.25, 3.8, 0.4), (e * SPAN / 2, BH + 1.9, 2.4), "Barn", bevel=0.0)
        box((0.25, 3.8, 0.4), (e * SPAN / 2, BH + 1.9, -2.4), "Barn", bevel=0.0)
        box((0.3, 0.4, 5.2), (e * SPAN / 2, BH + 3.45, 0), "Barn", bevel=0.0)
    for x in (-SPAN / 2, SPAN / 2):  # stone abutments
        box((1.4, BH, 5.4), (x, BH / 2, 0), "Rock", bevel=0.06)
        for k in range(int(BH / 0.6)):
            box((1.44, 0.05, 5.44), (x, 0.3 + k * 0.6, 0), "Concrete", bevel=0.0)
    for i in range(5):  # under-truss posts
        box((0.25, BH - 0.3, 0.25), (-SPAN / 2 + 3 + i * (SPAN - 6) / 4.0, (BH - 0.3) / 2, 2.2), "Wood", bevel=0.0,
            rot=(0, 0, 18 * (1 if i % 2 == 0 else -1)))


PIECES = [diner_body, cinema_body, church_body, gas_station_body, depot_body, boxcar,
          hangar_body, sheriff_station_body, covered_bridge]
