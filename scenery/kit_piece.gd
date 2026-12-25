class_name KitPiece
extends Node3D
## One piece of the Cotton Hollow kit placed straight from a level file
## (the night generators write these). `stretch` scales it per axis.

@export var piece := ""
@export var stretch := Vector3.ONE


func _ready() -> void:
	var n := Kit.place(piece, self)
	if n:
		n.scale = stretch
