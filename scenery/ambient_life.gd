class_name AmbientLife
extends Node3D
## The small living things of a Georgia night, added by Landscape:
## fireflies over the fields and ditches, moths round every lamp, low mist
## drifting in the hollows (thick along the creek), the fog breathing, and
## critters calling far off - a dog, an owl, a whip-poor-will, a bullfrog.
## In black and white the moving specks and sounds are what make a still
## night feel alive, and slightly wrong.
##
## profile: "field", "creek", "woods", "town", "fair" or "none".

const PROFILES := {
	"field": {"flies": 1.0, "mist": 1.0, "calls": ["dog_far", "owl", "whippoorwill", "whippoorwill"]},
	"creek": {"flies": 1.4, "mist": 1.6, "calls": ["bullfrog", "bullfrog", "owl", "whippoorwill"]},
	"woods": {"flies": 0.7, "mist": 1.1, "calls": ["owl", "screech", "whippoorwill", "dog_far"]},
	"town": {"flies": 0.15, "mist": 0.4, "calls": ["dog_far", "dog_far", "screech"]},
	"fair": {"flies": 0.3, "mist": 0.5, "calls": ["owl", "dog_far"]},
	"none": {"flies": 0.0, "mist": 0.0, "calls": []},
}

var profile := "field"
var land: Landscape
var rail: PackedVector2Array
var counts := {"fireflies": 0, "moths": 0, "mist": 0}

var _rng := RandomNumberGenerator.new()
var _env: Environment
var _fog_base := 0.0
var _t := 0.0
var _next_call := 6.0
var _mist_shader: Shader
var _fly_mesh: QuadMesh
var _moth_mesh: QuadMesh


func build() -> void:
	_rng.seed = 909
	var p: Dictionary = PROFILES.get(profile, PROFILES["field"])
	_make_meshes()
	_fireflies(p["flies"])
	_moths()
	_mist(p["mist"])
	var we := get_parent().get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment and we.environment.fog_enabled:
		_env = we.environment
		_fog_base = _env.fog_density
	_next_call = _rng.randf_range(4.0, 9.0)


func _process(delta: float) -> void:
	_t += delta
	if _env:  # the fog breathes, slowly
		_env.fog_density = _fog_base * (1.0 + 0.12 * sin(_t * 0.13) + 0.05 * sin(_t * 0.41))
	_next_call -= delta
	if _next_call <= 0.0:
		_next_call = _rng.randf_range(8.0, 18.0)
		_call()


# --- Pieces ----------------------------------------------------------------------

func _make_meshes() -> void:
	_fly_mesh = QuadMesh.new()
	_fly_mesh.size = Vector2(0.12, 0.12)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.vertex_color_use_as_albedo = true
	fm.albedo_color = Color(1, 1, 0.85)
	fm.emission_enabled = true
	fm.emission = Color(1, 1, 0.8)
	fm.emission_energy_multiplier = 5.0
	_fly_mesh.material = fm
	_moth_mesh = QuadMesh.new()
	_moth_mesh.size = Vector2(0.06, 0.04)
	var mm := StandardMaterial3D.new()
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.albedo_color = Color(0.85, 0.83, 0.78)
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_moth_mesh.material = mm


## Fireflies: loose clouds of blinking specks a little way off the road.
func _fireflies(density: float) -> void:
	if density <= 0.0 or rail.is_empty():
		return
	var step := int(maxf(6.0, 12.0 / density))  # rail samples are 3 m apart
	var i := 0
	while i < rail.size():
		for side in [-1.0, 1.0]:
			if _rng.randf() > minf(1.0, density):
				continue
			var a := rail[i]
			var b := rail[mini(i + 1, rail.size() - 1)]
			var fwd := (b - a).normalized()
			var right := Vector2(-fwd.y, fwd.x)
			var p: Vector2 = a + right * side * _rng.randf_range(12.0, 45.0) + fwd * _rng.randf_range(-10, 10)
			if land.rail_distance(p.x, p.y) < 9.0:
				continue
			add_child(_cloud(Vector3(p.x, land.height_at(p.x, p.y) + 1.3, p.y)))
		i += step


func _cloud(at: Vector3) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.name = "Fireflies"
	c.position = at
	c.amount = 16
	c.lifetime = 5.0
	c.preprocess = 5.0
	c.randomness = 1.0
	c.mesh = _fly_mesh
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(10, 1.0, 10)
	c.direction = Vector3(0, 1, 0)
	c.spread = 180.0
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 0.1
	c.initial_velocity_max = 0.45
	c.damping_min = 0.05
	c.damping_max = 0.15
	var g := Gradient.new()  # each one blinks on and off a couple of times
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.25, 0.45, 0.6, 0.72, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 0.8, 0), Color(1, 1, 0.8, 1), Color(1, 1, 0.8, 0), Color(1, 1, 0.8, 0),
		Color(1, 1, 0.8, 0.9), Color(1, 1, 0.8, 0), Color(1, 1, 0.8, 0)])
	c.color_ramp = g
	c.visibility_aabb = AABB(Vector3(-14, -3, -14), Vector3(28, 6, 28))
	counts["fireflies"] += c.amount
	return c


