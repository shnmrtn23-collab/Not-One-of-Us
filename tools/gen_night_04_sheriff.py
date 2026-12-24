"""Generates scenes/night_04.tscn: NIGHT 4 - THE SHERIFF'S OFFICE.
Up Route 9 in a borrowed milk truck. Abandoned cars, the gas station,
a roadblock of deputies (some of them aren't), the jail, and a stand in the
radio tower yard while Dr. Cross calls the National Guard."""
import sys
from reel_kit import *
import land

r = Reel("Night04", title="NIGHT 4: THE SHERIFF'S OFFICE", subtitle="NOBODY IS COMING",
         end_line="END OF NIGHT 4 - NEXT: MAIN STREET", next_reel="res://scenes/night_05.tscn", music="m_town",
         extra={"story_faces": '{"hollis": 4}'})
r.ground = dict(color=(0.22, 0.22, 0.21), size=(700, 800), center=(0, 0, -200))
P = Curve([(0, Y, 10), (0, Y, -60), (2, Y, -120), (0, Y, -180), (-3, Y, -225), (-6, Y, -255), (-10, Y, -280),
           (-20, Y, -298), (-34, Y, -305), (-44, Y, -306), (-50, Y, -306)])
r.path = P
D = lambda x, z: P.d_of((x, Y, z))

GAS = (14, 0, -110)
STATION = (-18, 0, -262)
TOWER = (-47, 0, -326)

# --- Route 9. ----------------------------------------------------------------
r.say(0.5, GUS, "This milk truck ain't my pickup... but she'll do.", max_wait=20)
r.say(0.5, CROSS, "Gus! Thank God. Get to the sheriff's station - their radio can reach the National Guard in Atlanta.", max_wait=20)
r.say(0.5, GUS, "Sheriff Tate's place is just up Route 9. Hang on, friend.", max_wait=20)
r.spawn(18, 1)
for (x, z, dl) in [(-4, -44, 0.0), (5, -50, 1.0), (-2, -58, 2.0), (6, -64, 3.2), (-5, -70, 4.4)]:
    r.sp(1, (x, 0, z), dl)
for (x, z, dl) in [(-6, -40, 0.5), (7, -56, 2.5)]:
    r.sp(1, (x, 0, z), dl, "burrow")
r.say(30, GUS, "Folks just left their cars in the road...", max_wait=6)

# --- The gas station. --------------------------------------------------------
dg = D(1, -98)
r.look(dg, "GasLook")
r.stop(dg, 2, hold=4)
r.say(dg, CROSS, "They're all over the filling station!", 0.4, max_wait=6)
r.call(dg, "GasStation", "start_hint")
r.look_reset(dg + 0.5)
for (x, z, dl) in [(11, -106, 0.0), (10, -114, 0.6), (12, -110, 1.2), (8, -108, 2.0), (9, -117, 2.8), (6, -104, 3.6), (11, -103, 4.6)]:
    r.sp(2, (x, 0, z), dl)
r.call(dg + 4, ".", "drop_speed_loader")

# --- The roadblock: deputies. ---------------------------------------------
dr = D(1, -168)
r.stop(dr, 3, hold=4)
r.say(dr, GUS, "Sheriff's roadblock! Deputies - hey, over here!", 0.3, max_wait=6)
r.say(dr, CROSS, "Look close! Real folks run scared. A pod just walks - calm as Sunday. Watch the eyes!", 1.6, max_wait=12)
r.sp(3, (4, 0, -186), 2.0, folk=True, chaser="grunt", gap=3.0, side=1.0, outfit=4)
r.sp(3, (-2, 0, -188), 7.0, impostor=True, outfit=4)
r.sp(3, (1, 0, -190), 10.0, impostor=True, outfit=4)
for (x, z, dl) in [(-6, -184, 3.0), (7, -192, 5.0), (-4, -194, 8.5)]:
    r.sp(3, (x, 0, z), dl)
for (x, z, dl) in [(-3, -189, 1.0), (4, -190, 4.0)]:
    r.sp(3, (x, 0, z), dl, "shield")

# --- The sheriff's station and the jail. ----------------------------------
ds = D(-5, -248)
r.look(ds, "StationLook")
r.stop(ds, 4, hold=5)
r.say(ds, GUS, "Sheriff Tate? TATE! ...Nobody home but them things.", 0.4, max_wait=6)
r.call(ds, "Station", "start_hint", delay=4.0)
r.look_reset(ds + 0.5)
for (x, z, dl) in [(-11, -256, 0.0), (-10, -262, 0.8), (-12, -268, 1.6), (-9, -259, 2.6), (-8, -265, 3.6)]:
    r.sp(4, (x, 0, z), dl)
r.sp(4, (-7, 0, -259), 1.0, "burrow")
r.call(ds + 3, ".", "drop_first_aid")

