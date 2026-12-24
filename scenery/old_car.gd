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
	# The car itself is a kit piece (art/blender/kit_vehicles.py).
	var paint := Color(tone, tone, tone * 0.98) if not cruiser else Color(0.85, 0.85, 0.85)
	Kit.place("car_cruiser" if cruiser else "car_sedan", self, Vector3.ZERO, 0.0, {"Paint": paint})
	Kit.block(self, Vector3(0, 0.75, 0), Vector3(1.8, 1.1, 4.6))  # pods duck behind cars
	if cruiser:
		SetKit.label(self, "SHERIFF", Vector3(1.04, 0.82, 0.3), 0.006, Color(1, 1, 1), 96).rotation_degrees.y = 90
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
