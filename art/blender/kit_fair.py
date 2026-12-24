"""The county fair and the saucers, plus Gus's pickup.

Built to the old scripts' sizes so they only swap boxes for these:
  fair_booth_body   scenery/fair_booth.gd   (6 m wide, stretched to `width`)
  fair_tent         scenery/fair_booth.gd   when it has no sign (8 m)
  fair_gate_body    scenery/fair_gate.gd
  big_top_roof      scenery/big_top.gd      (radius 16, scaled; it flies off)
  ferris_gondola    scenery/ferris_wheel.gd
  saucer_hull       scenery/truck_grab.gd   (radius 9; the dome glows in code)
  mothership_trim   scenery/mothership.gd   rim, ribs and masts at full size
  pickup_truck      scenery/mothership.gd   Gus's truck, parked in the hangar

Canvas stripes alternate Canvas (dark) and Trim (light): in black and white
the stripes are what make it read as a fair.
"""
import math

from kit_lib import blob, box, cone, cyl, wedge


def fair_booth_body():
    """A midway stall, 6 m wide: plank back and sides, counter, lit back wall,
    a striped awning, the sign board (letters are a label) and a bulb string."""
    w = 6.0
    box((w, 3.2, 0.15), (0, 1.6, -3.4), "Wood", bevel=0.02)
    for s in (-1, 1):
        box((0.15, 3.2, 3.5), (s * w / 2, 1.6, -1.75), "Wood", bevel=0.02)
        box((0.25, 4.6, 0.25), (s * (w / 2 - 0.1), 2.3, 0.1), "Trim", bevel=0.03)  # front posts
    box((w, 0.15, 3.5), (0, 3.25, -1.75), "Wood", bevel=0.0)  # roof
    box((w - 0.6, 1.6, 0.1), (0, 2.0, -3.3), "K_Lit", bevel=0.0)
    for k in range(3):  # prize shelves
        box((w - 0.8, 0.06, 0.4), (0, 1.4 + k * 0.55, -3.1), "Wood", bevel=0.0)
    box((w, 1.1, 0.6), (0, 0.55, 0.3), "Wood", bevel=0.03)  # counter
    box((w + 0.1, 0.1, 0.75), (0, 1.12, 0.3), "Trim", bevel=0.02)
    for i in range(8):  # counter skirt stripes
        box((w / 8, 1.0, 0.05), (-w / 2 + (i + 0.5) * w / 8, 0.5, 0.62), "Canvas" if i % 2 else "Trim", bevel=0.0)
    n = 8
    for i in range(n):  # awning
        box((w / n, 0.08, 1.6), (-w / 2 + (i + 0.5) * w / n, 3.25, 0.7), "Canvas" if i % 2 == 0 else "Trim", bevel=0.0, rot=(-18, 0, 0))
        wedge(w / n, 0.25, 0.04, (-w / 2 + (i + 0.5) * w / n, 2.76, 1.47), "Canvas" if i % 2 == 0 else "Trim")
    box((w * 0.85, 0.9, 0.12), (0, 4.1, -0.05), "Trim", bevel=0.03)
    box((w * 0.85 + 0.2, 1.1, 0.08), (0, 4.1, -0.12), "Canvas", bevel=0.0)
    for i in range(int(w / 0.5) + 1):
        cyl(0.07, 0.1, (-w / 2 + i * 0.5, 4.6, 0.0), "K_Bulb", verts=6)


