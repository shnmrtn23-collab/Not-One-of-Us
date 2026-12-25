class_name ReelDirector
extends Node3D
## Runs one reel: rail, waves, hearts, score, continues and the end card.
## Reusable for every reel; each reel scene just lays out its Rail,
## Timeline (RailEvents), Spawners and scenery.
##
## Two-player co-op: player 1 is always in (phone or mouse). Player 2 drops
## in whenever a second phone joins and calibrates. Each player has their
## own gun, hearts and continues; the score and critic rating are shared.
## Every enemy picks one player to attack, and its warning ring is drawn in
## that player's color.
##
## Expected children: Rail/Runner/Head/Camera3D, Timeline, Gun, HUD.

signal reel_finished(stats: Dictionary)
signal player_joined(player_id: int)
## The rail forked onto the shortcut.
signal branch_taken

const MAX_PLAYERS := 2
const TITLE_SCENE := "res://scenes/title.tscn"

## Set by the title screen: players already joined there, so start the
## reel straight away instead of waiting on the phone card.
static var skip_wait_once := false

## The reel that follows this one ("" = none). Its trigger pull on the end
## card rolls straight into it; the reload button watches this one again.
@export_file("*.tscn") var next_reel := ""
## Reels with a fork: the shortcut route (same as Rail's curve up to the
## BRANCH event, then its own way).
@export var alt_curve: Curve3D
## Background loop for this reel (Sfx.LOOPS key, "" = none).
@export var ambience := ""
## Music loop for this night (Sfx.LOOPS key); bosses switch to "boss".
@export var music := "theme"
## Dr. Cross talks over the radio (false on the nights he rides along).
@export var cross_on_radio := true
var _cross_on_radio := true
@export var reel_title := "REEL 1"
@export var reel_subtitle := ""
@export var max_hearts := 5
@export var start_delay := 2.0
@export var weak_spot_bonus := 1.5
## Hold the ride on a title card until player 1's phone is calibrated
## (a mouse click starts it too).
@export var wait_for_phone := true
## Shown above the scores on the end card.
@export var end_line := ""
## Familiar faces you can save in this night: name -> outfit number
## (Townsfolk.outfit). Saved or not is written to the story at the end.
@export var story_faces := {}

var waiting_for_player := false
var score := 0

## Per-player state: active, out, hearts, shots, hits, kills, bullseyes,
## hearts_lost, continues.
var players: Array[Dictionary] = []
var guns: Array[Gun] = []

var _waiting_wave := -1
var _hold_until := 0.0
var _pending_spawns: Dictionary = {}
var _game_over := false
var _finished := false
var _clock := 0.0
var _enemy_root: Node3D
var _next_target := 0
## The black-and-white film look (set_amount(0, fade) for the color finale).
var film: CanvasLayer
## Lines waiting to be shown: [speaker, text, seconds, radio, queued_at, max_wait].
var _lines: Array = []
var _line_busy := false
var _line_serial := 0
var _last_warning: Dictionary = {}
var _sun: DirectionalLight3D
var _sun_start := Vector3.ZERO
var _sun_energy := 1.0
var _env: Environment
var _ambient := 1.0
## Every line shown so far (handy for tests and a future subtitle log).
var lines_said: PackedStringArray = []
## How far the view drops when everyone ducks behind the tailgate.
@export var duck_depth := 0.85
## Seconds in cover before the gun is topped up (reloading behind cover).
@export var cover_reload := 0.35
## Pacing: weevils take this much longer to wind up an attack...
@export var telegraph_scale := 1.3
## ...and the gaps between them arriving are stretched by this much.
@export var spawn_spread := 1.3
## Power-up lengths (seconds).
@export var speed_loader_time := 8.0
@export var bug_bomb_time := 8.0
var _speed_until: Array[float] = [0.0, 0.0]
var _bomb_until := 0.0
var _drops_seen := 0
var _all_events: Array[RailEvent] = []
## Set when someone opens the shortcut (e.g. shoots the silo padlock).
var shortcut_open := false
var took_shortcut := false
## Points multiplier (the ONE HEART modifier doubles them).
var score_mult := 1.0
## True while the high-score initials are being typed: the trigger spells.
var _entering_initials := false
## Tonight's hidden keepsake (core/replay.gd), if it hasn't been found yet.
var keepsake: Keepsake
var branch_decided := false
## Townsfolk to rescue: totals for the end card.
var townsfolk_total := 0
var townsfolk_saved := 0
var townsfolk_lost := 0
var _scold_at := -99.0
## Pods passing as townsfolk: how many came out, and how many were spotted.
var _impostors := 0
var pods_spotted := 0
var _arcade_running := false
var _faces_saved := {}
var _choice_kind := ""
var _choice_result := ""
var _choice_done := false
var _choice_retry := 0
var _choice_real: Townsfolk
var _choice_copy: Townsfolk
const CHOICE_WAVE := 77
var _arcade_final := false
var _summon_explained := false
const POD_PERSON := preload("res://enemies/grunt.tscn")
var _spit_explained := false
var _mirror_quip_at := -99.0
## Seconds the ride has been rolling (for the time-in-cover stat).
var play_time := 0.0
var _cam_base_y := 0.0
var _dip := 0.0
var tailgate: Node3D

@onready var runner: RailRunner = $Rail/Runner
@onready var camera: Camera3D = $Rail/Runner/Head/Camera3D
@onready var gun: Gun = $Gun  ## Player 1's gun.
@onready var hud: CanvasLayer = $HUD
var pause_menu: PauseMenu


