extends TestCase

## A folded die (the Clydesdale's batteries; Ryan, 11 November: "One half at a time, yes, not two
## dice spinning. The active half should persist between skirmishes, too"; "My intent was for the
## flipper to be shared between the two, so it's the same piece with one cooldown"). Synthetic, as
## every test of a passive: a turner fixed first, then two batteries of four, the first's blows 1
## to 4 and the second's 11 to 14, so an entry's place says which battery it is.

const L := Face.Reach.DIRECT
const FOLD_PASSIVE := {"id": "test_fold", "name": "Fold", "description": "", "effects": [{"trigger": "static", "effect": "fold_die", "value": 4}]}


## The turner: Rapid, as the Changeover was until 2 December, or Instant, as Ryan's of that day is
## ("Changeover: Instant. Resolve: Swap Carriages.").
func _turner(instant := false) -> Face:
	var d := {"kind": "buff", "targets": "self", "keywords": ["instant"], "turns_die": true} if instant \
		else {"kind": "buff", "targets": "self", "keywords": ["rapid"], "cooldown": 1, "turns_die": true}
	var f := Face.from_dict(d)
	f.fixed = true
	f.component = "test_turner"
	return f


func _folded_unit(fold: bool = true, instant := false) -> Unit:
	var faces: Array = [_turner(instant)]
	for p in [1, 2, 3, 4, 11, 12, 13, 14]:
		faces.append(Face.attack(p, L))
	var u := Unit.mech(0, "A", Vector2i.ZERO)
	u.shield = 40
	u.shield_max = 40
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of(faces)
	if fold:
		u.grant_passive(FOLD_PASSIVE)
	return u


func _fight(u: Unit, seed_value: int) -> Skirmish:
	var sk := Skirmish.new(seed_value)
	sk.add_mech(u)
	sk.add_foes([Foe.make("revenant", 500, 1)])
	sk.begin()
	sk.start_round()
	return sk


## Spend the turner, on itself, from the entry showing.
func _turn(sk: Skirmish) -> bool:
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	return sk.assign(0, ms)


func test_the_batteries_and_the_turner_by_their_places() -> void:
	var u := _folded_unit()
	assert_eq(Effects.folds_die(u), 4, "batteries of four")
	assert_eq(Effects.live_entries(u, u.die), [0, 1, 2, 3, 4], "the turner and the first battery up")
	assert_eq(Effects.stowed_entries(u, u.die), [5, 6, 7, 8], "the second stowed")
	assert_eq(Effects.carriage_up(u), 1, "Alpha active before any swap")
	assert_true(Effects.turn_die(u), "turned: the second up")
	assert_eq(Effects.stacks_of(u, "changed_over"), 2, "which Changed Over counts")
	assert_eq(Effects.live_entries(u, u.die), [0, 5, 6, 7, 8], "the turner live on both batteries")
	assert_eq(Effects.stowed_entries(u, u.die), [1, 2, 3, 4], "the first stowed")
	assert_false(Effects.turn_die(u), "turned back: the first up")
	assert_eq(Effects.stacks_of(u, "changed_over"), 1, "its chip counting the first")
	var plain := _folded_unit(false)
	assert_eq(Effects.folds_die(plain), 0, "a die with no fold")
	assert_eq(Effects.live_entries(plain, plain.die), [], "rolls among every entry")
	assert_eq(Effects.stowed_entries(plain, plain.die), [], "and stows none")


func test_a_folded_die_rolls_its_battery_up_and_its_turner_alone() -> void:
	var seen := {}
	for seed_value in range(60):
		var sk := _fight(_folded_unit(), seed_value)
		var ms: Skirmish.MechState = sk.mechs[0]
		seen[ms.face_index] = true
		sk.rerolls_left = 3
		for k in range(3):
			sk.reroll([0])
			seen[ms.face_index] = true
	assert_eq(seen.size(), 5, "the opening roll and the rerolls land on five entries over sixty fights")
	for i in seen.keys():
		assert_true(int(i) <= 4, "the turner or the first battery, never the battery stowed (%d)" % int(i))


