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
	Effects.stack(foe, Effects.foe_ward(), Effects.SKIRMISH, "foe:test", 1, Effects.DECAY_ROUND)


func _laid(foe: Foe) -> Array[String]:
	var out: Array[String] = []
	for id in Effects.TEAM_MARKS + ["suppressed"]:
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
	assert_true("\n".join(sk.log).contains("Layer lays "), "one line tells what each Sprite gained")


func test_the_paradox_counts_what_each_sprite_gained_alike_from_every_source() -> void:
	var u := _mech([Face.blank()], [METER])
	var foe := Foe.make("revenant", 60, 0)
	var sk := _fight([u], [foe])
	var count := int(Effects.STATUS["paradox"]["count"])
	var lay := func(sid: String, n: int) -> void:
		var lays := Skirmish.Lays.new()
		sk._lay(foe, sid, n, lays)
		sk._close_lays(lays)
	lay.call("brittled", 2)
	assert_eq(Effects.stacks_of(foe, "paradox"), 2, "a counted mark: its stacks")
	lay.call("shocked", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 3, "one that counts once: one")
	lay.call("shocked", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 3, "laid again on a Sprite that carries it: it gains nothing, so nothing")
	lay.call("exposure", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 4, "Exposed, a timer: one")
	lay.call("exposure", 1)
	assert_eq(Effects.stacks_of(foe, "paradox"), 4, "renewed: its clock again, and nothing gained")
	lay.call("paradox", count - 5)   # the meter to one short of its count, whatever its count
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
	assert_eq(Effects.stacks_of(foe, "paradox"), 1, "and the Paradox counts it as it counts any Suppress gained")
	_ward(warded)
	sk._stagger(warded, "reels")
	assert_false(warded.is_suppressed(), "a Ward turns it away")
	assert_true("\n".join(sk.log).contains("Ward turns away Suppressed"), "told as every turned mark is")
