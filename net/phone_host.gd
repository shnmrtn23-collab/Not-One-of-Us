extends Node
## PhoneHost (autoload): lets phones join over Wi-Fi and drives GunInput.
##
## Phones broadcast DISCOVER on UDP port 47800; we answer HOST, they send
## HELLO, we hand out a player slot with WELCOME. After that they stream
## INPUT ~60 times a second. If a phone goes quiet mid-game, the game pauses
## on a "projector jammed" card until it comes back.
## F3 toggles the network debug overlay (ping, packet rate, loss).

signal phone_joined(player_id: int, device_name: String)
signal phone_left(player_id: int)
signal phone_calibrated(player_id: int)
signal recentered(player_id: int)
## A phone left for good (closed the app, or was dismissed from the jammed card).
signal phone_quit(player_id: int)

const PLAYER_COLORS: Array[Color] = [Color(1.0, 0.18, 0.15), Color(1.0, 0.85, 0.1)]
const MAX_PLAYERS := 2
const TIMEOUT := 1.5
const FORGET_AFTER := 120.0

## Degrees of phone turn that span the full screen width. Height follows 16:9.
@export var range_x := 34.0
## Aim sensitivity from Settings (2 = half the wrist movement crosses the screen).
var aim_scale := 1.0
## How quickly the TV crosshair catches up to the phone (higher = snappier).
@export var smoothing_rate := 40.0
@export var pause_on_drop := true
@export var show_debug := true
## Shows "open Saucer Remote / This PC: ..." while no phone is connected.
## The title screen has its own version and turns this off.
var show_join_hint := true

var enabled := true

var _udp := PacketPeerUDP.new()
var _listening := false
var _phones: Dictionary = {}  # ip -> state dictionary
var _jammed_player := -1
var _overlay: CanvasLayer
var _card: Label
var _card_sub: Label
var _debug: Label
var _card_timer := 0.0
var _rate_t := 0.0
var _pc_ip := ""
var _qr_box: VBoxContainer
var _qr: TextureRect
var _qr_url := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	if OS.has_feature("phone_host_off") or OS.has_feature("web"):
		return  # a browser build can't host: mouse and gamepads only
	start()
	GunInput.paused_click.connect(_on_paused_click)


func start(port := SaucerProto.PORT) -> bool:
	if _listening:
		return true
	var err := _udp.bind(port, "0.0.0.0")
	if err != OK:
		push_warning("PhoneHost: could not listen on UDP %d (error %d). Phones can't join." % [port, err])
		return false
	_listening = true
	_pc_ip = local_ip()
	print("PhoneHost: listening for phones on UDP port %d at %s" % [port, _pc_ip])
	return true


func stop() -> void:
	for ip in _phones:
		_send(_phones[ip], SaucerProto.simple(SaucerProto.T.BYE))
	_udp.close()
	_listening = false
	_phones.clear()


func range_y() -> float:
	return range_x * 9.0 / 16.0


func connected_count() -> int:
	var n := 0
	for ip in _phones:
		if _phones[ip].connected:
			n += 1
	return n


func get_phone(player_id: int) -> Dictionary:
	for ip in _phones:
		if _phones[ip].player == player_id:
			return _phones[ip]
	return {}


## Haptics and (later) walkie-talkie voice lines on one player's phone.
func notify(player_id: int, ev: int, arg := 0) -> void:
	var ph := get_phone(player_id)
	if not ph.is_empty() and ph.connected:
		_send(ph, SaucerProto.encode_event(ev, arg))


func notify_all(ev: int, arg := 0) -> void:
	for ip in _phones:
		if _phones[ip].connected:
			_send(_phones[ip], SaucerProto.encode_event(ev, arg))


# --- Main loop --------------------------------------------------------------

func _process(delta: float) -> void:
	if _listening:
		_poll()
	var now := _now()
	for ip in _phones.keys():
		var ph: Dictionary = _phones[ip]
		if ph.connected and now - ph.last_seen > TIMEOUT:
			_on_phone_dropped(ph)
		elif not ph.connected and now - ph.last_seen > FORGET_AFTER:
			_phones.erase(ip)
			continue
		if ph.connected:
			var w := 1.0 - exp(-smoothing_rate * delta)
			ph.aim = (ph.aim as Vector2).lerp(ph.target, w)
			GunInput.set_aim_uv(ph.player, ph.aim)

	_rate_t += delta
	if _rate_t >= 1.0:
		for ip in _phones:
			var ph: Dictionary = _phones[ip]
			ph.rate = ph.packets_window / _rate_t
			ph.packets_window = 0
		_rate_t = 0.0

	if _card_timer > 0.0:
		_card_timer -= delta
		if _card_timer <= 0.0 and _jammed_player < 0:
			_set_card("", "")
	_update_debug()


