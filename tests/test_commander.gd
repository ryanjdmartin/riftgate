extends TestCase

## The commander's powers (the bible's section 8, built 3 December on Ryan's "I'd rather have this in
## play. Go with two slots"): powers the hangar picks, each on its own cooldown in rounds counted as
## a component's is, every one up as each skirmish opens, and the effects the engine runs. The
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
	for id in db.powers:
		if str(db.powers[id].get("status", "implemented")) == "planned":
			assert_false(ids.has(str(id)), "%s, a planned draft, is never offered" % id)
			assert_eq(Commander.build([id], db), [], "nor built into a fight")
	for fx in Commander.EFFECTS:
		var aim := str(Commander.TARGETS.get(fx, "?"))
		assert_true(aim.is_empty() or Commander.TARGET_LINES.has(aim), "%s's aim has its target line" % fx)
	for fx in Commander.READS_VALUE:
		assert_true(Commander.EFFECTS.has(fx), "%s reads a value and is an effect the engine runs" % fx)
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
	assert_false(sk.can_use_power(2, 0), "a blank locked in: refused")
	assert_false(sk.can_use_power(3, 0, 3), "a blank called: refused")
	assert_false(sk.can_use_power(3, 0, 0) and sk.can_use_power(3, 0, 3), "a blank is no pick")
	ms.face_index = 0
	assert_false(sk.can_use_power(3, 0, 0), "the entry showing called: refused")
	assert_false(sk.can_use_power(3, 0, 9), "an entry the die lacks: refused")
	assert_false(sk.can_use_power(0, 5), "a Frame the fight lacks: refused")
	sk.end_round()
	assert_false(sk.can_use_power(3, 0, 1), "the Sprites' turn: refused")


# ---------------------------------------------------------------- lock in

## Lock In locks a die into next round, used or not (Ryan, 4 December: "As a player I would expect it
## to hold, used or not"): this round it is used as ever and turned by nothing else, not REROLL, a
## Retask nor a Direct Order, and the next opens on the same entry with no roll, so nothing that
## reads a roll answers. The lock is taken back like a spend; a die locked in already is refused.
func test_a_die_locked_in_holds_used_or_not() -> void:
	var u := _mech("A", _mixed(), 40)
	u.grant_passive(ROLLED)
	var sk := _fight([u, _mech("B", Die.single(Face.attack(5, L)))], [_power("hold"), _power("hold"), _power("retask"), _power("call")])
	var ms := sk.mechs[0]
	ms.face_index = 1
	assert_true(sk.power_aims(0, 0), "a die may be locked in")
	assert_true(sk.use_power(0, 0), "locked in")
	assert_eq([ms.held_entry, ms.assigned], [1, false], "its entry kept, the die still in play")
	assert_false(sk.can_use_power(1, 0), "a die locked in already: refused")
	var rolls := sk.rerolls_left
	sk.reroll([0])
	assert_eq([ms.face_index, sk.rerolls_left], [1, rolls], "REROLL passes it by, and spends nothing on it")
	assert_false(sk.can_use_power(2, 0), "nor may a Retask turn it")
	assert_false(sk.can_use_power(3, 0, 0), "nor a Direct Order")
	assert_eq(sk.undo_depth(), 1, "the lock drew nothing: taken back like a spend")
	assert_true(sk.undo(), "taken back")
	ms = sk.mechs[0]   # an undo writes the fight back: the machines' states are new, their units the same
	assert_eq([ms.held_entry, sk.power_dark_rounds(0)], [-1, 0], "the die free, the power up")
	assert_true(sk.use_power(0, 0), "locked in again")
	assert_true(sk.assign(0, sk.front[0]), "and used this round, as ever")
	Effects.remove(u, "power")
	sk.end_round()
	sk.start_round()
	assert_eq(ms.face_index, 1, "the next round opens on the entry it was locked into")
	assert_eq(_power_of(sk, 0), 0, "with no roll: nothing that reads one answers")
	assert_eq([ms.held_entry, ms.assigned], [-1, false], "the lock spent, the die in play")
	assert_true("\n".join(sk.log).contains(Templates.say("log.power_keeps", {"name": u.display_name, "piece": sk.entry_name(ms, 1), "power": "Test hold"})), "the log says what it kept")


