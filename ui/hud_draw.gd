extends Control
## Immediate-mode drawing for the HUD: crosshairs, hearts, ammo shells.
## Player 1 on the left edge, player 2 mirrored on the right.

var hud: Node


func _draw() -> void:
	if hud == null:
		return
	var size := get_viewport_rect().size
	var safe: Vector2 = size * hud.SAFE
	var two: bool = hud.p[0].active and hud.p[1].active
	_draw_rings()
	for pid in hud.MAX_PLAYERS:
		var s: Dictionary = hud.p[pid]
		if not s.active:
			continue
		_draw_hearts(pid, s, size, safe)
		_draw_ammo(pid, s, size, safe)
	for pid in hud.MAX_PLAYERS:
		var s: Dictionary = hud.p[pid]
		if s.active and not s.out:
			if s.get("ducking", false):
				_draw_cover(pid, s, size, safe, two)
			else:
				_draw_crosshair(GunInput.get_aim_screen(pid, get_viewport()), hud.color_of(pid), pid + 1 if two else 0)


## Enemy warning rings, in the color of the player each enemy is after.
func _draw_rings() -> void:
	var cam: Camera3D = hud.camera
	if cam == null:
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		if not n.has_method("ring_info"):
			continue
		var r: Dictionary = n.ring_info()
		if not r.visible or cam.is_position_behind(r.pos):
			continue
		var c := cam.unproject_position(r.pos)
		var edge := cam.unproject_position(r.pos + cam.global_basis.x * r.radius)
		var px := c.distance_to(edge)
		draw_arc(c, px, 0.0, TAU, 64, Color.BLACK, 12.0, true)
		draw_arc(c, px, 0.0, TAU, 64, r.color, 7.0, true)


func _draw_crosshair(p: Vector2, c: Color, number: int) -> void:
	draw_arc(p, 26.0, 0.0, TAU, 40, Color.BLACK, 9.0, true)
	draw_arc(p, 26.0, 0.0, TAU, 40, c, 5.0, true)
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(p + dir * 14.0, p + dir * 38.0, Color.BLACK, 8.0)
		draw_line(p + dir * 14.0, p + dir * 38.0, c, 4.0)
	draw_circle(p, 4.0, c)
	if number > 0:
		var font := get_theme_default_font()
		var at := p + Vector2(30, -30)
		draw_string_outline(font, at, str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color.BLACK)
		draw_string(font, at, str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)


## "IN COVER" tag above that player's shells while they're ducked.
func _draw_cover(pid: int, s: Dictionary, size: Vector2, safe: Vector2, two: bool) -> void:
	var font := get_theme_default_font()
	var text := ("P%d IN COVER" % (pid + 1)) if two else "IN COVER"
	var fs := 34
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := safe.x if pid == 0 else size.x - safe.x - w
	var at := Vector2(x, size.y - safe.y - 54 - 26)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, hud.color_of(pid) if two else hud.INK)


func _draw_hearts(pid: int, s: Dictionary, size: Vector2, safe: Vector2) -> void:
	for i in s.max_hearts:
		var x: float = safe.x + 30.0 + i * 64.0
		if pid == 1:
			x = size.x - safe.x - 30.0 - i * 64.0
		_draw_heart(Vector2(x, safe.y + 34.0), 24.0, i < s.hearts, hud.color_of(pid))


func _draw_heart(c: Vector2, r: float, full: bool, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		# Classic parametric heart, flipped for screen space.
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		pts.append(c + Vector2(x, -y) * (r / 16.0))
	var outline := pts.duplicate()
	outline.append(pts[0])
	if full:
		draw_colored_polygon(pts, color)
	draw_polyline(outline, Color.BLACK, 6.0, true)
	draw_polyline(outline, hud.INK if full else Color(0.5, 0.5, 0.5), 3.0, true)


func _draw_ammo(pid: int, s: Dictionary, size: Vector2, safe: Vector2) -> void:
	var shell := Vector2(22, 54)
	var gap := 12.0
	for i in s.clip:
		var x: float = safe.x + i * (shell.x + gap)
		if pid == 1:
			x = size.x - safe.x - (i + 1) * (shell.x + gap)
		var rect := Rect2(Vector2(x, size.y - safe.y - shell.y), shell)
		var loaded: bool = i < s.ammo
		draw_rect(rect.grow(3.0), Color.BLACK)
		draw_rect(rect, Color(0.95, 0.75, 0.25) if loaded else Color(0.25, 0.25, 0.25))
