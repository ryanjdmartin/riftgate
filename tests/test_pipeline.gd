extends TestCase

## The one reading of an entry in a fight (Skirmish.entry_in_use): the use, the die, the screen and
## the bot read an entry through it and nowhere else, so what the die shows, what the bot weighs and
## what lands are one entry; a reading of an entry already read is the first, never the first applied
## twice (Face.printed); and the die's number and the bot's read match what each use lands. Run over
## every chassis, every branch build it may hold and its stock die, at a Sprite in each rank.

const READERS := ["res://sim/skirmish.gd", "res://sim/policy.gd"]
const SCREENS := "res://game"
## The pipeline's own steps, called by entry_in_use alone in a fight.
const PIPELINE := ["Effects.effective_face(", "Effects.rewritten(", "Effects.piece_form("]


func test_the_fight_reads_an_entry_through_one_function() -> void:
	var offenders: Array[String] = []
	var files: Array[String] = []
	files.append_array(READERS)
	_gd_files(SCREENS, files)
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var lines := text.split("\n")
		var inside := ""
		for i in range(lines.size()):
			var line: String = lines[i]
			if line.begins_with("func ") or line.begins_with("static func "):
				var head := line.get_slice("(", 0).split(" ")
				inside = head[head.size() - 1]
			var code := line.get_slice("#", 0)
			for step in PIPELINE:
				if code.contains(step) and not (path == "res://sim/skirmish.gd" and inside == "entry_in_use"):
					offenders.append("%s:%d %s" % [path, i + 1, line.strip_edges()])
	assert_eq(offenders, [] as Array[String], "every reading in a fight goes through Skirmish.entry_in_use")


func test_a_second_reading_is_the_first() -> void:
	var db := ContentDB.load_default()
	var checked := 0
	for cid in db.chassis.keys():
		if str(db.chassis[cid].get("status", "")) == "planned":
			continue
		for build in db.branch_builds(cid):
			var u := db.make_mech(cid, 0, Vector2i.ZERO, null, [], build)
			var sk := Skirmish.new(3, 3)
			sk.add_mech(u)
			sk.add_foes([Foe.make("revenant", 40, 0, false), Foe.make("revenant", 40, 0, false), Foe.make("revenant", 40, 0, true)])
			sk.begin()
			sk.start_round()
			var ms: Skirmish.MechState = sk.mechs[0]
			var front: Foe = sk.field_foes()[0]
			var back: Foe = sk.field_foes()[2]
			for last in range(-1, ms.die.faces.size()):
				ms.last_used = ms.die.faces[last] if last >= 0 else null   # each entry as the last used, for what a use carries
				for at in range(ms.die.faces.size()):
					var raw: Face = ms.die.faces[at]
					for target in [null, front, back]:
						var once := sk.entry_in_use(ms, raw, target)
						var twice := sk.entry_in_use(ms, once, target)
						if once == null:
							continue
						checked += 1
						if _read(once) != _read(twice):
							assert_eq(_read(twice), _read(once), "%s %s, %s at %s after %d: a second reading is the first" % [cid, str(build), raw.component, "nothing" if target == null else "rank %d" % (target as Foe).rank, last])
							return
	assert_true(checked > 1000, "every chassis's entries read (%d)" % checked)


