class_name EnemySpawner
extends Marker3D
## Place where an enemy erupts. The reel spawns every spawner whose wave
## matches a SPAWN_WAVE or STOP_UNTIL_CLEAR event.

@export var wave := 0
@export var enemy_scene: PackedScene
## Seconds after the wave starts before this one appears (stagger them).
@export var delay := 0.0


## If above 0, the enemy runs at this speed (m/s) - stampede runners.
@export var speed_override := 0.0
## Bigger (and tougher) weevil: scales the model; health grows with size².
@export var size := 1.0
## A Hall of Mirrors reflection: looks real, never attacks.
@export var decoy := false
## Sits on the coaster track and rams you if you reach it.
@export var ram := false

@export_group("Townsfolk")
## Spawn a townsperson running for the truck instead of an enemy.
@export var townsfolk := false
## The weevil chasing them (none = they run free).
@export var chaser: PackedScene
## How far behind them the chaser starts (meters).
@export var chase_gap := 3.0
## Which side of the truck they run to (-1 left, 1 right, 0 nearest).
@export var side := 0.0
## A pod wearing a townsperson's face: it walks calmly toward the truck and
## turns into a pod person up close, unless someone spots it and shoots first.
@export var impostor := false
## Clothes: -1 by their place in the crowd, 4 a sheriff's deputy, 5 mill hand.
@export var outfit := -1


func _ready() -> void:
	add_to_group("spawners")
