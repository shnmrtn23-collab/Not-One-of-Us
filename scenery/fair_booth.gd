class_name FairBooth
extends Node3D
## A midway stall: counter, striped awning, sign and bulbs. Front faces +Z.

@export var sign_text := "CORN DOGS"
@export var width := 6.0
@export var stripe_dark := 0.25


func _ready() -> void:
	var wood := SetKit.mat(Color(0.6, 0.56, 0.5))
	var dark := SetKit.mat(Color(stripe_dark, stripe_dark, stripe_dark))
	var light := SetKit.mat(Color(0.92, 0.9, 0.86))
	var bulb := SetKit.mat(Color(1, 0.95, 0.8), 4.0)
	SetKit.box(self, Vector3(width, 3.2, 3.5), Vector3(0, 1.6, -1.75), wood)
	SetKit.box(self, Vector3(width - 0.6, 1.6, 0.1), Vector3(0, 2.0, 0.02), SetKit.mat(Color(0.95, 0.88, 0.65), 1.2))
	SetKit.box(self, Vector3(width, 1.1, 0.6), Vector3(0, 0.55, 0.3), wood)
	var n := int(width / 0.75)
	for i in n:
		SetKit.box(self, Vector3(width / n, 0.08, 1.6), Vector3(-width / 2 + (i + 0.5) * width / n, 3.25, 0.7), dark if i % 2 == 0 else light, Vector3(-18, 0, 0))
	SetKit.box(self, Vector3(width * 0.85, 0.9, 0.12), Vector3(0, 4.1, -0.05), light)
	SetKit.label(self, sign_text, Vector3(0, 4.1, 0.03), 0.009, Color(0.08, 0.08, 0.08), 100)
	var dot := SphereMesh.new()
	dot.radius = 0.07
	dot.height = 0.14
	for i in int(width / 0.5) + 1:
		SetKit.mesh(self, dot, Vector3(-width / 2 + i * 0.5, 4.6, 0.0), bulb)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.6, 1.6)
	l.light_color = Color(1, 0.9, 0.7)
	l.light_energy = 1.6
	l.omni_range = 7.0
	add_child(l)
