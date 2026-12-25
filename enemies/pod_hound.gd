class_name PodHound
extends EnemyBase
## Pod hound: what grows when a seed lands on a dog. Low, fast, and it
## circles out to the edges of the screen before it lunges - so you have to
## swing your aim away from the middle. The split head is the weak spot.

const HEAD_POS := Vector3(0, 0.75, -0.75)

var intro := ["GUS", "That ain't old Blue no more! Watch the edges - them dogs circle!"]
var _legs: Array[Node3D] = []
var _jaw: Node3D
var _eye_mat: StandardMaterial3D
var _t := 0.0
var _home_lane := 0.0


func _build_body() -> void:
	var fur := _mat(Color(0.42, 0.4, 0.37))
	var husk := _mat(Color(0.58, 0.6, 0.5))
	var core := _mat(Color(0.9, 1.0, 0.8), true)
	_eye_mat = _mat(Color(0.9, 1.0, 0.85), true)
	_eye_mat.emission_energy_multiplier = 0.5
	var body := BoxMesh.new()
	body.size = Vector3(0.42, 0.42, 1.0)
	_add_mesh(body, fur, Vector3(0, 0.62, 0))
	var head := Node3D.new()
	head.position = HEAD_POS
	add_child(head)
	var skull := BoxMesh.new()
	skull.size = Vector3(0.32, 0.26, 0.34)
	var mi := MeshInstance3D.new()
	mi.mesh = skull
	mi.material_override = husk
	head.add_child(mi)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.1, -0.05)
	head.add_child(_jaw)
	var jaw := BoxMesh.new()
	jaw.size = Vector3(0.28, 0.08, 0.32)
	var jm := MeshInstance3D.new()
	jm.mesh = jaw
	jm.material_override = husk
	jm.position = Vector3(0, 0, -0.1)
	_jaw.add_child(jm)
	var c := SphereMesh.new()
	c.radius = 0.09
	c.height = 0.18
	var cm := MeshInstance3D.new()
	cm.mesh = c
	cm.material_override = core
	cm.position = Vector3(0, -0.04, -0.12)
	head.add_child(cm)
	var e := SphereMesh.new()
	e.radius = 0.035
	e.height = 0.07
	for x in [-0.09, 0.09]:
		var em := MeshInstance3D.new()
		em.mesh = e
		em.material_override = _eye_mat
		em.position = Vector3(x, 0.06, -0.17)
		head.add_child(em)
	for p in [Vector3(-0.16, 0.45, -0.38), Vector3(0.16, 0.45, -0.38), Vector3(-0.16, 0.45, 0.38), Vector3(0.16, 0.45, 0.38)]:
		var hip := Node3D.new()
		hip.position = p
		add_child(hip)
		var leg := BoxMesh.new()
		leg.size = Vector3(0.1, 0.45, 0.1)
		var lm := MeshInstance3D.new()
		lm.mesh = leg
		lm.material_override = fur
		lm.position = Vector3(0, -0.22, 0)
		hip.add_child(lm)
		_legs.append(hip)
	_add_mesh(body, fur, Vector3(0, 0.75, 0.6), Vector3(0.2, 0.2, 0.4), Vector3(40, 0, 0))  # tail
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.5, 0.6, 1.1)
	_add_zone(bs, Vector3(0, 0.6, 0))
	var hs := SphereShape3D.new()
	hs.radius = 0.28
	_add_zone(hs, HEAD_POS, 3.0, true)
	_use_model()


## The scanned hound (models/characters/pod_hound.glb), driven by the same
## leg and jaw pivots the box dog swings.
func _use_model() -> void:
	if decoy or not CharacterModel.exists("pod_hound"):
		return
	for mi in find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visible = false
	var m := CharacterModel.make("pod_hound", self)
	if m == null:
		return
	for i in _legs.size():
		m.link("leg.%s" % ["FL", "FR", "BL", "BR"][i], _legs[i], true)
	m.link("jaw", _jaw)


func ring_offset() -> Vector3:
	return HEAD_POS


func aim_point() -> Vector3:
	return to_global(HEAD_POS)


func _on_spawned() -> void:
	super._on_spawned()
	_home_lane = _lane
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	# Circle wide: the lane swings out toward the edges of the screen.
	if not is_telegraphing():
		_lane = clampf(_home_lane + sin(_t * 1.3) * lane_spread, -lane_spread * 1.4, lane_spread * 1.4)
	super._process(delta)
	if _dead:
		return
	var k := telegraph_progress()
	var run := not is_telegraphing()
	var s := sin(_t * 16.0) * (0.7 if run else 0.0)
	for i in _legs.size():
		_legs[i].rotation.x = s * (1.0 if i % 2 == 0 else -1.0) * (1.0 if i < 2 else -1.0)
	_jaw.rotation.x = 0.7 * k
	_eye_mat.emission_energy_multiplier = 0.5 + 4.0 * k


func _after_attack() -> void:
	var tw := create_tween()
	var fwd := -global_basis.z
	tw.tween_property(self, "global_position", global_position + fwd * 1.5 + Vector3.UP * 0.6, 0.12)
	tw.tween_property(self, "global_position", global_position, 0.25)
	_sfx("chitter", -4.0)
