extends CanvasLayer
## Puts the 1950s film look over the 3D scene. It sits under the HUD
## (layer 10), so crosshairs, warning rings and hearts stay in color.
## F4 toggles it while developing.

var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 5
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://ui/film.gdshader")
	_mat.set_shader_parameter("amount", 1.0)
	_mat.set_shader_parameter("burn", 0.0)
	_rect.material = _mat
	add_child(_rect)


func get_amount() -> float:
	return _mat.get_shader_parameter("amount")


## Fade between color (0) and film (1), e.g. for the color finale.
func set_amount(value: float, fade := 0.0) -> void:
	if fade <= 0.0:
		_mat.set_shader_parameter("amount", value)
		return
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("amount", v), get_amount(), value, fade)


## The film catches in the gate and melts, then the screen goes black.
func film_burn(seconds := 1.8) -> void:
	_mat.set_shader_parameter("burn_center", Vector2(randf_range(0.35, 0.65), randf_range(0.35, 0.6)))
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("burn", v), 0.0, 1.0, seconds)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("burn", -2.0, "SFX", 0.0)
		sfx.set_projector(false)
		sfx.stop_music()
	await tw.finished


func get_burn() -> float:
	var v = _mat.get_shader_parameter("burn")
	return v if v != null else 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F4:
		set_amount(0.0 if get_amount() > 0.5 else 1.0)
