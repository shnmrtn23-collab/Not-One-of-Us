class_name Church
extends Node3D
## The white clapboard church on the town square, with a bell in the
## steeple. Front faces local +Z.

var _bell: Node3D


func _ready() -> void:
	var white := SetKit.mat(Color(0.88, 0.87, 0.84))
	var roof := SetKit.mat(Color(0.25, 0.25, 0.27))
	var glass := SetKit.mat(Color(1, 0.92, 0.7), 1.4)
	SetKit.box(self, Vector3(12, 7, 18), Vector3(0, 3.5, -9), white)
	SetKit.box(self, Vector3(9, 0.4, 19), Vector3(-3.2, 8.2, -9), roof, Vector3(0, 0, 40))
	SetKit.box(self, Vector3(9, 0.4, 19), Vector3(3.2, 8.2, -9), roof, Vector3(0, 0, -40))
	# Steeple over the door.
	SetKit.box(self, Vector3(4, 8, 4), Vector3(0, 10, -1.5), white)
	SetKit.cyl(self, 0.05, 3.0, 7, Vector3(0, 17.5, -1.5), roof, Vector3.ZERO, 4)
	_bell = Node3D.new()
	_bell.position = Vector3(0, 12.6, -1.5)
	add_child(_bell)
	SetKit.cyl(_bell, 0.35, 0.9, 1.2, Vector3(0, -0.6, 0), SetKit.mat(Color(0.75, 0.65, 0.4)), Vector3.ZERO, 16)
	SetKit.box(self, Vector3(2.6, 2.6, 4.1), Vector3(0, 12.4, -1.5), SetKit.mat(Color(0.05, 0.05, 0.05)))
	# Doors and tall windows, lit from inside.
	SetKit.box(self, Vector3(2.4, 3.4, 0.1), Vector3(0, 1.7, 0.55), glass)
	for z in [-5.0, -9.0, -13.0]:
		for x in [-6.05, 6.05]:
			SetKit.box(self, Vector3(0.1, 3.2, 1.4), Vector3(x, 3.6, z), glass)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3, 4)
	l.light_energy = 2.0
	l.omni_range = 15.0
	add_child(l)


func ring(times := 3) -> void:
	for i in times:
		var tw := _bell.create_tween()
		tw.tween_property(_bell, "rotation_degrees:x", 25.0, 0.3)
		tw.tween_property(_bell, "rotation_degrees:x", -25.0, 0.6)
		tw.tween_property(_bell, "rotation_degrees:x", 0.0, 0.3)
		Sfx.movie("bell", 0.0)
		await tw.finished
