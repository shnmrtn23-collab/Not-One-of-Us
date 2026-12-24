class_name SetKit
extends RefCounted
## Tiny helpers for building gray-box sets in code.


static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Brick that tiles in world space, for big walls built from boxes (the
## mill): the kit's brick texture, tinted `tint`, one course pattern per 2 m.
static func brick(tint := Color(1, 1, 1)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://models/kit/wall_brick_brick.png")
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	m.roughness = 0.9
	return m


## Poured concrete: a faint mottled grain in world space (bunker walls).
static func concrete(c := Color(0.5, 0.5, 0.48)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	var n := FastNoiseLite.new()
	n.frequency = 0.04
	n.fractal_octaves = 4
	tex.noise = n
	var ramp := Gradient.new()
	ramp.set_color(0, c.darkened(0.18))
	ramp.set_color(1, c.lightened(0.1))
	tex.color_ramp = ramp
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.15, 0.15, 0.15)
	m.roughness = 0.95
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(parent, b, pos, m, rot_deg)


static func cyl(parent: Node3D, top_r: float, bottom_r: float, h: float, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, sides := 24) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = sides
	return mesh(parent, c, pos, m, rot_deg)


static func mesh(parent: Node3D, me: Mesh, pos: Vector3, m: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func label(parent: Node3D, text: String, pos: Vector3, px := 0.01, color := Color(0.1, 0.1, 0.1), font := 96, glow := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font
	l.pixel_size = px
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	if glow:
		l.outline_size = 12
		l.outline_modulate = Color(color, 0.5)
		l.shaded = false
	parent.add_child(l)
	return l


## Crush every weevil within radius of a point (ground distance).
static func crush(tree: SceneTree, at: Vector3, radius: float, by_player: int) -> int:
	var kills := 0
	for n in tree.get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead() or e.is_hidden():
			continue
		var p := e.global_position
		if Vector2(p.x - at.x, p.z - at.z).length() <= radius:
			if e.receive_hit(999.0, by_player, false, e.aim_point()) and e.is_dead():
				kills += 1
	return kills
