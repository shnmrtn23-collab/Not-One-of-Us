class_name Replay
extends RefCounted
## Reasons to play a night again: who's a pod changes every run, one of
## June's keepsakes is hidden on each night, each night has a challenge,
## unlockable B-movie modifiers, routes, and local high scores.
## Progress lives in Save.extras; the ReelDirector calls in here.

## Tests set this to shuffle pods in headless runs (normal games always do).
static var force_shuffle := false
## Tests set this to get the initials box in headless runs.
static var force_scores := false

## One keepsake per night: [metres along the rail, metres right (-left), name].
## Placed at chest height beside the road; it glints now and then.
const KEEPSAKES := {
	1: [95.0, -8.0, "June's church-supper ticket"],
	2: [205.0, -7.0, "June's straw sun hat"],
	3: [250.0, 6.0, "June's tortoiseshell hairpin"],
	4: [140.0, -7.0, "June's letter to Gus"],
	5: [95.0, 5.5, "June's grocery list"],
	6: [100.0, -6.0, "A spool of June's blue thread"],
	7: [80.0, 6.5, "June's prize ribbon from last year's fair"],
	8: [14.0, -5.0, "June's Civil Defense card"],
	9: [110.0, 8.0, "June's wedding ring"],
}

## One challenge a night: [short name, what to do, stat check].
static func challenge(n: int) -> Array:
	match n:
		1: return ["NEVER GO DOWN", "Finish without needing to get back up", func(s: Dictionary) -> bool: return int(s.continues) == 0]
		2: return ["SHARPSHOOTER", "Hit 3 shots in 4 (75% accuracy)", func(s: Dictionary) -> bool: return float(s.accuracy) >= 0.75]
		3: return ["STEADY HANDS", "Lose no more than one heart", func(s: Dictionary) -> bool: return int(s.hearts_lost) <= 1]
		4: return ["SEEN THROUGH 'EM", "Spot every pod in a crowd", func(s: Dictionary) -> bool: return int(s.impostors) > 0 and int(s.pods_spotted) >= int(s.impostors)]
		5: return ["NOBODY LEFT BEHIND", "Save every townsperson", func(s: Dictionary) -> bool: return int(s.townsfolk_total) > 0 and int(s.townsfolk_saved) >= int(s.townsfolk_total)]
		6: return ["NO HIDING", "Spend under a tenth of the night behind the tailgate", func(s: Dictionary) -> bool: return float(s.cover) < 0.1]
		7: return ["GOOD NEIGHBOR", "Don't shoot a single neighbor", func(s: Dictionary) -> bool: return int(s.townsfolk_shot) == 0]
		8: return ["BULLSEYE BUNKER", "Ten bullseyes", func(s: Dictionary) -> bool: return bullseyes(s) >= 10]
		9: return ["ONE OF US", "No getting back up, and 60% accuracy", func(s: Dictionary) -> bool: return int(s.continues) == 0 and float(s.accuracy) >= 0.6]
	return ["", "", func(_s: Dictionary) -> bool: return false]


static func bullseyes(s: Dictionary) -> int:
	var b := 0
	for row in s.get("players", []):
		b += int(row.get("bullseyes", 0))
	return b


## Modifiers: id -> [name, what it does, how to unlock].
const MODS := {
	"technicolor": ["TECHNICOLOR", "The picture in full color", "Finish Night 9"],
	"paranoia": ["PARANOIA", "Pods hide their tells: shadows, fluff, the glint", "Earn 5 challenge ribbons"],
	"one_heart": ["ONE HEART", "One heart each, double points", "Earn a gold medal on 3 nights"],
	"pea_soup": ["PEA-SOUP FOG", "Fog so thick you see them late", "Find 5 of June's keepsakes"],
}
const MOD_ORDER := ["technicolor", "paranoia", "one_heart", "pea_soup"]


static func mod_unlocked(id: String) -> bool:
	match id:
		"technicolor": return Save.best.has(9)
		"paranoia": return (Save.extras.ribbons as Array).size() >= 5
		"one_heart":
			var golds := 0
			for n in Save.best:
				if int(Save.best[n].stars) >= 4:
					golds += 1
			return golds >= 3
		"pea_soup": return (Save.extras.keepsakes as Array).size() >= 5
	return false


static func mod_on(id: String) -> bool:
	return (Save.extras.mods as Array).has(id) and mod_unlocked(id)


static func active_mods() -> Array:
	return MOD_ORDER.filter(func(id: String) -> bool: return mod_on(id))


static func toggle_mod(id: String) -> void:
	if not mod_unlocked(id):
		return
	var m: Array = Save.extras.mods
	if m.has(id):
		m.erase(id)
	else:
		m.append(id)
	Save.save_file()


# --- Called by the ReelDirector -------------------------------------------------

## Before anything spawns: modifiers that change the night's setup.
static func apply_mods(d: ReelDirector) -> void:
	Townsfolk.paranoia = mod_on("paranoia")
	if mod_on("one_heart"):
		d.max_hearts = 1
		d.score_mult = 2.0
	if mod_on("pea_soup"):
		var we := d.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we and we.environment:
			we.environment = we.environment.duplicate()
			we.environment.fog_density = maxf(we.environment.fog_density * 3.5, 0.035)


