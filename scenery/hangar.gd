class_name Hangar
extends Node3D
## A quonset hangar with its big doors open, a sign, and a windsock.
## The doors face local +Z.

@export var sign_text := "HATCHER'S AIRFIELD"
@export var windsock := false

var _sock: Node3D
var _t := 0.0


func _ready() -> void:
	var tin := SetKit.mat(Color(0.62, 0.62, 0.6))
	var dark := SetKit.mat(Color(0.05, 0.05, 0.06))
	var lit := SetKit.mat(Color(1, 0.96, 0.85), 2.0)
	for i in 9:
		var a := PI * i / 8.0
		var seg := SetKit.box(self, Vector3(3.4, 0.3, 20), Vector3(cos(a) * 8.0, sin(a) * 8.0, 0), tin)
		seg.rotation.z = a + PI / 2
	SetKit.box(self, Vector3(15, 7.5, 0.3), Vector3(0, 3.7, -10), tin)
	SetKit.box(self, Vector3(14, 7, 19), Vector3(0, 3.5, -0.5), dark)
	SetKit.box(self, Vector3(9, 1.2, 0.2), Vector3(0, 8.6, 10.1), lit)
	if sign_text != "":
		SetKit.label(self, sign_text, Vector3(0, 8.6, 10.25), 0.011, Color(0.08, 0.08, 0.08), 110)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 6, 11)
	l.light_energy = 2.0
	l.omni_range = 16.0
	add_child(l)
	if windsock:
		SetKit.box(self, Vector3(0.15, 9, 0.15), Vector3(10, 4.5, 8), dark)
		_sock = Node3D.new()
		_sock.position = Vector3(10, 8.8, 8)
		add_child(_sock)
		SetKit.cyl(_sock, 0.25, 0.5, 2.6, Vector3(1.4, 0, 0), SetKit.mat(Color(0.9, 0.9, 0.88)), Vector3(0, 0, 90), 10)


func _process(delta: float) -> void:
	if _sock:
		_t += delta
		_sock.rotation.y = sin(_t * 0.7) * 0.4
