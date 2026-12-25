class_name PodPerson
extends EnemyBase
## Pod person: a duplicate grown from a seed pod, wearing a townsperson's
## face. It walks up calmly, arms at its sides, staring - the tell. When it
## turns (its attack wind-up) the eyes light, the face splits open like a
## seed husk, the arms come up and it shrieks. The head is the weak spot.
## Big ones (scaled up) are pod hulks: several bodies grown into one mass.

const HEAD_POS := Vector3(0, 1.72, 0)

var _head: Node3D
var _petals: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _eye_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _t := 0.0
var _screamed := false
var _hulk := false
## The townsperson this pod is wearing (a models/characters/ name, e.g. "mabel"):
## their face while it walks, the split pod head ("<look>_turned") once it turns.
## Set by the ReelDirector when an impostor turns; others pick one at random.
var look := ""
var _face: CharacterModel
var _pod: CharacterModel


func _build_body() -> void:
	_hulk = _base_scale.x > 1.4
	var seed_i := randi() % 4
	var skin := _mat(Color(0.7, 0.68, 0.64))
	var shirt := _mat([Color(0.85, 0.85, 0.82), Color(0.42, 0.42, 0.45), Color(0.62, 0.6, 0.55), Color(0.25, 0.25, 0.28)][seed_i])
	var pants := _mat([Color(0.3, 0.32, 0.4), Color(0.2, 0.2, 0.22), Color(0.45, 0.42, 0.38), Color(0.35, 0.35, 0.36)][seed_i])
	var husk := _mat(Color(0.55, 0.58, 0.48))
	_eye_mat = _mat(Color(0.15, 0.15, 0.15), true)
	_eye_mat.emission_energy_multiplier = 0.0
	_core_mat = _mat(Color(0.85, 1.0, 0.75), true)
	_core_mat.emission_energy_multiplier = 0.0

	if _hulk:
		_build_hulk(husk, shirt, skin)
	else:
		for x in [-0.13, 0.13]:
			var hip := Node3D.new()
			hip.position = Vector3(x, 0.88, 0)
			add_child(hip)
			_box_on(hip, Vector3(0.17, 0.88, 0.2), Vector3(0, -0.44, 0), pants)
			_legs.append(hip)
		_add_mesh(_box(Vector3(0.52, 0.66, 0.3)), shirt, Vector3(0, 1.22, 0))
		for x in [-0.33, 0.33]:
			var sh := Node3D.new()
			sh.position = Vector3(x, 1.5, 0)
			add_child(sh)
			_box_on(sh, Vector3(0.14, 0.62, 0.15), Vector3(0, -0.31, 0), shirt)
			_box_on(sh, Vector3(0.13, 0.13, 0.14), Vector3(0, -0.66, 0), skin)
			_arms.append(sh)
	# The head: a face over a seed husk that splits open into petals.
	_head = Node3D.new()
	_head.position = HEAD_POS * (1.0 if not _hulk else 1.0)
	add_child(_head)
	var core := SphereMesh.new()
	core.radius = 0.14
	core.height = 0.28
	_mesh_on(_head, core, Vector3(0, 0.02, -0.02), _core_mat)
	for i in 4:
		var p := Node3D.new()
		p.rotation.y = i * PI / 2.0
		_head.add_child(p)
		var face := _mat(Color(0.72, 0.7, 0.66)) if i == 0 else skin
		_box_on(p, Vector3(0.26, 0.36, 0.06), Vector3(0, 0.0, -0.15), face)
		_petals.append(p)
	var cap := SphereMesh.new()
	cap.radius = 0.17
	cap.height = 0.2
	cap.is_hemisphere = true
	_mesh_on(_head, cap, Vector3(0, 0.17, 0), skin)
	var eye := SphereMesh.new()
	eye.radius = 0.035
	eye.height = 0.07
	for x in [-0.07, 0.07]:
		_mesh_on(_petals[0], eye, Vector3(x, 0.05, -0.19), _eye_mat)

	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(0.7, 1.5, 0.5) if not _hulk else Vector3(1.6, 1.8, 1.2)
	_add_zone(body_shape, Vector3(0, 0.8, 0))
	var head_shape := SphereShape3D.new()
	head_shape.radius = 0.32
	_add_zone(head_shape, HEAD_POS, 2.0, true)
	_use_models()


