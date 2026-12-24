class_name Mothership
extends Node3D
## The mothership: a saucer the size of a county, hanging over Cotton
## Hollow. Outside, rim lights and a hatch in its belly; beam_on() lowers
## the tractor beam that hauls the crop duster in. Inside (local coords,
## floor at y = FLOOR): the landing bay, a corridor of copy tubes, the core
## chamber where the Overseer hangs, an east corridor, and the east hangar
## where Gus's truck has been parked since the cotton field - with a door
## in the rim. alarm() starts the ship coming apart; board_truck(),
## open_rim(), explode() run the escape.

const FLOOR := -12.2
const R := 110.0

var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _alarm_lights: Array[OmniLight3D] = []
var _alarm := false
var _rim_door: Node3D
var _truck: Node3D
var _exterior: Node3D
var _t := 0.0
var exploded := false


func _ready() -> void:
	_build_exterior()
	_build_interior()


func _build_exterior() -> void:
	_exterior = Node3D.new()
	add_child(_exterior)
	var hull := SetKit.mat(Color(0.62, 0.63, 0.68))
	var dark := SetKit.mat(Color(0.22, 0.22, 0.25))
	hull.disable_fog = true
	dark.disable_fog = true
	var lower := CylinderMesh.new()
	lower.top_radius = R
	lower.bottom_radius = 55.0
	lower.height = 14.0
	lower.radial_segments = 48
	SetKit.mesh(_exterior, lower, Vector3(0, -8.0, 0), dark)
	var upper := CylinderMesh.new()
	upper.top_radius = 48.0
	upper.bottom_radius = R
	upper.height = 12.0
	upper.radial_segments = 48
	SetKit.mesh(_exterior, upper, Vector3(0, 5.0, 0), hull)
	var dome := SphereMesh.new()
	dome.radius = 40.0
	dome.height = 40.0
	SetKit.mesh(_exterior, dome, Vector3(0, 11.0, 0), hull)
	_rim_mat = SetKit.mat(Color(1, 1, 0.92), 6.0)
	_rim_mat.disable_fog = true
	var bulb := SphereMesh.new()
	bulb.radius = 1.4
	bulb.height = 2.8
	for i in 64:
		var a := TAU * i / 64.0
		SetKit.mesh(_exterior, bulb, Vector3(cos(a) * (R + 0.5), -1.0, sin(a) * (R + 0.5)), _rim_mat)
	# The belly hatch: a glowing ring where the beam comes out.
	var ring := SetKit.mat(Color(1, 1, 0.95), 4.0)
	ring.disable_fog = true
	SetKit.cyl(_exterior, 7.0, 7.0, 0.6, Vector3(0, -15.2, 60.0), ring, Vector3.ZERO, 24)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.albedo_color = Color(1, 1, 0.92, 0.0)
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.disable_fog = true
	var cone := CylinderMesh.new()
	cone.top_radius = 6.0
	cone.bottom_radius = 26.0
	cone.height = 140.0
	_beam = SetKit.mesh(self, cone, Vector3(0, -15.5 - 70.0, 60.0), _beam_mat)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, -30, 60)
	glow.light_energy = 3.0
	glow.omni_range = 90.0
	add_child(glow)


