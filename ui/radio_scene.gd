class_name RadioScene
extends Control
## A radio intermission between nights: black screen, a lit station dial,
## static, and a scene played out in voices and subtitles (see Story).
## Pull the trigger (or click / Enter / Esc) to skip.

static var pending_key := "opening"
static var pending_next := "res://scenes/night_01.tscn"
const SCENE := "res://scenes/radio.tscn"

var key := ""
var next_scene := ""
var lines_shown: Array[String] = []
var finished := false

var _speaker: Label
var _text: Label
var _dial: Control
var _needle := 0.35
var _needle_to := 0.35
var _skip := false
var _static: AudioStreamPlayer


## Play a radio scene, then go on to `next` (a scene path).
static func go(scene_key: String, next: String) -> void:
	pending_key = scene_key
	pending_next = next
	var tree := Engine.get_main_loop() as SceneTree
	tree.change_scene_to_file(SCENE)


func _ready() -> void:
	key = pending_key
	next_scene = pending_next
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.025)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_dial = Control.new()
	_dial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dial.draw.connect(_draw_dial)
	add_child(_dial)
	_speaker = _label(30, Color(0.85, 0.85, 0.8))
	_speaker.anchor_top = 0.62
	_speaker.anchor_bottom = 0.62
	_text = _label(40, Color(1, 1, 0.96))
	_text.anchor_top = 0.68
	_text.anchor_bottom = 0.9
	var hint := _label(20, Color(1, 1, 1, 0.35))
	hint.anchor_top = 0.94
	hint.anchor_bottom = 0.98
	hint.text = "Pull the trigger to skip"
	_static = AudioStreamPlayer.new()
	_static.stream = Sfx.LOOPS["radio_static"]
	_static.volume_db = -22.0
	_static.bus = "Effects" if AudioServer.get_bus_index("Effects") >= 0 else "Master"
	add_child(_static)
	_static.play()
	GunInput.fire_pressed.connect(func(_pid: int) -> void: _skip = true)
	Sfx.stop_music()
	_play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed):
		_skip = true


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.anchor_left = 0.12
	l.anchor_right = 0.88
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func _play() -> void:
	var save := get_node_or_null("/root/Save")
	var story: Dictionary = save.story if save else {}
	if key.begins_with("ending_") and save:
		save.saw_ending(key.substr(7))
	var lines := Story.script(key, story)
	await get_tree().create_timer(0.8).timeout
	for l in lines:
		if _skip or not is_inside_tree():
			break
		var spk: String = l.get("speaker", "")
		var txt: String = l.get("text", "")
		lines_shown.append("%s: %s" % [spk, txt])
		_needle_to = randf_range(0.2, 0.8)
		var hold: float = l.get("seconds", 0.0)
		if spk == "":
			_speaker.text = ""
			_text.text = txt
			_text.add_theme_color_override("font_color", Color(0.75, 0.75, 0.72))
			var snd: String = l.get("sound", "")
			if snd != "" and Sfx.SOUNDS.has(snd):
				Sfx.play(snd, -4.0, "Effects", 0.0)
		else:
			_speaker.text = Story.display_name(spk)
			_text.text = txt
			_text.add_theme_color_override("font_color", Color(1, 1, 0.96))
			if l.get("radio", false):
				Sfx.movie("radio", -8.0)
			var spoken := Sfx.voice(spk, txt, 0.0)
			if hold <= 0.0:
				hold = clampf(1.2 + txt.length() * 0.055, 2.0, 6.0)
			hold = maxf(hold, spoken + 0.35)
		var end := Time.get_ticks_msec() + int(hold * 1000.0)
		while Time.get_ticks_msec() < end and not _skip and is_inside_tree():
			await get_tree().process_frame
	_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	Sfx.stop_voice()
	if not is_inside_tree():
		return
	# Straight into the next night: the players are already in.
	ReelDirector.skip_wait_once = true
	if next_scene != "":
		get_tree().change_scene_to_file(next_scene)


func _process(delta: float) -> void:
	_needle = lerpf(_needle, _needle_to, delta * 1.5)
	_dial.queue_redraw()


func _draw_dial() -> void:
	var vs := _dial.size
	var w := vs.x * 0.5
	var r := Rect2(Vector2((vs.x - w) / 2.0, vs.y * 0.2), Vector2(w, vs.y * 0.22))
	_dial.draw_rect(r, Color(0.16, 0.15, 0.12))
	_dial.draw_rect(r.grow(-6), Color(0.85, 0.8, 0.62))
	var font := ThemeDB.fallback_font
	for i in 9:
		var x := r.position.x + 24 + (r.size.x - 48) * i / 8.0
		_dial.draw_line(Vector2(x, r.position.y + 18), Vector2(x, r.position.y + 34), Color(0.2, 0.18, 0.14), 2.0)
		_dial.draw_string(font, Vector2(x - 14, r.position.y + 58), str(55 + i * 15), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.2, 0.18, 0.14))
	_dial.draw_string(font, Vector2(r.position.x + 24, r.end.y - 18), "KCHG   COTTON HOLLOW   KC", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.25, 0.22, 0.16))
	var nx := r.position.x + 24 + (r.size.x - 48) * _needle
	_dial.draw_line(Vector2(nx, r.position.y + 10), Vector2(nx, r.end.y - 10), Color(0.7, 0.1, 0.05), 3.0)
