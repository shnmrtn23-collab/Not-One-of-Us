extends Node
## GunInput (autoload): the single entry point for aiming and shooting.
##
## Input sources (mouse now; phone and gamepad later) push aim and button
## presses in here. Game code only ever reads from GunInput, so swapping or
## adding a source never touches the game.
##
## Aim is stored as UV (0..1 across the screen) per player, so it is
## independent of window size and works the same for every source.

signal fire_pressed(player_id: int)
signal reload_pressed(player_id: int)
signal recenter_pressed(player_id: int)
## A fire press that arrived while the game was paused (menus, jammed card).
signal paused_click(player_id: int)
## A player ducked into cover (phone pointed at the floor) or popped back up.
signal ducking_changed(player_id: int, ducking: bool)

const CENTER := Vector2(0.5, 0.5)

var _aim_uv: Dictionary = {}
var _auto_reload: Dictionary = {}
var _ducking: Dictionary = {}


func _ready() -> void:
	# Keep receiving input even if the tree is ever paused (menus, continues).
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mouse: Node = preload("res://core/mouse_source.gd").new()
	mouse.name = "MouseSource"
	add_child(mouse)
	var pad: Node = preload("res://core/gamepad_source.gd").new()
	pad.name = "GamepadSource"
	add_child(pad)


func set_aim_uv(player_id: int, uv: Vector2) -> void:
	_aim_uv[player_id] = uv.clamp(Vector2.ZERO, Vector2.ONE)


func get_aim_uv(player_id: int) -> Vector2:
	return _aim_uv.get(player_id, CENTER)


## Aim in viewport pixels, ready for Camera3D.project_ray_origin().
func get_aim_screen(player_id: int, viewport: Viewport) -> Vector2:
	return get_aim_uv(player_id) * viewport.get_visible_rect().size


## Whether firing on an empty gun reloads it for this player (default yes;
## the phone's Pistol scheme turns it off so reloading is a deliberate act).
func set_auto_reload(player_id: int, on: bool) -> void:
	_auto_reload[player_id] = on


func get_auto_reload(player_id: int) -> bool:
	return _auto_reload.get(player_id, true)


## Cover: true while the player is ducked behind the tailgate.
func set_ducking(player_id: int, on: bool) -> void:
	if _ducking.get(player_id, false) == on:
		return
	_ducking[player_id] = on
	ducking_changed.emit(player_id, on)


func is_ducking(player_id: int) -> bool:
	return _ducking.get(player_id, false)


func press_fire(player_id: int) -> void:
	if get_tree().paused:
		paused_click.emit(player_id)
		return
	fire_pressed.emit(player_id)


func press_reload(player_id: int) -> void:
	if get_tree().paused:
		return
	reload_pressed.emit(player_id)


func press_recenter(player_id: int) -> void:
	recenter_pressed.emit(player_id)
