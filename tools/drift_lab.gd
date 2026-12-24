extends Control
## Drift lab: measures how far the phone's aim drifts over time.
## Recenter on the phone while pointing at the bullseye, then every so often
## aim at the bullseye and tap fire. Each shot logs how far off the crosshair
## was (as % of screen width) and how long since the last recenter.
## Pass = under 5% after a full 4-minute reel.  Run with F6 (current scene).

const PASS_PCT := 5.0
const RED := Color(1.0, 0.18, 0.15)
const INK := Color(0.96, 0.94, 0.86)

var _log: Array[Dictionary] = []
var _mouse_start := 0.0
var _info: Label
var _list: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_mouse_start = _now()
	GunInput.fire_pressed.connect(_on_fire)
	PhoneHost.recentered.connect(func(_p: int) -> void: _log.clear())
	PhoneHost.phone_calibrated.connect(func(_p: int) -> void: _log.clear())

	_info = _label(30, HORIZONTAL_ALIGNMENT_LEFT)
	_info.position = Vector2(80, 60)
	_info.size = Vector2(1200, 200)
	add_child(_info)
	_list = _label(26, HORIZONTAL_ALIGNMENT_RIGHT)
	_list.anchor_left = 0.55
	_list.anchor_right = 0.96
	_list.anchor_top = 0.06
	_list.anchor_bottom = 0.95
	add_child(_list)


func _process(_delta: float) -> void:
	queue_redraw()
	var ph := PhoneHost.get_phone(0)
	var since := _since_recenter()
	var status := "Phone: not connected (mouse works for a dry run)"
	if not ph.is_empty():
		status = "Phone: %s  ·  %s  ·  ping %d ms" % [ph.name, "calibrated" if ph.calibrated else "tap to calibrate", ph.rtt_ms]
	_info.text = "DRIFT LAB\n%s\nTime since recenter: %s\nAim at the bullseye and fire. Pass = under %.0f%% off after 4:00." % [status, _fmt(since), PASS_PCT]


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.08))
	var c := size * 0.5
	var unit := size.x * PASS_PCT / 100.0
	# Rings: the outer red ring is the 5% pass limit.
	draw_arc(c, unit, 0, TAU, 64, RED, 4.0, true)
	draw_arc(c, unit * 0.5, 0, TAU, 48, INK, 2.0, true)
	draw_line(c - Vector2(unit * 1.3, 0), c + Vector2(unit * 1.3, 0), Color(1, 1, 1, 0.3), 2.0)
	draw_line(c - Vector2(0, unit * 1.3), c + Vector2(0, unit * 1.3), Color(1, 1, 1, 0.3), 2.0)
	draw_circle(c, 6.0, INK)
	for e in _log:
		draw_circle(c + e.offset * size.x, 7.0, Color(0.3, 1.0, 0.4) if e.pct < PASS_PCT else RED)
	var p := GunInput.get_aim_screen(0, get_viewport())
	draw_arc(p, 26.0, 0.0, TAU, 40, Color.BLACK, 9.0, true)
	draw_arc(p, 26.0, 0.0, TAU, 40, RED, 5.0, true)
	draw_circle(p, 4.0, RED)


func _on_fire(player_id: int) -> void:
	if player_id != 0:
		return
	var size := get_viewport_rect().size
	var p := GunInput.get_aim_screen(0, get_viewport())
	var off := (p - size * 0.5) / size.x
	var pct := off.length() * 100.0
	_log.push_front({"t": _since_recenter(), "pct": pct, "offset": off})
	if _log.size() > 20:
		_log.pop_back()
	var lines: PackedStringArray = ["SHOTS (newest first)"]
	for e in _log:
		lines.append("%s   %.1f%%  %s" % [_fmt(e.t), e.pct, "PASS" if e.pct < PASS_PCT else "FAIL"])
	_list.text = "\n".join(lines)
	print("DriftLab: %s after recenter, off by %.2f%%" % [_fmt(_since_recenter()), pct])


func _since_recenter() -> float:
	var ph := PhoneHost.get_phone(0)
	return _now() - (ph.recentered_at if not ph.is_empty() else _mouse_start)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _fmt(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	return l
