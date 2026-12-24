extends CanvasLayer
## TV HUD for up to two players: crosshairs, hearts, ammo, shared score,
## big center cards, damage flash. Player 1's gauges sit on the left,
## player 2's on the right. Everything stays inside a 5% TV safe area.

const SAFE := 0.05
const INK := Color(0.96, 0.94, 0.86)
const MAX_PLAYERS := 2

## Per player: active, out, hearts, max_hearts, ammo, clip, reload_t
var p: Array[Dictionary] = []
## Set by the reel so the HUD can place enemy warning rings.
var camera: Camera3D

var _draw_layer: Control
var _score_label: Label
var _banner_label: Label
var _center_label: Label
var _card: PanelContainer
var _score_clip: PanelContainer
var _banner_clip: PanelContainer
var _sub_label: Label
var _reload_labels: Array[Label] = []
var _out_labels: Array[Label] = []
var _damage_rect: ColorRect
var _center_tween: Tween
var _line_panel: PanelContainer
var _line_speaker: Label
var _line_text: Label
var _line_tween: Tween


func color_of(pid: int) -> Color:
	return PhoneHost.PLAYER_COLORS[pid]


func _ready() -> void:
	layer = 10
	for pid in MAX_PLAYERS:
		p.append({"active": pid == 0, "out": false, "hearts": 5, "max_hearts": 5,
			"ammo": 6, "clip": 6, "reload_t": 0.0, "ducking": false})

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_damage_rect = ColorRect.new()
	_damage_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_rect.color = Color(0.8, 0.0, 0.0, 0.0)
	_damage_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_damage_rect)

	_draw_layer = preload("res://ui/hud_draw.gd").new()
	_draw_layer.hud = self
	_draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_draw_layer)

	# The score: a clipping from the late edition, top centre.
	var score_col := VBoxContainer.new()
	score_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_col.add_theme_constant_override("separation", -4)
	score_col.add_child(Paper.label("LATE EDITION  ·  FIVE CENTS", 15, "bold", Paper.INK))
	_score_label = Paper.label("", 40, "head", Paper.INK)
	score_col.add_child(_score_label)
	_score_clip = Paper.clipping(score_col, 1.2, 8.0)
	_score_clip.anchor_left = 0.5
	_score_clip.anchor_right = 0.5
	_score_clip.anchor_top = SAFE
	_score_clip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(_score_clip)
	_banner_label = Paper.label("", 26, "italic", Paper.INK)
	_banner_clip = Paper.clipping(_banner_label, -1.0, 6.0)
	_banner_clip.anchor_left = 0.5
	_banner_clip.anchor_right = 0.5
	_banner_clip.anchor_top = SAFE + 0.105
	_banner_clip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner_clip.visible = false
	root.add_child(_banner_clip)

	# Headlines and results: a front page in the middle of the screen.
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", Paper.panel(26.0))
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.45
	_card.anchor_bottom = 0.45
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.visible = false
	root.add_child(_card)
	var card_col := VBoxContainer.new()
	card_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_col.add_theme_constant_override("separation", 8)
	_card.add_child(card_col)
	var mast := Paper.label("The Cotton Hollow Gazette", 30, "mast", Paper.INK)
	card_col.add_child(mast)
	card_col.add_child(Paper.rule(true))
	_center_label = Paper.label("", 64, "head", Paper.INK)
	_center_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_center_label.custom_minimum_size = Vector2(900, 0)
	card_col.add_child(_center_label)
	card_col.add_child(Paper.rule())
	_sub_label = Paper.label("", 28, "body", Paper.INK)
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.custom_minimum_size = Vector2(900, 0)
	card_col.add_child(_sub_label)

	for pid in MAX_PLAYERS:
		var left := pid == 0
		var r := _make_label(52, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT)
		r.add_theme_font_override("font", Paper.font("head"))
		r.text = "RELOAD!"
		r.add_theme_color_override("font_color", color_of(pid))
		r.anchor_left = SAFE if left else 0.6
		r.anchor_right = 0.4 if left else 1.0 - SAFE
		r.anchor_top = 0.78
		r.anchor_bottom = 0.86
		r.visible = false
		root.add_child(r)
		_reload_labels.append(r)

		var o := _make_label(30, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT)
		o.text = "P%d DOWN!\nPull the trigger to\nget back up" % (pid + 1)
		o.add_theme_color_override("font_color", color_of(pid))
		o.anchor_left = SAFE if left else 0.6
		o.anchor_right = 0.4 if left else 1.0 - SAFE
		o.anchor_top = SAFE + 0.08
		o.anchor_bottom = SAFE + 0.26
		o.visible = false
		root.add_child(o)
		_out_labels.append(o)

	_build_line_box(root)
	set_score(0)


