class_name GasStation
extends Node3D
## A roadside filling station: office, canopy, and two pumps that blow up
## when shot. The front faces local +Z (the road side).

var pumps: Array[GasPump] = []


func _ready() -> void:
	Kit.place("gas_station_body", self)  # art/blender/kit_landmarks.py
	Kit.block(self, Vector3(0, 2.0, -6.2), Vector3(8.4, 3.8, 5.4))
	SetKit.label(self, "HOLLOW GAS & OIL", Vector3(0, 5.2, -3.0), 0.012, Color(1, 1, 0.92), 110, true)
	for x in [-1.8, 1.8]:
		var p := GasPump.new()
		p.position = Vector3(x, 0.25, 1.5)
		p.blast_radius = 8.0
		add_child(p)
		pumps.append(p)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 4.2, 2)
	l.light_energy = 3.0
	l.omni_range = 16.0
	add_child(l)
	SetKit.label(self, "GAS", Vector3(6, 7.4, 3.16), 0.02, Color(0.08, 0.08, 0.08), 110)


func start_hint(seconds := 5.0) -> void:
	for p in pumps:
		if is_instance_valid(p) and not p._done:
			p.start_hint(seconds)
			return
