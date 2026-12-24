extends Node
## Mouse input source for GunInput.
## Move to aim, left click to fire, right click or R to reload, hold Space to duck.
## This is the testing stand-in for the phone controller.

@export var player_id := 0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var size := get_viewport().get_visible_rect().size
		if size.x > 0.0 and size.y > 0.0:
			GunInput.set_aim_uv(player_id, event.position / size)

	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				GunInput.press_fire(player_id)
			MOUSE_BUTTON_RIGHT:
				GunInput.press_reload(player_id)
	elif event is InputEventKey and not event.echo:
		if event.pressed and event.physical_keycode == KEY_R:
			GunInput.press_reload(player_id)
		elif event.physical_keycode == KEY_SPACE:
			GunInput.set_ducking(player_id, event.pressed)
