extends Node
## The land around the rail (scenery/landscape.gd) on Night 1: flat where
## things stand, rolling further out, plants placed, and no tall plant in a
## sight line from the truck to a spawn point.
##   godot --headless res://tests/landscape_test.tscn

var _failures := 0


func _ready() -> void:
	var r = load("res://scenes/night_01.tscn").instantiate()
	r.wait_for_phone = false
	add_child(r)
	for i in 3:
		await get_tree().process_frame
	var l: Landscape = r.get_node("Landscape")
	_check(l.built, "the landscape builds (%d ms)" % l.build_ms)
	_check(not r.get_node("Ground").visible, "the old flat ground is hidden")
	var path: Path3D = r.get_node("Rail")
	var worst := 0.0
	var d := 0.0
	while d < path.curve.get_baked_length():
		var p := path.to_global(path.curve.sample_baked(d))
		worst = maxf(worst, absf(l.height_at(p.x, p.z)))
		d += 5.0
	_check(worst < 0.05, "the ground is flat along the rail (worst %.2f m)" % worst)
	var barn: Node3D = r.get_node("Barn")
	_check(absf(l.height_at(barn.global_position.x, barn.global_position.z)) < 0.05, "the ground is flat under the barn")
	var high := 0.0
	for x in range(-180, 181, 10):
		high = maxf(high, l.height_at(float(x), -200.0))
	_check(high > 2.0, "the land rolls away from the road (%.1f m hills)" % high)
	for k in ["corn_stalk", "cotton_plant", "pine_loblolly", "oak_moss", "pecan", "grass_tuft", "kudzu_figure", "fence_rail"]:
		_check(l.counts.get(k, 0) > 0, "%s planted (%d)" % [k, l.counts.get(k, 0)])
	_check(l.get_node_or_null("Treeline") != null and l.get_node_or_null("Hills") != null, "treeline and hills on the horizon")
	# Fair shots: nothing tall between the truck and a spawn point.
	var blocked := []
	for mmi in l.find_children("*", "MultiMeshInstance3D", false, false):
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		if mm.mesh.get_aabb().end.y < Landscape.TALL:
			continue
		for i in mm.instance_count:
			var o := mm.get_instance_transform(i).origin
			if l._in_lane(Vector2(o.x, o.z)):
				blocked.append(mmi.name)
				break
	_check(blocked.is_empty(), "no tall plant stands in a sight line %s" % str(blocked))
	r.queue_free()
	await get_tree().process_frame
	# Every other night: builds, flat along the rail, fair sight lines.
	for n in range(2, 10):
		var s = load("res://scenes/night_%02d.tscn" % n).instantiate()
		s.wait_for_phone = false
		add_child(s)
		for i in 3:
			await get_tree().process_frame
		var ln: Landscape = s.get_node_or_null("Landscape")
		_check(ln != null and ln.built, "night %d: the landscape builds" % n)
		if ln == null:
			continue
		var rp: Path3D = s.get_node("Rail")
		var w := 0.0
		var dd := 0.0
		while dd < rp.curve.get_baked_length():
			var q := rp.to_global(rp.curve.sample_baked(dd))
			w = maxf(w, absf(ln.height_at(q.x, q.z)))
			dd += 5.0
		var bad := []
		for mmi in ln.find_children("*", "MultiMeshInstance3D", false, false):
			var m: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
			if m.mesh.get_aabb().end.y < Landscape.TALL:
				continue
			for i in m.instance_count:
				var o := m.get_instance_transform(i).origin
				if ln._in_lane(Vector2(o.x, o.z)):
					bad.append(mmi.name)
					break
		_check(w < 0.05 and bad.is_empty(), "night %d: flat road (%.2f m), clear sight lines %s, %d plants" % [n, w, str(bad), ln.counts.values().reduce(func(a, b): return a + b, 0)])
		s.queue_free()
		await get_tree().process_frame
	print("DONE failures=%d" % _failures)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
