class_name RemoteClient
extends Node
## Finds the drive-in on the Wi-Fi and streams input to it.
## Broadcasts DISCOVER until a PC answers (or uses a typed-in IP), joins with
## HELLO, then sends INPUT 60 times a second plus a PING twice a second.

signal connected(info: Dictionary)
signal disconnected
signal event_received(ev: int, arg: int)

const SEND_RATE := 60.0
const LOST_AFTER := 2.0

var manual_ip := ""
var device_name := "Phone"
var online := false
var player := -1
var color := Color(0.5, 0.5, 0.5)
var host_ip := ""
## Round-trip time: median of the last ~1 second of pings (steady number).
var rtt_ms := 0
## Spread between fast and slow pings (90th minus 10th percentile).
var jitter_ms := 0
## Diagnostics shown on the phone screen.
var searches_sent := 0
var replies := 0
var packets_sent := 0

## Filled in by the UI every frame.
var fire_count := 0
var reload_count := 0
var recenter_count := 0
var yaw := 0.0
var pitch := 0.0
var flags := 0

var _udp := PacketPeerUDP.new()
var _host_port := SaucerProto.PORT
var _seq := 0
var _last_heard := 0.0
var _discover_t := 0.0
var _send_t := 0.0
var _ping_t := 0.0
var _rtts: Array[int] = []


func _ready() -> void:
	var err := _udp.bind(0, "0.0.0.0")
	if err != OK:
		push_warning("RemoteClient: could not open a UDP socket (%d)" % err)
	_udp.set_broadcast_enabled(true)


func _process(delta: float) -> void:
	_poll()
	if not online:
		_discover_t -= delta
		if _discover_t <= 0.0:
			_discover_t = 0.5
			_discover()
		return

	if _now() - _last_heard > LOST_AFTER:
		online = false
		disconnected.emit()
		return

	_send_t += delta
	if _send_t >= 1.0 / SEND_RATE:
		_send_t = fmod(_send_t, 1.0 / SEND_RATE)
		_send_input()
	_ping_t -= delta
	if _ping_t <= 0.0:
		# 30 pings a second: steadier stats, and the constant two-way traffic
		# helps stop phone Wi-Fi power saving from batching packets.
		_ping_t = 1.0 / 30.0
		_send(SaucerProto.encode_time(SaucerProto.T.PING, Time.get_ticks_msec()))


## This phone's Wi-Fi address, for the diagnostics line.
static func local_ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and a.count(".") == 3 and int(a.split(".")[1]) >= 16 and int(a.split(".")[1]) <= 31):
			return a
	return "unknown"


## Send now (used for presses so they don't wait for the next tick).
func flush() -> void:
	if online:
		_send_input()


## The PAUSE button: the PC opens (or closes) its pause menu.
func pause() -> void:
	_send(SaucerProto.simple(SaucerProto.T.PAUSE))


## Playtest note: kind is SaucerProto.NoteKind (OPEN pauses the game).
func note(kind: int, text := "") -> void:
	_send(SaucerProto.encode_note(kind, text))


func leave() -> void:
	if online:
		_send(SaucerProto.simple(SaucerProto.T.BYE))
	online = false


func _discover() -> void:
	var pkt := SaucerProto.simple(SaucerProto.T.DISCOVER)
	var targets: PackedStringArray = []
	if manual_ip.strip_edges() != "":
		targets.append(manual_ip.strip_edges())
	else:
		targets.append("255.255.255.255")
		if host_ip != "":
			targets.append(host_ip)
	searches_sent += 1
	for ip in targets:
		_udp.set_dest_address(ip, SaucerProto.PORT)
		_udp.put_packet(pkt)


func _poll() -> void:
	while _udp.get_available_packet_count() > 0:
		var pkt := _udp.get_packet()
		var ip := _udp.get_packet_ip()
		var port := _udp.get_packet_port()
		if SaucerProto.type_of(pkt) != 0:
			replies += 1
		match SaucerProto.type_of(pkt):
			SaucerProto.T.HOST:
				if not online:
					host_ip = ip
					_host_port = port
					_send(SaucerProto.with_text(SaucerProto.T.HELLO, device_name))
			SaucerProto.T.WELCOME:
				var info := SaucerProto.decode_welcome(pkt)
				if info.is_empty():
					continue
				host_ip = ip
				_host_port = port
				player = info.player
				color = info.color
				_last_heard = _now()
				if not online:
					online = true
					connected.emit(info)
			SaucerProto.T.PONG:
				if ip == host_ip:
					_last_heard = _now()
					var sent := SaucerProto.decode_time(pkt)
					if sent >= 0:
						_add_rtt((Time.get_ticks_msec() - sent) & 0xFFFFFFFF)
			SaucerProto.T.EVENT:
				if ip == host_ip and pkt.size() >= 5:
					_last_heard = _now()
					event_received.emit(pkt[3], pkt[4])
			SaucerProto.T.BYE:
				if ip == host_ip and online:
					online = false
					disconnected.emit()


func _add_rtt(ms: int) -> void:
	if ms > 5000:
		return
	_rtts.append(ms)
	if _rtts.size() > 30:
		_rtts.pop_front()
	var sorted := _rtts.duplicate()
	sorted.sort()
	var n := sorted.size()
	rtt_ms = sorted[n / 2]
	jitter_ms = sorted[mini(n - 1, n * 9 / 10)] - sorted[n / 10]


func _send_input() -> void:
	packets_sent += 1
	_seq = (_seq + 1) & 0xFFFF
	_send(SaucerProto.encode_input({
		"player": maxi(player, 0), "seq": _seq,
		"fire_count": fire_count, "reload_count": reload_count,
		"yaw": yaw, "pitch": pitch, "rtt_ms": rtt_ms,
		"flags": flags, "recenter_count": recenter_count,
	}))


func _send(pkt: PackedByteArray) -> void:
	if host_ip == "":
		return
	_udp.set_dest_address(host_ip, _host_port)
	_udp.put_packet(pkt)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
