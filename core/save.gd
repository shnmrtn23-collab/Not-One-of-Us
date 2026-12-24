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
	"master": 1.0, "music": 0.8, "voice": 1.0, "effects": 1.0, "ambience": 1.0,
	"subtitles": true, "shake": true, "aim": 1.0, "difficulty": 1,
}
## Arcade: all nine nights in one run, one running score, a medal a night.
## Medal by the night's stars: 4 GOLD, 3 SILVER, 2 BRONZE, 1 none.
const MEDALS := ["", "", "BRONZE", "SILVER", "GOLD"]
const ARCADE_CONTINUE_COST := 1000
## The run in progress (not saved): {"score", "night", "medals"}; empty when
## no run is on.
var arcade := {}
## Best finished run: {"score": int, "medals": Array}
var arcade_best := {"score": 0, "medals": []}
## The story so far: which familiar faces you saved (mabel, pastor, dill,
## hollis), which Dr. Cross you let in ("real"/"copy") and which June you
## freed. Endings seen are kept for the Gazette.
var story := {"faces": {}, "cross": "", "june": "", "endings": []}
## Replay extras (core/replay.gd): June's keepsakes found, challenge ribbons,
## Night 5's routes driven, modifiers switched on, and the high-score tables.
var extras := _fresh_extras()


static func _fresh_extras() -> Dictionary:
	return {"keepsakes": [], "ribbons": [], "routes": {}, "mods": [], "scores": {}}


func find_keepsake(n: int) -> void:
	if not (extras.keepsakes as Array).has(n):
		extras.keepsakes.append(n)
		save_file()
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
	for b in ["Music", "Voice", "Effects", "Ambience"]:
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


func new_story() -> void:
	var seen: Array = story.get("endings", [])
	story = {"faces": {}, "cross": "", "june": "", "endings": seen}
	save_file()


func set_face(face: String, saved: bool) -> void:
	(story.faces as Dictionary)[face] = saved
	save_file()


func set_choice(which: String, value: String) -> void:
	story[which] = value
	save_file()


func saw_ending(ending: String) -> void:
	if not (story.endings as Array).has(ending):
		(story.endings as Array).append(ending)
	save_file()


## The Gazette page for a night is in your hands once you've earned silver
## or better on it.
func gazette_unlocked(n: int) -> bool:
	return int(best.get(n, {}).get("stars", 0)) >= 3


func start_arcade() -> void:
	arcade = {"score": 0, "night": 1, "medals": []}


func end_arcade() -> void:
	arcade = {}


## True while an arcade run is on and this is the night it's up to.
func arcade_on(path: String) -> bool:
	return not arcade.is_empty() and int(arcade.night) == night_number(path)


func medal_for(stars: int) -> String:
	return MEDALS[clampi(stars, 0, 4)]


## An arcade night was survived. Returns {"medal", "final", "new_best"}.
func arcade_night_done(path: String, score: int, stars: int) -> Dictionary:
	var n := night_number(path)
	var medal := medal_for(stars)
	arcade.score = score
	(arcade.medals as Array).append(medal)
	arcade.night = n + 1
	var out := {"medal": medal, "final": n >= NIGHTS.size(), "new_best": false}
	if out.final:
		if score > int(arcade_best.score):
			arcade_best = {"score": score, "medals": (arcade.medals as Array).duplicate()}
			out.new_best = true
			save_file()
	return out


func medal_count(medals: Array, kind: String) -> int:
	return medals.count(kind)


func has_progress() -> bool:
	return unlocked > 1 or not best.is_empty()


func reset_progress() -> void:
	unlocked = 1
	current = 1
	best = {}
	story = {"faces": {}, "cross": "", "june": "", "endings": []}
	extras = _fresh_extras()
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
	_bus_volume("Ambience", settings.ambience)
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
	var st = cf.get_value("story", "state", story)
	if st is Dictionary and st.has("faces"):
		story = st
		for k in ["cross", "june"]:
			if not story.has(k):
				story[k] = ""
		if not story.has("endings"):
			story["endings"] = []
	var ex = cf.get_value("extras", "state", {})
	extras = _fresh_extras()
	if ex is Dictionary:
		for k in extras:
			if ex.has(k) and typeof(ex[k]) == typeof(extras[k]):
				extras[k] = ex[k]
	var ab = cf.get_value("arcade", "best", arcade_best)
	if ab is Dictionary and ab.has("score"):
		arcade_best = ab


func save_file() -> void:
	if not persist:
		return
	var cf := ConfigFile.new()
	cf.set_value("progress", "unlocked", unlocked)
	cf.set_value("progress", "current", current)
	cf.set_value("progress", "best", best)
	cf.set_value("arcade", "best", arcade_best)
	cf.set_value("story", "state", story)
	cf.set_value("extras", "state", extras)
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(PATH)
