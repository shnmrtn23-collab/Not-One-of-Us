extends Node
## Web version's phones: the game joins a room on the relay (relay/worker.js),
## a phone joins the same room, and packets flow both ways.
## Needs the relay running locally:  cd relay && npx wrangler dev --port 8787
##   godot --headless res://tests/relay_test.tscn

var _failures := 0


func _ready() -> void:
	RelayHost.start("127.0.0.1:8787", "TEST", false)
	var until := Time.get_ticks_msec() + 8000
	while not RelayHost.is_up() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	_check(RelayHost.is_up(), "the game opens room %s on the relay" % RelayHost.room)
	_check(RelayHost.url().ends_with("/TEST"), "the QR code points phones at %s" % RelayHost.url())

	var ws := WebSocketPeer.new()
	ws.connect_to_url("ws://127.0.0.1:8787/TEST/ws")
	until = Time.get_ticks_msec() + 8000
	while ws.get_ready_state() != WebSocketPeer.STATE_OPEN and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		ws.poll()
	_check(ws.get_ready_state() == WebSocketPeer.STATE_OPEN, "a phone joins the room")
	ws.put_packet(SaucerProto.with_text(SaucerProto.T.HELLO, "iPhone (relay)"))
	var welcome := {}
	until = Time.get_ticks_msec() + 5000
	while welcome.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		ws.poll()
		while ws.get_available_packet_count() > 0:
			var p := ws.get_packet()
			if SaucerProto.type_of(p) == SaucerProto.T.WELCOME:
				welcome = SaucerProto.decode_welcome(p)
	_check(not welcome.is_empty() and PhoneHost.connected_count() == 1, "the phone takes a seat and gets its welcome through the relay")
	var fires := [0]
	GunInput.fire_pressed.connect(func(_p: int) -> void: fires[0] += 1)
	var d := {"player": 0, "seq": 1, "fire_count": 1, "reload_count": 0, "yaw": -8.5, "pitch": 0.0, "rtt_ms": 40, "flags": SaucerProto.FLAG_CALIBRATED, "recenter_count": 0}
	for i in 10:
		d.seq = i + 1
		if i == 5:
			d.fire_count = 2
		ws.put_packet(SaucerProto.encode_input(d))
		await get_tree().process_frame
		ws.poll()
	for i in 30:
		await get_tree().process_frame
		ws.poll()
	var uv := GunInput.get_aim_uv(0)
	_check(uv.x < 0.3 and fires[0] == 1, "aim and trigger arrive (%.2f, %d shot)" % [uv.x, fires[0]])
	ws.close()
	until = Time.get_ticks_msec() + 6000
	while PhoneHost.connected_count() > 0 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		ws.poll()
	_check(PhoneHost.connected_count() == 0, "a phone that closes its page leaves the game")
	print("DONE failures=%d" % _failures)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
