"""Generates scenes/night_01.tscn: NIGHT 1 - THE NIGHT THEY FELL.
Gus's farm during the meteor shower. Tin cans on the fence, a meteor in the
yard, seeds cracking open, the first pod people in the corn, the barn, Old
Bessie the runaway tractor, a near miss on the road, and the big crater in
the north pasture where the seeds take to the wind."""
import sys
from reel_kit import *

r = Reel("Night01", title="NIGHT 1: THE NIGHT THEY FELL", subtitle="COTTON HOLLOW, GEORGIA - THE NIGHT BEFORE",
         end_line="END OF NIGHT 1 - NEXT: THE COTTON FIELD", next_reel="res://scenes/night_02.tscn", music="m_farm")
r.sky = dict(top=(0.02, 0.025, 0.07), horizon=(0.2, 0.21, 0.3), ground=(0.08, 0.08, 0.12))
r.ground = dict(color=(0.26, 0.27, 0.23), size=(700, 800), center=(0, 0, -200))
P = Curve([(0, Y, 10), (0, Y, -20), (-3, Y, -55), (-2, Y, -95), (5, Y, -135), (9, Y, -175), (5, Y, -215),
           (-5, Y, -255), (-9, Y, -295), (-4, Y, -335), (0, Y, -362), (0, Y, -378)])
r.path = P
D = lambda x, z: P.d_of((x, Y, z))

STRIKE1 = (-10, 0, -40)
BARN = (15, 0, -140)
TRACTOR = (-24, 2.0, -200)
STRIKE2 = (7, 0, -268)
CRATER = (0, 0, -402)

# --- Opening: the porch, the shower, the cans. ----------------------------
r.say(0.5, GUS, "Lookit that sky, friend! Shootin' stars clear to the horizon!", max_wait=20)
r.say(0.5, GUS, "June'll be back from the church supper by ten. She'll be sore she missed this.", max_wait=20)
r.say(0.5, GUS, "Since you're stayin' the week, let's see if you can shoot. Knock them cans off the fence!", max_wait=20)
r.call(2, "CanRange", "start")
# A meteor comes down by the hen house.
r.look(4, "Strike1")
r.call(4, "Strike1", "play")
r.say(4, GUS, "WHOA! Did you see that?! It came down right by the hen house!", 1.6, max_wait=6)
r.say(5, CROSS, "This is Dr. Harlan Cross at the agricultural station. If you're near the fallen meteors - stay back from them!", max_wait=20)
r.say(6, GUS, "Little late for that, Doc. Let's go have a look.", max_wait=20)
r.look_reset(8)
d1 = D(-3, -30)
r.look(d1, "Strike1")
r.stop(d1, 1, hold=3)
r.say(d1, CROSS, "Those aren't rocks... they're SEEDS. Shoot them before they open!", 2.5, max_wait=12)
r.look_reset(d1 + 0.5)
for i, (dx, dz, dl) in enumerate([(-2.5, 2.0, 0.0), (2.6, 1.0, 1.0), (-1.0, -2.8, 2.0), (3.0, -2.0, 3.2)]):
    r.sp(1, (STRIKE1[0] + dx, 0, STRIKE1[2] + dz), dl, "burrow")

# --- The yard and the corn: the first pod people. -------------------------
r.spawn(D(-3, -62), 2)
r.say(D(-3, -60), GUS, "Somethin's standin' up in the corn... that ain't no scarecrow.", max_wait=6)
r.say(D(-3, -72), CROSS, "Aim for the head! That's where the pod takes root!", voice=4, max_wait=6)
r.say(D(-2, -80), GUS, "Gettin' hairy? Point that thing at the floor to duck behind my tailgate - raise it to pop back up!", max_wait=8)
r.stop(D(-2, -84), 2, hold=2)
for (x, z, dl) in [(-6, -96, 0.0), (5, -100, 1.0), (0, -106, 2.2)]:
    r.sp(2, (x, 0, z), dl)
for (x, z, dl) in [(-6, -95, 0.5), (4, -95, 2.0)]:
    r.sp(2, (x, 0, z), dl, "burrow")

# --- The barn. -------------------------------------------------------------
db = D(5, -127)
r.look(db, "BarnDoor")
r.stop(db, 3, hold=4)
r.say(db, GUS, "Somethin's bangin' around in my barn...", 0.3, max_wait=6)
r.call(db, "Barn", "burst_open", delay=2.0)
r.say(db, GUS, "Here they come! Give 'em what for!", 2.4, max_wait=6)
r.look_reset(db + 0.5)
for i, dl in enumerate([2.2, 3.0, 4.0, 5.2, 6.4]):
    r.sp(3, (BARN[0] - 3.0, 0, BARN[2] + (i % 3 - 1) * 1.2), dl)
