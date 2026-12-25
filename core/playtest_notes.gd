class_name PlaytestNotes
extends RefCounted
## Playtest notes: pause, type what's wrong, and it's filed with where you
## were. Run from the Godot editor, notes go in the project's
## playtest_notes/ folder (so Claude can read them straight off the PC);
## in an exported build they go in user://playtest_notes/.
##
## Each note is a screenshot (taken the moment you paused, before the menu
## covered it) plus an entry in notes.md:
##   ## 2026-12-25 21:04 - Night 3: THE CREEK, 214 m of 633 (34%)
##   the hound clipped through the bridge rail
##   score 1250 · wave 4 · 1 player · from the phone · shot: 2026-12-25_210412_n3.png

const EDITOR_DIR := "res://playtest_notes"
const GAME_DIR := "user://playtest_notes"

## The frame on screen when the pause started (set by PauseMenu.open()).
static var shot: Image
## Tests write somewhere else.
static var dir_override := ""


static func folder() -> String:
	if dir_override != "":
		return dir_override
	return EDITOR_DIR if OS.has_feature("editor") else GAME_DIR


## Remember what was on screen right now (call before any menu is drawn).
static func grab(vp: Viewport) -> void:
	shot = null
	if vp == null or DisplayServer.get_name() == "headless":
		return  # (no pictures without a renderer)
	var tex := vp.get_texture()
	shot = tex.get_image() if tex else null


## Where the player is, as a short line: "Night 3: THE CREEK, 214 m of 633 (34%)".
static func where(director: Node) -> String:
	var r := director as ReelDirector
	if r == null:
		var cs := director.get_tree().current_scene if director and director.is_inside_tree() else null
		return "Scene %s" % (cs.scene_file_path.get_file() if cs else "?")
	var n := r.night()
	var title := ""
	if n >= 1 and n <= Save.NIGHTS.size():
		title = ": " + str(Save.NIGHTS[n - 1][1])
	var at := r.runner.progress if r.runner else 0.0
	var length := r.runner.get_length() if r.runner else 0.0
	var pct := roundi(100.0 * at / length) if length > 0.0 else 0
	return "Night %d%s, %d m of %d (%d%%)" % [n, title, roundi(at), roundi(length), pct]


## File a note. Returns its number (1, 2, 3...) or -1 if nothing was written.
static func save(text: String, director: Node, source := "keyboard") -> int:
	text = text.strip_edges()
	if text == "":
		return -1
	var dir := folder()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var t := Time.get_datetime_dict_from_system()
	var stamp := "%04d-%02d-%02d_%02d%02d%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var r := director as ReelDirector
	var tag := "_n%d" % r.night() if r else ""
	var shot_name := ""
	if shot:
		shot_name = stamp + tag + ".png"
		var img := shot.duplicate() as Image
		if img.get_width() > 1280:
			img.resize(1280, roundi(1280.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
		img.save_png(dir + "/" + shot_name)
	var facts: Array[String] = []
	if r:
		facts.append("score %d" % r.score)
		if r._waiting_wave >= 0:
			facts.append("holding for wave %d" % r._waiting_wave)
	if director and director.has_node("/root/PhoneHost"):
		var phones: int = director.get_node("/root/PhoneHost").connected_count()
		facts.append("%d phone%s" % [phones, "" if phones == 1 else "s"])
	var mods := Replay.active_mods()
	if not mods.is_empty():
		facts.append("mods: " + ", ".join(mods))
	facts.append("from the " + source)
	if shot_name != "":
		facts.append("shot: " + shot_name)
	var md := dir + "/notes.md"
	var number := count_notes() + 1
	var f: FileAccess
	if FileAccess.file_exists(md):
		f = FileAccess.open(md, FileAccess.READ_WRITE)
		f.seek_end()
	else:
		f = FileAccess.open(md, FileAccess.WRITE)
		f.store_string("# Playtest notes\n\nWritten from the pause menu (NOTE A PROBLEM). Newest at the bottom.\n")
	if f == null:
		push_warning("PlaytestNotes: can't write %s" % md)
		return -1
	var when := "%04d-%02d-%02d %02d:%02d" % [t.year, t.month, t.day, t.hour, t.minute]
	f.store_string("\n## %d. %s - %s\n%s\n\n_%s_\n" % [number, when, where(director), text, " · ".join(facts)])
	f.close()
	print("PlaytestNotes: filed note %d in %s" % [number, ProjectSettings.globalize_path(md)])
	return number


## How many notes are filed so far.
static func count_notes() -> int:
	var md := folder() + "/notes.md"
	if not FileAccess.file_exists(md):
		return 0
	var n := 0
	for line in FileAccess.get_file_as_string(md).split("\n"):
		if line.begins_with("## "):
			n += 1
	return n