func test_the_turner_raises_the_other_battery_and_its_free_roll_lands_there() -> void:
	for seed_value in range(20):
		var u := _folded_unit()
		var sk := _fight(u, seed_value)
		var ms: Skirmish.MechState = sk.mechs[0]
		assert_true(_turn(sk), "the turner spent on itself")
		assert_eq(Effects.carriage_up(u), 2, "Bravo active")
		assert_true(ms.face_index >= 5, "Rapid's free roll on the battery it raised, never the turner (%d)" % ms.face_index)
		assert_false(ms.assigned, "and the machine acts again")
		assert_true(Effects.is_entry_disabled(u, 0), "the turner dark for the round: one entry, one cooldown")
	var u2 := _folded_unit()
	var s2 := _fight(u2, 7)
	_turn(s2)
	s2.rerolls_left = 8
	for k in range(8):
		s2.reroll([0])
		var at: int = s2.mechs[0].face_index
		assert_true(at == 0 or at >= 5, "a reroll after the turn stays on the raised battery and its turner (%d)" % at)


func test_the_battery_up_stays_from_fight_to_fight_and_a_battle_opens_on_the_first() -> void:
	var u := _folded_unit()
	var sk := _fight(u, 4)
	assert_true(_turn(sk), "turned in the first fight")
	Effects.end_skirmish(u)
	assert_eq(Effects.carriage_up(u), 2, "the fight's end keeps Bravo active")
	for seed_value in range(30):
		var next := _fight(u, seed_value)
		var at: int = next.mechs[0].face_index
		assert_true(at == 0 or at >= 5, "the next fight opens on the second battery (%d)" % at)
		Effects.end_skirmish(u)
	Effects.end_battle(u)
	assert_false(Effects.has(u, "changed_over"), "the battle's end lets it go, so the next battle opens on the first")
	assert_eq(Effects.live_entries(u, u.die), [0, 1, 2, 3, 4], "the first battery up again")
	_fight(u, 5)
	assert_eq(Effects.stacks_of(u, "changed_over"), 1, "and the next battle's first fight counts it")


func test_changed_over_is_always_on_a_folded_die_and_shows_its_carriage() -> void:
	# Ryan, 2 December: "The ability should always be present, showing which of the sets is active";
	# its mark "something that shows A or B for the two sets, so you don't need to tap".
	var u := _folded_unit()
	_fight(u, 3)
	assert_eq(Effects.stacks_of(u, "changed_over"), 1, "a fight opens with its chip on Alpha")
	assert_true(Effects.is_ability("changed_over"), "an Ability, so nothing purges it")
	assert_eq(Terms.glyph_at("changed_over", 1), "carriage_a", "its chip wears A on Alpha")
	assert_eq(SkirmishScreen.stack_count("changed_over", 1), "", "and no number: the letter says it")
	assert_false(MechRig.holds_form(u, "changed_over"), "the model keeps Alpha on deck")
	Effects.turn_die(u)
	assert_eq(Terms.glyph_at("changed_over", 2), "carriage_b", "B on Bravo")
	for n in [1, 2]:
		var coming := SkirmishScreen._coming_rows({"changed_over": {"stacks": n}}, [], SkirmishScreen.status_glyph, SkirmishScreen._chip_colour)
		assert_eq(str(coming[0][0]), ["carriage_a", "carriage_b"][n - 1], "and a swap on its way wears the Carriage it brings")
	assert_eq(SkirmishScreen.stack_count("changed_over", 2), "", "still no number")
	assert_true(MechRig.holds_form(u, "changed_over"), "the model raises Bravo at 2")
	var plain := _folded_unit(false)
	_fight(plain, 3)
	assert_false(Effects.has(plain, "changed_over"), "a die that does not fold carries none")


func test_a_turner_on_a_die_that_does_not_fold_turns_nothing() -> void:
	var u := _folded_unit(false)
	var sk := _fight(u, 2)
	assert_true(_turn(sk), "spent")
	assert_false(Effects.has(u, "changed_over"), "no battery to turn to")


func test_every_folded_chassis_has_its_turner_and_a_model_holding_the_raised_battery() -> void:
	# Content and models alike: a chassis whose passive folds its die fills two batteries with its
	# hardpoints, fixes a piece that turns it, and its model holds the second battery up as the
	# form of Changed Over's name (the model's half of the turn).
	var db := ContentDB.load_default()
	var folded := 0
	for id in db.chassis.keys():
		var c: Dictionary = db.chassis[id]
		var u := db.make_mech(str(id))
		var h := Effects.folds_die(u)
		if h <= 0:
			continue
		folded += 1
		assert_eq(int(c.get("hardpoints", 0)), 2 * h, "%s: two batteries of %d" % [id, h])
		var turns := false
		for f in u.die.faces:
			if f.fixed and f.turns_die:
				turns = true
		assert_true(turns, "%s: a fixed piece turns it" % id)
		var forms = MechRig.load_sidecar(str(id)).get("forms", {})
		assert_true(forms is Dictionary and (forms as Dictionary).has("changed_over"), "%s: its model raises its second battery" % id)
	assert_true(folded > 0, "a folded die in content")


