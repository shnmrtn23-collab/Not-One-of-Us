"""Turns a ComfyUI image-to-3D model into a game-ready, rigged character.

    python3 art/blender/import_character.py <in.glb> <out.glb> <kind> <height_m> [tris] [skirt_hem]

kind: human | robot | hound. The scans come in as ~700k triangles facing -Y;
this script
  1. stands it on the floor, faces it the way Godot expects (-Z), scales it,
  2. cuts it to ~`tris` triangles (default 18000) and its textures to 1024 px,
  3. builds a skeleton from the model's own proportions (no manual rigging),
  4. skins it by distance to each bone (smooth at the joints),
  5. writes a .glb Godot drives through scenery/character_model.gd.

Bone names are what the game code expects:
  human/robot: hips spine chest neck head, upperarm.L/R lowerarm.L/R hand.L/R,
               thigh.L/R shin.L/R foot.L/R   (.L = the character's left, -X in Godot)
  hound:       hips spine chest neck head jaw tail, leg.FL/FR/BL/BR (+ .low)
"""
import sys, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

src, dst, kind, height = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4])
target_tris = int(sys.argv[5]) if len(sys.argv) > 5 else 18000
# Skirts and dresses: the legs only move what's below the hem (fraction of height),
# so a stride doesn't tear the skirt down the middle.
skirt_hem = float(sys.argv[6]) if len(sys.argv) > 6 else 0.0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
for o in list(bpy.context.scene.objects):
    if o is not obj and o.type != "MESH":
        o.select_set(False)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# --- 1. Orientation and size --------------------------------------------------------
# Scans face -Y (Blender). Godot's forward (-Z) is Blender +Y, so turn 180 deg.
# The hound comes side-on with its head at +X: turn it +90 deg instead.
turn = math.radians(90 if kind == "hound" else 180)
obj.data.transform(Matrix.Rotation(turn, 4, "Z"))
co = np.array([v.co[:] for v in obj.data.vertices])
mn, mx = co.min(0), co.max(0)
s = height / (mx[2] - mn[2])
obj.data.transform(Matrix.Diagonal((s, s, s, 1.0)))
co = np.array([v.co[:] for v in obj.data.vertices])
mn, mx = co.min(0), co.max(0)
offset = Vector((-(mn[0] + mx[0]) / 2, -(mn[1] + mx[1]) / 2, -mn[2]))
obj.data.transform(Matrix.Translation(offset))
# Stand it up straight: some scans lean back or forward a few degrees.
if kind in ("human", "robot"):
    co = np.array([v.co[:] for v in obj.data.vertices])
    Hh = co[:, 2].max()
    top = co[co[:, 2] > 0.85 * Hh].mean(0)
    low = co[co[:, 2] < 0.12 * Hh].mean(0)
    lean = math.atan2(top[1] - low[1], top[2] - low[2])
    if abs(math.degrees(lean)) > 8.0:  # only a real lean; feet and bellies shift the centres a little
        obj.data.transform(Matrix.Translation(Vector((0, low[1], low[2]))) @ Matrix.Rotation(lean, 4, "X") @ Matrix.Translation(Vector((0, -low[1], -low[2]))))
        co = np.array([v.co[:] for v in obj.data.vertices])
        mn, mx = co.min(0), co.max(0)
        obj.data.transform(Matrix.Diagonal((height / (mx[2] - mn[2]),) * 3 + (1.0,)))
        co = np.array([v.co[:] for v in obj.data.vertices])
        mn, mx = co.min(0), co.max(0)
        obj.data.transform(Matrix.Translation(Vector((-(mn[0] + mx[0]) / 2, -(mn[1] + mx[1]) / 2, -mn[2]))))
        print("STRAIGHTENED", round(math.degrees(lean), 1), "degrees")
obj.data.update()

# --- 2. Fewer triangles, smaller textures --------------------------------------------
tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
dec = obj.modifiers.new("dec", "DECIMATE")
dec.ratio = min(1.0, target_tris / max(1, tris))
bpy.ops.object.modifier_apply(modifier="dec")
for img in bpy.data.images:
    if img.size[0] > 1024:
        img.scale(1024, 1024)
co = np.array([v.co[:] for v in obj.data.vertices])
H = co[:, 2].max()

# --- 3. A skeleton from the model's proportions -----------------------------------------
def band(z0, z1):
    return co[(co[:, 2] >= z0 * H) & (co[:, 2] <= z1 * H)]

