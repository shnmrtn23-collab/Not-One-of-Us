class_name Story
extends RefCounted
## Not One of Us - the story's words in one place: the radio intermissions,
## the copy of Dr. Cross's rewrites, the endings and the Gazette.
## See the Claude Doc "Not One of Us: Story" for the plan behind them.
##
## Every spoken line is written as say("SPEAKER", "text"...) so
## tools/make_voices.py finds and records it.

## Speakers shown under a different name than their voice.
const DISPLAY := {
	"CROSS_COPY": "DR. CROSS",
	"JUNE_COPY": "JUNE",
	"OVERSEER": "THE VOICE",
	"DALE": "KCHG RADIO",
}

## A line in a radio scene. radio = played through the radio filter.
static func say(speaker: String, text: String, seconds := 0.0, radio := false) -> Dictionary:
	return {"speaker": speaker, "text": text, "seconds": seconds, "radio": radio}


## A stage direction: shown in italics, with an optional sound.
static func cue(text: String, sound := "", seconds := 2.4) -> Dictionary:
	return {"speaker": "", "text": text, "sound": sound, "seconds": seconds}


static func display_name(speaker: String) -> String:
	return DISPLAY.get(speaker, speaker)


# --- The copy of Dr. Cross ----------------------------------------------------

## When the copy is talking, these lines come out its way. Lines not listed
## keep their words, only the voice is calmer.
const COPY_SWAP := {
	"The mill trucks are parked behind the hog barn. And there are hundreds of real people in there!": "The fair is perfectly safe, Augustus. The mill trucks are behind the hog barn. Everyone is there.",
	"The big top! Folks are trapped in the big top!": "The big top. Everyone is waiting in the big top.",
	"Gus, I'm in the Civil Defense shelter under the courthouse. Forty people down here - and something's scratching in the vents.": "Augustus. I'm in the shelter under the courthouse. Everyone is here. Bring the others. It's quite safe.",
	"Gus, some of these folks came in last night... I'm not sure they're all still folks.": "Everyone down here came in Thursday night. They're all very calm.",
	"Gus! Thank the Lord! Everybody out - go, go, go!": "There you are, Augustus. Everyone out now. Calmly.",
	"This way - the emergency exit comes up by the airfield road.": "This way. The exit comes up by the airfield road. Everything's fine.",
	"This road runs out to Hatcher's airfield. Hatcher kept a crop duster.": "This road runs out to Hatcher's airfield. There is a plane there.",
	"That ship is still up there, Gus. Everything they do comes from it.": "We should all go up to the ship, Augustus. Everyone will be there.",
	"I had six lessons in 1941. You shoot - I'll fly. Hold on to something!": "I took lessons. You shoot. I'll fly. Everything's fine.",
	"It sees everything they see! Shoot it when it opens!": "Shoot it when it opens, Augustus. If you must.",
	"Civil Defense parachute, Gus! I packed it myself!": "There's a parachute, Augustus. Someone packed it.",
	"It's over, Gus. Without the ship, the pods are just... plants. Dead plants.": "It's over, Augustus. Everyone can rest now.",
}


static func copy_line(text: String) -> String:
	return COPY_SWAP.get(text, text)


# --- Radio intermissions ------------------------------------------------------

## Which scene plays after a night (or "" for none). Variants depend on what
## the player did.
static func after_night(n: int, story: Dictionary) -> String:
	match n:
		5:
			return "after_5" if story.get("faces", {}).get("mabel", false) else "after_5_alone"
		8:
			return "after_8_copy" if story.get("cross", "") == "copy" else "after_8_real"
		9:
			return "ending_" + ending_for(story)
	return "after_%d" % n if n >= 1 and n <= 7 else ""


