"""Generates scenes/night_03.tscn: NIGHT 3 - THE CREEK.
The saucer let them go in the creek bottoms - and kept Gus's truck. Down
Pruitt's Creek in old man Pruitt's johnboat: pod hounds running the banks,
a flock of pod crows, a logjam, droppers in the cypress limbs, under the
covered bridge, the rapids, stuck on a sandbar with a caller, and the
Route 9 bridge where Hollow Dairy's milk truck sits with the keys in it."""
import math, random, sys
from reel_kit import *
import land

random.seed(3)
BY = 1.6  # camera height in the boat
r = Reel("Night03", title="NIGHT 3: THE CREEK", subtitle="DOWN PRUITT'S CREEK",
         end_line="END OF NIGHT 3 - NEXT: THE SHERIFF'S OFFICE", next_reel="res://scenes/night_04.tscn",
         music="m_creek", speed=6.0)
r.sky = dict(top=(0.02, 0.025, 0.06), horizon=(0.1, 0.12, 0.16), ground=(0.08, 0.09, 0.1))
r.ground = dict(color=(0.08, 0.09, 0.11), size=(700, 900), center=(0, 0, -300))
r.fog = 0.012
r.fog_color = (0.1, 0.11, 0.13)
P = Curve([(0, BY, 10), (0, BY, -40), (10, BY, -90), (4, BY, -140), (-10, BY, -190), (-6, BY, -240), (8, BY, -290),
           (14, BY, -340), (4, BY, -390), (-8, BY, -440), (-4, BY, -490), (6, BY, -540), (4, BY, -585), (0, BY, -612)])
r.path = P
BANK = 0.5  # top of the banks


def bank(d, side, ahead=0.0):
    return P.at(d, side, ahead, BANK)


def water(d, side, ahead=0.0):
    return P.at(d, side, ahead, 0.0)


# --- The creek bottoms. -------------------------------------------------------
r.say(0.5, GUS, "It let us go... dropped us smack in Pruitt's Creek. And it KEPT MY TRUCK!", max_wait=20)
r.say(0.5, CROSS, "Gus? Gus, come in! Where are you?", max_wait=20)
r.say(0.5, GUS, "Creek bottoms, Doc. Old Pruitt's johnboat's tied up here - we'll ride the current down to the Route 9 bridge.", max_wait=20)
r.spawn(24, 1)
for i, (side, dl) in enumerate([(-9, 0.0), (9, 1.5), (-9, 3.0)]):
    r.sp(1, bank(40 + i * 10, side), dl, "hound")
for (side, dl) in [(-3, 1.0), (3, 2.5)]:
    r.sp(1, water(55, side), dl)
r.call(70, ".", "drop_speed_loader")
r.spawn(110, 2)
for i in range(6):
    r.sp(2, P.ahead(150 + i * 5, (-5, 5, -2, 2, -7, 7)[i], 0, 3.0 + (i % 3)), i * 0.4, "crow")

# --- The logjam. -----------------------------------------------------------------
dj = 176.0
r.stop(dj, 3, hold=3)
r.call(dj, "Logjam", "start_hint")
r.call(dj + 0.3, "Logjam", "hold_until_broken")
for (side, ahead, dl) in [(-2, 12, 0.0), (2, 12.5, 0.8), (0, 13, 1.6), (-3, 12, 2.6)]:
    p = P.at(dj, side, ahead, 0.9)
    r.sp(3, p, dl)
for (side, dl) in [(-9, 1.2), (9, 2.4)]:
    r.sp(3, bank(dj + 8, side), dl, "hound")

# --- Droppers in the cypress limbs. -------------------------------------------
r.say(dj + 30, CROSS, "Gus, the trees - something's moving in the branches!", max_wait=5)
r.spawn(dj + 34, 4)
DROPS = [(dj + 58, -2.5), (dj + 72, 2.5), (dj + 88, -2.0), (dj + 100, 2.2)]
for i, (dd, side) in enumerate(DROPS):
    r.sp(4, P.at(dd, side, 0, 6.2), 0.0, "dropper")

