class_name ShootingGallery
extends Node3D
## "STEP RIGHT UP!" A carnival shooting gallery with rows of tin ducks
## gliding back and forth. Knock them all down for a prize (a supply drop).
## Front faces +Z.

signal all_ducks_down(by_player: int)

@export var rows := 2
@export var per_row := 6

var ducks_left := 0
var _rows: Array[Node3D] = []
var _t := 0.0
var _last_player := 0
var prize_given := false


func _ready() -> void:
	var wood := SetKit.mat(Color(0.55, 0.5, 0.44))
	var dark := SetKit.mat(Color(0.12, 0.12, 0.13))
	var light := SetKit.mat(Color(0.92, 0.9, 0.86))
	var bulb := SetKit.mat(Color(1, 0.95, 0.8), 4.0)
	SetKit.box(self, Vector3(10, 5, 4), Vector3(0, 2.5, -2.2), dark)  # back wall/booth
	SetKit.box(self, Vector3(10.4, 0.4, 4.4), Vector3(0, 5.1, -2.0), wood)
	SetKit.box(self, Vector3(10, 1.0, 0.6), Vector3(0, 0.5, 0.3), wood)   # counter
	for i in 14:
		SetKit.box(self, Vector3(0.74, 0.08, 1.8), Vector3(-4.8 + i * 0.74, 5.4, 0.8), dark if i % 2 == 0 else light, Vector3(-18, 0, 0))
	SetKit.box(self, Vector3(8, 1.1, 0.15), Vector3(0, 6.5, -0.1), light)
	SetKit.label(self, "STEP RIGHT UP!\nSHOOTING GALLERY", Vector3(0, 6.5, 0.0), 0.0075, Color(0.06, 0.06, 0.06), 96)
	var dot := SphereMesh.new()
	dot.radius = 0.08
	dot.height = 0.16
	for i in 21:
		SetKit.mesh(self, dot, Vector3(-5 + i * 0.5, 7.15, 0.0), bulb)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3.5, 2.0)
	l.light_energy = 2.2
	l.omni_range = 9.0
	add_child(l)
	for r in rows:
		var row := Node3D.new()
		row.position = Vector3(0, 1.6 + r * 1.3, -0.8 - r * 0.4)
		add_child(row)
		SetKit.box(self, Vector3(9.5, 0.1, 0.2), row.position + Vector3(0, -0.5, 0), wood)
		for i in per_row:
			var duck := GalleryDuck.new()
			duck.position = Vector3(-4.0 + i * (8.0 / (per_row - 1)), 0, 0)
			duck.knocked.connect(_on_duck)
			row.add_child(duck)
			ducks_left += 1
		_rows.append(row)


func _process(delta: float) -> void:
	_t += delta
	for r in _rows.size():
		var s := 1.0 if r % 2 == 0 else -1.0
		_rows[r].position.x = sin(_t * 0.9) * 0.9 * s


func _on_duck(by_player: int) -> void:
	ducks_left -= 1
	_last_player = by_player
	if ducks_left <= 0 and not prize_given:
		prize_given = true
		all_ducks_down.emit(by_player)
		var d := get_parent()
		if d and d.has_method("drop_supply"):
			d.say("CARNY", "We have a WINNER! Give the sharpshooter a prize!", 2.6, false, true)
			d.drop_supply(SupplyDrop.Kind.SPEED_LOADER)


func arm() -> void:
	for dk in find_children("*", "GalleryDuck", true, false):
		(dk as GalleryDuck).set_armed(true)


func start_hint(seconds := 1.5) -> void:
	arm()
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent()
	if d == null or d._finished:
		return
	d.say("CARNY", "Step right up! Knock 'em all down and win a prize!", 2.8, false, false, 4.0)
