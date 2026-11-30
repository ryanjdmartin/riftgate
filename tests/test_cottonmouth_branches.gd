extends TestCase

## The Cottonmouth's branches (Ryan, 28 and 29 November), on synthetic passives and pieces: Stalker I's
## Caustic Coating gained as a weapon's use switches shape (Spread at the front rank, Penetrate at the
## back) from the last use's, none after a use with no shape; the coating's pierce, a point of armour a
## stack on every hit, and its flat +2 on a hit that leaves no armour, an area's hit included; Stalker
## II's three strikes where only the target would be hit; Spitter I's carry, the last used weapon or
## debuff of another name appended to the use and every match merged (Face.merge_from: a keyword line
## under the same condition adding its number, one under another condition a line of its own, a rule
## under the same terms adding its count), always on, never from a buff or a piece of the same name,
## the drum dropping a carried Spread and Penetrate as it drops the use's own, into a piece's form as a
## branch remakes it, read by the Swap's second target and the Lure's arrows, through a reboot and
## never into the next skirmish;
## Spitter II's shots on every foe, no area riding them; and the machine's memory of its last use
## carried by a copy. The statuses are the engine's; the passives and their numbers are the test's.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword
const COAT := "caustic_coating"
const STALKER_I := {"id": "test_stalker_1", "name": "Test Stalker I", "description": "", "effects": [
	{"trigger": "static", "effect": "shape_switch", "value": "caustic_coating", "stacks": 1}]}
const STALKER_II := {"id": "test_stalker_2", "name": "Test Stalker II", "description": "", "effects": [
	{"trigger": "static", "effect": "alone_strikes", "value": 3}]}
const SPITTER_I := {"id": "test_spitter_1", "name": "Test Spitter I", "description": "", "effects": [
	{"trigger": "static", "effect": "carry_last"}]}
const SPITTER_II := {"id": "test_spitter_2", "name": "Test Spitter II", "description": "", "effects": [
	{"trigger": "static", "effect": "set_reach", "value": "every_foe", "when": "weapon"}]}
## A drum's shape at each rank (the shape a passive may grant by the rank a shot is aimed at).
const SHAPES := {"id": "test_shapes", "name": "Test Shapes", "description": "", "effects": [
	{"trigger": "static", "effect": "grant_keyword", "value": "penetrate", "when": "target_rank", "rank": "back", "number": 1},
	{"trigger": "static", "effect": "grant_keyword", "value": "cleave", "when": "target_rank", "rank": "front", "number": 1}]}
## A whole drum: every weapon and debuff aimed at a foe as its shot, Indirect, 3, heat 3, with the shape
## of the rank it is aimed at.
const DRUM := {"id": "test_drum", "name": "Test Drum", "description": "", "effects": [
	{"trigger": "static", "effect": "rewrite_weapon", "value": 3, "reach": "indirect", "heat": 3, "tag": "ballistic"},
	{"trigger": "static", "effect": "grant_keyword", "value": "penetrate", "when": "target_rank", "rank": "back", "number": 1},
	{"trigger": "static", "effect": "grant_keyword", "value": "cleave", "when": "target_rank", "rank": "front", "number": 1}]}
## A branch remaking two pieces whole (piece_form, the Prairie Dog's pattern).
const FORMS := {"id": "test_forms", "name": "Test Forms", "description": "", "effects": [
	{"trigger": "static", "effect": "piece_form", "entry": "embers", "name": "Embers Form", "face": {"kind": "attack", "reach": "indirect", "power": 1, "keywords": ["cryo"], "cryo": 2, "heat": 0}},
	{"trigger": "static", "effect": "piece_form", "entry": "plain", "name": "Plain Form", "face": {"kind": "attack", "reach": "indirect", "power": 5, "keywords": ["sap"], "sap": 2, "heat": 1}}]}


func _gun(power: int, id: String, kws: Array = []) -> Face:
	var f := Face.attack(power, I, kws)
	f.component = id
	return f


