class_name RailRunner
extends PathFollow3D
## Carries the camera along its parent Path3D and fires RailEvents in order.
## Expects a child Node3D named "Head" holding the Camera3D.

signal event_reached(ev: RailEvent)
signal finished

@export var speed := 5.0
@export var look_turn_speed := 3.5
@export var bob_amount := 0.035
@export var bob_rate := 9.0

var moving := false

var _events: Array[RailEvent] = []
var _next := 0
var _look_target: Node3D
var _done := false
var _bob_t := 0.0

@onready var head: Node3D = $Head


func _ready() -> void:
	loop = false


## skip_through: events at or before this distance count as already played
## (used when switching to another route mid-reel).
func setup(events: Array[RailEvent], skip_through := -1.0) -> void:
	_events = events.duplicate()
	# Stable sort: distance first, then scene order for ties.
	var order := {}
	for i in _events.size():
		order[_events[i]] = i
	_events.sort_custom(func(a: RailEvent, b: RailEvent) -> bool:
		if is_equal_approx(a.at_distance, b.at_distance):
			return order[a] < order[b]
		return a.at_distance < b.at_distance)
	_next = 0
	_done = false
	while _next < _events.size() and _events[_next].at_distance <= skip_through:
		_next += 1


func start() -> void:
	moving = true


func stop() -> void:
	moving = false


func look_at_node(target: Node3D) -> void:
	_look_target = target


func clear_look() -> void:
	_look_target = null


func get_length() -> float:
	var path := get_parent() as Path3D
	return path.curve.get_baked_length() if path and path.curve else 0.0


func _process(delta: float) -> void:
	var length := get_length()
	if moving:
		progress = minf(progress + speed * delta, length)
	var at_end := progress >= length - 0.01

	while _next < _events.size() and (progress >= _events[_next].at_distance or at_end):
		var ev := _events[_next]
		_next += 1
		event_reached.emit(ev)

	if at_end and moving and not _done:
		_done = true
		moving = false
		finished.emit()

	_update_head(delta)


func _update_head(delta: float) -> void:
	if head == null:
		return
	var desired := Quaternion.IDENTITY
	if is_instance_valid(_look_target):
		var look := head.global_transform.looking_at(_look_target.global_position, Vector3.UP)
		var local_basis := global_transform.basis.inverse() * look.basis
		desired = Quaternion(local_basis.orthonormalized())
	var w := 1.0 - exp(-look_turn_speed * delta)
	head.quaternion = head.quaternion.slerp(desired, w)

	# Truck-bed bob while moving.
	if moving:
		_bob_t += delta * bob_rate
	head.position.y = lerpf(head.position.y, sin(_bob_t) * bob_amount if moving else 0.0, w)