func _ready() -> void:
	if not DisplayServer.get_name() == "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	# Esc / P / Start: the pause menu (ui/pause_menu.gd).
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	_enemy_root = Node3D.new()
	_enemy_root.name = "Enemies"
	add_child(_enemy_root)
	camera.current = true
	hud.camera = camera
	_sun = get_node_or_null("Sun") as DirectionalLight3D
	if _sun:
		_sun_start = _sun.rotation_degrees
		_sun_energy = _sun.light_energy
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		_env = we.environment
		_ambient = _env.ambient_light_energy
	_apply_difficulty()
	_cross_on_radio = cross_on_radio
	var save := get_node_or_null("/root/Save")
	if save and scene_file_path != "":
		save.started(scene_file_path)
		# The big choices are made fresh each time their night is played.
		if night() == 8:
			save.story["cross"] = ""
		elif night() == 9:
			save.story["june"] = ""
	Replay.apply_mods(self)  # before hearts are handed out
	film = preload("res://ui/film_layer.gd").new()
	film.name = "Film"
	add_child(film)
	Replay.apply_film(self)
	Sfx.set_projector(true)
	for crate in find_children("*", "DynamiteCrate", true, false):
		(crate as DynamiteCrate).exploded.connect(_on_dynamite.bind(crate))

	for pid in MAX_PLAYERS:
		players.append({
			"active": pid == 0, "out": false, "hearts": max_hearts,
			"shots": 0, "hits": 0, "kills": 0, "bullseyes": 0,
			"hearts_lost": 0, "continues": 0,
			"ducking": false, "duck_t": 0.0, "cover_time": 0.0, "dodges": 0,
			"townsfolk_shot": 0, "mirrors_broken": 0,
		})
		var g: Gun = gun
		if pid > 0:
			g = Gun.new()
			g.name = "GunP%d" % (pid + 1)
			g.player_id = pid
			g.enabled = false
			add_child(g)
		g.camera = camera
		g.fired.connect(_on_fired.bind(pid))
		g.fired.connect(func(_hit: bool) -> void: Sfx.play("shot", -2.0, "SFX", 0.05))
		g.reloaded.connect(func() -> void: Sfx.play("reload", -3.0))
		g.ammo_changed.connect(func(a: int, c: int) -> void: hud.set_ammo(pid, a, c))
		g.empty_click.connect(func() -> void:
			hud.flash_reload(pid)
			Sfx.play("empty", -6.0, "SFX", 0.0)
			PhoneHost.notify(pid, SaucerProto.Ev.EMPTY))
		guns.append(g)
		hud.set_hearts(pid, max_hearts, max_hearts)
		hud.set_ammo(pid, g.ammo, g.clip_size)
	hud.set_active(0, true)
	hud.set_score(0)
	if _arcade():
		score = int(Save.arcade.score)
		hud.set_score(score)
	elif has_node("/root/Save") and not Save.arcade.is_empty():
		Save.end_arcade()  # wandered off the run (night select, etc.)

	GunInput.fire_pressed.connect(_on_any_fire)
	GunInput.reload_pressed.connect(func(_pid: int) -> void:
		if _finished and next_reel != "" and not _arcade_running and not _entering_initials:
			skip_wait_once = true
			get_tree().reload_current_scene())
	GunInput.ducking_changed.connect(_on_ducking_changed)
	_cam_base_y = camera.position.y
	_build_tailgate()
	PhoneHost.phone_calibrated.connect(_on_phone_calibrated)
	PhoneHost.phone_quit.connect(_on_phone_quit)
	runner.event_reached.connect(_on_event)
	runner.finished.connect(_finish)

	var events: Array[RailEvent] = []
	for n in $Timeline.get_children():
		if n is RailEvent:
			events.append(n)
	_all_events = events
	runner.setup(events.filter(func(ev: RailEvent) -> bool: return ev.route != RailEvent.Route.SHORT))
	Replay.shuffle_pods(self)  # who's a pod changes every run
	keepsake = Replay.place_keepsake(self)

	# A second phone that's already in (e.g. "watch again") rejoins at once.
	for pid in range(1, MAX_PLAYERS):
		if _phone_ready(pid):
			set_player_active(pid, true)

	var skip := skip_wait_once
	skip_wait_once = false
	if wait_for_phone and not skip and not _phone_ready(0):
		gun.enabled = false
		hud.show_card("NOT ONE OF US", "Open Saucer Remote on your phone to begin\n(or click to play with the mouse)\nA second phone can join any time for co-op", 0.0)
		await _wait_for_player()
		hud.hide_card()
		# Don't let the click or tap that started the show also fire a shot.
		await get_tree().process_frame
		gun.enabled = true

	waiting_for_player = false
	_arcade_running = _arcade()
	var sub := reel_subtitle
	if _arcade_running:
		sub += "\nARCADE  ·  NIGHT %d OF %d  ·  SCORE %d" % [Save.night_number(scene_file_path), Save.NIGHTS.size(), score]
	hud.show_card(reel_title, sub, start_delay)
	Sfx.play_music(music, -9.0)
	Sfx.set_ambience(ambience)
	await get_tree().create_timer(start_delay, false).timeout
	runner.start()


func _phone_ready(pid: int) -> bool:
	var ph := PhoneHost.get_phone(pid)
	return not ph.is_empty() and ph.connected and ph.calibrated


## Resolves when player 1's phone is calibrated, or someone clicks the mouse.
func _wait_for_player() -> void:
	waiting_for_player = true
	var done := [false]
	var finish := func(player_id: int) -> void:
		if player_id == 0:
			done[0] = true
	PhoneHost.phone_calibrated.connect(finish)
	GunInput.fire_pressed.connect(finish)
	while not done[0] and not _phone_ready(0):
		await get_tree().process_frame
	PhoneHost.phone_calibrated.disconnect(finish)
	GunInput.fire_pressed.disconnect(finish)




func _process(delta: float) -> void:
	_clock += delta
	_warn_players()
	_update_cover(delta)
	_update_powerups()
	_update_dusk()
	if _waiting_wave >= 0 and not _game_over:
		if _clock >= _hold_until and not _wave_alive(_waiting_wave):
			_waiting_wave = -1
			runner.start()


## The sun sinks as the reel goes on: long shadows, then a moody dusk.
func _update_dusk() -> void:
	if _sun == null:
		return
	var length := runner.get_length()
	var k := clampf(runner.progress / length, 0.0, 1.0) if length > 0.0 else 0.0
	_sun.rotation_degrees.x = lerpf(_sun_start.x, -4.0, k)
	_sun.light_energy = lerpf(_sun_energy, _sun_energy * 0.45, k)
	if _env:
		_env.ambient_light_energy = lerpf(_ambient, _ambient * 0.55, k)


## "Look out!" on a player's phone when an attack on them is nearly due.
## At most once every few seconds per player.
func _warn_players() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as EnemyBase
		if enemy.warned or not enemy.is_telegraphing() or enemy.telegraph_progress() < 0.55:
			continue
		enemy.warned = true
		var pid := enemy.target_player
		if _clock - float(_last_warning.get(pid, -100.0)) > 4.0:
			_last_warning[pid] = _clock
			PhoneHost.notify(pid, SaucerProto.Ev.VOICE, SaucerProto.Voice.LOOK_OUT)


# --- Players ----------------------------------------------------------------

func set_player_active(pid: int, on: bool) -> void:
	var p := players[pid]
	if p.active == on:
		return
	p.active = on
	hud.set_active(pid, on)
	if on:
		p.out = false
		p.hearts = max_hearts
		hud.set_hearts(pid, p.hearts, max_hearts)
		hud.set_out(pid, false)
		if not waiting_for_player:
			hud.show_card("PLAYER %d JOINS THE FIGHT!" % (pid + 1), "", 1.5)
		player_joined.emit(pid)
		# Enable after this frame so the calibrating trigger pull isn't a shot.
		await get_tree().process_frame
		guns[pid].enabled = _gun_ok(pid)
	else:
		guns[pid].enabled = false
		_retarget_enemies_from(pid)
		_check_all_out()


## A player's gun works when they're in the show, not out, and not in cover.
func _gun_ok(pid: int) -> bool:
	var p := players[pid]
	return p.active and not p.out and not p.ducking and not _finished


func is_ducking(pid: int) -> bool:
	return players[pid].ducking


# --- Cover (point the phone at the floor to duck) ---------------------------

func _on_ducking_changed(pid: int, on: bool) -> void:
	if pid >= MAX_PLAYERS:
		return
	var p := players[pid]
	if on and (not p.active or p.out):
		on = false
	if p.ducking == on:
		return
	p.ducking = on
	p.duck_t = 0.0
	hud.set_ducking(pid, on)
	if waiting_for_player:
		return  # the title card turns the gun on itself
	if on:
		guns[pid].enabled = false
	else:
		# Pop up next frame so a trigger pull on the way up isn't eaten oddly.
		await get_tree().process_frame
		guns[pid].enabled = _gun_ok(pid)


func _update_cover(delta: float) -> void:
	var rolling := runner.is_processing() and not _finished and not _game_over and not waiting_for_player
	if rolling:
		play_time += delta
	var any := false
	var all := true
	for pid in MAX_PLAYERS:
		var p := players[pid]
		if not p.active or p.out:
			continue
		if p.ducking:
			any = true
			p.duck_t += delta
			if rolling:
				p.cover_time += delta
			if p.duck_t >= cover_reload and guns[pid].ammo < guns[pid].clip_size:
				guns[pid].refill()
		else:
			all = false
	var target := duck_depth if any and all else 0.0
	_dip = move_toward(_dip, target, delta * 6.0)
	var e := _dip / duck_depth if duck_depth > 0.0 else 0.0
	camera.position.y = _cam_base_y - duck_depth * (e * e * (3.0 - 2.0 * e))


