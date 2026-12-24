class_name OldCar
extends Node3D
## A '50s sedan, abandoned at an angle, doors open. With `cruiser` on it's a
## sheriff's car with a flashing roof light. Front faces local -Z.

@export var cruiser := false
@export var tone := 0.5

var _light: OmniLight3D
var _lamp: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	var body := SetKit.mat(Color(tone, tone, tone * 0.98) if not cruiser else Color(0.85, 0.85, 0.85))
	var dark := SetKit.mat(Color(0.1, 0.1, 0.11))
	var glass := SetKit.mat(Color(0.35, 0.38, 0.42))
	SetKit.box(self, Vector3(2.0, 0.8, 5.0), Vector3(0, 0.75, 0), body)
	SetKit.box(self, Vector3(1.8, 0.7, 2.4), Vector3(0, 1.45, 0.3), body)
	SetKit.box(self, Vector3(1.75, 0.55, 0.05), Vector3(0, 1.45, -0.92), glass)
	SetKit.box(self, Vector3(2.05, 0.2, 0.2), Vector3(0, 0.55, -2.55), dark)  # bumper
	for z in [-1.6, 1.6]:
		for x in [-0.95, 0.95]:
			SetKit.cyl(self, 0.38, 0.38, 0.25, Vector3(x, 0.38, z), dark, Vector3(0, 0, 90), 12)
	if cruiser:
		SetKit.box(self, Vector3(2.02, 0.35, 1.6), Vector3(0, 0.9, 0.3), dark)
		SetKit.label(self, "SHERIFF", Vector3(1.02, 0.9, 0.3), 0.006, Color(1, 1, 1), 96).rotation_degrees.y = 90
		_lamp = SetKit.mat(Color(1, 0.95, 0.9), 4.0)
		SetKit.box(self, Vector3(0.6, 0.25, 0.3), Vector3(0, 1.92, 0.3), _lamp)
		_light = OmniLight3D.new()
		_light.position = Vector3(0, 2.3, 0.3)
		_light.omni_range = 14.0
		add_child(_light)


func _process(delta: float) -> void:
	if not cruiser:
		return
	_t += delta
	var on := fmod(_t, 0.6) < 0.3
	_light.light_energy = 4.0 if on else 0.3
	_lamp.emission_energy_multiplier = 5.0 if on else 0.4
