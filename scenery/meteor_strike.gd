class_name MeteorStrike
extends Node3D
## A meteor that comes screaming down and hits right here. play() drops it:
## a fireball from the sky, a blast, and a smoking crater with a glowing
## seed-rock in it. Enemies for the crater spawn from a wave (seed pods).

@export var fall_time := 1.4
@export var crater_radius := 3.5
@export var from_offset := Vector3(-40, 70, -60)
@export var shake := 0.45

var landed := false
var _rock_mat: StandardMaterial3D
var _t := 0.0


func play() -> void:
	if landed:
		return
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.1
	s.height = 2.2
	ball.mesh = s
	ball.material_override = SetKit.mat(Color(1, 1, 0.92), 8.0)
	var tail := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.8, 0.8, 14.0)
	tail.mesh = tb
	tail.material_override = SetKit.mat(Color(1, 1, 0.9), 4.0)
	tail.position = Vector3(0, 0, 7.5)
	ball.add_child(tail)
	var glow := OmniLight3D.new()
	glow.light_energy = 6.0
	glow.omni_range = 40.0
	ball.add_child(glow)
	add_child(ball)
	ball.position = from_offset
	ball.look_at_from_position(to_global(from_offset), global_position, Vector3.UP)
	Sfx.movie("rush", -2.0)
	var tw := ball.create_tween()
	tw.tween_property(ball, "position", Vector3(0, 0.5, 0), fall_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	ball.queue_free()
	_impact()


func _impact() -> void:
	landed = true
	Sfx.play("boom", 0.0, "SFX", 0.05)
	Fx.shake(self, shake, 0.6)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Fx.DIRT, 50, 14.0, 0.3, 1.2, 70.0)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Fx.SPARK, 30, 12.0, 0.12, 0.8, 120.0, Vector3.UP, -8.0, true)
	Fx.puff(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.5, 0.5, 0.5, 0.7), crater_radius * 2.0, 2.0)
	var flash := OmniLight3D.new()
	flash.light_energy = 14.0
	flash.omni_range = 50.0
	flash.position = Vector3(0, 3, 0)
	add_child(flash)
	flash.create_tween().tween_property(flash, "light_energy", 1.5, 1.2)
	# The crater: a dark scorched ring with a lip, and the glowing rock.
	var scorch := SetKit.mat(Color(0.08, 0.08, 0.08))
	SetKit.cyl(self, crater_radius, crater_radius * 1.3, 0.06, Vector3(0, 0.03, 0), scorch, Vector3.ZERO, 20)
	var lip := SetKit.mat(Color(0.3, 0.26, 0.22))
	var rim := Kit.place("crater_rim", self)  # art/blender/kit_props.py
	rim.scale = Vector3(crater_radius / 14.0, 0.45, crater_radius / 14.0)
	_rock_mat = SetKit.mat(Color(0.95, 1.0, 0.85), 2.5)
	var rock := SphereMesh.new()
	rock.radius = 0.9
	rock.height = 1.4
	SetKit.mesh(self, rock, Vector3(0, 0.4, 0), _rock_mat)
	Kit.place("meteor_shell", self, Vector3(0.2, 0.55, 0)).scale = Vector3(1.9, 1.2, 1.9)
	Kit.place("meteor_shell", self, Vector3(-0.2, 0.55, 0), 180.0).scale = Vector3(1.9, 1.2, 1.9)


func _process(delta: float) -> void:
	if not landed:
		return
	_t += delta
	_rock_mat.emission_energy_multiplier = 1.8 + sin(_t * 3.0) * 0.8
