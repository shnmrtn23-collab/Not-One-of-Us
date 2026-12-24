extends Node
## Browser controller (net/web_host.gd): the page over HTTPS, a phone joining
## over a WebSocket, aim and trigger reaching GunInput, and the QR code.
##   godot --headless res://tests/web_host_test.tscn

var _failures := 0
const PORT := 47911


func _ready() -> void:
	WebHost.stop()
	_check(WebHost.start(PORT), "the game serves the controller page (HTTPS, self-signed)")
	_check(FileAccess.file_exists(WebHost.CERT_PATH), "its certificate is kept, so phones only trust it once")

	# The page.
	var tcp := StreamPeerTCP.new()
	tcp.connect_to_host("127.0.0.1", PORT)
	var tls := StreamPeerTLS.new()
	var sent := false
	var page := PackedByteArray()
	var until := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		tcp.poll()
		if tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED and tls.get_status() == StreamPeerTLS.STATUS_DISCONNECTED and not sent:
			tls.connect_to_stream(tcp, "localhost", TLSOptions.client_unsafe())
		tls.poll()
		if tls.get_status() == StreamPeerTLS.STATUS_CONNECTED:
			if not sent:
				tls.put_data("GET / HTTP/1.1\r\nHost: localhost\r\n\r\n".to_utf8_buffer())
				sent = true
			var got := tls.get_partial_data(4096)
			if got[0] == OK:
				page.append_array(got[1])
			if page.get_string_from_utf8().contains("</html>"):
				break
	var html := page.get_string_from_utf8()
	_check(html.begins_with("HTTP/1.1 200") and html.contains("JOIN THE GAME"), "a phone's browser gets the controller page (%d bytes)" % page.size())

	# A phone joins over the WebSocket.
	var ws := WebSocketPeer.new()
	ws.connect_to_url("wss://127.0.0.1:%d/ws" % PORT, TLSOptions.client_unsafe())
	until = Time.get_ticks_msec() + 8000
	while ws.get_ready_state() != WebSocketPeer.STATE_OPEN and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		ws.poll()
	_check(ws.get_ready_state() == WebSocketPeer.STATE_OPEN, "the page's WebSocket opens")
	var joined := [-1]
	PhoneHost.phone_joined.connect(func(pid: int, _n: String) -> void: joined[0] = pid)
	ws.put_packet(SaucerProto.with_text(SaucerProto.T.HELLO, "Pixel (browser)"))
	var welcome := {}
	until = Time.get_ticks_msec() + 4000
	while welcome.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		ws.poll()
		while ws.get_available_packet_count() > 0:
			var p := ws.get_packet()
			if SaucerProto.type_of(p) == SaucerProto.T.WELCOME:
				welcome = SaucerProto.decode_welcome(p)
	_check(joined[0] == 0 and not welcome.is_empty(), "the browser phone takes player 1's seat and gets its welcome")

	var fires := [0]
	GunInput.fire_pressed.connect(func(_p: int) -> void: fires[0] += 1)
	var d := {"player": 0, "seq": 1, "fire_count": 5, "reload_count": 0, "yaw": 0.0, "pitch": 0.0, "rtt_ms": 20, "flags": SaucerProto.FLAG_CALIBRATED, "recenter_count": 0}
	for i in 12:
		d.seq = i + 1
		d.yaw = 8.5  # a quarter screen to the right
		if i == 6:
			d.fire_count = 6
		ws.put_packet(SaucerProto.encode_input(d))
		await get_tree().process_frame
		ws.poll()
	for i in 20:
		await get_tree().process_frame
		ws.poll()
	var uv := GunInput.get_aim_uv(0)
	_check(uv.x > 0.7 and absf(uv.y - 0.5) < 0.05, "tilting the phone moves the crosshair (%.2f, %.2f)" % [uv.x, uv.y])
	_check(fires[0] == 1, "tapping FIRE shoots once (%d)" % fires[0])

	var paused := [-1]
	PhoneHost.pause_pressed.connect(func(pid: int) -> void: paused[0] = pid)
	ws.put_packet(SaucerProto.simple(SaucerProto.T.PAUSE))
	for i in 10:
		await get_tree().process_frame
		ws.poll()
	_check(paused[0] == 0, "the phone's PAUSE button reaches the game")

	var left := [false]
	PhoneHost.phone_quit.connect(func(_p: int) -> void: left[0] = true)
	ws.put_packet(SaucerProto.simple(SaucerProto.T.BYE))
	for i in 10:
		await get_tree().process_frame
		ws.poll()
	_check(left[0] and PhoneHost.connected_count() == 0, "closing the page frees the seat")
	ws.close()

	var img := QR.image(WebHost.url(), 4)
	_check(img != null and img.get_width() > 100, "the join QR code is drawn for %s" % WebHost.url())
	WebHost.stop()
	print("DONE failures=%d" % _failures)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
