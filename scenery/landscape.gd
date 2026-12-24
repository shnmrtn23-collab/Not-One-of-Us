class_name Landscape
extends Node3D
## The land around the rail: rolling ground, a dark treeline on the horizon,
## and plants from the kit (models/kit, built by art/blender/kit_plants.py).
##
## The ground stays dead flat along the rail and under every set piece, so
## nothing that was placed at y = 0 floats or sinks; it starts to roll
## `flat_radius` m out. Plants are drawn with one MultiMesh per zone, and
## anything tall stays out of the lines between the truck and every enemy
## spawn point and look target, so the scenery never eats a fair shot.
##
## Zones (`zones`, one Dictionary each):
##   piece    kit piece, or an Array of pieces to mix ("pine_loblolly")
##   band     [d_from, d_to, off_min, off_max, side]  along the rail;
##            side -1 left, 1 right, 0 both. d_to < 0 means the rail's end.
##   rect     Rect2(x, z, w, d) instead of band
##   rows     [row_spacing, plant_spacing, angle_deg]  plant in rows (crops)
##   line     [d_from, d_to, offset, side, spacing]  pieces end to end along
##            the rail, turned with it (fences, telephone poles)
##   keep     for lines: chance each piece is there (gaps in an old fence)
##   density  plants per 100 m^2 (default 1.0; rows ignore it)
##   count    exact number instead of density
##   clear    keep this far from the rail (default: 4 m short, 12 m tall)
##   scale    [min, max] (default [0.8, 1.25])
##   colors   kit paint overrides, e.g. {"Leaf": Color(...)}
##   seed     int
##   over     true: may stand inside set-piece footprints (cattails on a bank)

@export var rail_path: NodePath = ^"../Rail"
@export var hill_height := 9.0
@export var hill_frequency := 0.006
@export var flat_radius := 38.0
@export var flat_blend := 60.0
@export var margin := 210.0  ## ground reaches this far past the rail's ends
@export var cell := 5.0
@export var grass_color := Color(0.27, 0.28, 0.23)
@export var dirt_color := Color(0.36, 0.33, 0.28)
@export var road := true  ## a dirt road under the rail
@export var road_width := 4.0
@export var water_width := 0.0  ## > 0: the ground along the rail is creek water this wide each side
@export var water_color := Color(0.08, 0.09, 0.11)
@export var max_piece := 140.0  ## set pieces bigger than this don't get a flat, clear footprint
@export var treeline := true
## Take the treeline and hills colours from the night's fog, so a bright
## foggy dusk (Night 2) gets pale grey woods and a black night gets black.
@export var horizon_from_fog := true
@export var treeline_color := Color(0.045, 0.05, 0.06)
## Far hills sit LIGHTER than the treeline - moonlit haze - so the woods
## stand out against them the way they would on a real clear night.
@export var hills_color := Color(0.19, 0.2, 0.24)
@export var seed_value := 1
@export var keep_out: Array[Rect2] = []
## Night life (scenery/ambient_life.gd): "field", "creek", "woods", "town", "fair", "none".
@export var life := "field"  ## extra areas kept flat and plant-free (crop fields, creeks)
@export var zones: Array[Dictionary] = []

const TALL := 1.6  ## plants taller than this keep out of sight lines

var _rail := PackedVector2Array()
var _origin := Vector2.ZERO  # world (x, z) of grid cell (0, 0)
var _nx := 0
var _nz := 0
var _d_rail := PackedFloat32Array()
var _d_flat := PackedFloat32Array()
var _h := PackedFloat32Array()
var _rects: Array[Rect2] = []  # set pieces: flat and kept clear
var _lanes: Array = []  # [a: Vector2, b: Vector2, radius] sight lines
var _lane_grid := {}
var _noise := FastNoiseLite.new()
var _rail_len := 0.0
var built := false
var ambient: AmbientLife
var counts := {}  # piece -> instances placed (for tests)


func _ready() -> void:
	_build.call_deferred()


