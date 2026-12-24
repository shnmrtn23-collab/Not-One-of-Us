"""Generates scenes/night_07.tscn: NIGHT 7 - THE COUNTY FAIR.
Midway rescue, spore pods on the roofs, the shooting gallery, the Ferris wheel
roll, the Hall of Mirrors, the Thunderbolt coaster, and the robot guard at the big top."""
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
    def __init__(self, pts3):
        self.P = [list(p) for p in pts3]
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
        return list(S[i]), fwd, right
    def at(self, d, side, ahead=0.0, y=None):
        p, fw, rt = self.frame(d)
        q = add(add(p, rt, side), fw, ahead)
        q[1] = 0.0 if y is None else y
        return R(q)
    def d_of(self, pt):
        i = min(range(len(self.S)), key=lambda k: (self.S[k][0]-pt[0])**2+(self.S[k][2]-pt[2])**2+(self.S[k][1]-pt[1])**2)
        return round(self.acc[i], 1)
    def res(self, rid):
        return '[sub_resource type="Curve3D" id="%s"]\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d\n' % (rid, f(self.pts), ", ".join("0" for _ in self.P), len(self.P))

G = lambda x, z: (x, Y, z)
PATH = Curve([
    G(0, 10), G(0, -30), G(0, -70), G(0, -110), G(0, -150),      # gate, midway, plaza
    G(0, -190), G(0, -220), G(0, -246),                          # Hall of Mirrors
    G(0, -262),                                                  # coaster station
    (0, 2.4, -272), (0, 11, -292), (0, 19.5, -312), (0, 21, -320), # lift hill to the crest
    (0, 4.5, -346), (12, 5.5, -368), (32, 9, -376),               # the drop and swoop
    (48, 11, -360), (54, 8, -332), (52, 5, -302), (46, 3, -274),  # back around
    (41, 2.4, -252), G(40, -238), G(40, -226)])                  # brake run, big top
def D(x, y, z): return PATH.d_of((x, y, z))

D_GATE = D(0, Y, -12)
D_SPIT = D(0, Y, -62)
D_GALLERY = D(0, Y, -104)
D_WHEEL = D(0, Y, -143)
WHEEL_Z = -160.0
D_HALL = D(0, Y, -192)
D_MIRROR1 = D(0, Y, -204)
D_MIRROR2 = D(0, Y, -228)
D_STATION = D(0, Y, -262)
D_LIFT = D(0, 2.4, -273)
D_CREST = D(0, 21, -320)
D_SWOOP = D(12, 5.5, -368)
D_BACK = D(54, 8, -332)
D_BRAKE = D(46, 3, -274)
D_FINAL = D(40, Y, -238)
D_END = D_FINAL + 4

# ---- events ------------------------------------------------------------
K = dict(SPAWN_WAVE=0, STOP_UNTIL_CLEAR=1, LOOK_AT=2, LOOK_RESET=3, SET_SPEED=4, END=5, SAY=6, CALL=7, BRANCH=8)
def q(t): return '"%s"' % t.replace('\\', '\\\\').replace('"', '\\"')
CROSS = "DR. CROSS"; GUS = "GUS"; CARNY = "CARNY"
events = []
def EV(name, d, kind, wave=0, **ex):
    events.append(dict(name=name, d=d, kind=kind, wave=wave, ex=ex)); return events[-1]
def SAY(name, d, who, text, delay=0.0, radio=None, max_wait=None, sound=None, db=0):
    if radio is None: radio = who == CROSS
    ex = {"speaker": q(who), "text": q(text), "radio": "true" if radio else "false"}
    if max_wait is not None: ex["max_wait"] = "%g" % max_wait
    if delay: ex["delay"] = "%g" % delay
    if sound: ex["play_sound"] = q(sound); ex["sound_db"] = "%g" % db
    return EV(name, d, "SAY", 0, **ex)
def CALL(name, d, target, method, delay=0.0):
    ex = {"call_target": 'NodePath("../../%s")' % target, "call_method": q(method)}
    if delay: ex["delay"] = "%g" % delay
    return EV(name, d, "CALL", 0, **ex)
