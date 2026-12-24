class_name Bunker
extends Node3D
## The Civil Defense fallout shelter under the courthouse (world coords,
## node at the origin). Floor at FLOOR. A stair trench down from the square
## (z -28..-50), a corridor south (x -4..4), the bunk room east
## (z -104..-120), the generator hall south (x 34..48), the vault door at
## the south end, and the exit tunnel east up to the airfield road.
## finale() is the end of the night, out on that road.

const FLOOR := -8.0
const H := 4.5

var played := false
var _flicker: Array[OmniLight3D] = []
var _gen_lights: Array[StandardMaterial3D] = []
var _t := 0.0


func _ready() -> void:
	var concrete := SetKit.concrete(Color(0.5, 0.5, 0.48))
	var dark := SetKit.mat(Color(0.22, 0.22, 0.22))
	var floor_m := SetKit.mat(Color(0.33, 0.33, 0.32))
	var stripe := SetKit.mat(Color(0.9, 0.88, 0.8))
	var F := FLOOR
	# Stair trench from the square down to the shelter door.
	for x in [-3.2, 3.2]:
		SetKit.box(self, Vector3(0.5, 8.5, 24), Vector3(x, F + 4.25, -38), concrete)
	# Ramp from the square (y 0 at z -26) down to the shelter floor (z -50).
	var ramp := SetKit.box(self, Vector3(6.0, 0.3, 25.5), Vector3(0, F / 2.0 - 0.15, -38.0), floor_m)
	ramp.rotation.x = -atan2(-F, 24.0)
	SetKit.label(self, "FALLOUT SHELTER\n- CAPACITY 200 -", Vector3(0, 1.2, -27.6), 0.01, Color(0.95, 0.95, 0.88), 110, true)
	# Outer shell: floor, ceiling, walls (with door gaps).
	_slab(Rect2(-4, -190, 52, 142), F, floor_m)
	_slab(Rect2(-4, -190, 52, 142), F + H + 0.25, dark)
	_wall_x(-4.0, -190, -48, concrete)                       # west
	_wall_x(48.0, -190, -186, concrete)                      # east, south of the exit
	_wall_x(48.0, -176, -48, concrete)                       # east, north of the exit
	_wall_z(-48.0, -4, -3, concrete)                         # north, beside the door
	_wall_z(-48.0, 3, 48, concrete)
	_wall_z(-190.0, -4, 48, concrete)                        # south
	# Partitions.
	_wall_x(4.0, -104, -48, concrete)                        # corridor east wall
	_wall_z(-104.0, 4, 48, concrete)                         # bunk room north
	_wall_z(-120.0, -4, 34, concrete)                        # bunk room south
	_wall_x(34.0, -190, -120, concrete)                      # generator hall west
	# Painted stripes along the corridor walls.
	SetKit.box(self, Vector3(0.05, 0.3, 54), Vector3(-3.7, F + 1.0, -76), stripe)
	SetKit.box(self, Vector3(0.05, 0.3, 54), Vector3(3.7, F + 1.0, -76), stripe)
	# Bunks and supplies in the bunk room.
	for i in 6:
		var x := 8.0 + i * 4.5
		for z in [-106.5, -117.5]:
			SetKit.box(self, Vector3(2.0, 0.15, 0.9), Vector3(x, F + 0.6, z), dark)
			SetKit.box(self, Vector3(2.0, 0.15, 0.9), Vector3(x, F + 1.9, z), dark)
			SetKit.box(self, Vector3(1.9, 0.2, 0.85), Vector3(x, F + 0.75, z), SetKit.mat(Color(0.75, 0.75, 0.72)))
			for px in [-0.95, 0.95]:
				SetKit.box(self, Vector3(0.08, 2.2, 0.08), Vector3(x + px, F + 1.1, z), dark)
	for i in 8:
		var c := SetKit.box(self, Vector3(1.0, 0.8, 0.8), Vector3(-2.6, F + 0.4 + (i % 2) * 0.8, -60 - i * 4.0), SetKit.mat(Color(0.55, 0.52, 0.45)))
		if i % 2 == 0:
			SetKit.label(self, "CIVIL DEFENSE\nWATER", Vector3(-2.08, F + 0.45, -60 - i * 4.0), 0.004, Color(0.08, 0.08, 0.08), 96).rotation_degrees.y = 90
	# The generator hall: big machines and pipes.
	for z in [-132.0, -150.0]:
		SetKit.box(self, Vector3(4.5, 2.6, 6.0), Vector3(45.0, F + 1.3, z), dark)
		SetKit.cyl(self, 0.3, 0.3, 14.0, Vector3(46.5, F + 3.6, z + 3.0), concrete, Vector3(90, 0, 0), 8)
		for k in 3:
			var m := SetKit.mat(Color(1, 0.95, 0.9), 3.0)
			SetKit.box(self, Vector3(0.05, 0.2, 0.2), Vector3(42.7, F + 1.8, z - 1.5 + k * 1.5), m)
			_gen_lights.append(m)
	# Vents in the ceiling (where droppers hang).
	for p in [Vector3(0, F + H, -70), Vector3(0, F + H, -92), Vector3(20, F + H, -112), Vector3(40, F + H, -140), Vector3(40, F + H, -158)]:
		SetKit.box(self, Vector3(1.6, 0.1, 1.6), p, SetKit.mat(Color(0.12, 0.12, 0.12)))
	# Exit tunnel east, rising to the airfield road.
	_slab(Rect2(48, -186, 6, 10), F, floor_m)
	var up := SetKit.box(self, Vector3(40.0, 0.3, 10.0), Vector3(73.0, F / 2.0 - 0.1, -181.0), floor_m)
	up.rotation.z = atan2(-F, 38.0)
	for z in [-186.3, -175.7]:
		SetKit.box(self, Vector3(46, 7.0, 0.5), Vector3(71, F + 3.0, z), concrete)
	SetKit.label(self, "EMERGENCY EXIT", Vector3(48.2, F + 3.6, -180), 0.009, Color(0.95, 0.95, 0.88), 110, true).rotation_degrees.y = -90
	# Caged bulbs.
	for p in [Vector3(0, F + 4, -60), Vector3(0, F + 4, -85), Vector3(0, F + 4, -100), Vector3(18, F + 4, -112), Vector3(32, F + 4, -112),
			Vector3(41, F + 4, -130), Vector3(41, F + 4, -150), Vector3(41, F + 4, -170), Vector3(60, F + 4, -181)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_energy = 1.8
		l.light_color = Color(1, 0.95, 0.85)
		l.omni_range = 16.0
		add_child(l)
		_flicker.append(l)
		var bulb := SphereMesh.new()
		bulb.radius = 0.15
		bulb.height = 0.3
		SetKit.mesh(self, bulb, p + Vector3(0, 0.25, 0), SetKit.mat(Color(1, 0.97, 0.9), 4.0))


func _process(delta: float) -> void:
	_t += delta
	for i in _flicker.size():
		if i % 3 == 1:
			_flicker[i].light_energy = 1.8 if fmod(_t * (1.3 + i * 0.1), 1.0) > 0.08 else 0.2
	for i in _gen_lights.size():
		_gen_lights[i].emission_energy_multiplier = 3.0 if int(_t * 3.0 + i) % 3 == 0 else 0.3


func _slab(r: Rect2, y: float, m: Material) -> void:
	SetKit.box(self, Vector3(r.size.x, 0.5, r.size.y), Vector3(r.position.x + r.size.x / 2, y - 0.25, r.position.y + r.size.y / 2), m)


func _wall_x(x: float, z0: float, z1: float, m: Material) -> void:
	SetKit.box(self, Vector3(0.5, H, z1 - z0), Vector3(x, FLOOR + H / 2, (z0 + z1) / 2), m)


func _wall_z(z: float, x0: float, x1: float, m: Material) -> void:
	SetKit.box(self, Vector3(x1 - x0, H, 0.5), Vector3((x0 + x1) / 2, FLOOR + H / 2, z), m)


## Out the emergency exit onto the airfield road.
func finale() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	d.runner.stop()
	await get_tree().create_timer(0.8, false).timeout
	# Two Dr. Crosses come up the road. Only one of them is him.
	await d.story_choice("cross")
	await get_tree().create_timer(2.5, false).timeout
	d.say("DR. CROSS", "This road runs out to Hatcher's airfield. Hatcher kept a crop duster.", 3.6, false, true)
	await get_tree().create_timer(4.0, false).timeout
	d.say("DR. CROSS", "That ship is still up there, Gus. Everything they do comes from it.", 3.6, false, true)
	await get_tree().create_timer(4.0, false).timeout
	d.say("GUS", "Then we're goin' up after it.", 2.4, false, true)
	await get_tree().create_timer(2.8, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()
