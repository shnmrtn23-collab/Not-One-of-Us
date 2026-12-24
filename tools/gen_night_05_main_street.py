"""Generates scenes/night_05.tscn: NIGHT 5 - MAIN STREET (night in Cotton Hollow).
Two routes fork at the end of Main Street: LONG (past the depot) and SHORT
(through the silo yard, if the padlock is shot). They share the start and the
town-square finale."""
import math, sys
import land

Y = 2.2
def norm(v):
    l = math.sqrt(sum(c*c for c in v)); return [c/l for c in v]
def sub(a, b): return [a[i]-b[i] for i in range(3)]
def dist(a, b): return math.sqrt(sum((a[i]-b[i])**2 for i in range(3)))
def add(p, v, s): return [p[k]+v[k]*s for k in range(3)]
def cross(a, b): return [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]]
def R(p): return tuple(round(c, 2) for c in p)
f = lambda v: ", ".join(("%g" % x) for x in v)

class Curve:
    def __init__(self, xz):
        self.P = [[x, Y, z] for (x, z) in xz]
        P = self.P; pts = []
        for i, p in enumerate(P):
            if i == 0 or i == len(P)-1:
                inn = [0, 0, 0]; out = [0, 0, 0]
            else:
                d = norm(sub(P[i+1], P[i-1])); h = 0.35*min(dist(P[i], P[i-1]), dist(P[i], P[i+1]))
                inn = [-c*h for c in d]; out = [c*h for c in d]
            pts += inn + out + p
        self.pts = pts
        def bez(p0, p1, p2, p3, u): return [(1-u)**3*p0[i]+3*(1-u)**2*u*p1[i]+3*(1-u)*u*u*p2[i]+u**3*p3[i] for i in range(3)]
        S = []
        for i in range(len(P)-1):
            o_out = pts[i*9+3:i*9+6]; o_in = pts[(i+1)*9:(i+1)*9+3]
            p0 = P[i]; p3 = P[i+1]; p1 = [p0[k]+o_out[k] for k in range(3)]; p2 = [p3[k]+o_in[k] for k in range(3)]
            for j in range(200): S.append(bez(p0, p1, p2, p3, j/200))
        S.append(P[-1])
        acc = [0.0]
        for i in range(1, len(S)): acc.append(acc[-1]+dist(S[i], S[i-1]))
        self.S = S; self.acc = acc; self.total = acc[-1]
    def _i(self, d):
        lo, hi = 0, len(self.acc)-1
        while lo < hi:
            m = (lo+hi)//2
            if self.acc[m] < d: lo = m+1
            else: hi = m
        return lo
    def frame(self, d):
        i = self._i(d); S = self.S
        a = S[max(i-1, 0)]; b = S[min(i+1, len(S)-1)]
        fwd = norm([b[0]-a[0], 0, b[2]-a[2]]); right = [-fwd[2], 0, fwd[0]]
        return [S[i][0], 0, S[i][2]], fwd, right
    def at(self, d, side, ahead=0.0):
        p, fw, rt = self.frame(d)
        return R(add(add(p, rt, side), fw, ahead))
    def d_of(self, pt):
        i = min(range(len(self.S)), key=lambda k: (self.S[k][0]-pt[0])**2+(self.S[k][2]-pt[2])**2)
        return round(self.acc[i], 1)
    def res(self, rid):
        return '[sub_resource type="Curve3D" id="%s"]\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d\n' % (rid, f(self.pts), ", ".join("0" for _ in self.P), len(self.P))

PRE = [(0, 0), (0, -40), (0, -80), (0, -120), (0, -160), (0, -178)]
TAIL = [(0, -335), (0, -365), (0, -395), (0, -425)]
LONG = Curve(PRE + [(-12, -196), (-40, -208), (-72, -214), (-94, -232), (-92, -264), (-68, -286), (-34, -298), (-6, -308)] + TAIL)
SHORT = Curve(PRE + [(0, -205), (0, -240), (0, -275), (0, -306)] + TAIL)
D_BRANCH = 158.0
D_MERGE_LONG = LONG.d_of((0, 0, -366))

