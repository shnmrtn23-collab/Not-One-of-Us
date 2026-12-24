class_name WaterTower
extends Node3D
## The Cotton Hollow water tower. Three rusty braces hold it up; shoot all
## three and it topples along its local +X axis, crushing every weevil in
## its path and dumping a wall of water. Local +Z faces the road/camera.
## CALL start_hint() when the truck stops here so Dr. Cross points it out.

signal toppled(by_player: int, kills: int)

const LEG_H := 9.0
const TANK_R := 3.2
const TANK_H := 4.5

@export var crush_width := 4.0
@export var crush_length := 15.0
## The tank's impact also flattens everything this close to where it lands.
@export var splash_radius := 7.5

var braces_left := 3
var fallen := false

var _pivot: Node3D
var _brace_mats: Array[StandardMaterial3D] = []
var _t := 0.0


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	var steel := _mat(Color(0.55, 0.55, 0.58))
	var tank := _mat(Color(0.8, 0.8, 0.78))
	var dark := _mat(Color(0.25, 0.25, 0.27))

	# Four legs with cross bracing.
	for x in [-2.2, 2.2]:
		for z in [-2.2, 2.2]:
			var leg := _box(Vector3(0.35, LEG_H, 0.35), Vector3(x, LEG_H / 2, z), steel)
			leg.rotation_degrees = Vector3(-z * 1.2, 0, x * 1.2)
	for y in [3.0, 6.0]:
		_box(Vector3(4.6, 0.18, 0.18), Vector3(0, y, 2.2), dark)
		_box(Vector3(4.6, 0.18, 0.18), Vector3(0, y, -2.2), dark)
		_box(Vector3(0.18, 0.18, 4.6), Vector3(2.2, y, 0), dark)
		_box(Vector3(0.18, 0.18, 4.6), Vector3(-2.2, y, 0), dark)

	# Tank, roof cone and the town name.
	var cyl := CylinderMesh.new()
	cyl.top_radius = TANK_R
	cyl.bottom_radius = TANK_R
	cyl.height = TANK_H
	_mesh(cyl, tank, Vector3(0, LEG_H + TANK_H / 2, 0))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = TANK_R + 0.3
	cone.height = 1.6
	_mesh(cone, dark, Vector3(0, LEG_H + TANK_H + 0.8, 0))
	var label := Label3D.new()
	label.text = "COTTON\nHOLLOW"
	label.font_size = 140
	label.pixel_size = 0.008
	label.modulate = Color(0.15, 0.15, 0.15)
	label.outline_size = 0
	label.position = Vector3(0, LEG_H + TANK_H / 2, TANK_R + 0.05)
	_pivot.add_child(label)

	# The three shootable braces on the road side, glowing so they read.
	var spots := [Vector3(-2.2, 2.0, 2.45), Vector3(2.2, 2.0, 2.45), Vector3(0, 4.5, 2.45)]
	for i in spots.size():
		var brace := TowerBrace.new()
		brace.position = spots[i]
		brace.broken.connect(_on_brace_broken)
		_pivot.add_child(brace)
		_brace_mats.append(brace.glow_mat)


func _process(delta: float) -> void:
	if fallen:
		return
	_t += delta
	for m in _brace_mats:
		m.emission_energy_multiplier = 0.8 + 0.8 * (0.5 + 0.5 * sin(_t * 7.0))


## Dr. Cross points the braces out if nobody has started on them.
func start_hint(seconds := 5.0) -> void:
	var director := get_parent()
	await get_tree().create_timer(seconds, false).timeout
	if fallen or braces_left < 3 or director == null or not director.has_method("say") or director._finished:
		return
	director.say("DR. CROSS", "That water tower's on three rusty braces! Bring it down on them!", 3.0, true, true)


func _on_brace_broken(by_player: int) -> void:
	braces_left -= 1
	Fx.shake(self, 0.08, 0.15)
	var tw := _pivot.create_tween()
	tw.tween_property(_pivot, "rotation_degrees:z", -3.0 * (3 - braces_left), 0.25).set_trans(Tween.TRANS_ELASTIC)
	if braces_left <= 0:
		topple(by_player)


func topple(by_player := 0) -> void:
	if fallen:
		return
	fallen = true
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", -14.0, "SFX", 0.05)
	var director := get_parent()
	if director and director.has_method("say"):
		director.say("GUS", "TIMBERRR!", 1.6, false, true)
	var tw := _pivot.create_tween()
	tw.tween_property(_pivot, "rotation_degrees:z", -88.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	var kills := _crush(by_player)
	_splash()
	toppled.emit(by_player, kills)


func _crush(by_player: int) -> int:
	var kills := 0
	var impact := _impact_point()
	var a := global_position
	var b := global_position + global_basis.x.normalized() * crush_length
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead() or e.is_hidden():
			continue
		var p := e.global_position
		var closest := Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, Vector3(b.x, a.y, b.z))
		var flat_impact := Vector3(impact.x, p.y, impact.z)
		if closest.distance_to(Vector3(p.x, a.y, p.z)) <= crush_width or p.distance_to(flat_impact) <= splash_radius:
			if e.receive_hit(999.0, by_player, false, e.aim_point()) and e.is_dead():
				kills += 1
	return kills


func _impact_point() -> Vector3:
	return global_position + global_basis.x.normalized() * (LEG_H + TANK_H * 0.5) + Vector3(0, 0.8, 0)


func _splash() -> void:
	var impact := _impact_point()
	var world := get_parent()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", -2.0, "SFX", 0.05)
	Fx.shake(self, 0.55, 0.7)
	Fx.burst(world, impact, Fx.WATER, 60, 14.0, 0.25, 1.4, 75.0, Vector3.UP, -12.0)
	Fx.burst(world, impact, Fx.WOOD, 24, 9.0, 0.2, 1.2, 90.0)
	Fx.puff(world, impact, Color(Fx.WATER, 0.85), 5.0, 1.0)
	Fx.puff(world, impact + Vector3(0, 2.0, 0), Color(1, 1, 1, 0.6), 7.0, 1.5)
	Fx.puff(world, impact + Vector3(3, 0.5, 0), Color(Fx.WATER, 0.6), 4.0, 1.2)
	Fx.puff(world, impact + Vector3(-3, 0.5, 0), Color(Fx.WATER, 0.6), 4.0, 1.2)
	# A sheet of water spreading across the ground.
	var sheet := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.05
	sheet.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.78, 0.85, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.4
	mat.roughness = 0.1
	sheet.material_override = mat
	world.add_child(sheet)
	sheet.global_position = Vector3(impact.x, 0.05, impact.z)
	var tw := sheet.create_tween().set_parallel(true)
	tw.tween_property(sheet, "scale", Vector3(12, 1, 12), 1.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.25, 3.0)


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_pivot.add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, mat, pos)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m