func _mech(faces: Array, passives: Array = []) -> Unit:
	var u := Unit.mech(0, "Cottonmouth", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of(faces)
	for p in passives:
		u.grant_passive(p)
	return u


func _foe(hp: int = 30, armour: int = 0, back: bool = false) -> Foe:
	var f := Foe.make("revenant", hp, 0, back)
	f.armour = armour
	return f


func _fight(units: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1, 4)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


## Spends die entry `i` of machine 0 at `target`, whatever it showed.
func _use(sk: Skirmish, i: int, target) -> bool:
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.assigned = false
	ms.face_index = i
	return sk.assign(0, target)


func _coat(u: Unit, n: int) -> void:
	Effects.stack(u, Effects.STATUS[COAT], Effects.SKIRMISH, "test", n, Effects.DECAY_NONE)


func test_a_switch_of_shape_gains_caustic_coating_and_nothing_else_does() -> void:
	var u := _mech([_gun(1, "gun_a"), _gun(1, "gun_b"), Face.buff("barrier", 1, 1)], [STALKER_I])
	var front := _foe()
	var back := _foe(30, 0, true)
	var sk := _fight([u], [front, back])
	assert_eq(front.rank, 0, "the first foe stands in front")
	assert_eq(back.rank, 1, "the second behind")
	assert_true(_use(sk, 0, front), "a shot at the front rank")
	assert_eq(Effects.stacks_of(u, COAT), 0, "the skirmish's first use: nothing before it to switch from")
	assert_true(_use(sk, 1, front), "the front again")
	assert_eq(Effects.stacks_of(u, COAT), 0, "the same shape: nothing")
	assert_true(_use(sk, 0, back), "now the back rank")
	assert_eq(Effects.stacks_of(u, COAT), 1, "Spread to Penetrate: a stack")
	assert_true(_use(sk, 1, front), "and back to the front")
	assert_eq(Effects.stacks_of(u, COAT), 2, "Penetrate to Spread: another")
	assert_true(_use(sk, 2, sk.mechs[0]), "a buff on itself")
	assert_true(_use(sk, 0, back), "then the back rank")
	assert_eq(Effects.stacks_of(u, COAT), 2, "a use with no shape before it gains nothing")
	assert_eq(Effects.status_kind(COAT), "buff", "a buff, so a Purge takes it")


func test_the_coating_pierces_a_point_a_stack_and_bites_two_where_no_armour_is_left() -> void:
	var u := _mech([_gun(3, "gun_a")])
	var plated := _foe(30, 2)
	var bare := _foe(30, 0)
	var sk := _fight([u], [plated, bare])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_eq(sk.shown_number(ms, sk.shown_face(ms, ms.face(), plated), plated), 1, "uncoated: 3 less 2 armour")
	_coat(u, 1)
	assert_eq(sk.shown_number(ms, sk.shown_face(ms, ms.face(), plated), plated), 2, "one stack pierces one: 3 less 1, armour left, no bite")
	assert_eq(sk.shown_number(ms, sk.shown_face(ms, ms.face(), bare), bare), 5, "an unarmoured foe: nothing left, +2 at one stack")
	_coat(u, 1)
	assert_eq(sk.shown_number(ms, sk.shown_face(ms, ms.face(), plated), plated), 5, "two stacks pierce both: none left, +2")
	assert_true(_use(sk, 0, plated), "the shot lands as shown")
	assert_eq(plated.hp, 25, "5 off the plated foe")


func test_the_bite_lands_on_an_area_hit_too() -> void:
	var u := _mech([_gun(3, "gun_a", [K.CLEAVE])])
	u.die.faces[0].cleave = 1
	var a := _foe()
	var b := _foe()
	var c := _foe()
	var sk := _fight([u], [a, b, c])
	_coat(u, 1)
	assert_true(_use(sk, 0, b), "a Spread 1 shot at the middle")
	assert_eq([a.hp, b.hp, c.hp], [27, 25, 27], "3+2 on the target, 1+2 on each beside it")


func test_a_lone_target_takes_three_strikes() -> void:
	var u := _mech([_gun(3, "gun_a")], [SHAPES, STALKER_II])
	var lone := _foe()
	var sk := _fight([u], [lone])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_eq(sk.entry_in_use(ms, ms.face(), lone).strikes, 3, "nothing beside it, nothing behind: the shot fires as 3x3")
	assert_true(_use(sk, 0, lone), "fired")
	assert_eq(lone.hp, 21, "three hits of 3 on the one foe")


func test_a_target_with_company_in_its_shape_takes_one() -> void:
	var u := _mech([_gun(3, "gun_a")], [SHAPES, STALKER_II])
	var a := _foe()
	var b := _foe()
	var sk := _fight([u], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	var lf := sk.entry_in_use(ms, ms.face(), a)
	assert_eq(lf.strikes, 1, "a foe beside it in the Spread: the shot as ever")
	assert_true(lf.has(K.CLEAVE), "with the shape's Spread")


func test_spitter_merges_the_last_components_keywords_a_number_adding() -> void:
	var embers := _gun(1, "embers", [K.ABLATE, K.BRITTLE, K.CLEAVE])
	embers.ablate = 2
	embers.brittle = 1
	embers.cleave = 2
	var flak := _gun(2, "flak", [K.BRITTLE, K.CLEAVE])
	flak.brittle = 2
	var flak2 := _gun(2, "flak", [K.BRITTLE, K.CLEAVE])
	flak2.brittle = 2
	var u := _mech([embers, flak, flak2], [SPITTER_I])
	var foe := _foe()
	var sk := _fight([u], [foe])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, foe), "the embers first")
	ms.face_index = 1
	var lf := sk.entry_in_use(ms, ms.face(), foe)
	assert_eq(lf.number_of(K.ABLATE), 2, "its Ablate rides the flak")
	assert_eq(lf.number_of(K.BRITTLE), 3, "and its Brittle adds to the flak's own (his: \"add, not replace\")")
	assert_eq(lf.number_of(K.CLEAVE), 3, "plain on both: a match, one line at the sum, Spread too with no drum to drop it (his: \"merge anything that's a match\")")
	assert_eq(flak.number_of(K.BRITTLE), 2, "the die keeps the flak as printed")
	assert_true(_use(sk, 1, foe), "the flak")
	ms.face_index = 2
	assert_eq(sk.entry_in_use(ms, ms.face(), foe).number_of(K.BRITTLE), 2, "a flak after a flak: one name, nothing carried")
	assert_eq(sk.entry_in_use(ms, ms.face(), foe).number_of(K.ABLATE), 0, "and nothing from the embers before it")


