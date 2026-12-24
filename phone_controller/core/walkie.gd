class_name Walkie
extends Node
## Dr. Cross on the walkie-talkie: plays short radio lines on the phone.
## Rules from the design: short lines, rate-limited, several takes rotated so
## nothing repeats back-to-back, and never the only place important info is.
##
## To record your own: drop WAVs named <line>_<take>.wav into res://voice/
## (e.g. reload_0.wav, reload_1.wav) and re-export the app.

## Seconds before the same line can play again.
const COOLDOWN := {
	"reload": 2.5, "bullseye": 6.0, "hurt": 3.0, "dynamite": 4.0,
	"aim_head": 10.0, "hang_on": 2.0, "look_out": 4.0, "ready": 5.0,
}
## These cut off whatever is playing.
const URGENT := ["dynamite", "hang_on", "look_out"]

## 0..1, from the Settings slider. 0 = off.
var volume := 0.8

var _player: AudioStreamPlayer
var _takes: Dictionary = {}     # name -> Array[AudioStream]
var _last_take: Dictionary = {}  # name -> index
var _last_time: Dictionary = {}  # name -> seconds


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)
	for line in SaucerProto.VOICE_NAMES:
		var takes: Array[AudioStream] = []
		for i in 8:
			var path := "res://voice/%s_%d.wav" % [line, i]
			if not ResourceLoader.exists(path):
				break
			takes.append(load(path))
		_takes[line] = takes


func say_id(id: int) -> void:
	if id >= 0 and id < SaucerProto.VOICE_NAMES.size():
		say(SaucerProto.VOICE_NAMES[id])


## Returns true if the line actually played.
func say(line: String, chance := 1.0) -> bool:
	if volume <= 0.01 or not _takes.has(line) or _takes[line].is_empty():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_time.get(line, -100.0)) < float(COOLDOWN.get(line, 3.0)):
		return false
	if _player.playing and not line in URGENT:
		return false
	if randf() > chance:
		return false
	var takes: Array = _takes[line]
	var i := randi() % takes.size()
	if takes.size() > 1 and i == _last_take.get(line, -1):
		i = (i + 1) % takes.size()  # never the same take twice in a row
	_last_take[line] = i
	_last_time[line] = now
	_player.stream = takes[i]
	_player.volume_db = linear_to_db(volume)
	_player.play()
	return true


func is_talking() -> bool:
	return _player.playing
