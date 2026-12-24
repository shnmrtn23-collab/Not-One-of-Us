class_name Kit
extends RefCounted
## Places pieces of the Cotton Hollow kit (models/kit/*.glb, built by
## art/blender/build_kit.py).
##
## Recolouring: materials are matched by name. Pass {"Siding": Color(...)}
## to repaint one instance; names starting with K_ never change. Everything
## ends up grey under the film shader, so think in VALUES: siding light,
## brick mid, roofs and shutters dark, glass black.

const DIR := "res://models/kit/"
## Paint names the kit uses (see art/README.md).
const KEYS := ["Siding", "Trim", "Brick", "Roof", "Door", "Shutter", "Awning", "Sign",
	"Wood", "Metal", "Concrete", "Cotton", "Canvas",
	"Leaf", "Leaf2", "Bark", "Moss", "Grass", "Kudzu", "Rock", "Stalk",
	"Paint", "Barn", "Silk", "Husk"]

static var _cache := {}


static func scene(piece: String) -> PackedScene:
	if not _cache.has(piece):
		_cache[piece] = load(DIR + piece + ".glb")
	return _cache[piece]


static func has(piece: String) -> bool:
	return ResourceLoader.exists(DIR + piece + ".glb")


## Adds `piece` under `parent` at `pos` (local), turned `rot_y` degrees.
static func place(piece: String, parent: Node3D, pos := Vector3.ZERO, rot_y := 0.0, colors := {}, scale := 1.0) -> Node3D:
	var ps := scene(piece)
	if ps == null:
		push_warning("Kit: no piece called %s" % piece)
		return null
	var n := ps.instantiate() as Node3D
	n.name = piece.to_pascal_case()
	n.set_meta("kit_piece", piece)
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	if not colors.is_empty():
		recolor(n, colors)
	return n


## Swaps the named paints on every mesh under `root`.
static func recolor(root: Node, colors: Dictionary) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var base := m.mesh.surface_get_material(s)
			if base == null:
				continue
			var key := base.resource_name
			if key.begins_with("K_") or not colors.has(key):
				continue
			var mat := base.duplicate() as BaseMaterial3D
			mat.albedo_color = colors[key]
			m.set_surface_override_material(s, mat)


## Takes every mesh under `root` out of the fog (for things far up in the
## sky, like the mothership, that should stay a crisp shape).
static func no_fog(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var base := m.get_active_material(s)
			if base is BaseMaterial3D:
				var mat := base.duplicate() as BaseMaterial3D
				mat.disable_fog = true
				m.set_surface_override_material(s, mat)


## Physics layer for solid scenery. Shots (core/gun.gd's ray) stop on it; it
## isn't in any enemy's or pickup's mask, so nothing walks into it.
const BLOCK_LAYER := 8


## A box that stops bullets: `size` centred at `center`, local to `parent`.
## Keep it a little inside the visible walls so anything standing at a door,
## a window or on the roof is still in the open.
static func block(parent: Node3D, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "ShotBlock"
	body.collision_layer = BLOCK_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = center
	parent.add_child(body)
	return body
