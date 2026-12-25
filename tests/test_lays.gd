extends TestCase

## Every mark the team lays on a Sprite takes one path (Skirmish._lay), whatever lays it: a use's
## riders (its keywords, Shock, Expose and the stun among them, and a passive's lay), the gas's draw,
## a Mine, the Paradox's feed and its trip, a golden rage's stagger. A Ward turns every one of them
## away and stands (the rules, Ward: "On either side a Ward turns the whole thing and stands"), the
## stun among them, asked in one place; a source that ignores Ward lays through it; and the Paradox
## counts what each Sprite gained, alike from every source: a mark's stacks, one for a mark that counts
## once, and nothing for a mark it carries already.

const I := Face.Reach.INDIRECT
const K := Face.Keyword
## A Paradox meter, a stack for every debuff stack gained; the count is Paradox's own.
const METER := {"id": "test_meter", "name": "Test Meter", "description": "", "effects": [
	{"trigger": "on_foe_status", "effect": "paradox"}]}
## A passive's lay on every hit, as the Ambush lays its Vitriol.
const VITRIOL := {"id": "test_vitriol", "name": "Test Vitriol", "description": "", "effects": [
	{"trigger": "on_attack", "effect": "lay_status", "value": "vitriol", "stacks": 1}]}


func _mech(faces: Array, passives: Array = []) -> Unit:
	var u := Unit.mech(0, "Layer", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of(faces)
	for p in passives:
		u.grant_passive(p)
	return u


func _fight(units: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1, 4)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


func _use(sk: Skirmish, i: int, target) -> bool:
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.assigned = false
	ms.face_index = i
	return sk.assign(0, target)


func _ward(foe: Foe) -> void:
	Effects.stack(foe, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:test", 1, Effects.DECAY_ROUND)


func _laid(foe: Foe) -> Array[String]:
	var out: Array[String] = []
	for id in Effects.TEAM_MARKS:
		if Effects.has(foe, id):
			out.append(id)
	return out


func test_a_ward_turns_every_mark_of_a_use_away_and_stands() -> void:
	var gun := Face.attack(2, I, [K.ABLATE, K.BRITTLE, K.SHOCK, K.EXPOSE, K.SUPPRESS])
	gun.component = "everything"
	gun.ablate = 2
	gun.brittle = 1
	var u := _mech([gun], [VITRIOL])
	var warded := Foe.make("revenant", 40, 0)
	var sk := _fight([u], [warded])
	_ward(warded)
	assert_true(_use(sk, 0, warded), "the use")
	assert_eq(_laid(warded), [] as Array[String], "not one mark lands, the stun and the passive's Vitriol among them")
	assert_true(Effects.has(warded, "ward"), "and the Ward stands")
	assert_eq(warded.hp, 38, "the damage lands")
	var told := "\n".join(sk.log)
	assert_eq(told.count("Ward turns away"), 1, "told once for the use")
	for name in ["Ablate", "Brittle", "Shock", "Expose", "Suppressed", "Vitriol"]:
		assert_true(told.contains(name), "%s among what it turned: %s" % [name, told])


func test_a_use_lays_every_mark_through_the_one_path() -> void:
	var gun := Face.attack(2, I, [K.BRITTLE, K.SHOCK, K.EXPOSE])
	gun.component = "marks"
	gun.brittle = 2
	gun.cleave = 1
	gun.add_keyword(K.CLEAVE)
	var u := _mech([gun], [VITRIOL])
	var a := Foe.make("revenant", 40, 0)
	var b := Foe.make("revenant", 40, 0)
	var sk := _fight([u], [a, b])
	assert_true(_use(sk, 0, a), "a Spread shot")
	for foe in [a, b]:
		for id in ["brittled", "shocked", "exposure", "vitriol"]:
			assert_true(Effects.has(foe, id), "%s on %s: every Sprite the hits reached gains every rider, Shock and Expose as any" % [id, "the target" if foe == a else "the Sprite beside it"])
	assert_true("\n".join(sk.log).contains("%s gains " % a.display_name) and "\n".join(sk.log).contains("%s gains " % b.display_name), "one line tells what each Sprite gained")


## The Pocket Paradox counts applications (Ryan, 30 November: "When any Sprite gains one or more stacks
## of a Debuff other than Paradox or Suppressed, that Sprite gains 1 Paradox"; "based on the timing of
## status application in resolve, even a multi hit weapon should only grant one paradox per status, not
## per hit"): a Paradox for each debuff a source gains a Sprite, however many lays or stacks brought it,
## and none for Paradox or Suppressed.
func test_the_paradox_counts_what_each_sprite_gained_alike_from_every_source() -> void:
	var u := _mech([Face.blank()], [METER])
	var foe := Foe.make("revenant", 60, 0)
	var sk := _fight([u], [foe])
	var count := int(Effects.STATUS["paradox"]["count"])
	assert_true(count > 4, "the test counts to four short of its count")
	var lay := func(sid: String, n: int) -> void:
		var lays := Skirmish.Lays.new()
		sk._lay(foe, sid, n, lays)
		sk._close_lays(lays)
	lay.call("brittled", 2)
	assert_eq(Effects.stacks_of(foe, "paradox"), 1, "a debuff gained: one, however many stacks")
	var both := Skirmish.Lays.new()
	sk._lay(foe, "ablating", 1, both)
	sk._lay(foe, "ablating", 1, both)
	sk._lay(foe, "vitriol", 1, both)
	sk._lay(foe, "suppressed", 1, both)
	sk._close_lays(both)
	assert_true(foe.is_suppressed(), "the stun lands")
	assert_eq(Effects.stacks_of(foe, "paradox"), 3, "one source's two lays of Ablate one, its Vitriol one, and the stun none")
	lay.call("shocked", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 4, "one that counts once: one")
	lay.call("shocked", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 4, "laid again on a Sprite that carries it: it gains nothing, so nothing")
	Effects.remove(foe, "paradox")
	Effects.remove(foe, "suppressed")
	lay.call("exposure", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 1, "Exposed, a timer: one")
	lay.call("exposure", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 1, "renewed: its clock again, and nothing gained")
	lay.call("paradox", count - 2)   # the meter to one short of its count, whatever its count
	sk._round_over = true   # the gas draws as the round ends
	sk._gas_becomes(foe, "sapped")
	sk._round_over = false
	assert_eq(Effects.stacks_of(foe, "paradox"), 0, "the gas's draw counts as any lay: at the count every stack goes")
	assert_true(foe.is_suppressed(), "and it is Suppressed")


func test_a_source_that_ignores_ward_lays_through_it() -> void:
	var foe := Foe.make("revenant", 40, 0)
	var sk := _fight([_mech([Face.blank()], [METER])], [foe])
	_ward(foe)
	var lays := Skirmish.Lays.new()
	assert_eq(sk._lay(foe, "ablating", 2, lays), 0, "a Ward turns the mark away")
	assert_eq(sk._lay(foe, "suppressed", 1, lays), 0, "and the stun, asked in the same place")
	lays.through_ward = true
	assert_eq(sk._lay(foe, "ablating", 2, lays), 2, "a source that ignores Ward lays through it")
	assert_eq(sk._lay(foe, "suppressed", 1, lays), 1, "the stun too")
	sk._close_lays(lays)
	assert_eq(Effects.stacks_of(foe, "ablating"), 2, "and it stands")
	assert_true(foe.is_suppressed(), "and the stun")
	assert_true(Effects.has(foe, "ward"), "beside the Ward")
	assert_eq(Effects.stacks_of(foe, "paradox"), 0, "the Paradox is its meter's own lay, which ignores no Ward: turned away")


func test_a_piece_that_ignores_ward_lays_every_mark_of_its_use_through_it() -> void:
	var gun := Face.attack(2, I, [K.BRITTLE, K.SUPPRESS, K.SHOCK])
	gun.component = "through"
	gun.brittle = 1
	gun.ignores_ward = true
	var u := _mech([gun], [VITRIOL])
	var warded := Foe.make("revenant", 40, 0)
	var sk := _fight([u], [warded])
	_ward(warded)
	assert_true(_use(sk, 0, warded), "the use")
	for id in ["brittled", "shocked", "vitriol"]:
		assert_true(Effects.has(warded, id), "%s through the Ward: every mark of the use, the passive's among them" % id)
	assert_true(warded.is_suppressed(), "the stun too")
	assert_true(Effects.has(warded, "ward"), "and the Ward stands")
	assert_false("\n".join(sk.log).contains("Ward turns away"), "nothing turned")


func test_a_golden_stagger_is_a_suppress_like_any() -> void:
	var u := _mech([Face.blank()], [METER])
	var foe := Foe.make("revenant", 60, 0)
	var warded := Foe.make("revenant", 60, 0)
	var sk := _fight([u], [foe, warded])
	sk._stagger(foe, "reels")
	assert_true(foe.is_suppressed(), "the stun lands")
	assert_eq(Effects.stacks_of(foe, "paradox"), 0, "and feeds no Paradox, as no Suppressed does (30 November)")
	_ward(warded)
	sk._stagger(warded, "reels")
	assert_false(warded.is_suppressed(), "a Ward turns it away")
	assert_true("\n".join(sk.log).contains("Ward turns away Suppressed"), "told as every turned mark is")


# ---------------------------------------------------------------- the Sprites' side

## Each Sprite move that acts on a Frame, true where it lays a debuff: a Ward turns every one away
## (the rules, Ward: "no rider a foe lays lands on this machine ..., from a blow or from a move of
## its own"), a Rage every one that lays a debuff ("Immune to all debuffs"), a swallow's Swallowing
## among them, and not a purge or a take, which lay none (Skirmish.turned_by, the one question).
const MOVES := {
	"ablate": true, "doom": true, "brittle": true, "brittle_all": true, "sap_all": true,
	"expose": true, "jam": true, "scorch_all": true, "corrupt_all": true, "swallow": true,
	"appropriate": false, "dispel": false,
}


func _frame(name: String) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = 0
	u.shield_max = 0
	u.hull = 100
	u.hull_max = 100
	u.die = Die.single(Face.attack(3, I))
	return u


## An immunity to every debuff while Juggernaut holds (the Wild Boar's Unstoppable I), on a Frame a
## Barrier gives it.
const JUGGERNAUT := {"id": "test_jug", "name": "Jug", "description": "", "effects": [
	{"trigger": "static", "effect": "juggernaut_form"},
	{"trigger": "static", "effect": "immune", "value": "debuffs", "when": "juggernaut"}]}


## A fight where one Sprite's move is `effect` on Frame A, guarded by `guard` ("ward", "rage",
## "juggernaut" or ""), played through the Sprites' turn. Returns [the fight, A, the Sprite].
func _move_on_frame(effect: String, guard: String) -> Array:
	var sk := Skirmish.new(1, 3)
	var a := _frame("A")
	sk.add_mech(a)
	sk.add_mech(_frame("B"))
	var caster := Foe.make("revenant", 900, 0)
	var move := {"id": effect, "name": effect.capitalize(), "kind": "debuff", "effect": effect, "value": 2, "weight": 1, "text": ""}
	if effect == "doom":
		move["doom"] = "knell"
	caster.actions = [move]
	sk.add_foes([caster])
	sk.begin()
	sk.start_round()
	Effects.grant_buff(a, "barrier", 1, "test", sk.round)   # a buff for a purge to find
	if guard == "ward":
		Effects.grant_buff(a, "ward", 1, "test", sk.round)
	elif guard == "rage":
		Effects.stack(a, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1, Effects.DECAY_NONE)
		sk.mechs[0].heat = 3
	elif guard == "juggernaut":
		a.grant_passive(JUGGERNAUT)
	caster.action = move
	caster.target = sk.mechs[0]
	sk.end_round()
	return [sk, a, caster]


## Did the move land anything on A (or, for a take, on its Sprite from A)?
static func _move_landed(effect: String, a: Unit, caster: Foe) -> bool:
	match effect:
		"ablate":
			return Effects.stacks_of(a, "ablating_mech") > 0
		"doom":
			return Effects.has(a, "knell")
		"brittle", "brittle_all":
			return Effects.stacks_of(a, "brittled_mech") > 0
		"sap_all":
			return Effects.has(a, "sapped")
		"expose":
			return Effects.has(a, "exposure_mech")
		"jam":
			return Effects.is_entry_disabled(a, 0) or Effects.jams_waiting(a) > 0
		"scorch_all":
			return Effects.stacks_of(a, "scorched") > 0
		"corrupt_all":
			return Effects.corrupt_stacks(a, 0) > 0
		"appropriate":
			return Effects.has(caster, "appropriated")
		"dispel":
			return not Effects.has(a, "barrier")
		"swallow":
			return Effects.has(a, "swallowing") or Effects.has(a, "swallowed")
	return false


func test_a_frames_ward_turns_every_sprite_move_away_and_stands() -> void:
	for effect in MOVES.keys():
		var fight := _move_on_frame(effect, "")
		assert_true(_move_landed(effect, fight[1], fight[2]), "%s lands on a bare Frame" % effect)
		fight = _move_on_frame(effect, "ward")
		var sk: Skirmish = fight[0]
		assert_false(_move_landed(effect, fight[1], fight[2]), "%s: a Ward turns it away" % effect)
		assert_true(Effects.has(fight[1], "ward"), "%s: and the Ward stands" % effect)
		assert_true("\n".join(sk.log).contains("A's Ward turns it away"), "%s: told: %s" % [effect, "\n".join(sk.log)])


func test_a_rage_or_a_juggernaut_immune_to_debuffs_turns_every_one_a_sprite_lays_and_nothing_else() -> void:
	for guard in ["rage", "juggernaut"]:
		for effect in MOVES.keys():
			var fight := _move_on_frame(effect, guard)
			var sk: Skirmish = fight[0]
			var debuff: bool = MOVES[effect]
			assert_eq(_move_landed(effect, fight[1], fight[2]), not debuff, "%s: %s" % [effect, "a %s turns a debuff away" % guard if debuff else "it lays no debuff: a %s turns nothing" % guard])
			if debuff:
				assert_true("\n".join(sk.log).contains("A's %s turns it away" % guard.capitalize()), "%s: told" % effect)


func test_a_blows_riders_meet_the_same_question() -> void:
	for guard in ["ward", "rage", "juggernaut"]:
		var sk := Skirmish.new(1, 3)
		var a := _frame("A")
		sk.add_mech(a)
		sk.add_mech(_frame("B"))
		var storm := Foe.make("storm", 900, 5)
		storm.actions = [{"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["scorch", "ablate", "jam", "corrupt", "brittle"], "text": ""}]
		sk.add_foes([storm])
		sk.begin()
		sk.start_round()
		if guard == "ward":
			Effects.grant_buff(a, "ward", 1, "test", sk.round)
		elif guard == "juggernaut":
			a.grant_passive(JUGGERNAUT)
			Effects.grant_buff(a, "braced", 2, "test", sk.round)   # Armoured gives it too, and lets the blow by
		else:
			Effects.stack(a, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1, Effects.DECAY_NONE)
			sk.mechs[0].heat = 3
		storm.action = storm.actions[0]
		storm.target = sk.mechs[0]
		var hull := a.hull
		sk.end_round()
		assert_true(a.hull < hull, "%s: the blow's damage lands" % guard)
		for id in ["scorched", "ablating_mech", "brittled_mech"]:
			assert_false(Effects.has(a, id), "%s turns %s away" % [guard, id])
		assert_false(Effects.is_entry_disabled(a, 0) or Effects.jams_waiting(a) > 0, "%s turns the jam away" % guard)
		assert_eq(Effects.corrupt_stacks(a, 0), 0, "%s turns the corruption away" % guard)
		assert_true("\n".join(sk.log).contains("A's %s turns away storm's riders" % guard.capitalize()), "%s: told once" % guard)


func test_a_cleanse_lifts_a_doom_and_a_rage_turns_one() -> void:
	for doom in Effects.DOOMS:
		var u := _frame("A")
		Effects.stack(u, Effects.STATUS[doom], Effects.SKIRMISH, "foe:test", 2, Effects.DECAY_NONE)
		assert_true(Effects.cleanse(u).size() == 1 and not Effects.has(u, doom), "%s: a Cleanse lifts it (the rules: \"a Cleanse lifts it\")" % doom)
		Effects.stack(u, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1, Effects.DECAY_NONE)
		assert_true(Effects.stack(u, Effects.STATUS[doom], Effects.SKIRMISH, "foe:test", 2, Effects.DECAY_NONE) == null, "%s: none lands on a raging Frame" % doom)


# ---------------------------------------------------------------- the read ahead

## A fight that records what each Sprite gained as every source closed (_close_lays's count, the one
## the Paradox reads), for a read ahead to be held to.
class Recorder extends Skirmish:
	var gains := {}   # Sprite -> {status: what it gained}
	var applied := {}   # Sprite -> {status: the times the meter was told of it}

	func _foe_gained_status(foe: Foe, status_id: String, n: int = 1) -> void:
		var got: Dictionary = gains.get(foe, {})
		got[status_id] = int(got.get(status_id, 0)) + n
		gains[foe] = got
		var times: Dictionary = applied.get(foe, {})
		times[status_id] = int(times.get(status_id, 0)) + 1
		applied[foe] = times
		super(foe, status_id, n)


## The bot's read of what a use gains its target (Skirmish.use_gains) against what lands, and the meter
## told once a status the use gains it (the Pocket Paradox's count, a status a use however many hits:
## Ryan, 30 November), for every
## chassis, every branch build it may hold and its stock die, at a Sprite in each rank, bare, Shocked,
## Exposed, Warded, Numbed or Brittle. A Paradox's own stacks are its meter's lay, never the use's, and
## a gather's or a detonation's Mines are the Mines', so neither is read here.
func test_the_read_of_what_a_use_lays_is_what_lands() -> void:
	var db := ContentDB.load_default()
	var wrong: Array[String] = []
	var checked := 0
	var marked := 0   # the uses that laid something on their target
	for cid in db.chassis.keys():
		if str(db.chassis[cid].get("status", "")) == "planned":
			continue
		for build in db.branch_builds(cid):
			var size := db.make_mech(cid, 0, Vector2i.ZERO, null, [], build).die.faces.size()
			for cond in ["plain", "shocked", "exposed", "warded", "numbed", "brittle"]:
				for rank in [0, 1]:
					for at in range(size):
						var u := db.make_mech(cid, 0, Vector2i.ZERO, null, [], build)
						var sk := Recorder.new(5, 3)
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
						_condition(target, cond)
						if not sk.can_assign(0, target):
							continue
						var used := sk.entry_in_use(ms, raw, target)
						if used.gathers_mines or used.detonates:
							continue
						var reads := sk.use_gains(ms, used, target)
						reads.erase("paradox")
						sk.gains.clear()
						sk.applied.clear()
						var second = null
						if used.swaps:
							var seconds := sk.swap_targets(target, sk.swap_carries(ms), ms)
							second = seconds[0] if not seconds.is_empty() else null
						if not sk.assign(0, target, second):
							continue
						var landed: Dictionary = (sk.gains.get(target, {}) as Dictionary).duplicate()
						landed.erase("paradox")
						var landed_times: Dictionary = (sk.applied.get(target, {}) as Dictionary).duplicate()
						landed_times.erase("paradox")
						checked += 1
						if not landed.is_empty():
							marked += 1
						if reads != landed:
							wrong.append("%s %s %s, %s at rank %d: read %s, landed %s" % [cid, str(build), raw.component, cond, rank, str(reads), str(landed)])
						for sid in landed_times.keys():
							if int(landed_times[sid]) != 1:
								wrong.append("%s %s %s, %s at rank %d: the meter told of %s %d times" % [cid, str(build), raw.component, cond, rank, sid, int(landed_times[sid])])
	assert_eq(wrong, [] as Array[String], "the read of what a use lays is what lands")
	assert_true(checked > 1000, "every stock entry aimed at a foe read (%d)" % checked)
	assert_true(marked > 300, "and hundreds of them lay a mark (%d of %d)" % [marked, checked])


static func _condition(foe: Foe, cond: String) -> void:
	match cond:
		"shocked":
			Effects.stack(foe, Effects.STATUS["shocked"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
		"exposed":
			Effects.stack(foe, Effects.STATUS["exposure"], Effects.SKIRMISH, "test", 2, Effects.DECAY_NONE)
		"warded":
			Effects.stack(foe, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:test", 1, Effects.DECAY_ROUND)
		"numbed":
			Effects.stack(foe, Effects.STATUS["numbed"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
		"brittle":
			Effects.stack(foe, Effects.STATUS["brittled"], Effects.SKIRMISH, "test", 2, Effects.DECAY_NONE)


## The read of one lay (Skirmish.lay_gain) against _lay itself, for every mark the team lays and the
## stun, on a Sprite bare, carrying it already, Warded (a source ignoring Ward or not), Numbed (one
## stun and two) and immune to the stun.
func test_the_read_of_a_lay_is_the_lay() -> void:
	var wrong: Array[String] = []
	for sid in Effects.TEAM_MARKS:
		for cond in ["plain", "carries", "warded", "through", "numbed", "immune"]:
			for n in [1, 2]:
				var foe := Foe.make("revenant", 60, 0)
				var sk := _fight([_mech([Face.blank()], [METER])], [foe])
				match cond:
					"carries":
						var first := Skirmish.Lays.new()
						sk._lay(foe, sid, 1, first)
						sk._close_lays(first)
					"warded", "through":
						_ward(foe)
					"numbed":
						Effects.stack(foe, Effects.STATUS["numbed"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
					"immune":
						foe.immune["suppress"] = true
				var read := sk.lay_gain(foe, sid, n, cond == "through")
				var lays := Skirmish.Lays.new()
				lays.through_ward = cond == "through"
				var got := 0
				if sid == "suppressed":
					for i in range(n):
						got += sk._lay(foe, sid, 1, lays)   # the stun a lay at a time, as every hit lays it
				else:
					got = sk._lay(foe, sid, n, lays)
				sk._close_lays(lays)
				if read != got:
					wrong.append("%s ×%d, %s: read %d, laid %d" % [sid, n, cond, read, got])
	assert_eq(wrong, [] as Array[String], "the read of a lay is what the lay gains")
