class_name SupplyDrop
extends Node3D
## A Civil Defense supply crate drifting down on a parachute. Shoot it to
## collect it. Ride it on the camera's Head so it stays in view while it falls.

signal collected(kind: int, by_player: int)

enum Kind { SPEED_LOADER, BUG_BOMB, FIRST_AID }

const NAMES := ["SPEED LOADER", "FLARE", "FIRST AID"]

@export var kind: Kind = Kind.SPEED_LOADER
## Seconds to fall from the top of the view to the bottom.
@export var fall_time := 9.0
@export var start_offset := Vector3(2.2, 3.4, -10.0)
@export var end_offset := Vector3(2.6, -2.4, -10.0)

var _t := 0.0
var _done := false
var _band: StandardMaterial3D
var _model: Node3D


func _ready() -> void:
	position = start_offset
	_model = Node3D.new()
	_model.scale = Vector3.ONE * 1.25
	add_child(_model)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.62, 0.6, 0.55)
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.7, 0.7)
	_mesh(box, wood, Vector3.ZERO)
	_band = StandardMaterial3D.new()
	_band.albedo_color = Color(1, 1, 1)
	_band.emission_enabled = true
	_band.emission = Color(1, 1, 0.95)
	var band := BoxMesh.new()
	band.size = Vector3(0.94, 0.1, 0.74)
	_mesh(band, _band, Vector3(0, 0.18, 0))
	_mesh(band, _band, Vector3(0, -0.18, 0))
	# Parachute: a shallow dome and four cords.
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color(0.92, 0.9, 0.86)
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dome := SphereMesh.new()
	dome.radius = 1.1
	dome.height = 1.1
	dome.is_hemisphere = true
	_mesh(dome, silk, Vector3(0, 1.75, 0), Vector3(1, 0.55, 1))
	var cord := CylinderMesh.new()
	cord.top_radius = 0.012
	cord.bottom_radius = 0.012
	cord.height = 1.55
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.15, 0.15, 0.15)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var mid := Vector3(c.x * 0.6, 1.0, c.y * 0.5)
		var tilt := Vector3(rad_to_deg(atan2(c.y * 0.5, 1.4)), 0, -rad_to_deg(atan2(c.x * 0.6, 1.4)))
		_mesh(cord, dark, mid, Vector3.ONE, tilt)

	var label := Label3D.new()
	label.text = NAMES[kind]
	label.font_size = 72
	label.pixel_size = 0.0065
	label.outline_size = 20
	label.outline_modulate = Color.BLACK
	label.position = Vector3(0, -0.7, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	_model.add_child(label)

	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 1.3, 1.2)  # a forgiving target
	cs.shape = shape
	zone.add_child(cs)
	add_child(zone)
	Sfx.play("ping", -4.0)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var k := clampf(_t / fall_time, 0.0, 1.0)
	position = start_offset.lerp(end_offset, k) + Vector3(sin(_t * 1.3) * 0.35, 0, 0)
	_model.rotation.z = sin(_t * 1.3 + 0.6) * 0.12
	_model.rotation.y += delta * 0.6
	_band.emission_energy_multiplier = 0.6 + 0.8 * (0.5 + 0.5 * sin(_t * 7.0))
	if k >= 1.0:
		_done = true
		queue_free()  # missed it


func is_collected() -> bool:
	return _done


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if _done:
		return false
	_done = true
	collected.emit(kind, player_id)
	Fx.burst(get_parent(), global_position, Color(1, 1, 1), 18)
	Sfx.play("reload", 0.0)
	queue_free()
	return true


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(mi)
