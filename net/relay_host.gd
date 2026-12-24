extends Node
## Phones for the web version. A browser game can't host, so it joins a room
## on the online relay (relay/worker.js, a free Cloudflare Worker) and the
## phones join the same room by scanning the code on screen. Packets are the
## usual ones (net/saucer_proto.gd) with the phone's room number in front.
##
## Only runs in web builds, and only once RELAY_URL is filled in (after you
## deploy the relay - see relay/README.md). Other builds use WebHost.

## Your deployed relay, e.g. "not-one-of-us-relay.yourname.workers.dev".
## Also settable as project setting "not_one_of_us/relay_host".
const RELAY_URL := ""

var room := ""
var active := false
var _ws := WebSocketPeer.new()
var _host := ""
var _open := false
var _retry_at := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_host = String(ProjectSettings.get_setting("not_one_of_us/relay_host", RELAY_URL)).strip_edges()
	if not OS.has_feature("web") or _host == "":
		return
	start(_host)


func start(host: String, room_code := "", secure := true) -> void:
	_host = host
	room = room_code if room_code != "" else _new_room()
	active = true
	_connect(secure)


func _connect(secure := true) -> void:
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 18
	_ws.connect_to_url("%s://%s/%s/host" % ["wss" if secure else "ws", _host, room])


## What phones open: the relay's controller page for this room.
func url() -> String:
	return "https://%s/%s" % [_host, room]


func is_up() -> bool:
	return active and _open


func send(key: String, pkt: PackedByteArray) -> void:
	if not _open:
		return
	var n := int(key.trim_prefix("relay:"))
	_ws.put_packet(PackedByteArray([n]) + pkt)


func _process(_delta: float) -> void:
	if not active:
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			_open = true
			while _ws.get_available_packet_count() > 0:
				var p := _ws.get_packet()
				if p.is_empty():
					continue
				var key := "relay:%d" % p[0]
				if p.size() == 1:
					PhoneHost.web_gone(key)
				else:
					PhoneHost.web_packet(key, p.slice(1))
		WebSocketPeer.STATE_CLOSED:
			_open = false
			var now := Time.get_ticks_msec() / 1000.0
			if _retry_at == 0.0:
				_retry_at = now + 3.0
			elif now >= _retry_at:
				_retry_at = 0.0
				_connect()


static func _new_room() -> String:
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ"  # no I or O: easy to read off a TV
	var out := ""
	for i in 4:
		out += letters[randi() % letters.length()]
	return out