func _build_interior() -> void:
	var wall := SetKit.mat(Color(0.55, 0.57, 0.62))
	var dark := SetKit.mat(Color(0.18, 0.18, 0.21))
	var lit := SetKit.mat(Color(0.95, 1.0, 1.0), 2.5)
	var floor_m := SetKit.mat(Color(0.35, 0.36, 0.4))
	var F := FLOOR
	# Landing bay: z +70 .. +10, x -22 .. 22, with the hatch hole at z 60.
	_floor(Rect2(-22, 10, 44, 44), F, floor_m)        # z 10..54
	_floor(Rect2(-22, 66, 44, 4), F, floor_m)         # z 66..70
	_floor(Rect2(-22, 54, 16, 12), F, floor_m)        # beside the hole
	_floor(Rect2(6, 54, 16, 12), F, floor_m)
	_room(Vector3(0, 0, 40), Vector3(44, 11, 60), wall, [Vector2(0, -1)])
	SetKit.box(self, Vector3(44, 0.6, 60), Vector3(0, F + 11.3, 40), dark)
	for i in 5:
		SetKit.box(self, Vector3(0.3, 10, 0.3), Vector3(-21, F + 5, 14 + i * 12), lit)
		SetKit.box(self, Vector3(0.3, 10, 0.3), Vector3(21, F + 5, 14 + i * 12), lit)
	# Corridor of copy tubes: z +10 .. -50, x -5 .. 5.
	_floor(Rect2(-5, -50, 10, 60), F, floor_m)
	SetKit.box(self, Vector3(0.6, 9, 60), Vector3(-5.3, F + 4.5, -20), wall)
	SetKit.box(self, Vector3(0.6, 9, 60), Vector3(5.3, F + 4.5, -20), wall)
	SetKit.box(self, Vector3(11, 0.5, 60), Vector3(0, F + 9.2, -20), dark)
	var glass := SetKit.mat(Color(0.8, 0.9, 1.0))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.3
	var copy := SetKit.mat(Color(0.85, 0.88, 0.8), 0.8)
	for i in 6:
		for s in [-1.0, 1.0]:
			var p := Vector3(s * 4.0, F, 4.0 - i * 9.5)
			SetKit.cyl(self, 0.9, 0.9, 3.0, p + Vector3(0, 1.5, 0), glass, Vector3.ZERO, 12)
			SetKit.box(self, Vector3(0.45, 1.5, 0.3), p + Vector3(0, 1.0, 0), copy)
			var h := SphereMesh.new()
			h.radius = 0.2
			h.height = 0.4
			SetKit.mesh(self, h, p + Vector3(0, 1.95, 0), copy)
			SetKit.box(self, Vector3(1.0, 0.15, 1.0), p + Vector3(0, 3.1, 0), lit)
	# Core chamber: a tall round room centered at z -80.
	var cz := -80.0
	_floor(Rect2(-24, cz - 24, 48, 48), F, floor_m)
	for i in 20:
		var a := TAU * i / 20.0
		var p := Vector3(cos(a) * 24.0, F + 10.0, cz + sin(a) * 24.0)
		# Leave gaps for the corridor (south, i 5) and the east door (i 3).
		if i == 3 or i == 5:
			SetKit.box(self, Vector3(8.0, 4.0, 0.8), p + Vector3(0, 6, 0), wall).rotation.y = -a + PI / 2
			continue
		var w := SetKit.box(self, Vector3(8.0, 20.0, 0.8), p, wall)
		w.rotation.y = -a + PI / 2
		SetKit.box(self, Vector3(0.4, 18.0, 0.2), p + Vector3(-cos(a), 0, -sin(a)) * 0.5, lit).rotation.y = -a + PI / 2
	SetKit.cyl(self, 24.5, 24.5, 0.6, Vector3(0, F + 20.3, cz), dark, Vector3.ZERO, 24)
	SetKit.cyl(self, 6.0, 6.0, 0.3, Vector3(0, F + 0.2, cz), lit, Vector3.ZERO, 20)
	# East corridor from the chamber's east door to the east hangar: x 14 .. 50.
	_floor(Rect2(12, -70, 40, 18), F, floor_m)
	SetKit.box(self, Vector3(36, 9, 0.6), Vector3(32, F + 4.5, -70), wall)
	SetKit.box(self, Vector3(36, 9, 0.6), Vector3(32, F + 4.5, -52), wall)
	SetKit.box(self, Vector3(36, 0.5, 18), Vector3(32, F + 9.2, -61), dark)
	# East hangar: x 50 .. 112, z -80 .. -30, the rim door at x ~108.
	_floor(Rect2(50, -80, 60, 50), F, floor_m)
	SetKit.box(self, Vector3(60, 12, 0.6), Vector3(80, F + 6, -80), wall)
	SetKit.box(self, Vector3(60, 12, 0.6), Vector3(80, F + 6, -30), wall)
	SetKit.box(self, Vector3(60, 0.6, 50), Vector3(80, F + 12.3, -55), dark)
	for z in [-75.0, -35.0]:
		SetKit.box(self, Vector3(0.6, 12, 14), Vector3(108, F + 6, z + (6.0 if z < -50 else -6.0)), wall)
	_rim_door = Node3D.new()
	_rim_door.position = Vector3(108.5, F, -55)
	add_child(_rim_door)
	SetKit.box(_rim_door, Vector3(0.8, 12, 30), Vector3(0, 6, 0), dark)
	SetKit.box(_rim_door, Vector3(0.9, 0.4, 30), Vector3(0, 6, 0), lit)
	_truck = _build_truck()
	_truck.position = Vector3(72, F, -48)
	_truck.rotation_degrees.y = -90
	add_child(_truck)
	# Interior lights (they flash when the alarm goes).
	for p in [Vector3(0, F + 9, 40), Vector3(0, F + 7, -20), Vector3(0, F + 16, cz), Vector3(35, F + 7, -61), Vector3(80, F + 10, -55)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_energy = 2.2
		l.light_color = Color(0.9, 0.95, 1.0)
		l.omni_range = 34.0
		add_child(l)
		_alarm_lights.append(l)


func _floor(r: Rect2, y: float, m: Material) -> void:
	SetKit.box(self, Vector3(r.size.x, 0.4, r.size.y), Vector3(r.position.x + r.size.x / 2, y - 0.2, r.position.y + r.size.y / 2), m)


func _room(center: Vector3, size: Vector3, m: Material, open_sides: Array) -> void:
	var F := FLOOR
	var hx := size.x / 2
	var hz := size.z / 2
	SetKit.box(self, Vector3(0.6, size.y, size.z), Vector3(center.x - hx, F + size.y / 2, center.z), m)
	SetKit.box(self, Vector3(0.6, size.y, size.z), Vector3(center.x + hx, F + size.y / 2, center.z), m)
	SetKit.box(self, Vector3(size.x, size.y, 0.6), Vector3(center.x, F + size.y / 2, center.z + hz), m)
	# The south wall has the corridor doorway.
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(hx - 5.0, size.y, 0.6), Vector3(center.x + s * (hx + 5.0) / 2, F + size.y / 2, center.z - hz), m)