## The truck's tailgate: out of sight while you stand, a wall to hide
## behind when you duck (top edge just under the middle of the screen).
func _build_tailgate() -> void:
	var head := camera.get_parent() as Node3D
	tailgate = Node3D.new()
	tailgate.name = "Tailgate"
	head.add_child(tailgate)
	tailgate.position = Vector3(0, -0.95, -1.2)  # top edge
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.62, 0.6, 0.56)
	paint.roughness = 0.75
	var rib := StandardMaterial3D.new()
	rib.albedo_color = Color(0.78, 0.76, 0.7)
	rib.roughness = 0.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.18, 0.18, 0.18)
	var parts := [
		[Vector3(2.6, 1.1, 0.06), Vector3(0, -0.55, 0.0), paint],  # gate panel
		[Vector3(2.7, 0.08, 0.16), Vector3(0, 0.0, 0.0), rib],     # top rail
		[Vector3(2.6, 0.05, 0.08), Vector3(0, -0.36, 0.04), rib],  # stamped ribs
		[Vector3(2.6, 0.05, 0.08), Vector3(0, -0.74, 0.04), rib],
		[Vector3(0.12, 1.1, 0.12), Vector3(-1.3, -0.55, 0.0), dark],  # posts
		[Vector3(0.12, 1.1, 0.12), Vector3(1.3, -0.55, 0.0), dark],
		[Vector3(0.10, 0.05, 0.05), Vector3(-1.05, 0.0, 0.09), dark],  # latches
		[Vector3(0.10, 0.05, 0.05), Vector3(1.05, 0.0, 0.09), dark],
	]
	for part in parts:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.position = part[1]
		mi.material_override = part[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tailgate.add_child(mi)
	# Hand-painted lettering on the gate.
	var lab := Label3D.new()
	lab.text = "GUS'S HAULING"
	lab.font_size = 48
	lab.pixel_size = 0.0022
	lab.modulate = Color(0.2, 0.2, 0.2)
	lab.outline_size = 0
	lab.position = Vector3(0, -0.2, 0.04)
	tailgate.add_child(lab)


# --- Spit, reflections ---------------------------------------------------------

func _on_spat(glob: Node3D) -> void:
	glob.landed.connect(func(g: Node3D, pid: int) -> void:
		var at: Vector3 = g.global_position
		Sfx.movie("splat", -2.0)
		_hurt_player(pid, at)
		if not players[pid].ducking:
			hud.damage_flash(Color(0.6, 0.9, 0.4)))
	glob.popped.connect(func(g: Node3D, pid: int) -> void:
		pid = clampi(pid, 0, MAX_PLAYERS - 1)
		score += 25
		hud.set_score(score)
		if not camera.is_position_behind(g.global_position):
			hud.popup_score("POP! +25", camera.unproject_position(g.global_position), PhoneHost.PLAYER_COLORS[pid] if active_count() > 1 else Color.WHITE))


func _on_decoy_shot(enemy: EnemyBase, pid: int) -> void:
	pid = clampi(pid, 0, MAX_PLAYERS - 1)
	players[pid].mirrors_broken += 1
	score = maxi(0, score - 50)
	hud.set_score(score)
	if not camera.is_position_behind(enemy.global_position):
		hud.popup_score("JUST A REFLECTION! -50", camera.unproject_position(enemy.aim_point()), Color(0.75, 0.85, 1.0))
	if _clock - _mirror_quip_at > 7.0:
		_mirror_quip_at = _clock
		say("GUS", ["That's a mirror, friend!", "Shootin' at your own reflection?", "Look for the ones fixin' to bite!"][players[pid].mirrors_broken % 3], 2.0, false, true)


# --- The fork ---------------------------------------------------------------

## Open the shortcut (the padlock was shot). Only counts before the fork.
func take_shortcut() -> void:
	if branch_decided:
		return
	shortcut_open = true


func _branch() -> void:
	branch_decided = true
	if not shortcut_open or alt_curve == null:
		return
	took_shortcut = true
	var at := runner.progress
	($Rail as Path3D).curve = alt_curve
	var list: Array[RailEvent] = []
	for ev in _all_events:
		if ev.route == RailEvent.Route.LONG:
			continue
		if ev.route == RailEvent.Route.BOTH and ev.alt_distance >= 0.0:
			ev.at_distance = ev.alt_distance
		list.append(ev)
	runner.setup(list, at)
	runner.progress = at
	branch_taken.emit()


# --- Townsfolk ----------------------------------------------------------------

func _spawn_townsfolk(spawner: EnemySpawner) -> void:
	var t := Townsfolk.new()
	t.wave = spawner.wave
	t.target = camera
	t.look_seed = townsfolk_total + _impostors
	t.side = spawner.side
	t.impostor = spawner.impostor
	t.outfit = spawner.outfit
	t.position = spawner.global_position
	if absf(t.position.y) < 1.0:
		t.position.y = 0.0
	t.saved.connect(_on_townsfolk_saved)
	t.lost.connect(_on_townsfolk_lost)
	t.shot.connect(_on_townsfolk_shot)
	t.turned.connect(_on_impostor_turned)
	t.unmasked.connect(_on_impostor_unmasked)
	_enemy_root.add_child(t)
	if t.impostor:
		_impostors += 1
		_teach_tells()
		return
	townsfolk_total += 1
	if spawner.chaser != null:
		# A weevil on their heels, a few steps behind (away from the truck).
		var enemy := spawner.chaser.instantiate() as EnemyBase
		enemy.wave = spawner.wave
		enemy.target = camera
		var away := (t.global_position - camera.global_position)
		away.y = 0.0
		var right := camera.global_basis.x
		right.y = 0.0
		var lr := 1.0 if townsfolk_total % 2 == 0 else -1.0
		enemy.position = t.global_position + away.normalized() * spawner.chase_gap * 0.8 + right.normalized() * lr * 1.6
		enemy.telegraph_time *= telegraph_scale
		enemy.move_speed = 4.3
		enemy.prey = t
		_assign_target(enemy, _pick_target())
		enemy.died.connect(_on_enemy_died)
		enemy.attacked.connect(_on_enemy_attacked)
		_enemy_root.add_child(enemy)


## The first pods in a crowd: Gus spells out the tells, one at a time.
const TELL_LINES := [
	"Careful - some of these folks ain't folks. Real ones run and holler. A pod just... walks.",
	"Look at the ground! Real folks throw a shadow. A pod don't throw nothin'.",
	"And watch the eyes. A pod stares right at ya, no matter which way it's walkin'.",
]
static var tells_taught := 0
var _tell_at := -99.0
func _teach_tells() -> void:
	if tells_taught >= TELL_LINES.size() or _clock - _tell_at < 15.0:
		return
	_tell_at = _clock
	say("GUS", TELL_LINES[tells_taught], 0.0, false, false, 10.0)
	tells_taught += 1


## A townsperson who appears mid-scene (cut out of a cocoon, out of a jail
## cell) and runs for the truck. Counts toward the rescue totals.
func spawn_folk_at(pos: Vector3, wave := -1, outfit := -1, side := 0.0) -> Townsfolk:
	var t := Townsfolk.new()
	t.wave = wave
	t.target = camera
	t.look_seed = townsfolk_total + _impostors
	t.side = side
	t.outfit = outfit
	t.position = pos
	t.saved.connect(_on_townsfolk_saved)
	t.lost.connect(_on_townsfolk_lost)
	t.shot.connect(_on_townsfolk_shot)
	_enemy_root.add_child(t)
	townsfolk_total += 1
	return t


func _on_townsfolk_saved(t: Townsfolk) -> void:
	for face in story_faces:
		if int(story_faces[face]) == t.outfit and not _faces_saved.get(face, false):
			_faces_saved[face] = true
			var line: Array = Story.FACE_LINES.get(face, [])
			if line.size() == 2:
				say(line[0], line[1], 0.0, false, false, 6.0)
	townsfolk_saved += 1
	score += 500
	hud.set_score(score)
	if not camera.is_position_behind(t.global_position):
		hud.popup_score("SAVED! +500", camera.unproject_position(t.global_position + Vector3(0, 2.2, 0)), Color(0.6, 1.0, 0.6))
	Sfx.play("ping", -4.0)
	if townsfolk_saved == 1:
		say("GUS", "Hop in the back! Keep your head down!", 2.0, false, false, 2.0)


func _on_townsfolk_lost(t: Townsfolk) -> void:
	townsfolk_lost += 1
	if not camera.is_position_behind(t.global_position):
		hud.popup_score("TAKEN!", camera.unproject_position(t.global_position + Vector3(0, 2.2, 0)), Color(1.0, 0.5, 0.4))
	Sfx.movie("hurt", -6.0)
	say("GUS", ["No! They got 'em!", "Dagnabbit - too late!", "We lost one!"][townsfolk_lost % 3], 1.8, false, false, 1.5)


func _on_townsfolk_shot(t: Townsfolk, pid: int) -> void:
	pid = clampi(pid, 0, MAX_PLAYERS - 1)
	players[pid].townsfolk_shot += 1
	score = maxi(0, score - 500)
	hud.set_score(score)
	if not camera.is_position_behind(t.global_position):
		hud.popup_score("DON'T SHOOT THE TOWNSFOLK! -500", camera.unproject_position(t.global_position + Vector3(0, 2.4, 0)), Color(1.0, 0.4, 0.3))
	PhoneHost.notify(pid, SaucerProto.Ev.HURT)
	if _clock - _scold_at > 6.0:
		_scold_at = _clock
		say("GUS", ["Hey! Watch where you're pointin' that thing!", "That's a PERSON, friend!", "Easy! Shoot the pods, not the neighbors!"][players[pid].townsfolk_shot % 3], 2.2, false, false, 8.0)


## The robot calls pod people up out of the ground beside it.
func _on_sentinel_summon(at: Vector3, count: int, boss: EnemyBase) -> void:
	if _finished or not is_instance_valid(boss):
		return
	var to_cam := camera.global_position - at
	to_cam.y = 0.0
	to_cam = to_cam.normalized()
	var right := Vector3(-to_cam.z, 0, to_cam.x)
	var scene: PackedScene = boss.get("summon_scene") if boss.get("summon_scene") != null else POD_PERSON
	for i in count:
		var enemy := scene.instantiate() as EnemyBase
		enemy.wave = boss.wave
		enemy.target = camera
		var s := -1.0 if i % 2 == 0 else 1.0
		var spread: float = boss.get("summon_spread") if boss.get("summon_spread") != null else 3.5
		enemy.position = at + right * s * (spread + i * 0.6) + to_cam * (2.0 + i * 1.2)
		enemy.position.y = boss.global_position.y + float(boss.get("summon_height") if boss.get("summon_height") != null else 0.0)
		enemy.telegraph_time *= telegraph_scale
		_assign_target(enemy, _pick_target())
		enemy.died.connect(_on_enemy_died)
		enemy.attacked.connect(_on_enemy_attacked)
		if enemy.has_signal("spat"):
			enemy.spat.connect(_on_spat)
		_enemy_root.add_child(enemy)
	if not _summon_explained and boss is Sentinel:
		_summon_explained = true
		say("GUS", "It's callin' up more of 'em!", 1.8, false, false, 2.0)


func _on_sentinel_enraged(boss: EnemyBase) -> void:
	var line: String = boss.get("enraged_line") if boss.get("enraged_line") != null else "You hurt it! Keep shooting into that visor!"
	say("DR. CROSS", line, 2.4, true, true)


## It got close enough: the act drops and a pod person stands there.
func _on_impostor_turned(t: Townsfolk) -> void:
	var enemy := POD_PERSON.instantiate() as EnemyBase
	if t.model_name != "":
		enemy.set("look", t.model_name)  # it was wearing this face
	enemy.wave = t.wave
	enemy.target = camera
	enemy.position = t.global_position
	enemy.rotation = t.rotation
	enemy.telegraph_time *= telegraph_scale
	_assign_target(enemy, _pick_target())
	enemy.died.connect(_on_enemy_died)
	enemy.attacked.connect(_on_enemy_attacked)
	_enemy_root.add_child(enemy)
	Fx.puff(_enemy_root, t.global_position + Vector3(0, 1.2, 0), Color(0.85, 0.85, 0.8, 0.6), 1.2, 0.4)
	Sfx.movie("scream", -3.0)
	if _clock - _scold_at > 5.0:
		_scold_at = _clock
		say("GUS", ["That ain't a person!", "Not one of us! Shoot it!", "It's TURNIN'!"][_impostors % 3], 1.8, false, false, 2.0)


func _on_impostor_unmasked(t: Townsfolk, pid: int) -> void:
	pid = clampi(pid, 0, MAX_PLAYERS - 1)
	pods_spotted += 1
	players[pid].kills += 1
	score += 300
	hud.set_score(score)
	PhoneHost.notify(pid, SaucerProto.Ev.KILL)
	if not camera.is_position_behind(t.global_position):
		hud.popup_score("GOOD EYE! +300", camera.unproject_position(t.global_position + Vector3(0, 2.2, 0)), Color(0.75, 1.0, 0.75))
	if pods_spotted == 1:
		say("GUS", "Good eye! Walked right up like nothin' was wrong!", 2.4, false, false, 2.0)


# --- Power-ups (Civil Defense supply drops) ---------------------------------

func drop_speed_loader() -> void:
	drop_supply(SupplyDrop.Kind.SPEED_LOADER)


func drop_bug_bomb() -> void:
	drop_supply(SupplyDrop.Kind.BUG_BOMB)


func drop_first_aid() -> void:
	drop_supply(SupplyDrop.Kind.FIRST_AID)


## Parachute a crate into view (it rides the camera, so it stays on screen).
func drop_supply(kind: int, side := 0.0) -> SupplyDrop:
	if _finished:
		return null
	var d := SupplyDrop.new()
	d.kind = kind
	if side == 0.0:
		side = -1.0 if _drops_seen % 2 == 1 else 1.0
	d.start_offset.x *= side
	d.end_offset.x *= side
	camera.get_parent().add_child(d)
	d.collected.connect(_on_supply)
	_drops_seen += 1
	if _drops_seen == 1:
		say("DR. CROSS", "I had Civil Defense drop supplies along the road - shoot the crates to grab 'em!", 0.0, true, false, 14.0)
	return d


func _on_supply(kind: int, pid: int) -> void:
	pid = clampi(pid, 0, MAX_PLAYERS - 1)
	var now := _clock
	var label := ""
	match kind:
		SupplyDrop.Kind.SPEED_LOADER:
			# Endless shots for everyone still in the show.
			for i in MAX_PLAYERS:
				if players[i].active and not players[i].out:
					_speed_until[i] = now + speed_loader_time
					guns[i].infinite = true
					guns[i].refill()
			label = "SPEED LOADER! NO RELOADS"
		SupplyDrop.Kind.BUG_BOMB:
			_bomb_until = now + bug_bomb_time
			EnemyBase.time_mult = 0.45
			Fx.shake(self, 0.12, 0.3)
			label = "FLARE! THEY'RE BLINDED"
		SupplyDrop.Kind.FIRST_AID:
			# Patch up whoever is worst off.
			var who := pid
			for i in MAX_PLAYERS:
				if players[i].active and not players[i].out and players[i].hearts < players[who].hearts:
					who = i
			var p := players[who]
			p.hearts = mini(max_hearts, p.hearts + 2)
			hud.set_hearts(who, p.hearts, max_hearts)
			label = "FIRST AID! +2 HEARTS" if active_count() == 1 else "FIRST AID FOR P%d!" % (who + 1)
	hud.popup_score(label, get_viewport().get_visible_rect().size * Vector2(0.5, 0.32), PhoneHost.PLAYER_COLORS[pid] if active_count() > 1 else Color.WHITE)
	PhoneHost.notify(pid, SaucerProto.Ev.BULLSEYE)


func _update_powerups() -> void:
	var banner := ""
	for i in MAX_PLAYERS:
		if guns[i].infinite:
			if _clock >= _speed_until[i] or players[i].out or _finished:
				guns[i].infinite = false
			elif banner == "":
				banner = "SPEED LOADER %d" % ceili(_speed_until[i] - _clock)
	if EnemyBase.time_mult < 1.0:
		if _clock >= _bomb_until or _finished:
			EnemyBase.time_mult = 1.0
		else:
			banner = ("%s   ·   " % banner if banner != "" else "") + "FLARE %d" % ceili(_bomb_until - _clock)
	hud.set_banner(banner)


func _exit_tree() -> void:
	EnemyBase.time_mult = 1.0
	Sfx.stop_voice()
	Sfx.set_ambience("")


func active_count() -> int:
	var n := 0
	for p in players:
		if p.active:
			n += 1
	return n


func _on_phone_calibrated(pid: int) -> void:
	if pid > 0:
		set_player_active(pid, true)


func _on_phone_quit(pid: int) -> void:
	if pid > 0:
		set_player_active(pid, false)


## Players an enemy may go after: active and still in.
func _alive_players() -> Array[int]:
	var out: Array[int] = []
	for pid in MAX_PLAYERS:
		if players[pid].active and not players[pid].out:
			out.append(pid)
	return out


func _pick_target() -> int:
	var alive := _alive_players()
	if alive.is_empty():
		return 0
	_next_target = (_next_target + 1) % alive.size()
	return alive[_next_target]


func _retarget_enemies_from(pid: int) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as EnemyBase
		if enemy.target_player == pid:
			_assign_target(enemy, _pick_target())


func _assign_target(enemy: EnemyBase, pid: int) -> void:
	enemy.target_player = pid
	enemy.ring_color = PhoneHost.PLAYER_COLORS[pid]


# --- Stats ------------------------------------------------------------------

func get_stats() -> Dictionary:
	var t := {"shots": 0, "hits": 0, "kills": 0, "continues": 0, "hearts_lost": 0, "cover_time": 0.0, "townsfolk_shot": 0}
	var per: Array[Dictionary] = []
	for pid in MAX_PLAYERS:
		var p := players[pid]
		if not p.active and p.shots == 0:
			continue
		for k in t:
			t[k] += p[k]
		per.append({
			"player": pid + 1, "shots": p.shots, "hits": p.hits, "kills": p.kills,
			"bullseyes": p.bullseyes, "continues": p.continues,
			"accuracy": float(p.hits) / float(p.shots) if p.shots > 0 else 0.0,
			"cover": _cover_frac(p.cover_time), "dodges": p.dodges,
		})
	var cover := _cover_frac(t.cover_time / maxf(1.0, per.size()))
	t["cover"] = cover
	return {
		"townsfolk_total": townsfolk_total,
		"townsfolk_saved": townsfolk_saved,
		"townsfolk_lost": townsfolk_lost,
		"impostors": _impostors,
		"pods_spotted": pods_spotted,
		"townsfolk_shot": t.townsfolk_shot,
		"took_shortcut": took_shortcut,
		"cover": cover,
		"score": score,
		"shots": t.shots,
		"hits": t.hits,
		"kills": t.kills,
		"accuracy": float(t.hits) / float(t.shots) if t.shots > 0 else 0.0,
		"continues": t.continues,
		"hearts_lost": t.hearts_lost,
		"stars": _critic_stars(t, per.size()),
		"finished": _finished,
		"players": per,
	}


func _cover_frac(seconds: float) -> float:
	return clampf(seconds / play_time, 0.0, 1.0) if play_time > 0.0 else 0.0


# --- Timeline ---------------------------------------------------------------

func _on_event(ev: RailEvent) -> void:
	if ev.delay > 0.0:
		await get_tree().create_timer(ev.delay, false).timeout
		if _finished:
			return
	if ev.play_sound != "":
		Sfx.movie(ev.play_sound, ev.sound_db)
	match ev.kind:
		RailEvent.Kind.SPAWN_WAVE:
			_spawn_wave(ev.wave)
		RailEvent.Kind.STOP_UNTIL_CLEAR:
			runner.stop()
			_spawn_wave(ev.wave)
			_waiting_wave = ev.wave
			_hold_until = _clock + ev.min_hold
		RailEvent.Kind.LOOK_AT:
			runner.look_at_node(ev.get_node_or_null(ev.look_target) as Node3D)
		RailEvent.Kind.LOOK_RESET:
			runner.clear_look()
		RailEvent.Kind.SET_SPEED:
			runner.speed = ev.speed
		RailEvent.Kind.END:
			_finish()
		RailEvent.Kind.SAY:
			say(ev.speaker, ev.text, ev.duration, ev.radio, false, ev.max_wait)
			if ev.phone_voice >= 0:
				PhoneHost.notify_all(SaucerProto.Ev.VOICE, ev.phone_voice)
		RailEvent.Kind.BRANCH:
			_branch()
		RailEvent.Kind.CALL:
			var target := ev.get_node_or_null(ev.call_target)
			if target and target.has_method(ev.call_method):
				target.call(ev.call_method)
			else:
				push_warning("RailEvent %s: can't call %s on %s" % [ev.name, ev.call_method, ev.call_target])


func _spawn_wave(wave: int) -> void:
	for s in get_tree().get_nodes_in_group("spawners"):
		var spawner := s as EnemySpawner
		if spawner and spawner.wave == wave and (spawner.enemy_scene or spawner.townsfolk):
			_spawn_from(spawner)


func _spawn_from(spawner: EnemySpawner) -> void:
	_pending_spawns[spawner.wave] = _pending_spawns.get(spawner.wave, 0) + 1
	if spawner.delay > 0.0:
		await get_tree().create_timer(spawner.delay * spawn_spread, false).timeout
	_pending_spawns[spawner.wave] -= 1
	if _finished:
		return
	if spawner.townsfolk:
		_spawn_townsfolk(spawner)
		return
	var enemy := spawner.enemy_scene.instantiate() as EnemyBase
	enemy.wave = spawner.wave
	enemy.target = camera
	enemy.position = spawner.global_position
	enemy.telegraph_time *= telegraph_scale
	enemy.decoy = spawner.decoy
	enemy.ram = spawner.ram
	if enemy.ram:
		enemy.stationary = true
		enemy.attack_range = 0.5  # never winds up: it just sits on the track
	if enemy.decoy:
		enemy.stop_distance = randf_range(7.0, 9.5)
		enemy.lane_spread = 4.2
	if enemy.decoy:
		enemy.decoy_shot.connect(_on_decoy_shot)
	if enemy.has_signal("spat"):
		enemy.spat.connect(_on_spat)
	if enemy.has_signal("summon") and enemy.get("is_boss") != false:
		_boss_music(enemy)
	if enemy.has_signal("summon"):
		enemy.summon.connect(_on_sentinel_summon.bind(enemy))
		if enemy.has_signal("enraged"):
			enemy.enraged.connect(_on_sentinel_enraged.bind(enemy))
	if spawner.size != 1.0:
		enemy.scale = Vector3.ONE * spawner.size
		enemy.max_health *= spawner.size * spawner.size
		enemy.score_value = int(enemy.score_value * spawner.size * 2.0)
		enemy.stop_distance *= 1.0 + (spawner.size - 1.0) * 0.6
	_assign_target(enemy, _pick_target())
	if spawner.speed_override > 0.0:
		enemy.move_speed = spawner.speed_override
		enemy.despawn_distance = 70.0  # they start behind the truck
		enemy.stop_distance = 7.5  # hang back a little so you see them gallop
	enemy.died.connect(_on_enemy_died)
	enemy.attacked.connect(_on_enemy_attacked)
	_enemy_root.add_child(enemy)
	if _game_over:
		enemy.active = false
	_introduce(enemy)


func _wave_alive(wave: int) -> bool:
	if _pending_spawns.get(wave, 0) > 0:
		return true
	for t in get_tree().get_nodes_in_group("townsfolk"):
		if (t as Townsfolk).wave == wave and (t as Townsfolk).in_danger():
			return true
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as EnemyBase).wave == wave:
			return true
	return false