# --- Pruitt's Crossing: the covered bridge. ------------------------------------
dbr = 330.0
r.spawn(dbr - 30, 5)
r.say(dbr - 25, GUS, "Pruitt's Crossing... duck your head!", max_wait=4)
for (side, dl) in [(-1.5, 0.0), (1.5, 0.0)]:
    r.sp(5, P.at(dbr, side, 0, 4.4), dl, "dropper")
for (side, dl) in [(-9, 0.5), (9, 1.5), (-9, 3.0)]:
    r.sp(5, bank(dbr + 12, side), dl)

# --- The rapids. ---------------------------------------------------------------
dra = 372.0
r.speed_at(dra, 11.0, "rush", -2)
r.say(dra, GUS, "Rapids! Hold on to somethin'!", max_wait=3)
r.say(dra + 40, GUS, "Is that... that's June's hymnal. Floatin' in the creek.", max_wait=6)
r.say(dra + 40, GUS, "Keep shootin', friend. Just keep shootin'.", 3.5, max_wait=8)
r.spawn(dra + 2, 6)
for i, (side, dl) in enumerate([(-9, 0.0), (9, 0.6), (-9, 1.6), (9, 2.4)]):
    r.sp(6, bank(dra + 20 + i * 8, side), dl, "hound", speed=12.0)
for i in range(4):
    r.sp(6, P.ahead(dra + 60 + i * 6, (-4, 4, -6, 6)[i], 0, 3.5), 1.0 + i * 0.5, "crow")
r.speed_at(dra + 75, 6.0)

# --- Stuck on the sandbar: the caller. ----------------------------------------
dsb = 470.0
r.call(dsb - 8, ".", "drop_first_aid")
r.stop(dsb, 7, hold=4)
r.say(dsb, GUS, "We're hung up on a sandbar!", 0.3, max_wait=5)
r.sp(7, P.at(dsb, 3, 14, 0.4), 0.8, "caller")
for (side, ahead, dl) in [(-4, 13, 1.5), (5, 15, 3.0), (-6, 15, 4.5)]:
    r.sp(7, P.at(dsb, side, ahead, 0.0), dl)
r.sp(7, P.at(dsb, -2, 9, 0.0), 2.0, "burrow")
r.say(dsb + 1, GUS, "Shoved her off! Go, go!", max_wait=3)

# --- The Route 9 bridge. --------------------------------------------------------
dend = P.total - 2.0
r.stop(dend - 4, 8, hold=4)
r.say(dend - 4, CROSS, "That's the Route 9 bridge ahead - they're all over it!", 0.3, max_wait=6)
for (side, ahead, y, dl) in [(-4, 16, 5.0, 0.0), (2, 16, 5.0, 0.8), (6, 16, 5.0, 1.6), (-8, 10, BANK, 1.0), (8, 9, BANK, 2.2), (0, 14, 0.0, 3.0)]:
    r.sp(8, P.at(dend - 4, side, ahead, y), dl)
for (side, ahead, dl) in [(-9, 6, 1.4), (9, 7, 2.8)]:
    r.sp(8, P.at(dend - 4, side, ahead, BANK), dl, "hound")
r.call(dend - 3.5, "MilkTruck", "finale")
r.ev(999, "END")

# --- Set dressing. -----------------------------------------------------------------
r.runner_child("Boat", "res://scenery/johnboat.gd")
# Banks and trees along both sides.
k = 0
d = 0.0
while d < P.total + 20:
    p, fw, rt = P.frame(min(d, P.total))
    ry = math.degrees(math.atan2(fw[0], fw[2]))
    for side in (-1, 1):
        c = add(p, rt, side * 11.5)
        r.box("Bank%d" % k, (8.0, 1.0, 13.5), (c[0], 0.0, c[2]), (0.22, 0.2, 0.17), ry=ry)
        k += 1
    d += 12.0
