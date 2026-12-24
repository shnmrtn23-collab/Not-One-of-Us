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
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.15, 0.15, 0.16)
	_band_mat = StandardMaterial3D.new()
	_band_mat.albedo_color = Color(0.95, 0.9, 0.8)
	_band_mat.emission_enabled = true
	_band_mat.emission = Color(1, 0.95, 0.85)
	var zone_size := Vector3(0.9, 2.0, 0.7)
	var zone_pos := Vector3(0, 1.0, 0)
	if truck:
		_add_mesh(_box(2.4, 2.0, 6.0), body, Vector3(0, 1.6, 0))
		_add_mesh(_box(2.4, 1.8, 2.0), dark, Vector3(0, 1.5, -4.0))
		_add_mesh(_box(2.5, 0.25, 6.1), _band_mat, Vector3(0, 2.0, 0))
		for z in [-4.0, -1.5, 2.0]:
			for x in [-1.1, 1.1]:
				var w := CylinderMesh.new()
				w.top_radius = 0.5
				w.bottom_radius = 0.5
				w.height = 0.35
				_add_mesh(w, dark, Vector3(x, 0.5, z), Vector3.ONE, Vector3(0, 0, 90))
		zone_size = Vector3(2.6, 2.4, 6.4)
		zone_pos = Vector3(0, 1.6, 0)
	else:
		_add_mesh(_box(0.8, 1.7, 0.6), body, Vector3(0, 0.85, 0))
		_add_mesh(_box(0.9, 0.5, 0.65), _band_mat, Vector3(0, 1.95, 0))  # lit globe-top
		_add_mesh(_box(0.5, 0.35, 0.05), dark, Vector3(0, 1.2, -0.31))   # dial face
		_add_mesh(_box(0.08, 0.6, 0.08), dark, Vector3(0.45, 1.0, 0))    # hose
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