## Moths: a few pale flutters circling every lamp in the night.
func _moths() -> void:
	var n := 0
	for l in get_parent().get_parent().find_children("*", "OmniLight3D", true, false):
		var light := l as OmniLight3D
		if n >= 40 or light.light_energy < 0.8 or not light.is_visible_in_tree():
			continue
		var rail_node := get_parent().get_parent().get_node_or_null("Rail")
		if rail_node and rail_node.is_ancestor_of(light):
			continue  # lights riding along with the truck
		var c := CPUParticles3D.new()
		c.name = "Moths"
		c.amount = 6
		c.lifetime = 2.4
		c.preprocess = 2.4
		c.mesh = _moth_mesh
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = 0.6
		c.gravity = Vector3.ZERO
		c.initial_velocity_min = 0.6
		c.initial_velocity_max = 1.4
		c.direction = Vector3(1, 0.2, 0)
		c.spread = 180.0
		c.tangential_accel_min = 2.0
		c.tangential_accel_max = 5.0
		c.radial_accel_min = -4.0
		c.radial_accel_max = -2.0
		c.local_coords = true
		light.add_child(c)
		counts["moths"] += c.amount
		n += 1


## Mist: soft flat sheets of drifting haze lying low in the fields; a
## thicker ribbon of it on the water when there's a creek.
func _mist(density: float) -> void:
	if density <= 0.0 or rail.is_empty():
		return
	_mist_shader = Shader.new()
	_mist_shader.code = MIST_SHADER
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.width = 256
	noise.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 3
	noise.noise = fn
	var step := int(maxf(5.0, 10.0 / density))
	var i := 0
	while i < rail.size():
		var a := rail[i]
		var b := rail[mini(i + 1, rail.size() - 1)]
		var fwd := (b - a).normalized()
		var right := Vector2(-fwd.y, fwd.x)
		if profile == "creek":
			_sheet(Vector3(a.x, 0.35, a.y), 16.0, 0.42, noise)
		for side in [-1.0, 1.0]:
			if _rng.randf() > minf(1.0, density * 0.6):
				continue
			var p: Vector2 = a + right * side * _rng.randf_range(14.0, 70.0)
			_sheet(Vector3(p.x, land.height_at(p.x, p.y) + _rng.randf_range(0.4, 1.1), p.y), _rng.randf_range(18.0, 34.0), 0.3, noise)
		i += step


func _sheet(at: Vector3, size: float, strength: float, noise: Texture2D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = _mist_shader
	m.set_shader_parameter("noise", noise)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("drift", Vector2(_rng.randf_range(-0.01, 0.01), _rng.randf_range(0.004, 0.012)))
	m.set_shader_parameter("seed", Vector2(_rng.randf(), _rng.randf()))
	var mi := MeshInstance3D.new()
	mi.name = "Mist"
	mi.mesh = q
	mi.material_override = m
	mi.position = at
	mi.rotation.y = _rng.randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	counts["mist"] += 1


const MIST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float strength = 0.3;
uniform vec2 drift = vec2(0.0, 0.01);
uniform vec2 seed = vec2(0.0);
void fragment() {
	vec2 uv = UV;
	float n = texture(noise, uv * 0.9 + seed + TIME * drift).r * 0.6
		+ texture(noise, uv * 1.9 - seed - TIME * drift * 1.4).r * 0.4;
	float edge = 1.0 - smoothstep(0.35, 1.0, length(uv - 0.5) * 2.0);
	float near = clamp((length(VERTEX) - 3.0) / 10.0, 0.0, 1.0);  // thin out right in front of you
	ALBEDO = vec3(0.78, 0.8, 0.84);
	ALPHA = clamp(strength * smoothstep(0.35, 0.8, n) * edge * near, 0.0, 1.0);
}
"""


# --- Calls in the dark -----------------------------------------------------------------

func _call() -> void:
	var calls: Array = PROFILES.get(profile, PROFILES["field"])["calls"]
	var cam := get_viewport().get_camera_3d()
	if calls.is_empty() or cam == null or get_tree().paused:
		return
	var key: String = calls[_rng.randi() % calls.size()]
	if not Sfx.SOUNDS.has(key):
		return
	var a := _rng.randf() * TAU
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.SOUNDS[key]
	p.unit_size = 35.0
	p.volume_db = -4.0
	p.pitch_scale = _rng.randf_range(0.92, 1.06)
	p.max_distance = 400.0
	p.bus = "Ambience" if AudioServer.get_bus_index("Ambience") >= 0 else "Master"
	add_child(p)
	p.global_position = cam.global_position + Vector3(cos(a), 0.1, sin(a)) * _rng.randf_range(50.0, 120.0)
	p.play()
	p.finished.connect(p.queue_free)