def basis_rows(ry):
    c, s = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    return [c, 0, s, 0, 1, 0, -s, 0, c]
def T(o, ry=0): return "Transform3D(%s, %s)" % (f(basis_rows(ry)), f(o))
def TB(o, X, Y_, Z):
    rows = [X[0], Y_[0], Z[0], X[1], Y_[1], Z[1], X[2], Y_[2], Z[2]]
    return "Transform3D(%s, %s)" % (f(rows), f(o))
def facing(o, z_dir):
    """Transform at o whose local +Z points along z_dir (flattened)."""
    Z = norm([z_dir[0], 0, z_dir[2]]); Yv = [0, 1, 0]; X = cross(Yv, Z)
    return TB(R(o), X, Yv, Z)

# ---- events ------------------------------------------------------------
K = dict(SPAWN_WAVE=0, STOP_UNTIL_CLEAR=1, LOOK_AT=2, LOOK_RESET=3, SET_SPEED=4, END=5, SAY=6, CALL=7, BRANCH=8)
ROUTE = dict(BOTH=0, LONG=1, SHORT=2)
def q(t): return '"%s"' % t.replace('\\', '\\\\').replace('"', '\\"')
CROSS = "DR. CROSS"; GUS = "GUS"; MABEL = "MABEL"
events = []
def EV(name, d, kind, wave=0, route="BOTH", **ex):
    events.append(dict(name=name, d=d, kind=kind, wave=wave, route=route, ex=ex)); return events[-1]
def SAY(name, d, who, text, delay=0.0, route="BOTH", radio=None, max_wait=None, voice=None):
    if radio is None: radio = who == CROSS
    ex = {"speaker": q(who), "text": q(text), "radio": "true" if radio else "false"}
    if voice is not None: ex["phone_voice"] = str(voice)
    if max_wait is not None: ex["max_wait"] = "%g" % max_wait
    if delay: ex["delay"] = "%g" % delay
    return EV(name, d, "SAY", 0, route, **ex)
def CALL(name, d, target, method, delay=0.0, route="BOTH"):
    ex = {"call_target": 'NodePath("../../%s")' % target, "call_method": q(method)}
    if delay: ex["delay"] = "%g" % delay
    return EV(name, d, "CALL", 0, route, **ex)
def LOOK(name, d, target, route="BOTH"):
    return EV(name, d, "LOOK_AT", 0, route, look_target='NodePath("../../LookTargets/%s")' % target)

# Key places (long-route distances; the prefix is straight so d = -z there).
D_DINER = 58.0
D_CINEMA = 82.0
D_SIGN = 118.0
SIGN_Z = -(D_SIGN + 8.5)
D_DEPOT = LONG.d_of((-72, 0, -214)) - 4
D_FINAL = LONG.d_of((0, 0, -372))
D_FAIR = D_FINAL + 9

