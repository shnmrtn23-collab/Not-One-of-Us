class_name Townsfolk
extends Node3D
## A townsperson running for the truck. Weevils may chase them: one that
## catches them holds on while its ring closes, then drags them off unless
## a player shoots it first. Shooting a townsperson is a penalty (they're
## only winded - it's a family picture).
##
## An impostor is a pod wearing a neighbor's face. Its tells: it walks
## instead of running, its arms hang still, it never calls out, and now and
## then its eyes catch the light. It turns into a pod person once it gets
## close to the truck - shooting it first is a good catch, not a penalty.

signal saved(t: Townsfolk)
signal lost(t: Townsfolk)
signal shot(t: Townsfolk, by_player: int)
signal turned(t: Townsfolk)
signal unmasked(t: Townsfolk, by_player: int)

enum State { RUN, GRABBED, SAFE, LOST }

@export var run_speed := 3.0
## Which side of the truck they make for (-1 left, 1 right, 0 nearest).
@export var side := 0.0
@export var impostor := false
## Clothes: -1 picks by look_seed; 4 a sheriff's deputy, 5 a mill hand.
@export var outfit := -1
## How close to the truck an impostor gets before it turns.
@export var turn_distance := 7.0
## ...or how long it keeps up the act, whichever comes first.
@export var turn_time := 11.0

var state := State.RUN
var wave := -1
var target: Node3D  ## the camera
var look_seed := 0
var grabbed_by: Node3D

var _t := 0.0
var _model: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _label: Label3D
var _stumble := 0.0
var _shot_cd := 0.0
var _mats: Array[StandardMaterial3D] = []
var _eye_mat: StandardMaterial3D
var _glint_in := 1.2
var _glint := 0.0


func _ready() -> void:
	add_to_group("townsfolk")
	if impostor:
		run_speed = 1.45
		_glint_in = randf_range(0.6, 1.4)
	_build()
	if side == 0.0 and target:
		var r := target.global_basis.x
		side = signf((global_position - target.global_position).dot(r))
		if side == 0.0:
			side = 1.0


func huntable() -> bool:
	return state == State.RUN and not impostor


func in_danger() -> bool:
	return state == State.RUN or state == State.GRABBED


func aim_point() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func grab(by: Node3D) -> void:
	if state != State.RUN:
		return
	state = State.GRABBED
	grabbed_by = by
	_say("HELP!", true)
	Sfx.bark(_voice(), "HELP!")


func release() -> void:
	if state != State.GRABBED:
		return
	state = State.RUN
	grabbed_by = null
	_say("", false)


func taken() -> void:
	if state != State.GRABBED:
		return
	state = State.LOST
	_label.visible = false
	lost.emit(self)
	var tw := create_tween()
	tw.tween_property(self, "position:y", -2.5, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if not in_danger() or _shot_cd > 0.0:
		return false
	if impostor:
		_unmask(player_id)
		return true
	_shot_cd = 0.6
	_stumble = 0.45
	_say("OW!", false)
	Sfx.bark(_voice(), "OW!", 0.0)
	for m in _mats:
		var c := m.albedo_color
		m.albedo_color = Color.WHITE
		get_tree().create_timer(0.1).timeout.connect(func() -> void: m.albedo_color = c)
	shot.emit(self, player_id)
	return false


func _process(delta: float) -> void:
	_t += delta
	_shot_cd = maxf(0.0, _shot_cd - delta)
	if target == null or state == State.SAFE or state == State.LOST:
		return
	if state == State.GRABBED:
		_model.rotation.z = sin(_t * 22.0) * 0.18
		_label.modulate.a = 0.6 + 0.4 * sin(_t * 10.0)
		_pose(1.0, 0.0)
		return
	_model.rotation.z = 0.0
	if _label.visible and _label.text != "HELP!":
		_label.modulate.a = maxf(0.0, _label.modulate.a - delta * 1.5)
	var goal := _goal()
	var to := goal - global_position
	to.y = 0.0
	var d := to.length()
	if d > 0.05:
		look_at(global_position + to, Vector3.UP)
	if global_position.distance_to(target.global_position) > 38.0:
		queue_free()  # the truck left them far behind
		return
	if impostor and (global_position.distance_to(target.global_position) < turn_distance or _t > turn_time):
		_turn()
		return
	if d < 1.2:
		_reach_truck()
		return
	var speed := run_speed
	if _stumble > 0.0:
		_stumble -= delta
		speed *= 0.2
	global_position += to / d * minf(speed * delta, d)
	_pose(0.0, speed)


func _turn() -> void:
	state = State.LOST
	turned.emit(self)
	queue_free()


func _unmask(by_player: int) -> void:
	state = State.LOST
	var at := aim_point()
	Fx.burst(get_parent(), at, Fx.GOO, 26, 7.0, 0.15, 0.9, 80.0)
	Fx.puff(get_parent(), at, Color(Fx.GOO, 0.7), 1.3, 0.45)
	Sfx.play("squelch", -2.0)
	unmasked.emit(self, by_player)
	queue_free()


func _goal() -> Vector3:
	var b := target.global_basis
	var fwd := -b.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0, fwd.x)
	var g := target.global_position + right * side * 1.9 + fwd * 1.2
	g.y = 0.0
	return g