static func ending_for(story: Dictionary) -> String:
	# A choice not made (a night skipped with night select) counts as right.
	var cross_ok: bool = story.get("cross", "") != "copy"
	var june_ok: bool = story.get("june", "") != "copy"
	if cross_ok and june_ok:
		return "dawn"
	if june_ok:
		return "augustus"
	if cross_ok:
		return "calm"
	return "not_one"


static func script(key: String, story := {}) -> Array:
	var s: Array = []
	match key:
		"opening":
			s = [
				cue("(a radio warms up; a station comes in through the static)", "radio"),
				say("DALE", "Good evening, Cotton Hollow. Folks, look up tonight. The weather bureau says we're in for a meteor shower the like of which this county's never seen.", 0.0, true),
				say("GUS", "You hear that, friend? Best seats in Georgia, right here on my porch."),
				say("GUS", "June's down at the church supper. Said she'd be home by ten. She'll be sore she missed it."),
				say("DALE", "And that's the news. Sleep tight, Cotton Hollow.", 0.0, true),
			]
		"after_1":
			s = [
				say("GUS", "It's past ten."),
				say("GUS", "She's fine. Church folks look after each other. Probably waitin' it out in the fellowship hall."),
				say("DALE", "Reports of fires near the Hatcher place. The sheriff asks folks to stay indoors and away from any fallen rocks.", 0.0, true),
				say("GUS", "Rocks. Hah."),
			]
		"after_2":
			s = [
				cue("(a farmhouse kitchen; Gus lifts the telephone)", "radio"),
				say("OPERATOR", "Number, please."),
				say("GUS", "First Baptist, Cotton Hollow. Quick as you can."),
				cue("(ringing)", "phone_ring", 3.4),
				cue("(someone picks up. Slow breathing. Nobody speaks.)", "breath", 4.2),
				cue("(click)", "radio", 1.2),
				say("GUS", "Line's bad. That's all. Line's bad."),
			]
		"after_3":
			s = [
				say("GUS", "That book in the creek. Her name's in the front. Her mama's name under it."),
				say("GUS", "She'd never leave it. Not her hymnal."),
				say("DR. CROSS", "Gus? You still there? I've got the sheriff's radio frequency. Go to his office. The Guard can be here by morning.", 0.0, true),
				say("GUS", "Then let's get the Guard."),
			]
		"after_4":
			s = [
				say("GUARD", "This is the National Guard. The situation in Franklin County is under control.", 0.0, true),
				say("GUARD", "All residents should make their way to the county fairgrounds. There is food, shelter and medical care. There is no reason to be afraid.", 0.0, true),
				say("DR. CROSS", "Gus. I've never heard a Guardsman talk like that.", 0.0, true),
				say("GUS", "Neither have I, Doc. Neither have I."),
			]
		"after_5":
			s = [
				say("MABEL", "She was helpin' me with the pies, Gus. Then the pastor came by and said, come on, June. And she went. Calm as you please."),
				say("MABEL", "June don't do anything calm. You know that."),
				say("GUS", "I know it."),
				say("DR. CROSS", "The trucks from the mill are going somewhere, Gus. Follow the trucks.", 0.0, true),
			]
		"after_5_alone":
			s = [
				say("GUS", "Mabel had her pies in the window. June was helpin'. Mabel told me so herself, Sunday last."),
				say("GUS", "Somebody saw her leave with the pastor. Calm as you please. June don't do anything calm."),
				say("DR. CROSS", "The trucks from the mill are going somewhere, Gus. Follow the trucks.", 0.0, true),
			]
		"after_6":
			s = [
				say("DR. CROSS", "Gus, the cocoons. They weren't growing copies. They were storing the originals. Which means everyone who's been taken might still be...", 0.0, true),
				say("DR. CROSS", "Hold on. Someone's at the station door.", 0.0, true),
				say("DR. CROSS", "Oh. Hello. I wasn't expecting", 0.0, true),
				cue("(static. A long silence. The dial drifts.)", "radio", 4.0),
				say("CROSS_COPY", "Sorry, Gus. Just some folks from town. Everything's fine. The fair. You should all come to the fair.", 0.0, true),
			]
		"after_7":
			s = [
				say("CROSS_COPY", "Good work tonight, Augustus.", 0.0, true),
				say("GUS", "Augustus."),
				say("CROSS_COPY", "There's a shelter under the courthouse. Bring everyone you can. It's safe there.", 0.0, true),
				say("GUS", "Friend, you watch him close when we see him. You hear me? You watch him close."),
			]
		"after_8_real":
			s = [
				say("DR. CROSS", "They had me in one of those things. I could hear it talking. Using my voice."),
				say("DR. CROSS", "The ship is over the Hatcher airstrip. There's a crop duster in the hangar. I had six lessons in 1941."),
				say("GUS", "And June?"),
				say("DR. CROSS", "If she's anywhere, Gus, she's up there."),
			]
		"after_8_copy":
			s = [
				say("CROSS_COPY", "There's a plane at the Hatcher airstrip, Augustus. I can fly it."),
				say("GUS", "Since when can you fly, Doc?"),
				say("CROSS_COPY", "I took lessons. Everything's fine."),
				say("GUS", "Keep that gun handy, friend."),
			]
		"ending_dawn":
			s = [
				cue("(birdsong; the truck radio crackles to life)", "radio"),
				say("DALE", "Good morning, Franklin County. It's a clear day, and for once that's all the news there is.", 0.0, true),
				say("GUS", "Friend. Look who's awake."),
				say("JUNE", "Gus Whitlow, you look like something the cat dragged in."),
				say("GUS", "Missed you too, June."),
				cue("(June hums. The right hymn.)", "hum_real", 5.0),
				say("DR. CROSS", "The pods are dying back all over the county. Without the ship, they're just plants."),
			] + faces(story) + [
				say("DALE", "And folks, if you see something in your field that wasn't there yesterday, call Dr. Cross.", 0.0, true),
				cue("(on the creek bank, a seed pod opens its eyes)", "chitter", 3.4),
			]
		"ending_augustus":
			s = [
				say("DALE", "Good morning, Franklin County.", 0.0, true),
				say("GUS", "We made it, June. We made it."),
				say("JUNE", "Where's Dr. Cross, Gus?"),
				say("GUS", "Walked off from the wreck. Didn't say a word."),
			] + faces(story) + [
				say("CROSS_COPY", "This is Dr. Harlan Cross at the agricultural station. Everything's fine. The crisis is over. There is no reason to be afraid.", 0.0, true),
				say("GUS", "Turn it off, June. Turn it off."),
			]
		"ending_calm":
			s = [
				say("DALE", "Good morning, Franklin County. The ship is gone.", 0.0, true),
				say("GUS", "Home, June. We're home."),
				say("JUNE_COPY", "Yes, Gus. We're home."),
				cue("(June hums. The wrong tune.)", "hum_wrong", 5.0),
			] + faces(story) + [
				say("GUS", "June? Honey, you're standin' right under the porch light."),
				say("JUNE_COPY", "I know, Gus."),
				cue("(she casts no shadow)", "", 3.0),
			]
		"ending_not_one":
			s = [
				say("DALE", "Good morning, Franklin County. Everyone is home. Everyone is calm.", 0.0, true),
				say("CROSS_COPY", "Rest, Augustus. Everything's fine."),
				say("JUNE_COPY", "Come inside, Gus."),
				say("GUS", "Friend? You've been awful quiet."),
				say("GUS", "Friend... where's your shadow?"),
				cue("(static)", "radio", 3.0),
			]
	return s


