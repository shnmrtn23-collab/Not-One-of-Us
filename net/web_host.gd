extends Node
## The "anyone" controller: any phone's web browser, no app to install.
## Serves net/web/controller.html over HTTPS on port 47880 (a self-signed
## certificate made on first run, so the browser asks once to trust it -
## phones only share motion data with secure pages), and talks to the page
## over a WebSocket on the same port. Browser phones join PhoneHost like
## Saucer Remote phones do, speaking the same packets (net/saucer_proto.gd).
##
## The game shows a QR code for https://<this machine>:47880 while nobody
## has joined (PhoneHost's overlay).

const PORT := 47880
const KEY_PATH := "user://web_controller.key"
const CERT_PATH := "user://web_controller.crt"
const WS_GUID := "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

var listening := false
var tls_on := true
var _server := TCPServer.new()
var _tls: TLSOptions
var _conns: Array[Dictionary] = []
var _next_id := 1
var _port := PORT


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web") or OS.has_feature("phone_host_off"):
		return
	start()


func start(port := PORT, use_tls := true) -> bool:
	if listening:
		return true
	tls_on = use_tls
	_port = port
	if tls_on:
		_tls = _make_tls()
		if _tls == null:
			tls_on = false
	var err := _server.listen(port, "*")
	if err != OK:
		push_warning("WebHost: could not listen on %d (error %d). Browser phones can't join." % [port, err])
		return false
	listening = true
	print("WebHost: browser controller at %s" % url())
	return true


func stop() -> void:
	for c in _conns:
		(c.raw as StreamPeerTCP).disconnect_from_host()
	_conns.clear()
	_server.stop()
	listening = false


## What a phone opens (also what the QR code says).
func url() -> String:
	var ip := "localhost"
	if has_node("/root/PhoneHost"):
		var a: String = PhoneHost.local_ip()
		if a != "unknown":
			ip = a
	return "%s://%s:%d" % ["https" if tls_on else "http", ip, _port]


func send(key: String, pkt: PackedByteArray) -> void:
	for c in _conns:
		if c.key == key and c.mode == "ws":
			_ws_send(c, pkt, 2)


func _process(_delta: float) -> void:
	if not listening:
		return
	while _server.is_connection_available():
		var tcp := _server.take_connection()
		var c := {"raw": tcp, "io": tcp, "mode": "handshake" if tls_on else "http", "buf": PackedByteArray(),
			"key": "ws:%d" % _next_id, "born": Time.get_ticks_msec()}
		_next_id += 1
		if tls_on:
			var tls := StreamPeerTLS.new()
			if tls.accept_stream(tcp, _tls) != OK:
				tcp.disconnect_from_host()
				continue
			c.io = tls
		_conns.append(c)
	for c in _conns.duplicate():
		_poll(c)


func _poll(c: Dictionary) -> void:
	var raw := c.raw as StreamPeerTCP
	raw.poll()
	if c.io is StreamPeerTLS:
		(c.io as StreamPeerTLS).poll()
		var st := (c.io as StreamPeerTLS).get_status()
		if st == StreamPeerTLS.STATUS_HANDSHAKING:
			if Time.get_ticks_msec() - int(c.born) > 10000:
				_drop(c)
			return
		if st != StreamPeerTLS.STATUS_CONNECTED:
			_drop(c)  # the phone said no to the certificate, or hung up
			return
		if c.mode == "handshake":
			c.mode = "http"
	elif raw.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_drop(c)
		return
	var io: StreamPeer = c.io
	# TLS only knows what's waiting once it tries a read, so always try.
	for i in 16:
		var got := io.get_partial_data(4096)
		if got[0] != OK or (got[1] as PackedByteArray).is_empty():
			break
		c.buf = (c.buf as PackedByteArray) + (got[1] as PackedByteArray)  # packed arrays copy: reassign
	match c.mode:
		"http":
			_http(c)
		"ws":
			_ws_read(c)


# --- HTTP ---------------------------------------------------------------------