# --- Combat -----------------------------------------------------------------

func _on_fired(hit: bool, pid: int) -> void:
	players[pid].shots += 1
	if hit:
		players[pid].hits += 1


func _on_enemy_died(enemy: EnemyBase, killer_id: int, weak_spot: bool) -> void:
	var p := players[clampi(killer_id, 0, MAX_PLAYERS - 1)]
	p.kills += 1
	if weak_spot:
		p.bullseyes += 1
	PhoneHost.notify(killer_id, SaucerProto.Ev.BULLSEYE if weak_spot else SaucerProto.Ev.KILL)
	if weak_spot:
		Fx.slowmo(self, 0.35, 0.07)  # a tiny hit-stop sells the bullseye
	var points := int(enemy.score_value * (weak_spot_bonus if weak_spot else 1.0) * score_mult)
	score += points
	hud.set_score(score)
	if not camera.is_position_behind(enemy.global_position):
		var label := ("BULLSEYE! +%d" if weak_spot else "+%d") % points
		hud.popup_score(label, camera.unproject_position(enemy.aim_point()), PhoneHost.PLAYER_COLORS[killer_id] if active_count() > 1 else Color.WHITE)


func _on_enemy_attacked(enemy: EnemyBase) -> void:
	if _game_over or _finished:
		return
	var pid := enemy.target_player
	if not players[pid].active or players[pid].out:
		pid = _pick_target()
		_assign_target(enemy, pid)
		if not players[pid].active or players[pid].out:
			return
	_hurt_player(pid, enemy.aim_point())