func _poll() -> void:
	while _udp.get_available_packet_count() > 0:
		var pkt := _udp.get_packet()
		var ip := _udp.get_packet_ip()
		var port := _udp.get_packet_port()
		match SaucerProto.type_of(pkt):
			SaucerProto.T.DISCOVER:
				_udp.set_dest_address(ip, port)
				_udp.put_packet(SaucerProto.with_text(SaucerProto.T.HOST, "Not One of Us"))
			SaucerProto.T.HELLO:
				_on_hello(ip, port, SaucerProto.text_of(pkt))
			SaucerProto.T.INPUT:
				_on_input(ip, port, SaucerProto.decode_input(pkt))
			SaucerProto.T.PING:
				var ph := _touch(ip, port)
				if not ph.is_empty():
					_send(ph, SaucerProto.encode_time(SaucerProto.T.PONG, SaucerProto.decode_time(pkt)))
			SaucerProto.T.BYE:
				_on_bye(ip)
			SaucerProto.T.PAUSE:
				_on_pause_button(ip)
			SaucerProto.T.NOTE:
				_on_note(ip, pkt)


## A phone's PAUSE button: the pause menu (ui/pause_menu.gd) listens.
signal pause_pressed(player_id: int)


func _on_pause_button(ip: String) -> void:
	if _phones.has(ip) and _phones[ip].connected:
		pause_pressed.emit(_phones[ip].player)


## A playtest note typed on a phone (kind is SaucerProto.NoteKind). The pause
## menu (ui/pause_menu.gd) listens.
signal note_packet(player_id: int, kind: int, text: String)


func _on_note(ip: String, pkt: PackedByteArray) -> void:
	if _phones.has(ip) and _phones[ip].connected:
		note_packet.emit(_phones[ip].player, SaucerProto.note_kind(pkt), SaucerProto.note_text(pkt))


## Closed the app (or the browser tab) on purpose: free the seat, no jammed card.
func _on_bye(ip: String) -> void:
	if _phones.has(ip):
		var ph: Dictionary = _phones[ip]
		_phones.erase(ip)
		print("PhoneHost: player %d left" % (ph.player + 1))
		GunInput.set_ducking(ph.player, false)
		phone_left.emit(ph.player)
		phone_quit.emit(ph.player)
		if _jammed_player == ph.player:
			_unjam()


# --- Browser phones (net/web_host.gd) --------------------------------------------
# Same packets as Saucer Remote, carried over a WebSocket. `key` ("ws:N")
# stands in for the phone's IP address.

func web_packet(key: String, pkt: PackedByteArray) -> void:
	if not enabled:
		return
	match SaucerProto.type_of(pkt):
		SaucerProto.T.HELLO:
			_on_hello(key, 0, SaucerProto.text_of(pkt))
		SaucerProto.T.INPUT:
			_on_input(key, 0, SaucerProto.decode_input(pkt))
		SaucerProto.T.PING:
			var ph := _touch(key, 0)
			if not ph.is_empty():
				_send(ph, SaucerProto.encode_time(SaucerProto.T.PONG, SaucerProto.decode_time(pkt)))
		SaucerProto.T.BYE:
			_on_bye(key)
		SaucerProto.T.PAUSE:
			_on_pause_button(key)
		SaucerProto.T.NOTE:
			_on_note(key, pkt)


## The page's connection closed without a goodbye: treat it like lost signal.
func web_gone(key: String) -> void:
	if _phones.has(key) and _phones[key].connected:
		_phones[key].last_seen = -100.0  # times out on the next frame


func _on_hello(ip: String, port: int, device_name: String) -> void:
	var ph: Dictionary = _phones.get(ip, {})
	if ph.is_empty():
		var slot := _free_slot()
		if slot < 0:
			print("PhoneHost: %s tried to join but both seats are taken" % ip)
			return
		ph = {
			"ip": ip, "port": port, "player": slot, "name": device_name,
			"connected": false, "last_seen": _now(), "calibrated": false,
			"fire_count": -1, "reload_count": -1, "recenter_count": -1,
			"target": GunInput.CENTER, "aim": GunInput.CENTER,
			"rtt_ms": 0, "rate": 0.0, "packets_window": 0,
			"last_seq": -1, "received": 0, "lost": 0,
			"recentered_at": _now(),
		}
		_phones[ip] = ph
	ph.port = port
	ph.name = device_name
	ph.last_seen = _now()
	_send(ph, SaucerProto.encode_welcome(ph.player, PLAYER_COLORS[ph.player], range_x, range_y()))
	if not ph.connected:
		_mark_connected(ph, true)