## A die locked in gives its turn to a Reboot as any whose Frame has spent nothing, and comes back
## whole with the entry it was locked into showing.
func test_a_die_locked_in_may_reboot_and_keeps_its_entry() -> void:
	var u := _mech("A", _mixed(), 40)
	var sk := _fight([u, _mech("B", Die.single(Face.attack(5, L)))], [_power("hold")])
	var ms := sk.mechs[0]
	ms.face_index = 1
	assert_true(sk.use_power(0, 0), "locked in")
	assert_true(sk.can_reboot(0), "nothing spent: its turn may go to a Reboot")
	u.shield = 5
	assert_true(sk.reboot_mech(0), "it reboots, locked in")
	sk.end_round()
	sk.start_round()
	assert_eq(ms.face_index, 1, "the next round opens on the entry it was locked into")
	assert_eq(u.shield, 40, "and the Reboot brought the Shield back whole")


## A die locked in and spent is a spent die like any: what lets a Frame act again may take it, its
## roll the rally's own, and the lock still opens the next round on its entry.
func test_a_die_locked_in_and_spent_may_act_again() -> void:
	var horn := Face.buff("braced", 1)
	horn.act_again = true
	var sk := _fight([_mech("A", Die.single(horn)), _mech("B", _mixed())], [_power("hold")])
	var b := sk.mechs[1]
	b.face_index = 0
	assert_true(sk.use_power(0, 1), "B locked in")
	assert_true(sk.assign(1, sk.front[0]), "and used")
	assert_true(sk.machine_targets_for(sk.mechs[0], horn).has(b), "a target for acting again")
	assert_true(sk.assign(0, b), "rallied")
	assert_false(b.assigned, "its turn back")
	assert_eq(b.held_entry, 0, "the lock still holds")
	sk.end_round()
	sk.start_round()
	assert_eq(b.face_index, 0, "the next round opens on the entry it was locked into")


## A lock whose entry could not come up as the round opens is let go and the die rolls, the log
## saying so: an entry its die no longer has, one a jam darkened in the Sprites' turn, and one its
## own cooldown darkens past this round, let go as it is used. An entry dark this round alone may
## be locked into the next; one dark through it is refused.
func test_a_lock_that_cannot_come_up_is_let_go() -> void:
	var u := _mech("A", _mixed())
	var sk := _fight([u], [_power("hold", 0), _power("hold", 0)])
	var ms := sk.mechs[0]
	ms.face_index = 1
	assert_true(sk.use_power(0, 0), "locked in")
	ms.held_entry = 7   # an entry its die no longer has
	sk.end_round()
	sk.start_round()
	assert_eq(ms.held_entry, -1, "the lock let go")
	assert_true(ms.face_index >= 0 and ms.face_index < 4, "and the die rolled")
	var lapsed := Templates.say("log.power_lapses", {"name": u.display_name, "piece": sk.entry_name(ms, 1), "power": "Test hold"})
	ms.face_index = 1
	assert_true(sk.use_power(0, 0), "locked in")
	Effects.disable_entry(u, 1, "foe:test", Effects.JAM_REBOOT)   # a jam laid in the Sprites' turn
	sk.end_round()
	sk.start_round()
	assert_true("\n".join(sk.log).contains(lapsed), "a jammed entry: the lock let go, the log saying so")
	Effects.cleanse(u)
	# Dark this round alone (it lights as this turn ends): it may be locked into the next.
	ms.face_index = 1
	Effects.disable_entry(u, 1, "cooldown", sk.round)
	assert_true(sk.can_use_power(0, 0), "dark this round alone: may be locked into the next")
	Effects.disable_entry(u, 1, "cooldown", sk.round + 1)
	assert_false(sk.can_use_power(0, 0), "dark through the next round: refused")
	# A piece whose cooldown darkens it past this round, locked in and then used.
	var gun := Face.attack(30, L)
	gun.cooldown = 1
	var v := _mech("B", Die.of([gun, Face.attack(10, L), Face.attack(20, L)]))
	var sk2 := _fight([v], [_power("hold")])
	var m2 := sk2.mechs[0]
	m2.face_index = 0
	assert_true(sk2.use_power(0, 0), "the gun locked in")
	assert_true(sk2.assign(0, sk2.front[0]), "and fired")
	assert_eq(m2.held_entry, -1, "its cooldown leaves nothing to keep: the lock let go at once")
	assert_true("\n".join(sk2.log).contains(Templates.say("log.power_lapses", {"name": v.display_name, "piece": sk2.entry_name(m2, 0), "power": "Test hold"})), "the log saying so")


