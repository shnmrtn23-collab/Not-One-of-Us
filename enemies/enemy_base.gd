class_name EnemyBase
extends Node3D
## Shared enemy behavior: erupt from the ground, close in on the camera,
## telegraph an attack with a shrinking ring, take hits, die.
## Subclasses override _build_body() to make their look and HitZones.
## The model's front is -Z (it looks_at the camera).
##
## Stationary enemies (burrowers) don't walk: they attack from where they
## are once the camera is close and they're in front of it.
##
## The warning ring is drawn by the HUD (ring_info()), so it stays in the
## target player's color on top of the black-and-white film.

signal died(enemy: EnemyBase, killer_id: int, weak_spot: bool)
signal attacked(enemy: EnemyBase)

@export var max_health := 3.0
@export var move_speed := 2.5
@export var stop_distance := 4.0
@export var telegraph_time := 2.5
@export var score_value := 100
@export var rise_time := 0.45
## Quietly removed if the rail leaves it this far behind.
@export var despawn_distance := 30.0
## Sideways spread of where enemies line up in front of you (meters).
@export var lane_spread := 2.2
## Stay put and attack from here instead of walking up to the camera.
@export var stationary := false
## Stationary only: attack when the camera is this close (meters).
@export var attack_range := 14.0

var health := 3.0
var wave := -1
## Which player this enemy is going after (its ring shows their color).
var target_player := 0
var ring_color := Color(1.0, 0.18, 0.15)
## Set once a "look out" has been sent for this attack.
var warned := false
var target: Node3D
var active := true
## A townsperson this weevil is chasing instead of the truck (Townsfolk).
var prey: Node3D
var _grabbing := false
## A reflection in the Hall of Mirrors: looks real, never attacks, and
## shooting it just breaks glass. Vanishes once its wave's real ones are gone.
var decoy := false
## Sits on the coaster track: rams you if you reach it still alive.
var ram := false
signal decoy_shot(enemy: EnemyBase, by_player: int)
var _decoy_check := 0.0

var _telegraph_t := -1.0
var _lane := 0.0
var _base_scale := Vector3.ONE
var _trail_t := 0.0
var _dead := false
var _rising := true
var _hidden := false        # underground: can't be shot, doesn't attack
var _ring_pivot: Node3D
var _ring_scale := 1.0
var _ring_draw_color := Color.RED
var _materials: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []


func _ready() -> void:
	_base_scale = scale
	health = max_health
	_lane = randf_range(-lane_spread, lane_spread)
	if decoy:
		add_to_group("decoys")
	else:
		add_to_group("enemies")
	_build_body()
	_build_ring()
	if decoy:
		for m in _materials:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.78
	_on_spawned()


# --- Overridables -----------------------------------------------------------

func _build_body() -> void:
	pass


## Where the telegraph ring sits, in local space. Put it on the weak spot.
func ring_offset() -> Vector3:
	return Vector3(0, 1.0, 0)


## Called once after building. Default: burst out of the ground.
func _on_spawned() -> void:
	_rise()


## The wind-up finished: return true if it hits now (a swipe), false if the
## subclass delivers it some other way (a spitter's glob).
func _lands_attack() -> bool:
	return true


## Called after each attack lands. Default: a lunge.
func _after_attack() -> void:
	_lunge()


## World point an aim-assist or test bot should shoot at (the weak spot).
func aim_point() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)


# --- Public -----------------------------------------------------------------

func is_dead() -> bool:
	return _dead


func is_telegraphing() -> bool:
	return _telegraph_t >= 0.0 and not decoy


## 0..1 through the current attack wind-up (0 when not attacking).
func telegraph_progress() -> float:
	return clampf(_telegraph_t / telegraph_time, 0.0, 1.0) if _telegraph_t >= 0.0 and not decoy else 0.0


## Underground or still emerging: not worth shooting at yet.
func is_hidden() -> bool:
	return _hidden


## What the HUD needs to draw this enemy's warning ring.
func ring_info() -> Dictionary:
	return {
		"visible": _telegraph_t >= 0.0 and not _dead and not _hidden and not decoy,
		"pos": _ring_pivot.global_position,
		"radius": 0.5 * _ring_scale,
		"color": _ring_draw_color,
	}


func reset_telegraph() -> void:
	if _telegraph_t >= 0.0:
		_telegraph_t = 0.0


