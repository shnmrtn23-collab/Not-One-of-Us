extends Node
## Save (autoload): progress through the nine nights, best scores, and the
## settings. Stored in user://not_one_of_us.cfg. Also owns the extra audio
## buses (Music, Voice, Effects) so each can have its own volume.

const PATH := "user://not_one_of_us.cfg"
const NIGHTS := [
	["res://scenes/night_01.tscn", "THE NIGHT THEY FELL"],
	["res://scenes/night_02.tscn", "THE COTTON FIELD"],
	["res://scenes/night_03.tscn", "THE CREEK"],
	["res://scenes/night_04.tscn", "THE SHERIFF'S OFFICE"],
	["res://scenes/night_05.tscn", "MAIN STREET"],
	["res://scenes/night_06.tscn", "THE COTTON MILL"],
	["res://scenes/night_07.tscn", "THE COUNTY FAIR"],
	["res://scenes/night_08.tscn", "THE BUNKER"],
	["res://scenes/night_09.tscn", "THE MOTHERSHIP"],
]
const DIFFICULTIES := ["EASY", "NORMAL", "HARD"]

## Highest night you can start (1-based).
var unlocked := 1
## Night you were last on (1-based) - what CONTINUE starts.
var current := 1
## night number -> {"score": int, "stars": int}
var best := {}
var settings := {
	"master": 1.0, "music": 0.8, "voice": 1.0, "effects": 1.0,
	"subtitles": true, "shake": true, "aim": 1.0, "difficulty": 1,
}
## Tests set this so they never read or write the player's real save.
var persist := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	if DisplayServer.get_name() == "headless":
		persist = false  # test runs start fresh and leave no trace
	if persist:
		load_file()
	apply_settings()


func _make_buses() -> void:
	var movie := "Movie" if AudioServer.get_bus_index("Movie") >= 0 else "Master"
	for b in ["Music", "Voice", "Effects"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, movie)


func night_number(path: String) -> int:
	for i in NIGHTS.size():
		if NIGHTS[i][0] == path:
			return i + 1
	return 0


func night_path(n: int) -> String:
	return NIGHTS[clampi(n, 1, NIGHTS.size()) - 1][0]


func night_name(n: int) -> String:
	return NIGHTS[clampi(n, 1, NIGHTS.size()) - 1][1]


## A night has begun: CONTINUE comes back here.
func started(path: String) -> void:
	var n := night_number(path)
	if n == 0:
		return
	current = n
	unlocked = maxi(unlocked, n)
	save_file()


## A night was survived: keep the best score and open the next one.
func record(path: String, score: int, stars: int) -> void:
	var n := night_number(path)
	if n == 0:
		return
	var b: Dictionary = best.get(n, {"score": 0, "stars": 0})
	b.score = maxi(int(b.score), score)
	b.stars = maxi(int(b.stars), stars)
	best[n] = b
	if n < NIGHTS.size():
		unlocked = maxi(unlocked, n + 1)
		current = n + 1
	save_file()


func has_progress() -> bool:
	return unlocked > 1 or not best.is_empty()


func reset_progress() -> void:
	unlocked = 1
	current = 1
	best = {}
	save_file()


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	apply_settings()
	save_file()


func difficulty() -> int:
	return int(settings.get("difficulty", 1))


func apply_settings() -> void:
	_bus_volume("Master", settings.master)
	_bus_volume("Music", settings.music)
	_bus_volume("Voice", settings.voice)
	_bus_volume("Effects", settings.effects)
	_bus_volume("SFX", settings.effects)
	var ph := get_node_or_null("/root/PhoneHost")
	if ph and "aim_scale" in ph:
		ph.aim_scale = float(settings.aim)


func _bus_volume(bus: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(i, linear <= 0.001)


func load_file() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	unlocked = clampi(int(cf.get_value("progress", "unlocked", 1)), 1, NIGHTS.size())
	current = clampi(int(cf.get_value("progress", "current", 1)), 1, unlocked)
	var b = cf.get_value("progress", "best", {})
	best = {}
	if b is Dictionary:
		for k in b:
			best[int(k)] = b[k]
	for k in settings:
		settings[k] = cf.get_value("settings", k, settings[k])


func save_file() -> void:
	if not persist:
		return
	var cf := ConfigFile.new()
	cf.set_value("progress", "unlocked", unlocked)
	cf.set_value("progress", "current", current)
	cf.set_value("progress", "best", best)
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(PATH)
