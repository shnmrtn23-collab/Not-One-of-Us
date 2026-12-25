class_name SaucerProto
extends RefCounted
## Wire format shared by the game (PC) and the phone controller.
## Keep this file identical in both projects.
##
## Every packet: [MAGIC, VERSION, type, ...payload]. Little-endian.
## Button presses travel as rolling counters, so a lost packet never loses
## a shot: the receiver fires once per counter step it missed.

const PORT := 47800
const MAGIC := 0x53  # "S"
const VERSION := 1

enum T {
	DISCOVER = 1,  ## phone -> broadcast/host: anyone running the drive-in?
	HOST = 2,      ## host -> phone: yes, here. payload: utf8 name
	HELLO = 3,     ## phone -> host: let me in. payload: utf8 device name
	WELCOME = 4,   ## host -> phone: player u8, r g b u8, range_x f32, range_y f32
	INPUT = 5,     ## phone -> host: see encode_input
	PING = 6,      ## phone -> host: t u32 (phone ms)
	PONG = 7,      ## host -> phone: echoes t u32
	EVENT = 8,     ## host -> phone: event u8, arg u8
	BYE = 9,       ## either way: leaving
	PAUSE = 10,    ## phone -> host: the PAUSE button (opens or closes the pause menu)
	NOTE = 11,     ## phone -> host: playtest note. kind u8 (NoteKind), then utf8 text
}

## T.NOTE kinds: the phone opened its note box (pause the game, keep the
## picture), sent the text, or gave up.
enum NoteKind { OPEN = 0, TEXT = 1, CANCEL = 2 }
const NOTE_MAX_BYTES := 1000

enum Ev { HURT = 1, KILL = 2, EMPTY = 3, PAUSE = 4, RESUME = 5, REEL_END = 6, BULLSEYE = 7, VOICE = 8, NOTE = 9 }
## Ev.NOTE arg: 1 = the TV opened its note box (show yours), 0 = it closed.

## Walkie-talkie lines the PC can ask a phone to play (EVENT VOICE, arg = id).
## The clips live in the phone app: res://voice/<name>_<take>.wav
enum Voice { RELOAD, BULLSEYE, HURT, DYNAMITE, AIM_HEAD, HANG_ON, LOOK_OUT, READY }
const VOICE_NAMES := ["reload", "bullseye", "hurt", "dynamite", "aim_head", "hang_on", "look_out", "ready"]

const FLAG_CALIBRATED := 1
const FLAG_TOUCH_AIM := 2
## Phone wants reloads to be deliberate (no auto-reload on empty).
const FLAG_MANUAL_RELOAD := 4
## Player is pointing the phone at the floor: ducked into cover.
const FLAG_DUCKING := 8


static func type_of(p: PackedByteArray) -> int:
	if p.size() < 3 or p[0] != MAGIC or p[1] != VERSION:
		return 0
	return p[2]


static func _head(t: int, payload_size: int) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(3 + payload_size)
	p[0] = MAGIC
	p[1] = VERSION
	p[2] = t
	return p


static func simple(t: int) -> PackedByteArray:
	return _head(t, 0)


static func with_text(t: int, text: String) -> PackedByteArray:
	var p := _head(t, 0)
	p.append_array(text.to_utf8_buffer().slice(0, 64))
	return p


static func text_of(p: PackedByteArray) -> String:
	return p.slice(3).get_string_from_utf8()


static func encode_note(kind: int, text := "") -> PackedByteArray:
	var p := _head(T.NOTE, 1)
	p[3] = kind
	p.append_array(text.to_utf8_buffer().slice(0, NOTE_MAX_BYTES))
	return p


static func note_kind(p: PackedByteArray) -> int:
	return p[3] if p.size() > 3 else NoteKind.CANCEL


static func note_text(p: PackedByteArray) -> String:
	return p.slice(4).get_string_from_utf8()


# --- WELCOME ----------------------------------------------------------------

static func encode_welcome(player: int, color: Color, range_x: float, range_y: float) -> PackedByteArray:
	var p := _head(T.WELCOME, 12)
	p[3] = player
	p[4] = color.r8
	p[5] = color.g8
	p[6] = color.b8
	p.encode_float(7, range_x)
	p.encode_float(11, range_y)
	return p


static func decode_welcome(p: PackedByteArray) -> Dictionary:
	if p.size() < 15:
		return {}
	return {
		"player": p[3],
		"color": Color8(p[4], p[5], p[6]),
		"range_x": p.decode_float(7),
		"range_y": p.decode_float(11),
	}


# --- INPUT ------------------------------------------------------------------
# player u8 | seq u16 | fire_count u8 | reload_count u8 | yaw f32 | pitch f32
# | rtt_ms u16 | flags u8 | recenter_count u8
# yaw: degrees, + is right. pitch: degrees, + is down. 0,0 = screen center.

static func encode_input(d: Dictionary) -> PackedByteArray:
	var p := _head(T.INPUT, 17)
	p[3] = d.player
	p.encode_u16(4, d.seq & 0xFFFF)
	p[6] = d.fire_count & 0xFF
	p[7] = d.reload_count & 0xFF
	p.encode_float(8, d.yaw)
	p.encode_float(12, d.pitch)
	p.encode_u16(16, clampi(d.rtt_ms, 0, 0xFFFF))
	p[18] = d.flags
	p[19] = d.recenter_count & 0xFF
	return p


static func decode_input(p: PackedByteArray) -> Dictionary:
	if p.size() < 20:
		return {}
	return {
		"player": p[3],
		"seq": p.decode_u16(4),
		"fire_count": p[6],
		"reload_count": p[7],
		"yaw": p.decode_float(8),
		"pitch": p.decode_float(12),
		"rtt_ms": p.decode_u16(16),
		"flags": p[18],
		"recenter_count": p[19],
	}


# --- PING / PONG / EVENT ----------------------------------------------------

static func encode_time(t: int, ms: int) -> PackedByteArray:
	var p := _head(t, 4)
	p.encode_u32(3, ms & 0xFFFFFFFF)
	return p


static func decode_time(p: PackedByteArray) -> int:
	return p.decode_u32(3) if p.size() >= 7 else -1


static func encode_event(ev: int, arg := 0) -> PackedByteArray:
	var p := _head(T.EVENT, 2)
	p[3] = ev
	p[4] = arg
	return p


## How many presses a rolling u8 counter moved by (0..255).
static func counter_steps(old: int, new: int) -> int:
	return (new - old) & 0xFF
