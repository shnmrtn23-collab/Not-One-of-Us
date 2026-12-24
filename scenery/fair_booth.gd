class_name FairBooth
extends Node3D
## A midway stall: counter, striped awning, sign and bulbs. Front faces +Z.

@export var sign_text := "CORN DOGS"
@export var width := 6.0
@export var stripe_dark := 0.25


func _ready() -> void:
	# Kit pieces (art/blender/kit_fair.py): a stall built 6 m wide and
	# stretched to `width`, or a striped tent when there's no sign.
	if sign_text == "":
		var t := Kit.place("fair_tent", self)
		t.scale.x = width / 8.0
	else:
		var b := Kit.place("fair_booth_body", self, Vector3.ZERO, 0.0, {"Canvas": Color(stripe_dark, stripe_dark, stripe_dark)})
		b.scale.x = width / 6.0
		SetKit.label(self, sign_text, Vector3(0, 4.1, 0.03), 0.009, Color(0.08, 0.08, 0.08), 100)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.6, 1.6)
	l.light_color = Color(1, 0.9, 0.7)
	l.light_energy = 1.6
	l.omni_range = 7.0
	add_child(l)
