extends Node
## Who's a pod? The tells you can see: no shadow, the stare, the head snap,
## pod fluff, silence - and Gus teaches them.
##   godot --headless res://tests/pod_tells_test.tscn

var reel: ReelDirector
var _failures := 0


func _ready() -> void:
	ReelDirector.tells_taught = 0
	reel = load("res://scenes/night_05.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.5)
	reel.runner.stop()
	reel.runner.set_process(false)

	var real := _spawn(Vector3(-5, 0, -20), false)
	var pod := _spawn(Vector3(5, 0, -20), true)
	await _secs(0.2)

	_check(real.get_node_or_null("Shadow") != null, "a real townsperson has a shadow at their feet")
	_check(pod.get_node_or_null("Shadow") == null, "a pod has no shadow")
	var casts := false
	for mi in pod.find_children("*", "MeshInstance3D", true, false):
		casts = casts or (mi as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_check(not casts, "...and casts none from the lights either")
	var fluff := pod.get_node_or_null("Fluff") as CPUParticles3D
	_check(fluff != null and fluff.emitting, "pod fluff drifts off it")
	_check(real.get_node_or_null("Fluff") == null, "real folks shed nothing")

	# The stare vs. the glance back.
	var pod_locked := 0
	var real_locked := 0
	var snapped := false
	var called := false
	var pod_spoke := false
	var frames := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and is_instance_valid(pod) and is_instance_valid(real):
		frames += 1
		if _faces_camera(pod._head):
			pod_locked += 1
		if _faces_camera(real._head):
			real_locked += 1
		snapped = snapped or absf(pod._head.rotation.z) > 0.5
		called = called or real._label.text == "WAIT FOR ME!"
		pod_spoke = pod_spoke or pod._label.visible
		await get_tree().process_frame
	_check(frames > 10 and pod_locked > frames * 0.8, "the pod's head stays locked on you (%d of %d frames)" % [pod_locked, frames])
	_check(real_locked < frames * 0.6, "a real one glances around in a panic (%d of %d frames on you)" % [real_locked, frames])
	_check(snapped, "now and then the pod's head snaps to a wrong angle")
	_check(called, "real folks holler WAIT FOR ME!")
	_check(not pod_spoke, "a pod never makes a sound")
	var said := " ".join(reel.lines_said)
	_check(said.contains("ain't folks"), "Gus explains the first tell")

	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _faces_camera(head: Node3D) -> bool:
	var to := (reel.camera.global_position - head.global_position).normalized()
	return (-head.global_basis.z).normalized().dot(to) > 0.85


func _spawn(offset: Vector3, impostor: bool) -> Townsfolk:
	var sp := EnemySpawner.new()
	sp.wave = 50
	sp.townsfolk = true
	sp.impostor = impostor
	add_child(sp)
	sp.global_position = reel.camera.global_position + offset - Vector3(0, reel.camera.global_position.y, 0)
	reel._spawn_townsfolk(sp)
	var folk := get_tree().get_nodes_in_group("townsfolk")
	return folk[folk.size() - 1]


func _secs(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
