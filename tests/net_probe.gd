extends Node
## Network + drift probe: leave the phone lying still and calibrated, and this
## logs ping and how far the aim wanders over 4 minutes (no human aiming).
##   godot res://tests/net_probe.tscn

const SECONDS := 240.0
var _start := -1.0
var _origin := Vector2.ZERO
var _rtts: Array[int] = []
var _drift_at := {}
var _next := 0.0
var _lost0 := 0
var _seq0 := 0
var _label: Label


func _log(line: String) -> void:
	print(line)
	var f := FileAccess.open("res://tests/probe_result.txt", FileAccess.READ_WRITE if FileAccess.file_exists("res://tests/probe_result.txt") else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(line)
		f.close()


func _ready() -> void:
	var f := FileAccess.open("res://tests/probe_result.txt", FileAccess.WRITE)
	if f:
		f.close()
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 32)
	_label.position = Vector2(60, 60)
	add_child(_label)
	_log("PROBE: waiting for phone to join and calibrate")
	PhoneHost.recentered.connect(func(_p: int) -> void:
		if _start >= 0.0:
			_log("PROBE: recentered - restarting the clock")
		_start = -1.0
		_rtts.clear()
		_drift_at.clear())


func _process(_d: float) -> void:
	var ph := PhoneHost.get_phone(0)
	var now := Time.get_ticks_msec() / 1000.0
	if ph.is_empty() or not ph.connected or not ph.calibrated:
		_label.text = "Probe: waiting for the phone..."
		if _start >= 0.0:
			_log("PROBE: phone dropped at %.0fs" % (now - _start))
			_start = -1.0
		return
	if _start < 0.0:
		_start = now
		_origin = ph.target
		_lost0 = ph.lost
		_seq0 = ph.last_seq
		_next = now
		_log("PROBE: started, origin %s" % _origin)
	var t := now - _start
	if now >= _next:
		_next += 0.5
		_rtts.append(int(ph.rtt_ms))
	var off: Vector2 = ph.target - _origin
	var pct := Vector2(off.x, off.y * 9.0 / 16.0).length() * 100.0
	for mark in [30, 60, 120, 180, 240]:
		if t >= mark and not _drift_at.has(mark):
			_drift_at[mark] = pct
			_log("PROBE: t=%ds drift %.2f%% of screen width, ping now %d ms" % [mark, pct, ph.rtt_ms])
	_label.text = "Probe running: %ds / %ds\nDrift %.2f%%   Ping %d ms" % [t, SECONDS, pct, ph.rtt_ms]
	if t >= SECONDS:
		_report(ph)
		set_process(false)
		_label.text += "\nDONE - results saved"


func _report(ph: Dictionary) -> void:
	var s := _rtts.duplicate()
	s.sort()
	var n := s.size()
	var med: int = s[int(n * 0.5)]
	var p90: int = s[mini(n - 1, int(n * 0.9))]
	var jit := 0.0
	for i in range(1, _rtts.size()):
		jit += absf(_rtts[i] - _rtts[i - 1])
	jit /= maxf(1.0, _rtts.size() - 1)
	var sent: int = (ph.last_seq - _seq0) & 0xFFFF
	var loss := 100.0 * float(ph.lost - _lost0) / maxf(1.0, float(sent))
	_log("PROBE RESULT: ping median %d ms, p90 %d ms, min %d, max %d, avg jitter %.1f ms, loss %.2f%% (%d packets)" % [med, p90, s[0], s[n - 1], jit, loss, sent])
	_log("PROBE RESULT: drift %s" % str(_drift_at))
