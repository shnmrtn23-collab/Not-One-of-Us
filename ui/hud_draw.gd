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
	var at := Vector2(x, size.y - safe.y - 76 - 18)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, hud.color_of(pid) if two else hud.INK)


func _draw_hearts(pid: int, s: Dictionary, size: Vector2, safe: Vector2) -> void:
	# A clipping: "STILL STANDING" over a row of little survivors.
	var n: int = s.max_hearts
	var w := 26.0 + n * 34.0
	var x0: float = safe.x if pid == 0 else size.x - safe.x - w
	var r := Rect2(x0, safe.y, w, 74)
	_paper(r, hud.color_of(pid))
	var font: Font = Paper.font("bold")
	draw_string(font, r.position + Vector2(12, 20), "STILL STANDING", HORIZONTAL_ALIGNMENT_LEFT, w - 16, 13, Paper.INK)
	for i in n:
		var c := r.position + Vector2(26 + i * 34, 50)
		_draw_person(c, i < s.hearts)


func _draw_person(c: Vector2, full: bool) -> void:
	var col := Paper.INK
	if full:
		draw_circle(c + Vector2(0, -12), 6.0, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 18), c + Vector2(-9, 2), c + Vector2(-5, -4), c + Vector2(5, -4), c + Vector2(9, 2), c + Vector2(10, 18)]), col)
	else:
		draw_arc(c + Vector2(0, -12), 6.0, 0.0, TAU, 20, Paper.FADED, 1.5, true)
		draw_polyline(PackedVector2Array([c + Vector2(-10, 18), c + Vector2(-9, 2), c + Vector2(-5, -4), c + Vector2(5, -4), c + Vector2(9, 2), c + Vector2(10, 18), c + Vector2(-10, 18)]), Paper.FADED, 1.5, true)


func _draw_ammo(pid: int, s: Dictionary, size: Vector2, safe: Vector2) -> void:
	# A clipping: "SHELLS IN THE GUN" over a row of cartridges, spent ones hollow.
	var shell := Vector2(14, 34)
	var gap := 8.0
	var w: float = 24.0 + s.clip * (shell.x + gap)
	w = maxf(w, 170.0)
	var h := 76.0
	var x0: float = safe.x if pid == 0 else size.x - safe.x - w
	var r := Rect2(x0, size.y - safe.y - h, w, h)
	_paper(r, hud.color_of(pid))
	draw_string(Paper.font("bold"), r.position + Vector2(12, 20), "SHELLS IN THE GUN", HORIZONTAL_ALIGNMENT_LEFT, w - 16, 13, Paper.INK)
	for i in s.clip:
		var x: float = r.position.x + 12 + i * (shell.x + gap)
		var rect := Rect2(Vector2(x, r.position.y + 30), shell)
		var loaded: bool = i < s.ammo
		if loaded:
			draw_rect(Rect2(rect.position, Vector2(shell.x, 10)), Paper.RED)
			draw_rect(Rect2(rect.position + Vector2(0, 10), Vector2(shell.x, shell.y - 10)), Paper.INK)
		else:
			draw_rect(rect, Paper.FADED, false, 1.5)


## A scrap of newsprint with a thin stripe in the player's color on top.
func _paper(r: Rect2, accent: Color) -> void:
	draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.45))
	draw_rect(r, Paper.PAPER)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), accent)
