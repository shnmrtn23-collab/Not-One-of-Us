class_name Paper
extends RefCounted
## The Cotton Hollow Gazette look shared by the menus and HUD: newsprint
## panels, ink, and three free newspaper fonts (fonts/, SIL Open Font License).
## The default UI font (project setting) is Old Standard Bold; headlines use
## Playfair Display Black, the masthead UnifrakturMaguntia.

const PAPER := Color(0.914, 0.89, 0.827)      # #E9E3D3
const INK := Color(0.102, 0.094, 0.078)       # #1A1814
const FADED := Color(0.102, 0.094, 0.078, 0.62)
const RED := Color(0.62, 0.13, 0.1)           # the one spot of red ink: alarms

static var _fonts := {}


static func font(which: String) -> Font:
	if _fonts.has(which):
		return _fonts[which]
	var path: String = {
		"head": "res://fonts/PlayfairDisplay.ttf",
		"mast": "res://fonts/UnifrakturMaguntia.ttf",
		"body": "res://fonts/OldStandard-Regular.ttf",
		"bold": "res://fonts/OldStandard-Bold.ttf",
		"italic": "res://fonts/OldStandard-Italic.ttf",
	}[which]
	var f: Font = load(path)
	if which == "head":
		var v := FontVariation.new()
		v.base_font = f
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
		f = v
	_fonts[which] = f
	return f


## 12450 -> "12,450"
static func commas(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out


## A sheet of newsprint with a drop shadow. `tilt` degrees for clippings.
static func panel(margin := 18.0, shadow := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.set_content_margin_all(margin)
	sb.border_color = Color(0.78, 0.75, 0.68)
	sb.set_border_width_all(1)
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 6)
	return sb


## A box ruled in ink (a story box on the page); `filled` inverts it.
static func ruled(filled := false, margin := 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = INK if filled else Color(0, 0, 0, 0)
	sb.border_color = INK
	sb.set_border_width_all(2)
	sb.set_content_margin_all(margin)
	return sb


static func label(text: String, size: int, which := "bold", color := INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font(which))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A thin or double rule across a column.
static func rule(double := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 7 if double else 3)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var w := c.size.x
		c.draw_line(Vector2(0, 1), Vector2(w, 1), INK, 2.0)
		if double:
			c.draw_line(Vector2(0, 5), Vector2(w, 5), INK, 1.0))
	return c


## A clipping: a small paper panel holding `child`, turned a little.
static func clipping(child: Control, tilt := 0.0, margin := 10.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", panel(margin))
	p.add_child(child)
	p.rotation_degrees = tilt
	p.resized.connect(func() -> void: p.pivot_offset = p.size / 2.0)
	return p