def LOOK(name, d, target):
    return EV(name, d, "LOOK_AT", 0, look_target='NodePath("../../LookTargets/%s")' % target)
def SPEED(name, d, v, sound=None, db=0):
    e = EV(name, d, "SET_SPEED", speed="%g" % v)
    if sound: e["ex"].update(play_sound=q(sound), sound_db="%g" % db)
    return e

SAY("Say_Open1", 0.5, GUS, "Lord have mercy... the whole fair's lit up like Christmas.", max_wait=20)
SAY("Say_Open2", 0.5, CROSS, "The mill trucks are parked behind the hog barn. And there are hundreds of real people in there!", max_wait=20)
SAY("Say_Open3", 0.5, GUS, "Then we're goin' in. Keep that thing loaded, friend!", max_wait=20)
EV("W1_Stop_Gate", D_GATE, "STOP_UNTIL_CLEAR", 1, min_hold="4.0")
SAY("Say_Gate", D_GATE, "FAIRGOER", "Help! My husband - he ain't my husband no more!", 0.3, radio=False, sound="crowd", db=-6)
SAY("Say_June", D_GATE, "FAIRGOER", "Gus Whitlow? I saw your June - walkin' north with the crowd. Didn't even look at me.", 4.5, radio=False, max_wait=8)
SPEED("Midway_Slow", D_GATE + 2, 3.5)
EV("W2_Roofs", D_SPIT, "SPAWN_WAVE", 2)
SAY("Say_Roofs", D_SPIT, GUS, "Up on the roofs! Them big pods are swole up like ticks!", 0.4)
SAY("Say_Spit", D_SPIT + 3, CROSS, "They spit spores! Shoot it out of the air - or duck!", max_wait=9)
EV("W3_Midway", D_SPIT + 16, "SPAWN_WAVE", 3)
# Shooting gallery.
LOOK("Gallery_Look", D_GALLERY, "Gallery")
EV("W4_Stop_Gallery", D_GALLERY, "STOP_UNTIL_CLEAR", 4, min_hold="7.0")
CALL("Hint_Gallery", D_GALLERY, "ShootingGallery", "start_hint")
EV("Gallery_LookReset", D_GALLERY + 0.5, "LOOK_RESET")
SPEED("Plaza_Speed", D_GALLERY + 1, 5)
# Ferris wheel.
EV("W5_Stop_Wheel", D_WHEEL, "STOP_UNTIL_CLEAR", 5, min_hold="4.0")
SAY("Say_Wheel", D_WHEEL, CROSS, "They're pouring across the plaza - there's too many of them!", 0.3)
CALL("Hint_Wheel", D_WHEEL, "FerrisWheel", "start_hint")
CALL("Drop_Aid1", D_WHEEL + 4, ".", "drop_first_aid")
# Hall of Mirrors.
SAY("Say_Hall", D_HALL - 6, GUS, "Road runs right through the funhouse. Keep your eyes peeled.")
SPEED("Hall_Slow", D_HALL, 2.5, "creak", -6)
SAY("Say_Mirrors", D_MIRROR1, CROSS, "Mirrors! Most of those are reflections - shoot the ones that come at you!", 0.6)
EV("W6_Stop_Mirrors", D_MIRROR1, "STOP_UNTIL_CLEAR", 6, min_hold="4.0")
CALL("Hum_June", D_MIRROR1, ".", "hum_glimpse", delay=3.0)
EV("W7_Mirrors", D_MIRROR2, "SPAWN_WAVE", 7)
SPEED("Hall_Out", D_MIRROR2 + 14, 5)
# Coaster station: the truck bogs down.
EV("W8_Stop_Station", D_STATION, "STOP_UNTIL_CLEAR", 8, min_hold="5.0")
SAY("Say_Stuck", D_STATION, GUS, "Dagnabbit, we're stuck in the mud! Everybody into the coaster - GO!", 0.3)
CALL("Drop_Speed1", D_STATION + 1, ".", "drop_speed_loader")
SAY("Say_Board", D_STATION + 2, GUS, "Hang on to your hat - this ain't the kiddie ride!")
SPEED("Lift_Up", D_LIFT, 2.4, "lift", -2)
EV("W9_Lift", D_LIFT + 4, "SPAWN_WAVE", 9)
SAY("Say_Lift", D_LIFT + 10, CROSS, "They're climbing the supports! Pick 'em off before the drop!", max_wait=5)
SPEED("Drop", D_CREST, 13, "rush", 0)
SAY("Say_Drop", D_CREST + 1, GUS, "WHOOOOAAAA!", max_wait=2)
SPEED("Swoop", D_SWOOP, 9)
EV("W10_Track", D_SWOOP - 4, "SPAWN_WAVE", 10)
SAY("Say_Track", D_SWOOP + 2, GUS, "Pods on the track! Shoot 'em off before we hit 'em!", max_wait=3)
EV("W11_Back", D_BACK - 10, "SPAWN_WAVE", 11)
CALL("Drop_Bomb", D_BACK - 6, ".", "drop_bug_bomb")
SPEED("Brake", D_BRAKE, 3.5, "creak", -4)
SAY("Say_Brake", D_BRAKE + 2, CROSS, "The big top! Folks are trapped in the big top!")
SPEED("Final_Speed", D_BRAKE + 10, 2.5)
CALL("Drop_Aid2", D_FINAL - 6, ".", "drop_first_aid")
EV("W12_Stop_BigTop", D_FINAL, "STOP_UNTIL_CLEAR", 12, min_hold="5.0")
SAY("Say_BigTop", D_FINAL, GUS, "This is it - give 'em everything you got!", 0.3)
SAY("Say_Ringmaster", D_FINAL, "RINGMASTER", "Ladies and gentlemen, the show is CANCELED! Run for the exits!", 4.0, radio=False, max_wait=8, sound="crowd", db=-9)
SAY("Say_Quiet", D_FINAL + 1, CROSS, "That's... quiet. Too quiet. What's that rumbling under the tent?", 0.4)
CALL("Finale", D_END, "BigTop", "finale")
EV("W13_Stop_Sentinel", D_END, "STOP_UNTIL_CLEAR", 13, min_hold="6.0")
CALL("Drop_Aid3", D_END + 0.1, ".", "drop_first_aid")
CALL("Ending", D_END + 0.4, "BigTop", "ending")
EV("EndOfReel", 999, "END")

