"""Helpers for the Cotton Hollow kit: boxes in Godot axes, named materials,
bake to one object, export one .glb per piece.

Conventions (see art/README.md):
  - Write every coordinate in Godot axes (x right, y up, -z away from the
    street); g2b() converts to Blender's (x, -z, y).
  - Material names are the contract with Godot: scenery/kit.gd recolours by
    name (Siding, Trim, Brick, Roof, Door, Shutter, Awning, Sign, Wood,
    Metal, Concrete, Cotton, Canvas). Names starting with K_ keep their own
    colour (K_Glass, K_Bulb, K_Dark).
  - Bevels: small bevel + harden normals on every box, so edges catch the
    moonlight. In black-and-white, shape and edge light do the work colour
    can't.
"""
import math
import os

import bpy  # must come first when running as the pip bpy module
import bmesh

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "textures")

# Default colours (linear-ish sRGB). The film shader turns everything grey,
# so what matters is VALUE: siding light, brick mid, roofs dark, glass black.
COLORS = {
    "Siding": (0.86, 0.85, 0.80), "Trim": (0.95, 0.95, 0.93),
    "Brick": (0.55, 0.36, 0.30), "Roof": (0.22, 0.22, 0.24),
    "Door": (0.30, 0.22, 0.17), "Shutter": (0.18, 0.22, 0.20),
    "Awning": (0.80, 0.80, 0.78), "Sign": (0.93, 0.92, 0.86),
    "Wood": (0.48, 0.38, 0.28), "Metal": (0.40, 0.41, 0.43),
    "Concrete": (0.68, 0.67, 0.64), "Cotton": (0.96, 0.96, 0.94),
    "Canvas": (0.30, 0.30, 0.28),
    "K_Glass": (0.03, 0.04, 0.05), "K_Bulb": (1.0, 0.97, 0.85),
    "K_Dark": (0.06, 0.06, 0.06), "K_Hay": (0.80, 0.70, 0.42),
    # Plants and ground (kit_plants.py). These are LINEAR values: glTF turns
    # them into sRGB on import, so 0.03 shows as about 0.19 grey. Leaves
    # dark, moss and cotton light, so a tree reads as a dark mass with a
    # pale beard against the sky; grass sits just above the ground's grey.
    "Leaf": (0.05, 0.062, 0.045), "Leaf2": (0.08, 0.095, 0.06), "Bark": (0.085, 0.07, 0.06),
    "Moss": (0.36, 0.38, 0.33), "Grass": (0.085, 0.095, 0.06), "Kudzu": (0.06, 0.08, 0.048),
    "Rock": (0.17, 0.165, 0.155), "Stalk": (0.2, 0.18, 0.11),
    # Vehicles: Paint is the body colour, repainted per car.
    "Paint": (0.42, 0.42, 0.4),
    # Farm: barn red sits mid-dark on film.
    "Barn": (0.22, 0.05, 0.035),
    # Alien things: pale silk, leathery seed husk.
    "Silk": (0.55, 0.58, 0.5), "Husk": (0.22, 0.2, 0.14),
    # A window lit from inside: warm and glowing.
    "K_Lit": (1.0, 0.85, 0.55),
    # Creek mud: dark and wet, below the grass.
    "K_Mud": (0.045, 0.038, 0.03),
}


def g2b(x, y, z):
    return (x, -z, y)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


_mats = {}