## Something reached a player: a swipe, a glob, a weevil on the coaster track.
func _hurt_player(pid: int, from: Vector3) -> void:
	if _game_over or _finished or DevTools.god:
		return
	if not players[pid].active or players[pid].out:
		pid = _pick_target()
		if not players[pid].active or players[pid].out:
			return
	var p := players[pid]
	if p.ducking:
		# Ducked behind the tailgate: it goes right over your head.
		p.dodges += 1
		Sfx.play("whoosh", -2.0)
		if not camera.is_position_behind(from):
			hud.popup_score("DUCKED!", camera.unproject_position(from), PhoneHost.PLAYER_COLORS[pid] if active_count() > 1 else Color.WHITE)
		return
	p.hearts -= 1
	p.hearts_lost += 1
	hud.set_hearts(pid, p.hearts, max_hearts)
	hud.damage_flash(PhoneHost.PLAYER_COLORS[pid] if active_count() > 1 else Color(0.8, 0, 0))
	PhoneHost.notify(pid, SaucerProto.Ev.HURT)
	Sfx.movie("hurt", -3.0)
	if p.hearts <= 0:
		_on_out_of_hearts(pid)


func _on_dynamite(by_player: int, kills: int, crate: Node3D) -> void:
	if kills > 0 and not camera.is_position_behind(crate.global_position):
		var label := "KABOOM! x%d" % kills if kills > 1 else "KABOOM!"
		hud.popup_score(label, camera.unproject_position(crate.global_position + Vector3(0, 2.0, 0)), PhoneHost.PLAYER_COLORS[by_player] if active_count() > 1 else Color.WHITE)