## An Instant turner's roll never lands on itself (Ryan, 9 December: "Clydesdale switchover
## shouldn't be able to roll switchover"): it lands among the Carriage it swapped to, and nothing
## goes dark, so a team reroll may bring it round to be used again.
func test_an_instant_turner_swaps_and_its_roll_never_lands_on_itself() -> void:
	var again := false
	for seed_value in range(40):
		var u := _folded_unit(true, true)
		var sk := _fight(u, seed_value)
		var ms: Skirmish.MechState = sk.mechs[0]
		assert_true(_turn(sk), "the turner used on itself")
		assert_eq(Effects.carriage_up(u), 2, "Bravo active")
		assert_false(ms.assigned, "and the machine acts again")
		assert_false(Effects.is_entry_disabled(u, 0), "nothing goes dark")
		assert_true(ms.face_index >= 5, "its roll among Bravo alone, never the turner (%d)" % ms.face_index)
		sk.rerolls_left = 8
		for k in range(8):
			sk.reroll([0])
			if ms.face_index == 0:
				break
		if ms.face_index == 0:
			again = true
			assert_true(_turn(sk), "a team reroll brought it round: used again")
			assert_eq(Effects.carriage_up(u), 1, "Alpha active again")
			assert_true(ms.face_index >= 1 and ms.face_index <= 4, "its roll among Alpha alone (%d)" % ms.face_index)
	assert_true(again, "over forty fights a reroll brought it round")
	var f := Face.from_dict({"kind": "buff", "targets": "self", "keywords": ["instant"], "turns_die": true})
	assert_true(f.rule_phrases().has(Templates.say("rule.turns_die_roll")), "its line says its roll leaves it out")
	assert_true(f.describe().contains(Templates.say("rule.turns_die_roll")), "and so does its compact line")
	var rapid := Face.from_dict({"kind": "buff", "targets": "self", "keywords": ["rapid"], "turns_die": true})
	assert_eq(rapid.turner_roll_text(), "", "a Rapid turner's own rule says it already")


const WORKHORSE_ONE := {"id": "test_swap_buffs", "name": "Swap Buffs", "description": "", "effects": [
	{"trigger": "on_carriage_swap", "effect": "stack_status", "value": "braced", "stacks": 1, "when": "carriage", "carriage": 2},
	{"trigger": "on_carriage_swap", "effect": "stack_status", "value": "overcharged", "stacks": 1, "when": "carriage", "carriage": 1}]}
const WORKHORSE_TWO := {"id": "test_swap_act", "name": "Swap Act", "description": "", "effects": [{"trigger": "static", "effect": "swap_and_act", "once": "round"}]}
const TEAM_REROLL := {"id": "test_turn_reroll", "name": "Turn Reroll", "description": "", "effects": [{"trigger": "on_turn_start", "effect": "gain_rerolls", "value": 1}]}


func test_a_swap_toward_bravo_armours_and_toward_alpha_empowers() -> void:
	# The Clydesdale's Workhorse I (Ryan, 2 December): "Swapping Carriages from Alpha to Bravo gives 1
	# Armoured. Swapping from Bravo to Alpha gives 1 Empowered."
	var u := _folded_unit(true, true)
	u.grant_passive(WORKHORSE_ONE)
	var sk := _fight(u, 1)
	assert_true(_turn(sk), "swapped to Bravo")
	assert_eq([Effects.stacks_of(u, "braced"), Effects.stacks_of(u, "overcharged")], [1, 0], "Alpha to Bravo: 1 Armoured")
	assert_true(_turn(sk), "and back")
	assert_eq([Effects.stacks_of(u, "braced"), Effects.stacks_of(u, "overcharged")], [1, 1], "Bravo to Alpha: 1 Empowered, the Armoured standing")
	sk.end_round()
	sk.start_round()
	assert_eq(Effects.stacks_of(u, "braced"), 0, "the Armoured on its own clock, gone as the next round opens")