def fair_tent():
    """A peaked striped tent, 8 m wide, flap open on the +Z side."""
    w, d, h = 8.0, 6.0, 3.0
    n = 10
    for i in range(n):
        x = -w / 2 + (i + 0.5) * w / n
        m = "Canvas" if i % 2 == 0 else "Trim"
        box((w / n, h, 0.08), (x, h / 2, -d), m, bevel=0.0)
        if abs(x) > 1.2:
            box((w / n, h, 0.08), (x, h / 2, 0), m, bevel=0.0)
        for s in (-1, 1):  # roof
            ln = math.hypot(d / 2, 1.8)
            box((w / n, 0.06, ln), (x, h + 0.9, -d / 2 + s * d / 4), m, bevel=0.0, rot=(s * math.degrees(math.atan2(1.8, d / 2)), 0, 0))
    for s in (-1, 1):
        box((0.08, h, d), (s * w / 2, h / 2, -d / 2), "Canvas", bevel=0.0)
    for z in (0, -d):
        wedge(w, 1.8, 0.08, (0, h, z), "Trim")
    box((2.4, h, 0.06), (0, h / 2, -0.4), "K_Dark", bevel=0.0)  # dark opening
    for s in (-1, 1):
        box((1.2, h, 0.06), (s * 1.6, h / 2, 0.3), "Trim", bevel=0.0, rot=(0, s * 30, 0))  # tied-back flaps
    cyl(0.06, 1.6, (0, h + 2.4, -d / 2), "Wood", verts=6)  # pole
    box((0.8, 0.45, 0.03), (0.4, h + 3.0, -d / 2), "Canvas", bevel=0.0)  # pennant
    for s in (-1, 1):  # guy ropes and stakes
        box((0.02, 0.02, 2.6), (s * w / 2 + s * 0.8, h * 0.45, -d / 2), "Wood", bevel=0.0, rot=(0, 90, s * 50))


def fair_gate_body():
    """The Cotton County Fair arch: two stepped Deco pylons, a sign board
    across the top (letters are a label), bulb strings and two ticket booths."""
    for x in (-7.0, 7.0):
        box((1.2, 9, 1.2), (x, 4.5, 0), "Trim", bevel=0.05)
        box((1.6, 1.0, 1.6), (x, 0.5, 0), "Concrete", bevel=0.05)
        for k, (wd, y) in enumerate(((1.0, 9.3), (0.8, 9.7), (0.6, 10.05))):
            box((wd, 0.4, wd), (x, y, 0), "Trim", bevel=0.03)
        cone(0.3, 0.02, 1.2, (x, 10.25, 0), "Canvas", verts=4, rot=(0, 45, 0))
        for k in range(4):  # Deco grooves
            box((1.24, 0.08, 1.24), (x, 2.0 + k * 1.6, 0), "Canvas", bevel=0.0)
        # Ticket booth.
        bx = x + (2.6 if x > 0 else -2.6)
        box((2.2, 2.6, 2.0), (bx, 1.3, 0), "Trim", bevel=0.08)
        box((1.4, 0.9, 0.06), (bx, 1.6, 1.02), "K_Lit", bevel=0.0)
        n = 6
        for i in range(n):
            box((2.4 / n, 0.06, 1.2), (bx - 1.2 + (i + 0.5) * 2.4 / n, 2.75, 0.9), "Canvas" if i % 2 == 0 else "Trim", bevel=0.0, rot=(-15, 0, 0))
        cone(1.4, 0.05, 1.0, (bx, 2.6, 0), "Canvas", verts=8)
    box((15.5, 2.2, 0.5), (0, 7.6, 0), "Canvas", bevel=0.05)
    box((15.8, 0.15, 0.6), (0, 8.75, 0), "Trim", bevel=0.0)
    box((15.8, 0.15, 0.6), (0, 6.45, 0), "Trim", bevel=0.0)
    for i in range(31):
        for y in (8.8, 6.4):
            cyl(0.1, 0.12, (-7.5 + i * 0.5, y, 0.3), "K_Bulb", verts=6, rot=(90, 0, 0))
    for i in range(13):  # pennant string between the pylons
        x = -6.0 + i
        wedge(0.5, -0.5, 0.02, (x, 6.0 - 0.25 * math.cos((x / 6.0) * math.pi / 2), 0.4), "Canvas" if i % 2 else "Trim")