# Opening: picks up after the truck grab.
SAY("Say_Open1", 0.5, GUS, "Main Street... quiet as a graveyard.", max_wait=20)
SAY("Say_Open2", 0.5, CROSS, "Listen to me - the pods got into town hours ago. Folks are barricaded in Mabel's diner!", max_wait=20)
SAY("Say_Open3", 0.5, GUS, "Mabel's! Hang on, friend - Main Street, here we come!", max_wait=20)
EV("W1_Street", 10, "SPAWN_WAVE", 1)
SAY("Say_Rules", 24, CROSS, "Shoot the pods, NOT the townsfolk! If a pod grabs somebody, shoot it before it takes 'em!", max_wait=20)
# The first impostor: two neighbors run for the truck, a third just... walks.
EV("W5_Stop_Walkers", 34, "STOP_UNTIL_CLEAR", 5, min_hold="3.0")
SAY("Say_Walker", 34, CROSS, "Remember - real folks run and holler. A pod walks calm, throws no shadow, and stares right at you!", 1.2, max_wait=24)
# Diner rescue.
LOOK("Diner_Look", D_DINER, "DinerDoor")
EV("W2_Stop_Diner", D_DINER, "STOP_UNTIL_CLEAR", 2, min_hold="4.0")
SAY("Say_Diner", D_DINER, MABEL, "Over here! Gus, is that you?! Get us OUTTA here!", 0.4, radio=False)["ex"].update(play_sound='"crowd"', sound_db="-6")
EV("Diner_LookReset", D_DINER + 0.5, "LOOK_RESET")
SAY("Say_DinerDone", D_DINER + 2, GUS, "Everybody in the back! Next stop - anywhere but here!", max_wait=3)
# Cinema crowd, on the move.
EV("Cinema_Slow", D_CINEMA - 4, "SET_SPEED", speed="2.2")
LOOK("Cinema_Look", D_CINEMA - 4, "CinemaDoor")
EV("W3_Cinema", D_CINEMA - 4, "SPAWN_WAVE", 3)
SAY("Say_Cinema", D_CINEMA - 4, GUS, "The picture show's lettin' out - and they ain't all folks!", 0.3)["ex"].update(play_sound='"crowd"', sound_db="-8")
EV("Cinema_LookReset", D_CINEMA + 7, "LOOK_RESET")
EV("Cinema_Fast", D_CINEMA + 12, "SET_SPEED", speed="5")
CALL("Drop_Speed1", D_CINEMA + 14, ".", "drop_speed_loader")
# Neon sign.
EV("W4_Stop_Sign", D_SIGN, "STOP_UNTIL_CLEAR", 4, min_hold="3.0")
SAY("Say_Sign", D_SIGN, CROSS, "That one's huge - they're fusing together!", 0.5)
CALL("Hint_Sign", D_SIGN, "NeonSign", "start_hint")
# The fork.
EV("Gate_Slow", D_SIGN + 1, "SET_SPEED", speed="3")
CALL("Hint_Gate", D_SIGN + 2, "SiloGate", "start_hint")
EV("Fork", D_BRANCH, "BRANCH")
CALL("Gate_Lock", D_BRANCH + 0.3, "SiloGate", "lock_out")
# LONG: the depot.
SAY("Say_LongWay", D_BRANCH + 1, GUS, "Too late! We'll go 'round by the depot!", route="LONG")
EV("Long_Speed", D_BRANCH + 1, "SET_SPEED", route="LONG", speed="5")
LOOK("Depot_Look", D_DEPOT, "Boxcar", route="LONG")["ex"].update(play_sound='"horn"', sound_db="-3")
EV("W6_Stop_Depot", D_DEPOT, "STOP_UNTIL_CLEAR", 6, route="LONG", min_hold="4.0")
SAY("Say_Depot", D_DEPOT, GUS, "The midnight freight! They're shippin' pods out by the carload!", 0.3, route="LONG")
CALL("Hint_Depot", D_DEPOT, "DynamiteCrate", "start_hint", route="LONG")
SAY("Say_Station", D_DEPOT, "STATIONMASTER", "Don't leave us here! We're comin' out!", 3.5, route="LONG", radio=False, max_wait=6)
EV("Depot_LookReset", D_DEPOT + 0.5, "LOOK_RESET", route="LONG")
D_BEND = LONG.d_of((-93, 0, -250))
EV("W7_Bend", D_BEND - 8, "SPAWN_WAVE", 7, route="LONG")
CALL("Drop_Aid", D_BEND - 6, ".", "drop_first_aid", route="LONG")
SAY("Say_Bend", D_BEND + 14, CROSS, "The town square's just ahead - the church is ringing! Folks are holed up inside!", route="LONG", max_wait=6)
# SHORT: the silo yard (distances on the short curve).
EV("Short_Speed", D_BRANCH + 2, "SET_SPEED", route="SHORT", speed="6.5")
SAY("Say_Silos", D_BRANCH + 6, GUS, "Pods in the grain! They seeded the whole harvest!", route="SHORT")
EV("WS_Silos", D_BRANCH + 8, "SPAWN_WAVE", 8, route="SHORT")
CALL("Drop_Bomb", D_BRANCH + 12, ".", "drop_bug_bomb", route="SHORT")
SAY("Say_SiloOut", SHORT.d_of((0, 0, -292)), GUS, "Out the other side! Town square dead ahead!", route="SHORT")
EV("Short_Slow", SHORT.d_of((0, 0, -300)), "SET_SPEED", route="SHORT", speed="5")
# Finale on the square (both routes; after the merge).
CALL("Drop_Speed2", D_FINAL - 6, ".", "drop_speed_loader")
EV("W9_Stop_Square", D_FINAL, "STOP_UNTIL_CLEAR", 9, min_hold="4.0")
SAY("Say_Square", D_FINAL, GUS, "They've got the church surrounded! Give 'em everything!", 0.3)
SAY("Say_Pastor", D_FINAL, "PASTOR", "Bless you, stranger! We're makin' a run for it!", 4.0, radio=False, max_wait=8)["ex"].update(play_sound='"crowd"', sound_db="-9")
CALL("Bell", D_FINAL + 1, "Church", "ring")
SAY("Say_SquareClear", D_FINAL + 2, CROSS, "That's all of them in town... Wait. Where's everybody else going?", 0.4)
CALL("FairEnd", D_FAIR, "FairGlimpse", "play")
EV("EndOfReel", 999, "END")