for (x, z, dl) in [(7, -133, 1.0), (6, -139, 3.0)]:
    r.sp(3, (x, 0, z), dl, "burrow")
r.call(db + 4, ".", "drop_speed_loader")

# --- Old Bessie on the hill. ----------------------------------------------
dt = D(9, -178)
r.look(dt, "TractorLook")
r.stop(dt, 4, hold=4)
r.say(dt, CROSS, "There's a whole crowd of them on the road ahead!", 0.4, max_wait=6)
r.call(dt, "Tractor", "start_hint")
r.look_reset(dt + 0.5)
for (x, z, dl) in [(-2, -199, 0.0), (2, -201, 0.6), (5, -198, 1.2), (0, -202, 1.8), (-4, -200, 2.4), (3, -203, 3.0)]:
    r.sp(4, (x, 0, z), dl, speed=0.7)
for (x, z, dl) in [(8, -190, 4.5), (-6, -188, 6.0)]:
    r.sp(4, (x, 0, z), dl)

# --- A near miss on the road. ---------------------------------------------
dm = D(-3, -243)
r.look(dm, "Strike2")
r.call(dm, "Strike2", "play")
r.speed_at(dm, 1.2)
r.say(dm, GUS, "INCOMIN'!", 0.4, max_wait=3)
r.say(dm, GUS, "WHOA! That one near took my fender off!", 2.2, max_wait=5)
r.spawn(dm, 5)
r.look_reset(dm + 6)
r.speed_at(dm + 7, 5)
for (dx, dz, dl) in [(-2.5, 1.5, 2.6), (2.0, -2.5, 3.4), (-1.0, -3.2, 4.2)]:
    r.sp(5, (STRIKE2[0] + dx, 0, STRIKE2[2] + dz), dl, "burrow")

# --- The north pasture. ----------------------------------------------------
r.say(D(-8, -282), CROSS, "Every one of those seeds is growing. Head for the big crater - that's where they're coming from.", max_wait=6)
dn = D(-9, -296)
r.stop(dn, 6, hold=4)
r.say(dn, GUS, "That's the Dawson boys! Shoot the ones chasin' 'em - don't hit the boys!", 0.6, max_wait=6)
for i, (x, dl) in enumerate([(-12, 0.0), (-4, 2.5), (-8, 5.0)]):
    r.sp(6, (x, 0, -312 - i), dl, folk=True, chaser="grunt", gap=3.2, side=-1.0 if i % 2 == 0 else 1.0)
for (x, z, dl) in [(-20, -310, 1.0), (8, -314, 2.0), (-16, -320, 3.5), (6, -322, 5.0)]:
    r.sp(6, (x, 0, z), dl)
r.call(D(-6, -310), ".", "drop_first_aid")
dc = D(0, -368)
r.look(dc, "CraterLook")
r.stop(dc, 7, hold=5)
r.say(dc, GUS, "Lord almighty... look at the size of that thing.", 0.3, max_wait=6)
r.say(dc, CROSS, "They're climbing out of the crater! Hold them back!", 2.0, max_wait=8)
for (x, z, dl) in [(-6, -390, 0.0), (6, -391, 0.8), (-9, -386, 1.6), (9, -387, 2.4), (-3, -389, 3.6), (4, -388, 4.6)]:
    r.sp(7, (x, 0, z), dl)
r.sp(7, (0, 0, -392), 2.0, size=1.8)
for (x, z) in [(-4, -380), (4, -381), (-6, -381), (6, -380)]:
    r.sp(7, (x, 0, z), 0.5, "burrow")
r.call(dc + 1, "Crater", "finale")
r.ev(999, "END")