func _on_input(ip: String, port: int, d: Dictionary) -> void:
	if d.is_empty():
		return
	var ph := _touch(ip, port)
	if ph.is_empty():
		return
	ph.packets_window += 1
	ph.received += 1

	# Out-of-order packets are simply dropped; count gaps as loss.
	if ph.last_seq >= 0:
		var gap: int = (d.seq - ph.last_seq) & 0xFFFF
		if gap == 0 or gap > 0x8000:
			return
		ph.lost += gap - 1
	ph.last_seq = d.seq
	ph.rtt_ms = d.rtt_ms

	ph.target = Vector2(0.5 + d.yaw * aim_scale / range_x, 0.5 + d.pitch * aim_scale / range_y()).clamp(Vector2.ZERO, Vector2.ONE)

	GunInput.set_auto_reload(ph.player, (d.flags & SaucerProto.FLAG_MANUAL_RELOAD) == 0)
	GunInput.set_ducking(ph.player, (d.flags & SaucerProto.FLAG_DUCKING) != 0)
	var calibrated: bool = (d.flags & SaucerProto.FLAG_CALIBRATED) != 0
	if calibrated and not ph.calibrated:
		ph.calibrated = true
		ph.aim = ph.target
		_flash_card("PLAYER %d READY" % (ph.player + 1), "Trust no one.", 1.5)
		phone_calibrated.emit(ph.player)
	elif not calibrated and ph.calibrated:
		ph.calibrated = false

	if ph.recenter_count >= 0 and d.recenter_count != ph.recenter_count:
		ph.recentered_at = _now()
		ph.aim = ph.target
		recentered.emit(ph.player)
	ph.recenter_count = d.recenter_count

	# First packet just syncs the counters; later ones fire the difference.
	if ph.fire_count >= 0:
		for i in mini(SaucerProto.counter_steps(ph.fire_count, d.fire_count), 4):
			GunInput.set_aim_uv(ph.player, ph.target)
			GunInput.press_fire(ph.player)
		if SaucerProto.counter_steps(ph.reload_count, d.reload_count) > 0:
			GunInput.press_reload(ph.player)
	ph.fire_count = d.fire_count
	ph.reload_count = d.reload_count


## Updates last-seen for a known phone, reconnecting it if it had dropped.
func _touch(ip: String, port: int) -> Dictionary:
	if not _phones.has(ip):
		return {}
	var ph: Dictionary = _phones[ip]
	ph.port = port
	ph.last_seen = _now()
	if not ph.connected:
		_mark_connected(ph, false)
	return ph


func _mark_connected(ph: Dictionary, fresh_join: bool) -> void:
	ph.connected = true
	ph.last_seq = -1
	if _jammed_player == ph.player:
		_unjam()
	if fresh_join or not ph.calibrated:
		_flash_card("PLAYER %d JOINED" % (ph.player + 1), "Point your phone at the screen and pull the trigger", 0.0 if not ph.calibrated else 2.0)
	print("PhoneHost: player %d joined from %s (%s)" % [ph.player + 1, ph.ip, ph.name])
	phone_joined.emit(ph.player, ph.name)


func _on_phone_dropped(ph: Dictionary) -> void:
	if not ph.connected:
		return
	ph.connected = false
	ph.fire_count = -1
	ph.reload_count = -1
	GunInput.set_ducking(ph.player, false)
	print("PhoneHost: player %d's phone went quiet" % (ph.player + 1))
	phone_left.emit(ph.player)
	if pause_on_drop and _jammed_player < 0 and get_tree().current_scene != null:
		_jammed_player = ph.player
		get_tree().paused = true
		_set_card("SIGNAL LOST", "Player %d's phone lost the signal.\nOpen the Saucer Remote app to reconnect - or click to keep going." % (ph.player + 1))


func _unjam() -> void:
	_jammed_player = -1
	get_tree().paused = false
	_set_card("", "")


func _on_paused_click(_player_id: int) -> void:
	if _jammed_player >= 0:
		# Forget the missing phone and carry on with the mouse.
		var gone := _jammed_player
		for ip in _phones.keys():
			if _phones[ip].player == gone:
				_phones.erase(ip)
		_unjam()
		phone_quit.emit(gone)


func _free_slot() -> int:
	for slot in MAX_PLAYERS:
		var taken := false
		for ip in _phones:
			if _phones[ip].player == slot:
				taken = true
		if not taken:
			return slot
	return -1