# BOTH events after the merge also get their distance on the short route.
for e in events:
    if e["route"] == "BOTH" and e["d"] > D_MERGE_LONG and e["d"] < 900:
        p, _, _ = LONG.frame(e["d"])
        e["alt"] = SHORT.d_of(p)
    if e["route"] == "SHORT":
        pass  # already in short-route distance

# ---- spawners -----------------------------------------------------------
GRUNT = "5_grunt"; BURROW = "9_burrow"
KINDS = {"dropper": "21_drop", "crow": "22_crow", "shield": "23_shield"}
spawners = []  # dicts
def SP(wave, pos, delay=0.0, kind=GRUNT, size=1.0, folk=False, chaser=None, gap=3.0, side=0.0, impostor=False, outfit=-1):
    kind = KINDS.get(kind, kind)
    spawners.append(dict(wave=wave, pos=R(pos), delay=delay, kind=kind, size=size, folk=folk or impostor, chaser=chaser, gap=gap, side=side, impostor=impostor, outfit=outfit))

# W1: a handful on the street.
for (x, z, dl) in [(-3, -40, 0.0), (2.5, -44, 0.6), (-1, -50, 1.4), (4, -48, 2.4)]:
    SP(1, (x, 0, z), dl)
SP(1, (-4.2, 0, -34), 1.0, BURROW)
# W5: two real townsfolk run out of a side street, one impostor strolls.
SP(5, (-7.5, 0, -52), 0.0, folk=True, side=-1.0)
SP(5, (7.0, 0, -55), 0.8, folk=True, side=1.0)
SP(5, (1.5, 0, -58), 8.0, impostor=True)
# W2: diner. Townsfolk from the door, pods on their heels; alley pods.
DINER_O = (11.5, 0, -70)
door = (8.6, 0, -70)
for i, dl in enumerate([0.0, 3.0, 6.0]):
    SP(2, (door[0] + (i - 1) * 0.6, 0, door[2] + (i - 1) * 0.8), dl, folk=True, chaser=GRUNT, gap=3.2, side=1.0 if i != 1 else -1.0, outfit=0 if i == 0 else -1)
for (x, z, dl) in [(14, -80, 1.5), (13, -60, 4.0), (-6, -72, 5.5)]:
    SP(2, (x, 0, z), dl)
SP(2, (4, 4.6, -78), 0.0, "dropper")
# W3: cinema on the left; the truck creeps past.
CINEMA_O = (-12.5, 0, -96)
cdoor = (-6.2, 0, -96)
for i, dl in enumerate([0.0, 2.2, 4.6]):
    SP(3, (cdoor[0], 0, cdoor[2] + i * 0.7), dl, folk=True, chaser=GRUNT if i != 1 else None, gap=3.0, side=-1.0)
SP(3, (-8, 0, -104), 3.0)
SP(3, (-4, 4.6, -100), 0.0, "dropper")
SP(3, (cdoor[0] + 0.4, 0, cdoor[2] + 1.6), 6.0, impostor=True, side=-1.0)
# W4: under the neon sign.
SP(4, (0.5, 0, SIGN_Z - 4.0), 0.0, size=1.8)
for (x, z, dl) in [(-5, SIGN_Z - 4, 0.5), (5, SIGN_Z - 5, 1.0), (-3, SIGN_Z - 7, 2.0), (3.5, SIGN_Z - 8, 2.6), (0, SIGN_Z - 10, 3.4)]:
    SP(4, (x, 0, z), dl)
