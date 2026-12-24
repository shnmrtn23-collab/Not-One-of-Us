class_name CoasterTrack
extends Node3D
## Wooden coaster track laid along the reel's rail between two distances,
## a seat-height below the camera, with trestle supports to the ground.
## Place it at the world origin.

@export var from_d := 0.0
@export var to_d := 100.0
@export var seat_drop := 1.5


func _ready() -> void:
	var rail_path := get_parent().get_node_or_null("Rail") as Path3D
	if rail_path == null:
		return
	var curve := rail_path.curve
	var steel := SetKit.mat(Color(0.8, 0.8, 0.82))
	var wood := SetKit.wood(Color(0.55, 0.5, 0.45))
	var ties := MultiMesh.new()
	ties.transform_format = MultiMesh.TRANSFORM_3D
	var tie_mesh := BoxMesh.new()
	tie_mesh.size = Vector3(2.0, 0.12, 0.25)
	tie_mesh.material = wood
	ties.mesh = tie_mesh
	var rails := MultiMesh.new()
	rails.transform_format = MultiMesh.TRANSFORM_3D
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.14, 0.14, 1.25)
	rail_mesh.material = steel
	rails.mesh = rail_mesh
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.3, 1.0, 0.3)
	post_mesh.material = wood
	posts.mesh = post_mesh
	var step := 1.2
	var n := int((to_d - from_d) / step)
	var tie_xf: Array[Transform3D] = []
	var rail_xf: Array[Transform3D] = []
	var post_xf: Array[Transform3D] = []
	for i in n:
		var d := from_d + i * step
		var xf := curve.sample_baked_with_rotation(d, true)
		var o := xf.origin - xf.basis.y * seat_drop
		var b := xf.basis
		tie_xf.append(Transform3D(b, o))
		for s: float in [-0.75, 0.75]:
			rail_xf.append(Transform3D(b, o + b.x * s + b.y * 0.12))
		if i % 5 == 0 and o.y > 1.2:
			for s: float in [-0.9, 0.9]:
				var base: Vector3 = o + b.x * s
				var h: float = base.y
				post_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, h, 1)), Vector3(base.x, h / 2, base.z)))
	ties.instance_count = tie_xf.size()
	for i in tie_xf.size():
		ties.set_instance_transform(i, tie_xf[i])
	rails.instance_count = rail_xf.size()
	for i in rail_xf.size():
		rails.set_instance_transform(i, rail_xf[i])
	posts.instance_count = post_xf.size()
	for i in post_xf.size():
		posts.set_instance_transform(i, post_xf[i])
	for mm in [ties, rails, posts]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
