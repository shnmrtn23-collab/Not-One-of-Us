extends Node
## Sfx (autoload): fire-and-forget sounds plus the music and projector loops.
##
## Buses (default_bus_layout.tres):
##   Movie - everything "in the film" (weevils, music, stings) through a
##           tinny 1950s filter. The color finale will bypass it.
##   SFX   - the players' guns and big explosions, full and punchy.

const SOUNDS := {
	"shot": preload("res://audio/shot.wav"),
	"reload": preload("res://audio/reload.wav"),
	"empty": preload("res://audio/empty.wav"),
	"hit": preload("res://audio/hit.wav"),
	"squelch": preload("res://audio/squelch.wav"),
	"chitter": preload("res://audio/chitter.wav"),
	"hurt": preload("res://audio/hurt.wav"),
	"boom": preload("res://audio/boom.wav"),
	"radio": preload("res://audio/radio.wav"),
	"burn": preload("res://audio/burn.wav"),
	"ping": preload("res://audio/ping.wav"),
	"whoosh": preload("res://audio/whoosh.wav"),
	"bell": preload("res://audio/bell.wav"),
	"chain": preload("res://audio/chain.wav"),
	"glass": preload("res://audio/glass.wav"),
	"zap": preload("res://audio/zap.wav"),
	"creak": preload("res://audio/creak.wav"),
	"horn": preload("res://audio/horn.wav"),
	"calliope": preload("res://audio/calliope.wav"),
	"crowd": preload("res://audio/crowd.wav"),
	"spit": preload("res://audio/spit.wav"),
	"splat": preload("res://audio/splat.wav"),
	"buzz": preload("res://audio/buzz.wav"),
	"lift": preload("res://audio/lift.wav"),
	"rush": preload("res://audio/rush.wav"),
	"scream": preload("res://audio/scream.wav"),
	"hum_real": preload("res://audio/hum_real.wav"),
	"hum_wrong": preload("res://audio/hum_wrong.wav"),
	"phone_ring": preload("res://audio/phone_ring.wav"),
	"breath": preload("res://audio/breath.wav"),
	# Night critters, played far off by scenery/ambient_life.gd (tools/make_ambience.py).
	"dog_far": preload("res://audio/dog_far.wav"),
	"owl": preload("res://audio/owl.wav"),
	"whippoorwill": preload("res://audio/whippoorwill.wav"),
	"bullfrog": preload("res://audio/bullfrog.wav"),
	"screech": preload("res://audio/screech.wav"),
}
const LOOPS := {
	"theme": preload("res://audio/theme.wav"),
	"projector": preload("res://audio/projector.wav"),
	"night": preload("res://audio/night.wav"),
	"midway": preload("res://audio/midway.wav"),
	"m_farm": preload("res://audio/m_farm.wav"),
	"m_creek": preload("res://audio/m_creek.wav"),
	"m_town": preload("res://audio/m_town.wav"),
	"m_mill": preload("res://audio/m_mill.wav"),
	"m_fair": preload("res://audio/m_fair.wav"),
	"m_bunker": preload("res://audio/m_bunker.wav"),
	"m_ship": preload("res://audio/m_ship.wav"),
	"boss": preload("res://audio/boss.wav"),
	"radio_static": preload("res://audio/radio_static.wav"),
	# Night beds (tools/make_ambience.py).
	"amb_field": preload("res://audio/amb_field.wav"),
	"amb_creek": preload("res://audio/amb_creek.wav"),
	"amb_woods": preload("res://audio/amb_woods.wav"),
	"amb_town": preload("res://audio/amb_town.wav"),
}
## Every spoken line, packed in one bank (see tools/make_voices.py).
const VOICE_BANK := "res://audio/voice/voices.ogg"  # Ogg Vorbis: ~8 MB instead of ~60
const VOICE_INDEX := "res://audio/voice/voices.json"
const POOL_SIZE := 16

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _projector: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _voice_bank: AudioStream
var _voice_index := {}
var _voice_serial := 0
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for key in LOOPS:
		var wav := LOOPS[key] as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	_music = _loop_player("Music")
	if AudioServer.get_bus_index("Music") >= 0:
		_music.bus = "Music"
	_projector = _loop_player("Projector")
	_ambience = _loop_player("Ambience")
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
	add_child(_voice)
	if ResourceLoader.exists(VOICE_BANK) and FileAccess.file_exists(VOICE_INDEX):
		_voice_bank = load(VOICE_BANK)
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(VOICE_INDEX))
		if parsed is Dictionary:
			_voice_index = parsed


## Plays a one-shot. Pitch varies a little each time so repeats don't drone.
func play(sound: String, volume_db := 0.0, bus := "SFX", pitch_var := 0.06) -> void:
	if not SOUNDS.has(sound):
		push_warning("Sfx: no sound named %s" % sound)
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.set_meta("bark", 0)
	p.stream = SOUNDS[sound]
	p.volume_db = volume_db
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Master"
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


