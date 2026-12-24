extends PodPerson
## Dropper: a pod person hanging upside down from a branch, a rafter or a
## vent, wrapped in strands. When you come close it lets go and drops in
## front of you. You can shoot it while it hangs (worth extra).

@export var drop_range := 13.0
## Floor height it lands on (world y). NAN = 2.2 m below the camera (the
## floor you're riding on), which works on foot, in a truck, or in a boat.
@export var floor_y := NAN

var intro := ["GUS", "Look UP! They're hangin' from above!"]
var hanging := true
var _strand: MeshInstance3D


func _on_spawned() -> void:
	hanging = true
	_rising = false
	_hidden = false
	rotation.x = PI
	var s := BoxMesh.new()
	s.size = Vector3(0.05, 3.0, 0.05)
	_strand = MeshInstance3D.new()
	_strand.mesh = s
	_strand.material_override = _mat(Color(0.8, 0.82, 0.74))
	_strand.position = Vector3(0, -1.4, 0)  # upside down: "below" is up
	add_child(_strand)
	score_value = int(score_value * 1.5)


func _process(delta: float) -> void:
	if not hanging:
		super._process(delta)
		return
	if _dead or target == null or not active:
		return
	rotation.y += delta * 0.4  # slowly turning on its strand
	var rel := global_position - target.global_position
	rel.y = 0.0
	if rel.length() < drop_range and rel.dot(-target.global_basis.z) > 0.0:
		_drop()


func _drop() -> void:
	hanging = false
	_rising = true
	score_value = int(score_value / 1.5)
	if _strand:
		_strand.queue_free()
	_sfx("chitter", -4.0)
	var tw := create_tween().set_parallel(true)
	var land := floor_y if not is_nan(floor_y) else target.global_position.y - 2.2
	tw.tween_property(self, "global_position:y", land, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:x", 0.0, 0.5)
	tw.chain().tween_callback(func() -> void:
		_rising = false
		Fx.puff(get_parent(), global_position + Vector3(0, 0.3, 0), Color(Fx.DIRT, 0.6), 1.2, 0.5))