# --- Dialogue ---------------------------------------------------------------

## Queue a line of dialogue. Lines play one after another; a line that has
## waited longer than max_wait seconds is dropped (it would be out of date).
## interrupt = cut off whatever is showing and say this right now.
func say(speaker: String, text: String, seconds := 0.0, radio := false, interrupt := false, max_wait := 3.5) -> void:
	if speaker == "DR. CROSS" and copy_cross():
		speaker = "CROSS_COPY"
		text = Story.copy_line(text)
	if seconds <= 0.0:
		seconds = clampf(1.2 + text.length() * 0.055, 2.0, 5.0)
	var line := [speaker, text, seconds, radio, _clock, max_wait]
	if interrupt:
		_lines.clear()
		_line_serial += 1
		_line_busy = false
		Sfx.stop_voice()
		_lines.append(line)
	else:
		_lines.append(line)
	if not _line_busy:
		_play_lines()


func _play_lines() -> void:
	_line_busy = true
	var serial := _line_serial
	while not _lines.is_empty() and serial == _line_serial:
		var l: Array = _lines.pop_front()
		if _clock - l[4] > l[5]:
			continue  # stale: the moment has passed
		lines_said.append("%s: %s" % [l[0], l[1]])
		if l[3]:
			Sfx.movie("radio", -6.0)
		# Spoken lines hold the subtitle at least as long as the voice runs.
		var spoken := Sfx.voice(l[0], l[1], 2.0)
		var hold: float = maxf(l[2], spoken + 0.2)
		hud.show_line(Story.display_name(l[0]), l[1], hold)
		await get_tree().create_timer(hold + 0.25, false).timeout
	if serial == _line_serial:
		_line_busy = false


# --- Continues and the end card ---------------------------------------------

func _on_out_of_hearts(pid: int) -> void:
	players[pid].out = true
	players[pid].ducking = false
	hud.set_ducking(pid, false)
	guns[pid].enabled = false
	hud.set_out(pid, true)
	_retarget_enemies_from(pid)
	_check_all_out()


func _check_all_out() -> void:
	if _finished or _game_over or not _alive_players().is_empty():
		return
	_game_over = true
	runner.set_process(false)
	_set_enemies_active(false)
	hud.show_card("THEY GOT YOU", "Not yet - pull the trigger (or click) to get back up", 0.0)