bones = {}  # name -> (head, tail, parent)
if kind in ("human", "robot"):
    sh = band(0.78, 0.82)
    w = np.abs(sh[:, 0]).max()
    sx = 0.78 * w if kind == "robot" else 0.88 * w
    shz = 0.805 * H if kind == "human" else 0.79 * H
    hips = Vector((0, 0, 0.52 * H))
    bones["hips"] = (hips, Vector((0, 0, 0.60 * H)), None)
    bones["spine"] = (Vector((0, 0, 0.60 * H)), Vector((0, 0, 0.70 * H)), "hips")
    bones["chest"] = (Vector((0, 0, 0.70 * H)), Vector((0, 0, 0.82 * H)), "spine")
    bones["neck"] = (Vector((0, 0, 0.82 * H)), Vector((0, 0, 0.87 * H)), "chest")
    bones["head"] = (Vector((0, 0, 0.87 * H)), Vector((0, 0, H)), "neck")
    for side, sign in (("L", -1), ("R", 1)):  # .L is -X: the character's left when facing -Z
        shoulder = Vector((sign * sx, 0, shz))
        # The hand: the point farthest out to this side between hip and shoulder
        # (arms are the widest thing there in an A-pose, and on the robot).
        cand = co[(co[:, 2] > 0.35 * H) & (co[:, 2] < 0.75 * H)]
        out = cand[:, 0] * sign
        tip_x = out.max()
        near = cand[out > tip_x - 0.03 * H]
        hand_tip = Vector(near[near[:, 2].argmin()])  # the lowest of the outermost points: fingertips
        print("ARM", side, [round(v, 3) for v in shoulder], [round(v, 3) for v in hand_tip])
        arm = hand_tip - shoulder
        elbow = shoulder + arm * 0.47
        wrist = shoulder + arm * 0.86
        bones[f"upperarm.{side}"] = (shoulder, elbow, "chest")
        bones[f"lowerarm.{side}"] = (elbow, wrist, f"upperarm.{side}")
        bones[f"hand.{side}"] = (wrist, hand_tip, f"lowerarm.{side}")
        feet = co[(co[:, 0] * sign > 0.01 * H) & (co[:, 2] < 0.06 * H)]
        fx = float(np.median(feet[:, 0])) if len(feet) else sign * 0.06 * H
        fy = float(np.median(feet[:, 1])) if len(feet) else 0.0
        hip = Vector((sign * max(0.045 * H, abs(fx) * 0.8), 0, 0.50 * H))
        ankle = Vector((fx, fy * 0.3, 0.05 * H))
        knee = (hip + ankle) / 2 + Vector((0, 0.01 * H, 0))
        toe = Vector((fx, max(fy, 0) + 0.07 * H, 0.01 * H))
        bones[f"thigh.{side}"] = (hip, knee, "hips")
        bones[f"shin.{side}"] = (knee, ankle, f"thigh.{side}")
        bones[f"foot.{side}"] = (ankle, toe, f"shin.{side}")
else:  # hound, head toward +Y
    L = co[:, 1].max() - co[:, 1].min()
    y0, y1 = co[:, 1].min(), co[:, 1].max()
    back = Vector((0, y0 + 0.28 * L, 0.62 * H))
    front = Vector((0, y1 - 0.30 * L, 0.66 * H))
    bones["hips"] = (back, back + Vector((0, 0.12 * L, 0)), None)
    bones["spine"] = (back + Vector((0, 0.12 * L, 0)), front - Vector((0, 0.1 * L, 0)), "hips")
    bones["chest"] = (front - Vector((0, 0.1 * L, 0)), front, "spine")
    headc = Vector((0, y1 - 0.12 * L, 0.72 * H))
    bones["neck"] = (front, headc - Vector((0, 0.08 * L, 0)), "chest")
    bones["head"] = (headc - Vector((0, 0.08 * L, 0)), Vector((0, y1, 0.78 * H)), "neck")
    bones["jaw"] = (headc - Vector((0, 0.02 * L, 0.06 * H)), Vector((0, y1, 0.55 * H)), "head")
    bones["tail"] = (Vector((0, y0 + 0.12 * L, 0.66 * H)), Vector((0, y0, 0.6 * H)), "hips")
    for name, fy_sign, xs in (("FL", 1, -1), ("FR", 1, 1), ("BL", -1, -1), ("BR", -1, 1)):
        q = co[(co[:, 0] * xs > 0) & ((co[:, 1] - (y0 + y1) / 2) * fy_sign > 0.15 * L) & (co[:, 2] < 0.08 * H)]
        paw = Vector(np.median(q, axis=0)) if len(q) else Vector((xs * 0.1 * H, (y0 + y1) / 2 + fy_sign * 0.3 * L, 0))
        top = Vector((paw.x * 0.8, paw.y, 0.6 * H))
        mid = Vector((paw.x, paw.y, 0.3 * H))
        bones[f"leg.{name}"] = (top, mid, "chest" if fy_sign > 0 else "hips")
        bones[f"leg.{name}.low"] = (mid, Vector((paw.x, paw.y, 0.02 * H)), f"leg.{name}")

