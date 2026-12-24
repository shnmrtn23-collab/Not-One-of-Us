"""Shared helpers for the night generators (gen_night_*.py).

A night is a Reel: a rail curve, a timeline of RailEvents, enemy spawners,
scripted set pieces and set dressing. Build one up and call write(path).

    from reel_kit import re
import *
    r = Reel("Night01", title="NIGHT 1: ...", next_reel="res://scenes/night_02.tscn")
    r.path = Curve([(0, 2.2, 0), (0, 2.2, -50), ...])
    r.say(0.5, GUS, "Line", max_wait=20)
    r.stop(40, 1, hold=4)
    r.sp(1, (2, 0, -50), 0.5)
    r.node("Barn", "res://scenery/barn.gd", (10, 0, -60), ry=-90)
    r.write(sys.argv[1])
"""
import math
import re

Y = 2.2
GUS = "GUS"; CROSS = "DR. CROSS"


def norm(v):
    l = math.sqrt(sum(c * c for c in v)); return [c / l for c in v]
def sub(a, b): return [a[i] - b[i] for i in range(3)]
def dist(a, b): return math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))
def add(p, v, s): return [p[k] + v[k] * s for k in range(3)]
def cross(a, b): return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
def R(p): return tuple(round(c, 2) for c in p)
def f(v): return ", ".join(("%g" % x) for x in v)
def q(t): return '"%s"' % str(t).replace('\\', '\\\\').replace('"', '\\"')


class Curve:
    """Smooth path through 3D points (Catmull-ish handles), sampled for lookups."""
    def __init__(self, pts3):
        self.P = [list(p) for p in pts3]
        P = self.P; pts = []
        for i, p in enumerate(P):
            if i == 0 or i == len(P) - 1:
                inn = [0, 0, 0]; out = [0, 0, 0]
            else:
                d = norm(sub(P[i + 1], P[i - 1])); h = 0.35 * min(dist(P[i], P[i - 1]), dist(P[i], P[i + 1]))
                inn = [-c * h for c in d]; out = [c * h for c in d]
            pts += inn + out + p
        self.pts = pts
        def bez(p0, p1, p2, p3, u): return [(1 - u) ** 3 * p0[i] + 3 * (1 - u) ** 2 * u * p1[i] + 3 * (1 - u) * u * u * p2[i] + u ** 3 * p3[i] for i in range(3)]
        S = []
        for i in range(len(P) - 1):
            o_out = pts[i * 9 + 3:i * 9 + 6]; o_in = pts[(i + 1) * 9:(i + 1) * 9 + 3]
            p0 = P[i]; p3 = P[i + 1]; p1 = [p0[k] + o_out[k] for k in range(3)]; p2 = [p3[k] + o_in[k] for k in range(3)]
            for j in range(200): S.append(bez(p0, p1, p2, p3, j / 200))
        S.append(P[-1])
        acc = [0.0]
        for i in range(1, len(S)): acc.append(acc[-1] + dist(S[i], S[i - 1]))
        self.S = S; self.acc = acc; self.total = acc[-1]

    def _i(self, d):
        lo, hi = 0, len(self.acc) - 1
        while lo < hi:
            m = (lo + hi) // 2
            if self.acc[m] < d: lo = m + 1
            else: hi = m
        return lo

    def frame(self, d):
        i = self._i(d); S = self.S
        a = S[max(i - 1, 0)]; b = S[min(i + 1, len(S) - 1)]
        fwd = norm([b[0] - a[0], 0, b[2] - a[2]]); right = [-fwd[2], 0, fwd[0]]
        return list(S[i]), fwd, right

    def at(self, d, side=0.0, ahead=0.0, y=0.0):
        """Ground point (or height y) `side` m right of the rail, `ahead` m forward."""
        p, fw, rt = self.frame(d)
        r = add(add(p, rt, side), fw, ahead)
        r[1] = y
        return R(r)

    def ahead(self, d, side=0.0, ahead=0.0, dy=0.0):
        """Like at(), but height relative to the rail (for elevated rails)."""
        p, fw, rt = self.frame(d)
        r = add(add(p, rt, side), fw, ahead)
        r[1] = p[1] + dy
        return R(r)

    def d_of(self, pt):
        i = min(range(len(self.S)), key=lambda k: (self.S[k][0] - pt[0]) ** 2 + (self.S[k][2] - pt[2]) ** 2 + (self.S[k][1] - pt[1]) ** 2)
        return round(self.acc[i], 1)

    def res(self, rid):
        return '[sub_resource type="Curve3D" id="%s"]\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d\n' % (rid, f(self.pts), ", ".join("0" for _ in self.P), len(self.P))