def mat(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    c = COLORS.get(name, (0.7, 0.7, 0.7))
    bsdf.inputs["Base Color"].default_value = (*c, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
    if name == "K_Glass":
        bsdf.inputs["Roughness"].default_value = 0.08
        bsdf.inputs["Metallic"].default_value = 0.0
    if name == "Metal":
        bsdf.inputs["Metallic"].default_value = 0.6
        bsdf.inputs["Roughness"].default_value = 0.5
    if name == "K_Lit":
        bsdf.inputs["Emission Color"].default_value = (*c, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.4
    if name == "K_Bulb":
        bsdf.inputs["Emission Color"].default_value = (*c, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 4.0
    tex = os.path.join(TEX, name.lower() + ".png")
    if os.path.exists(tex):
        img = bpy.data.images.load(tex, check_existing=True)
        node = m.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = img
        m.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def box(size, pos, material, bevel=0.012, rot=(0, 0, 0), name="part", uv_scale=1.0):
    """A box `size` (Godot x, y, z) centred at `pos` (Godot axes), rotated by
    `rot` degrees about Godot x, y, z (applied in that order)."""
    sx, sy, sz = size
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sz
        v.co.z *= sy
    _box_uvs(bm, uv_scale)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    rx, ry, rz = rot
    # Godot X stays X; Godot Y is Blender Z; Godot Z is Blender -Y.
    ob.rotation_mode = "XZY"
    ob.rotation_euler = (math.radians(rx), math.radians(-rz), math.radians(ry))
    me.materials.append(mat(material))
    if bevel > 0:
        m = ob.modifiers.new("Bevel", "BEVEL")
        m.width = bevel
        m.segments = 1
        m.limit_method = "ANGLE"
        m.harden_normals = True
    return ob


def cyl(radius, height, pos, material, verts=12, rot=(0, 0, 0), name="cyl", bevel=0.0):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=radius, radius2=radius, depth=height)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    rx, ry, rz = rot
    ob.rotation_mode = "XZY"
    ob.rotation_euler = (math.radians(rx), math.radians(-rz), math.radians(ry))
    me.materials.append(mat(material))
    if bevel > 0:
        m = ob.modifiers.new("Bevel", "BEVEL")
        m.width = bevel
        m.segments = 1
        m.limit_method = "ANGLE"
        m.harden_normals = True
    return ob


def cone(r1, r2, height, pos, material, verts=8, rot=(0, 0, 0), name="cone"):
    """A tapered cylinder standing on `pos` (its base), radius r1 at the
    bottom and r2 at the top, turned by `rot` degrees (Godot x, y, z) about
    its base - so a branch leans out from where it joins the trunk."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=r1, radius2=max(r2, 0.001), depth=height)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, height / 2.0))
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    rx, ry, rz = rot
    ob.rotation_mode = "XZY"
    ob.rotation_euler = (math.radians(rx), math.radians(-rz), math.radians(ry))
    me.materials.append(mat(material))
    return ob


def blob(radius, pos, material, scale=(1, 1, 1), subdiv=1, jitter=0.18, seed=0, name="blob", flat_bottom=False):
    """A lumpy low-poly ball (Godot-axes `scale`): canopies, shrubs, rocks,
    kudzu. Faceted on purpose - flat faces catch the moonlight in clear
    planes, which reads better in grey than smooth shading."""
    import random
    rnd = random.Random(seed)
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
    sx, sy, sz = scale
    for v in bm.verts:
        k = 1.0 + rnd.uniform(-jitter, jitter)
        v.co.x *= k * sx
        v.co.y *= k * sz
        v.co.z *= k * sy
        if flat_bottom and v.co.z < -radius * sy * 0.35:
            v.co.z = -radius * sy * 0.35
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    me.materials.append(mat(material))
    return ob


def blade(width, height, pos, material, lean=(0, 0, 0), name="blade"):
    """One flat two-sided triangle standing on `pos`: grass, corn leaves, reeds."""
    me = bpy.data.meshes.new(name)
    w = width / 2.0
    pts = [(-w, 0, 0), (w, 0, 0), (0, height, 0)]
    me.from_pydata([g2b(*p) for p in pts], [], [(0, 1, 2), (2, 1, 0)])
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    rx, ry, rz = lean
    ob.rotation_mode = "XZY"
    ob.rotation_euler = (math.radians(rx), math.radians(-rz), math.radians(ry))
    me.materials.append(mat(material))
    return ob


def wedge(width, height, depth, pos, material, name="wedge"):
    """A gable triangle prism: base `width` along x, peak `height` up, `depth` along z."""
    me = bpy.data.meshes.new(name)
    w, h, d = width / 2.0, height, depth / 2.0
    pts = [(-w, 0, d), (w, 0, d), (0, h, d), (-w, 0, -d), (w, 0, -d), (0, h, -d)]
    verts = [g2b(*p) for p in pts]
    faces = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    me.materials.append(mat(material))
    return ob


def gable(depth, rise, thick, pos, material, name="gable"):
    """A triangle in the z-y plane (base `depth` along z, peak `rise` up),
    `thick` along x."""
    me = bpy.data.meshes.new(name)
    d, h, t = depth / 2.0, rise, thick / 2.0
    pts = [(t, 0, d), (t, 0, -d), (t, h, 0), (-t, 0, d), (-t, 0, -d), (-t, h, 0)]
    verts = [g2b(*p) for p in pts]
    faces = [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = g2b(*pos)
    me.materials.append(mat(material))
    return ob


def _box_uvs(bm, scale):
    """World-ish planar UVs (1 UV unit = 1 m / scale) so tiling textures line up."""
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for loop in f.loops:
            co = loop.vert.co
            if ax == 0:
                loop[uv].uv = (co.y * scale, co.z * scale)
            elif ax == 1:
                loop[uv].uv = (co.x * scale, co.z * scale)
            else:
                loop[uv].uv = (co.x * scale, co.y * scale)


def bake(name):
    """Apply modifiers and join every object in the scene into one called `name`."""
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.name = name
    ob.data.name = name
    return ob


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def export(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="EXPORT")
