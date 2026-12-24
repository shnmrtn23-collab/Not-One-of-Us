class_name GasStation
extends Node3D
## A roadside filling station: office, canopy, and two pumps that blow up
## when shot. The front faces local +Z (the road side).

var pumps: Array[GasPump] = []


func _ready() -> void:
	var wall := SetKit.mat(Color(0.85, 0.84, 0.8))
	var dark := SetKit.mat(Color(0.18, 0.18, 0.2))
	var lit := SetKit.mat(Color(1, 0.96, 0.85), 3.0)
	SetKit.box(self, Vector3(9, 4.2, 6), Vector3(0, 2.1, -6), wall)
	SetKit.box(self, Vector3(9.4, 0.4, 6.4), Vector3(0, 4.4, -6), dark)
	SetKit.box(self, Vector3(3.0, 1.8, 0.1), Vector3(-2, 1.7, -2.96), lit)
	SetKit.box(self, Vector3(1.2, 2.4, 0.1), Vector3(2.2, 1.2, -2.96), dark)
	SetKit.label(self, "HOLLOW GAS & OIL", Vector3(0, 5.2, -3.0), 0.012, Color(1, 1, 0.92), 110, true)
	# Canopy on two posts over the pump island.
	SetKit.box(self, Vector3(8, 0.5, 5), Vector3(0, 5.0, 1.5), wall)
	SetKit.box(self, Vector3(8.2, 0.15, 5.2), Vector3(0, 4.7, 1.5), lit)
	for x in [-3.5, 3.5]:
		SetKit.box(self, Vector3(0.3, 4.8, 0.3), Vector3(x, 2.4, 1.5), dark)
	SetKit.box(self, Vector3(6.5, 0.25, 1.2), Vector3(0, 0.12, 1.5), dark)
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
	# Tall roadside sign.
	SetKit.box(self, Vector3(0.3, 7, 0.3), Vector3(6, 3.5, 3), dark)
	SetKit.box(self, Vector3(3, 1.6, 0.2), Vector3(6, 7.4, 3), lit)
	SetKit.label(self, "GAS", Vector3(6, 7.4, 3.12), 0.02, Color(0.08, 0.08, 0.08), 110)


func start_hint(seconds := 5.0) -> void:
	for p in pumps:
		if is_instance_valid(p) and not p._done:
			p.start_hint(seconds)
			return
