"""Generates scenes/night_06.tscn: NIGHT 6 - THE COTTON MILL.
The mill yard (mill hands, some of them pods), then inside: cocoons with
people in them, the boiler, up the cotton belt to the catwalk over the
nursery vats, and down into the vat room where the Pod Mother grows."""
import sys
from reel_kit import *
import land

r = Reel("Night06", title="NIGHT 6: THE COTTON MILL", subtitle="WHERE THEY GROW",
         end_line="END OF NIGHT 6 - NEXT: THE COUNTY FAIR", next_reel="res://scenes/night_07.tscn", music="m_mill",
         extra={"story_faces": '{"pastor": 7}'})
r.ground = dict(color=(0.23, 0.22, 0.2), size=(600, 900), center=(0, 0, -250))
CW = 10.2  # camera height on the catwalk
P = Curve([(0, Y, 10), (0, Y, -40), (3, Y, -80), (0, Y, -108), (0, Y, -130), (0, Y, -172),
           (0, CW, -206), (0, CW, -252), (0, Y, -272), (0, Y, -276)])
r.path = P
D = lambda x, y, z: P.d_of((x, y, z))
MILL_Z = -120.0
MOTHER = (0, 0, -291)

# --- The mill yard. ----------------------------------------------------------
r.say(0.5, GUS, "The Hollow Mill... shut down since '49. So why's that smokestack runnin'?", max_wait=20)
r.say(0.5, CROSS, "This is where they're coming from, Gus. Whatever is growing them - it's in there.", max_wait=20)
r.spawn(10, 1)
for (x, z, dl) in [(-7, -40, 0.0), (6, -44, 1.0), (-4, -52, 2.0), (8, -56, 3.0), (-8, -60, 4.0)]:
    r.sp(1, (x, 0, z), dl)
r.say(24, GUS, "They're loadin' somethin' onto them trucks...", max_wait=6)
dy = D(2, Y, -66)
r.stop(dy, 2, hold=4)
r.say(dy, GUS, "Mill hands! ...Some of 'em, anyhow.", 0.4, max_wait=6)
r.sp(2, (-4, 0, -84), 0.5, folk=True, chaser="grunt", gap=3.0, side=-1.0)
r.sp(2, (5, 0, -86), 3.0, folk=True, chaser="grunt", gap=3.0, side=1.0)
r.sp(2, (1, 0, -88), 5.0, impostor=True)
r.sp(2, (-2, 0, -90), 8.5, impostor=True)
for (x, z, dl) in [(-8, -80, 1.5), (9, -82, 4.0), (0, -92, 7.0)]:
    r.sp(2, (x, 0, z), dl)
r.sp(2, (6, 0, -90), 6.0, "splitter")
for i in range(len(r.spawners)):
    if r.spawners[i]["wave"] == 2 and r.spawners[i]["folk"]:
        r.spawners[i]["outfit"] = 5
r.say(D(0, Y, -104), GUS, "Doors wide open... like they're expectin' us.", max_wait=6)
r.speed_at(D(0, Y, -112), 3.0, "creak", -6)

# --- Inside: the cocoons. ------------------------------------------------------
dc = D(0, Y, -131)
r.stop(dc, 3, hold=9)
r.say(dc, CROSS, "Those cocoons - there are people inside them! Cut them loose!", 0.6, max_wait=8)
r.say(dc, GUS, "June? JUNE? ...Cut 'em all open, friend. Every one.", 4.0, max_wait=8)
for (x, z, dl) in [(-4, -146, 0.5), (5, -148, 1.5), (-2, -152, 3.0), (3, -144, 4.5)]:
    r.sp(3, (x, 0, z), dl)
for (x, z) in [(-1.5, -142), (2.0, -150)]:
    r.sp(3, (x, 12.5, z), 0.0, "dropper")
r.sp(3, (-5, 0, -142), 1.0, "burrow")

# --- The boiler. ---------------------------------------------------------------
db = D(0, Y, -150)
r.look(db, "BoilerLook")
r.stop(db, 4, hold=4)
r.call(db, "Boiler", "start_hint")
r.look_reset(db + 0.5)
for (x, z, dl) in [(6, -158, 0.0), (8, -164, 0.8), (5, -166, 1.6), (9, -158, 2.4), (4, -161, 3.4), (-3, -160, 4.4)]:
    r.sp(4, (x, 0, z), dl)
r.call(db + 3, ".", "drop_speed_loader")