var build_ms := 0


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	var path := get_node_or_null(rail_path) as Path3D
	if path == null or path.curve == null:
		push_warning("Landscape: no rail")
		return
	_path = path
	_sample_rail(path)
	_collect_set_pieces()
	_rects.append_array(keep_out)
	_collect_lanes()
	_make_fields()
	_make_ground()
	if treeline:
		_make_treeline()
	var i := 0
	for z in zones:
		_scatter(z, i)
		i += 1
	if life != "none":
		ambient = AmbientLife.new()
		ambient.name = "AmbientLife"
		ambient.profile = life
		ambient.land = self
		ambient.rail = _rail
		add_child(ambient)
		ambient.build()
	var g := get_parent().get_node_or_null("Ground") as Node3D
	if g:
		g.visible = false
	built = true
	build_ms = Time.get_ticks_msec() - t0


# --- Rail and set pieces -----------------------------------------------------

func _sample_rail(path: Path3D) -> void:
	_rail_len = path.curve.get_baked_length()
	# A night with a shortcut (Night 5) keeps both roads flat and clear.
	var curves: Array[Curve3D] = [path.curve]
	var alt = get_parent().get("alt_curve")
	if alt is Curve3D:
		curves.append(alt)
	for c in curves:
		var d := 0.0
		while d <= c.get_baked_length():
			var p := path.to_global(c.sample_baked(d))
			_rail.append(Vector2(p.x, p.z))
			d += 3.0


var _path: Path3D


func _rail_frame(d: float) -> Array:
	var path := _path
	d = clampf(d, 0.0, _rail_len)
	var a := path.to_global(path.curve.sample_baked(maxf(d - 1.0, 0.0)))
	var b := path.to_global(path.curve.sample_baked(minf(d + 1.0, _rail_len)))
	var p := path.to_global(path.curve.sample_baked(d))
	var fwd := Vector2(b.x - a.x, b.z - a.z).normalized()
	return [Vector2(p.x, p.z), fwd, Vector2(-fwd.y, fwd.x)]


func _skip(n: Node) -> bool:
	return n == self or n.name in ["Rail", "Spawners", "LookTargets", "Timeline", "Ground", "Sky", "HUD", "Gun"] \
		or n is WorldEnvironment or n is Light3D


## Every set piece standing on the ground gets a flat, clear footprint.
func _collect_set_pieces() -> void:
	for c in get_parent().get_children():
		if not (c is Node3D) or _skip(c):
			continue
		var bb := AABB()
		var first := true
		for vi in c.find_children("*", "VisualInstance3D", true, false):
			if vi is MultiMeshInstance3D or vi is Label3D or not (vi as VisualInstance3D).visible:
				continue
			var a: AABB = (vi as VisualInstance3D).global_transform * (vi as VisualInstance3D).get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		if first or bb.position.y > 3.0 or bb.size.x > max_piece or bb.size.z > max_piece:
			continue
		_rects.append(Rect2(bb.position.x - 2.0, bb.position.z - 2.0, bb.size.x + 4.0, bb.size.z + 4.0))


## Sight lines: from the rail to every spawn point and look target.
func _collect_lanes() -> void:
	for group in ["Spawners", "LookTargets"]:
		var g := get_parent().get_node_or_null(group)
		if g == null:
			continue
		for m in g.get_children():
			if not (m is Node3D):
				continue
			var p := Vector2((m as Node3D).global_position.x, (m as Node3D).global_position.z)
			var best := _rail[0]
			for q in _rail:
				if q.distance_squared_to(p) < best.distance_squared_to(p):
					best = q
			_lanes.append([best, p, 3.5])
	for i in _lanes.size():
		var a: Vector2 = _lanes[i][0]
		var b: Vector2 = _lanes[i][1]
		var lo := Vector2i(floori(minf(a.x, b.x) / 20.0) - 1, floori(minf(a.y, b.y) / 20.0) - 1)
		var hi := Vector2i(floori(maxf(a.x, b.x) / 20.0) + 1, floori(maxf(a.y, b.y) / 20.0) + 1)
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				var k := Vector2i(x, y)
				if not _lane_grid.has(k):
					_lane_grid[k] = []
				_lane_grid[k].append(i)


