class_name RailEvent
extends Node
## One beat on a reel's timeline. Put these under the reel's Timeline node;
## each fires when the rail passes at_distance (meters along the path),
## after an optional delay.

enum Kind {
	SPAWN_WAVE,       ## Spawn every EnemySpawner with this wave; keep moving.
	STOP_UNTIL_CLEAR, ## Stop, spawn the wave, resume when it is all dead.
	LOOK_AT,          ## Turn the camera toward look_target.
	LOOK_RESET,       ## Turn the camera back to face along the rail.
	SET_SPEED,        ## Change rail speed (m/s).
	END,              ## End of reel.
	SAY,              ## A line of dialogue (subtitle + radio crackle).
	CALL,             ## Call call_method on the node at call_target.
	BRANCH,           ## Fork: take the reel's alt_curve if the shortcut was opened.
}

enum Route { BOTH, LONG, SHORT }

@export var at_distance := 0.0
## Which route this beat belongs to (reels with a fork). BOTH plays either way.
@export var route: Route = Route.BOTH
## BOTH beats after the fork: distance along the shortcut route (-1 = same).
@export var alt_distance := -1.0
@export var kind: Kind = Kind.SPAWN_WAVE
## Seconds to wait after the rail reaches at_distance (the rail keeps moving).
@export var delay := 0.0
@export var wave := 0
@export var look_target: NodePath
@export var speed := 5.0
## STOP_UNTIL_CLEAR only: stay stopped at least this long.
@export var min_hold := 0.0
@export_group("Dialogue")
@export var speaker := ""
@export_multiline var text := ""
## Seconds the line stays up (0 = based on length).
@export var duration := 0.0
## Plays the radio squelch (the scientist talks over the truck radio).
@export var radio := false
## Drop the line if it has to wait longer than this behind other lines.
@export var max_wait := 3.5
## Also play this walkie-talkie line on every phone (-1 = none).
## 0 reload, 1 bullseye, 2 hurt, 3 dynamite, 4 aim_head, 5 hang_on, 6 look_out, 7 ready
@export var phone_voice := -1
## Any kind: a sound from the movie that plays when this beat fires (Sfx key).
@export var play_sound := ""
@export var sound_db := 0.0
@export_group("Call")
@export var call_target: NodePath
@export var call_method := ""
