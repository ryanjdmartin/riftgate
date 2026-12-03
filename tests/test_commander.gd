extends TestCase

## The commander's powers (the bible's section 8, built 3 December on Ryan's "I'd rather have this in
## play. Go with two slots"): powers the hangar picks, each on its own cooldown in rounds counted as
## a component's is, every one up as each skirmish opens, and the seven effects the engine runs. The
## engine's checks run on the tests' own power records and dice, never on a content entry's; the
## content's checks hold for whatever content says.

const L := Face.Reach.DIRECT
## A roll read: a stack of Power each time its machine's die rolls (the Giant Sloth's engine, a
## synthetic passive).
const ROLLED := {"id": "test_rolled", "name": "Rolled", "description": "", "effects": [
	{"trigger": "on_rolled", "effect": "stack_status", "value": "power"}]}
const STEP := {"id": "test_step", "name": "Step", "description": "", "effects": [{"trigger": "static", "effect": "step_die", "value": 1}]}


func _power(effect: String, cooldown: int = 1, value: int = 0) -> Dictionary:
	return {"id": "test_" + effect, "name": "Test " + effect, "effect": effect, "value": value, "cooldown": cooldown, "ready": 0}


func _mech(name: String, d: Die, shield: int = 40, hull: int = 200) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = shield
	u.shield_max = shield
	u.hull = hull
	u.hull_max = hull
	u.die = d
	return u


## A die of two weapons, a buff and a blank, its entries by place: 0 and 1 weapons, 2 a buff, 3 blank.
func _mixed() -> Die:
	return Die.of([Face.attack(10, L), Face.attack(20, L), Face.buff("braced", 1), Face.blank()])


## A fight of the machines given against one foe that barely scratches, the powers set and the
## round open, the undo kept as the screen keeps it.
func _fight(units: Array, powers: Array, seed_value: int = 7) -> Skirmish:
	var sk := Skirmish.new(seed_value)
	sk.keeps_undo = true
	for u in units:
		sk.add_mech(u)
	sk.add_foes([Foe.make("revenant", 500, 1)])
	sk.set_powers(powers)
	sk.begin()
	sk.start_round()
	return sk


func _power_of(sk: Skirmish, mi: int) -> int:
	return Effects.stacks_of(sk.mechs[mi].unit, "power")


# ---------------------------------------------------------------- content

## Every power content runs builds into a fight's record, the defaults are content's first, one a
## slot, and a hangar's picks are made legal: known, each once, the slots filled from the defaults.
func test_content_powers_build_and_the_picks_are_made_legal() -> void:
	var db := ContentDB.load_default()
	var ids := Commander.ids(db)
	var slots := Commander.slots(db)
	assert_true(slots >= 1 and slots <= Commander.MAX_SLOTS, "content sets 1 to %d slots" % Commander.MAX_SLOTS)
	assert_true(ids.size() >= slots, "as many powers run as the slots a squad fills")
	assert_eq(Commander.defaults(db), ids.slice(0, slots), "the defaults are content's first, one a slot")
	for rec in Commander.build(ids, db):
		assert_true(Commander.EFFECTS.has(str(rec["effect"])), "%s runs an effect the engine knows" % rec["id"])
		assert_eq(int(rec["ready"]), 0, "%s is up as it is built" % rec["id"])
		assert_true(int(rec["cooldown"]) >= 0, "%s has a cooldown of 0 or more" % rec["id"])
		assert_false(Commander.description(str(rec["id"]), db).contains("{value}"), "%s's lines fill their number" % rec["id"])
	assert_eq(Commander.build(["no_such_power"], db), [], "an id content lacks builds nothing")
	var last: String = str(ids[ids.size() - 1])
	assert_eq(Commander.legal([last, last, "no_such_power"], db)[0], last, "a pick kept in its slot")
	assert_eq(Commander.legal([last, last, "no_such_power"], db).size(), slots, "a duplicate and an unknown dropped, the defaults filling the rest")
	assert_eq(Commander.legal([], db), Commander.defaults(db), "no picks: the defaults")


# ---------------------------------------------------------------- the cooldown

