class_name Storefront
extends Node3D
## A Main Street building, put together from the Cotton Hollow kit
## (models/kit, see art/README.md). The front faces local +Z (the street).
##
##   a sign and an awning  -> brick storefronts with striped awnings
##   a sign, no awning     -> plain brick (courthouse, offices), sign on top
##   no sign               -> a clapboard shed or outbuilding
## The kit modules are stretched a little so the building keeps `size`.

@export var sign_text := "HARDWARE"
@export var size := Vector3(9, 6, 8)
@export var tone := 0.55
@export var awning := true
@export var lit_windows := true


func _ready() -> void:
	var b := KitBuilding.new()
	b.name = "Building"
	if sign_text == "":
		b.style = "house"
	elif awning:
		b.style = "store"
	else:
		b.style = "brick"
	b.modules = clampi(roundi(size.x / KitBuilding.W), 1, 8)
	b.floors = clampi(roundi(size.y / KitBuilding.H), 1, 3)
	b.sign_text = sign_text
	b.lit = lit_windows
	var t := clampf(tone, 0.1, 1.0)
	if b.style == "house":
		b.colors = {"Siding": Color(t, t * 0.98, t * 0.94), "Trim": Color(t * 0.8, t * 0.8, t * 0.78), "Roof": Color(0.18, 0.18, 0.2)}
	else:
		var k := t / 0.55
		b.colors = {"Brick": Color(0.55 * k, 0.36 * k, 0.3 * k).clamp(Color(0, 0, 0), Color(1, 1, 1))}
	b.scale = Vector3(size.x / (b.modules * KitBuilding.W), size.y / (b.floors * KitBuilding.H), size.z / KitBuilding.DEPTH)
	add_child(b)
	if sign_text != "":
		# Sidewalk.
		SetKit.box(self, Vector3(size.x, 0.18, 3.0), Vector3(0, 0.09, 1.5), SetKit.mat(Color(0.5, 0.5, 0.5)))