def big_top_roof():
    """The big top's roof, radius 16: a striped cone with a scalloped valance
    (it sits on the code-built wall panels and flies off in the finale)."""
    r, h, n = 16.4, 8.0, 32
    for i in range(n):
        a = (i + 0.5) * math.tau / n
        wd = 2 * r * math.sin(math.pi / n)
        ln = math.hypot(r, h)
        tilt = math.degrees(math.atan2(r, h))
        m = "Trim" if i % 2 == 0 else "Canvas"
        box((wd * 0.55, 0.08, ln), (math.cos(a) * r / 2, h / 2, math.sin(a) * r / 2), m, bevel=0.0,
            rot=((90 - tilt), -math.degrees(a) + 90, 0))
        # Valance.
        box((wd, 0.9, 0.06), (math.cos(a) * (r + 0.05), -0.4, math.sin(a) * (r + 0.05)), m, bevel=0.0,
                rot=(0, -math.degrees(a) + 90, 0))
    cone(r - 0.5, 0.2, h - 0.35, (0, -0.1, 0), "Trim", verts=n)  # solid underlayer, just inside the stripes
    cyl(0.6, 0.6, (0, h, 0), "Canvas", verts=10)  # crown


def ferris_gondola():
    """One gondola hanging from its pivot (the origin): seat tub, canopy."""
    box((1.6, 1.1, 1.4), (0, -0.9, 0), "Paint", bevel=0.15)
    box((1.4, 0.15, 1.2), (0, -0.33, 0), "K_Dark", bevel=0.0)  # seat well
    box((1.7, 0.12, 1.5), (0, -0.25, 0), "Trim", bevel=0.03)  # rim
    for x in (-0.7, 0.7):
        box((0.06, 0.9, 0.06), (x, 0.2, 0), "Metal", bevel=0.0)  # hangers
    box((1.8, 0.1, 1.6), (0, 0.65, 0), "Canvas", bevel=0.05)  # canopy
    cyl(0.12, 1.6, (0, 0.62, 0), "Metal", verts=8, rot=(0, 0, 90))  # pivot bar


def saucer_hull():
    """A '50s flying saucer, radius 9: a lens hull with a rim band, panel
    seams, portholes, a belly ring and three landing pods. The glowing dome
    is added in code."""
    r = 9.0
    cone(r, 3.0, 1.4, (0, 0, 0), "Metal", verts=40)  # upper lens
    cone(r, 3.4, 1.3, (0, 0, 0), "Metal", verts=40, rot=(180, 0, 0))  # lower lens
    cyl(r + 0.15, 0.45, (0, 0, 0), "Trim", verts=40)  # rim band
    for i in range(24):
        a = i * math.tau / 24
        box((0.12, 0.5, 0.35), (math.cos(a) * (r + 0.18), 0, math.sin(a) * (r + 0.18)), "Roof", bevel=0.0,
            rot=(0, -math.degrees(a), 0))  # rim ridges
        ln = math.hypot(r - 3.0, 1.4)
        box((0.06, 0.05, ln), (math.cos(a) * (r + 3.0) / 2, 0.72, math.sin(a) * (r + 3.0) / 2), "Roof", bevel=0.0,
            rot=(math.degrees(math.atan2(1.4, r - 3.0)), -math.degrees(a) + 90, 0))  # panel seams
    for i in range(12):
        a = (i + 0.5) * math.tau / 12
        cyl(0.28, 0.1, (math.cos(a) * 5.2, 0.95, math.sin(a) * 5.2), "K_Bulb", verts=10,
            rot=(math.degrees(math.atan2(1.4, r - 3.0)), -math.degrees(a) + 90, 0))
    cyl(3.2, 0.3, (0, 1.4, 0), "Trim", verts=32)  # dome collar
    cyl(2.2, 0.3, (0, -1.35, 0), "K_Bulb", verts=24)  # belly ring
    for i in range(3):
        a = i * math.tau / 3
        blob(0.8, (math.cos(a) * 5.5, -1.0, math.sin(a) * 5.5), "Roof", scale=(1, 0.6, 1), subdiv=1, jitter=0.0, seed=i)