## A cooldown of N leaves the power dark for the rest of its round and the next N, as a
## component's: used in round 1 with a cooldown of 2, it is up again in round 4. A cooldown of 0 is
## once a round. A new skirmish opens with every power up.
func test_a_cooldown_counts_as_a_components_and_each_skirmish_opens_with_every_power_up() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("rerolls", 2, 1), _power("rerolls", 0, 1)])
	assert_eq([sk.power_dark_rounds(0), sk.power_dark_rounds(1)], [0, 0], "both up as the skirmish opens")
	var rolls := sk.rerolls_left
	assert_true(sk.use_power(0), "the first used")
	assert_eq(sk.rerolls_left, rolls + 1, "its rerolls gained")
	assert_eq(sk.power_dark_rounds(0), 3, "dark this round and the next two")
	assert_false(sk.use_power(0), "and refused while dark")
	assert_true(sk.use_power(1), "the cooldown-0 power used")
	assert_false(sk.use_power(1), "once a round")
	for r in [2, 3]:
		sk.end_round()
		sk.start_round()
		assert_false(sk.can_use_power(0), "round %d: still dark" % r)
		assert_true(sk.can_use_power(1), "round %d: the cooldown-0 power up again" % r)
	sk.end_round()
	sk.start_round()
	assert_eq(sk.power_dark_rounds(0), 0, "round 4: up")
	assert_true(sk.use_power(0), "and used")
	var next := _fight([_mech("A", Die.single(Face.attack(10, L)))], sk.powers)
	assert_eq(next.power_dark_rounds(0), 0, "the next skirmish: every power up, whatever the last left")
	var bare := _fight([_mech("A", Die.single(Face.attack(10, L)))], [])
	assert_false(bare.can_use_power(0), "a fight no commander leads has no power to use")


## A power that would change nothing is refused, so no cooldown is spent on it, and none is used
## off the player's turn.
func test_a_power_that_would_change_nothing_is_refused() -> void:
	var u := _mech("A", _mixed(), 40)
	var sk := _fight([u], [_power("shield_fill"), _power("heat_dump"), _power("hold"), _power("call")])
	var ms := sk.mechs[0]
	assert_false(sk.can_use_power(0, 0), "a full Shield: no Shield Boost")
	assert_false(sk.can_use_power(1, 0), "no Heat: no Coolant Dump")
	ms.face_index = 3
	assert_false(sk.can_use_power(2, 0), "a blank held: refused")
	assert_false(sk.can_use_power(3, 0, 3), "a blank called: refused")
	assert_false(sk.can_use_power(3, 0, 0) and sk.can_use_power(3, 0, 3), "a blank is no pick")
	ms.face_index = 0
	assert_false(sk.can_use_power(3, 0, 0), "the entry showing called: refused")
	assert_false(sk.can_use_power(3, 0, 9), "an entry the die lacks: refused")
	assert_false(sk.can_use_power(0, 5), "a Frame the fight lacks: refused")
	sk.end_round()
	assert_false(sk.can_use_power(3, 0, 1), "the Sprites' turn: refused")


# ---------------------------------------------------------------- hold

## A held die is out of play this round, neither used nor rerolled, and opens the next on the same
## entry with no roll: nothing that reads a roll answers. Its turn may still go to a Reboot, and it
## comes back whole with the entry showing. The hold is taken back like a spend.
func test_a_held_die_keeps_its_entry_through_a_reboot_and_rolls_nothing() -> void:
	var u := _mech("A", _mixed(), 40)
	u.grant_passive(ROLLED)
	var sk := _fight([u, _mech("B", Die.single(Face.attack(5, L)))], [_power("hold")])
	var ms := sk.mechs[0]
	ms.face_index = 1
	assert_true(sk.power_aims(0, 0), "a die yet to act may be held")
	assert_true(sk.use_power(0, 0), "held")
	assert_eq([ms.held_entry, ms.assigned], [1, true], "its entry kept, its die out of play")
	assert_false(sk.can_assign(0, sk.front[0]), "a held die is not used")
	var rolls := sk.rerolls_left
	sk.reroll([0])
	assert_eq([ms.face_index, sk.rerolls_left], [1, rolls], "nor rerolled, and no reroll spent on it")
	assert_eq(sk.undo_depth(), 1, "the hold drew nothing: taken back like a spend")
	assert_true(sk.undo(), "taken back")
	ms = sk.mechs[0]   # an undo writes the fight back: the machines' states are new, their units the same
	assert_eq([ms.held_entry, ms.assigned, sk.power_dark_rounds(0)], [-1, false, 0], "the die free, the power up")
	assert_true(sk.use_power(0, 0), "held again")
	assert_true(sk.can_reboot(0), "nothing spent: its turn may go to a Reboot")
	u.shield = 5
	assert_true(sk.reboot_mech(0), "it reboots, held")
	Effects.remove(u, "power")
	sk.end_round()
	sk.start_round()
	assert_eq(ms.face_index, 1, "the next round opens on the held entry")
	assert_eq(_power_of(sk, 0), 0, "with no roll: nothing that reads one answers")
	assert_eq([ms.held_entry, ms.assigned], [-1, false], "the hold spent, the die in play")
	assert_eq(u.shield, 40, "and the Reboot brought the Shield back whole")


