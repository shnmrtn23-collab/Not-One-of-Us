class_name Windmill
extends Node3D
## A farm windmill on a lattice tower, blades turning in the night wind.

@export var height := 11.0
var _rotor: Node3D


func _ready() -> void:
	# Tower and wheel are kit pieces (art/blender/kit_farm.py), built 11 m tall.
	var tower := Kit.place("windmill_tower", self)
	tower.scale.y = height / 11.0
	_rotor = Node3D.new()
	_rotor.position = Vector3(0, height + 0.3, 0.6)
	add_child(_rotor)
	Kit.place("windmill_rotor", _rotor)


var _creak_t := 2.0
var _creak: AudioStreamPlayer3D


func _process(delta: float) -> void:
	_rotor.rotation.z += delta * 1.4
	# The old wheel creaks now and then as it turns.
	_creak_t -= delta
	if _creak_t <= 0.0:
		_creak_t = randf_range(3.5, 7.0)
		if _creak == null:
			_creak = AudioStreamPlayer3D.new()
			_creak.bus = "Ambience" if AudioServer.get_bus_index("Ambience") >= 0 else "Master"
			_creak.stream = Sfx.SOUNDS["creak"]
			_creak.unit_size = 10.0
			_creak.volume_db = -10.0
			_creak.position = _rotor.position
			add_child(_creak)
		_creak.pitch_scale = randf_range(0.7, 0.9)
		_creak.play()