# ---------------------------------------------------------------- retask

## Retask turns a die to another entry of the other kind from the one showing, Weapon to Non-Weapon
## or back (Ryan, 4 December: "mechanics can overlap ... it makes the swift even more flexible"),
## never the entry showing, a blank or a dark one; it is a roll of its die, and asks nothing. With
## one place to land it draws nothing and is taken back like a spend; with more it draws, the
## undo's floor. A blank, which is no kind, and a die with nothing of the other kind are refused.
func test_retask_flips_to_the_other_kind_and_is_a_roll() -> void:
	var u := _mech("A", _mixed())
	u.grant_passive(ROLLED)
	var sk := _fight([u], [_power("retask"), _power("retask")])
	var ms := sk.mechs[0]
	ms.face_index = 0
	assert_eq(sk.power_choices(0, 0), [], "a Retask asks nothing")
	Effects.remove(u, "power")
	assert_true(sk.use_power(0, 0), "retasked from a weapon")
	assert_eq(ms.face_index, 2, "to the buff, the one Non-Weapon (the blank is none)")
	assert_eq(_power_of(sk, 0), 1, "a roll of its die")
	assert_eq(sk.undo_depth(), 1, "one place to land: no draw, taken back like a spend")
	assert_true(sk.undo(), "taken back")
	ms = sk.mechs[0]
	assert_eq(ms.face_index, 0, "the die as it stood")
	ms.face_index = 2
	var marks := sk.roll_marks.size()
	assert_true(sk.use_power(1, 0), "retasked from the buff")
	assert_true(ms.face_index == 0 or ms.face_index == 1, "onto a weapon")
	assert_eq([sk.undo_depth(), sk.roll_marks.size()], [0, marks + 1], "two places to land: a draw, the undo's floor")
	# A dark weapon is passed over.
	var v := _mech("B", _mixed())
	var sk2 := _fight([v], [_power("retask")])
	var ms2 := sk2.mechs[0]
	ms2.face_index = 2
	Effects.disable_entry(v, 1, "cooldown", sk2.round + 1)
	assert_true(sk2.use_power(0, 0), "retasked from the buff")
	assert_eq(ms2.face_index, 0, "the lit weapon, the dark one passed over")
	# Nothing of the other kind, or a blank: refused.
	var sk3 := _fight([_mech("C", Die.of([Face.attack(10, L), Face.attack(20, L), Face.blank()]))], [_power("retask")])
	sk3.mechs[0].face_index = 0
	assert_false(sk3.can_use_power(0, 0), "weapons alone: nowhere to turn")
	sk3.mechs[0].face_index = 2
	assert_false(sk3.can_use_power(0, 0), "a blank is no kind: refused")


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
	assert_false(sk.can_use_power(1, 0), "a told die is not locked in")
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


# ---------------------------------------------------------------- the team's, the grants and the marks

## Decontaminate cleanses every Frame in the fight, as the Cleanse keyword does, and is refused with
## nothing to remove; it is aimed at the team, never at one Frame.
func test_decontaminate_cleanses_every_frame() -> void:
	var a := _mech("A", Die.single(Face.attack(10, L)))
	var b := _mech("B", Die.single(Face.attack(5, L)))
	var sk := _fight([a, b], [_power("team_cleanse")])
	assert_false(sk.can_use_power(0), "nothing to remove: refused")
	for u in [a, b]:
		Effects.stack(u, Effects.STATUS["sapped"], Effects.status_scope(Effects.STATUS["sapped"]), "test", 1)
	assert_true(sk.power_aims(0, 1), "dropped on any Frame")
	assert_true(sk.use_power(0), "Decontaminate")
	assert_false(Effects.has(a, "sapped") or Effects.has(b, "sapped"), "every Frame cleansed")