## What lets a Frame whose die is spent act again passes a held one by: a held die is not spent.
func test_a_held_die_is_no_target_for_acting_again() -> void:
	var horn := Face.buff("braced", 1)
	horn.act_again = true
	var sk := _fight([_mech("A", Die.single(horn)), _mech("B", _mixed())], [_power("hold")])
	sk.mechs[1].face_index = 0
	assert_true(sk.use_power(0, 1), "B held")
	assert_false(sk.machine_targets_for(sk.mechs[0], horn).has(sk.mechs[1]), "B is no target for acting again")


## A hold that could not come up as the round opens is let go, and the die rolls.
func test_a_hold_that_cannot_come_up_is_let_go() -> void:
	var u := _mech("A", _mixed())
	var sk := _fight([u], [_power("hold")])
	var ms := sk.mechs[0]
	ms.face_index = 1
	assert_true(sk.use_power(0, 0), "held")
	ms.held_entry = 7   # an entry its die no longer has
	sk.end_round()
	sk.start_round()
	assert_eq(ms.held_entry, -1, "the hold let go")
	assert_true(ms.face_index >= 0 and ms.face_index < 4, "and the die rolled")


# ---------------------------------------------------------------- retask

## Retask rerolls a die onto another entry of the kind chosen, Weapon or Non-Weapon, never the
## entry showing, a blank or a dark one; it is a roll of its die. With one place to land it draws
## nothing and is taken back like a spend; with more it draws, the undo's floor.
func test_retask_lands_on_the_kind_chosen_and_is_a_roll() -> void:
	var u := _mech("A", _mixed())
	u.grant_passive(ROLLED)
	var sk := _fight([u], [_power("retask"), _power("retask")])
	var ms := sk.mechs[0]
	ms.face_index = 0
	assert_eq(sk.power_choices(0, 0), ["weapon", "non_weapon"], "both kinds have somewhere to land")
	assert_false(sk.can_use_power(0, 0, "armour"), "a kind that is none refused")
	assert_false(sk.can_use_power(0, 0), "a Retask asks its kind")
	Effects.remove(u, "power")
	assert_true(sk.use_power(0, 0, "non_weapon"), "retasked to Non-Weapon")
	assert_eq(ms.face_index, 2, "the buff, the one Non-Weapon (the blank is none)")
	assert_eq(_power_of(sk, 0), 1, "a roll of its die")
	assert_eq(sk.undo_depth(), 1, "one place to land: no draw, taken back like a spend")
	assert_true(sk.undo(), "taken back")
	ms = sk.mechs[0]
	assert_eq(ms.face_index, 0, "the die as it stood")
	ms.face_index = 2
	var marks := sk.roll_marks.size()
	assert_true(sk.use_power(1, 0, "weapon"), "retasked to Weapon from the buff")
	assert_true(ms.face_index == 0 or ms.face_index == 1, "onto a weapon")
	assert_eq([sk.undo_depth(), sk.roll_marks.size()], [0, marks + 1], "two places to land: a draw, the undo's floor")
	# A dark weapon is passed over.
	var v := _mech("B", _mixed())
	var sk2 := _fight([v], [_power("retask")])
	var ms2 := sk2.mechs[0]
	ms2.face_index = 2
	Effects.disable_entry(v, 1, "cooldown", sk2.round + 1)
	assert_true(sk2.use_power(0, 0, "weapon"), "retasked to Weapon")
	assert_eq(ms2.face_index, 0, "the lit weapon, the dark one passed over")
	# No other entry of the kind: refused.
	var sk3 := _fight([_mech("C", Die.of([Face.attack(10, L), Face.buff("braced", 1)]))], [_power("retask")])
	sk3.mechs[0].face_index = 1
	assert_eq(sk3.power_choices(0, 0), ["weapon"], "the buff showing: only Weapon has somewhere to land")
	assert_false(sk3.can_use_power(0, 0, "non_weapon"), "Non-Weapon refused")