func _reach_truck() -> void:
	state = State.SAFE
	saved.emit(self)
	Sfx.bark(_voice(), "THANK YOU!", -3.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", 1.4, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.2)
	tw.chain().tween_callback(queue_free)


func _pose(struggle: float, speed: float) -> void:
	if impostor:
		_pose_calm(speed)
		return
	var swing := sin(_t * (6.0 + speed * 2.5)) * (0.7 if speed > 0.1 else 0.1)
	if _legs.size() == 2:
		_legs[0].rotation.x = swing
		_legs[1].rotation.x = -swing
	if _arms.size() == 2:
		# Arms flailing overhead in a panic.
		var wave_a := sin(_t * 9.0) * 0.5
		_arms[0].rotation.z = 2.6 + wave_a + struggle * 0.3
		_arms[1].rotation.z = -2.6 - wave_a - struggle * 0.3
	_model.position.y = absf(sin(_t * (6.0 + speed * 2.5))) * 0.08 * minf(speed, 1.0)


## The tells: an even stroll, arms dead still at the sides, and every so
## often a cold glint in the eyes.
func _pose_calm(speed: float) -> void:
	var swing := sin(_t * (3.0 + speed * 1.6)) * 0.35
	if _legs.size() == 2:
		_legs[0].rotation.x = swing
		_legs[1].rotation.x = -swing
	if _arms.size() == 2:
		_arms[0].rotation.z = 0.04
		_arms[1].rotation.z = -0.04
	_model.position.y = 0.0
	var dt := get_process_delta_time()
	_glint_in -= dt
	if _glint_in <= 0.0:
		_glint = 0.35
		_glint_in = randf_range(1.3, 2.2)
	_glint = maxf(0.0, _glint - dt)
	_eye_mat.emission_energy_multiplier = 9.0 * sin(PI * _glint / 0.35) if _glint > 0.0 else 0.0


## Which recorded townsperson voice fits this look (FOLK0..3).
func _voice() -> String:
	if outfit == 4:
		return "FOLK2"
	if outfit == 5:
		return "FOLK1"
	return "FOLK%d" % (look_seed % 4)


func _say(text: String, keep: bool) -> void:
	_label.text = text
	_label.visible = text != ""
	_label.modulate.a = 1.0
	if not keep and text != "":
		pass  # fades out in _process


# --- Look -------------------------------------------------------------------

func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var v := look_seed % 4 if outfit < 0 else outfit
	var skin := _mat(Color(0.82, 0.72, 0.62))
	var top: StandardMaterial3D
	var bottom: StandardMaterial3D
	var hat: StandardMaterial3D = null
	match v:
		0:  # Mabel the waitress: dress and apron
			top = _mat(Color(0.75, 0.75, 0.78))
			bottom = top
		1:  # farmer in overalls and a straw hat
			top = _mat(Color(0.95, 0.95, 0.92))
			bottom = _mat(Color(0.25, 0.28, 0.38))
			hat = _mat(Color(0.85, 0.78, 0.55))
		2:  # banker in a dark suit and fedora
			top = _mat(Color(0.2, 0.2, 0.22))
			bottom = top
			hat = _mat(Color(0.12, 0.12, 0.12))
		4:  # deputy: light uniform shirt, dark trousers, campaign hat
			top = _mat(Color(0.78, 0.74, 0.64))
			bottom = _mat(Color(0.18, 0.18, 0.2))
			hat = _mat(Color(0.62, 0.56, 0.44))
		5:  # mill hand: coveralls and a flat cap
			top = _mat(Color(0.42, 0.44, 0.48))
			bottom = top
			hat = _mat(Color(0.25, 0.25, 0.27))
		_:  # church lady in a light coat
			top = _mat(Color(0.9, 0.88, 0.84))
			bottom = _mat(Color(0.5, 0.48, 0.46))
	# Legs (pivot at the hip so they swing).
	for x in [-0.12, 0.12]:
		var hip := Node3D.new()
		hip.position = Vector3(x, 0.85, 0)
		_model.add_child(hip)
		_box(hip, Vector3(0.16, 0.85, 0.18), Vector3(0, -0.42, 0), bottom)
		_legs.append(hip)
	if v == 0 or v == 3:
		_box(_model, Vector3(0.5, 0.45, 0.34), Vector3(0, 0.75, 0), bottom)  # skirt
	_box(_model, Vector3(0.48, 0.62, 0.3), Vector3(0, 1.2, 0), top)  # torso
	if v == 0:
		_box(_model, Vector3(0.36, 0.6, 0.04), Vector3(0, 1.0, -0.17), _mat(Color(1, 1, 1)))  # apron
	if v == 4:
		_box(_model, Vector3(0.09, 0.09, 0.03), Vector3(-0.12, 1.35, -0.16), _mat(Color(1, 1, 0.85)))  # badge
	# Arms (pivot at the shoulder).
	for x in [-0.3, 0.3]:
		var sh := Node3D.new()
		sh.position = Vector3(x, 1.45, 0)
		_model.add_child(sh)
		_box(sh, Vector3(0.13, 0.6, 0.14), Vector3(0, -0.3, 0), top)
		_box(sh, Vector3(0.13, 0.12, 0.14), Vector3(0, -0.64, 0), skin)
		_arms.append(sh)
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.36
	_mesh(_model, head, Vector3(0, 1.72, 0), skin)
	# Eyes (everyone has them; only a pod's ever shine).
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.08, 0.08, 0.08)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1, 1, 0.9)
	_eye_mat.emission_energy_multiplier = 0.0
	var eye := SphereMesh.new()
	eye.radius = 0.042
	eye.height = 0.084
	for x in [-0.065, 0.065]:
		_mesh(_model, eye, Vector3(x, 1.75, -0.15), _eye_mat)
	if hat:
		var brim := CylinderMesh.new()
		brim.top_radius = 0.3 if v == 1 or v == 4 else 0.24
		brim.bottom_radius = brim.top_radius
		brim.height = 0.03
		_mesh(_model, brim, Vector3(0, 1.84, 0), hat)
		var crown := CylinderMesh.new()
		crown.top_radius = 0.13
		crown.bottom_radius = 0.16
		crown.height = 0.16
		_mesh(_model, crown, Vector3(0, 1.93, 0), hat)
	elif v == 0:
		var bun := SphereMesh.new()
		bun.radius = 0.1
		bun.height = 0.2
		_mesh(_model, bun, Vector3(0, 1.86, 0.08), _mat(Color(0.3, 0.25, 0.2)))

	_label = Label3D.new()
	_label.font_size = 64
	_label.pixel_size = 0.006
	_label.outline_size = 18
	_label.outline_modulate = Color.BLACK
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 5
	_label.position = Vector3(0, 2.35, 0)
	_label.visible = false
	add_child(_label)

	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 1.85, 0.4)
	cs.shape = shape
	cs.position = Vector3(0, 0.95, 0)
	zone.add_child(cs)
	add_child(zone)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	_mats.append(m)
	return m


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, pos, mat)