# ---- spawners -----------------------------------------------------------
GRUNT = "5_grunt"; BURROW = "9_burrow"; SPIT = "21_spit"; SENTINEL = "22_sen"; CROW = "23_crow"; HOUND = "24_hound"; CALLER = "25_caller"
spawners = []
def SP(wave, pos, delay=0.0, kind=GRUNT, size=1.0, folk=False, chaser=None, gap=3.0, side=0.0, decoy=False, ram=False, impostor=False):
    spawners.append(dict(wave=wave, pos=R(pos), delay=delay, kind=kind, size=size, folk=folk or impostor, chaser=chaser, gap=gap, side=side, decoy=decoy, ram=ram, impostor=impostor))

# W1: gate rescue. Fairgoers run out past the arch, pods after them - and one
# fairgoer who isn't in any hurry.
for i, (x, dl) in enumerate([(-3, 0.0), (3.5, 2.5), (-1, 5.0), (2, 7.5)]):
    SP(1, (x, 0, -32 - i * 0.5), dl, folk=True, chaser=GRUNT, gap=3.0, side=-1.0 if x < 0 else 1.0)
for (x, z, dl) in [(-6, -36, 1.0), (6, -38, 3.5)]:
    SP(1, (x, 0, z), dl)
SP(1, (1.0, 0, -34), 9.0, impostor=True)
# W2: spitters on the booth roofs (rolling).
for (x, z, dl) in [(-9, -84, 0.0), (9, -90, 1.0), (-9, -98, 2.0)]:
    SP(2, (x, 4.3, z), dl, SPIT)
# W3: midway grunts, and a flock of crows off the string lights.
for (x, z, dl) in [(-4, -100, 0.0), (4, -104, 0.8), (0, -110, 1.6)]:
    SP(3, (x, 0, z), dl)