# --- The radio tower: hold the yard. ---------------------------------------
dd = D(-38, -305)
r.look(dd, "TowerLook")
r.stop(dd, 5, hold=8)
r.call(dd, "Tower", "transmit", delay=2.0)
r.say(dd, CROSS, "I'm patching into the tower now. Forty-five seconds - hold them off me!", 0.5, max_wait=6)
r.ev(dd, "LOOK_AT", delay="13.5", look_target='NodePath("../../LookTargets/FieldLook")')
r.say(dd, GUS, "More comin' across the field!", 14.0, max_wait=4)
r.ev(dd, "LOOK_AT", delay="27.0", look_target='NodePath("../../LookTargets/LotLook")')
r.say(dd, GUS, "Behind us! In the lot!", 27.5, max_wait=4)
r.ev(dd, "LOOK_AT", delay="41.0", look_target='NodePath("../../LookTargets/TowerLook")')
# Sector A: out of the woods behind the tower.
for (x, z, dl) in [(-50, -332, 1.0), (-43, -334, 2.5), (-47, -338, 4.0), (-40, -331, 5.5), (-53, -336, 7.0), (-45, -330, 8.5)]:
    r.sp(5, (x, 0, z), dl)
r.sp(5, (-46, 0, -340), 5.0, size=1.7)
r.sp(5, (-44, 0, -336), 9.0, "splitter")
# Sector B: across the field to the north.
for (x, z, dl) in [(-58, -300, 11.0), (-60, -306, 12.5), (-57, -296, 14.0), (-61, -302, 15.5), (-56, -308, 17.0), (-59, -294, 18.5)]:
    r.sp(5, (x, 0, z), dl)
# Sector C: from the parking lot behind the truck.
for (x, z, dl) in [(-24, -314, 21.5), (-20, -318, 23.0), (-26, -320, 24.5), (-22, -310, 26.0), (-18, -316, 27.5)]:
    r.sp(5, (x, 0, z), dl)
r.sp(5, (-23, 0, -322), 25.0, "splitter")
r.look_reset(dd + 0.5)
r.call(dd + 1, "Tower", "reply")
r.ev(999, "END")

# --- Set dressing. -----------------------------------------------------------
r.node("GasStation", "res://scenery/gas_station.gd", GAS, ry=-90)
r.node("Station", "res://scenery/sheriff_station.gd", STATION, ry=90)
r.node("Tower", "res://scenery/radio_tower.gd", TOWER)
cars = [((-4, 0, -36), 20, 0.4), ((8.8, 0, -49), -15, 0.6), ((-5, 0, -76), 160, 0.3), ((6, 0, -90), 200, 0.7),
        ((-7, 0, -140), 35, 0.5), ((7, 0, -150), -40, 0.35), ((-9, 0, -230), 90, 0.55)]
for i, (p, ry, tone) in enumerate(cars):
    r.node("Car%d" % i, "res://scenery/old_car.gd", p, ry=ry, props={"tone": "%g" % tone})
for i, (p, ry) in enumerate([((-3, 0, -190), 70), ((4, 0, -192), -60), ((-12, 0, -252), 0)]):
    r.node("Cruiser%d" % i, "res://scenery/old_car.gd", p, ry=ry, props={"cruiser": "true"})
for i, z in enumerate(range(0, -260, 28)):
    r.node("Pole%d" % i, "res://scenery/roadside.gd", (9, 0, z), props={"kind": '"pole"'})
r.node("Billboard", "res://scenery/roadside.gd", (-14, 0, -60), ry=60, props={"kind": '"billboard"', "text": '"COUNTY FAIR\\nSATURDAY NITE!"'})
r.node("Route9", "res://scenery/roadside.gd", (6, 0, -20), ry=-20, props={"kind": '"sign"', "text": '"ROUTE\\n9"'})
r.node("TownSign", "res://scenery/roadside.gd", (-7, 0, -205), ry=20, props={"kind": '"sign"', "text": '"COTTON\\nHOLLOW 2"'})
for i, (x, z) in enumerate([(-70, -340), (-60, -350), (-50, -352), (-38, -348), (-74, -320)]):
    r.node("Shed%d" % i, "res://scenery/storefront.gd", (x, 0, z), ry=0, props={"sign_text": '""', "size": "Vector3(6, 6, 6)", "tone": "0.2", "awning": "false", "lit_windows": "false"})
r.look_target("GasLook", (11, 1.4, -110))
r.look_target("StationLook", (-11, 1.6, -262))
r.look_target("TowerLook", (-46, 2.5, -326))
r.look_target("FieldLook", (-58, 1.5, -300))
r.look_target("LotLook", (-22, 1.5, -316))

print("NIGHT 3 length %.1f  gas %.1f roadblock %.1f station %.1f defense %.1f" % (P.total, dg, dr, ds, dd))
# --- Route 9 country (scenery/landscape.gd). -----------------------------------
LAND = (land.woods(400, near=36, far=200, density=0.5)
        + land.kudzu(410, 30, 190, side=-1, count=18)
        + land.kudzu(411, 60, 200, side=1, count=8, near=20, far=40)
        + land.poles(412, d0=10, side=-1, offset=9.5, step=36.0)
        + land.scattered("dead_tree", 413, 8, band="[0, -1, 18, 60, 0]")
        + land.scattered("oak_moss", 414, 4, rect="Rect2(-40, -290, 28, 40)")
        + land.ground_cover(420)
        + land.yard(440, 14, -110, 36, 30, 10, ("barrel", "barrel", "crate", "trash_can"))
        + land.yard(441, -58, -340, 44, 34, 10)
        + land.mailboxes(442, 20, 200))
r.landscape(LAND, life="woods", seed_value=4, road=False)
r.ambience = "amb_woods"  # night bed (tools/make_ambience.py)
r.write(sys.argv[1])
