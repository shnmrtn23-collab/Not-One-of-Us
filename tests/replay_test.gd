extends Node
## Replay extras (core/replay.gd): shuffled pods, June's keepsakes, challenges,
## modifiers, routes and high scores.   godot --headless res://tests/replay_test.tscn

var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.reset_progress()

	# --- Who's a pod changes, how many doesn't. ---
	var r = load("res://scenes/night_05.tscn").instantiate()
	r.wait_for_phone = false
	add_child(r)
	await _frames(3)
	var count := func() -> Dictionary:
		var c := {}
		for s in get_tree().get_nodes_in_group("spawners"):
			if r.is_ancestor_of(s) and s.impostor:
				c[s.wave] = c.get(s.wave, 0) + 1
		return c
	var before: Dictionary = count.call()
	var moved := 0
	for seed in 6:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed + 11
		Replay.force_shuffle = true
		moved += Replay.shuffle_pods(r, rng)
	Replay.force_shuffle = false
	_check(count.call() == before, "same number of pods in each wave after shuffling (%s)" % str(before))
	_check(moved > 0, "different townsfolk turn out to be pods from run to run (%d swaps over 6 runs)" % moved)
	r.queue_free()
	await _frames(2)

	# --- A keepsake on every night, in plain sight from the road. ---
	for n in range(1, 10):
		var night = load("res://scenes/night_%02d.tscn" % n).instantiate()
		night.wait_for_phone = false
		add_child(night)
		await _frames(3)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var k: Keepsake = night.keepsake
		if k == null:
			_check(false, "night %d has a keepsake" % n)
			night.queue_free()
			await _frames(2)
			continue
		var path: Path3D = night.get_node("Rail")
		var dist: float = Replay.KEEPSAKES[n][0]
		var eye: Vector3 = path.global_transform * path.curve.sample_baked(maxf(0.0, dist - 18.0))
		var target := k.global_position + Vector3(0, 1.05, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, target)
		q.collision_mask = Kit.BLOCK_LAYER
		var hit: Dictionary = night.get_world_3d().direct_space_state.intersect_ray(q)
		var near := (path.global_transform * path.curve.sample_baked(dist)).distance_to(target)
		_check(hit.is_empty() and near < 12.0, "night %d: %s sits %.1f m from the road, nothing in the way%s" % [n, k.title, near, "" if hit.is_empty() else " (blocked by %s)" % hit.collider.get_parent().name])
		if n == 2:
			var s0: int = night.score
			k.receive_hit(1, 0, false, Vector3.ZERO)
			await _frames(1)
			_check((Save.extras.keepsakes as Array).has(2) and night.score == s0 + 1000, "shooting it picks it up: saved, +1000")
		night.queue_free()
		await _frames(2)
	var again = load("res://scenes/night_02.tscn").instantiate()
	again.wait_for_phone = false
	add_child(again)
	await _frames(2)
	_check(again.keepsake == null, "a keepsake you've found isn't put out again")
	again.queue_free()
	await _frames(2)

	# --- Challenges and routes. ---
	var stats := {"continues": 0, "accuracy": 0.8, "hearts_lost": 2, "impostors": 3, "pods_spotted": 3, "townsfolk_total": 4,
		"townsfolk_saved": 4, "cover": 0.05, "townsfolk_shot": 0, "players": [{"bullseyes": 12}], "took_shortcut": true}
	for n in range(1, 10):
		var c := Replay.challenge(n)
		_check(c[0] != "" and (c[2] as Callable).call(stats) == (n != 3), "night %d challenge '%s' checks its stat" % [n, c[0]])
	var fake := ReelDirector.new()
	fake.scene_file_path = "res://scenes/night_05.tscn"
	var lines := Replay.finish(fake, stats)
	_check((Save.extras.ribbons as Array).has(5) and lines.contains("NOBODY LEFT BEHIND  -  DONE!"), "beating a challenge earns its ribbon")
	_check((Save.extras.routes[5] as Array) == ["short"] and lines.contains("Routes driven 1 of 2"), "Night 5 remembers the route you drove")
	fake.free()

	# --- Modifiers unlock and change the night. ---
	_check(not Replay.mod_unlocked("technicolor"), "modifiers start locked")
	Save.best[9] = {"score": 1, "stars": 1}
	Save.extras.ribbons = [1, 2, 3, 4, 5]
	Save.best[1] = {"score": 1, "stars": 4}; Save.best[2] = {"score": 1, "stars": 4}; Save.best[3] = {"score": 1, "stars": 4}
	Save.extras.keepsakes = [1, 2, 3, 4, 5]
	for id in Replay.MOD_ORDER:
		_check(Replay.mod_unlocked(id), "%s unlocks (%s)" % [Replay.MODS[id][0], Replay.MODS[id][2]])
		Replay.toggle_mod(id)
	var m = load("res://scenes/night_01.tscn").instantiate()
	m.wait_for_phone = false
	add_child(m)
	await _frames(3)
	_check(m.film.get_amount() < 0.01, "TECHNICOLOR: the picture is in color")
	_check(m.max_hearts == 1 and m.players[0].hearts == 1 and m.score_mult == 2.0, "ONE HEART: one heart, double points")
	_check((m.get_node("WorldEnvironment") as WorldEnvironment).environment.fog_density >= 0.035, "PEA-SOUP FOG: thick fog")
	_check(Townsfolk.paranoia, "PARANOIA: pods hide their tells")
	var folk := Townsfolk.new()
	folk.impostor = true
	m.add_child(folk)
	await _frames(1)
	_check(folk.get_node_or_null("Shadow") != null and folk.get_node_or_null("Fluff") == null, "a paranoid pod throws a shadow and sheds no fluff")
	m.queue_free()
	await _frames(2)
	for id in Replay.MOD_ORDER:
		Replay.toggle_mod(id)
	Townsfolk.paranoia = false

	# --- High scores. ---
	Replay.force_scores = true
	for sc in [500, 900, 300, 700, 100]:
		Replay.add_score(3, "AAA", sc)
	_check(Replay.table(3).map(func(e: Dictionary) -> int: return int(e.s)) == [900, 700, 500, 300, 100], "the table keeps the top five, best first")
	_check(Replay.qualifies(3, 400) and not Replay.qualifies(3, 50), "a score beats the board or it doesn't")
	_check(Replay.add_score(3, "GUS", 800) == 2 and Replay.table(3).size() == 5, "a new score takes its place and bumps the last")
	var box := InitialsEntry.new()
	box.score = 1234
	add_child(box)
	await _frames(2)
	var got := [""]
	box.done.connect(func(i: String) -> void: got[0] = i)
	box.activate_at(box._ups[0].get_global_rect().get_center())
	box.activate_at(box._ups[0].get_global_rect().get_center())
	for code in [KEY_RIGHT, KEY_J, KEY_U]:
		await _key(code)
	_check(box.initials() == "CJU", "aim at the arrows, or type: %s" % box.initials())
	box.activate_at(box._done_label.get_global_rect().get_center())
	_check(got[0] == "CJU", "DONE hands back the initials")
	box.queue_free()

	# --- It all survives a save and load. ---
	Save.persist = true
	Save.save_file()
	var ks: Array = Save.extras.keepsakes.duplicate()
	Save.extras = Save._fresh_extras()
	Save.load_file()
	_check(Save.extras.keepsakes == ks and Replay.table(3).size() == 5, "keepsakes and scores are saved")
	Save.persist = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	Replay.force_scores = false
	Save.reset_progress()
	print("DONE failures=%d" % _failures)
	get_tree().quit()


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