func test_the_drum_drops_a_carried_spread_and_penetrate_as_it_drops_the_uses_own() -> void:
	var spray := _gun(1, "spray", [K.CLEAVE, K.PENETRATE, K.ABLATE])
	spray.cleave = 4
	spray.penetrate = 4
	spray.ablate = 1
	var u := _mech([spray, _gun(2, "plain")], [DRUM, SPITTER_I])
	var front := _foe()
	var back := _foe(30, 0, true)
	var sk := _fight([u], [front, back])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	var own := sk.entry_in_use(ms, ms.face(), back)
	assert_true(own.number_of(K.PENETRATE) == 1 and not own.has(K.CLEAVE), "the spray's own Spread and Penetrate gone: at the back, the drum's Penetrate 1 alone")
	assert_true(_use(sk, 0, front), "the spray")
	ms.face_index = 1
	var at_front := sk.entry_in_use(ms, ms.face(), front)
	assert_true(at_front.number_of(K.CLEAVE) == 1 and not at_front.has(K.PENETRATE), "carried to the front: the drum's Spread 1, the spray's Spread and Penetrate dropped (his: \"the drum should always be ignoring those\")")
	var at_back := sk.entry_in_use(ms, ms.face(), back)
	assert_true(at_back.number_of(K.PENETRATE) == 1 and not at_back.has(K.CLEAVE), "at the back: the drum's Penetrate 1")
	assert_eq([at_front.power, at_front.heat, at_front.number_of(K.ABLATE)], [3, 3, 1], "the drum's shot, the spray's Ablate riding")


