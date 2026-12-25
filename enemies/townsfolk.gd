class_name Townsfolk
extends Node3D
## A townsperson running for the truck. Weevils may chase them: one that
## catches them holds on while its ring closes, then drags them off unless
## a player shoots it first. Shooting a townsperson is a penalty (they're
## only winded - it's a family picture).
##
## An impostor is a pod wearing a neighbor's face. Its tells, all of them
## readable in black-and-white at a distance:
##   - no shadow: real folks have a dark pool at their feet; a pod has none
##   - the stare: real folks look back over their shoulder in a panic; a pod's
##     head stays locked on you
##   - the walk: an even stroll, arms dead still, no bob, and now and then the
##     head snaps to a wrong angle
##   - the eyes: every so often they catch the light
##   - the fluff: wisps of pod down drift off it
##   - silence: real folks holler "WAIT FOR ME!"; a pod never makes a sound
## It turns into a pod person once it gets close to the truck - shooting it
## first is a good catch, not a penalty.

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
## Clothes: -1 picks by look_seed; 4 a sheriff's deputy, 5 a mill hand,
## 6 the stationmaster, 7 the pastor, 8 Dr. Cross, 9 June.
@export var outfit := -1
## How close to the truck an impostor gets before it turns.
@export var turn_distance := 7.0
## ...or how long it keeps up the act, whichever comes first.
@export var turn_time := 11.0
## Story figures (the two Dr. Crosses, the two Junes): "cross_real",
## "cross_copy", "june_real", "june_copy". They never turn and pods leave
## them alone; the director decides what a shot means.
@export var story_role := ""
## What a story figure shouts, once, as it comes (real ones only).
@export var shout := ""
## A hum that follows a story figure ("hum_real" / "hum_wrong").
@export var hum := ""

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
## PARANOIA modifier (core/replay.gd): impostors throw a shadow, shed no
## fluff and glint far less often.
static var paranoia := false
var _glint := 0.0
var _head: Node3D
## Scanned, rigged models for the looks that have one (models/characters/).
## Without one, the box figure is used.
const MODELS := {0: "mabel", 1: "farmer", 2: "banker", 3: "church_lady", 4: "deputy", 5: "mill_hand", 6: "stationmaster", 7: "pastor"}
var model_name := ""
var _cm: CharacterModel
var _eyes: Node3D
var _shadow: MeshInstance3D
var _snap_in := 2.5
var _snap := 0.0
var _snap_dir := 1.0
var _fluff: CPUParticles3D
var _called := false
var _call_at := 0.0


func _ready() -> void:
	add_to_group("townsfolk")
	if impostor:
		run_speed = 1.45
		_glint_in = randf_range(0.6, 1.4)
		_snap_in = randf_range(1.2, 2.6)
	_call_at = 0.4 + float(look_seed % 5) * 0.25
	if story_role != "":
		turn_time = 1e9
		turn_distance = -1.0
	_build()
	if hum != "" and Sfx.SOUNDS.has(hum):
		var p := AudioStreamPlayer3D.new()
		p.name = "Hum"
		p.stream = Sfx.SOUNDS[hum]
		p.position = Vector3(0, 1.6, 0)
		p.unit_size = 6.0
		p.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
		add_child(p)
		p.play()
	if side == 0.0 and target:
		var r := target.global_basis.x
		side = signf((global_position - target.global_position).dot(r))
		if side == 0.0:
			side = 1.0