func _on_any_fire(pid: int) -> void:
	if _entering_initials:
		return
	if _finished:
		skip_wait_once = true  # same players, straight back in
		if _arcade_running and _arcade_final:
			Save.end_arcade()
			get_tree().change_scene_to_file(TITLE_SCENE)
		elif not _arcade_running and has_node("/root/Save") and Story.after_night(night(), Save.story) != "":
			RadioScene.go(Story.after_night(night(), Save.story), next_reel if next_reel != "" else TITLE_SCENE)
		elif next_reel != "":
			get_tree().change_scene_to_file(next_reel)
		else:
			get_tree().reload_current_scene()
	elif pid < MAX_PLAYERS and players[pid].active and players[pid].out:
		_continue(pid)


func _continue(pid: int) -> void:
	var p := players[pid]
	p.out = false
	p.continues += 1
	if _arcade_running:
		score = maxi(0, score - Save.ARCADE_CONTINUE_COST)
		hud.set_score(score)
		hud.popup_score("GOT BACK UP  -%d" % Save.ARCADE_CONTINUE_COST, get_viewport().get_visible_rect().size * Vector2(0.5, 0.4), Color(1.0, 0.6, 0.5))
	p.hearts = max_hearts
	hud.set_hearts(pid, p.hearts, max_hearts)
	hud.set_out(pid, false)
	if _game_over:
		_game_over = false
		hud.hide_card()
		for e in get_tree().get_nodes_in_group("enemies"):
			(e as EnemyBase).reset_telegraph()
			_assign_target(e as EnemyBase, _pick_target())
		_set_enemies_active(true)
		runner.set_process(true)
	# Re-enable after this press so it doesn't also fire a shot.
	await get_tree().process_frame
	guns[pid].enabled = _gun_ok(pid)


func _set_enemies_active(value: bool) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as EnemyBase).active = value


## Which night this is (1-9), or 0 for test scenes.
func night() -> int:
	var save := get_node_or_null("/root/Save")
	return save.night_number(scene_file_path) if save and scene_file_path != "" else 0


## Is the voice on the radio the copy of Dr. Cross right now?
func copy_cross() -> bool:
	var save := get_node_or_null("/root/Save")
	match night():
		7:
			return true
		8:
			return not (_choice_kind == "cross" and _choice_result == "real")
		9:
			return save != null and save.story.get("cross", "") == "copy"
	return false


## Night 7, the Hall of Mirrors: June's hymn, somewhere in the glass.
func hum_glimpse() -> void:
	Sfx.play("hum_real", -12.0, "Effects", 0.0)
	say("GUS", "That's... that's June's hymn. She's in here somewhere!", 0.0, false, false, 6.0)


# --- The story choices: two Dr. Crosses (Night 8), two Junes (Night 9) -------

func choice_cross() -> void:
	story_choice("cross")


func choice_june() -> void:
	story_choice("june")


## Two of someone come toward the truck: the real one and the copy. Shoot
## the copy and the real one climbs in. Shoot the real one (after one
## warning on Easy) or shoot nobody, and the copy rides along. Resolves
## when both have reached the truck or been dealt with.
func story_choice(kind: String) -> void:
	if _choice_kind != "":
		return
	_choice_kind = kind
	_choice_result = ""
	_choice_done = false
	var save := get_node_or_null("/root/Save")
	_choice_retry = 1 if save and save.difficulty() == 0 else 0
	var fwd := -camera.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0, fwd.x)
	var floor_y := camera.global_position.y - 2.2
	var base := Vector3(camera.global_position.x, floor_y, camera.global_position.z)
	var copy_side := 1.0 if randi() % 2 == 0 else -1.0
	var outfit := 8 if kind == "cross" else 9
	_choice_real = _story_figure(kind + "_real", outfit, base + fwd * 18.0 - right * copy_side * 2.4, -copy_side, false)
	_choice_copy = _story_figure(kind + "_copy", outfit, base + fwd * 11.0 + right * copy_side * 2.4, copy_side, true)
	if kind == "cross":
		_choice_real.shout = Story.CROSS_REAL_SHOUT
		say("GUS", Story.CROSS_CHOICE_OPEN, 0.0, false, true, 4.0)
		say("GUS", Story.CROSS_CHOICE_HINT, 0.0, false, false, 6.0)
		get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
			if is_instance_valid(_choice_real) and _choice_real.in_danger():
				Sfx.bark("DR. CROSS", Story.CROSS_REAL_SHOUT, -2.0))
	else:
		_choice_real.shout = "Gus? Gus, is that you?"
		say("GUS", Story.JUNE_CHOICE_OPEN, 0.0, false, true, 4.0)
		say("GUS", Story.JUNE_CHOICE_HINT, 0.0, false, false, 6.0)
		get_tree().create_timer(3.2, false).timeout.connect(func() -> void:
			if is_instance_valid(_choice_real) and _choice_real.in_danger():
				Sfx.bark("JUNE", "Gus? Gus, is that you?", -2.0))
	while not _choice_done and is_inside_tree():
		_check_choice()
		await get_tree().process_frame


func _story_figure(role: String, outfit: int, pos: Vector3, side: float, copy: bool) -> Townsfolk:
	var t := Townsfolk.new()
	t.story_role = role
	t.impostor = copy
	t.outfit = outfit
	t.look_seed = 3 if copy else 1
	t.wave = CHOICE_WAVE
	t.target = camera
	t.side = side
	t.position = pos
	if role.begins_with("june"):
		t.hum = "hum_wrong" if copy else "hum_real"
	if not copy:
		t.run_speed = 2.2
	t.saved.connect(_on_choice_saved)
	t.shot.connect(_on_choice_shot)
	t.unmasked.connect(_on_choice_unmasked)
	t.lost.connect(func(_t: Townsfolk) -> void: pass)
	_enemy_root.add_child(t)
	return t


func _decide(result: String) -> void:
	if _choice_result != "":
		return
	_choice_result = result
	var save := get_node_or_null("/root/Save")
	if save:
		save.set_choice(_choice_kind, result)
	if result == "real":
		say("GUS", Story.CROSS_RIGHT if _choice_kind == "cross" else Story.JUNE_RIGHT, 0.0, false, true, 4.0)
	elif _choice_kind == "cross":
		say("GUS", Story.CROSS_WRONG, 0.0, false, true, 4.0)
		say("CROSS_COPY", Story.CROSS_COPY_AFTER, 0.0, false, false, 6.0)
	else:
		say("GUS", Story.JUNE_WRONG, 0.0, false, true, 4.0)


func _on_choice_unmasked(_t: Townsfolk, _pid: int) -> void:
	pods_spotted += 1
	_decide("real")