for i in range(5):
    SP(3, (-6 + i * 3, 5.0, -118), 1.0 + i * 0.4, CROW)
SP(3, (-2.5, 0, -114), 0.0, impostor=True)
# W4: gallery. Weevils pop up around the booth; one spitter on the roof.
for (x, z, dl) in [(5, -96, 0.5), (6, -112, 1.5), (-5, -108, 2.5), (3, -116, 4.0), (-4, -114, 5.5)]:
    SP(4, (x, 0, z), dl)
SP(4, (11, 6.2, -104), 1.0, SPIT)
SP(4, (6, 0, -106), 2.0, CALLER)
# W5: the plaza swarm, on the wheel's line.
for i in range(9):
    x = -10 + i * 2.6
    SP(5, (x, 0, WHEEL_Z + (i % 2) * 1.5), 0.3 * i)
SP(5, (2, 0, WHEEL_Z - 1), 1.0, size=1.7)
for (x, dl) in [(-12, 2.0), (12, 3.0), (-8, 4.5)]:
    SP(5, (x, 0, WHEEL_Z + 4), dl, HOUND)
SP(5, (-16, 3.2, WHEEL_Z - 6), 0.5, SPIT)
SP(5, (16, 3.2, WHEEL_Z - 6), 1.5, SPIT)
# W6: mirrors. 3 real, 7 reflections.
for (x, z, dl) in [(-2, -216, 0.5), (2.5, -220, 2.0), (0, -224, 3.5)]:
    SP(6, (x, 0, z), dl)
for (x, z, dl) in [(-4.4, -212, 0.0), (4.4, -214, 0.3), (-4.4, -219, 1.0), (4.4, -222, 1.4), (-4.4, -226, 2.2), (4.4, -228, 2.8), (-3.5, -231, 3.3)]:
    SP(6, (x, 0, z), dl, decoy=True)
# W7: mirrors, rolling.
for (x, z, dl) in [(1.5, -240, 0.5), (-1.5, -242, 1.5)]:
    SP(7, (x, 0, z), dl)
for (x, z, dl) in [(-4.4, -236, 0.0), (4.4, -238, 0.4), (-4.4, -241, 0.8), (4.4, -243, 1.2)]:
    SP(7, (x, 0, z), dl, decoy=True)
# W8: the station.
for (x, z, dl) in [(4, -270, 0.0), (-3, -274, 1.0), (5, -278, 2.0), (0, -280, 3.0)]:
    SP(8, (x, 0, z), dl)
for (x, z) in [(-2.0, -270), (2.5, -273)]:
    SP(8, (x, 0, z), 0.0, BURROW)
# W9: spitters clinging to the lift-hill supports, level with you.
for dd, side, dl in [(8, -5, 0.0), (16, 5, 1.0), (24, -5.5, 2.0), (32, 5.5, 3.0)]:
    p, _, _ = PATH.frame(D_LIFT + dd)
    SP(9, PATH.at(D_LIFT + dd, side, 0, p[1] - 1.2), dl, SPIT)
# W10: weevils on the track ahead (rammers) + spitters on the swoop.
for dd in [14, 30, 46, 62]:
    p, _, _ = PATH.frame(D_SWOOP + dd)
    SP(10, PATH.at(D_SWOOP + dd, 0, 0, p[1] - 1.5), 0.0, ram=True)
for dd, side in [(20, 7), (38, -7), (55, 8)]:
    p, _, _ = PATH.frame(D_SWOOP + dd)
    SP(10, PATH.at(D_SWOOP + dd, side, 0, max(0.0, p[1] - 4.0)), 0.0, SPIT)
# W11: back stretch rammers + spitters.
for dd in [12, 26]:
    p, _, _ = PATH.frame(D_BACK + dd)
    SP(11, PATH.at(D_BACK + dd, 0, 0, p[1] - 1.5), 0.0, ram=True)
for dd, side in [(8, -7), (20, 7)]:
    p, _, _ = PATH.frame(D_BACK + dd)
    SP(11, PATH.at(D_BACK + dd, side, 0, max(0.0, p[1] - 3.0)), 0.0, SPIT)
