extends TestCase

## The Cottonmouth's branches (Ryan, 28 November), on synthetic passives and pieces: Stalker I's
## Caustic Coating gained as a weapon's use switches shape (Spread at the front rank, Penetrate at the
## back) from the last use's, none after a use with no shape; the coating's pierce, a point of armour a
## stack on every hit, and its flat +2 on a hit that leaves no armour, an area's hit included; Stalker
## II's three strikes where only the target would be hit; Spitter I's carry of the last used
## component's keywords (a number adding to the use's own, Spread and Penetrate left to the drum, a
## gate with its keyword, Rapid riding) and its printed rules, nothing from a component of the same
## name or a buff; Spitter II's shots on every foe, no area riding them; and the machine's memory of
## its last use carried by a copy. The statuses are the engine's; the passives and their numbers are
## the test's.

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
	assert_eq(sk.live_face(ms, ms.face(), lone).strikes, 3, "nothing beside it, nothing behind: the shot fires as 3x3")
	assert_true(_use(sk, 0, lone), "fired")
	assert_eq(lone.hp, 21, "three hits of 3 on the one foe")


func test_a_target_with_company_in_its_shape_takes_one() -> void:
	var u := _mech([_gun(3, "gun_a")], [SHAPES, STALKER_II])
	var a := _foe()
	var b := _foe()
	var sk := _fight([u], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	var lf := sk.live_face(ms, ms.face(), a)
	assert_eq(lf.strikes, 1, "a foe beside it in the Spread: the shot as ever")
	assert_true(lf.has(K.CLEAVE), "with the shape's Spread")


func test_spitter_carries_the_last_components_keywords_a_number_adding() -> void:
	var embers := _gun(1, "embers", [K.ABLATE, K.BRITTLE, K.CLEAVE])
	embers.ablate = 2
	embers.brittle = 1
	embers.cleave = 2
	var flak := _gun(2, "flak", [K.BRITTLE])
	flak.brittle = 2
	var flak2 := _gun(2, "flak", [K.BRITTLE])
	flak2.brittle = 2
	var u := _mech([embers, flak, flak2], [SPITTER_I])
	var foe := _foe()
	var sk := _fight([u], [foe])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, foe), "the embers first")
	ms.face_index = 1
	var lf := sk.live_face(ms, ms.face(), foe)
	assert_eq(lf.number_of(K.ABLATE), 2, "its Ablate rides the flak")
	assert_eq(lf.number_of(K.BRITTLE), 3, "and its Brittle adds to the flak's own (his: \"add, not replace\")")
	assert_false(lf.has(K.CLEAVE), "its Spread left to the drum (his: \"Spread and penetrate should still be ignored\")")
	assert_true(_use(sk, 1, foe), "the flak")
	ms.face_index = 2
	assert_eq(sk.live_face(ms, ms.face(), foe).number_of(K.BRITTLE), 2, "a flak after a flak: one name, nothing carried")
	assert_eq(sk.live_face(ms, ms.face(), foe).number_of(K.ABLATE), 0, "and nothing from the embers before it")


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
	var lf := sk.live_face(ms, ms.face(), foe)
	assert_true(lf.has(K.SUPPRESS) and lf.gates.has("suppress"), "its Suppress rides with its gate")
	assert_true(_use(sk, 1, foe), "the railgun")
	ms.face_index = 3
	assert_true(sk.live_face(ms, ms.face(), foe).ignores_armour, "its printed rule rides: the plain gun ignores armour")
	assert_true(_use(sk, 2, foe), "the pulse gun")
	ms.face_index = 3
	assert_true(sk.live_face(ms, ms.face(), foe).has(K.RAPID), "its Rapid rides (his: \"we have to watch the Rapid interaction\")")
	assert_true(_use(sk, 4, sk.mechs[0]), "a buff on itself")
	ms.face_index = 3
	lf = sk.live_face(ms, ms.face(), foe)
	assert_true(not lf.has(K.RAPID) and not lf.ignores_armour, "the buff is the last used now, and it carries nothing")


func test_spitter_ii_turns_every_shot_on_every_foe_and_no_area_rides() -> void:
	var u := _mech([_gun(3, "gun_a")], [SHAPES, SPITTER_II])
	var a := _foe()
	var b := _foe()
	var c := _foe(30, 0, true)
	var sk := _fight([u], [a, b, c])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	var lf := sk.live_face(ms, ms.face(), a)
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
	assert_eq([copy.mechs[0].last_entry, copy.mechs[0].last_shape], [1, Skirmish.AREA_COLUMN], "the copy knows the last use and its shape")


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