func test_the_first_plain_use_each_round_swaps_and_acts_again() -> void:
	# The Clydesdale's Workhorse II (Ryan, 2 December): "The first non-Rapid, non-Instant component used
	# each round gains: Resolve: Swap Carriages. The Clydesdale may act again this turn."
	var u := _folded_unit(true, true)
	u.grant_passive(WORKHORSE_TWO)
	var sk := _fight(u, 2)
	var ms: Skirmish.MechState = sk.mechs[0]
	var foe: Foe = sk.field_foes()[0]
	assert_true(_turn(sk), "the Instant turner first")
	assert_eq(Effects.carriage_up(u), 2, "its own swap: Bravo")
	assert_false(Effects.swap_and_act(u).is_empty(), "an Instant use leaves the swap for the next use")
	ms.face_index = 5
	assert_true(sk.assign(0, foe), "Bravo's first gun at the Sprite")
	assert_eq(Effects.carriage_up(u), 1, "the first plain use swaps back to Alpha")
	assert_false(ms.assigned, "and gives the turn back")
	assert_true(ms.face_index <= 4, "its roll among Alpha and the turner (%d)" % ms.face_index)
	assert_true(Effects.swap_and_act(u).is_empty(), "taken for the round")
	ms.face_index = 1
	assert_true(sk.assign(0, foe), "a second plain use")
	assert_eq(Effects.carriage_up(u), 1, "swaps nothing")
	assert_true(ms.assigned, "and the turn is done")
	sk.end_round()
	sk.start_round()
	assert_false(Effects.swap_and_act(u).is_empty(), "the next round it is there again")


func test_a_turn_start_reroll_is_the_teams() -> void:
	# The Clydesdale's Versatile II (Ryan, 2 December): "Turn Start: Gain 1 Reroll."
	var u := _folded_unit()
	u.grant_passive(TEAM_REROLL)
	var sk := _fight(u, 1)
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND + 1, "the round's two and one more")
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND + 1, "every round")


func test_a_step_may_add_module_slots_as_its_tier_buys_it() -> void:
	# The Clydesdale's Versatile (Ryan, 2 December): "The Clydesdale gains 1 extra Module Slot", on a
	# synthetic frame of two slots.
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	db.components["test_gun"] = {"id": "test_gun", "name": "Test Gun", "face": {"kind": "attack", "reach": "direct", "power": 3, "heat": 1}}
	var slot := {"trigger": "static", "effect": "module_slot", "value": 1}
	var other := {"trigger": "static", "effect": "free_reroll", "value": 1}
	db.chassis["test_wide"] = {"id": "test_wide", "name": "Test Wide", "designation": "TW-1", "codex": "", "flavour": "", "tier": 1,
		"hull": 20, "shield": 10, "armour": 0, "heat_max": 12, "movespeed": 3, "size": "medium", "traits": ["hover"],
		"hardpoints": 1, "module_slots": 2, "fixed": [], "loadout": ["test_gun"], "passive": null,
		"branches": [
			{"id": "wide", "name": "Wide", "steps": [{"description": "Wide one.", "effects": [slot]}, {"description": "Wide two.", "effects": [slot]}]},
			{"id": "narrow", "name": "Narrow", "steps": [{"description": "Narrow one.", "effects": [other]}, {"description": "Narrow two.", "effects": [other]}]}]}
	assert_eq(db.module_slots("test_wide"), 2, "its chassis's two")
	assert_eq(db.module_slots("test_wide", ["wide"]), 3, "a step that adds one")
	assert_eq(db.module_slots("test_wide", ["wide", "wide"]), 4, "both steps")
	assert_eq(db.module_slots("test_wide", ["wide", "wide"], 2), 3, "only what the machine's tier has bought")
	assert_eq(db.module_slots("test_wide", ["narrow", "wide"]), 3, "the mixed build one")
	assert_eq(db.module_slots("test_wide", ["fire"]), 2, "an illegal pick adds none")
	var mods: Array = db.modules.keys().slice(0, 4)
	assert_eq(db.make_mech("test_wide", 1, Vector2i.ZERO, null, mods).modules.size(), 2, "a machine fits as many as its slots")
	assert_eq(db.make_mech("test_wide", 1, Vector2i.ZERO, null, mods, ["wide", "wide"]).modules.size(), 4, "and as many as its steps add")