func huntable() -> bool:
	return state == State.RUN and not impostor and story_role == ""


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
	if not impostor and not _called and _t > _call_at:
		_called = true
		if story_role != "":
			if shout != "":
				_say(shout, false)
		else:
			_say("WAIT FOR ME!", false)
			Sfx.bark(_voice(), "WAIT FOR ME!", -4.0)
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
	if _fluff:
		_fluff.emitting = false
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
	# Panicked glances back over the shoulder.
	if _head:
		_head.rotation = Vector3(0.0, sin(_t * 2.3 + look_seed) * 0.9, 0.0)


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
	# The stare: the head stays on you, whichever way the body walks...
	if _head and target:
		var to_cam := target.global_position - _head.global_position
		var local := global_basis.inverse() * to_cam
		var yaw := atan2(-local.x, -local.z)
		var pitch := atan2(local.y, Vector2(local.x, local.z).length())
		# ...and every so often it snaps to an angle no neck should make.
		_snap_in -= dt
		if _snap_in <= 0.0:
			_snap = 0.45
			_snap_dir = -_snap_dir
			_snap_in = randf_range(2.2, 3.6)
		var tilt := 0.0
		if _snap > 0.0:
			_snap -= dt
			tilt = 0.75 * _snap_dir
		_head.rotation = Vector3(clampf(pitch, -0.5, 0.5), clampf(yaw, -1.4, 1.4), tilt)
	_glint_in -= dt
	if _glint_in <= 0.0:
		_glint = 0.35
		_glint_in = randf_range(1.3, 2.2) * (3.5 if paranoia else 1.0)
	_glint = maxf(0.0, _glint - dt)
	_eye_mat.emission_energy_multiplier = 9.0 * sin(PI * _glint / 0.35) if _glint > 0.0 else 0.0
	if _eyes:
		_eyes.visible = _glint > 0.0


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
		6:  # Mr. Dill the stationmaster: navy vest, peaked cap
			top = _mat(Color(0.16, 0.18, 0.26))
			bottom = _mat(Color(0.2, 0.2, 0.22))
			hat = _mat(Color(0.14, 0.16, 0.24))
		7:  # Pastor Abernathy: black suit
			top = _mat(Color(0.08, 0.08, 0.09))
			bottom = top
		8:  # Dr. Cross: long white lab coat, grey trousers
			top = _mat(Color(0.95, 0.95, 0.94))
			bottom = _mat(Color(0.35, 0.35, 0.37))
		9:  # June: mid-grey print dress, dark cardigan
			top = _mat(Color(0.3, 0.32, 0.36))
			bottom = _mat(Color(0.62, 0.6, 0.66))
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
	if v == 0 or v == 3 or v == 9:
		_box(_model, Vector3(0.5, 0.45, 0.34), Vector3(0, 0.75, 0), bottom)  # skirt
	if v == 8:
		_box(_model, Vector3(0.52, 0.55, 0.34), Vector3(0, 0.72, 0), top)  # coat tails
	_box(_model, Vector3(0.48, 0.62, 0.3), Vector3(0, 1.2, 0), top)  # torso
	if v == 0:
		_box(_model, Vector3(0.36, 0.6, 0.04), Vector3(0, 1.0, -0.17), _mat(Color(1, 1, 1)))  # apron
	if v == 4:
		_box(_model, Vector3(0.09, 0.09, 0.03), Vector3(-0.12, 1.35, -0.16), _mat(Color(1, 1, 0.85)))  # badge
	if v == 7:
		_box(_model, Vector3(0.12, 0.05, 0.03), Vector3(0, 1.5, -0.16), _mat(Color(1, 1, 1)))  # collar
	# Arms (pivot at the shoulder).
	for x in [-0.3, 0.3]:
		var sh := Node3D.new()
		sh.position = Vector3(x, 1.45, 0)
		_model.add_child(sh)
		_box(sh, Vector3(0.13, 0.6, 0.14), Vector3(0, -0.3, 0), top)
		_box(sh, Vector3(0.13, 0.12, 0.14), Vector3(0, -0.64, 0), skin)
		_arms.append(sh)
	_head = Node3D.new()
	_head.position = Vector3(0, 1.6, 0)
	_model.add_child(_head)
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.36
	_mesh(_head, head, Vector3(0, 0.12, 0), skin)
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
		_mesh(_head, eye, Vector3(x, 0.15, -0.15), _eye_mat)
	if hat:
		var brim := CylinderMesh.new()
		brim.top_radius = 0.3 if v == 1 or v == 4 else 0.24
		brim.bottom_radius = brim.top_radius
		brim.height = 0.03
		_mesh(_head, brim, Vector3(0, 0.24, 0), hat)
		var crown := CylinderMesh.new()
		crown.top_radius = 0.13
		crown.bottom_radius = 0.16
		crown.height = 0.16
		_mesh(_head, crown, Vector3(0, 0.33, 0), hat)
	elif v == 0 or v == 9:
		var bun := SphereMesh.new()
		bun.radius = 0.1
		bun.height = 0.2
		_mesh(_head, bun, Vector3(0, 0.26, 0.08), _mat(Color(0.3, 0.25, 0.2)))

	_use_model(v)

	if impostor and not paranoia:
		# No shadow - not a real one, not a painted one.
		for mi in find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_build_fluff()
	else:
		_build_shadow()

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


