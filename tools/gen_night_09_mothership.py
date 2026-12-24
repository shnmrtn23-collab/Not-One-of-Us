"""Generates scenes/night_09.tscn: NIGHT 9 - THE MOTHERSHIP.
Hatcher's airfield and the crop duster; a dogfight with scout saucers over
the county; the tractor beam; the landing bay, the copy-tube corridor and
the core chamber where the Overseer hangs; the escape in Gus's truck out
the rim door, a parachute, the ship going up, and the pond at dawn."""
import sys
from reel_kit import *
import land

r = Reel("Night09", title="NIGHT 9: THE MOTHERSHIP", subtitle="THE LAST NIGHT",
         end_line="THE END... ?", next_reel="", music="m_ship", extra={"cross_on_radio": "false"})
r.ground = dict(color=(0.24, 0.25, 0.22), size=(1600, 2200), center=(150, 0, -850))
r.camera_far = 2600.0
r.fog = 0.0035
SHIP = (0, 150, -1500)
F = 137.8  # the ship's interior floor height (world)
P = Curve([(0, Y, 10), (0, Y, -60), (0, Y, -140), (0, Y, -220), (0, Y, -280), (0, 8, -340), (2, 24, -400),
           (12, 46, -480), (28, 64, -580), (36, 74, -700), (12, 80, -840), (-24, 84, -980), (-22, 90, -1120),
           (-6, 98, -1250), (0, 106, -1330), (0, 116, -1385), (0, 127, -1425), (0, 135, -1440), (0, 140, -1448),
           (0, 140, -1470), (0, 140, -1490), (0, 140, -1520), (0, 140, -1546), (0, 140, -1556), (6, 140, -1560),
           (16, 140, -1561), (32, 140, -1561), (52, 140, -1558), (66, 140, -1554), (80, 140, -1555), (100, 140, -1555),
           (114, 140, -1555), (150, 126, -1553), (205, 92, -1548), (260, 52, -1542), (310, 18, -1536), (345, 4, -1532),
           (360, 3, -1530)])
r.path = P
D = lambda x, y, z: P.d_of((x, y, z))
NO = dict(radio=False)

# --- Hatcher's airfield. ---------------------------------------------------
r.say(0.5, CROSS, "Hatcher's crop duster. She's old, but she'll fly.", **NO, max_wait=20)
r.say(0.5, GUS, "Doc, you sure you know how to fly this thing?", max_wait=20)
r.say(0.5, CROSS, "I had six lessons in 1941. You shoot - I'll fly. Hold on to something!", **NO, max_wait=20)
r.speed_at(1, 4.0)
d1 = D(0, Y, -48)
r.stop(d1, 1, hold=3)
r.say(d1, CROSS, "They're coming out of the hangars! Clear the runway or we'll never get off the ground!", 0.4, **NO, max_wait=8)
for (x, z, dl) in [(-16, -70, 0.0), (-15, -66, 1.0), (-16, -74, 2.0), (16, -100, 1.5), (15, -96, 2.5), (16, -104, 3.5), (-14, -68, 4.5)]:
    r.sp(1, (x, 0, z), dl)
r.call(d1 + 2, ".", "drop_speed_loader")
d2 = D(0, Y, -122)
r.look(d2, "FuelLook")
r.stop(d2, 2, hold=4)
r.call(d2, "FuelTruck", "start_hint")
r.look_reset(d2 + 0.5)
for (x, z, dl) in [(7, -142, 0.0), (10, -146, 0.6), (5, -148, 1.2), (9, -139, 1.8), (12, -150, 2.6), (4, -140, 3.4), (-4, -144, 4.4)]:
    r.sp(2, (x, 0, z), dl)
dto = D(0, Y, -200)
r.speed_at(dto, 13.0, "rush", -2)
r.say(dto, CROSS, "Full throttle!", **NO, max_wait=3)
r.say(D(0, 8, -340), GUS, "WHOOO-EE! We're FLYIN'!", max_wait=4)
r.speed_at(D(2, 24, -400), 16.0)

# --- The dogfight. -----------------------------------------------------------
def scouts(wave, d_at, n, ahead=45.0, gap=0.9):
    r.spawn(d_at, wave)
    for i in range(n):
        side = (-8, 8, -4, 4, -10, 10, 0)[i % 7]
        r.sp(wave, P.ahead(d_at + ahead + i * 6.0, side, 0, 3.0 + (i % 3)), i * gap, "flyer")

