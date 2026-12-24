class_name GasPump
extends DynamiteCrate
## A gas pump full of high-test: shoot it and it goes up like the dynamite.
## (Also the fuel truck at Hatcher's airfield, with `truck` on.)

@export var truck := false
@export var label_text := ""


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.82, 0.8, 0.76)
	_band_mat = StandardMaterial3D.new()
	_band_mat.albedo_color = Color(0.95, 0.9, 0.8)
	_band_mat.emission_enabled = true
	_band_mat.emission = Color(1, 0.95, 0.85)
	var zone_size := Vector3(0.9, 2.0, 0.7)
	var zone_pos := Vector3(0, 1.0, 0)
	# The truck and the pump are kit pieces (art/blender/kit_vehicles.py); the
	# glowing band stays here so it can pulse as a hint.
	if truck:
		Kit.place("fuel_truck", _model, Vector3.ZERO, 0.0, {"Paint": body.albedo_color})
		var ring := CylinderMesh.new()
		ring.top_radius = 1.05
		ring.bottom_radius = 1.05
		ring.height = 0.3
		_add_mesh(ring, _band_mat, Vector3(0, 2.0, 0.2), Vector3.ONE, Vector3(90, 0, 0))
		zone_size = Vector3(2.6, 2.4, 6.4)
		zone_pos = Vector3(0, 1.6, 0)
	else:
		Kit.place("gas_pump", _model, Vector3.ZERO, 0.0, {"Paint": body.albedo_color})
		var globe := SphereMesh.new()
		globe.radius = 0.3
		globe.height = 0.5
		_add_mesh(globe, _band_mat, Vector3(0, 1.95, 0))  # lit globe-top
	var label := Label3D.new()
	label.text = label_text if label_text != "" else ("FUEL" if truck else "HIGH-TEST")
	label.font_size = 96
	label.pixel_size = 0.004 if not truck else 0.008
	label.outline_size = 24
	label.outline_modulate = Color(0, 0, 0)
	label.position = Vector3(0, 2.6 if not truck else 3.0, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.no_depth_test = true
	label.render_priority = 5
	_model.add_child(label)
	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = zone_size
	cs.shape = shape
	cs.position = zone_pos
	zone.add_child(cs)
	add_child(zone)


func start_hint(seconds := 6.0) -> void:
	await get_tree().create_timer(seconds, false).timeout
	var d := _director()
	if _done or d == null or d._finished or d.runner.moving:
		return
	d.say("GUS", "Shoot the fuel truck! Blow 'em sky high!" if truck else "Them pumps are full of high-test - light 'em up!", 2.6, false, true)


func _director() -> ReelDirector:
	var n := get_parent()
	while n and not (n is ReelDirector):
		n = n.get_parent()
	return n as ReelDirector


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b
