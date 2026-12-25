class_name CharacterModel
extends Node3D
## A rigged character from models/characters/ (made by art/blender/import_character.py
## from the ComfyUI scans), posed by the same pivot nodes the old box figures
## swung. Link a pivot to a bone and the bone copies the pivot's rotation each
## frame, so the existing walk cycles, flailing and stares drive the model:
##
##     var m := CharacterModel.make("mabel", self)
##     m.link("thigh.L", _legs[0]); m.link("upperarm.L", _arms[0], true)
##
## `hang` limbs treat the pivot's rest as "hanging straight down", as the box
## figures did; the model's A-pose arm is turned to match first.

const DIR := "res://models/characters/"

var skeleton: Skeleton3D
var _links: Array[Dictionary] = []


static func exists(model_name: String) -> bool:
	return model_name != "" and ResourceLoader.exists(DIR + model_name + ".glb")


## Loads a character under `parent`, or returns null if there's no such model yet.
static func make(model_name: String, parent: Node3D) -> CharacterModel:
	if not exists(model_name):
		return null
	var m := CharacterModel.new()
	m.name = "Model"
	var scene: Node3D = (load(DIR + model_name + ".glb") as PackedScene).instantiate()
	m.add_child(scene)
	m.skeleton = scene.find_children("*", "Skeleton3D", true, false)[0] if not scene.find_children("*", "Skeleton3D", true, false).is_empty() else null
	parent.add_child(m)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 2.0  # skinned: don't cull a raised arm
	return m


func _ready() -> void:
	process_priority = 100  # after the owner has swung its pivots this frame


## Copy `pivot`'s rotation onto `bone` every frame.
func link(bone: String, pivot: Node3D, hang := false) -> void:
	if skeleton == null or pivot == null:
		return
	var b := skeleton.find_bone(bone)
	if b < 0:
		return
	var g := skeleton.get_bone_global_rest(b)
	var p := skeleton.get_bone_parent(b)
	var pg := skeleton.get_bone_global_rest(p) if p >= 0 else Transform3D()
	var fix := Quaternion()
	if hang:
		# Rest direction of the limb (bone runs head -> tail along its local +Y).
		var dir := (g.basis * Vector3.UP).normalized()
		fix = Quaternion(dir, Vector3.DOWN)
	_links.append({"bone": b, "pivot": pivot, "g": g.basis.get_rotation_quaternion(), "pg": pg.basis.get_rotation_quaternion(), "fix": fix})


func _process(_delta: float) -> void:
	for l in _links:
		var pivot: Node3D = l.pivot
		if not is_instance_valid(pivot):
			continue
		var q: Quaternion = pivot.quaternion * l.fix
		var global_rot: Quaternion = q * l.g
		skeleton.set_bone_pose_rotation(l.bone, (l.pg.inverse() * global_rot).normalized())


## The frontmost point (-Z) of the model between two heights, in its own space
## (e.g. where a robot's face is, to put a visor on it).
func front_z(y0: float, y1: float) -> float:
	var best := 0.0
	for mi in find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for si in mesh.get_surface_count():
			var verts: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in verts:
				if v.y >= y0 and v.y <= y1 and v.z < best:
					best = v.z
	return best


## Tint every material (for hit flashes); `amount` 0 = normal.
func flash(color: Color, amount: float) -> void:
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if amount <= 0.0:
			m.material_overlay = null
			continue
		var o := m.material_overlay as StandardMaterial3D
		if o == null:
			o = StandardMaterial3D.new()
			o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.material_overlay = o
		o.albedo_color = Color(color, amount)
