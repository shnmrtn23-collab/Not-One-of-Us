class_name GazetteScene
extends Control
## A Cotton Hollow Gazette front page, set in type (Extras on the title
## screen). Pull the trigger, click, or press Esc to go back.

static var page := 1
const SCENE := "res://scenes/gazette.tscn"

var _paper: Control


static func open(n: int) -> void:
	page = n
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(SCENE)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.draw.connect(_draw_page)
	add_child(_paper)
	GunInput.fire_pressed.connect(func(_pid: int) -> void: _back())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed):
		_back()


func _back() -> void:
	if not is_inside_tree():
		return
	TitleScreen.start_screen = "gazette"
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func page_text() -> Array:
	var save := get_node_or_null("/root/Save")
	var dawn: bool = save != null and (save.story.get("endings", []) as Array).has("dawn")
	return Story.gazette_page(page, dawn)


func _draw_page() -> void:
	var vs := _paper.size
	var h := vs.y * 0.94
	var w := minf(vs.x * 0.9, h * 0.78)
	var r := Rect2(Vector2((vs.x - w) / 2.0, (vs.y - h) / 2.0), Vector2(w, h))
	var ink := Color(0.1, 0.1, 0.1)
	_paper.draw_rect(r, Color(0.9, 0.88, 0.8))
	var font := ThemeDB.fallback_font
	var x0 := r.position.x + w * 0.05
	var inner := w * 0.9
	var y := r.position.y + h * 0.04
	var p := page_text()
	var mast := int(w * 0.052)
	_paper.draw_string(font, Vector2(x0, y + mast), "THE COTTON HOLLOW GAZETTE", HORIZONTAL_ALIGNMENT_CENTER, inner, mast, ink)
	y += mast * 1.35
	_paper.draw_line(Vector2(x0, y), Vector2(x0 + inner, y), ink, 3.0)
	_paper.draw_line(Vector2(x0, y + 6), Vector2(x0 + inner, y + 6), ink, 1.0)
	var small := int(w * 0.022)
	_paper.draw_string(font, Vector2(x0, y + 6 + small * 1.4), "VOL. LXI   No. %d" % (200 + page), HORIZONTAL_ALIGNMENT_LEFT, inner, small, ink)
	_paper.draw_string(font, Vector2(x0, y + 6 + small * 1.4), p[0], HORIZONTAL_ALIGNMENT_CENTER, inner, small, ink)
	_paper.draw_string(font, Vector2(x0, y + 6 + small * 1.4), "FIVE CENTS", HORIZONTAL_ALIGNMENT_RIGHT, inner, small, ink)
	y += 6 + small * 2.0
	_paper.draw_line(Vector2(x0, y), Vector2(x0 + inner, y), ink, 1.0)
	# Headline: as big as fits, up to two lines.
	var head_size := int(w * 0.085)
	var words: String = p[1]
	while head_size > 20 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, inner, head_size, 2).y > head_size * 2.6:
		head_size -= 2
	y += head_size * 0.3
	_paper.draw_multiline_string(font, Vector2(x0, y + head_size), words, HORIZONTAL_ALIGNMENT_CENTER, inner, head_size, 2, ink)
	var lines_used := ceili(font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, inner, head_size, 2).y / (head_size * 1.15))
	y += head_size * (1.2 * maxi(1, lines_used) + 0.4)
	_paper.draw_line(Vector2(x0 + inner * 0.3, y), Vector2(x0 + inner * 0.7, y), ink, 1.0)
	y += small * 1.2
	var body := int(w * 0.042)
	_paper.draw_multiline_string(font, Vector2(x0, y + body), p[2], HORIZONTAL_ALIGNMENT_LEFT, inner, body, -1, ink)
	var classified: String = p[3]
	var box_h := h * 0.12
	var by := r.end.y - h * 0.04 - box_h
	_paper.draw_rect(Rect2(Vector2(x0, by), Vector2(inner, box_h)), ink, false, 2.0)
	_paper.draw_string(font, Vector2(x0 + 12, by + small * 1.5), "CLASSIFIED", HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)
	if classified != "":
		_paper.draw_multiline_string(font, Vector2(x0 + 12, by + small * 1.5 + body * 1.2), classified, HORIZONTAL_ALIGNMENT_LEFT, inner - 24, body, -1, ink)
	else:
		# The last page: the column is empty but for an eye.
		var c := Vector2(x0 + inner / 2.0, by + box_h * 0.6)
		_paper.draw_arc(c + Vector2(0, 14), 30, PI * 1.15, PI * 1.85, 24, ink, 2.0)
		_paper.draw_arc(c - Vector2(0, 14), 30, PI * 0.15, PI * 0.85, 24, ink, 2.0)
		_paper.draw_circle(c, 7, ink)