func test_spitter_carries_a_gate_rapid_and_printed_rules_and_nothing_from_a_buff() -> void:
	var battery := _gun(2, "battery", [K.SUPPRESS])
	battery.gates = {"suppress": {"when": "target_status", "status": "brittled"}}
	var railgun := _gun(3, "railgun")
	railgun.ignores_armour = true
	var pulse := _gun(1, "pulse", [K.RAPID])
	var plain := _gun(2, "plain")
	var u := _mech([battery, railgun, pulse, plain, Face.buff("barrier", 1, 1)], [SPITTER_I])
	var foe := _foe(30, 3)
	var sk := _fight([u], [foe])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, foe), "the battery")
	ms.face_index = 3
	var lf := sk.entry_in_use(ms, ms.face(), foe)
	assert_true(lf.has(K.SUPPRESS) and lf.gates.has("suppress"), "its Suppress rides with its gate")
	assert_true(_use(sk, 1, foe), "the railgun")
	ms.face_index = 3
	assert_true(sk.entry_in_use(ms, ms.face(), foe).ignores_armour, "its printed rule rides: the plain gun ignores armour")
	assert_true(_use(sk, 2, foe), "the pulse gun")
	ms.face_index = 3
	assert_true(sk.entry_in_use(ms, ms.face(), foe).has(K.RAPID), "its Rapid rides (his: \"we have to watch the Rapid interaction\")")
	assert_true(_use(sk, 4, sk.mechs[0]), "a buff on itself")
	ms.face_index = 3
	lf = sk.entry_in_use(ms, ms.face(), foe)
	assert_true(not lf.has(K.RAPID) and not lf.ignores_armour, "the buff is the last used now, and it carries nothing")


func test_a_carried_rule_comes_whole_and_a_match_adds_its_count() -> void:
	var coriolis := _gun(2, "coriolis")
	coriolis.power_per_missing = 1
	coriolis.per_missing = 5
	var twin := _gun(2, "twin")
	twin.power_per_missing = 1
	twin.per_missing = 5
	var u := _mech([coriolis, twin, _gun(2, "plain")], [SPITTER_I])
	var foe := _foe()
	var sk := _fight([u], [foe])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, foe), "the Coriolis-like gun")
	ms.face_index = 2
	var plain := sk.entry_in_use(ms, ms.face(), foe)
	assert_eq([plain.power_per_missing, plain.per_missing], [1, 5], "the plain gun takes the rule whole")
	ms.face_index = 1
	var both := sk.entry_in_use(ms, ms.face(), foe)
	assert_eq([both.power_per_missing, both.per_missing], [2, 5], "one with the same rule: a match, its count added")


func test_a_carried_swap_takes_its_second_target_and_a_carried_lure_its_arrows() -> void:
	var translocator := _gun(0, "translocator", [K.SHOCK])
	translocator.swaps = true
	var whistle := _gun(0, "whistle", [K.LURE])
	whistle.braces = 1
	var u := _mech([translocator, whistle, _gun(2, "plain")], [SPITTER_I])
	var ally := _mech([_gun(1, "ally_gun")])
	var a := _foe()
	var b := _foe()
	var sk := _fight([u, ally], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	ms.assigned = false
	assert_true(sk.assign(0, a, b), "the translocator swaps two")
	ms.face_index = 2
	ms.assigned = false
	assert_true(sk.needs_second(ms), "the plain gun carries the Swap: it takes a second target")
	assert_false(sk.assign(0, a), "and is refused without one")
	assert_true(sk.assign(0, a, b), "and spent with one")
	assert_true(_use(sk, 1, a), "the whistle")
	ms.face_index = 2
	ms.assigned = false
	a.target = sk.mechs[1]
	assert_true(sk.lure_turns(ms, a).has(a), "the plain gun carries the Lure: the foe aiming at the ally would turn")
	assert_eq(sk.entry_in_use(ms, ms.face(), a).braces, 1, "and the whistle's brace")


func test_spitter_merges_into_a_pieces_form_from_the_last_ones() -> void:
	var embers := _gun(1, "embers", [K.ABLATE])
	embers.ablate = 2
	var u := _mech([embers, _gun(2, "plain")], [FORMS, SPITTER_I])
	var foe := _foe()
	var sk := _fight([u], [foe])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, foe), "the embers, as the branch remakes them")
	ms.face_index = 1
	var lf := sk.entry_in_use(ms, ms.face(), foe)
	assert_eq([lf.power, lf.number_of(K.SAP)], [5, 2], "the plain gun fires as its form")
	assert_eq(lf.number_of(K.CRYO), 2, "with the embers' form merged in")
	assert_false(lf.has(K.ABLATE), "never their printed Ablate, which no use of them fires")


