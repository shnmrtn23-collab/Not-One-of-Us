"""Vehicles for Cotton Hollow, 1956. Same rules as the rest of the kit:
Godot axes, named materials, front faces local -Z.

Pivots match the old grey-box versions exactly, so the scripts that drive
them (scenery/old_car.gd, milk_truck.gd, runaway_tractor.gd, gas_pump.gd,
biplane.gd, johnboat.gd) only swap their boxes for these pieces. Parts
that move (tractor wheels, the propeller) are separate pieces.

Paint is the body colour (recoloured per car); Trim is chrome, light;
Metal is darker steel; K_Dark is rubber; K_Glass is black glass.
"""
from kit_lib import blob, box, cone, cyl


def _wheel(x, y, z, r, w, hub="Metal"):
    cyl(r, w, (x, y, z), "K_Dark", verts=14, rot=(0, 0, 90))
    cyl(r * 0.52, w + 0.03, (x, y, z), hub, verts=12, rot=(0, 0, 90))


def _sedan_body():
    box((2.0, 0.62, 5.0), (0, 0.72, 0), "Paint", bevel=0.14)
    for z in (-1.6, 1.6):  # round '50s fenders over the wheels
        cyl(0.52, 2.04, (0, 0.78, z), "Paint", verts=14, rot=(0, 0, 90))
    box((1.86, 0.24, 1.7), (0, 1.08, -1.55), "Paint", bevel=0.1, rot=(-4, 0, 0))  # hood
    box((1.86, 0.24, 1.2), (0, 1.08, 1.9), "Paint", bevel=0.1, rot=(3, 0, 0))  # trunk
    box((1.74, 0.56, 2.1), (0, 1.42, 0.3), "Paint", bevel=0.16)  # cabin
    box((1.6, 0.5, 0.05), (0, 1.42, -0.78), "K_Glass", bevel=0.0, rot=(-28, 0, 0))
    box((1.6, 0.46, 0.05), (0, 1.42, 1.38), "K_Glass", bevel=0.0, rot=(28, 0, 0))
    for s in (-1, 1):
        box((0.03, 0.38, 1.8), (s * 0.875, 1.45, 0.3), "K_Glass", bevel=0.0)
        box((0.03, 0.05, 4.4), (s * 1.005, 0.9, 0.0), "Trim", bevel=0.0)  # side chrome
        cyl(0.13, 0.06, (s * 0.68, 0.86, -2.49), "Trim", verts=12, rot=(90, 0, 0))  # headlights
        box((0.18, 0.1, 0.05), (s * 0.7, 0.86, 2.5), "K_Dark", bevel=0.0)  # tail lights
    box((1.3, 0.28, 0.05), (0, 0.7, -2.51), "Metal", bevel=0.0)  # grille
    for k in range(5):
        box((0.04, 0.24, 0.06), (-0.5 + k * 0.25, 0.7, -2.52), "Trim", bevel=0.0)
    for z in (-2.55, 2.55):
        box((2.1, 0.17, 0.2), (0, 0.45, z), "Trim", bevel=0.06)  # bumpers
    for z in (-1.6, 1.6):
        for x in (-0.95, 0.95):
            _wheel(x, 0.38, z, 0.38, 0.25, hub="Trim")


def car_sedan():
    """A '50s four-door, rounded fenders, chrome grille and bumpers."""
    _sedan_body()


def car_cruiser():
    """The Cotton Hollow sheriff's car: two-tone (dark doors), a light bar
    base on the roof. The flashing lamp itself stays in old_car.gd."""
    _sedan_body()
    for s in (-1, 1):
        box((0.04, 0.38, 1.7), (s * 1.01, 0.82, 0.3), "Door", bevel=0.0)
    box((0.95, 0.1, 0.34), (0, 1.75, 0.3), "K_Dark", bevel=0.02)
    cyl(0.03, 0.9, (0.75, 2.1, 1.6), "Metal", verts=6)  # radio aerial


