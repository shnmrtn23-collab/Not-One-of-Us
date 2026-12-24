extends Node
## Pretends to be phones over loopback UDP and checks PhoneHost end to end:
## discovery, join, aim mapping, lost-packet-safe presses, ping, haptic
## events, a second player seat, and the "projector jammed" pause.
##   godot --headless res://tests/phone_host_test.tscn

var _failures := 0
var _fires := 0
var _reloads := 0
var _phone := PacketPeerUDP.new()
var _seq := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GunInput.fire_pressed.connect(func(p: int) -> void: if p == 0: _fires += 1)
	GunInput.reload_pressed.connect(func(p: int) -> void: if p == 0: _reloads += 1)
	await _run()
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	_phone.bind(0, "127.0.0.1")
	_phone.set_dest_address("127.0.0.1", SaucerProto.PORT)

	_phone.put_packet(SaucerProto.simple(SaucerProto.T.DISCOVER))
	var host := await _expect(SaucerProto.T.HOST)
	_check(not host.is_empty() and SaucerProto.text_of(host).contains("Not One of Us"), "host answers discovery")

	_phone.put_packet(SaucerProto.with_text(SaucerProto.T.HELLO, "Test Phone"))
	var w := SaucerProto.decode_welcome(await _expect(SaucerProto.T.WELCOME))
	_check(not w.is_empty() and w.player == 0, "first phone gets player 1's seat")

	var rx: float = PhoneHost.range_x
	await _stream(0.3, rx / 4.0, 0.0, 0, 0)
	var uv := GunInput.get_aim_uv(0)
	_check(absf(uv.x - 0.75) < 0.02 and absf(uv.y - 0.5) < 0.02, "yaw of a quarter range lands at 75%% across (%.3f, %.3f)" % [uv.x, uv.y])
	_check(PhoneHost.get_phone(0).calibrated, "calibrated flag reaches the PC")

	# Fire counter jumps 0 -> 2 (as if a packet was lost): both shots count.
	await _stream(0.1, 0.0, 0.0, 2, 1)
	_check(_fires == 2, "lost packet still delivers every shot (%d of 2)" % _fires)
	_check(_reloads == 1, "reload counter delivers a reload")
	await _stream(0.1, 0.0, 0.0, 2, 1)
	_check(_fires == 2, "repeated packets don't double-fire")
	await _stream(0.1, 0.0, 0.0, 2, 1, SaucerProto.FLAG_DUCKING)
	_check(GunInput.is_ducking(0), "phone pointed at the floor ducks player 1")
	await _stream(0.1, 0.0, 0.0, 2, 1)
	_check(not GunInput.is_ducking(0), "raising the phone pops player 1 back up")

	_phone.put_packet(SaucerProto.encode_time(SaucerProto.T.PING, 12345))
	var pong := await _expect(SaucerProto.T.PONG)
	_check(SaucerProto.decode_time(pong) == 12345, "ping is echoed for round-trip timing")

	PhoneHost.notify(0, SaucerProto.Ev.HURT)
	var ev := await _expect(SaucerProto.T.EVENT)
	_check(ev.size() >= 5 and ev[3] == SaucerProto.Ev.HURT, "hurt event reaches the phone for haptics")

	var p2 := PacketPeerUDP.new()
	p2.bind(0, "127.0.0.2")
	p2.set_dest_address("127.0.0.1", SaucerProto.PORT)
	p2.put_packet(SaucerProto.with_text(SaucerProto.T.HELLO, "Second Phone"))
	await get_tree().create_timer(0.2).timeout
	var w2 := {}
	while p2.get_available_packet_count() > 0:
		var pk := p2.get_packet()
		if SaucerProto.type_of(pk) == SaucerProto.T.WELCOME:
			w2 = SaucerProto.decode_welcome(pk)
	_check(not w2.is_empty() and w2.player == 1, "second phone gets player 2's seat")
	p2.put_packet(SaucerProto.simple(SaucerProto.T.BYE))

	# Go quiet: game should pause on the jammed card, then resume.
	await get_tree().create_timer(2.0).timeout
	_check(get_tree().paused, "silent phone pauses the game (projector jammed)")
	await _stream(0.2, 0.0, 0.0, 2, 1)
	_check(not get_tree().paused, "phone coming back un-pauses the game")
	_check(_fires == 2, "reconnect doesn't replay old shots (%d)" % _fires)

	# Drop again, then click with the mouse to carry on without the phone.
	await get_tree().create_timer(2.0).timeout
	var was_paused := get_tree().paused
	GunInput.press_fire(0)
	_check(was_paused and not get_tree().paused and PhoneHost.get_phone(0).is_empty(), "clicking on the jammed card continues without the phone")
	_check(_fires == 2, "that click doesn't also fire a shot")


func _stream(seconds: float, yaw: float, pitch: float, fire: int, reload: int, extra_flags := 0) -> void:
	var t := 0.0
	while t < seconds:
		_seq += 1
		_phone.put_packet(SaucerProto.encode_input({
			"player": 0, "seq": _seq, "fire_count": fire, "reload_count": reload,
			"yaw": yaw, "pitch": pitch, "rtt_ms": 5,
			"flags": SaucerProto.FLAG_CALIBRATED | extra_flags, "recenter_count": 1}))
		await get_tree().process_frame
		t += get_process_delta_time()
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(type: int, timeout := 1.0) -> PackedByteArray:
	var t := 0.0
	while t < timeout:
		while _phone.get_available_packet_count() > 0:
			var pkt := _phone.get_packet()
			if SaucerProto.type_of(pkt) == type:
				return pkt
		await get_tree().process_frame
		t += get_process_delta_time()
	return PackedByteArray()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