tree_spots = []
d = 8.0
while d < P.total:
    for side in (-1, 1):
        if random.random() < 0.7:
            tree_spots.append((d + random.uniform(-4, 4), side * random.uniform(10.5, 14), 0.0))
    d += 14.0
for (dd, side) in DROPS:
    tree_spots.append((dd, (8.0 if side > 0 else -8.0), 6.0))
for i, (dd, side, br) in enumerate(tree_spots):
    p, fw, rt = P.frame(min(dd, P.total))
    pos = add(p, rt, side)
    s = 1 if side > 0 else -1
    xdir = rt if s > 0 else [-rt[0], 0, -rt[2]]   # local +X points away from the water
    ry = math.degrees(math.atan2(-xdir[2], xdir[0]))
    props = {"height": "%g" % (random.uniform(8, 12) if br == 0 else 8.3)}
    if br:
        props["branch"] = "%g" % (abs(side) - 0.5)
    r.node("Tree%d" % i, "res://scenery/tree.gd", (pos[0], 0, pos[2]), ry=ry, props=props)
jp, jfw, jrt = P.frame(dj + 14)
r.node("Logjam", "res://scenery/logjam.gd", (jp[0], 0, jp[2]), ry=math.degrees(math.atan2(jfw[0], jfw[2])), props={"width": "20.0"})
bp, bfw, brt = P.frame(dbr)
r.node("CoveredBridge", "res://scenery/covered_bridge.gd", (bp[0], 0, bp[2]), ry=math.degrees(math.atan2(bfw[0], bfw[2])))
# Route 9 bridge and the milk truck on the near bank.
ep, efw, ert = P.frame(dend - 4)
far = add(ep, efw, 16)
r.box("Route9Deck", (36, 0.8, 7), (far[0], 4.6, far[2]), (0.45, 0.45, 0.45), ry=math.degrees(math.atan2(efw[0], efw[2])) + 90)
for s in (-1, 1):
    pier = add(far, ert, s * 6)
    r.box("Route9Pier%d" % (s + 1), (1.4, 4.6, 6), (pier[0], 2.3, pier[2]), (0.4, 0.4, 0.4), ry=math.degrees(math.atan2(efw[0], efw[2])) + 90)
truck = add(add(ep, ert, 9.5), efw, 7)
r.node("MilkTruck", "res://scenery/milk_truck.gd", (truck[0], BANK, truck[2]), ry=math.degrees(math.atan2(efw[0], efw[2])) + 180 + 25)
r.node("Sandbar", "res://scenery/roadside.gd", P.at(dsb, 6, 20, 0), props={"kind": '"sign"', "text": '"NO\\nFISHING"'})
r.box("SandbarMound", (9, 0.5, 6), P.at(dsb, 3, 14, 0.1), (0.4, 0.37, 0.32))

print("NIGHT 3 length %.1f  logjam %.1f bridge %.1f rapids %.1f sandbar %.1f end %.1f" % (P.total, dj, dbr, dra, dsb, dend))
# --- The land beyond the banks (scenery/landscape.gd). -------------------------
LAND = (land.woods(300, near=40, far=200, density=0.5)
        + [{"piece": "cattail", "band": "[0, -1, 6.6, 7.6, 0]", "density": 9.0, "clear": 6.2, "over": True, "seed": 310},
           {"piece": "oak_moss", "band": "[0, -1, 18, 40, 0]", "count": 34, "clear": 17.0, "seed": 311},
           {"piece": "dead_tree", "band": "[0, -1, 16, 60, 0]", "count": 12, "clear": 16.0, "seed": 312}]
        + land.kudzu(313, 120, 300, side=1, count=12, near=18, far=40)
        + land.ground_cover(320, near=9, far=160, verge=(16, 22)))
r.landscape(LAND, life="creek", seed_value=3, road=False, water_width=7.6, water_color=land.color(*r.ground["color"]), flat_radius=34.0)
r.ambience = "amb_creek"  # night bed (tools/make_ambience.py)
r.write(sys.argv[1])