d3 = D(28, 64, -580)
r.say(d3 - 10, CROSS, "Saucers! Little ones - coming in fast!", **NO, max_wait=4)
scouts(3, d3, 4)
d4 = D(12, 80, -840)
r.say(d4 - 6, GUS, "More of 'em! Keep her steady, Doc!", max_wait=4)
scouts(4, d4, 6, gap=1.2)
ds = D(-24, 84, -990)
r.look(ds, "ShipLook")
r.say(ds, GUS, "Sweet mercy... it's the size of the whole county!", 0.5, max_wait=5)
r.say(ds, CROSS, "That's where the little ones come from. The heart of the whole invasion.", 3.5, **NO, max_wait=6)
r.look_reset(ds + 110)
d5 = D(-6, 98, -1250)
scouts(5, d5 - 40, 5, gap=1.0)
r.call(d5 - 20, ".", "drop_first_aid")
db = D(0, 106, -1330)
r.call(db, "Ship", "beam_on")
r.speed_at(db, 6.0)
r.say(db, GUS, "It's got us in its beam!", 0.5, max_wait=4)
r.say(db, CROSS, "Then we're going in the front door!", 2.5, **NO, max_wait=5)

# --- Inside the ship. --------------------------------------------------------
dl = D(0, 140, -1452)
r.call(dl, "Plane", "leave")
r.call(dl, "Ship", "beam_off")
r.speed_at(dl, 3.0)
r.say(dl, GUS, "Everybody out. Stay close.", 0.5, max_wait=5)
r.say(dl, CROSS, "Somewhere in here is the core of this ship. It's what controls every pod in the county.", 2.5, **NO, max_wait=8)
d6 = D(0, 140, -1470)
r.stop(d6, 6, hold=3)
for (x, z, dl_) in [(-6, -1484, 0.0), (5, -1486, 0.8), (-3, -1489, 1.6), (4, -1480, 2.6), (0, -1488, 3.6)]:
    r.sp(6, (x, F, z), dl_)
for i in range(2):
    r.sp(6, (-6 + i * 12, F + 4, -1490), 2.0 + i, "flyer")
d7 = D(0, 140, -1518)
r.say(d7 - 6, CROSS, "These tubes... they're copies. Copies of everyone in Cotton Hollow.", **NO, max_wait=6)
dj = d7 - 4
r.stop(dj, 77, hold=1.0)
r.call(dj, ".", "choice_june")
r.stop(d7, 7, hold=3)
r.say(d7, GUS, "Another one of them iron fellas!", 1.0, max_wait=5)
r.sp(7, (0, F, -1542), 0.5, "sentinel")
for (x, z, dl_) in [(-3, -1534, 2.0), (3, -1536, 3.5)]:
    r.sp(7, (x, F, z), dl_, "splitter")

# --- The core chamber: the Overseer. -----------------------------------------
d8 = D(0, 140, -1555)
r.look(d8, "EyeLook")
r.stop(d8, 8, hold=24)
r.say(d8, GUS, "That's... that's an EYE.", 1.0, max_wait=5)
r.say(d8, "OVERSEER", "Gus Whitlow.", 3.0, **NO, max_wait=10)
r.say(d8, "OVERSEER", "You are tired. You are afraid. You have been afraid all week.", 3.2, **NO, max_wait=14)
r.say(d8, "OVERSEER", "No more fear. No more grief. No one alone.", 3.4, **NO, max_wait=18)
r.say(d8, "OVERSEER", "She can come home, Gus. Just like she was. Only calmer.", 3.6, **NO, max_wait=22)
r.say(d8, GUS, "No. Not like that. Not ever.", 3.8, max_wait=26)
r.say(d8, CROSS, "It sees everything they see! Shoot it when it opens!", 4.0, **NO, max_wait=30)
r.sp(8, (0, 144, -1582), 22.0, "overseer")

