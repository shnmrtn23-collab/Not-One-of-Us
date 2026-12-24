extends MultiMeshInstance3D
## Gray-box cotton rows: a cheap MultiMesh of lumps on both sides of the road.
## Rows run along -Z. Keeps a clear lane of `lane_half_width` around x=lane_x.

@export var x_min := -40.0
@export var x_max := 40.0
@export var z_start := 10.0
@export var z_end := -150.0
@export var row_spacing := 2.2
@export var plant_spacing := 1.4
@export var lane_x := 3.0
@export var lane_half_width := 7.0
@export var plant_size := 0.7
@export var seed_value := 7
## Areas (x, z, width, depth) kept clear of plants, e.g. under buildings.
@export var clear_rects: Array[Rect2] = []
## Keep the cotton this far (m) from the rail, so the road follows the path.
@export var road_path: NodePath
@export var road_half_width := 5.5
## Plant a kit piece (e.g. "cotton_plant_lo") instead of grey-box lumps.
@export var kit_piece := ""


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var transforms: Array[Transform3D] = []
	_road = _road_points()
	var x := x_min
	while x <= x_max:
		if _road.is_empty() and absf(x - lane_x) <= lane_half_width:
			x += row_spacing
			continue
		var z := z_start
		while z >= z_end:
			if _cleared(x, z):
				z -= plant_spacing
				continue
			var s := plant_size * rng.randf_range(0.7, 1.25)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
			transforms.append(Transform3D(basis, Vector3(x + rng.randf_range(-0.2, 0.2), s * 0.5, z)))
			z -= plant_spacing
		x += row_spacing

	var mesh: Mesh
	var info := Landscape.piece_mesh(kit_piece) if kit_piece != "" else []
	if info.is_empty():
		mesh = BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.84, 0.78)
		(mesh as BoxMesh).material = mat
	else:
		# Kit plants stand on their base and are about a metre tall already.
		mesh = info[0]
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in transforms.size():
			var t := transforms[i]
			var k := 1.0 / plant_size
			transforms[i] = Transform3D(t.basis.scaled(Vector3(k, k, k)), Vector3(t.origin.x, 0.0, t.origin.z)) * info[1]

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	multimesh = mm


var _road: PackedVector2Array = []
var _grid: Dictionary = {}  # Vector2i cell -> PackedVector2Array of road points
const CELL := 8.0


func _cleared(x: float, z: float) -> bool:
	for r in clear_rects:
		if r.has_point(Vector2(x, z)):
			return true
	if not _road.is_empty():
		var p := Vector2(x, z)
		var r2 := road_half_width * road_half_width
		var c := Vector2i(floori(x / CELL), floori(z / CELL))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var bucket: PackedVector2Array = _grid.get(c + Vector2i(dx, dz), PackedVector2Array())
				for q in bucket:
					if p.distance_squared_to(q) < r2:
						return true
	return false


## The rail path sampled every 2 m, flattened to the ground (x, z).
func _road_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	var path := get_node_or_null(road_path) as Path3D
	if path == null or path.curve == null:
		return out
	var length := path.curve.get_baked_length()
	var d := 0.0
	while d <= length:
		var p := path.to_global(path.curve.sample_baked(d))
		out.append(Vector2(p.x, p.z))
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		var bucket: PackedVector2Array = _grid.get(c, PackedVector2Array())
		bucket.append(Vector2(p.x, p.z))
		_grid[c] = bucket
		d += 2.0
	return out