func _build_truck() -> Node3D:
	var t := Node3D.new()
	var paint := SetKit.mat(Color(0.55, 0.55, 0.52))
	var dark := SetKit.mat(Color(0.12, 0.12, 0.12))
	SetKit.box(t, Vector3(2.0, 0.9, 5.2), Vector3(0, 0.95, 0), paint)
	SetKit.box(t, Vector3(1.9, 0.9, 1.8), Vector3(0, 1.8, -0.8), paint)
	SetKit.box(t, Vector3(1.8, 0.6, 0.05), Vector3(0, 1.9, -1.72), SetKit.mat(Color(0.4, 0.45, 0.5)))
	SetKit.box(t, Vector3(2.0, 0.5, 2.4), Vector3(0, 1.6, 1.4), dark)
	for z in [-1.7, 1.7]:
		for x in [-1.0, 1.0]:
			SetKit.cyl(t, 0.42, 0.42, 0.3, Vector3(x, 0.42, z), dark, Vector3(0, 0, 90), 12)
	SetKit.label(t, "GUS", Vector3(1.02, 1.0, 0.4), 0.008, Color(0.95, 0.95, 0.9), 96).rotation_degrees.y = 90
	return t


func _process(delta: float) -> void:
	_t += delta
	_rim_mat.emission_energy_multiplier = 4.0 + 2.0 * sin(_t * 3.0)
	if _alarm and not exploded:
		var on := fmod(_t, 0.5) < 0.25
		for l in _alarm_lights:
			l.light_energy = 4.5 if on else 0.4
		if fmod(_t, 1.3) < delta:
			Sfx.movie("horn", -8.0)
			Fx.shake(self, 0.15, 0.4)
		if randf() < delta * 2.0:
			var cam := get_viewport().get_camera_3d()
			if cam:
				Fx.burst(get_parent(), cam.global_position + Vector3(randf_range(-8, 8), randf_range(2, 6), randf_range(-14, -4)), Fx.SPARK, 14, 7.0, 0.08, 0.5, 90.0, Vector3.DOWN, -10.0, true)