## Several half-formed bodies fused into one shambling mass.
func _build_hulk(husk: StandardMaterial3D, shirt: StandardMaterial3D, skin: StandardMaterial3D) -> void:
	var blob := SphereMesh.new()
	blob.radius = 0.5
	blob.height = 1.0
	_add_mesh(blob, husk, Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.2))
	_add_mesh(blob, shirt, Vector3(0.35, 1.05, -0.1), Vector3(0.9, 0.9, 0.8))
	_add_mesh(blob, husk, Vector3(-0.4, 1.0, 0.15), Vector3(0.8, 0.9, 0.8))
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.3
	for p in [Vector3(-0.5, 1.45, -0.2), Vector3(0.55, 1.35, -0.25), Vector3(0.0, 0.6, -0.55)]:
		_add_mesh(head, skin, p)  # extra faces sunk in the mass
	for s in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(s * 0.75, 1.3, 0)
		add_child(sh)
		_box_on(sh, Vector3(0.22, 1.0, 0.22), Vector3(0, -0.5, 0), husk)
		_arms.append(sh)


func ring_offset() -> Vector3:
	return HEAD_POS


func aim_point() -> Vector3:
	return to_global(HEAD_POS)


func _process(delta: float) -> void:
	super._process(delta)
	if _dead or _head == null:
		return
	_t += delta
	var k := telegraph_progress()
	var turned := is_telegraphing() and k > 0.05
	if turned and not _screamed:
		_screamed = true
		_sfx("scream", -6.0 if not decoy else -14.0)
	elif not turned:
		_screamed = false
	# The tell: a calm, even walk and a fixed stare. The turn: the husk
	# splits, the eyes and core glow, arms rise.
	var open := clampf(k * 1.6, 0.0, 1.0) if turned else 0.0
	if _face and _pod:
		_face.visible = not turned
		_pod.visible = turned
	for i in _petals.size():
		_petals[i].rotation.x = -open * 1.1
	_eye_mat.emission_energy_multiplier = 0.3 + 3.0 * open
	_eye_mat.emission = Color(0.9, 1.0, 0.8)
	_core_mat.emission_energy_multiplier = 3.5 * open
	var walking := not turned and not stationary
	var swing := sin(_t * 5.0) * 0.35 if walking else 0.0
	if _legs.size() == 2:
		_legs[0].rotation.x = swing
		_legs[1].rotation.x = -swing
	for j in _arms.size():
		var s := 1.0 if j == 0 else -1.0
		_arms[j].rotation.x = lerpf(-swing * 0.4 * s, -1.4, open)
	_head.rotation.z = sin(_t * 1.3) * 0.04 * (1.0 - open)


## Wear a scanned townsperson instead of the box body, if one exists.
func _use_models() -> void:
	if _hulk or decoy:
		return
	if look == "":
		var pairs := Townsfolk.MODELS.values().filter(func(n: String) -> bool: return CharacterModel.exists(n) and CharacterModel.exists(n + "_turned"))
		if pairs.is_empty() or randf() < 0.5:
			return
		look = pairs[randi() % pairs.size()]
	if not (CharacterModel.exists(look) and CharacterModel.exists(look + "_turned")):
		return
	for mi in find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visible = false
	_face = CharacterModel.make(look, self)
	_pod = CharacterModel.make(look + "_turned", self)
	_pod.visible = false
	for m in [_face, _pod]:
		m.link("thigh.L", _legs[0], true)
		m.link("thigh.R", _legs[1], true)
		m.link("upperarm.L", _arms[0], true)
		m.link("upperarm.R", _arms[1], true)
		m.link("head", _head)


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _box_on(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	_mesh_on(parent, _box(size), pos, m)


func _mesh_on(parent: Node3D, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi
