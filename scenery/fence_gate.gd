class_name FenceGate
extends Node3D
## A split-rail fence across the road. smash() sends the boards flying as
## the truck plows through it. Local X runs across the road.

@export var width := 9.0

var smashed := false
var _boards: Array[MeshInstance3D] = []


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Fx.WOOD
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.88, 0.82)
	for i in 4:
		var x := lerpf(-width / 2, width / 2, i / 3.0)
		_board(Vector3(0.22, 1.5, 0.22), Vector3(x, 0.75, 0), wood)
	for y in [0.5, 0.95, 1.4]:
		for seg in 3:
			var x0 := lerpf(-width / 2, width / 2, seg / 3.0)
			var x1 := lerpf(-width / 2, width / 2, (seg + 1) / 3.0)
			_board(Vector3(x1 - x0, 0.16, 0.08), Vector3((x0 + x1) / 2, y, 0.12), white)
	# A hand-painted sign for the comedy.
	var sign := Label3D.new()
	sign.text = "ROAD CLOSED\nCIVIL DEFENSE QUARANTINE"
	sign.font_size = 64
	sign.pixel_size = 0.006
	sign.modulate = Color(0.1, 0.1, 0.1)
	sign.outline_size = 0
	sign.position = Vector3(0, 1.2, 0.2)
	add_child(sign)
	set_meta("sign", sign)


func smash() -> void:
	if smashed:
		return
	smashed = true
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", -10.0, "SFX", 0.15)
		sfx.play("hit", -2.0, "SFX", 0.2)
	Fx.shake(self, 0.35, 0.4)
	Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Fx.WOOD, 30, 10.0, 0.18, 1.2, 60.0, -global_basis.z, -14.0)
	var parts: Array[Node3D] = []
	parts.append_array(_boards)
	parts.append(get_meta("sign"))
	for b in parts:
		var node := b as Node3D
		var away := -global_basis.z * randf_range(4.0, 9.0) + global_basis.x * randf_range(-3.0, 3.0)
		var local_away := global_basis.inverse() * away
		var tw := node.create_tween().set_parallel(true)
		tw.tween_property(node, "position", node.position + local_away + Vector3(0, randf_range(2.0, 4.0), 0), 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "rotation", Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), 0.9)
		tw.chain().tween_property(node, "position:y", -0.5, 0.5).set_ease(Tween.EASE_IN)


func _board(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_boards.append(mi)