# ---------------------------------------------------------------- foresee

## Foresight draws the next round's roll now (the undo's floor) and the die opens the next round on
## it, a roll as it lands; a stepping die, whose next is shown already, is refused, and so is a die
## already told or held.
func test_foresight_lands_as_the_next_rounds_roll() -> void:
	var u := _mech("A", Die.of([Face.attack(1, L), Face.attack(2, L), Face.attack(3, L), Face.attack(4, L)]))
	u.grant_passive(ROLLED)
	var sk := _fight([u, _mech("B", Die.single(Face.attack(5, L)))], [_power("foresee"), _power("hold")])
	var ms := sk.mechs[0]
	var marks := sk.roll_marks.size()
	assert_true(sk.use_power(0, 0), "foreseen")
	var told := ms.forecast
	assert_true(told >= 0 and told < 4, "an entry drawn")
	assert_eq([sk.undo_depth(), sk.roll_marks.size()], [0, marks + 1], "a draw: the undo's floor")
	assert_false(sk.can_use_power(1, 0), "a told die is not held")
	assert_true(sk.assign(0, sk.front[0]), "the die is used as usual this round")
	Effects.remove(u, "power")
	sk.end_round()
	sk.start_round()
	assert_eq(ms.face_index, told, "the next round opens on the forecast")
	assert_eq(ms.forecast, -1, "the forecast spent")
	assert_eq(_power_of(sk, 0), 1, "a roll as it lands, once")
	var w := _mech("C", Die.of([Face.attack(1, L), Face.attack(2, L), Face.attack(3, L)]))
	w.grant_passive(STEP)
	var sk2 := _fight([w], [_power("foresee")])
	assert_false(sk2.can_use_power(0, 0), "a stepping die's next is shown: refused")


# ---------------------------------------------------------------- call

## Direct Order sets a die to the entry chosen: another lit entry a roll could land on, never a
## copy of the one showing. It is a roll of its die, and taken back like a spend.
func test_direct_order_sets_the_entry_chosen_and_is_a_roll() -> void:
	var u := _mech("A", _mixed())
	u.grant_passive(ROLLED)
	var sk := _fight([u], [_power("call")])
	var ms := sk.mechs[0]
	ms.face_index = 0
	assert_eq(sk.power_choices(0, 0), [1, 2], "the other weapon and the buff; no blank, not the one showing")
	Effects.remove(u, "power")
	var stream := sk.rng.state
	assert_true(sk.use_power(0, 0, 2), "the buff called")
	assert_eq(ms.face_index, 2, "the die shows it")
	assert_eq(_power_of(sk, 0), 1, "a roll of its die")
	assert_true(sk.rng.state == stream, "and no draw")
	assert_eq(sk.undo_depth(), 1, "taken back like a spend")
	assert_true(sk.undo(), "taken back")
	ms = sk.mechs[0]
	assert_eq([ms.face_index, sk.power_dark_rounds(0)], [0, 0], "the die and the power as they stood")
	var c := Face.attack(10, L)
	c.component = "test_gun"
	var d := Face.attack(10, L)
	d.component = "test_gun"
	var e := Face.attack(30, L)
	e.component = "test_cannon"
	var sk2 := _fight([_mech("B", Die.of([c, d, e]))], [_power("call")])
	sk2.mechs[0].face_index = 0
	assert_eq(sk2.power_choices(0, 0), [2], "a copy of the component showing is no pick")
	assert_true(sk2.assign(0, sk2.front[0]), "the die used")
	assert_false(sk2.can_use_power(0, 0, 2), "a used die is called no more")