func _on_choice_shot(t: Townsfolk, _pid: int) -> void:
	if _choice_result != "":
		return
	if _choice_retry > 0:
		_choice_retry -= 1
		say("GUS", Story.RETRY_HINT, 0.0, false, true, 4.0)
		return
	# The wrong one: the real one falls behind and is gone.
	_decide("copy")
	t.state = Townsfolk.State.LOST
	var tw := t.create_tween()
	tw.tween_property(t, "position:y", t.position.y - 2.5, 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(t.queue_free)


func _on_choice_saved(t: Townsfolk) -> void:
	if t.impostor and _choice_result == "":
		_decide("copy")
	if not t.impostor and _choice_result == "" and not is_instance_valid(_choice_copy):
		_decide("real")


func _check_choice() -> void:
	var real_busy := is_instance_valid(_choice_real) and _choice_real.in_danger()
	var copy_busy := is_instance_valid(_choice_copy) and _choice_copy.in_danger()
	if _choice_result != "" and not real_busy and not copy_busy:
		_choice_done = true


func _arcade() -> bool:
	return has_node("/root/Save") and scene_file_path != "" and Save.arcade_on(scene_file_path)


## Ends the reel now (scripted endings call this).
func finish() -> void:
	_finish()


## Settings > Difficulty: more hearts and slower wind-ups on Easy, fewer
## and faster on Hard.
func _apply_difficulty() -> void:
	var save := get_node_or_null("/root/Save")
	if save == null:
		return
	match save.difficulty():
		0:
			max_hearts += 2
			telegraph_scale *= 1.25
		2:
			max_hearts = maxi(2, max_hearts - 2)
			telegraph_scale *= 0.8


## The first time a new kind of enemy shows up (this session), Gus or the
## Doc says what it is and how to beat it.
static var introduced := {}
func _introduce(enemy: EnemyBase) -> void:
	var line = enemy.get("intro")
	if not (line is Array) or line.size() < 2:
		return
	var key: String = enemy.get_script().resource_path
	if introduced.has(key):
		return
	introduced[key] = true
	say(line[0], line[1], 0.0, line[0] == "DR. CROSS" and _cross_on_radio, false, 16.0)


## Bosses get their own music; the night's music comes back when they fall.
func _boss_music(boss: EnemyBase) -> void:
	Sfx.play_music("boss", -7.0)
	boss.died.connect(func(_e: EnemyBase, _k: int, _w: bool) -> void:
		if not _finished:
			Sfx.play_music(music, -9.0))


func _finish() -> void:
	if _finished:
		return
	_finished = true
	for g in guns:
		g.enabled = false
	_waiting_wave = -1
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as EnemyBase).active = false
	var stats := get_stats()
	var save := get_node_or_null("/root/Save")
	if save and scene_file_path != "":
		save.record(scene_file_path, score, stats.stars)
		for face in story_faces:
			save.set_face(face, _faces_saved.get(face, false))
	var stars := "*".repeat(stats.stars) + "-".repeat(4 - stats.stars)
	var lines := "Score %d   ·   Got back up %d" % [score, stats.continues]
	if stats.players.size() > 1:
		var best: Dictionary = stats.players[0]
		for row in stats.players:
			lines += "\nP%d: %d%% accuracy · %d kills · %d bullseyes · %d%% in cover" % [row.player, roundi(row.accuracy * 100.0), row.kills, row.bullseyes, roundi(row.cover * 100.0)]
			if row.bullseyes > best.bullseyes or (row.bullseyes == best.bullseyes and row.accuracy > best.accuracy):
				best = row
		lines += "\nBEST SHOT: PLAYER %d" % best.player
	else:
		lines = "Score %d   ·   Accuracy %d%%   ·   Got back up %d" % [score, roundi(stats.accuracy * 100.0), stats.continues]
		lines += "\nTime in cover %d%%" % roundi(stats.cover * 100.0)
	if townsfolk_total > 0:
		lines += "\nTownsfolk saved %d of %d" % [townsfolk_saved, townsfolk_total]
		if stats.townsfolk_shot > 0:
			lines += "  ·  shot by mistake %d" % stats.townsfolk_shot
	if _impostors > 0:
		lines += "\nPods spotted in a crowd %d of %d" % [pods_spotted, _impostors]
	if has_node("/root/Save") and scene_file_path != "":
		lines += Replay.finish(self, stats)
	hud.hide_line()
	if _arcade_running:
		var res: Dictionary = Save.arcade_night_done(scene_file_path, score, stats.stars)
		_arcade_final = res.final
		var medal: String = res.medal if res.medal != "" else "NO MEDAL"
		if res.final:
			var m: Array = Save.arcade.medals
			var row := "  ".join(m.map(func(x: String) -> String: return x if x != "" else "-"))
			hud.show_card("ARCADE COMPLETE%s" % ("  -  NEW BEST!" if res.new_best else ""),
				"Final score %d   ·   Gold %d  ·  Silver %d  ·  Bronze %d\n%s\nBest run %d\nPull the trigger for the title" % [
					score, m.count("GOLD"), m.count("SILVER"), m.count("BRONZE"), row, int(Save.arcade_best.score)], 0.0)
			_maybe_high_score(0)
		else:
			hud.show_card("NIGHT SURVIVED  -  %s" % medal, lines + "\nArcade score %d   ·   Night %d of %d done\nPull the trigger for the next night  ·  Esc ends the run" % [score, Save.night_number(scene_file_path), Save.NIGHTS.size()], 0.0)
		reel_finished.emit(stats)
		PhoneHost.notify_all(SaucerProto.Ev.REEL_END)
		await get_tree().create_timer(0.8).timeout
		for g in guns:
			g.enabled = false
		return
	hud.show_card("NIGHT SURVIVED  %s" % stars, ("%s\n" % end_line if end_line != "" else "") + lines + ("\nPull the trigger for the next night  ·  Reload to play it again  ·  Esc for the menu" if next_reel != "" else "\nPull the trigger to play it again  ·  Esc for the menu"), 0.0)
	if has_node("/root/Save") and scene_file_path != "":
		_maybe_high_score(Save.night_number(scene_file_path))
	reel_finished.emit(stats)
	PhoneHost.notify_all(SaucerProto.Ev.REEL_END)
	await get_tree().create_timer(0.8).timeout
	for g in guns:
		g.enabled = false


## A score that makes the table: the initials box comes up over the card.
func _maybe_high_score(table: int) -> void:
	if not Replay.qualifies(table, score):
		return
	_entering_initials = true
	var box := InitialsEntry.new()
	box.title = "NEW HIGH SCORE  -  %s" % ("ARCADE" if table == 0 else "NIGHT %d" % table)
	box.score = score
	add_child(box)
	var initials: String = await box.done
	var place := Replay.add_score(table, initials, score)
	box.queue_free()
	await get_tree().process_frame  # the trigger that finished it doesn't also leave
	_entering_initials = false
	if place > 0:
		hud.popup_score("#%d ON THE BOARD - %s" % [place, initials], get_viewport().get_visible_rect().size * Vector2(0.5, 0.25), Color(1.0, 0.85, 0.3))


## June's keepsake, found: a bonus, a word from Gus.
func on_keepsake_found(k: Keepsake, by: int) -> void:
	score += 1000
	hud.set_score(score)
	if not camera.is_position_behind(k.global_position):
		hud.popup_score("FOUND! +1000", camera.unproject_position(k.global_position + Vector3(0, 1.2, 0)), Color(1.0, 0.85, 0.3))
	Sfx.play("bell", -4.0)
	say("GUS", "That's %s! She came this way... Hold on, June." % k.title.replace("June's", "her"), 0.0, false, false, 6.0)
	var n := (Save.extras.keepsakes as Array).size()
	hud.set_banner("JUNE'S KEEPSAKES  %d OF 9" % n)
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void: hud.set_banner(""))


## One to four stars from team accuracy and how many hearts were lost.
func _critic_stars(t: Dictionary, player_count: int) -> int:
	var acc := float(t.hits) / float(t.shots) if t.shots > 0 else 0.0
	var stars := 1
	if acc >= 0.5:
		stars += 1
	if acc >= 0.75:
		stars += 1
	# The fourth star wants nerve: no continues, barely hurt, and not hiding
	# behind the tailgate for most of the picture.
	if t.continues == 0 and t.hearts_lost <= maxi(1, player_count) and t.get("cover", 0.0) <= 0.3 and t.get("townsfolk_shot", 0) == 0:
		stars += 1
	return clampi(stars, 1, 4)