arm_data = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", arm_data)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name, (h, t, parent) in bones.items():
    eb = arm_data.edit_bones.new(name)
    eb.head, eb.tail = h, t
for name, (h, t, parent) in bones.items():
    if parent:
        arm_data.edit_bones[name].parent = arm_data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")

# --- 4. Skin by distance to each bone ------------------------------------------------------
co = np.array([v.co[:] for v in obj.data.vertices])
names = list(bones)
d = np.zeros((len(co), len(names)))
for j, n in enumerate(names):
    a, b = np.array(bones[n][0][:]), np.array(bones[n][1][:])
    ab = b - a
    t = np.clip(((co - a) @ ab) / max(1e-9, ab @ ab), 0, 1)
    d[:, j] = np.linalg.norm(co - (a + t[:, None] * ab), axis=1)
# Keep arms off the torso and legs off each other: a bone only claims a
# vertex on its own side of the body.
for j, n in enumerate(names):
    if n.endswith(".L") or ".FL" in n or ".BL" in n:
        d[co[:, 0] > 0.01 * H, j] = 1e3
    if n.endswith(".R") or ".FR" in n or ".BR" in n:
        d[co[:, 0] < -0.01 * H, j] = 1e3
if kind in ("human", "robot"):
    arm_x = abs(bones["upperarm.L"][0].x) * (0.92 if kind == "human" else 0.85)
    leg_top = (skirt_hem if skirt_hem > 0 else 0.47) * H
    for j, n in enumerate(names):
        if n.split(".")[0] in ("upperarm", "lowerarm", "hand"):
            # Arms only claim what's outside the torso - and, lower down, what's
            # out at the arm itself, not a skirt or hip the hand hangs next to.
            side = n.split(".")[1]
            sh_, tip = np.array(bones[f"upperarm.{side}"][0][:]), np.array(bones[f"hand.{side}"][1][:])
            ax = tip - sh_
            t = np.clip(((co - sh_) @ ax) / (ax @ ax), 0, 1)
            axis_x = np.abs(sh_[0] + t * ax[0])
            reach = 0.035 * H if kind == "human" else 0.07 * H
            # ...and only what lies in a narrow cone down the arm from the shoulder.
            rel = co - sh_
            ln = np.linalg.norm(rel, axis=1) + 1e-9
            cos_a = (rel @ (ax / np.linalg.norm(ax))) / ln
            perp = np.linalg.norm(rel - np.outer(t * 0 + (rel @ ax) / (ax @ ax), ax), axis=1)
            cone = 0.82 if kind == "human" else 0.7   # about 35 / 45 degrees
            outside = ((ln > 0.05 * H) & (cos_a < cone)) | (perp > (0.07 if kind == "human" else 0.14) * H)
            d[(np.abs(co[:, 0]) < arm_x) | (np.abs(co[:, 0]) < axis_x - reach) | outside, j] = 1e3
        if n.split(".")[0] in ("thigh", "shin", "foot"):
            d[co[:, 2] > leg_top, j] = 1e3        # legs: only below the crotch (or hem)
wts = 1.0 / (d + 0.004 * H) ** 6
order = np.argsort(-wts, axis=1)[:, :3]
groups = {n: obj.vertex_groups.new(name=n) for n in names}
for i in range(len(co)):
    top = order[i]
    ws = wts[i, top]
    ws = ws / ws.sum()
    for j, wv in zip(top, ws):
        if wv > 0.02:
            groups[names[j]].add([i], float(wv), "REPLACE")
mod = obj.modifiers.new("Armature", "ARMATURE")
mod.object = rig
obj.parent = rig
obj.name = "Body"

# --- 5. Export ----------------------------------------------------------------------------
for o in bpy.context.scene.objects:
    o.select_set(o in (obj, rig))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=True,
                          export_skins=True, export_animations=False, export_yup=True,
                          export_image_format="JPEG", export_jpeg_quality=88)
print("WROTE", dst, "tris", sum(len(p.vertices) - 2 for p in obj.data.polygons), "bones", len(names), "H", round(H, 2))