# W12: the big top. Ringmaster's crowd runs out; the pods close in.
BT = (40, 0, -200)
for (x, z, dl) in [(36, -230, 0.0), (44, -228, 0.6), (38, -224, 1.4), (46, -222, 2.2), (34, -220, 3.0), (42, -218, 4.2), (40, -226, 5.4)]:
    SP(12, (x, 0, z), dl)
SP(12, (40, 0, -221), 2.0, size=1.7)
for (x, z, dl) in [(30, -218, 1.0), (50, -218, 2.5)]:
    SP(12, (x, 3.0, z), dl, SPIT)
for i, dl in enumerate([5.0, 7.5, 10.0]):
    SP(12, (39 + i, 0, -216.5), dl, folk=True, chaser=GRUNT, gap=3.0, side=1.0 if i % 2 == 0 else -1.0)

SP(12, (40.5, 0, -216.0), 11.5, impostor=True)
# W13: the robot guard rises out of the ring.
SP(13, (40, 0, -206), 1.6, SENTINEL)

print("LENGTH %.1f  gallery %.1f wheel %.1f hall %.1f station %.1f lift %.1f crest %.1f swoop %.1f back %.1f brake %.1f final %.1f" % (
    PATH.total, D_GALLERY, D_WHEEL, D_HALL, D_STATION, D_LIFT, D_CREST, D_SWOOP, D_BACK, D_BRAKE, D_FINAL))

# ---- scene --------------------------------------------------------------
def basis_rows(ry):
    c, s = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    return [c, 0, s, 0, 1, 0, -s, 0, c]