func test_the_carry_survives_a_reboot_and_ends_with_the_skirmish() -> void:
	var embers := _gun(1, "embers", [K.ABLATE])
	embers.ablate = 2
	var u := _mech([embers, _gun(2, "plain")], [SPITTER_I])
	var sk := _fight([u], [_foe()])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, sk.field_foes()[0]), "the embers")
	sk.end_round()
	sk.start_round()
	assert_true(sk.reboot_mech(0), "a reboot")
	sk.end_round()
	sk.start_round()
	ms.face_index = 1
	assert_eq(sk.entry_in_use(ms, ms.face(), sk.field_foes()[0]).number_of(K.ABLATE), 2, "the embers are still the last used (his lean, confirmed: \"Your two leans are correct\")")
	var next := _fight([u], [_foe()])
	var ns: Skirmish.MechState = next.mechs[0]
	ns.face_index = 1
	assert_eq(next.entry_in_use(ns, ns.face(), next.field_foes()[0]).number_of(K.ABLATE), 0, "a new skirmish: nothing used in it yet")


func test_a_line_under_another_condition_is_its_own_and_a_match_merges() -> void:
	var on_brittle := {"when": "target_status", "status": "brittled"}
	var on_ablating := {"when": "target_status", "status": "ablating", "stacks": 2}
	var battery := _gun(1, "battery", [K.SUPPRESS])
	battery.gates = {"suppress": on_brittle}
	var charge := _gun(1, "charge", [K.SUPPRESS])
	charge.gates = {"suppress": on_ablating}
	var stun := _gun(1, "stun", [K.SUPPRESS])
	var open := stun.duplicate_face()
	open.merge_from(battery)
	assert_true(open.gates.is_empty() and open.extra_lines.size() == 1, "a plain Suppress and a gated one: two lines, never merged (his: \"those should not get merged\")")
	var both := charge.duplicate_face()
	both.merge_from(battery)
	assert_eq(both.keyword_lines().map(func(l: Dictionary) -> Dictionary: return l["gate"]), [on_ablating, on_brittle], "two conditions: a line each")
	var twice := battery.duplicate_face()
	twice.merge_from(battery)
	assert_true(twice.extra_lines.is_empty() and twice.gates["suppress"] == on_brittle, "the same condition: one line")
	var u := _mech([both])
	var brittle := _foe()
	var ablating := _foe()
	var bare := _foe()
	var sk := _fight([u], [brittle, ablating, bare])
	Effects.stack(brittle, Effects.STATUS["brittled"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	Effects.stack(ablating, Effects.STATUS["ablating"], Effects.SKIRMISH, "test", 2, Effects.DECAY_NONE)
	assert_true(Effects.gate_holds(u, both, K.SUPPRESS, brittle), "it lands where the first line would")
	assert_true(Effects.gate_holds(u, both, K.SUPPRESS, ablating), "and where the second would")
	assert_false(Effects.gate_holds(u, both, K.SUPPRESS, bare), "and nowhere neither would")
	assert_eq(sk.shut_gates(sk.mechs[0], both, bare), [K.SUPPRESS], "so the die strikes its chip over a bare Sprite alone")
	assert_true(both.has_unique_rule(), "the die stars its conditions")
	assert_eq(both.describe().count("suppress"), 2, "and the readout says both lines")
	var embers := _gun(1, "embers", [K.ABLATE])
	embers.ablate = 2
	var lit := _gun(1, "lit", [K.ABLATE])
	lit.ablate = 1
	lit.merge_from(embers)
	assert_true(lit.number_of(K.ABLATE) == 3 and lit.extra_lines.is_empty(), "plain on both: a match, one line at the sum, no math left to the player")


func test_every_rule_the_star_shows_is_one_the_merge_carries() -> void:
	for field in Face.RULE_FIELDS:
		var f := Face.attack(1, I)
		match typeof(f.get(field)):
			TYPE_BOOL:
				f.set(field, true)
			TYPE_INT:
				f.set(field, 2)
			TYPE_STRING:
				f.set(field, "brittled")
			TYPE_ARRAY:
				f.set(field, [{"status": "hardened", "stacks": 1, "cap": 0}])
		assert_true(f.has_unique_rule(), "%s shows the star" % field)
		var g := Face.attack(1, I)
		g.merge_from(f)
		assert_eq(g.get(field), f.get(field), "%s is carried" % field)


func test_spitter_ii_turns_every_shot_on_every_foe_and_no_area_rides() -> void:
	var u := _mech([_gun(3, "gun_a")], [SHAPES, SPITTER_II])
	var a := _foe()
	var b := _foe()
	var c := _foe(30, 0, true)
	var sk := _fight([u], [a, b, c])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	var lf := sk.entry_in_use(ms, ms.face(), a)
	assert_true(lf.reaches_all, "the shot reaches every foe")
	assert_false(lf.has_area(), "no Spread or Penetrate rides a reach over every foe")
	assert_true(_use(sk, 0, a), "fired")
	assert_eq([a.hp, b.hp, c.hp], [27, 27, 27], "every foe takes the whole 3")


func test_the_last_use_is_carried_by_a_copy() -> void:
	var u := _mech([_gun(1, "gun_a"), _gun(1, "gun_b")], [STALKER_I])
	var front := _foe()
	var back := _foe(30, 0, true)
	var sk := _fight([u], [front, back])
	assert_true(_use(sk, 1, back), "a shot at the back rank")
	var copy: Skirmish = SaveGame.clone_skirmish(sk)
	assert_eq([copy.mechs[0].die.faces.find(copy.mechs[0].last_used), copy.mechs[0].last_shape], [1, Skirmish.AREA_COLUMN], "the copy knows the last use and its shape")


func test_the_bot_counts_a_switch_worth_its_coating() -> void:
	var u := _mech([_gun(2, "gun_a")], [STALKER_I])
	var front := _foe()
	var back := _foe(30, 0, true)
	var sk := _fight([u], [front, back])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, front), "a shot at the front")
	var bot := Policy.new()
	assert_true(bot.coating_worth(sk, ms, COAT) > 0.0, "the first stack is worth its bite")
	_coat(u, 1)
	assert_eq(bot.coating_worth(sk, ms, COAT), 0.0, "a stack more is worth nothing while no foe wears armour")


