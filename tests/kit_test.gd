extends Node
## The Cotton Hollow kit: every piece loads, sits on the grid, and uses the
## paint names Godot recolours by. KitBuilding assembles without gaps.
##   godot --headless res://tests/kit_test.tscn

var _failures := 0
const PIECES := ["wall_siding", "wall_siding_window", "wall_siding_door", "wall_brick",
	"wall_brick_upper", "wall_storefront", "roof_gable", "roof_gable_end", "roof_flat",
	"corner_post", "porch", "steps", "fence_picket", "fence_rail", "telephone_pole",
	"street_lamp", "mailbox", "hydrant", "bench", "trash_can", "crate", "barrel",
	"cotton_bale", "hay_bale", "sign_board",
	"pine_loblolly", "pine_young", "oak_moss", "magnolia", "pecan", "dead_tree",
	"shrub", "hedge", "grass_tuft", "tall_grass", "cattail", "stump", "rock", "rock_big",
	"cotton_plant", "cotton_plant_lo", "corn_stalk", "kudzu_mound", "kudzu_figure", "kudzu_giant",
	"car_sedan", "car_cruiser", "truck_milk", "fuel_truck", "tractor_body", "tractor_wheel_big",
	"tractor_wheel_small", "gas_pump", "biplane_view", "biplane_prop", "johnboat_view",
	"barn_shell", "barn_door", "windmill_tower", "windmill_rotor", "silo", "water_tower",
	"diner_body", "cinema_body", "church_body", "gas_station_body", "depot_body", "boxcar",
	"hangar_body", "sheriff_station_body", "covered_bridge",
	"fair_booth_body", "fair_tent", "fair_gate_body", "big_top_roof", "ferris_gondola",
	"saucer_hull", "mothership_trim", "pickup_truck",
	"cypress", "billboard", "road_sign", "log", "dynamite_box", "boiler_body", "blast_door_frame",
	"blast_door_disc", "radio_mast", "radio_shack", "neon_board", "shooting_gallery_body",
	"coaster_station_body", "gallery_duck_cutout", "crater_rim", "meteor_shell", "bunk", "water_drum",
	"cocoon_body", "cocoon_torn", "cocoon_strand", "seed_pod_half"]


func _ready() -> void:
	var root := Node3D.new()
	add_child(root)
	var bad_names := []
	for p in PIECES:
		var n := Kit.place(p, root)
		if n == null:
			_check(false, "%s loads" % p)
			continue
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var nm := m.surface_get_material(s).resource_name
				if not (nm in Kit.KEYS or nm.begins_with("K_")):
					bad_names.append("%s:%s" % [p, nm])
		if p.begins_with("wall_"):
			var bb := _aabb(n)
			_check(absf(bb.position.x + 2.0) < 0.05 and absf(bb.end.x - 2.0) < 0.05, "%s is 4 m wide (%.2f..%.2f)" % [p, bb.position.x, bb.end.x])
			_check(absf(bb.position.y) < 0.05 and absf(bb.end.y - 3.5) < 0.12, "%s is one 3.5 m floor (%.2f..%.2f)" % [p, bb.position.y, bb.end.y])
			_check(bb.position.z > -0.8 and bb.position.z < -0.2, "%s goes back from the street face (z %.2f)" % [p, bb.position.z])
	_check(bad_names.is_empty(), "every material uses a kit paint name %s" % str(bad_names))

	# Recolouring swaps the named paint only.
	var w := Kit.place("wall_siding_window", root, Vector3.ZERO, 0.0, {"Siding": Color(0.1, 0.2, 0.3)})
	var found := false
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var o := m.get_surface_override_material(s) as BaseMaterial3D
			if o and o.resource_name == "Siding":
				found = found or o.albedo_color.is_equal_approx(Color(0.1, 0.2, 0.3))
			if o and o.resource_name.begins_with("K_"):
				_check(false, "K_ paints never change")
	_check(found, "a Siding override repaints the siding")

	# Buildings.
	for style in ["house", "store", "brick"]:
		var b := KitBuilding.new()
		b.style = style
		b.modules = 3
		b.floors = 2
		b.porch = true
		b.sign_text = "FEED & SEED"
		root.add_child(b)
		await get_tree().process_frame
		var bb := _aabb(b)
		_check(absf(bb.size.x - 12.0) < 1.2 and bb.position.z < -7.5, "%s: 3 modules wide, 8 m deep (%s)" % [style, str(bb.size)])
		_check(bb.end.y > 7.0, "%s: two floors and a roof (top %.1f)" % [style, bb.end.y])
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a := n.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