def truck_milk():
    """Hollow Dairy's step van: a tall box body and a round-nosed cab."""
    box((2.3, 2.6, 4.2), (0, 1.75, 0.8), "Paint", bevel=0.18)
    box((2.2, 1.6, 1.8), (0, 1.3, -2.2), "Paint", bevel=0.35)
    box((2.1, 0.5, 1.0), (0, 2.25, -1.85), "Paint", bevel=0.25)  # cab roof
    box((1.9, 0.62, 0.05), (0, 1.95, -3.0), "K_Glass", bevel=0.0, rot=(-15, 0, 0))
    for s in (-1, 1):
        box((0.03, 0.6, 0.9), (s * 1.11, 1.9, -2.1), "K_Glass", bevel=0.0)
        box((0.03, 1.9, 0.8), (s * 1.16, 1.55, -0.9), "K_Dark", bevel=0.0)  # open side door
        cyl(0.15, 0.06, (s * 0.75, 1.0, -3.12), "Trim", verts=12, rot=(90, 0, 0))
    box((1.2, 0.4, 0.05), (0, 0.85, -3.13), "Metal", bevel=0.0)
    box((2.3, 0.2, 0.22), (0, 0.5, -3.15), "Trim", bevel=0.06)
    box((2.3, 0.08, 4.25), (0, 0.75, 0.8), "Trim", bevel=0.0)  # rub rail
    for z in (-2.4, 1.8):
        for x in (-1.1, 1.1):
            _wheel(x, 0.45, z, 0.45, 0.3)


def fuel_truck():
    """Hatcher's fuel truck: a round tank on a flatbed, snub-nosed cab."""
    box((2.3, 0.35, 7.6), (0, 0.85, -0.7), "Metal", bevel=0.04)  # chassis
    cyl(1.0, 5.8, (0, 2.0, 0.2), "Paint", verts=18, rot=(90, 0, 0))
    for z in (-2.7, 3.1):
        cyl(1.02, 0.12, (0, 2.0, z), "Trim", verts=18, rot=(90, 0, 0))  # tank bands
    box((0.6, 0.15, 0.6), (0, 3.05, 0.2), "Metal", bevel=0.02)  # hatch
    box((2.3, 1.6, 2.0), (0, 1.75, -4.0), "Paint", bevel=0.3)  # cab
    box((2.0, 0.6, 0.05), (0, 2.15, -5.02), "K_Glass", bevel=0.0, rot=(-10, 0, 0))
    box((2.4, 0.2, 0.22), (0, 0.7, -5.1), "Trim", bevel=0.06)
    for z in (-4.0, -1.5, 2.0):
        for x in (-1.1, 1.1):
            _wheel(x, 0.5, z, 0.5, 0.35)


