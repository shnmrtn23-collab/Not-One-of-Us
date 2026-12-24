class_name Barn
extends Node3D
## Gray-box barn with big double doors on its local +X side.
## burst_open() blows the doors out for the ambush.

signal doors_opened

const W := 9.0    # along X (depth)
const L := 12.0   # along Z (length)
const H := 5.0    # wall height
const DOOR_W := 4.4
const DOOR_H := 4.0

var opened := false
var _doors: Array[Node3D] = []


func _ready() -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.55, 0.16, 0.12)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.9, 0.88, 0.82)
	var roof := StandardMaterial3D.new()
	roof.albedo_color = Color(0.22, 0.2, 0.2)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.04, 0.04)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Back and side walls.
	_box(Vector3(0.3, H, L), Vector3(-W / 2, H / 2, 0), red)
	_box(Vector3(W, H, 0.3), Vector3(0, H / 2, -L / 2), red)
	_box(Vector3(W, H, 0.3), Vector3(0, H / 2, L / 2), red)
	# Front wall with a door-sized gap in the middle.
	var side := (L - DOOR_W) / 2
	_box(Vector3(0.3, H, side), Vector3(W / 2, H / 2, -(DOOR_W + side) / 2), red)
	_box(Vector3(0.3, H, side), Vector3(W / 2, H / 2, (DOOR_W + side) / 2), red)
	_box(Vector3(0.3, H - DOOR_H, DOOR_W), Vector3(W / 2, DOOR_H + (H - DOOR_H) / 2, 0), red)
	# Dark interior so the doorway reads as a black mouth.
	_box(Vector3(W - 0.6, H - 0.2, L - 0.6), Vector3(0, H / 2, 0), dark)
	# Gabled roof: two slabs.
	for s in [-1.0, 1.0]:
		var slab := _box(Vector3(W * 0.62, 0.25, L + 0.6), Vector3(s * W * 0.25, H + 1.2, 0), roof)
		slab.rotation_degrees.z = -s * 32.0
	# Hayloft door, white X trim on the front.
	_box(Vector3(0.1, 1.2, 1.4), Vector3(W / 2 + 0.16, H + 0.3, 0), dark)

	# The doors, hinged at their outer edges so they swing outward.
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(W / 2 + 0.2, 0, s * DOOR_W / 2)
		add_child(hinge)
		var panel := _box(Vector3(0.15, DOOR_H, DOOR_W / 2), Vector3(0, DOOR_H / 2, -s * DOOR_W / 4), red, hinge)
		var x1 := _box(Vector3(0.05, 0.18, DOOR_W * 0.62), Vector3(0.1, 0, 0), trim, panel)
		x1.rotation_degrees.x = 52.0
		var x2 := _box(Vector3(0.05, 0.18, DOOR_W * 0.62), Vector3(0.1, 0, 0), trim, panel)
		x2.rotation_degrees.x = -52.0
		_doors.append(hinge)


## World point at the middle of the doorway (for camera look-at).
func doorway() -> Vector3:
	return to_global(Vector3(W / 2 + 0.5, 2.0, 0))


func burst_open() -> void:
	if opened:
		return
	opened = true
	for i in _doors.size():
		var s := -1.0 if i == 0 else 1.0
		var tw := create_tween()
		tw.tween_property(_doors[i], "rotation_degrees:y", s * 115.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.amount = 40
	dust.lifetime = 1.6
	dust.explosiveness = 0.9
	dust.direction = Vector3(1, 0.3, 0)
	dust.spread = 50.0
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 7.0
	dust.gravity = Vector3(0, -2, 0)
	var puff := SphereMesh.new()
	puff.radius = 0.25
	puff.height = 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.68, 0.55)
	puff.material = mat
	dust.mesh = puff
	dust.position = Vector3(W / 2 + 0.5, 1.5, 0)
	add_child(dust)
	dust.emitting = true
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", -12.0, "SFX", 0.1)
		sfx.movie("chitter", 0.0)
	doors_opened.emit()


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