func receive_hit(damage: float, killer_id: int, weak_spot: bool, _pos: Vector3) -> bool:
	if _dead or _hidden:
		return false
	if decoy:
		decoy_shot.emit(self, killer_id)
		shatter()
		return false
	health -= damage
	_flash()
	_sfx("hit", -4.0)
	if _pos != Vector3.ZERO:
		Fx.burst(get_parent(), _pos, Fx.GOO, 6, 3.0, 0.08, 0.4, 60.0, Vector3.UP, -10.0)
	# A hit knocks the attack back so good shooting buys time.
	if _telegraph_t >= 0.0:
		_telegraph_t = maxf(0.0, _telegraph_t - 0.6)
	if health <= 0.0:
		_die(killer_id, weak_spot)
	return true


# --- Behavior ---------------------------------------------------------------

## Shared slow-down for every weevil (the Bug Bomb power-up).
static var time_mult := 1.0


func _process(delta: float) -> void:
	if _dead or not active or target == null:
		return
	delta *= time_mult
	if decoy:
		_decoy_process(delta)
	if ram and not _hidden and not _rising and global_position.distance_to(target.global_position) < 2.8:
		attacked.emit(self)  # it was still on the track
		vanish()
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()

	if dist > despawn_distance:
		remove_from_group("enemies")
		_dead = true
		queue_free()
		return

	if dist > 0.05:
		look_at(global_position + to, Vector3.UP)

	if _rising or _hidden:
		return

	if stationary:
		var cam_fwd := -target.global_basis.z
		var in_front := (global_position - target.global_position).dot(cam_fwd) > 1.5
		if _telegraph_t < 0.0:
			if in_front and dist <= attack_range:
				_telegraph_t = 0.0
		elif not in_front or dist > attack_range + 3.0:
			_telegraph_t = -1.0  # the rail carried us out of reach
		else:
			_advance_telegraph(delta)
		return

	if prey != null:
		if is_instance_valid(prey) and (_grabbing or prey.huntable()):
			_hunt(delta)
			return
		prey = null  # they made it to the truck: come for us instead
		_grabbing = false
		_telegraph_t = -1.0

	# Close in on a spot in front of the camera (offset by this enemy's lane)
	# so attackers always end up on screen, never beside or behind you.
	var goal := _attack_spot()
	var to_goal := goal - global_position
	to_goal.y = 0.0
	var goal_dist := to_goal.length()

	if _telegraph_t < 0.0:
		if goal_dist > 0.4:
			global_position += to_goal / goal_dist * minf(move_speed * delta, goal_dist)
			if move_speed > 6.0:  # stampeding: kick up a dust trail
				_trail_t -= delta
				if _trail_t <= 0.0:
					_trail_t = 0.12
					Fx.puff(get_parent(), global_position + Vector3(0, 0.3, 0), Color(Fx.DIRT, 0.55), 1.0, 0.5)
		else:
			_telegraph_t = 0.0
	else:
		# Target ran off (rail resumed or camera turned): give chase again.
		if goal_dist > 2.5:
			_telegraph_t = -1.0
			return
		_advance_telegraph(delta)


func _decoy_process(delta: float) -> void:
	# A shimmer, like a reflection in warped glass.
	scale = _base_scale * Vector3(1.0 + 0.06 * sin(Time.get_ticks_msec() / 140.0), 1.0, 1.0)
	_decoy_check -= delta
	if _decoy_check > 0.0:
		return
	_decoy_check = 0.4
	for n in get_tree().get_nodes_in_group("enemies"):
		if n.wave == wave:
			return
	shatter(false)  # the real ones are gone: the reflections go with them


## Break the glass this reflection lives in.
func shatter(shot := true) -> void:
	if _dead:
		return
	_dead = true
	_set_zones(false)
	remove_from_group("decoys")
	if shot:
		_sfx("glass", -2.0)
	Fx.burst(get_parent(), aim_point(), Color(0.9, 0.95, 1.0), 26, 7.0, 0.1, 0.7, 80.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", _base_scale * Vector3(1.6, 0.05, 1.6), 0.2)
	tw.tween_callback(queue_free)


## Chase the townsperson, grab them, and drag them off when the ring closes.
func _hunt(delta: float) -> void:
	# Come at them from the side (as the camera sees it), so a shot at the
	# weevil doesn't have to go through the person.
	var cam_right := target.global_basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()
	var side := 1.0 if (global_position - prey.global_position).dot(cam_right) >= 0.0 else -1.0
	var p := prey.global_position + cam_right * side * 0.95
	p.y = global_position.y
	var to := p - global_position
	var d := to.length()
	if d > 0.05:
		look_at(global_position + Vector3(to.x, 0, to.z), Vector3.UP)
	if not _grabbing:
		if d > 1.0:
			global_position += to / d * minf(move_speed * delta, d - 0.9)
		else:
			_grabbing = true
			_telegraph_t = 0.0
			prey.grab(self)
	else:
		_advance_telegraph(delta)


## Quietly burrow away (with a townsperson, or when the reel moves on).
func vanish() -> void:
	if _dead:
		return
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Fx.DIRT, 16, 5.0, 0.2, 0.8, 40.0)
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 2.5, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _advance_telegraph(delta: float) -> void:
	if decoy:
		return  # reflections only look menacing
	_telegraph_t += delta
	var k := clampf(_telegraph_t / telegraph_time, 0.0, 1.0)
	_ring_scale = lerpf(2.6, 0.95, k)  # closes in to hug the weak spot
	# Ring in the target player's color, brightening and blinking near the end.
	var c := ring_color.lerp(Color.WHITE, k * 0.5)
	if k > 0.75 and fmod(_telegraph_t, 0.16) < 0.08:
		c = Color.WHITE
	_ring_draw_color = c
	if _telegraph_t >= telegraph_time and _grabbing:
		if is_instance_valid(prey):
			prey.taken()
		vanish()
		return
	if _telegraph_t >= telegraph_time:
		if _lands_attack():
			attacked.emit(self)
		_telegraph_t = 0.0
		warned = false
		_after_attack()