def basis_rows(ry):
    c, s = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    return [c, 0, s, 0, 1, 0, -s, 0, c]
def T(o, ry=0): return "Transform3D(%s, %s)" % (f(basis_rows(ry)), f(o))
def rot(rx, ry):
    cx, sx = math.cos(math.radians(rx)), math.sin(math.radians(rx))
    cy, sy = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]; Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    M = [[sum(Ry[i][k] * Rx[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return [round(M[i][j], 4) for i in range(3) for j in range(3)]
def face_ry(frm, to):
    """Y rotation (degrees) that turns a node's +Z from `frm` toward `to`."""
    return math.degrees(math.atan2(to[0] - frm[0], to[2] - frm[2]))


KIND = dict(SPAWN_WAVE=0, STOP_UNTIL_CLEAR=1, LOOK_AT=2, LOOK_RESET=3, SET_SPEED=4, END=5, SAY=6, CALL=7, BRANCH=8)
ENEMIES = {
    "grunt": "res://enemies/grunt.tscn", "burrow": "res://enemies/burrower.tscn",
    "spit": "res://enemies/spitter.tscn", "sentinel": "res://enemies/sentinel.tscn",
    "mother": "res://enemies/pod_mother.tscn", "flyer": "res://enemies/scout_saucer.tscn",
    "overseer": "res://enemies/overseer.tscn",
    "hound": "res://enemies/pod_hound.tscn", "shield": "res://enemies/shield_pod.tscn",
    "splitter": "res://enemies/splitter.tscn", "crow": "res://enemies/pod_crow.tscn",
    "dropper": "res://enemies/dropper.tscn", "caller": "res://enemies/caller.tscn",
    "runt": "res://enemies/pod_runt.tscn",
}


class Reel:
    def __init__(self, name, title, subtitle="", end_line="", next_reel="", ambience="night", speed=5.0, extra=None, music="theme"):
        self.music = music
        self.name = name; self.title = title; self.subtitle = subtitle; self.end_line = end_line
        self.next_reel = next_reel; self.ambience = ambience; self.speed = speed
        self.extra = extra or {}
        self.path = None
        self.events = []; self.spawners = []; self.nodes = []; self.subres = []; self.looks = []
        self.ext = {}  # path -> (type, id)
        self.sky = dict(top=(0.02, 0.025, 0.06), horizon=(0.12, 0.12, 0.2), ground=(0.1, 0.1, 0.14))
        self.ambient = (0.45, 0.5, 0.7); self.ambient_energy = 0.8
        self.fog = 0.008; self.fog_color = (0.08, 0.09, 0.14)
        self.moon = dict(rx=-40, ry=-30, color=(0.7, 0.75, 1), energy=0.6)
        self.ground = dict(color=(0.24, 0.24, 0.22), size=(900, 1100), center=(0, 0, -250))
        self.camera_far = 900.0
        self.ambient_source = 2  # 2 = colour, 3 = from the sky (Night 2's dusk)
        self.glow = True
        self.light = None  # dict(name, basis(9), y, color, energy) replaces the moon
        for p, t in [("res://core/reel_director.gd", "Script"), ("res://rail/rail_runner.gd", "Script"),
                     ("res://rail/rail_event.gd", "Script"), ("res://rail/enemy_spawner.gd", "Script"),
                     ("res://core/gun.gd", "Script"), ("res://ui/hud.gd", "Script")]:
            self.res_id(p, t)
        self._n = 0

    # --- resources -----------------------------------------------------------
    def res_id(self, path, typ=None):
        if path not in self.ext:
            if typ is None:
                typ = "PackedScene" if path.endswith(".tscn") else "Script"
            self.ext[path] = (typ, "%d_r" % (len(self.ext) + 1))
        return self.ext[path][1]

    def material(self, color, emit=0.0, alpha=None):
        rid = "Mat%d" % len(self.subres)
        s = '[sub_resource type="StandardMaterial3D" id="%s"]\nalbedo_color = Color(%g, %g, %g, %g)\n' % (rid, color[0], color[1], color[2], 1.0 if alpha is None else alpha)
        if alpha is not None:
            s += 'transparency = 1\n'
        if emit > 0:
            s += 'emission_enabled = true\nemission = Color(%g, %g, %g, 1)\nemission_energy_multiplier = %g\n' % (color[0], color[1], color[2], emit)
        self.subres.append(s)
        return rid

    def box_mesh(self, size, color, emit=0.0, alpha=None):
        m = self.material(color, emit, alpha)
        rid = "Box%d" % len(self.subres)
        self.subres.append('[sub_resource type="BoxMesh" id="%s"]\nmaterial = SubResource("%s")\nsize = Vector3(%g, %g, %g)\n' % (rid, m, size[0], size[1], size[2]))
        return rid

    # --- timeline ------------------------------------------------------------
    def ev(self, d, kind, wave=0, name=None, **ex):
        self._n += 1
        e = dict(name=name or "E%03d_%s" % (self._n, kind.title().replace("_", "")), d=d, kind=kind, wave=wave, ex=ex)
        self.events.append(e)
        return e

    def say(self, d, who, text, delay=0.0, radio=None, max_wait=None, sound=None, db=0, voice=None):
        if radio is None: radio = who == CROSS
        ex = {"speaker": q(who), "text": q(text), "radio": "true" if radio else "false"}
        if voice is not None: ex["phone_voice"] = str(voice)
        if max_wait is not None: ex["max_wait"] = "%g" % max_wait
        if delay: ex["delay"] = "%g" % delay
        if sound: ex["play_sound"] = q(sound); ex["sound_db"] = "%g" % db
        return self.ev(d, "SAY", **ex)

    def stop(self, d, wave, hold=3.0):
        return self.ev(d, "STOP_UNTIL_CLEAR", wave, min_hold="%g" % hold)

    def spawn(self, d, wave):
        return self.ev(d, "SPAWN_WAVE", wave)

    def speed_at(self, d, v, sound=None, db=0):
        e = self.ev(d, "SET_SPEED", speed="%g" % v)
        if sound: e["ex"].update(play_sound=q(sound), sound_db="%g" % db)
        return e

    def call(self, d, target, method, delay=0.0):
        ex = {"call_target": 'NodePath("../../%s")' % target, "call_method": q(method)}
        if delay: ex["delay"] = "%g" % delay
        return self.ev(d, "CALL", **ex)

    def look(self, d, target, sound=None, db=0):
        e = self.ev(d, "LOOK_AT", look_target='NodePath("../../LookTargets/%s")' % target)
        if sound: e["ex"].update(play_sound=q(sound), sound_db="%g" % db)
        return e

    def look_reset(self, d):
        return self.ev(d, "LOOK_RESET")

    def look_target(self, name, pos):
        self.looks.append((name, pos))

    # --- spawners ------------------------------------------------------------
    def sp(self, wave, pos, delay=0.0, kind="grunt", size=1.0, folk=False, chaser=None, gap=3.0, side=0.0,
           decoy=False, ram=False, impostor=False, speed=0.0, outfit=-1):
        self.spawners.append(dict(wave=wave, pos=R(pos), delay=delay, kind=kind, size=size, folk=folk or impostor,
                                  chaser=chaser, gap=gap, side=side, decoy=decoy, ram=ram, impostor=impostor, speed=speed, outfit=outfit))

    # --- scenery -------------------------------------------------------------
    def node(self, name, script, pos, ry=0.0, props=None, typ="Node3D"):
        sid = self.res_id(script)
        s = '[node name="%s" type="%s" parent="."]\ntransform = %s\nscript = ExtResource("%s")\n' % (name, typ, T(pos, ry), sid)
        for k, v in (props or {}).items():
            raw = not isinstance(v, str) or v[:1] in '"[(' or v.startswith(("Vector", "Color", "ExtResource", "NodePath", "Array")) \
                or v in ("true", "false") or re.match(r"^-?\d+(\.\d+)?$", v)
            s += "%s = %s\n" % (k, v if raw else q(v))
        self.nodes.append(s)

    def landscape(self, zones, **kw):
        """Rolling ground, horizon and plants (scenery/landscape.gd); see land.py."""
        import land
        self.node("Landscape", "res://scenery/landscape.gd", (0, 0, 0), props=land.props(zones, **kw))

    def runner_child(self, name, script, pos=(0, 0, 0)):
        """A node that rides along with the rail (under the Runner), e.g. a plane."""
        self.nodes.append('[node name="%s" type="Node3D" parent="Rail/Runner"]\ntransform = %s\nscript = ExtResource("%s")\n' % (name, T(pos), self.res_id(script)))

    def box(self, name, size, pos, color, ry=0.0, emit=0.0):
        mid = self.box_mesh(size, color, emit)
        self.nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("%s")\n' % (name, T(pos, ry), mid))

    def raw(self, text):
        self.nodes.append(text)

    # --- output --------------------------------------------------------------
    def write(self, path):
        for sp in self.spawners:
            if not sp["folk"]:
                self.res_id(ENEMIES[sp["kind"]], "PackedScene")
            if sp["chaser"]:
                self.res_id(ENEMIES[sp["chaser"]], "PackedScene")
        o = ['[gd_scene format=3]\n']
        for p, (t, i) in self.ext.items():
            o.append('[ext_resource type="%s" path="%s" id="%s"]' % (t, p, i))
        o.append('')
        sk = self.sky
        o.append('''[sub_resource type="ProceduralSkyMaterial" id="Sky_mat"]
sky_top_color = Color(%s, 1)
sky_horizon_color = Color(%s, 1)
ground_bottom_color = Color(0.02, 0.02, 0.02, 1)
ground_horizon_color = Color(%s, 1)
sun_angle_max = 1.0

[sub_resource type="Sky" id="Sky_res"]
sky_material = SubResource("Sky_mat")

[sub_resource type="Environment" id="Env"]
background_mode = 2
sky = SubResource("Sky_res")
ambient_light_source = %d
ambient_light_color = Color(%s, 1)
ambient_light_energy = %g
tonemap_mode = 2
glow_enabled = %s
glow_intensity = 0.7
fog_enabled = true
fog_light_color = Color(%s, 1)
fog_density = %g
''' % (f(sk["top"]), f(sk["horizon"]), f(sk["ground"]), self.ambient_source, f(self.ambient), self.ambient_energy, "true" if self.glow else "false", f(self.fog_color), self.fog))
        g = self.ground
        o.append('[sub_resource type="StandardMaterial3D" id="GroundMat"]\nalbedo_color = Color(%s, 1)\n' % f(g["color"]))
        o.append('[sub_resource type="PlaneMesh" id="GroundMesh"]\nmaterial = SubResource("GroundMat")\nsize = Vector2(%g, %g)\n' % g["size"])
        o += self.subres
        o.append(self.path.res("Path"))
        root = '[node name="%s" type="Node3D"]\nscript = ExtResource("%s")\nmusic = %s\nambience = %s\nreel_title = %s\nreel_subtitle = %s\nend_line = %s\n' % (
            self.name, self.res_id("res://core/reel_director.gd"), q(self.music), q(self.ambience), q(self.title), q(self.subtitle), q(self.end_line))
        if self.next_reel:
            root += 'next_reel = %s\n' % q(self.next_reel)
        for k, v in self.extra.items():
            root += '%s = %s\n' % (k, v)
        o.append(root)
        o.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("Env")\n')
        m = self.moon
        if self.light:
            L = self.light
            o.append('[node name="%s" type="DirectionalLight3D" parent="."]\ntransform = Transform3D(%s, 0, %g, 0)\nlight_color = Color(%s, 1)\nlight_energy = %g\nshadow_enabled = true\n' % (L["name"], f(L["basis"]), L["y"], f(L["color"]), L["energy"]))
        else:
          o.append('[node name="Moon" type="DirectionalLight3D" parent="."]\ntransform = Transform3D(%s, 0, 30, 0)\nlight_color = Color(%s, 1)\nlight_energy = %g\nshadow_enabled = true\n' % (f(rot(m["rx"], m["ry"])), f(m["color"]), m["energy"]))
        o.append('[node name="Ground" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("GroundMesh")\n' % T(g["center"]))
        o.append('[node name="Rail" type="Path3D" parent="."]\ncurve = SubResource("Path")\n')
        o.append('[node name="Runner" type="PathFollow3D" parent="Rail"]\nscript = ExtResource("%s")\nloop = false\nspeed = %g\n' % (self.res_id("res://rail/rail_runner.gd"), self.speed))
        o.append('[node name="Head" type="Node3D" parent="Rail/Runner"]\n')
        o.append('[node name="Camera3D" type="Camera3D" parent="Rail/Runner/Head"]\ncurrent = true\nfov = 70.0\nfar = %g\n' % self.camera_far)
        o.append('[node name="Timeline" type="Node" parent="."]\n')
        ev_id = self.res_id("res://rail/rail_event.gd")
        names = set()
        for e in self.events:
            assert e["name"] not in names, e["name"]
            names.add(e["name"])
            s = '[node name="%s" type="Node" parent="Timeline"]\nscript = ExtResource("%s")\nat_distance = %g\nkind = %d\nwave = %d\n' % (e["name"], ev_id, e["d"], KIND[e["kind"]], e["wave"])
            for k, v in e["ex"].items(): s += '%s = %s\n' % (k, v)
            o.append(s)
        o.append('[node name="Spawners" type="Node3D" parent="."]\n')
        sp_id = self.res_id("res://rail/enemy_spawner.gd")
        for i, sp in enumerate(self.spawners):
            nm = "Impostor" if sp["impostor"] else ("Folk" if sp["folk"] else ("Decoy" if sp["decoy"] else ("Ram" if sp["ram"] else sp["kind"].title())))
            s = '[node name="W%d_%s%d" type="Marker3D" parent="Spawners"]\ntransform = %s\nscript = ExtResource("%s")\nwave = %d\ndelay = %g\n' % (sp["wave"], nm, i, T(sp["pos"]), sp_id, sp["wave"], sp["delay"])
            if sp["folk"]:
                s += 'townsfolk = true\n'
                if sp["chaser"]: s += 'chaser = ExtResource("%s")\n' % self.ext[ENEMIES[sp["chaser"]]][1]
                if sp["impostor"]: s += 'impostor = true\n'
                if sp.get("outfit", -1) >= 0: s += 'outfit = %d\n' % sp["outfit"]
                s += 'chase_gap = %g\nside = %g\n' % (sp["gap"], sp["side"])
            else:
                s += 'enemy_scene = ExtResource("%s")\n' % self.ext[ENEMIES[sp["kind"]]][1]
            if sp["size"] != 1.0: s += 'size = %g\n' % sp["size"]
            if sp["decoy"]: s += 'decoy = true\n'
            if sp["ram"]: s += 'ram = true\n'
            if sp["speed"]: s += 'speed_override = %g\n' % sp["speed"]
            o.append(s)
        o += self.nodes
        o.append('[node name="LookTargets" type="Node3D" parent="."]\n')
        for name, pos in self.looks:
            o.append('[node name="%s" type="Marker3D" parent="LookTargets"]\ntransform = %s\n' % (name, T(pos)))
        o.append('[node name="Gun" type="Node" parent="."]\nscript = ExtResource("%s")\n' % self.res_id("res://core/gun.gd"))
        o.append('[node name="HUD" type="CanvasLayer" parent="."]\nscript = ExtResource("%s")\n' % self.res_id("res://ui/hud.gd"))
        open(path, "w").write("\n".join(o))