## The shape is the rank the use was aimed at, read before its hit fells the target.
func test_a_kill_keeps_the_shape_it_was_aimed_at() -> void:
	var u := _mech([_gun(9, "gun_a"), _gun(9, "gun_b")], [STALKER_I])
	var sk := _fight([u], [_foe(5), _foe(30), _foe(5, 0, true), _foe(30, 0, true)])
	var front_weak: Foe = sk.field_foes()[0]
	var front: Foe = sk.field_foes()[1]
	var back_weak: Foe = sk.field_foes()[2]
	assert_true(_use(sk, 0, front_weak), "a front shot that kills")
	assert_false(front_weak.alive(), "the target fell")
	assert_true(_use(sk, 1, front), "the front again")
	assert_eq(Effects.stacks_of(u, COAT), 0, "front after a front kill: the same shape, nothing")
	assert_true(_use(sk, 0, back_weak), "a back shot that kills")
	assert_eq(Effects.stacks_of(u, COAT), 1, "Spread to Penetrate, the kill or no")
	assert_true(_use(sk, 1, front), "the front")
	assert_eq(Effects.stacks_of(u, COAT), 2, "and Penetrate to Spread after a back kill")


## A keyword under a condition lands where a line of it holds, at the sum of the lines that do,
## whatever the keyword (the gate was Suppress's alone).
func test_a_numbered_keyword_lands_by_its_lines() -> void:
	var gated := _gun(1, "gated", [K.ABLATE])
	gated.ablate = 2
	gated.gates = {"ablate": {"when": "target_status", "status": "brittled"}}
	var plain := _gun(1, "plain", [K.ABLATE])
	plain.ablate = 1
	var u := _mech([gated, plain], [SPITTER_I])
	var bare := _foe()
	var brittle := _foe()
	var sk := _fight([u], [bare, brittle])
	Effects.stack(brittle, Effects.STATUS["brittled"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_true(_use(sk, 0, bare), "the gated gun at a Sprite without Brittle")
	assert_eq(Effects.stacks_of(bare, "ablating"), 0, "its Ablate does not land")
	assert_true(_use(sk, 1, bare), "the plain gun, the gated one's line carried")
	assert_eq(Effects.stacks_of(bare, "ablating"), 1, "its own line alone lands: 1")
	assert_true(_use(sk, 0, brittle), "the gated gun again, the plain one's line carried")
	assert_eq(Effects.stacks_of(brittle, "ablating"), 3, "on a Brittle Sprite both lines land: 2 and 1")


## The bot counts the heat a drum's shot fires at, whatever its piece prints.
func test_the_bot_reads_the_drums_heat() -> void:
	var can := _gun(0, "can")
	can.heat = 0
	var u := _mech([can], [DRUM])
	var sk := _fight([u], [_foe()])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(Policy.heat_of(sk, ms, ms.die.faces[0]), 3, "a piece printing no heat fires at the drum's 3")


## Stalker II's three hits each split where a module splits the shot (the Split-cycle Breech's: a hit
## two of half its number), so a lone target takes six of the halves, as three hits would.
func test_a_lone_targets_three_hits_each_split() -> void:
	const SPLIT := {"id": "test_split", "name": "Test Split", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "split_strikes", "value": 2}]}
	var u := _mech([_gun(4, "gun_a")], [SHAPES, STALKER_II, SPLIT])
	var lone := _foe(60)
	var sk := _fight([u], [lone])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_eq(sk.entry_in_use(ms, ms.face(), lone).strikes, 6, "three hits, each two halves")
	assert_true(_use(sk, 0, lone), "fired")
	assert_eq(lone.hp, 48, "six hits of 2")