## A sound from inside the movie (tinny filter).
func movie(sound: String, volume_db := 0.0) -> void:
	play(sound, volume_db, "Effects" if AudioServer.get_bus_index("Effects") >= 0 else "Movie")


## Real music dropped into audio/music/ replaces a placeholder loop:
## audio/music/m_farm.ogg (or .mp3 / .wav) plays instead of audio/m_farm.wav.
## See audio/music/README.md for the free tracks picked for each slot.
const MUSIC_DIR := "res://audio/music/"
var _overrides := {}


func music_override(loop: String) -> AudioStream:
	if _overrides.has(loop):
		return _overrides[loop]
	var found: AudioStream = null
	for ext in ["ogg", "mp3", "wav"]:
		var path: String = MUSIC_DIR + loop + "." + ext
		if ResourceLoader.exists(path):
			found = load(path)
			if found is AudioStreamOggVorbis or found is AudioStreamMP3:
				found.loop = true
			elif found is AudioStreamWAV:
				(found as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				(found as AudioStreamWAV).loop_end = int((found as AudioStreamWAV).get_length() * (found as AudioStreamWAV).mix_rate)
			break
	_overrides[loop] = found
	return found


## Start a music loop (crossfades if something else is playing).
func play_music(loop := "theme", volume_db := -8.0) -> void:
	if not LOOPS.has(loop):
		loop = "theme"
	var stream: AudioStream = music_override(loop)
	if stream == null:
		stream = LOOPS[loop]
	if _music.playing and _music.stream == stream:
		_music.volume_db = volume_db
		return
	if _music_tween:
		_music_tween.kill()
	if not _music.playing:
		_music.stream = stream
		_music.volume_db = volume_db
		_music.play()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", -50.0, 0.7)
	_music_tween.tween_callback(func() -> void:
		_music.stream = stream
		_music.play())
	_music_tween.tween_property(_music, "volume_db", volume_db, 0.6)


func current_music() -> String:
	for k in LOOPS:
		if LOOPS[k] == _music.stream:
			return k
	return ""


func stop_music() -> void:
	_music.stop()


## The drive-in projector hum is gone (Not One of Us has no movie framing).
## Kept so old calls are harmless.
func set_projector(on: bool, volume_db := -14.0) -> void:
	_projector.stop()
	return
	_projector.stream = LOOPS["projector"]
	_projector.volume_db = volume_db
	if on and not _projector.playing:
		_projector.play()
	elif not on:
		_projector.stop()


## Background loop for a reel (crickets at night...). "" stops it.
func set_ambience(loop: String, volume_db := -12.0) -> void:
	if loop == "" or not LOOPS.has(loop):
		_ambience.stop()
		return
	_ambience.stream = LOOPS[loop]
	_ambience.volume_db = volume_db
	if not _ambience.playing:
		_ambience.play()


# --- Voices -------------------------------------------------------------------

static func voice_key(speaker: String, text: String) -> String:
	return (speaker + "|" + text).md5_text().substr(0, 12)


func has_voice(speaker: String, text: String) -> bool:
	return _voice_index.has(voice_key(speaker, text))


## Speak a line of dialogue (one at a time; a new line cuts the last one off).
## Returns how long it runs, or 0 if this line has no recording.
func voice(speaker: String, text: String, volume_db := 0.0) -> float:
	var clip: Variant = _voice_index.get(voice_key(speaker, text))
	if clip == null or _voice_bank == null:
		return 0.0
	_voice_serial += 1
	var serial := _voice_serial
	_voice.stream = _voice_bank
	_voice.volume_db = volume_db
	_voice.play(clip[0])
	var len_s: float = clip[1]
	get_tree().create_timer(len_s + 0.02, true, false, true).timeout.connect(func() -> void:
		if serial == _voice_serial:
			_voice.stop())
	return len_s


func stop_voice() -> void:
	_voice_serial += 1
	_voice.stop()


func is_speaking() -> bool:
	return _voice.playing


## A short shout that can overlap dialogue (townsfolk yelling for help).
func bark(speaker: String, text: String, volume_db := -2.0) -> float:
	var clip: Variant = _voice_index.get(voice_key(speaker, text))
	if clip == null or _voice_bank == null:
		return 0.0
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = _voice_bank
	p.volume_db = volume_db
	p.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
	p.pitch_scale = 1.0
	p.play(clip[0])
	var tag := randi()
	p.set_meta("bark", tag)
	get_tree().create_timer(float(clip[1]) + 0.02, true, false, true).timeout.connect(func() -> void:
		if p.get_meta("bark", 0) == tag and p.stream == _voice_bank:
			p.stop())
	return clip[1]


func _loop_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = "Movie" if AudioServer.get_bus_index("Movie") >= 0 else "Master"
	if node_name in ["Ambience", "Projector"] and AudioServer.get_bus_index("Ambience") >= 0:
		p.bus = "Ambience"  # its own slider in Settings
	add_child(p)
	return p