## Epilogue lines for the familiar faces, saved or lost.
static func faces(story: Dictionary) -> Array:
	var f: Dictionary = story.get("faces", {})
	var out: Array = []
	out.append(say("DALE", "Mabel's Diner reopens Monday. Pie's on the house, she says, for anyone who helped.", 0.0, true) if f.get("mabel", false) else say("DALE", "Mabel's Diner stays dark. The sign in the window still says back in five minutes.", 0.0, true))
	out.append(say("DALE", "Pastor Abernathy will lead a service of thanks Sunday morning. All are welcome.", 0.0, true) if f.get("pastor", false) else say("DALE", "The church bell rang Sunday morning. No one knows who rang it.", 0.0, true))
	out.append(say("DALE", "Mister Dill reports the morning freight ran on time. And empty.", 0.0, true) if f.get("dill", false) else say("DALE", "The rail depot is closed until a new stationmaster can be found.", 0.0, true))
	out.append(say("DALE", "Sheriff Wade Hollis says the county is safe, and he means it.", 0.0, true) if f.get("hollis", false) else say("DALE", "The sheriff's office is looking for a new deputy. And a new sheriff.", 0.0, true))
	return out


# --- Lines inside the levels that need code -----------------------------------

## Said when a familiar face reaches the truck.
const FACE_LINES := {
	"mabel": ["MABEL", "Gus! June was here - she left with the pastor. Calm as you please!"],
	"pastor": ["PASTOR", "Gus... June walked into the light. I couldn't stop her."],
	"dill": ["STATIONMASTER", "Bless you! They're shippin' folks out in them boxcars!"],
	"hollis": ["GUS", "Hollis! Get in, son - you seen my June?"],
}