def tractor_body():
    """Old Bessie, a little row-crop tractor, without her wheels (those spin,
    see tractor_wheel_big / _small). Same layout as runaway_tractor.gd."""
    box((1.05, 1.0, 2.9), (0, 1.45, -0.55), "Paint", bevel=0.22)  # hood
    box((1.1, 1.1, 0.12), (0, 1.35, -2.02), "Metal", bevel=0.03)  # grille
    for k in range(6):
        box((1.0, 0.05, 0.05), (0, 0.9 + k * 0.18, -2.09), "K_Dark", bevel=0.0)
    box((0.9, 0.8, 1.2), (0, 1.0, 0.75), "Metal", bevel=0.08)  # transmission
    box((0.95, 0.12, 0.85), (0, 1.75, 1.05), "K_Dark", bevel=0.05)  # seat
    box((0.9, 0.5, 0.1), (0, 2.0, 1.45), "K_Dark", bevel=0.03)  # seat back
    cyl(0.04, 1.0, (0, 2.0, 0.35), "Metal", verts=6, rot=(-40, 0, 0))  # steering column
    cyl(0.28, 0.05, (0, 2.38, 0.0), "K_Dark", verts=14, rot=(-40, 0, 0))  # wheel
    cyl(0.09, 1.3, (0.3, 2.55, -1.4), "K_Dark", verts=8)  # exhaust
    cone(0.12, 0.06, 0.25, (0.3, 3.2, -1.4), "K_Dark", verts=8)
    for s in (-1, 1):
        # Rear fender: three plates arching over the big wheel.
        box((0.56, 0.07, 1.1), (s * 1.05, 2.22, 0.9), "Paint", bevel=0.02)
        box((0.56, 0.07, 0.9), (s * 1.05, 1.95, 0.05), "Paint", bevel=0.02, rot=(-50, 0, 0))
        box((0.56, 0.07, 0.9), (s * 1.05, 1.95, 1.75), "Paint", bevel=0.02, rot=(50, 0, 0))
        cyl(0.08, 1.4, (s * 0.38, 0.55, -1.6), "Metal", verts=8, rot=(0, 0, 90))  # front axle
        cyl(0.13, 0.04, (s * 0.35, 2.05, -1.98), "Trim", verts=10, rot=(90, 0, 0))  # headlights


def tractor_wheel_big():
    """Rear tractor wheel, axle along x through the origin, with lugs."""
    cyl(1.05, 0.5, (0, 0, 0), "K_Dark", verts=20, rot=(0, 0, 90))
    cyl(0.62, 0.54, (0, 0, 0), "Paint", verts=16, rot=(0, 0, 90))
    cyl(0.16, 0.6, (0, 0, 0), "Metal", verts=10, rot=(0, 0, 90))
    for k in range(14):
        import math
        a = k * math.tau / 14
        box((0.52, 0.12, 0.28), (0, math.cos(a) * 1.06, math.sin(a) * 1.06), "K_Dark", bevel=0.0,
            rot=(math.degrees(-a) + 30, 0, 0))


def tractor_wheel_small():
    cyl(0.55, 0.3, (0, 0, 0), "K_Dark", verts=16, rot=(0, 0, 90))
    cyl(0.3, 0.34, (0, 0, 0), "Paint", verts=12, rot=(0, 0, 90))
    cyl(0.08, 0.38, (0, 0, 0), "Metal", verts=8, rot=(0, 0, 90))


def gas_pump():
    """A 1950s gas pump body (the lit globe on top stays in gas_pump.gd so it
    can flash as a hint)."""
    box((0.8, 1.6, 0.6), (0, 0.85, 0), "Paint", bevel=0.12)
    box((0.9, 0.12, 0.7), (0, 0.06, 0), "Metal", bevel=0.02)  # plinth
    box((0.5, 0.36, 0.05), (0, 1.25, -0.31), "Trim", bevel=0.02)  # dial window
    cyl(0.14, 0.03, (0, 1.25, -0.335), "K_Dark", verts=14, rot=(90, 0, 0))
    box((0.6, 0.2, 0.04), (0, 0.6, -0.31), "Sign", bevel=0.0)
    box((0.08, 0.7, 0.08), (0.45, 1.0, 0), "K_Dark", bevel=0.0)  # hose
    box((0.12, 0.2, 0.25), (0.45, 1.4, -0.05), "Metal", bevel=0.02)  # nozzle on its hook
    box((0.82, 0.08, 0.62), (0, 1.66, 0), "Trim", bevel=0.02)


