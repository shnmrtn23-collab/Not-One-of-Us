class_name CanRange
extends Node3D
## The tutorial, Reel 1's opening: six tin cans on a fence post rail.
## Shooting them teaches aiming and firing. Six cans = six bullets, so the
## last can empties the gun, and the ride waits for a reload. No text boxes:
## just Gus egging you on. Everything times out so nobody gets stuck.
## Trigger with a CALL rail event (call_method = "start").

signal finished

@export var can_count := 6
@export var spacing := 1.0
@export var cans_timeout := 16.0
@export var reload_timeout := 6.0
@export var points_per_can := 25

var cans_left := 0
var running := false
var done := false
var waited_for_reload := false

var _director: ReelDirector


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.3, 0.2)
	var width := (can_count - 1) * spacing + 1.2
	_box(Vector3(width, 0.12, 0.12), Vector3(0, 1.0, 0), wood)   # top rail
	_box(Vector3(width, 0.1, 0.1), Vector3(0, 0.5, 0), wood)     # lower rail
	for i in 3:
		_box(Vector3(0.15, 1.2, 0.15), Vector3(lerpf(-width / 2, width / 2, i / 2.0), 0.6, 0), wood)
	for i in can_count:
		var can := TinCan.new()
		can.position = Vector3((i - (can_count - 1) / 2.0) * spacing, 1.06 + 0.17, 0)
		can.knocked.connect(_on_can_knocked)
		add_child(can)
	cans_left = can_count


func start() -> void:
	if running or done:
		return
	running = true
	_director = get_parent() as ReelDirector
	_director.runner.stop()
	var t := 0.0
	var nudged := false
	while cans_left > 0 and t < cans_timeout and not _director._finished:
		await get_tree().process_frame
		t += get_process_delta_time()
		if not nudged and t > 6.0 and cans_left == can_count:
			nudged = true
			_director.say("GUS", "Just point and pull the trigger, friend!", 2.2, false, true)
	# Six cans, six bullets: whoever's empty learns to reload.
	if _anyone_empty():
		waited_for_reload = true
		_director.say("GUS", "Outta bullets? Reload, quick!", 2.2, false, true)
		PhoneHost.notify_all(SaucerProto.Ev.VOICE, SaucerProto.Voice.RELOAD)
		t = 0.0
		while _anyone_empty() and t < reload_timeout and not _director._finished:
			await get_tree().process_frame
			t += get_process_delta_time()
	if cans_left == 0:
		_director.say("GUS", "Good shootin'! Let's roll!", 2.0, false, true)
	else:
		_director.say("GUS", "Eh, close enough. Let's roll!", 2.0, false, true)
	running = false
	done = true
	finished.emit()
	if not _director._finished:
		_director.runner.start()


func _anyone_empty() -> bool:
	for pid in _director.players.size():
		var p: Dictionary = _director.players[pid]
		if p.active and not p.out and _director.guns[pid].ammo <= 0 and not _director.guns[pid].is_reloading():
			return true
	return false


func _on_can_knocked(can: TinCan, player_id: int) -> void:
	cans_left -= 1
	var director := get_parent() as ReelDirector
	if director:
		director.score += points_per_can
		director.hud.set_score(director.score)
		var cam := director.camera
		if not cam.is_position_behind(can.global_position):
			director.hud.popup_score("+%d" % points_per_can, cam.unproject_position(can.global_position + Vector3(0, 0.4, 0)), PhoneHost.PLAYER_COLORS[player_id] if director.active_count() > 1 else Color.WHITE)


func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