static func apply_film(d: ReelDirector) -> void:
	if mod_on("technicolor") and d.film:
		d.film.set_amount(0.0)


## Who's a pod changes every run: within each wave, the impostor faces move
## to other townsfolk in that wave. Folk with a pod on their heels, and
## story folk with a set outfit, are always real.
static func shuffle_pods(d: Node, rng: RandomNumberGenerator = null) -> int:
	if DisplayServer.get_name() == "headless" and not force_shuffle:
		return 0
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var by_wave := {}
	for s in d.get_tree().get_nodes_in_group("spawners"):
		var sp := s as EnemySpawner
		if sp == null or not d.is_ancestor_of(sp) or not sp.townsfolk or sp.chaser != null or sp.outfit >= 0:
			continue
		if not by_wave.has(sp.wave):
			by_wave[sp.wave] = []
		by_wave[sp.wave].append(sp)
	var moved := 0
	for w in by_wave:
		var group: Array = by_wave[w]
		var pods := group.filter(func(sp: EnemySpawner) -> bool: return sp.impostor).size()
		if pods == 0 or pods == group.size():
			continue
		var before := group.map(func(sp: EnemySpawner) -> bool: return sp.impostor)
		for sp in group:
			sp.impostor = false
		var order := range(group.size())
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = order[i]
			order[i] = order[j]
			order[j] = t
		for k in pods:
			group[order[k]].impostor = true
		for i in group.size():
			if group[i].impostor != before[i]:
				moved += 1
	return moved


## Hide tonight's keepsake beside the road (unless it's already found).
static func place_keepsake(d: ReelDirector) -> Node3D:
	var n := Save.night_number(d.scene_file_path)
	if not KEEPSAKES.has(n) or (Save.extras.keepsakes as Array).has(n):
		return null
	var row: Array = KEEPSAKES[n]
	var path := d.get_node("Rail") as Path3D
	var curve := path.curve
	var dist := clampf(row[0], 0.0, curve.get_baked_length())
	var tr := curve.sample_baked_with_rotation(dist)
	var p := path.global_transform * tr.origin
	var right := (path.global_basis * tr.basis.x).normalized()
	right.y = 0.0
	var k := Keepsake.new()
	k.night = n
	k.title = row[2]
	k.position = p + right.normalized() * row[1] + Vector3(0, -1.1, 0)
	d.add_child(k)
	k.found.connect(func(by: int) -> void: d.on_keepsake_found(k, by))
	return k


## The night is over: ribbons, routes, and the results-card lines.
static func finish(d: ReelDirector, stats: Dictionary) -> String:
	var n := Save.night_number(d.scene_file_path)
	if n == 0:
		return ""
	var lines := ""
	var c := challenge(n)
	var done: bool = (c[2] as Callable).call(stats)
	if done and not (Save.extras.ribbons as Array).has(n):
		Save.extras.ribbons.append(n)
	lines += "\nCHALLENGE  %s  -  %s" % [c[0], "DONE!" if done else "missed (%s)" % c[1]]
	if KEEPSAKES.has(n):
		lines += "\nJune's keepsake: %s" % ("FOUND" if (Save.extras.keepsakes as Array).has(n) else "still out there")
	if n == 5:
		var r: Array = Save.extras.routes.get(n, [])
		var route := "short" if bool(stats.took_shortcut) else "long"
		if not r.has(route):
			r.append(route)
		Save.extras.routes[n] = r
		lines += "\nRoutes driven %d of 2" % r.size()
	var mods := active_mods()
	if not mods.is_empty():
		lines += "\nModifiers: %s" % ", ".join(mods.map(func(id: String) -> String: return MODS[id][0]))
	Save.save_file()
	return lines


# --- High scores -------------------------------------------------------------------

const TABLE_SIZE := 5


static func table_key(n: int) -> String:
	return "arcade" if n <= 0 else "n%d" % n


static func table(n: int) -> Array:
	return Save.extras.scores.get(table_key(n), [])


static func qualifies(n: int, score: int) -> bool:
	if DisplayServer.get_name() == "headless" and not force_scores:
		return false
	if score <= 0:
		return false
	var t := table(n)
	return t.size() < TABLE_SIZE or score > int(t[t.size() - 1].s)


## Adds a score; returns its place (1 = top) or 0 if it didn't make it.
static func add_score(n: int, initials: String, score: int) -> int:
	var t: Array = table(n).duplicate()
	var mods := ",".join(active_mods())
	t.append({"i": initials.substr(0, 3), "s": score, "m": mods})
	t.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.s) > int(b.s))
	var entry: Dictionary = t.filter(func(e: Dictionary) -> bool: return e.i == initials.substr(0, 3) and int(e.s) == score)[0]
	var place := t.find(entry) + 1
	t = t.slice(0, TABLE_SIZE)
	Save.extras.scores[table_key(n)] = t
	Save.save_file()
	return place if place <= TABLE_SIZE else 0