static func face_lines() -> Array:
	return [
		say("MABEL", "Gus! June was here - she left with the pastor. Calm as you please!"),
		say("PASTOR", "Gus... June walked into the light. I couldn't stop her."),
		say("STATIONMASTER", "Bless you! They're shippin' folks out in them boxcars!"),
		say("GUS", "Hollis! Get in, son - you seen my June?"),
	]


## Night 8: the two Dr. Crosses.
const CROSS_CHOICE_OPEN := "Hold it... there's two of 'em. TWO Docs!"
const CROSS_CHOICE_HINT := "Friend - you're the one with the eye. Which one's him?"
const CROSS_REAL_SHOUT := "GUS! It's me!"
const CROSS_RIGHT := "Got it! Doc - get in the truck!"
const CROSS_WRONG := "Doc? ...Doc?"
const CROSS_COPY_AFTER := "I'm right here, Augustus."
const RETRY_HINT := "Not him! Look at the ground - which one's got a shadow?"
## Night 9: the two Junes.
const JUNE_CHOICE_OPEN := "June! JUNE! ...There's two of her."
const JUNE_CHOICE_HINT := "Listen to 'em, friend. June hums when she's scared. Which one's hummin' right?"
const JUNE_RIGHT := "June! I got you, honey. I got you."
const JUNE_WRONG := "Come on, June. Come on home."


static func choice_lines() -> Array:
	# Listed here so tools/make_voices.py records them.
	return [
		say("GUS", "Hold it... there's two of 'em. TWO Docs!"),
		say("GUS", "Friend - you're the one with the eye. Which one's him?"),
		say("DR. CROSS", "GUS! It's me!"),
		say("GUS", "Got it! Doc - get in the truck!"),
		say("GUS", "Doc? ...Doc?"),
		say("CROSS_COPY", "I'm right here, Augustus."),
		say("GUS", "Not him! Look at the ground - which one's got a shadow?"),
		say("GUS", "June! JUNE! ...There's two of her."),
		say("GUS", "Listen to 'em, friend. June hums when she's scared. Which one's hummin' right?"),
		say("GUS", "June! I got you, honey. I got you."),
		say("GUS", "Come on, June. Come on home."),
		say("JUNE", "Gus? Gus, is that you?"),
	]


# --- The Cotton Hollow Gazette --------------------------------------------------