## The die's number and the bot's reading against what lands, for every stock entry aimed at a foe,
## on a Sprite plain, armoured, Brittle, Shocked or behind a Barrier, in either rank. Held over a
## Sprite the die shows what its own hits take off it (preview_round's "spend"), its Shock and its
## Barrier read; the bot reads the whole use. A Mine's blast and a Chain's ping are hits of their own, never the use's, so an entry
## that sets one off is read for its own hits alone where one would fire.
func test_the_die_and_the_bot_read_what_lands() -> void:
	var db := ContentDB.load_default()
	var bot := Policy.make(Policy.GREEDY, 1)
	var wrong: Array[String] = []
	var checked := 0
	for cid in db.chassis.keys():
		if str(db.chassis[cid].get("status", "")) == "planned":
			continue
		for build in db.branch_builds(cid):
			var size := db.make_mech(cid, 0, Vector2i.ZERO, null, [], build).die.faces.size()
			for cond in ["plain", "armour", "brittle", "shock", "barrier"]:
				for rank in [0, 1]:
					for at in range(size):
						var u := db.make_mech(cid, 0, Vector2i.ZERO, null, [], build)
						var sk := Skirmish.new(5, 3)
						sk.add_mech(u)
						var foes: Array = []
						for i in range(6):
							foes.append(Foe.make("revenant", 60, 0, i >= 3))
						sk.add_foes(foes)
						sk.begin()
						sk.start_round()
						var ms: Skirmish.MechState = sk.mechs[0]
						ms.face_index = at
						var raw: Face = ms.die.faces[at]
						if raw == null or not raw.is_attack():
							continue
						var target: Foe = sk.front[1] if rank == 0 else sk.back[1]
						_set_up(sk, target, cond)
						if not sk.can_assign(0, target):
							continue
						var used := sk.entry_in_use(ms, raw, target)
						if used.detonates or (cond == "shock" and used.has(Face.Keyword.CHAIN)):
							continue
						var die_total := int((sk.preview_round(0, target)["spend"] as Dictionary).get(target, {}).get("taken", 0))
						var reads := bot.expected_damage(sk, ms, raw, target)
						# Each Sprite past the target, in the shape it stands in: the bot's read of it.
						var past := {}
						var shapes := sk.area_shapes(used, target, ms) if used.reach != Face.Reach.EVERY_FOE else {}
						for foe in sk.ridden_by(used, target, ms):
							if foe != target:
								past[foe] = [foe.hp, float(_mean(bot.damage_outcomes(sk, ms, used, foe, int(shapes.get(foe, Skirmish.AREA_ALL)))))]
								# The Rifle's blow on the Sprite to the right is its own beside an area's (the
								# Macaque's offhand on a Spread gun): the bot reads it as a second blow there.
								if used.reach != Face.Reach.EVERY_FOE and foe == sk.right_of(target, ms) and Effects.side_strike(ms.unit, used, target) > 0:
									past[foe][1] = float(past[foe][1]) + float(_mean(bot.damage_outcomes(sk, ms, used, foe, Skirmish.AREA_SIDE)))
						var before := target.hp
						sk.assign(0, target)
						var lost := before - target.hp
						var hits := 0
						for blow in sk.spend_blows:
							if blow["foe"] == target and (str(blow["kind"]) == "strike" or (str(blow["kind"]) == "area" and used.reach == Face.Reach.EVERY_FOE)):
								hits += int(blow["taken"])
						checked += 1
						if die_total != hits or absf(reads - float(lost)) > 0.01:
							wrong.append("%s %s %s, %s at rank %d: the die %d, the bot %.1f, landed %d" % [cid, str(build), raw.component, cond, rank, die_total, reads, lost])
						for foe in past.keys():
							var took: int = int(past[foe][0]) - (foe as Foe).hp
							if absf(float(past[foe][1]) - float(took)) > 0.01:
								wrong.append("%s %s %s, %s at rank %d, a Sprite past the target: the bot %.1f, landed %d" % [cid, str(build), raw.component, cond, rank, float(past[foe][1]), took])
	assert_eq(wrong, [] as Array[String], "the die and the bot read what lands")
	assert_true(checked > 1000, "every stock entry aimed at a foe read (%d)" % checked)


## Every keyword that lays a status lands it as a rider at the use's Resolve, in its place in the
## order (Skirmish.RIDER_ORDER), through the one path every mark takes (Skirmish._lay). A new one
## added to the table without a place fails here.
func test_every_keyword_that_lays_a_status_lands_it_as_a_rider() -> void:
	var homeless: Array[String] = []
	for k in Face.KEYWORD_STATUS.keys():
		if not Skirmish.RIDER_ORDER.has(Face.KEYWORD_NAMES[k]):
			homeless.append(Face.KEYWORD_NAMES[k])
	assert_eq(homeless, [] as Array[String], "each lands as a rider")


static func _mean(outcomes: Array) -> float:
	var total := 0.0
	for o in outcomes:
		total += float(o[0]) * float(o[1])
	return total


static func _set_up(sk: Skirmish, target: Foe, cond: String) -> void:
	for f in sk.field_foes():
		f.armour = 2 if cond == "armour" else 0
	var lay := {"brittle": "brittled", "shock": "shocked", "barrier": "barrier"}
	if lay.has(cond):
		Effects.stack(target, Effects.STATUS[lay[cond]], Effects.SKIRMISH, "test", 2 if cond == "brittle" else 1, Effects.DECAY_NONE)


## What a reading says: its words (every line, its gates and rules) and the numbers the use fires with.
static func _read(f: Face) -> Array:
	return [f.describe(), f.power, f.heat, f.strikes, f.split, f.reach, f.pierces, f.bare_bonus, f.to_dict()]


static func _gd_files(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while not name.is_empty():
		var path := dir.path_join(name)
		if d.current_is_dir():
			_gd_files(path, out)
		elif name.ends_with(".gd"):
			out.append(path)
		name = d.get_next()
