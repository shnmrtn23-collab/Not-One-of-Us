class_name KitBuilding
extends Node3D
## A Cotton Hollow building put together from the kit: a row of 4 m
## modules, one or two floors, with a roof, side walls and optional porch.
## Origin: bottom centre of the street face; the building goes back 8 m
## (toward -z).
##
##   style "house"  - clapboard, door in the middle, windows, gable roof
##   style "store"  - brick storefront(s), upper windows, flat roof + parapet
##   style "brick"  - plain brick (warehouse, mill office), flat roof

@export_enum("house", "store", "brick") var style := "house"
@export_range(1, 6) var modules := 2
@export_range(1, 3) var floors := 1
@export var porch := false
## Words on the storefront sign band (store style).
@export var sign_text := ""
## Paint overrides by name, e.g. {"Siding": Color(0.7, 0.72, 0.7)}.
@export var colors := {}
## Light up the ground-floor windows (and some upstairs ones) from inside.
@export var lit := false

const W := 4.0
const H := 3.5
const DEPTH := 8.0


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children():
		c.queue_free()
	var width := modules * W
	for f in floors:
		var y := f * H
		for i in modules:
			var x := -width / 2.0 + W * (i + 0.5)
			Kit.place(_front_piece(f, i), self, Vector3(x, y, 0), 0.0, colors)
		# Side walls: two plain modules down each side.
		for side in [-1, 1]:
			for k in 2:
				var z := -W * (k + 0.5)
				Kit.place(_plain(), self, Vector3(side * width / 2.0, y, z), side * 90.0, colors)
	var top := floors * H
	for i in modules:
		var x := -width / 2.0 + W * (i + 0.5)
		Kit.place("roof_gable" if style == "house" else "roof_flat", self, Vector3(x, top, 0), 0.0, colors)
	if style == "house":
		Kit.place("roof_gable_end", self, Vector3(-width / 2.0, top, 0), 0.0, colors)
		Kit.place("roof_gable_end", self, Vector3(width / 2.0, top, 0), 0.0, colors)
		for side in [-1, 1]:
			Kit.place("corner_post", self, Vector3(side * (width / 2.0 + 0.0), 0, 0.0), 0.0, colors)
	if porch and style == "house":
		for i in modules:
			Kit.place("porch", self, Vector3(-width / 2.0 + W * (i + 0.5), 0, 0), 0.0, colors)
		Kit.place("steps", self, Vector3(-width / 2.0 + W * (modules / 2 + 0.5), 0, 2.4), 0.0, colors)
	if lit:
		_light_windows()
	# Solid to bullets, a little inside the walls (see Kit.block).
	Kit.block(self, Vector3(0, top / 2.0, -DEPTH / 2.0), Vector3(width - 0.8, top - 0.3, DEPTH - 1.0))
	if style == "brick" and sign_text != "":
		var l := Label3D.new()
		l.text = sign_text
		l.font_size = 96
		l.pixel_size = clampf(width * 0.7 / (maxf(1.0, sign_text.length()) * 96.0 * 0.62), 0.002, 0.012)
		l.modulate = Color(0.92, 0.9, 0.84)
		l.outline_size = 12
		l.outline_modulate = Color(0.1, 0.1, 0.1)
		l.position = Vector3(0, floors * H - 0.7, 0.08)
		add_child(l)
	if style == "store" and sign_text != "":
		for i in modules:
			var l := Label3D.new()
			l.text = sign_text if modules == 1 or i == 0 else ""
			if l.text == "":
				l.free()
				continue
			l.font_size = 96
			# Fit the words on the 3 m sign board.
			l.pixel_size = clampf(2.7 / (maxf(1.0, l.text.length()) * 96.0 * 0.62), 0.0015, 0.005)
			l.modulate = Color(0.08, 0.08, 0.08)
			l.outline_size = 0
			l.position = Vector3(-width / 2.0 + W * (i + 0.5), 3.02, 0.07)
			add_child(l)


## Swap the black glass for warm lit glass: every ground-floor front window,
## and about a third of the ones upstairs.
func _light_windows() -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.95, 0.88, 0.66)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.9, 0.68)
	glow.emission_energy_multiplier = 1.1
	var k := 0
	for c in get_children():
		var n := c as Node3D
		if n == null or not String(n.get_meta("kit_piece", "")).begins_with("wall_") or absf(n.rotation_degrees.y) > 1.0:
			continue
		k += 1
		if n.position.y > 0.5 and (hash(sign_text) + k) % 3 != 0:
			continue
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var base := m.mesh.surface_get_material(s)
				if base and base.resource_name == "K_Glass":
					m.set_surface_override_material(s, glow)


func _front_piece(f: int, i: int) -> String:
	match style:
		"house":
			var mid := modules / 2
			if f == 0 and i == mid:
				return "wall_siding_door"
			return "wall_siding_window"
		"store":
			return "wall_storefront" if f == 0 else "wall_brick_upper"
	return "wall_brick" if f == 0 and i % 2 == 0 else "wall_brick_upper"


func _plain() -> String:
	return "wall_siding" if style == "house" else "wall_brick"