func _attack_spot() -> Vector3:
	var b := target.global_basis
	var fwd := -b.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var spot := target.global_position + fwd * stop_distance + right * _lane
	spot.y = global_position.y
	return spot


func _rise() -> void:
	var final_y := position.y
	position.y = final_y - 1.8
	_rising = true
	_sfx("chitter", -6.0)
	var ground := global_position
	ground.y = final_y + (global_position.y - position.y)
	Fx.burst(get_parent(), ground + Vector3(0, 0.2, 0), Fx.DIRT, 18, 7.0 * _base_scale.x, 0.22, 0.9, 40.0)
	Fx.puff(get_parent(), ground + Vector3(0, 0.4, 0), Color(Fx.DIRT, 0.6), 1.6 * _base_scale.x, 0.7)
	var tw := create_tween()
	tw.tween_property(self, "position:y", final_y, rise_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _rising = false)


func _lunge() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", _base_scale * Vector3(1.15, 0.9, 1.15), 0.08)
	tw.tween_property(self, "scale", _base_scale, 0.15)


func _die(killer_id: int, weak_spot: bool) -> void:
	if _grabbing and is_instance_valid(prey):
		prey.release()
	_grabbing = false
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	_sfx("squelch")
	died.emit(self, killer_id, weak_spot)
	var splat := aim_point()
	Fx.burst(get_parent(), splat, Fx.GOO, 30 if weak_spot else 20, 8.0, 0.16, 0.9, 80.0)
	Fx.puff(get_parent(), splat, Color(Fx.GOO, 0.7), 1.4 * _base_scale.x, 0.45)
	if _base_scale.x > 1.3:
		Fx.shake(self, 0.3, 0.4)
	var tw := create_tween()
	tw.tween_property(self, "scale", _base_scale * Vector3(1.4, 0.12, 1.4), 0.18).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.4)
	tw.tween_callback(queue_free)


func _set_zones(on: bool) -> void:
	for zone in find_children("*", "HitZone", true, false):
		(zone as HitZone).collision_layer = 1 if on else 0


func _sfx(sound: String, volume_db := 0.0) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.movie(sound, volume_db)


func _flash() -> void:
	for m in _materials:
		m.albedo_color = Color.WHITE
	var tw := create_tween()
	tw.tween_interval(0.06)
	tw.tween_callback(func() -> void:
		for i in _materials.size():
			_materials[i].albedo_color = _base_colors[i])


# --- Gray-box building helpers ----------------------------------------------

func _mat(color: Color, emissive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if emissive:
		m.emission_enabled = true
		m.emission = color
	_materials.append(m)
	_base_colors.append(color)
	return m


func _add_mesh(mesh: Mesh, material: Material, pos: Vector3, scl := Vector3.ONE, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	add_child(mi)
	return mi


func _add_zone(shape: Shape3D, pos: Vector3, multiplier := 1.0, weak := false) -> HitZone:
	var zone := HitZone.new()
	zone.multiplier = multiplier
	zone.is_weak_spot = weak
	zone.target = self
	zone.monitoring = false
	zone.position = pos
	var cs := CollisionShape3D.new()
	cs.shape = shape
	zone.add_child(cs)
	add_child(zone)
	return zone


func _build_ring() -> void:
	# Just a marker for where the HUD draws the ring (see ring_info()).
	_ring_pivot = Node3D.new()
	_ring_pivot.name = "RingMarker"
	_ring_pivot.position = ring_offset()
	add_child(_ring_pivot)