# --- The escape. -------------------------------------------------------------
r.call(d8 + 0.5, "Ship", "alarm")
r.look_reset(d8 + 0.6)
r.speed_at(d8 + 0.6, 8.0)
dt = D(66, 140, -1554)
r.look(dt - 2, "TruckLook")
r.stop(dt, 99, hold=3.5)
r.call(dt, "Ship", "board_truck")
r.look_reset(dt + 0.5)
r.speed_at(dt + 0.5, 12.0, "rush", -4)
r.call(D(88, 140, -1555), "Ship", "open_rim")
dx = D(116, 140, -1555)
r.call(dx, "Finale", "chute")
r.say(dx, GUS, "Doc - my truck can't FLY!", max_wait=3)
r.say(dx, CROSS, "Civil Defense parachute, Gus! I packed it myself!", 1.6, **NO, max_wait=5)
r.speed_at(dx + 4, 14.0)
dk = D(170, 115, -1551)
r.look(dk, "ShipBack")
r.call(dk, "Ship", "explode")
r.say(dk, GUS, "WHOOO-EEE! Look at her GO!", 3.0, max_wait=6)
r.look_reset(D(300, 25, -1537))
r.call(P.total - 0.6, "Finale", "splash")
r.ev(9999, "END")

# --- Set dressing. -------------------------------------------------------------
r.runner_child("Plane", "res://scenery/biplane.gd")
r.node("Ship", "res://scenery/mothership.gd", SHIP)
r.node("Finale", "res://scenery/finale_pond.gd", (372, 0, -1530), ry=-90)
r.node("Hangar1", "res://scenery/hangar.gd", (-24, 0, -70), ry=90, props={"windsock": "true"})
r.node("Hangar2", "res://scenery/hangar.gd", (24, 0, -100), ry=-90, props={"sign_text": '"CROP DUSTING - SINCE 1931"'})
r.node("FuelTruck", "res://scenery/gas_pump.gd", (8, 0, -146), ry=20, props={"truck": "true", "blast_radius": "9.0"})
r.box("Runway", (14, 0.04, 300), (0, 0.02, -140), (0.16, 0.16, 0.17))
for i in range(15):
    for s in (-1, 1):
        r.box("RunwayLight%d_%d" % (i, s + 1), (0.3, 0.3, 0.3), (s * 7.5, 0.15, -i * 20), (1, 1, 0.9), emit=4.0)
# Fields far below: a patchwork, a few farm lights.
k = 0
for gx in range(-4, 8):
    for gz in range(0, 9):
        x = gx * 70.0
        z = -300.0 - gz * 150.0
        tone = 0.2 + ((gx * 7 + gz * 3) % 5) * 0.03
        r.box("Field%d" % k, (66, 0.08, 146), (x, 0.05, z), (tone, tone + 0.01, tone - 0.02))
        if (gx + gz) % 3 == 0:
            r.box("FarmLight%d" % k, (1.2, 1.2, 1.2), (x + 20, 0.8, z + 30), (1, 0.95, 0.8), emit=6.0)
        k += 1
for i, (x, y, z) in enumerate([(-60, 95, -700), (80, 110, -900), (-90, 120, -1150), (60, 88, -600), (-40, 105, -1300), (110, 125, -1250)]):
    r.raw('[node name="Cloud%d" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("%s")\n' % (i, T((x, y, z), i * 30), r.box_mesh((90, 6, 50), (0.6, 0.61, 0.66), alpha=0.35)))
for i, (x, z) in enumerate([(395, -1500), (400, -1560), (420, -1528)]):
    r.node("House%d" % i, "res://scenery/farmhouse.gd", (x, 0, z), ry=-90 + i * 25)
r.look_target("FuelLook", (8, 1.5, -146))
r.look_target("ShipLook", SHIP)
r.look_target("EyeLook", (0, 144, -1582))
r.look_target("TruckLook", (72, 139.5, -1548))
r.look_target("ShipBack", SHIP)

print("NIGHT 7 length %.1f  runway %.1f/%.1f takeoff %.1f beam %.1f bay %.1f corridor %.1f core %.1f truck %.1f exit %.1f" % (P.total, d1, d2, dto, db, d6, d7, d8, dt, dx))
# --- Woods between the fields (scenery/landscape.gd). ----------------------------
LAND = ([{"piece": "pine_loblolly", "band": "[0, -1, 40, 300, 0]", "density": 0.22, "scale": "[0.8, 1.3]", "seed": 900},
         {"piece": "oak_moss", "band": "[0, -1, 30, 200, 0]", "density": 0.03, "seed": 901}]
        + land.ground_cover(910, near=10, far=120, d1=360)
        + land.yard(940, 0, -85, 80, 70, 16, ("barrel", "barrel", "crate", "crate"), clear=9.0))
r.landscape(LAND, seed_value=9, road=False, hill_height=0.0, treeline=False, max_piece=160.0,
            grass_color=land.color(*r.ground["color"]))
r.ambience = "amb_field"  # night bed (tools/make_ambience.py)
r.write(sys.argv[1])
