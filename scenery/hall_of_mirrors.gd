class_name HallOfMirrors
extends Node3D
## The funhouse: a long dark shed the road runs straight through, lined with
## warped mirrors. Entrance at local z=0 facing +Z; runs along -Z.

@export var length := 54.0
@export var width := 11.0
@export var height := 6.5


func _ready() -> void:
	var wall := SetKit.wood(Color(0.3, 0.28, 0.3))
	var trim := SetKit.mat(Color(0.9, 0.88, 0.84))
	var bulb := SetKit.mat(Color(1, 0.95, 0.85), 4.0)
	var mirror := StandardMaterial3D.new()
	mirror.albedo_color = Color(0.8, 0.84, 0.9)
	mirror.metallic = 0.55
	mirror.roughness = 0.12
	mirror.emission_enabled = true
	mirror.emission = Color(0.55, 0.6, 0.7)
	mirror.emission_energy_multiplier = 0.35
	SetKit.box(self, Vector3(0.4, height, length), Vector3(-width / 2, height / 2, -length / 2), wall)
	SetKit.box(self, Vector3(0.4, height, length), Vector3(width / 2, height / 2, -length / 2), wall)
	SetKit.box(self, Vector3(width + 0.8, 0.4, length), Vector3(0, height, -length / 2), wall)
	# Facade with a grinning clown-mouth doorway.
	for x in [-1.0, 1.0]:
		SetKit.box(self, Vector3(width / 2 - 2.5, height + 3, 0.5), Vector3(x * (width / 4 + 1.25), (height + 3) / 2, 0), trim)
	SetKit.box(self, Vector3(width + 0.8, 3.0, 0.5), Vector3(0, height + 1.5, 0), trim)
	SetKit.label(self, "HALL OF MIRRORS", Vector3(0, height + 1.6, 0.3), 0.014, Color(0.06, 0.06, 0.06), 110)
	var dot := SphereMesh.new()
	dot.radius = 0.1
	dot.height = 0.2
	for i in 24:
		SetKit.mesh(self, dot, Vector3(-width / 2 + i * width / 23.0, height + 3.1, 0.3), bulb)
	# Mirror panels down both walls, tilted a little so they warp.
	var n := int(length / 3.0)
	for i in n:
		var z := -1.5 - i * 3.0
		for s in [-1.0, 1.0]:
			SetKit.box(self, Vector3(0.06, 4.2, 2.6), Vector3(s * (width / 2 - 0.3), 2.5, z), mirror, Vector3(0, s * (6.0 if i % 2 == 0 else -6.0), 0))
			SetKit.box(self, Vector3(0.1, 4.5, 0.12), Vector3(s * (width / 2 - 0.25), 2.5, z - 1.35), trim)
		if i % 3 == 0:
			var l := OmniLight3D.new()
			l.position = Vector3(0, height - 0.8, z)
			l.light_energy = 2.4
			l.omni_range = 11.0
			l.light_color = Color(0.85, 0.9, 1.0)
			add_child(l)
			SetKit.box(self, Vector3(0.4, 0.2, 0.4), Vector3(0, height - 0.5, z), bulb)
