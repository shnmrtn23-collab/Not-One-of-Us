class_name SwampTree
extends Node3D
## A cypress or an oak by the water: trunk, knees, a dark canopy, and
## (with `branch`) a long limb reaching out over the creek toward local -X.

@export var height := 9.0
@export var branch := 0.0  ## length of the limb over the water (0 = none)
@export var moss := true


func _ready() -> void:
	var bark := SetKit.mat(Color(0.22, 0.2, 0.18))
	var leaf := SetKit.mat(Color(0.16, 0.18, 0.15))
	var hang := SetKit.mat(Color(0.45, 0.47, 0.42))
	SetKit.cyl(self, 0.35, 0.8, height, Vector3(0, height / 2, 0), bark, Vector3.ZERO, 10)
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		SetKit.cyl(self, 0.06, 0.18, 0.9, Vector3(cos(a) * 1.4, 0.35, sin(a) * 1.4), bark, Vector3.ZERO, 6)
	var crown := SphereMesh.new()
	crown.radius = 3.0
	crown.height = 3.0
	SetKit.mesh(self, crown, Vector3(0, height, 0), leaf).scale = Vector3(1.0, 0.6, 1.0)
	SetKit.mesh(self, crown, Vector3(1.2, height - 1.0, 0.8), leaf).scale = Vector3(0.7, 0.5, 0.7)
	if branch > 0.0:
		var limb := SetKit.box(self, Vector3(branch, 0.35, 0.35), Vector3(-branch / 2, height * 0.75, 0), bark)
		limb.rotation.z = -0.08
		SetKit.mesh(self, crown, Vector3(-branch * 0.8, height * 0.8, 0), leaf).scale = Vector3(0.6, 0.35, 0.6)
	if moss:
		for i in 6:
			var x := randf_range(-2.0, 1.5) - (branch * 0.5 if branch > 0.0 and i % 2 == 0 else 0.0)
			SetKit.box(self, Vector3(0.15, randf_range(1.0, 2.2), 0.15), Vector3(x, height * 0.72 - 0.8, randf_range(-1.5, 1.5)), hang)
