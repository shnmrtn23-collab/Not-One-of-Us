class_name Gun
extends Node
## One player's six-shooter. Listens to GunInput, raycasts through the
## player's crosshair, and hits any HitZone it finds.

signal fired(hit: bool)
signal ammo_changed(ammo: int, clip_size: int)
signal empty_click
signal reloaded

@export var player_id := 0
@export var clip_size := 6
@export var reload_time := 0.2
## Pulling the trigger on an empty gun reloads it (one tap, no flick needed).
@export var auto_reload_on_empty := true
@export var damage := 1.0
@export var max_range := 200.0

var ammo := 6
var camera: Camera3D
var enabled := true
## Speed Loader power-up: shots don't use ammo while this is on.
var infinite := false

var _reloading := false
var _pending_shots: Array[Vector2] = []


func _ready() -> void:
	ammo = clip_size
	GunInput.fire_pressed.connect(_on_fire)
	GunInput.reload_pressed.connect(_on_reload)


func is_reloading() -> bool:
	return _reloading


func _on_fire(id: int) -> void:
	if id != player_id or not enabled or _reloading:
		return
	if ammo <= 0:
		empty_click.emit()
		if auto_reload_on_empty and GunInput.get_auto_reload(player_id):
			_on_reload(id)
		return
	if not infinite:
		ammo -= 1
		ammo_changed.emit(ammo, clip_size)
	# Queue the shot; physics queries happen in _physics_process.
	_pending_shots.append(GunInput.get_aim_screen(player_id, get_viewport()))


func _on_reload(id: int) -> void:
	if id != player_id or not enabled or _reloading or ammo == clip_size:
		return
	_reloading = true
	await get_tree().create_timer(reload_time).timeout
	ammo = clip_size
	_reloading = false
	ammo_changed.emit(ammo, clip_size)
	reloaded.emit()


## Top the gun up at once (reloading behind cover).
func refill() -> void:
	if ammo == clip_size or _reloading:
		return
	ammo = clip_size
	ammo_changed.emit(ammo, clip_size)
	reloaded.emit()


func _physics_process(_delta: float) -> void:
	if _pending_shots.is_empty() or camera == null:
		return
	var space := camera.get_world_3d().direct_space_state
	for screen_point in _pending_shots:
		var from := camera.project_ray_origin(screen_point)
		var to := from + camera.project_ray_normal(screen_point) * max_range
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var result := space.intersect_ray(query)
		var hit := false
		if not result.is_empty() and result.collider is HitZone:
			hit = (result.collider as HitZone).take_hit(damage, player_id, result.position)
		fired.emit(hit)
	_pending_shots.clear()