def mothership_trim():
    """Detail for the mothership's code-built hull (rim radius 110): a ribbed
    rim band, radial ribs up the top deck, a tier ring, and masts on the dome."""
    R = 110.0
    n = 96
    for i in range(n):
        a = i * math.tau / n
        box((1.2, 3.2, 4.0), (math.cos(a) * (R + 0.6), 1.6, math.sin(a) * (R + 0.6)), "Roof", bevel=0.0,
            rot=(0, -math.degrees(a), 0))
    for i in range(48):
        a = (i + 0.5) * math.tau / 48
        ln = math.hypot(R - 48.0, 12.0)
        box((1.0, 0.8, ln), (math.cos(a) * (R + 48.0) / 2, 5.4, math.sin(a) * (R + 48.0) / 2), "Roof", bevel=0.0,
            rot=(math.degrees(math.atan2(12.0, R - 48.0)), -math.degrees(a) + 90, 0))
    cyl(49.0, 1.4, (0, 11.2, 0), "Roof", verts=64)
    for i in range(6):
        a = i * math.tau / 6
        x, z = math.cos(a) * 22.0, math.sin(a) * 22.0
        cyl(0.6, 14.0, (x, 34.0, z), "Roof", verts=8)
        blob(1.4, (x, 41.5, z), "K_Bulb", subdiv=1, jitter=0.0, seed=i)
    cyl(1.2, 24.0, (0, 42.0, 0), "Roof", verts=10)
    blob(2.2, (0, 54.5, 0), "K_Bulb", subdiv=1, jitter=0.0, seed=9)


def pickup_truck():
    """Gus's '50s pickup: round fenders, a split windshield, a wooden-slat bed."""
    box((2.0, 0.55, 5.2), (0, 0.85, 0), "Paint", bevel=0.12)  # chassis/body
    for z in (-1.7, 1.7):
        for s in (-1, 1):
            cyl(0.55, 0.5, (s * 0.85, 0.85, z), "Paint", verts=14, rot=(0, 0, 90))  # fenders
    box((1.7, 0.5, 1.7), (0, 1.25, -1.75), "Paint", bevel=0.18)  # hood
    box((1.3, 0.5, 0.06), (0, 0.95, -2.62), "Metal", bevel=0.0)  # grille
    for k in range(6):
        box((1.2, 0.04, 0.08), (0, 0.75 + k * 0.08, -2.64), "Trim", bevel=0.0)
    box((2.1, 0.18, 0.22), (0, 0.5, -2.68), "Trim", bevel=0.05)
    for s in (-1, 1):
        cyl(0.16, 0.08, (s * 0.8, 1.05, -2.5), "Trim", verts=12, rot=(90, 0, 0))
    box((1.9, 0.95, 1.7), (0, 1.95, -0.55), "Paint", bevel=0.2)  # cab
    for s in (-1, 1):
        box((0.85, 0.55, 0.05), (s * 0.45, 2.05, -1.42), "K_Glass", bevel=0.0, rot=(-12, 0, 0))
        box((0.04, 0.5, 1.0), (s * 0.955, 2.05, -0.6), "K_Glass", bevel=0.0)
    box((1.6, 0.4, 0.05), (0, 2.05, 0.31), "K_Glass", bevel=0.0)
    # Bed: wood floor, stake sides.
    box((1.9, 0.08, 2.4), (0, 1.15, 1.4), "Wood", bevel=0.0)
    for s in (-1, 1):
        box((0.08, 0.5, 2.4), (s * 0.95, 1.4, 1.4), "Paint", bevel=0.02)
        for k in range(5):
            box((0.08, 0.5, 0.08), (s * 0.95, 1.9, 0.3 + k * 0.55), "Wood", bevel=0.0)
        box((0.08, 0.08, 2.4), (s * 0.95, 2.15, 1.4), "Wood", bevel=0.0)
    box((1.9, 0.6, 0.08), (0, 1.45, 2.62), "Paint", bevel=0.02)  # tailgate
    box((2.1, 0.18, 0.2), (0, 0.5, 2.68), "Trim", bevel=0.05)
    for z in (-1.7, 1.7):
        for x in (-1.0, 1.0):
            cyl(0.42, 0.28, (x, 0.42, z), "K_Dark", verts=14, rot=(0, 0, 90))
            cyl(0.2, 0.3, (x, 0.42, z), "Trim", verts=10, rot=(0, 0, 90))


PIECES = [fair_booth_body, fair_tent, fair_gate_body, big_top_roof, ferris_gondola,
          saucer_hull, mothership_trim, pickup_truck]