## Safeguard grants Barrier and Ward, each on its own clock, and is refused on a Frame carrying both.
func test_safeguard_grants_barrier_and_ward() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("barrier_ward"), _power("barrier_ward")])
	var u := sk.mechs[0].unit
	assert_true(sk.use_power(0, 0), "Safeguard")
	assert_true(Effects.has(u, "barrier") and Effects.has(u, "ward"), "Barrier and Ward")
	assert_false(sk.can_use_power(1, 0), "both carried: refused")


## Special Munitions grants its value of Charged, Primed and Supercooled each, spent as weapons fire.
func test_special_munitions_grants_the_three_primers() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("primers", 3, 2)])
	var u := sk.mechs[0].unit
	assert_true(sk.use_power(0, 0), "Special Munitions")
	assert_eq([Effects.stacks_of(u, "charged"), Effects.stacks_of(u, "primed"), Effects.stacks_of(u, "supercooled")], [2, 2, 2], "its value of each")


## Paint Target lays its value of Exposed on a Sprite through the one path every mark takes: a Ward
## turns it away, and a Sprite holding as much already is refused. It is aimed at a Sprite, never a
## Frame; a Sprite Aloft is out of its reach.
func test_paint_target_lays_exposed_and_a_ward_turns_it() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("expose", 2, 2), _power("expose", 2, 2)])
	var foe: Foe = sk.front[0]
	assert_false(sk.power_aims(0, 0), "aimed at a Sprite, never a Frame")
	assert_true(sk.power_aims_foe(0, foe), "the Sprite may take it")
	assert_false(sk.can_use_power(0), "a Sprite named, or nothing")
	assert_true(sk.use_power(0, -1, foe), "painted")
	assert_eq(Effects.stacks_of(foe, "exposure"), 2, "its value of Exposed")
	assert_false(sk.can_use_power(1, -1, foe), "as much held already: refused")
	var sk2 := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("expose", 2, 2), _power("pin_sear")])
	var warded: Foe = sk2.front[0]
	Effects.grant_buff(warded, "ward", 1, "test", sk2.round)
	assert_false(sk2.can_use_power(0, -1, warded), "a Ward turns Exposed away: refused")
	assert_false(sk2.can_use_power(1, -1, warded), "and the pins")
	Effects.remove(warded, "ward")
	Effects.stack(warded, Effects.STATUS["aloft"], Effects.status_scope(Effects.STATUS["aloft"]), "test", 1)
	assert_false(sk2.power_aims_foe(0, warded), "Aloft: out of reach")


## Pin Down lays Pinned and Seared, each a status of its own; a Sprite holding both is refused.
func test_pin_down_lays_pinned_and_seared() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("pin_sear"), _power("pin_sear")])
	var foe: Foe = sk.front[0]
	assert_true(sk.use_power(0, -1, foe), "Pin Down")
	assert_true(Effects.has(foe, "pinned") and Effects.has(foe, "seared"), "Pinned and Seared")
	assert_false(sk.can_use_power(1, -1, foe), "both held: refused")


## Decoy turns a Sprite's intended target on the Frame chosen, as a Lure's pick does: refused on the
## Frame it is on already, on a Suppressed Sprite (it makes no move this round) and on one whose
## move holds no pick. It is aimed at a Sprite first, then at a Frame.
func test_decoy_turns_a_sprites_pick() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L))), _mech("B", Die.single(Face.attack(5, L)))], [_power("lure"), _power("lure")])
	var foe: Foe = sk.front[0]
	var on := sk.mechs.find(foe.target)
	assert_true(on >= 0, "the Sprite has picked a Frame")
	var other := 1 - on
	assert_false(sk.power_aims(0, other), "no Frame alone")
	assert_true(sk.power_aims_foe(0, foe), "a Sprite first")
	assert_eq(sk.lure_frames(0, foe), [other], "then the Frame it is not on")
	assert_true(sk.use_power(0, other, foe), "Decoy")
	assert_eq(foe.target, sk.mechs[other], "its move now falls on the Frame chosen")
	assert_false(sk.can_use_power(1, other, foe), "on that Frame already: refused")
	var lays := Skirmish.Lays.new()
	sk._lay(foe, "suppressed", 1, lays)
	sk._close_lays(lays)
	assert_true(foe.is_suppressed(), "Suppressed")
	assert_true(sk.lure_frames(1, foe).is_empty(), "a Suppressed Sprite makes no move to turn")


