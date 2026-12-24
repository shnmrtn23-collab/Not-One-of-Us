class_name HitZone
extends Area3D
## A shootable region. Forwards hits to its target (or its parent), which
## must implement receive_hit(damage, player_id, weak_spot, position).
## Use one per body part: a weak spot gets a higher multiplier.

@export var multiplier := 1.0
@export var is_weak_spot := false

var target: Node


func take_hit(damage: float, player_id: int, hit_position: Vector3) -> bool:
	var t := target if target != null else get_parent()
	if t == null or not t.has_method("receive_hit"):
		return false
	return t.receive_hit(damage * multiplier, player_id, is_weak_spot, hit_position)