## Dialogue box in the lower third: speaker name over the line, typed out.
func _build_line_box(root: Control) -> void:
	_line_panel = PanelContainer.new()
	_line_panel.anchor_left = 0.2
	_line_panel.anchor_right = 0.8
	_line_panel.anchor_top = 0.68
	_line_panel.anchor_bottom = 0.68
	_line_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_line_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := Paper.panel(16.0)
	sb.border_color = Paper.INK
	sb.border_width_top = 4
	_line_panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_panel.add_child(box)
	_line_speaker = Paper.label("", 20, "bold", Paper.INK, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(_line_speaker)
	_line_text = Paper.label("", 32, "italic", Paper.INK, HORIZONTAL_ALIGNMENT_LEFT)
	_line_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_line_text)
	_line_panel.visible = false
	root.add_child(_line_panel)


func show_line(speaker: String, text: String, seconds: float) -> void:
	if _line_tween:
		_line_tween.kill()
	var save := get_node_or_null("/root/Save")
	if save and not save.settings.get("subtitles", true):
		_line_panel.visible = false
		return
	_line_speaker.text = "%s SAID:" % speaker if speaker != "" else ""
	_line_text.text = text
	_line_text.visible_ratio = 0.0
	_line_panel.modulate.a = 1.0
	_line_panel.visible = true
	_line_tween = create_tween()
	_line_tween.tween_property(_line_text, "visible_ratio", 1.0, minf(0.9, text.length() * 0.025))
	_line_tween.tween_interval(maxf(0.2, seconds - 0.9))
	_line_tween.tween_property(_line_panel, "modulate:a", 0.0, 0.25)
	_line_tween.tween_callback(func() -> void: _line_panel.visible = false)


func hide_line() -> void:
	if _line_tween:
		_line_tween.kill()
	_line_panel.visible = false


func line_showing() -> String:
	return _line_text.text if _line_panel.visible else ""


func _process(delta: float) -> void:
	_draw_layer.queue_redraw()
	for pid in MAX_PLAYERS:
		var s := p[pid]
		var show: bool = s.active and not s.out and not s.ducking and s.ammo <= 0
		if show:
			s.reload_t += delta
			_reload_labels[pid].visible = fmod(s.reload_t, 0.5) < 0.3
		else:
			s.reload_t = 0.0
			_reload_labels[pid].visible = false
		_out_labels[pid].visible = s.active and s.out


# --- State setters ----------------------------------------------------------

func set_active(pid: int, on: bool) -> void:
	p[pid].active = on


func set_ducking(pid: int, on: bool) -> void:
	p[pid].ducking = on


func set_out(pid: int, on: bool) -> void:
	p[pid].out = on


func set_hearts(pid: int, value: int, maximum: int) -> void:
	p[pid].hearts = value
	p[pid].max_hearts = maximum


func set_ammo(pid: int, value: int, clip: int) -> void:
	p[pid].ammo = value
	p[pid].clip = clip


## Active power-up timers, shown under the score ("" hides it).
func set_banner(text: String) -> void:
	_banner_label.text = text
	_banner_label.visible = text != ""
	_banner_clip.visible = text != ""


func set_score(value: int) -> void:
	_score_label.text = "%s PTS." % Paper.commas(value)


func flash_reload(pid := 0) -> void:
	p[pid].reload_t = 0.0


func damage_flash(color := Color(0.8, 0.0, 0.0)) -> void:
	_damage_rect.color = Color(color, 0.45)
	var tw := create_tween()
	tw.tween_property(_damage_rect, "color:a", 0.0, 0.35)


func popup_score(text: String, screen_pos: Vector2, color := INK) -> void:
	var l := _make_label(34, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.size = Vector2(260, 50)
	l.position = screen_pos - l.size * 0.5
	_draw_layer.add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)


## Big title card, e.g. reel names. Fades out after `hold` seconds (0 = stay).
func show_card(title: String, subtitle := "", hold := 2.5) -> void:
	_center_label.text = title
	_sub_label.text = subtitle
	_sub_label.visible = subtitle != ""
	_center_label.modulate.a = 1.0
	_sub_label.modulate.a = 1.0
	_card.modulate.a = 1.0
	_card.visible = title != "" or subtitle != ""
	_card.reset_size()
	if _center_tween:
		_center_tween.kill()
	if hold > 0.0:
		_center_tween = create_tween()
		_center_tween.tween_property(_card, "modulate:a", 0.0, 0.6).set_delay(hold)
		_center_tween.tween_callback(func() -> void:
			_card.visible = false
			_center_label.modulate.a = 0.0
			_sub_label.modulate.a = 0.0)


func hide_card() -> void:
	if _center_tween:
		_center_tween.kill()
	_center_label.text = ""
	_sub_label.text = ""
	_card.visible = false


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l