## Spitter I is a weapon's ("Weapons Gain:"): a debuff that fires as itself gains nothing, and one the
## drum fires as its shot, a weapon's then, gains the carry.
func test_spitter_carries_onto_a_weapon_alone_and_a_drums_shot_is_one() -> void:
	var embers := _gun(1, "embers", [K.ABLATE])
	embers.ablate = 2
	var debuff := _gun(0, "probe", [K.LURE])
	var u := _mech([embers, debuff], [SPITTER_I])
	var foe := _foe()
	var sk := _fight([u], [foe])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, foe), "the embers")
	ms.face_index = 1
	assert_false(sk.entry_in_use(ms, ms.face(), foe).has(K.ABLATE), "a debuff fired as itself: no weapon, so it gains nothing")
	var drummed := _mech([embers.duplicate_face(), debuff.duplicate_face()], [DRUM, SPITTER_I])
	var sk2 := _fight([drummed], [_foe()])
	var ms2: Skirmish.MechState = sk2.mechs[0]
	assert_true(_use(sk2, 0, sk2.field_foes()[0]), "the embers through the drum")
	ms2.face_index = 1
	var shot := sk2.entry_in_use(ms2, ms2.face(), sk2.field_foes()[0])
	assert_true(shot.is_weapon() and shot.number_of(K.ABLATE) == 2, "the drum fires the debuff as a weapon's shot, and it gains the carry")
