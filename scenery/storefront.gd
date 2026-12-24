class_name Storefront
extends Node3D
## A false-front Main Street shop. The front faces local +Z (the street).

@export var sign_text := "HARDWARE"
@export var size := Vector3(9, 6, 8)
@export var tone := 0.55
@export var awning := true
@export var lit_windows := true


func _ready() -> void:
	var wall := SetKit.mat(Color(tone, tone * 0.97, tone * 0.93))
	var trim := SetKit.mat(Color(tone * 0.5, tone * 0.5, tone * 0.5))
	var glass := SetKit.mat(Color(0.95, 0.9, 0.7), 1.2 if lit_windows else 0.0)
	if not lit_windows:
		glass.albedo_color = Color(0.12, 0.12, 0.14)
	SetKit.box(self, size, Vector3(0, size.y / 2, -size.z / 2), wall)
	# False front, taller than the building.
	SetKit.box(self, Vector3(size.x, 1.6, 0.3), Vector3(0, size.y + 0.8, 0.0), wall)
	SetKit.box(self, Vector3(size.x + 0.2, 0.25, 0.45), Vector3(0, size.y + 1.65, 0.0), trim)
	SetKit.box(self, Vector3(size.x * 0.8, 1.0, 0.1), Vector3(0, size.y + 0.75, 0.2), SetKit.mat(Color(0.92, 0.9, 0.84)))
	SetKit.label(self, sign_text, Vector3(0, size.y + 0.75, 0.27), 0.009, Color(0.08, 0.08, 0.08), 110)
	# Shop windows and a door.
	SetKit.box(self, Vector3(size.x * 0.32, 2.2, 0.1), Vector3(-size.x * 0.27, 1.6, 0.02), glass)
	SetKit.box(self, Vector3(size.x * 0.32, 2.2, 0.1), Vector3(size.x * 0.27, 1.6, 0.02), glass)
	SetKit.box(self, Vector3(1.2, 2.4, 0.1), Vector3(0, 1.2, 0.02), trim)
	# Upstairs windows.
	for x in [-size.x * 0.3, 0.0, size.x * 0.3]:
		SetKit.box(self, Vector3(1.0, 1.3, 0.1), Vector3(x, size.y - 1.6, 0.02), glass if (hash(sign_text) + int(x * 10.0)) % 2 == 0 else trim)
	if awning:
		SetKit.box(self, Vector3(size.x * 0.9, 0.12, 1.8), Vector3(0, 3.1, 0.9), trim, Vector3(-14, 0, 0))
	# Sidewalk.
	SetKit.box(self, Vector3(size.x, 0.18, 3.0), Vector3(0, 0.09, 1.5), SetKit.mat(Color(0.5, 0.5, 0.5)))
