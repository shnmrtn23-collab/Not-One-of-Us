class_name Fx
extends RefCounted
## One-shot visual effects shared by enemies and set pieces.
## Everything cleans itself up. Colors are chosen to read in black-and-white
## (brightness, not hue, carries them through the film filter).

const DIRT := Color(0.33, 0.25, 0.18)
const GOO := Color(0.85, 0.9, 0.7)
const SPARK := Color(1.0, 0.95, 0.8)
const WATER := Color(0.75, 0.82, 0.9)
const WOOD := Color(0.45, 0.32, 0.2)


## A burst of chunks flying out from `pos` (world space).
static func burst(world: Node, pos: Vector3, color: Color, amount := 24, speed := 6.0, size := 0.18,
		lifetime := 0.9, spread := 70.0, direction := Vector3.UP, gravity := -14.0, glow := false) -> void:
	if world == null or not world.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.95
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	var m := BoxMesh.new()
	m.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	world.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


## Soft round puff that grows and fades (dust, spray, smoke): a camera-facing
## quad with a radial-gradient texture, so it has no hard edge.
static var _soft_tex: GradientTexture2D

static func puff(world: Node, pos: Vector3, color: Color, radius := 1.5, seconds := 0.6) -> void:
	if world == null or not world.is_inside_tree():
		return
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.75))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mi.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = _soft_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * radius * 0.6
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 2.4, seconds).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Shake the active camera. Strength is in meters of offset.
static func shake(node: Node, strength := 0.25, seconds := 0.35) -> void:
	var save := node.get_node_or_null("/root/Save") if node and node.is_inside_tree() else null
	if save and not save.settings.get("shake", true):
		return
	var cam := node.get_viewport().get_camera_3d() if node and node.is_inside_tree() else null
	if cam == null:
		return
	var steps := maxi(3, int(seconds / 0.035))
	var tw := cam.create_tween()
	for i in steps:
		var k := strength * (1.0 - float(i) / steps)
		tw.tween_property(cam, "h_offset", randf_range(-k, k), 0.035)
		tw.parallel().tween_property(cam, "v_offset", randf_range(-k, k), 0.035)
	tw.tween_property(cam, "h_offset", 0.0, 0.05)
	tw.parallel().tween_property(cam, "v_offset", 0.0, 0.05)


## Briefly slow the game (hit-stop, dramatic jumps). Stacks safely and always
## restores whatever speed was set before (tests run faster than 1x).
static var _slow_depth := 0
static var _base_scale := 1.0

static func slowmo(node: Node, factor: float, real_seconds: float) -> void:
	if node == null or not node.is_inside_tree():
		return
	if _slow_depth == 0:
		_base_scale = Engine.time_scale
	_slow_depth += 1
	Engine.time_scale = _base_scale * factor
	await node.get_tree().create_timer(real_seconds, true, false, true).timeout
	_slow_depth -= 1
	if _slow_depth <= 0:
		_slow_depth = 0
		Engine.time_scale = _base_scale
