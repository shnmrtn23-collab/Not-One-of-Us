class_name Keepsake
extends Node3D
## One of June's things, dropped beside the road. It sits on a fence post
## stump and glints every couple of seconds. Shoot it to pick it up.
## Placed by Replay.place_keepsake().

signal found(by_player: int)

var night := 0
var title := ""
var taken := false
var _gem: MeshInstance3D
var _mat: StandardMaterial3D
var _light: OmniLight3D
var _spark: MeshInstance3D
var _spark_mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	add_to_group("keepsakes")
	var post := SetKit.wood(Color(0.36, 0.28, 0.2))
	SetKit.cyl(self, 0.14, 0.17, 1.0, Vector3(0, 0.5, 0), post, Vector3.ZERO, 10)
	_mat = SetKit.mat(Color(0.95, 0.92, 0.8), 0.6)
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 0.1, 0.32)
	_gem = SetKit.mesh(self, box, Vector3(0, 1.06, 0), _mat, Vector3(0, 20, 0))
	# The glint: a star of light that faces the camera.
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spark_mat.albedo_texture = _star_texture()
	_spark_mat.albedo_color = Color(1, 1, 1, 0)
	_spark = SetKit.mesh(self, q, Vector3(0, 1.12, 0), _spark_mat)
	_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 1.3, 0)
	_light.omni_range = 3.0
	_light.light_energy = 0.0
	_light.light_color = Color(1.0, 0.95, 0.8)
	add_child(_light)
	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	cs.shape = sh
	cs.position = Vector3(0, 1.0, 0)
	zone.add_child(cs)
	add_child(zone)


func _process(delta: float) -> void:
	if taken:
		return
	_t += delta
	# A glint every 2.2 seconds: bright enough to catch the eye, brief enough to miss.
	var g := maxf(0.0, sin(fmod(_t, 2.2) / 0.35 * PI)) if fmod(_t, 2.2) < 0.35 else 0.0
	_mat.emission_energy_multiplier = 0.6 + g * 7.0
	_light.light_energy = g * 2.0
	_spark_mat.albedo_color.a = g
	_spark.scale = Vector3.ONE * (0.6 + g * 0.6)
	_gem.rotation.y += delta * 0.6


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if taken:
		return false
	taken = true
	for z in find_children("*", "HitZone", true, false):
		(z as HitZone).collision_layer = 0
	if has_node("/root/Save"):
		Save.find_keepsake(night)
	found.emit(player_id)
	var tw := create_tween()
	tw.tween_property(_gem, "position:y", 2.4, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_gem, "scale", Vector3.ZERO, 0.6).set_delay(0.2)
	_light.light_energy = 3.0
	_spark.visible = false
	return true


## A four-point star, drawn once.
static var _star: ImageTexture
static func _star_texture() -> ImageTexture:
	if _star:
		return _star
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := absf(x - n / 2.0 + 0.5) / (n / 2.0)
			var dy := absf(y - n / 2.0 + 0.5) / (n / 2.0)
			var a := maxf(maxf(0.0, 1.0 - dx * 12.0) * (1.0 - dy), maxf(0.0, 1.0 - dy * 12.0) * (1.0 - dx))
			a = maxf(a, maxf(0.0, 1.0 - Vector2(dx, dy).length() * 3.0))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	_star = ImageTexture.create_from_image(img)
	return _star