## Shield Relay's Regenerating pays each Frame whose Shield stands a point a stack as its turn ends,
## then a stack fades; a Broken Shield takes none until the Reboot, and with no Shield that could
## take any the power is refused.
func test_shield_relay_regenerates_standing_shields() -> void:
	var a := _mech("A", Die.single(Face.attack(10, L)), 40)
	var b := _mech("B", Die.single(Face.attack(5, L)), 40)
	var sk := _fight([a, b], [_power("team_regen", 3, 2)])
	a.shield = 20
	b.shield = 0
	sk.mechs[1].shield_broken = true
	sk.front[0].target = sk.mechs[1]   # the Sprite's scratch falls on the broken one
	assert_true(sk.use_power(0), "Shield Relay")
	assert_eq([Effects.stacks_of(a, "regenerating"), Effects.stacks_of(b, "regenerating")], [2, 2], "every Frame gains its value")
	sk.end_round()
	assert_eq([a.shield, b.shield], [22, 0], "a standing Shield gains 2, a Broken one none")
	assert_eq(Effects.stacks_of(a, "regenerating"), 1, "a stack faded")
	var sk2 := _fight([_mech("C", Die.single(Face.attack(10, L)), 40)], [_power("team_regen", 3, 2)])
	sk2.mechs[0].unit.shield = 0
	sk2.mechs[0].shield_broken = true
	assert_false(sk2.can_use_power(0), "no Shield could take any: refused")


## Cold Front's Coolant takes a point of Heat a stack off each Frame as its turn ends, before the
## burn reads the gauge, then a stack fades; the forecast counts it, and a sealed Frame's stops.
func test_cold_front_cools_before_the_burn() -> void:
	var a := _mech("A", Die.single(Face.attack(10, L)), 40)
	var sk := _fight([a], [_power("team_cooling", 3, 2)])
	var ms := sk.mechs[0]
	ms.heat = ms.heat_max + 1
	assert_true(sk.forecast(ms)["heat_end"] > ms.heat_max, "uncooled, it would burn")
	assert_true(sk.use_power(0), "Cold Front")
	assert_eq(Effects.stacks_of(a, "coolant"), 2, "its value of Coolant")
	assert_eq(int(sk.forecast(ms)["heat_end"]), ms.heat_max - 1, "the forecast counts what it takes")
	var hull := a.hull
	sk.end_round()
	assert_eq(ms.heat, ms.heat_max - 1, "2 Heat gone as its turn ended")
	assert_eq(a.hull, hull, "and nothing burned")
	assert_eq(Effects.stacks_of(a, "coolant"), 1, "a stack faded")
	Effects.stack(a, Effects.STATUS["sealed"], Effects.SKIRMISH, "seal", 1)
	assert_eq(Effects.coolant(a), 0, "a sealed Frame's Coolant stops, as its cooling does")


## Phase Shift grants Phasing, and the Frame is Phased as the round ends, as every source of it is;
## refused on a Frame waiting on it already.
func test_phase_shift_phases_as_the_round_ends() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [_power("phase"), _power("phase")])
	var u := sk.mechs[0].unit
	assert_true(sk.use_power(0, 0), "Phase Shift")
	assert_true(Effects.has(u, "phasing") and not Effects.has(u, "phased"), "Phasing now")
	assert_false(sk.can_use_power(1, 0), "waiting on it already: refused")
	sk.end_round()
	assert_true(Effects.has(u, "phased"), "Phased as the round ends")


# ---------------------------------------------------------------- the record

## The powers, their cooldowns, a die locked in and a told one come back from a save, a copy and an undo.
func test_powers_locks_and_forecasts_survive_the_save_and_the_copy() -> void:
	var sk := _fight([_mech("A", _mixed()), _mech("B", Die.of([Face.attack(1, L), Face.attack(2, L), Face.attack(3, L)]))], [_power("hold", 2), _power("foresee", 1)])
	sk.mechs[0].face_index = 1
	assert_true(sk.use_power(0, 0), "A locked in")
	assert_true(sk.use_power(1, 1), "B told")
	var copy := SaveGame.clone_skirmish(sk)
	assert_eq(copy.powers, sk.powers, "the copy carries the powers and their cooldowns")
	assert_eq([copy.mechs[0].held_entry, copy.mechs[1].forecast], [1, sk.mechs[1].forecast], "and the lock and the forecast")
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
