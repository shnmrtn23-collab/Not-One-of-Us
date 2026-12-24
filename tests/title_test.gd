extends Node
## Title screen: shows the player slots, then a trigger pull pushes into the
## screen and starts Night 1 without the phone-wait card.
##   godot --headless res://tests/title_test.tscn

var _failures := 0
var driver := false


func _ready() -> void:
	if not driver:
		# The scene changes would free this node, so hand off to a driver
		# that lives on the root instead.
		var d: Node = load(get_script().resource_path).new()
		d.driver = true
		get_tree().root.add_child.call_deferred(d)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().create_timer(1.0).timeout
	var title := get_tree().current_scene
	_check(title != null and title.name == "Title", "game opens on the title screen")
	_check(title._slots[0].text.contains("open Saucer Remote"), "player 1 slot asks for a phone")
	GunInput.press_fire(0)  # mouse click
	await get_tree().create_timer(2.5).timeout
	var radio := get_tree().current_scene
	_check(radio != null and radio.name == "Radio" and radio.key == "opening", "a new game opens on the radio: the meteor shower report")
	GunInput.press_fire(0)  # skip it
	await get_tree().create_timer(1.0).timeout
	var reel := get_tree().current_scene as ReelDirector
	_check(reel != null and reel.name == "Night01", "pulling the trigger starts Night 1")
	await get_tree().create_timer(0.5).timeout
	_check(reel != null and not reel.waiting_for_player, "reel skips the phone-wait card when started from the title")
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