func _send(ph: Dictionary, pkt: PackedByteArray) -> void:
	if String(ph.ip).begins_with("ws:"):
		if has_node("/root/WebHost"):
			get_node("/root/WebHost").send(ph.ip, pkt)
		return
	if String(ph.ip).begins_with("relay:"):
		if has_node("/root/RelayHost"):
			get_node("/root/RelayHost").send(ph.ip, pkt)
		return
	_udp.set_dest_address(ph.ip, ph.port)
	_udp.put_packet(pkt)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- Overlay ----------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		show_debug = not show_debug


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 20
	add_child(_overlay)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(root)

	_card = _label(76)
	_card.anchor_left = 0.05
	_card.anchor_right = 0.95
	_card.anchor_top = 0.55
	_card.anchor_bottom = 0.68
	root.add_child(_card)
	_card_sub = _label(38)
	_card_sub.anchor_left = 0.05
	_card_sub.anchor_right = 0.95
	_card_sub.anchor_top = 0.68
	_card_sub.anchor_bottom = 0.85
	_card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_card_sub)

	# Scan to join from any phone's browser (net/web_host.gd).
	_qr_box = VBoxContainer.new()
	_qr_box.anchor_left = 1.0
	_qr_box.anchor_right = 1.0
	_qr_box.anchor_top = 1.0
	_qr_box.anchor_bottom = 1.0
	_qr_box.offset_left = -236
	_qr_box.offset_top = -300
	_qr_box.offset_right = -24
	_qr_box.offset_bottom = -24
	_qr_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qr_box.visible = false
	root.add_child(_qr_box)
	var qlabel := _label(18)
	qlabel.text = "SCAN TO JOIN"
	_qr_box.add_child(qlabel)
	_qr = TextureRect.new()
	_qr.custom_minimum_size = Vector2(212, 212)
	_qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_qr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qr_box.add_child(_qr)

	_debug = _label(24)
	_debug.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_debug.anchor_left = 0.3
	_debug.anchor_right = 0.7
	_debug.anchor_top = 0.87
	_debug.anchor_bottom = 0.96
	root.add_child(_debug)


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l


func _set_card(title: String, sub: String) -> void:
	_card.text = title
	_card_sub.text = sub
	_card_timer = 0.0


## Shows a card; hold 0 keeps it up until replaced.
func _flash_card(title: String, sub: String, hold: float) -> void:
	if _jammed_player >= 0:
		return
	_set_card(title, sub)
	_card_timer = hold


## This PC's Wi-Fi/LAN address, to type into the phone if discovery fails.
func pc_address() -> String:
	return _pc_ip


func local_ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10."):
			return a
	for a in IP.get_local_addresses():
		if a.begins_with("172.") and a.count(".") == 3:
			return a
	return "unknown"


func _update_debug() -> void:
	var web: Node = get_node_or_null("/root/WebHost")
	var relay: Node = get_node_or_null("/root/RelayHost")
	if relay != null and relay.is_up():
		web = relay  # the web version: phones join through the online relay
	var web_on: bool = web != null and (web == relay or web.listening)
	# On the title screen, or paused mid-night (so a friend can join without
	# a big code sitting on the screen while you play).
	var in_night: bool = get_tree().current_scene is ReelDirector and not get_tree().paused
	var want_qr: bool = web_on and connected_count() < MAX_PLAYERS and _jammed_player < 0 and not in_night
	_qr_box.visible = want_qr
	if want_qr and _qr_url != web.url():
		_qr_url = web.url()
		var img := QR.image(_qr_url, 6, 3)
		if img:
			_qr.texture = ImageTexture.create_from_image(img)
	if connected_count() == 0 and _listening and _jammed_player < 0 and show_join_hint:
		_debug.text = "Phones: open Saucer Remote on the same Wi-Fi, or scan the code  ·  %s" % (web.url() if web_on else "This PC: %s" % _pc_ip)
		return
	if not show_debug or _phones.is_empty():
		_debug.text = ""
		return
	var lines: PackedStringArray = []
	for ip in _phones:
		var ph: Dictionary = _phones[ip]
		if not ph.connected:
			lines.append("P%d  - no signal -" % (ph.player + 1))
			continue
		var total: int = ph.received + ph.lost
		var loss: float = 100.0 * ph.lost / total if total > 0 else 0.0
		lines.append("P%d  ping %d ms  ·  %d pkt/s  ·  loss %.1f%%" % [ph.player + 1, ph.rtt_ms, roundi(ph.rate), loss])
	_debug.text = "\n".join(lines)