def biplane_view():
    """Hatcher's crop duster from the front seat (sits under the camera):
    the nose and cowling ahead, the lower wings, struts and bracing wires.
    The propeller is biplane_prop."""
    box((0.9, 0.6, 2.8), (0, -1.6, -2.8), "Paint", bevel=0.18)
    cone(0.42, 0.5, 0.65, (0, -1.5, -4.15), "K_Dark", verts=16, rot=(-90, 0, 0))  # cowling
    for k in range(7):  # cylinder heads round the cowling
        import math
        a = k * math.tau / 7
        box((0.12, 0.2, 0.3), (math.cos(a) * 0.45, -1.5 + math.sin(a) * 0.45, -4.3), "Metal", bevel=0.0)
    box((0.95, 0.06, 0.45), (0, -1.28, -1.35), "K_Dark", bevel=0.03)  # cockpit rim
    box((0.55, 0.28, 0.03), (0, -1.12, -1.6), "K_Glass", bevel=0.0, rot=(-20, 0, 0))  # windscreen
    for s in (-1, 1):
        box((4.6, 0.1, 1.3), (s * 2.9, -1.95, -2.0), "Paint", bevel=0.05)
        box((4.6, 0.12, 0.08), (s * 2.9, -1.93, -2.62), "Trim", bevel=0.0)  # leading edge
        for z in (-1.8, -2.5):
            box((0.07, 2.2, 0.07), (s * 3.6, -0.85, z), "K_Dark", bevel=0.0)
        box((0.02, 3.0, 0.02), (s * 2.5, -1.0, -2.15), "Metal", bevel=0.0, rot=(0, 0, s * 38))  # wires
        box((0.25, 0.25, 0.25), (s * 0.75, -1.85, -2.4), "Metal", bevel=0.03)  # exhaust stubs
        box((0.03, 0.5, 0.03), (s * 0.4, -1.65, -1.9), "K_Dark", bevel=0.0, rot=(0, 0, s * 20))


def biplane_prop():
    """Two blades and a spinner, turning about local z."""
    box((0.18, 2.2, 0.05), (0, 0, 0), "K_Dark", bevel=0.03, rot=(0, 12, 0))
    cone(0.2, 0.05, 0.35, (0, 0, -0.05), "Paint", verts=12, rot=(-90, 0, 0))


def johnboat_view():
    """Pruitt's riveted aluminium johnboat from the middle seat (under the
    camera): flat floor, square sides, a blunt raked bow, a bow seat, an oar
    along the gunwale and a coffee can of bait."""
    box((1.6, 0.1, 3.2), (0, -1.35, -1.2), "Metal", bevel=0.02)  # floor
    for k in range(5):
        box((1.5, 0.05, 0.06), (0, -1.28, -2.6 + k * 0.7), "Trim", bevel=0.0)  # ribs
    for s in (-1, 1):
        box((0.06, 0.5, 3.4), (s * 0.8, -1.1, -1.2), "Metal", bevel=0.01)
        box((0.12, 0.07, 3.45), (s * 0.8, -0.84, -1.2), "Trim", bevel=0.02)  # gunwale
        for k in range(8):
            cyl(0.015, 0.02, (s * 0.835, -0.95, -2.7 + k * 0.42), "Trim", verts=6, rot=(0, 0, 90))
    box((1.6, 0.42, 0.06), (0, -1.0, -2.95), "Metal", bevel=0.01, rot=(-35, 0, 0))  # bow
    box((1.6, 0.07, 0.12), (0, -0.82, -3.08), "Trim", bevel=0.02)
    box((1.5, 0.08, 0.35), (0, -1.0, -1.9), "Wood", bevel=0.02)  # bow seat
    box((0.08, 0.06, 2.4), (0.62, -0.78, -0.9), "Wood", bevel=0.015, rot=(0, 4, 0))  # oar
    box((0.18, 0.03, 0.5), (0.66, -0.78, -2.2), "Wood", bevel=0.01, rot=(0, 4, 0))
    cyl(0.1, 0.18, (-0.45, -1.21, -1.3), "Paint", verts=10)  # bait can
    box((0.5, 0.12, 0.05), (0, -0.85, -2.98), "K_Dark", bevel=0.0)


PIECES = [car_sedan, car_cruiser, truck_milk, fuel_truck, tractor_body, tractor_wheel_big,
          tractor_wheel_small, gas_pump, biplane_view, biplane_prop, johnboat_view]