def T(o, ry=0): return "Transform3D(%s, %s)" % (f(basis_rows(ry)), f(o))
def rot(rx, ry):
    cx, sx = math.cos(math.radians(rx)), math.sin(math.radians(rx))
    cy, sy = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]; Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    M = [[sum(Ry[i][k]*Rx[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return [round(M[i][j], 4) for i in range(3) for j in range(3)]
moon_tf = "Transform3D(%s, 0, 30, 0)" % f(rot(-40, -30))

o = ['[gd_scene format=3]\n']
res = [
 ("Script", "res://core/reel_director.gd", "1_dir"), ("Script", "res://rail/rail_runner.gd", "2_run"),
 ("Script", "res://rail/rail_event.gd", "3_ev"), ("Script", "res://rail/enemy_spawner.gd", "4_sp"),
 ("PackedScene", "res://enemies/grunt.tscn", "5_grunt"), ("Script", "res://core/gun.gd", "6_gun"),
 ("Script", "res://ui/hud.gd", "7_hud"), ("PackedScene", "res://enemies/burrower.tscn", "9_burrow"),
 ("Script", "res://scenery/fair_booth.gd", "10_booth"), ("Script", "res://scenery/string_lights.gd", "11_lights"),
 ("Script", "res://scenery/fair_gate.gd", "12_gate"), ("Script", "res://scenery/shooting_gallery.gd", "13_gallery"),
 ("Script", "res://scenery/ferris_wheel.gd", "14_wheel"), ("Script", "res://scenery/hall_of_mirrors.gd", "15_hall"),
 ("Script", "res://scenery/coaster_track.gd", "16_track"), ("Script", "res://scenery/coaster_station.gd", "17_station"),
 ("Script", "res://scenery/big_top.gd", "18_bigtop"), ("Script", "res://scenery/fair_glimpse.gd", "19_glimpse"),
 ("Script", "res://scenery/street_lamp.gd", "20_lamp"),
 ("Script", "res://scenery/landscape.gd", "40_land"), ("PackedScene", "res://enemies/spitter.tscn", "21_spit"), ("PackedScene", "res://enemies/sentinel.tscn", "22_sen"),
 ("PackedScene", "res://enemies/pod_crow.tscn", "23_crow"), ("PackedScene", "res://enemies/pod_hound.tscn", "24_hound"), ("PackedScene", "res://enemies/caller.tscn", "25_caller"),
]
for t, p, i in res:
    o.append('[ext_resource type="%s" path="%s" id="%s"]' % (t, p, i))
o.append('')
o.append('''[sub_resource type="ProceduralSkyMaterial" id="Sky_mat"]
sky_top_color = Color(0.02, 0.025, 0.06, 1)
sky_horizon_color = Color(0.14, 0.13, 0.2, 1)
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
glow_intensity = 0.8
fog_enabled = true
fog_light_color = Color(0.08, 0.09, 0.14, 1)
fog_density = 0.008

[sub_resource type="StandardMaterial3D" id="Dirt"]
albedo_color = Color(0.3, 0.28, 0.25, 1)

[sub_resource type="PlaneMesh" id="GroundMesh"]
material = SubResource("Dirt")
size = Vector2(700, 800)

[sub_resource type="StandardMaterial3D" id="Sawdust"]
albedo_color = Color(0.5, 0.46, 0.4, 1)

[sub_resource type="BoxMesh" id="MidwayMesh"]
material = SubResource("Sawdust")
size = Vector3(14, 0.03, 260)
''')
o.append(PATH.res("Path"))
o.append('[node name="Night07" type="Node3D"]\nscript = ExtResource("1_dir")\nmusic = "m_fair"\nambience = "midway"\nnext_reel = "res://scenes/night_08.tscn"\nreel_title = "NIGHT 7: THE COUNTY FAIR"\nreel_subtitle = "THE GUARD IN THE BIG TOP"\nend_line = "END OF NIGHT 7 - NEXT: THE BUNKER"\n')
o.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("Env")\n')
o.append('[node name="Moon" type="DirectionalLight3D" parent="."]\ntransform = %s\nlight_color = Color(0.7, 0.75, 1, 1)\nlight_energy = 0.6\nshadow_enabled = true\n' % moon_tf)
o.append('[node name="Ground" type="MeshInstance3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -250)\nmesh = SubResource("GroundMesh")\n')
o.append('[node name="Midway" type="MeshInstance3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.01, -120)\nmesh = SubResource("MidwayMesh")\n')
o.append('[node name="Rail" type="Path3D" parent="."]\ncurve = SubResource("Path")\n')
o.append('[node name="Runner" type="PathFollow3D" parent="Rail"]\nscript = ExtResource("2_run")\nloop = false\nspeed = 5.0\n')
o.append('[node name="Head" type="Node3D" parent="Rail/Runner"]\n')
o.append('[node name="Camera3D" type="Camera3D" parent="Rail/Runner/Head"]\ncurrent = true\nfov = 70.0\nfar = 900.0\n')
o.append('[node name="Timeline" type="Node" parent="."]\n')
for e in events:
    s = '[node name="%s" type="Node" parent="Timeline"]\nscript = ExtResource("3_ev")\nat_distance = %g\nkind = %d\nwave = %d\n' % (e["name"], e["d"], K[e["kind"]], e["wave"])
    for k, v in e["ex"].items(): s += '%s = %s\n' % (k, v)
    o.append(s)
o.append('[node name="Spawners" type="Node3D" parent="."]\n')
for i, sp in enumerate(spawners):
    nm = "Folk" if sp["folk"] else ("Decoy" if sp["decoy"] else ("Ram" if sp["ram"] else {"5_grunt": "Grunt", "9_burrow": "Burrower", "21_spit": "SporePod", "22_sen": "Sentinel", "23_crow": "Crow", "24_hound": "Hound", "25_caller": "Caller"}[sp["kind"]]))
    s = '[node name="W%d_%s%d" type="Marker3D" parent="Spawners"]\ntransform = %s\nscript = ExtResource("4_sp")\nwave = %d\ndelay = %g\n' % (sp["wave"], nm, i, T(sp["pos"]), sp["wave"], sp["delay"])
    if sp["folk"]:
        s += 'townsfolk = true\n'
        if sp["chaser"]: s += 'chaser = ExtResource("%s")\n' % sp["chaser"]
        if sp["impostor"]: s += 'impostor = true\n'
        s += 'chase_gap = %g\nside = %g\n' % (sp["gap"], sp["side"])
    else:
        s += 'enemy_scene = ExtResource("%s")\n' % sp["kind"]
    if sp["size"] != 1.0: s += 'size = %g\n' % sp["size"]
    if sp["decoy"]: s += 'decoy = true\n'
    if sp["ram"]: s += 'ram = true\n'
    o.append(s)

# Set dressing.
o.append('[node name="FairGate" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("12_gate")\n' % T((0, 0, -28)))
BOOTHS_L = [("CORN DOGS", -40), ("RING TOSS", -52), ("COTTON CANDY", -64), ("FRIED PIES", -78), ("GUESS YOUR WEIGHT", -92), ("LEMONADE", -116), ("PIE CONTEST", -128), ("HOG CALLING", -140)]
BOOTHS_R = [("BALLOON DARTS", -40), ("CANDY APPLES", -52), ("PRIZE PIG", -64), ("STRONGMAN", -78), ("FORTUNES", -90), ("KETTLE CORN", -124), ("QUILTS", -136)]
n = 0
for side, lst in ((-1, BOOTHS_L), (1, BOOTHS_R)):
    for name, z in lst:
        n += 1
        o.append('[node name="Booth%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("10_booth")\nsign_text = %s\nwidth = %g\nstripe_dark = %g\n' % (n, T((side * 9.0, 0, z), 90 * -side), q(name), 7.0 if len(name) > 12 else 6.0, 0.2 + (n % 3) * 0.08))
for i, z in enumerate(range(-36, -150, 14)):
    o.append('[node name="Lights%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("11_lights")\nspan = 17.0\n' % (i, T((0, 0, z))))
for i, z in enumerate(range(-40, -150, 22)):
    for s in (-1, 1):
        o.append('[node name="Lamp%d_%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("20_lamp")\n' % (i, s + 1, T((s * 6.0, 0, z - 11), -90 * s)))
o.append('[node name="ShootingGallery" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("13_gallery")\n' % T((9.5, 0, -104), -90))
o.append('[node name="FerrisWheel" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("14_wheel")\nradius = 9.0\nroll_distance = 44.0\n' % T((-24, 0, WHEEL_Z)))
o.append('[node name="HallOfMirrors" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("15_hall")\n' % T((0, 0, -192)))
o.append('[node name="CoasterTrack" type="Node3D" parent="."]\nscript = ExtResource("16_track")\nfrom_d = %g\nto_d = %g\n' % (D_STATION - 8, D_FINAL - 6))
o.append('[node name="CoasterStation" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("17_station")\n' % T((0, 0, -262)))
o.append('[node name="BigTop" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("18_bigtop")\n' % T(BT, 180))
for i, (x, z) in enumerate([(-30, -60), (-34, -110), (30, -70), (34, -150), (-40, -200), (70, -230), (20, -300), (80, -320)]):
    o.append('[node name="Tent%d" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("10_booth")\nsign_text = ""\nwidth = 8.0\n' % (i, T((x, 0, z), 90 if x < 0 else -90)))
o.append('[node name="LookTargets" type="Node3D" parent="."]\n')
o.append('[node name="Gallery" type="Marker3D" parent="LookTargets"]\ntransform = %s\n' % T((7, 2.2, -104)))
# The fairground's edge (scenery/landscape.gd): a pine treeline well back
# from the tents, a few live oaks, grass and broomsedge.
LAND = (land.woods(700, near=95, far=220, density=0.45)
        + land.scattered("oak_moss", 710, 8, band="[0, -1, 50, 90, 0]", clear=40.0)
        + land.ground_cover(720, near=12, far=160, verge=(14, 24))
        + [{"piece": ["trash_can", "bench", "barrel", "trash_can"], "line": "[14, 150, 6.2, 0, 7.0]", "keep": 0.45, "over": True, "seed": 740}])
o.append(land.node_text(LAND, "40_land", life="fair", seed_value=70, road=False, grass_color=land.color(0.3, 0.28, 0.25), flat_radius=90.0))
o.append('[node name="Gun" type="Node" parent="."]\nscript = ExtResource("6_gun")\n')
o.append('[node name="HUD" type="CanvasLayer" parent="."]\nscript = ExtResource("7_hud")\n')
open(sys.argv[1], "w").write("\n".join(o))
