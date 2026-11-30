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


# ---------------------------------------------------------------- the Sprites' side

## Each Sprite move that acts on a Frame, true where it lays a debuff: a Ward turns every one away
## (the rules, Ward: "no rider a foe lays lands on this machine ..., from a blow or from a move of
## its own"), a Rage every one that lays a debuff ("Immune to all debuffs"), a swallow's Swallowing
## among them, and not a purge or a take, which lay none (Skirmish._turned_by, the one question).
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


## A fight where one Sprite's move is `effect` on Frame A, guarded by `guard` ("ward", "rage" or
## ""), played through the Sprites' turn. Returns [the fight, A, the Sprite].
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


func test_a_rage_turns_every_debuff_a_sprite_lays_and_nothing_else() -> void:
	for effect in MOVES.keys():
		var fight := _move_on_frame(effect, "rage")
		var sk: Skirmish = fight[0]
		var debuff: bool = MOVES[effect]
		assert_eq(_move_landed(effect, fight[1], fight[2]), not debuff, "%s: %s" % [effect, "a Rage turns a debuff away" if debuff else "it lays no debuff: a Rage turns nothing"])
		if debuff:
			assert_true("\n".join(sk.log).contains("A's Rage turns it away"), "%s: told" % effect)


func test_a_blows_riders_meet_the_same_question() -> void:
	for guard in ["ward", "rage"]:
		var sk := Skirmish.new(1, 3)
		var a := _frame("A")
		sk.add_mech(a)
		sk.add_mech(_frame("B"))
		var storm := Foe.make("storm", 900, 5)
		storm.actions = [{"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["scorch", "ablate", "jam", "corrupt", "brittle", "destroy"], "text": ""}]
		sk.add_foes([storm])
		sk.begin()
		sk.start_round()
		if guard == "ward":
			Effects.grant_buff(a, "ward", 1, "test", sk.round)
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
		assert_eq(a.damaged_faces.has(0), guard == "rage", "the Destroy: a Ward turns it away, a Rage does not (it lays no debuff)")
		assert_true("\n".join(sk.log).contains("A's %s turns storm's riders away" % ("Ward" if guard == "ward" else "Rage")), "%s: told once" % guard)


func test_a_cleanse_lifts_a_doom_and_a_rage_turns_one() -> void:
	for doom in Effects.DOOMS:
		var u := _frame("A")
		Effects.stack(u, Effects.STATUS[doom], Effects.SKIRMISH, "foe:test", 2, Effects.DECAY_NONE)
		assert_true(Effects.cleanse(u).size() == 1 and not Effects.has(u, doom), "%s: a Cleanse lifts it (the rules: \"a Cleanse lifts it\")" % doom)
		Effects.stack(u, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1, Effects.DECAY_NONE)
		assert_true(Effects.stack(u, Effects.STATUS[doom], Effects.SKIRMISH, "foe:test", 2, Effects.DECAY_NONE) == null, "%s: none lands on a raging Frame" % doom)