func beam_on() -> void:
	Sfx.movie("lift", -2.0)
	create_tween().tween_property(_beam_mat, "albedo_color:a", 0.25, 1.2)


func beam_off() -> void:
	create_tween().tween_property(_beam_mat, "albedo_color:a", 0.0, 1.0)


func alarm() -> void:
	_alarm = true
	var d := get_parent() as ReelDirector
	if d:
		d.say("GUS", "She's comin' apart! Run for it!", 2.0, false, true)


func board_truck() -> void:
	var d := get_parent() as ReelDirector
	if d == null:
		return
	d.say("GUS", "My TRUCK! They took her clean off the cotton field! Everybody in!", 3.0, false, true)
	await get_tree().create_timer(2.2, false).timeout
	Sfx.play("horn", -4.0)
	_truck.visible = false  # we're riding in it now


func open_rim() -> void:
	Sfx.movie("creak", 0.0)
	_rim_door.create_tween().tween_property(_rim_door, "position:y", FLOOR + 13.0, 1.4).set_trans(Tween.TRANS_QUAD)
	var d := get_parent() as ReelDirector
	if d:
		d.say("DR. CROSS", "The door's open - floor it, Gus!", 2.0, false, true)


## The whole ship goes up: flashes along the rim, then one big blast.
func explode() -> void:
	if exploded:
		return
	exploded = true
	_alarm = false
	for i in 10:
		get_tree().create_timer(0.18 * i, false).timeout.connect(func() -> void:
			var a := randf() * TAU
			var p := to_global(Vector3(cos(a) * randf_range(30, R), randf_range(-6, 10), sin(a) * randf_range(30, R)))
			Fx.burst(get_parent(), p, Fx.SPARK, 40, 30.0, 0.8, 1.2, 180.0, Vector3.UP, -6.0, true)
			Sfx.play("boom", -4.0))
	await get_tree().create_timer(2.0, false).timeout
	Sfx.play("boom", 2.0)
	Fx.shake(self, 0.8, 1.5)
	var flash := OmniLight3D.new()
	flash.light_energy = 30.0
	flash.omni_range = 600.0
	add_child(flash)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	ball.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(1, 1, 0.95, 1.0)
	fm.disable_fog = true
	ball.material_override = fm
	add_child(ball)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3.ONE * 180.0, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(fm, "albedo_color:a", 0.0, 1.6).set_delay(0.4)
	tw.tween_property(flash, "light_energy", 0.0, 2.0)
	_exterior.visible = false
	_beam.visible = false
	for c in get_children():
		if c is MeshInstance3D and c != ball:
			c.visible = false
	# Burning pieces tumbling out of the sky.
	var piece_m := SetKit.mat(Color(0.3, 0.3, 0.32))
	for i in 24:
		var p := SetKit.box(self, Vector3(randf_range(4, 14), 1.0, randf_range(4, 10)), Vector3(randf_range(-60, 60), 0, randf_range(-60, 60)), piece_m)
		var pt := p.create_tween().set_parallel(true)
		pt.tween_property(p, "position", p.position + Vector3(randf_range(-40, 40), -150.0, randf_range(-40, 40)), randf_range(4.0, 7.0)).set_ease(Tween.EASE_IN)
		pt.tween_property(p, "rotation", Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), 6.0)