# --- Set dressing. -----------------------------------------------------------
r.node("Sky", "res://scenery/meteor_sky.gd", (0, 0, 0), props={"rate": "1.8"})
r.node("Farmhouse", "res://scenery/farmhouse.gd", (-15, 0, 2), ry=90)
r.node("CanRange", "res://scenery/can_range.gd", (3.2, 0, -10), ry=-20)
r.node("Strike1", "res://scenery/meteor_strike.gd", STRIKE1)
r.node("HenHouse", "res://scenery/storefront.gd", (-17, 0, -66), ry=90, props={"sign_text": '""', "size": "Vector3(7, 3.2, 5)", "tone": 0.75, "awning": "false", "lit_windows": "false"})
r.node("Windmill", "res://scenery/windmill.gd", (14, 0, -82), ry=-60)
r.node("Barn", "res://scenery/barn.gd", BARN, ry=180)
r.node("Tractor", "res://scenery/runaway_tractor.gd", TRACTOR, ry=-90, props={"roll_distance": "28.0", "drop": "2.0"})
r.node("Strike2", "res://scenery/meteor_strike.gd", STRIKE2, props={"from_offset": "Vector3(30, 60, -50)", "crater_radius": "3.0"})
r.node("Crater", "res://scenery/meteor_crater.gd", CRATER)
# The land: woods, the corn, a cotton patch, the pecan grove, fences.
# (scenery/landscape.gd; tall plants stay out of every sight line.)
LAND = [
    {"piece": "corn_stalk", "rect": "Rect2(-45, -120, 90, 72)", "rows": "[1.6, 0.9, 0]", "clear": 5.5, "scale": "[0.85, 1.15]", "seed": 11},
    {"piece": "cotton_plant", "rect": "Rect2(-60, -172, 120, 22)", "rows": "[1.8, 0.8, 0]", "clear": 5.0, "seed": 5},
    {"piece": "pecan", "rect": "Rect2(-72, -42, 44, 38)", "rows": "[9, 9, 8]", "scale": "[0.9, 1.1]", "clear": 10.0, "seed": 21},
    {"piece": "oak_moss", "rect": "Rect2(-50, 4, 30, 30)", "count": 2, "clear": 14.0, "seed": 22},
    {"piece": "oak_moss", "rect": "Rect2(26, -170, 30, 50)", "count": 3, "clear": 14.0, "seed": 23},
    {"piece": "magnolia", "rect": "Rect2(-34, 0, 12, 18)", "count": 1, "clear": 8.0, "seed": 24},
    {"piece": "pine_loblolly", "band": "[0, -1, 50, 200, 0]", "density": 0.55, "scale": "[0.8, 1.3]", "seed": 30},
    {"piece": ["pine_young", "pine_loblolly"], "band": "[0, -1, 34, 70, 0]", "density": 0.35, "seed": 31},
    {"piece": "dead_tree", "band": "[240, -1, 20, 70, 0]", "count": 9, "seed": 32},
    {"piece": ["kudzu_mound", "kudzu_figure", "kudzu_figure", "kudzu_giant"], "band": "[185, 335, 16, 40, -1]", "count": 16, "clear": 14.0, "seed": 33},
    {"piece": ["kudzu_mound", "kudzu_figure"], "band": "[200, 330, 18, 36, 1]", "count": 6, "clear": 14.0, "seed": 34},
    {"piece": "grass_tuft", "band": "[0, -1, 3, 160, 0]", "density": 6.0, "scale": "[0.6, 1.0]", "seed": 40},
    {"piece": "tall_grass", "band": "[0, -1, 4.5, 12, 0]", "density": 4.0, "seed": 41},
    {"piece": "tall_grass", "band": "[0, -1, 30, 60, 0]", "density": 1.5, "seed": 42},
    {"piece": ["rock", "rock", "rock_big"], "band": "[0, -1, 6, 90, 0]", "density": 0.12, "seed": 43},
    {"piece": "stump", "band": "[0, -1, 28, 55, 0]", "density": 0.06, "seed": 44},
    {"piece": "shrub", "band": "[0, -1, 14, 50, 0]", "density": 0.25, "seed": 45},
    {"piece": "hay_bale", "rect": "Rect2(22, -128, 16, 14)", "count": 7, "clear": 6.0, "seed": 46},
    {"piece": "fence_rail", "line": "[20, 230, 6.5, 0, 4.0]", "keep": 0.8, "seed": 47},
    {"piece": "telephone_pole", "line": "[30, -1, 8.5, 1, 38.0]", "seed": 48},
]
def gd(v):
    if isinstance(v, dict): return "{" + ", ".join('"%s": %s' % (k, gd(x)) for k, x in v.items()) + "}"
    if isinstance(v, list): return "[" + ", ".join(gd(x) for x in v) + "]"
    if isinstance(v, (int, float)): return "%g" % v
    return v if v[:1] in "[" or v.startswith("Rect2") else '"%s"' % v
r.node("Landscape", "res://scenery/landscape.gd", (0, 0, 0), props={"seed_value": 7, "zones": "Array[Dictionary](%s)" % gd(LAND)})
r.look_target("Strike1", (STRIKE1[0], 1.2, STRIKE1[2]))
r.look_target("BarnDoor", (BARN[0] - 4.5, 1.8, BARN[2]))
r.look_target("TractorLook", (-6, 1.6, -199))
r.look_target("Strike2", (STRIKE2[0], 1.0, STRIKE2[2]))
r.look_target("CraterLook", (0, 1.6, -392))

print("NIGHT 1 length %.1f  strike1 %.1f barn %.1f tractor %.1f miss %.1f crater %.1f" % (P.total, d1, db, dt, dm, dc))
r.write(sys.argv[1])