# W6 (long): depot. Boxcar spills grunts; stationmaster and a porter run out.
DEPOT_P, DEPOT_F, DEPOT_R = LONG.frame(D_DEPOT + 6)
depot_origin = add(DEPOT_P, DEPOT_R, -6.5)  # the platform edge, left of the road
depot_tf = facing(depot_origin, DEPOT_R)       # local +Z faces the road
def depot_local(x, z):  # depot local (x, z) -> world
    Zd = norm([DEPOT_R[0], 0, DEPOT_R[2]]); Xd = cross([0, 1, 0], Zd)
    return R(add(add(depot_origin, Xd, x), Zd, z))
boxcar = depot_local(10, -12.0)
for i, dl in enumerate([0.0, 0.8, 1.6, 2.8, 3.6, 4.8]):
    SP(6, depot_local(8 + (i % 3) * 1.6, -9.5 + (i // 3) * 1.5), dl)
for i, dl in enumerate([2.0, 5.5]):
    SP(6, depot_local(-6 + i * 1.5, -4.5), dl, folk=True, chaser=GRUNT, gap=3.0, outfit=6 if i == 0 else -1)
SP(6, depot_local(-3.0, -4.0), 4.0, impostor=True)
SP(6, depot_local(4.0, -6.0), 2.5, "shield")
crate_pos = depot_local(3.0, -2.5)
# W7 (long): burrowers around the bend.
for (dd, side) in [(-4, 4.0), (2, -4.2), (8, 4.3), (14, -4.0)]:
    SP(7, LONG.at(D_BEND + dd, side), 0.0, BURROW)
# W8 (short): silo yard. Burrowers in the grain piles, grunts between silos.
SILOS = [(-10, -212), (10, -220), (-10, -238), (10, -246), (-10, -264), (10, -272)]
for i, (x, z) in enumerate(SILOS):
    SP(8, (-6.0 if x < 0 else 6.0, 0, z), 0.0, BURROW)
for (x, z, dl) in [(-4, -232, 1.0), (4, -240, 1.8), (-3, -256, 3.2), (4, -262, 4.0)]:
    SP(8, (x, 0, z), dl)
# W9: the square. Pods around the church; townsfolk make a run for it.
SQ = LONG.frame(D_FINAL)[0]
CHURCH_O = (0, 0, -403)
for (x, z, dl) in [(4, -385, 0.0), (-4, -388, 0.6), (7, -391, 1.2), (-6, -393, 2.0), (2, -396, 2.8), (6, -386, 4.0), (-2, -390, 5.0)]:
    SP(9, (x, 0, z), dl)
SP(9, (0, 0, -394), 1.5, size=1.6)
for i in range(5):
    SP(9, (-8 + i * 4, 5.0, -398), 3.0 + i * 0.5, "crow")
for (x, z) in [(-3.5, -382), (4.0, -384)]:
    SP(9, (x, 0, z), 0.0, BURROW)
for i, dl in enumerate([4.5, 7.0, 9.5]):
    SP(9, (-1.0 + i * 1.0, 0, -401.5), dl, folk=True, chaser=GRUNT, gap=3.0, side=1.0 if i % 2 == 0 else -1.0)
SP(9, (0.5, 0, -400.5), 8.3, impostor=True)

print("LONG %.1f SHORT %.1f  diner %.1f sign %.1f fork %.1f depot %.1f merge %.1f final %.1f fair %.1f" % (LONG.total, SHORT.total, D_DINER, D_SIGN, D_BRANCH, D_DEPOT, D_MERGE_LONG, D_FINAL, D_FAIR))

def rot(rx, ry):
    cx, sx = math.cos(math.radians(rx)), math.sin(math.radians(rx))
    cy, sy = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]; Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    M = [[sum(Ry[i][k]*Rx[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return [round(M[i][j], 4) for i in range(3) for j in range(3)]
moon_tf = "Transform3D(%s, 0, 30, 0)" % f(rot(-40, 35))
# ---- scene --------------------------------------------------------------
o = []
o.append('[gd_scene format=3]\n')
res = [
 ("Script", "res://core/reel_director.gd", "1_dir"), ("Script", "res://rail/rail_runner.gd", "2_run"),
 ("Script", "res://rail/rail_event.gd", "3_ev"), ("Script", "res://rail/enemy_spawner.gd", "4_sp"),
 ("PackedScene", "res://enemies/grunt.tscn", "5_grunt"), ("Script", "res://core/gun.gd", "6_gun"),
 ("Script", "res://ui/hud.gd", "7_hud"), ("PackedScene", "res://enemies/burrower.tscn", "9_burrow"),
 ("Script", "res://scenery/dynamite_crate.gd", "10_crate"), ("Script", "res://scenery/storefront.gd", "11_shop"),
 ("Script", "res://scenery/street_lamp.gd", "12_lamp"), ("Script", "res://scenery/diner.gd", "13_diner"),
 ("Script", "res://scenery/cinema.gd", "14_cinema"), ("Script", "res://scenery/neon_sign.gd", "15_sign"),
 ("Script", "res://scenery/silo.gd", "16_silo"), ("Script", "res://scenery/silo_gate.gd", "17_gate"),
 ("Script", "res://scenery/depot.gd", "18_depot"), ("Script", "res://scenery/church.gd", "19_church"),
 ("Script", "res://scenery/fair_glimpse.gd", "20_fair"),
 ("Script", "res://scenery/landscape.gd", "40_land"),
 ("PackedScene", "res://enemies/dropper.tscn", "21_drop"), ("PackedScene", "res://enemies/pod_crow.tscn", "22_crow"),
 ("PackedScene", "res://enemies/shield_pod.tscn", "23_shield"),
]
for t, p, i in res:
    o.append('[ext_resource type="%s" path="%s" id="%s"]' % (t, p, i))
o.append('')
o.append('''[sub_resource type="ProceduralSkyMaterial" id="Sky_mat"]
sky_top_color = Color(0.02, 0.025, 0.06, 1)
sky_horizon_color = Color(0.12, 0.12, 0.2, 1)
ground_bottom_color = Color(0.02, 0.02, 0.02, 1)
ground_horizon_color = Color(0.1, 0.1, 0.14, 1)
sun_angle_max = 1.0

[sub_resource type="Sky" id="Sky_res"]
sky_material = SubResource("Sky_mat")

[sub_resource type="Environment" id="Env"]
background_mode = 2
sky = SubResource("Sky_res")
ambient_light_source = 2
ambient_light_color = Color(0.45, 0.5, 0.7, 1)
ambient_light_energy = 0.8
tonemap_mode = 2
glow_enabled = true
glow_intensity = 0.7
fog_enabled = true
fog_light_color = Color(0.08, 0.09, 0.14, 1)
fog_density = 0.01

[sub_resource type="StandardMaterial3D" id="Asphalt"]
albedo_color = Color(0.2, 0.2, 0.21, 1)

[sub_resource type="PlaneMesh" id="GroundMesh"]
material = SubResource("Asphalt")
size = Vector2(900, 1100)

[sub_resource type="StandardMaterial3D" id="Grass"]
albedo_color = Color(0.28, 0.3, 0.25, 1)

[sub_resource type="BoxMesh" id="LawnMesh"]
material = SubResource("Grass")
size = Vector3(60, 0.04, 40)

[sub_resource type="StandardMaterial3D" id="Stripe"]
albedo_color = Color(0.85, 0.83, 0.75, 1)

[sub_resource type="BoxMesh" id="StripeMesh"]
material = SubResource("Stripe")
size = Vector3(0.18, 0.03, 2.4)
''')
o.append(LONG.res("LongCurve"))
o.append(SHORT.res("ShortCurve"))
o.append('[node name="Night05" type="Node3D"]\nscript = ExtResource("1_dir")\nmusic = "m_town"\nalt_curve = SubResource("ShortCurve")\nambience = "amb_town"\nnext_reel = "res://scenes/night_06.tscn"\nreel_title = "NIGHT 5: MAIN STREET"\nreel_subtitle = "NOBODY IS WHO THEY SEEM"\nend_line = "END OF NIGHT 5 - NEXT: THE COTTON MILL"\nstory_faces = {"mabel": 0, "dill": 6}\n')
o.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("Env")\n')
o.append('[node name="Moon" type="DirectionalLight3D" parent="."]\ntransform = %s\nlight_color = Color(0.7, 0.75, 1, 1)\nlight_energy = 0.6\nshadow_enabled = true\n' % moon_tf)
o.append('[node name="Ground" type="MeshInstance3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -250)\nmesh = SubResource("GroundMesh")\n')
o.append('[node name="Lawn" type="MeshInstance3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.01, -395)\nmesh = SubResource("LawnMesh")\n')
for z in range(-6, -176, -6):
    o.append('[node name="Stripe%d" type="MeshInstance3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.02, %d)\nmesh = SubResource("StripeMesh")\n' % (-z, z))
o.append('[node name="Rail" type="Path3D" parent="."]\ncurve = SubResource("LongCurve")\n')
o.append('[node name="Runner" type="PathFollow3D" parent="Rail"]\nscript = ExtResource("2_run")\nloop = false\nspeed = 5.0\n')
o.append('[node name="Head" type="Node3D" parent="Rail/Runner"]\n')
o.append('[node name="Camera3D" type="Camera3D" parent="Rail/Runner/Head"]\ncurrent = true\nfov = 70.0\nfar = 900.0\n')
o.append('[node name="Timeline" type="Node" parent="."]\n')
for e in events:
    s = '[node name="%s" type="Node" parent="Timeline"]\nscript = ExtResource("3_ev")\nat_distance = %g\nkind = %d\nwave = %d\n' % (e["name"], e["d"], K[e["kind"]], e["wave"])
    if e["route"] != "BOTH": s += 'route = %d\n' % ROUTE[e["route"]]
    if "alt" in e: s += 'alt_distance = %g\n' % e["alt"]
    for k, v in e["ex"].items(): s += '%s = %s\n' % (k, v)
    o.append(s)
o.append('[node name="Spawners" type="Node3D" parent="."]\n')
for i, sp in enumerate(spawners):
    nm = "Folk" if sp["folk"] else ("Burrower" if sp["kind"] == BURROW else "Spawn")
    s = '[node name="W%d_%s%d" type="Marker3D" parent="Spawners"]\ntransform = %s\nscript = ExtResource("4_sp")\nwave = %d\ndelay = %g\n' % (sp["wave"], nm, i, T(sp["pos"]), sp["wave"], sp["delay"])
    if sp["folk"]:
        s += 'townsfolk = true\n'
        if sp["chaser"]: s += 'chaser = ExtResource("%s")\n' % sp["chaser"]
        if sp["impostor"]: s += 'impostor = true\n'
        if sp.get("outfit", -1) >= 0: s += 'outfit = %d\n' % sp["outfit"]
        s += 'chase_gap = %g\nside = %g\n' % (sp["gap"], sp["side"])
    else:
        s += 'enemy_scene = ExtResource("%s")\n' % sp["kind"]
    if sp["size"] != 1.0: s += 'size = %g\n' % sp["size"]
    o.append(s)

# Main Street: shops both sides; the diner and the Bijou in their slots.
SHOPS_R = [("HARDWARE", -18, 0.6), ("FEED & SEED", -34, 0.5), ("BARBER", -48, 0.62), None, ("POST OFFICE", -88, 0.55), ("BANK", -102, 0.7), ("DRUGSTORE", -136, 0.52), ("SHERIFF", -150, 0.6), ("FIVE & DIME", -164, 0.58)]
SHOPS_L = [("GROCERY", -18, 0.55), ("TAILOR", -32, 0.6), ("HOTEL", -48, 0.5), ("PHARMACY", -62, 0.62), ("RADIO & TV", -76, 0.56), None, ("LUNCHEONETTE", -112, 0.52), ("JEWELER", -136, 0.6), ("GAZETTE", -150, 0.55), ("BAKERY", -164, 0.62)]
n = 0
for side, lst in ((1, SHOPS_R), (-1, SHOPS_L)):
    for item in lst:
        if item is None: continue
        name, z, tone = item
        n += 1
        o.append('[node name="Shop%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("11_shop")\nsign_text = %s\ntone = %g\nsize = Vector3(%g, %g, 9)\n' % (n, T((side * 9.5, 0, z), -90 * side), q(name), tone, 11.5 if name != "HOTEL" else 13, 5.5 + (n % 3) * 0.8))
for i, z in enumerate(range(-10, -176, 18)):
    side = 1 if i % 2 == 0 else -1
    o.append('[node name="Lamp%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("12_lamp")\n' % (i, T((side * 6.2, 0, z), -90 * side)))
o.append('[node name="Diner" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("13_diner")\n' % T(DINER_O, -90))
o.append('[node name="Bijou" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("14_cinema")\n' % T(CINEMA_O, 90))
o.append('[node name="NeonSign" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("15_sign")\n' % T((0, 0, SIGN_Z)))
o.append('[node name="SiloGate" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("17_gate")\n' % T((0, 0, -197)))
for i, (x, z) in enumerate(SILOS):
    o.append('[node name="Silo%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("16_silo")\n' % (i, T((-12.5 if x < 0 else 12.5, 0, z), 0 if x < 0 else 180)))
o.append('[node name="Depot" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("18_depot")\n' % depot_tf)
o.append('[node name="DynamiteCrate" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("10_crate")\n' % T((crate_pos[0], 1.0, crate_pos[2]), 20))
o.append('[node name="Church" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("19_church")\n' % T(CHURCH_O, 0))
o.append('[node name="FairGlimpse" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("20_fair")\nmode = "mill"\n' % T((55, 0, -580), 0))
for i, (x, z) in enumerate([(-30, -230), (-24, -262), (30, -300), (-40, -330), (38, -350), (-20, -300)]):
    o.append('[node name="Shed%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("11_shop")\nsign_text = ""\ntone = 0.4\nawning = false\nlit_windows = false\nsize = Vector3(10, 4, 8)\n' % (i, T((x, 0, z), 90 if x < 0 else -90)))
o.append('[node name="LookTargets" type="Node3D" parent="."]\n')
o.append('[node name="DinerDoor" type="Marker3D" parent="LookTargets"]\ntransform = %s\n' % T((7, 1.6, -69)))
o.append('[node name="CinemaDoor" type="Marker3D" parent="LookTargets"]\ntransform = %s\n' % T((-5, 1.6, -92)))
o.append('[node name="Boxcar" type="Marker3D" parent="LookTargets"]\ntransform = %s\n' % T((boxcar[0], 1.8, boxcar[2])))
# The land past the end of Main Street (scenery/landscape.gd): woods behind
# the shops, magnolias and hedges on the church lawn, kudzu by the rail yard.
LAND = (land.woods(500, near=45, far=200, density=0.45)
        + land.scattered("magnolia", 510, 4, rect="Rect2(-30, -415, 60, 40)", clear=10.0)
        + [{"piece": "hedge", "rect": "Rect2(-30, -380, 60, 6)", "count": 8, "clear": 5.0, "seed": 511}]
        + land.scattered("oak_moss", 512, 10, band="[200, -1, 16, 40, 0]", clear=16.0)
        + land.kudzu(513, 190, 330, side=0, count=10)
        + land.ground_cover(520, near=12, far=160, verge=(13, 18), rocks=False)
        + land.street_props(540, 8, 172)
        + land.yard(541, -77, -209, 40, 30, 12, ("crate", "crate", "barrel", "cotton_bale"))
        + land.mailboxes(542, 300, -1))
o.append(land.node_text(LAND, "40_land", life="town", seed_value=5, road=False, grass_color=land.color(0.2, 0.2, 0.21)))
o.append('[node name="Gun" type="Node" parent="."]\nscript = ExtResource("6_gun")\n')
o.append('[node name="HUD" type="CanvasLayer" parent="."]\nscript = ExtResource("7_hud")\n')
open(sys.argv[1], "w").write("\n".join(o))