func _in_lane(p: Vector2) -> bool:
	for i in _lane_grid.get(Vector2i(floori(p.x / 20.0), floori(p.y / 20.0)), []):
		var a: Vector2 = _lanes[i][0]
		var b: Vector2 = _lanes[i][1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if p.distance_to(a + ab * t) < _lanes[i][2]:
			return true
	return false


func _in_rect(p: Vector2) -> bool:
	for r in _rects:
		if r.has_point(p):
			return true
	return false


# --- Height field ------------------------------------------------------------

func _make_fields() -> void:
	var lo := _rail[0]
	var hi := _rail[0]
	for p in _rail:
		lo = lo.min(p)
		hi = hi.max(p)
	_origin = lo - Vector2(margin, margin)
	_nx = int(ceil((hi.x - lo.x + margin * 2.0) / cell)) + 1
	_nz = int(ceil((hi.y - lo.y + margin * 2.0) / cell)) + 1
	var n := _nx * _nz
	_d_rail.resize(n)
	_d_rail.fill(1e6)
	_d_flat.resize(n)
	_d_flat.fill(1e6)
	var reach := flat_radius + flat_blend
	var rc := int(ceil(reach / cell))
	for p in _rail:
		var ci := int((p.x - _origin.x) / cell)
		var cj := int((p.y - _origin.y) / cell)
		for j in range(maxi(cj - rc, 0), mini(cj + rc + 1, _nz)):
			var wz := _origin.y + j * cell
			for i in range(maxi(ci - rc, 0), mini(ci + rc + 1, _nx)):
				var k := j * _nx + i
				var dd := Vector2(_origin.x + i * cell, wz).distance_to(p)
				if dd < _d_rail[k]:
					_d_rail[k] = dd
	var blend := 25.0
	for r in _rects:
		var i0 := maxi(int((r.position.x - blend - _origin.x) / cell), 0)
		var i1 := mini(int((r.end.x + blend - _origin.x) / cell) + 1, _nx - 1)
		var j0 := maxi(int((r.position.y - blend - _origin.y) / cell), 0)
		var j1 := mini(int((r.end.y + blend - _origin.y) / cell) + 1, _nz - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var w := Vector2(_origin.x + i * cell, _origin.y + j * cell)
				var dx := maxf(maxf(r.position.x - w.x, w.x - r.end.x), 0.0)
				var dz := maxf(maxf(r.position.y - w.y, w.y - r.end.y), 0.0)
				var k := j * _nx + i
				_d_flat[k] = minf(_d_flat[k], sqrt(dx * dx + dz * dz))
	_noise.seed = seed_value
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = hill_frequency
	_noise.fractal_octaves = 3
	_h.resize(n)
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			var w := Vector2(_origin.x + i * cell, _origin.y + j * cell)
			var v := (_noise.get_noise_2d(w.x, w.y) * 0.5 + 0.5)
			var far := 1.0 + smoothstep(reach, reach + 120.0, _d_rail[k])
			var f := smoothstep(flat_radius, reach, _d_rail[k]) * smoothstep(2.0, blend, _d_flat[k])
			_h[k] = v * v * hill_height * far * f


## Ground height at world (x, z).
func height_at(x: float, z: float) -> float:
	return _sample(_h, x, z)


## Distance (m, approximate) from world (x, z) to the rail.
func rail_distance(x: float, z: float) -> float:
	return _sample(_d_rail, x, z)


func _sample(arr: PackedFloat32Array, x: float, z: float) -> float:
	if arr.is_empty():
		return 0.0
	var fx := clampf((x - _origin.x) / cell, 0.0, _nx - 1.001)
	var fz := clampf((z - _origin.y) / cell, 0.0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := lerpf(arr[j * _nx + i], arr[j * _nx + i + 1], tx)
	var b := lerpf(arr[(j + 1) * _nx + i], arr[(j + 1) * _nx + i + 1], tx)
	return lerpf(a, b, tz)


func _make_ground() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(_nx * _nz)
	normals.resize(_nx * _nz)
	colors.resize(_nx * _nz)
	var patch := FastNoiseLite.new()
	patch.seed = seed_value + 7
	patch.frequency = 0.03
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			var x := _origin.x + i * cell
			var z := _origin.y + j * cell
			verts[k] = Vector3(x, _h[k] - 0.02, z)
			var hl := _h[j * _nx + maxi(i - 1, 0)]
			var hr := _h[j * _nx + mini(i + 1, _nx - 1)]
			var hd := _h[maxi(j - 1, 0) * _nx + i]
			var hu := _h[mini(j + 1, _nz - 1) * _nx + i]
			normals[k] = Vector3(hl - hr, 2.0 * cell, hd - hu).normalized()
			var t := clampf(patch.get_noise_2d(x, z) * 0.8 + 0.25, 0.0, 1.0) * 0.45
			if road:
				t = maxf(t, 1.0 - smoothstep(road_width * 0.6, road_width * 1.4, _d_rail[k]))
			colors[k] = grass_color.lerp(dirt_color, t)
			if water_width > 0.0:
				colors[k] = colors[k].lerp(water_color, 1.0 - smoothstep(water_width - 1.0, water_width + 1.5, _d_rail[k]))
	for j in _nz - 1:
		for i in _nx - 1:
			var a := j * _nx + i
			idx.append_array([a, a + 1, a + _nx, a + 1, a + _nx + 1, a + _nx])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	add_child(mi)


# --- The horizon -------------------------------------------------------------

## Two rings around everything: a ragged pine treeline and, behind it,
## lower rolling hills a shade lighter. Unshaded and fog-free, so they stay a
## crisp silhouette against the sky - the most "deep woods at night" thing
## in a black-and-white frame.
func _make_treeline() -> void:
	var lo := _rail[0]
	var hi := _rail[0]
	for p in _rail:
		lo = lo.min(p)
		hi = hi.max(p)
	var c := (lo + hi) * 0.5
	var half := (hi - lo) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 3
	var tc := treeline_color
	var hc := hills_color
	var we := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if horizon_from_fog and we and we.environment and we.environment.fog_enabled:
		var fog := we.environment.fog_light_color
		tc = fog.darkened(0.5)
		hc = fog.lerp(Color.WHITE, 0.12) if fog.v < 0.3 else fog.darkened(0.08)
	add_child(_ring("Hills", c, half + Vector2(margin + 40.0, margin + 40.0), hc, 16.0, 32.0, 18.0, false, rng))
	add_child(_ring("Treeline", c, half + Vector2(margin * 0.72, margin * 0.72), tc, 13.0, 22.0, 3.2, true, rng))


func _ring(nm: String, c: Vector2, r: Vector2, col: Color, h0: float, h1: float, step: float, spiky: bool, rng: RandomNumberGenerator) -> MeshInstance3D:
	var per := TAU * sqrt((r.x * r.x + r.y * r.y) * 0.5)
	var n := int(per / step)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var roll := FastNoiseLite.new()
	roll.seed = rng.randi()
	roll.frequency = 0.9
	for i in n + 1:
		var a := TAU * i / n
		var p := c + Vector2(cos(a) * r.x, sin(a) * r.y)
		var h := lerpf(h0, h1, roll.get_noise_1d(float(i) / n * 8.0) * 0.5 + 0.5)
		if spiky:
			h *= rng.randf_range(0.7, 1.0) if i % 2 == 0 else rng.randf_range(0.45, 0.65)
		verts.append(Vector3(p.x, -4.0, p.y))
		verts.append(Vector3(p.x, h, p.y))
		# Haze: lighter at the ridge top, settling darker at the foot.
		cols.append(col.darkened(0.45) if not spiky else col)
		cols.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in verts.size():
		st.set_color(cols[i])
		st.add_vertex(verts[i])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- Plants --------------------------------------------------------------------

static var _meshes := {}


static func piece_mesh(piece: String) -> Array:
	## [Mesh, Transform3D, height] of a kit piece, cached.
	if not _meshes.has(piece):
		var ps := Kit.scene(piece)
		if ps == null:
			return []
		var inst := ps.instantiate()
		var mi := inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != inst:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var bb := xf * mi.mesh.get_aabb()
		_meshes[piece] = [mi.mesh, xf, bb.end.y]
		inst.free()
	return _meshes[piece]


func _scatter(z: Dictionary, zi: int) -> void:
	var pieces: Array = z["piece"] if z["piece"] is Array else [z["piece"]]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(z.get("seed", seed_value * 100 + zi))
	var sc: Array = z.get("scale", [0.8, 1.25])
	var per := {}
	for p in pieces:
		per[p] = []
	if z.has("line"):
		_line(z, pieces, per, rng)
	var pts := PackedVector2Array() if z.has("line") else _candidates(z, rng)
	for p in pts:
		var piece: String = pieces[rng.randi() % pieces.size()]
		var info := piece_mesh(piece)
		if info.is_empty():
			continue
		var tall: bool = info[2] > TALL
		var clear: float = z.get("clear", 12.0 if tall else 4.0)
		if rail_distance(p.x, p.y) < clear or (_in_rect(p) and not z.get("over", false)):
			continue
		if tall and _in_lane(p):
			continue
		var s := rng.randf_range(sc[0], sc[1])
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.1), s))
		per[piece].append(Transform3D(b, Vector3(p.x, height_at(p.x, p.y), p.y)))
	for piece in per:
		var list: Array = per[piece]
		if list.is_empty():
			continue
		var info := piece_mesh(piece)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = info[0]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i] * info[1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d" % [piece.to_pascal_case(), zi]
		mmi.multimesh = mm
		if info[2] < TALL:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cols: Dictionary = z.get("colors", {})
		if not cols.is_empty():
			var m: Mesh = info[0]
			for s in m.get_surface_count():
				var base := m.surface_get_material(s)
				if base and cols.has(base.resource_name):
					var mat := base.duplicate() as BaseMaterial3D
					mat.albedo_color = cols[base.resource_name]
					mmi.set_surface_override_material(s, mat)
		add_child(mmi)
		counts[piece] = counts.get(piece, 0) + list.size()


func _line(z: Dictionary, pieces: Array, per: Dictionary, rng: RandomNumberGenerator) -> void:
	var ln: Array = z["line"]
	var d1: float = _rail_len if float(ln[1]) < 0.0 else float(ln[1])
	var side: int = int(ln[3])
	var step: float = ln[4]
	var keep: float = z.get("keep", 1.0)
	var d: float = ln[0]
	while d <= d1:
		for sd in ([side] if side != 0 else [-1, 1]):
			var f := _rail_frame(d)
			var p: Vector2 = f[0] + f[2] * (float(ln[2]) * sd)
			if rng.randf() > keep or (_in_rect(p) and not z.get("over", false)) or rail_distance(p.x, p.y) < float(ln[2]) - 1.5:
				continue
			var piece: String = pieces[rng.randi() % pieces.size()]
			var fwd: Vector2 = f[1]
			var b := Basis(Vector3.UP, atan2(-fwd.y, fwd.x) + (PI if sd < 0 else 0.0))
			per[piece].append(Transform3D(b, Vector3(p.x, height_at(p.x, p.y), p.y)))
		d += step


## Candidate (x, z) points for a zone.
func _candidates(z: Dictionary, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var density: float = z.get("density", 1.0) / 100.0
	if z.has("rows"):
		var r: Rect2 = z["rect"]
		var rows: Array = z["rows"]
		var ang := deg_to_rad(float(rows[2]) if rows.size() > 2 else 0.0)
		var c := r.get_center()
		var ext := r.size.length() * 0.5
		var u := -ext
		while u <= ext:
			var v := -ext
			while v <= ext:
				var p := c + Vector2(u, v).rotated(ang) + Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15))
				if r.has_point(p):
					out.append(p)
				v += float(rows[1])
			u += float(rows[0])
		return out
	if z.has("rect"):
		var r: Rect2 = z["rect"]
		var n: int = z.get("count", int(r.get_area() * density))
		for i in n:
			out.append(r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y))
		return out
	var band: Array = z.get("band", [0.0, -1.0, 15.0, 60.0, 0])
	var d0: float = band[0]
	var d1: float = _rail_len if float(band[1]) < 0.0 else float(band[1])
	var o0: float = band[2]
	var o1: float = band[3]
	var side: int = int(band[4]) if band.size() > 4 else 0
	var area := (d1 - d0) * (o1 - o0) * (1.0 if side != 0 else 2.0)
	var n: int = z.get("count", int(area * density))
	for i in n:
		var f := _rail_frame(rng.randf_range(d0, d1))
		var sd := side if side != 0 else (1 if rng.randf() < 0.5 else -1)
		out.append(f[0] + f[2] * (rng.randf_range(o0, o1) * sd))
	return out