## Swap the box figure for the scanned model of this look, if there is one.
## The pivots stay (invisible) and drive the model's bones.
func _use_model(v: int) -> void:
	model_name = MODELS.get(v, "")
	if story_role.begins_with("cross"):
		# The choice: the real Dr. Cross, or the copy with the fixed smile.
		model_name = "dr_cross_copy" if impostor else "dr_cross"
	if not CharacterModel.exists(model_name):
		model_name = ""
		return
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visible = false
	_cm = CharacterModel.make(model_name, _model)
	if _cm == null or _cm.skeleton == null:
		return
	_cm.link("thigh.L", _legs[0], true)
	_cm.link("thigh.R", _legs[1], true)
	_cm.link("upperarm.L", _arms[0], true)
	_cm.link("upperarm.R", _arms[1], true)
	_cm.link("head", _head)
	# The pod glint: two eyes on the head bone, shown only while they shine.
	var sk := _cm.skeleton
	var hb := sk.find_bone("head")
	if hb < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	sk.add_child(att)
	_eyes = Node3D.new()
	att.add_child(_eyes)
	var rest := sk.get_bone_global_rest(hb)
	var h := rest.origin.y / 0.87  # the head bone starts at 87% of the height
	var eye := SphereMesh.new()
	eye.radius = 0.016 * h
	eye.height = eye.radius * 2.0
	for x in [-0.019, 0.019]:
		var mi := MeshInstance3D.new()
		mi.mesh = eye
		mi.material_override = _eye_mat
		mi.position = rest.affine_inverse() * Vector3(x * h, 0.935 * h, -0.05 * h)
		_eyes.add_child(mi)
	_eyes.visible = false


## A soft dark pool at a real person's feet, so the tell reads even where
## the night has no light to cast one.
func _build_shadow() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.75))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := PlaneMesh.new()
	q.size = Vector2(1.3, 1.0)
	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	_shadow.mesh = q
	_shadow.material_override = m
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position = Vector3(0, 0.03, 0.1)
	add_child(_shadow)


## Wisps of pod down drifting off an impostor.
func _build_fluff() -> void:
	_fluff = CPUParticles3D.new()
	_fluff.name = "Fluff"
	_fluff.amount = 10
	_fluff.lifetime = 2.2
	_fluff.position = Vector3(0, 1.4, 0)
	_fluff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fluff.emission_box_extents = Vector3(0.25, 0.4, 0.15)
	_fluff.direction = Vector3(0, 1, 0)
	_fluff.spread = 60.0
	_fluff.initial_velocity_min = 0.1
	_fluff.initial_velocity_max = 0.35
	_fluff.gravity = Vector3(0, -0.15, 0)
	_fluff.scale_amount_min = 0.5
	_fluff.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 0.97, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.emission_enabled = true
	m.emission = Color(1, 1, 1)
	m.emission_energy_multiplier = 0.6
	q.material = m
	_fluff.mesh = q
	_fluff.local_coords = false
	add_child(_fluff)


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