## One front page per night: date, headline, lead story, classified.
const GAZETTE := [
	["Thursday, September 13, 1956", "METEOR SHOWER DAZZLES COUNTY",
		"Dozens of \"shooting stars\" were seen from the Hatcher place clear to the river on Wednesday night. Several are said to have come down in the cotton north of town. Dr. Harlan Cross of the agricultural station urges residents not to handle any fallen stones, and to report them to his office.",
		"LOST: Tabby cat, answers to Biscuit. Last seen near the cotton."],
	["Friday, September 14, 1956", "FARMERS REPORT ODD GROWTHS IN COTTON",
		"Pods \"the size of a watermelon\" have been found split open between the rows on three farms. The county agent believes it is a blight and asks farmers to burn what they find. The Tolliver boys, who reported the first, could not be reached for comment.",
		"FOR SALE: Ford pickup, good runner. (Crossed out in pencil.)"],
	["Saturday, September 15, 1956", "ROUTE 9 BRIDGE CLOSED, CREEK \"GLOWING\"",
		"The sheriff's office calls the light in Pruitt's Creek phosphorus runoff from the mill, and says there is no cause for alarm. Swimming and fishing are prohibited until further notice. Mr. Pruitt's johnboat was reported missing.",
		"FOUND: Hymnal, ladies', initials J.W. Inquire at the paper."],
	["Sunday, September 16, 1956", "SHERIFF TATE \"ON LEAVE\"",
		"Deputy Wade Hollis says Sheriff Tate is resting at home and in good spirits. The National Guard is expected in the county by Monday. Residents are asked to stay off the roads after dark and to keep their radios on.",
		"NOTICE: Wednesday church supper postponed."],
	["Monday, September 17, 1956", "MAIN STREET QUIET AFTER \"DISTURBANCE\"",
		"Mabel's Diner is closed for repairs following what witnesses describe as a disturbance. The picture show has cancelled its midnight feature. The midnight freight left the depot on schedule, fully loaded, and did not stop at Gainesville.",
		"WANTED: Day hands for the Hollow Mill. No experience needed. Start tonight."],
	["Tuesday, September 18, 1956", "HOLLOW MILL REOPENS, HIRING",
		"The Hollow Mill has begun its first shift since 1949. \"The whole town will be working here soon,\" said a smiling foreman, who did not give his name. Trucks from the mill have been seen heading toward the fairgrounds.",
		"FREE: Cocoon-wrapped bundles. Do not open."],
	["Wednesday, September 19, 1956", "ALL WELCOME AT THE FAIR",
		"The National Guard asks every resident of Franklin County to gather at the fairgrounds, where food, shelter and medical care are provided. Admission and rides are free. There is no reason to be afraid.",
		"LOST: One husband. He came back. It isn't him."],
	["Thursday, September 20, 1956", "SHELTER OPEN, BRING YOUR NEIGHBORS",
		"Civil Defense reminds residents that the shelter beneath the courthouse is the safest place in the county. Dr. Cross of the agricultural station says everyone there is very calm.",
		"NOTICE: Dr. Cross is fine. Everything's fine."],
	["Friday, September 21, 1956", "TOWN CALM, MAYOR SAYS",
		"\"Cotton Hollow has never been happier,\" said the mayor at a gathering in the square, where no one spoke above a whisper. Residents are encouraged to sleep.",
		""],
]
const GAZETTE_DAWN := ["Friday, September 28, 1956", "WHAT HAPPENED IN COTTON HOLLOW?",
	"A week after the strange lights left the sky over Franklin County, residents are still asking what they saw. \"They were plants,\" said Dr. Harlan Cross of the agricultural station. \"Plants with ideas.\" The fair is closed. The mill is closed. The church supper will be held Wednesday as usual.",
	"WANTED: Volunteers to burn what's left in the fields. Bring gloves."]


static func gazette_page(n: int, saw_dawn: bool) -> Array:
	if n == 9 and saw_dawn:
		return GAZETTE_DAWN
	return GAZETTE[clampi(n, 1, 9) - 1]