# --- Up the cotton belt. -------------------------------------------------------
du = D(0, Y, -170)
r.speed_at(du, 2.6, "lift", -3)
r.say(du, GUS, "Up the cotton belt! Hang on!", max_wait=4)
r.spawn(du + 2, 5)
r.say(du + 6, CROSS, "Spore pods in the rafters!", max_wait=4)
for (x, z, dl) in [(-6, -192, 0.0), (6, -198, 1.2), (-6, -206, 2.4), (6, -214, 3.6)]:
    r.sp(5, (x, 13.5, z), dl, "spit")

# --- The catwalk over the nursery. --------------------------------------------
dw = D(0, CW, -226)
r.speed_at(D(0, CW, -207), 3.0)
r.say(D(0, CW, -210), CROSS, "Look down... every one of those vats is a person they're copying.", max_wait=6)
r.stop(dw, 6, hold=4)
r.say(dw, GUS, "Comin' up the ladders!", 0.5, max_wait=5)
for (x, z, dl) in [(0, -238, 0.0), (1, -244, 1.0), (-1, -248, 2.2), (0, -241, 3.6), (1, -250, 4.8)]:
    r.sp(6, (x, 8.0, z), dl)
for (x, z, dl) in [(-6, -236, 1.5), (6, -244, 3.0)]:
    r.sp(6, (x, 13.5, z), dl, "spit")
r.sp(6, (-6, 0, -246), 1.0, "caller")
r.call(dw + 2, ".", "drop_bug_bomb")

# --- The vat room: the Pod Mother. --------------------------------------------
r.speed_at(D(0, CW, -253), 3.5)
r.call(D(0, 6, -262), ".", "drop_first_aid")
dm = D(0, Y, -275)
r.look(dm, "MotherLook")
r.stop(dm, 7, hold=6)
r.say(dm, GUS, "Lord... it's the mama of 'em all.", 1.0, max_wait=6)
r.say(dm, CROSS, "Her husk is too tough! Shoot the sacs when they open!", 4.5, max_wait=8)
r.sp(7, MOTHER, 1.5, "mother")
r.call(dm + 0.5, "Mill", "ending")
r.ev(999, "END")

# --- Set dressing. -------------------------------------------------------------
r.node("Mill", "res://scenery/cotton_mill.gd", (0, 0, MILL_Z), props={"look_beyond": 'NodePath("../Fair")'})
r.node("Boiler", "res://scenery/boiler.gd", (9, 0, -164), ry=-90)
for i, (x, z) in enumerate([(-5, -140), (4.5, -142), (-3.5, -150), (5.5, -152)]):
    r.node("Cocoon%d" % i, "res://scenery/cocoon.gd", (x, 13.5, z), props={"hang": 8.0, "outfit": 7 if i == 1 else -1})
r.node("Fair", "res://scenery/fair_glimpse.gd", (0, 0, -720))
for i, (x, z, ry) in enumerate([(-10, -30, 15), (11, -48, -20), (-12, -70, 80)]):
    r.node("Truck%d" % i, "res://scenery/gas_pump.gd", (x, 0, z), ry=ry, props={"truck": "true", "blast_radius": "7.0", "label_text": '"HOLLOW MILL"'})
for i, (x, z) in enumerate([(-14, -20), (-16, -36), (13, -60), (15, -76), (-15, -96), (14, -100)]):
    r.box("Bales%d" % i, (3.2, 2.4, 2.2), (x, 1.2, z), (0.82, 0.82, 0.78), ry=i * 17)
for i, z in enumerate(range(0, -110, 26)):
    r.node("Pole%d" % i, "res://scenery/roadside.gd", (-9, 0, z), props={"kind": '"pole"'})
r.look_target("BoilerLook", (8, 2.5, -162))
r.look_target("MotherLook", (0, 4.2, -291))

print("NIGHT 5 length %.1f  yard %.1f cocoons %.1f boiler %.1f catwalk %.1f mother %.1f" % (P.total, dy, dc, db, dw, dm))
# --- Mill country (scenery/landscape.gd). ---------------------------------------
LAND = (land.woods(600, near=40, far=200, density=0.5)
        + land.kudzu(610, 40, 200, side=-1, count=16, near=18, far=38)
        + land.kudzu(611, 40, 200, side=1, count=14, near=18, far=38)
        + land.scattered("pecan", 612, 10, rect="Rect2(-60, -60, 30, 50)", clear=20.0)
        + land.fence(613, 0, 100, offset=19.0)
        + land.ground_cover(620)
        + land.yard(640, 0, -120, 70, 70, 18, ("barrel", "crate", "cotton_bale", "cotton_bale", "barrel")))
r.landscape(LAND, life="woods", seed_value=6, road=False)
r.ambience = "amb_woods"  # night bed (tools/make_ambience.py)
r.write(sys.argv[1])