# ---------------------------------------------------------------- the team's and the gauges

## The rerolls power gives the team its value, this round's like any other; Shield Boost restores a
## standing Shield to its maximum, a shield gain like any other, and refuses a Broken one, a full one
## and a rebooting Frame's; Coolant Dump takes every point of Heat, past the maximum too, the
## Overheated stacks with it, and leaves the overheat's mark for the Reboot.
func test_the_rerolls_the_shield_and_the_heat() -> void:
	var u := _mech("A", Die.single(Face.attack(10, L)), 40)
	var sk := _fight([u, _mech("B", Die.single(Face.attack(5, L)), 30)], [_power("rerolls", 1, 2), _power("shield_fill"), _power("heat_dump")])
	var ms := sk.mechs[0]
	var rolls := sk.rerolls_left
	assert_true(sk.power_aims(0), "the team's power is aimed at nobody")
	assert_true(sk.use_power(0), "rerolls gained")
	assert_eq(sk.rerolls_left, rolls + 2, "its value")
	assert_true(sk.undo(), "taken back like a spend")
	assert_eq(sk.rerolls_left, rolls, "the rerolls as they stood")
	ms = sk.mechs[0]
	u.shield = 12
	assert_true(sk.use_power(1, 0), "Shield Boost")
	assert_eq(u.shield, 40, "restored to its maximum")
	u.shield = 0
	ms.shield_broken = true
	sk.powers[1]["ready"] = 0
	assert_false(sk.can_use_power(1, 0), "a Broken Shield gains none until the Reboot")
	ms.shield_broken = false
	ms.heat = ms.heat_max + 6
	ms.overheated = true
	assert_eq(ms.overheat_stacks(), 6, "six Overheated")
	assert_true(sk.use_power(2, 0), "Coolant Dump")
	assert_eq([ms.heat, ms.overheat_stacks()], [0, 0], "every point of Heat gone, the stacks with it")
	assert_true(ms.overheated, "the overheat's mark is the Reboot's to clear")
	sk.powers[1]["ready"] = 0
	sk.mechs[1].unit.shield = 10
	assert_true(sk.reboot_mech(1), "B reboots")
	assert_false(sk.can_use_power(1, 1), "a rebooting Frame stands bare: no Shield Boost")


# ---------------------------------------------------------------- the record

## The powers, their cooldowns, a held die and a told one come back from a save, a copy and an undo.
func test_powers_holds_and_forecasts_survive_the_save_and_the_copy() -> void:
	var sk := _fight([_mech("A", _mixed()), _mech("B", Die.of([Face.attack(1, L), Face.attack(2, L), Face.attack(3, L)]))], [_power("hold", 2), _power("foresee", 1)])
	sk.mechs[0].face_index = 1
	assert_true(sk.use_power(0, 0), "A held")
	assert_true(sk.use_power(1, 1), "B told")
	var copy := SaveGame.clone_skirmish(sk)
	assert_eq(copy.powers, sk.powers, "the copy carries the powers and their cooldowns")
	assert_eq([copy.mechs[0].held_entry, copy.mechs[1].forecast], [1, sk.mechs[1].forecast], "and the hold and the forecast")
	var d := SaveGame._skirmish_dict(sk, null)
	var parsed = JSON.parse_string(JSON.stringify(d))
	assert_true(parsed is Dictionary, "the record is JSON")
	var back: Array = parsed["powers"]
	assert_eq(int(back[0]["ready"]), int(sk.powers[0]["ready"]), "a cooldown through JSON")
	var snap := SaveGame.snapshot_skirmish(sk)
	sk.mechs[0].held_entry = -1
	sk.powers[0]["ready"] = 0
	SaveGame.restore_skirmish(sk, snap)
	assert_eq([sk.mechs[0].held_entry, sk.power_dark_rounds(0)], [1, 3], "a snapshot puts them back")
	sk.powers[0]["ready"] = 0
	assert_eq(int(snap["powers"][0]["ready"]), sk.round + 3, "and is never written through")