func _http(c: Dictionary) -> void:
	var text := (c.buf as PackedByteArray).get_string_from_utf8()
	var end := text.find("\r\n\r\n")
	if end < 0:
		if (c.buf as PackedByteArray).size() > 16384:
			_drop(c)
		return
	var lines := text.substr(0, end).split("\r\n")
	var first := lines[0].split(" ")
	var path := first[1] if first.size() > 1 else "/"
	var headers := {}
	for i in range(1, lines.size()):
		var at := lines[i].find(":")
		if at > 0:
			headers[lines[i].substr(0, at).strip_edges().to_lower()] = lines[i].substr(at + 1).strip_edges()
	c.buf = PackedByteArray()
	if path.begins_with("/ws") and String(headers.get("upgrade", "")).to_lower() == "websocket":
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_SHA1)
		hc.update((String(headers.get("sec-websocket-key", "")) + WS_GUID).to_utf8_buffer())
		var accept := Marshalls.raw_to_base64(hc.finish())
		_write(c, ("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: %s\r\n\r\n" % accept).to_utf8_buffer())
		c.mode = "ws"
		return
	if path == "/" or path.begins_with("/?") or path.begins_with("/index"):
		var body := WebPage.HTML.to_utf8_buffer()
		_write(c, ("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % body.size()).to_utf8_buffer() + body)
	else:
		_write(c, "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer())
	c.mode = "closing"
	get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void: _drop(c))


func _write(c: Dictionary, data: PackedByteArray) -> void:
	(c.io as StreamPeer).put_data(data)


# --- WebSocket frames (RFC 6455): phones send masked frames, we send plain ones.

func _ws_read(c: Dictionary) -> void:
	while true:
		var b: PackedByteArray = c.buf
		if b.size() < 2:
			return
		var op := b[0] & 0x0F
		var masked := (b[1] & 0x80) != 0
		var len := b[1] & 0x7F
		var at := 2
		if len == 126:
			if b.size() < 4:
				return
			len = (b[2] << 8) | b[3]
			at = 4
		elif len == 127:
			if b.size() < 10:
				return
			len = 0
			for i in 8:
				len = (len << 8) | b[2 + i]
			at = 10
		var mask := PackedByteArray()
		if masked:
			if b.size() < at + 4:
				return
			mask = b.slice(at, at + 4)
			at += 4
		if b.size() < at + len:
			return
		var payload := b.slice(at, at + len)
		if masked:
			for i in payload.size():
				payload[i] ^= mask[i % 4]
		c.buf = b.slice(at + len)
		match op:
			1, 2:
				_on_message(c, payload)
			8:
				_ws_send(c, PackedByteArray(), 8)
				_drop(c)
				return
			9:
				_ws_send(c, payload, 10)


func _ws_send(c: Dictionary, payload: PackedByteArray, op: int) -> void:
	var head := PackedByteArray([0x80 | op])
	var n := payload.size()
	if n < 126:
		head.append(n)
	elif n < 65536:
		head.append_array([126, n >> 8, n & 0xFF])
	else:
		head.append(127)
		for i in range(7, -1, -1):
			head.append((n >> (i * 8)) & 0xFF)
	_write(c, head + payload)


func _on_message(c: Dictionary, payload: PackedByteArray) -> void:
	if has_node("/root/PhoneHost"):
		PhoneHost.web_packet(c.key, payload)


func _drop(c: Dictionary) -> void:
	if not _conns.has(c):
		return
	_conns.erase(c)
	(c.raw as StreamPeerTCP).disconnect_from_host()
	if c.mode == "ws" and has_node("/root/PhoneHost"):
		PhoneHost.web_gone(c.key)


# --- Certificate ----------------------------------------------------------------

func _make_tls() -> TLSOptions:
	var crypto := Crypto.new()
	var key := CryptoKey.new()
	var cert := X509Certificate.new()
	var have := FileAccess.file_exists(KEY_PATH) and FileAccess.file_exists(CERT_PATH)
	if not have or key.load(KEY_PATH) != OK or cert.load(CERT_PATH) != OK:
		key = crypto.generate_rsa(2048)
		cert = crypto.generate_self_signed_certificate(key, "CN=Not One of Us,O=Cotton Hollow,C=US", "20260101000000", "20360101000000")
		if key == null or cert == null:
			push_warning("WebHost: couldn't make a certificate; serving plain http (no motion aiming).")
			return null
		key.save(KEY_PATH)
		cert.save(CERT_PATH)
	return TLSOptions.server(key, cert)
