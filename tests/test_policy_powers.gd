extends TestCase

## The bot's use of the commander's powers (Ryan, 7 December: "You can start it"; the bible's
## section 8): the greedy and the planner price each power as a spend is priced and use it where it
## clears its bar, at the point of the turn it belongs to. Synthetic dice, foes and power records
## throughout, never a content entry's.

const L := Face.Reach.DIRECT


func _power(effect: String, cooldown: int = 2, value: int = 0) -> Dictionary:
	return {"id": "test_" + effect, "name": "Test " + effect, "effect": effect, "value": value, "cooldown": cooldown, "ready": 0}


func _mech(name: String, d: Die, shield: int = 40, hull: int = 100) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = shield
	u.shield_max = shield
	u.hull = hull
	u.hull_max = hull
	u.die = d
	return u


## A fight of the machines and foes given, the powers set and the round open, with no team rerolls
## left unless the test says, so the dice show what the test sets.
func _fight(units: Array, foes: Array, powers: Array, rerolls: int = 0) -> Skirmish:
	var sk := Skirmish.new(7)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.set_powers(powers)
	sk.begin()
	sk.start_round()
	sk.rerolls_left = rerolls
	return sk


## A gun of its own component, so the tally names it.
func _gun(power: int, component: String, heat: int = 0) -> Face:
	var f := Face.attack(power, L, [], heat)
	f.component = component
	return f


# ---------------------------------------------------------------- the rungs and the bar

## The greedy and the planner use the powers a fight brings; the random and the blind rung bring
## them and never use one. A use is counted by the power's id for the runner.
func test_the_greedy_and_the_planner_use_powers_and_the_random_and_the_blind_never() -> void:
	assert_eq([Policy.uses_powers(Policy.GREEDY), Policy.uses_powers(Policy.PLANNER), Policy.uses_powers(Policy.RANDOM), Policy.uses_powers(Policy.BLIND)], [true, true, false, false], "the two rungs that weigh their spends")
	for k in [Policy.RANDOM, Policy.BLIND, Policy.GREEDY, Policy.PLANNER]:
		var low := _mech("Low", Die.single(Face.attack(10, L)))
		low.shield = 5   # a sliver standing: the blow coming takes it and twenty-five hull
		var sk := _fight([low], [Foe.make("revenant", 500, 30)], [_power("shield_fill", 3)])
		var pol := Policy.make(k, 3)
		pol.play_round(sk)
		var used: bool = k == Policy.GREEDY or k == Policy.PLANNER
		assert_eq(sk.power_dark_rounds(0) > 0, used, "%s %s the Shield Boost" % [Policy.kind_name(k), "uses" if used else "never uses"])
		assert_eq(int(pol.power_uses.get("test_shield_fill", 0)), 1 if used else 0, "%s's uses counted by the power's id" % Policy.kind_name(k))
		if used:
			assert_eq(low.shield, 40, "the shield refilled before the blow")


## A use must be worth a share of a reroll's worth for each round its cooldown then holds the power
## dark (a round at least), so a slight gain waits for a round worth it.
func test_a_power_waits_for_a_round_worth_its_bar() -> void:
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L)))], [Foe.make("revenant", 500, 0)], [_power("shield_fill", 3)])
	var reroll := Policy.reroll_value(sk)
	assert_true(reroll > 0.0, "the team has a blow, so a reroll is worth something")
	assert_true(absf(Policy.power_bar(sk, {"cooldown": 3}) - Policy.POWER_RESERVE * 3.0 * reroll) < 0.001, "three rounds dark: three shares")
	assert_true(absf(Policy.power_bar(sk, {"cooldown": 0}) - Policy.POWER_RESERVE * reroll) < 0.001, "none: a round's share")
	sk.mechs[0].unit.shield = 39   # a point short, and no blow coming: a point banked
	var pol := Policy.make(Policy.GREEDY, 3)
	var use := pol.power_use(sk, 0, false)
	assert_false(use.is_empty(), "a Shield Boost may be used")
	assert_true(float(use["worth"]) < Policy.power_bar(sk, sk.powers[0]), "worth less than its bar")
	pol.play_round(sk)
	assert_eq(sk.power_dark_rounds(0), 0, "so it waits")
	assert_true(pol.power_uses.is_empty(), "and nothing is counted")


# ---------------------------------------------------------------- ahead of the dice

## Direct Order turns a die to the entry it would rather spend, Retask to the other kind where that
## is worth more (Retask among one place to land draws nothing), each ahead of the dice, so the die
## spends what it was turned to.
func test_direct_order_and_retask_turn_a_die_ahead_of_its_spend() -> void:
	var u := _mech("A", Die.of([_gun(5, "test_pea"), _gun(60, "test_cannon"), Face.buff("braced", 1)]))
	var foe := Foe.make("revenant", 500, 1)
	var sk := _fight([u], [foe], [_power("call", 3)])
	sk.mechs[0].face_index = 0
	assert_eq(sk.power_landings(0, 0), [1, 2], "Direct Order may set the cannon or the buff")
	var pol := Policy.make(Policy.GREEDY, 3)
	assert_eq(pol.power_use(sk, 0, true)["choice"], 1, "the cannon")
	pol.play_round(sk)
	assert_eq(foe.hp, 440, "and the die fired it")
	assert_eq(int(pol.spends.get("test_cannon", 0)), 1, "tallied under the cannon")
	var v := _mech("B", Die.of([Face.buff("braced", 1), _gun(60, "test_cannon")]))
	var foe2 := Foe.make("revenant", 500, 1)
	var sk2 := _fight([v], [foe2], [_power("retask")])
	sk2.mechs[0].face_index = 0
	assert_eq(sk2.power_landings(0, 0), [1], "Retask's one landing: the weapon")
	var pol2 := Policy.make(Policy.GREEDY, 3)
	pol2.play_round(sk2)
	assert_eq([foe2.hp, sk2.power_dark_rounds(0) > 0], [440, true], "retasked to the cannon, which fired")
	# A die showing its best is left be.
	var w := _mech("C", Die.of([_gun(5, "test_pea"), _gun(60, "test_cannon")]))
	var sk3 := _fight([w], [Foe.make("revenant", 500, 1)], [_power("call", 3)])
	sk3.mechs[0].face_index = 1
	Policy.make(Policy.GREEDY, 3).play_round(sk3)
	assert_eq(sk3.power_dark_rounds(0), 0, "no Direct Order on the cannon showing")


## A Coolant Dump ahead of the dice where a gun's heat would cross the maximum: the gun the bot would
## hold fires, from no heat. Without it the die is held and the machine reboots.
func test_coolant_dump_ahead_of_the_dice_frees_a_gun_its_heat_holds() -> void:
	for with_power in [false, true]:
		var u := _mech("Hot", Die.single(_gun(10, "test_hot", 20)))
		var foe := Foe.make("revenant", 300, 1)
		var sk := _fight([u], [foe], [_power("heat_dump", 3)] if with_power else [])
		sk.mechs[0].heat = 58   # a cap of sixty: twenty more would burn eighteen
		Policy.make(Policy.GREEDY, 3).play_round(sk)
		if with_power:
			assert_eq([foe.hp, sk.mechs[0].heat], [290, 20], "dumped, then fired from nothing")
		else:
			assert_eq([foe.hp, sk.mechs[0].rebooting], [300, true], "held for its heat, and the machine rebooted")


## Recalibrate where the team's rerolls have run out and a die still shows far less than its worth;
## a die at its best calls for none, and so does one a lock keeps, which rolls nothing.
func test_recalibrate_comes_when_the_rerolls_run_out_with_a_die_worth_rolling() -> void:
	var u := _mech("A", Die.of([_gun(1, "test_pea"), _gun(60, "test_cannon"), _gun(60, "test_cannon")]))
	var sk := _fight([u], [Foe.make("revenant", 500, 1)], [_power("rerolls", 2, 2)])
	sk.mechs[0].face_index = 0
	var pol := Policy.make(Policy.GREEDY, 3)
	pol.play_round(sk)
	assert_true(sk.power_dark_rounds(0) > 0, "Recalibrate used")
	assert_true(pol.rerolls >= 1, "and its rerolls rolled the die")
	var sk2 := _fight([_mech("B", Die.of([_gun(1, "test_pea"), _gun(60, "test_cannon"), _gun(60, "test_cannon")]))], [Foe.make("revenant", 500, 1)], [_power("rerolls", 2, 2)])
	sk2.mechs[0].face_index = 1
	Policy.make(Policy.GREEDY, 3).play_round(sk2)
	assert_eq(sk2.power_dark_rounds(0), 0, "the cannon showing: no Recalibrate")
	var sk3 := _fight([_mech("C", Die.of([_gun(1, "test_pea"), _gun(60, "test_cannon"), _gun(60, "test_cannon")]))], [Foe.make("revenant", 500, 1)], [_power("rerolls", 2, 2)])
	sk3.mechs[0].face_index = 0
	sk3.mechs[0].held_entry = 0   # locked on the pea
	Policy.make(Policy.GREEDY, 3).play_round(sk3)
	assert_eq(sk3.power_dark_rounds(0), 0, "the pea locked: no Recalibrate")


## Paint Target ahead of the dice, on the Sprite whose armour the team's blows would meet; none on
## one that wears none.
func test_paint_target_goes_on_the_armoured_sprite_ahead_of_the_dice() -> void:
	var plated := Foe.make("Plated", 300, 1)
	plated.armour = 6
	var bare := Foe.make("Bare", 300, 1)
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L))), _mech("B", Die.single(Face.attack(10, L)))], [plated, bare], [_power("expose", 2, 1)])
	var pol := Policy.make(Policy.GREEDY, 3)
	assert_eq(pol.expose_score(sk, bare), 0.0, "nothing to strip on the bare one")
	assert_eq(pol.power_use(sk, 0, true)["choice"], plated, "the plated one")
	pol._spend_powers(sk, true)
	assert_true(Effects.has(plated, "exposure"), "painted ahead of the dice")


## Special Munitions go to the Frame showing a weapon it has yet to fire, which spends them this
## round; on one showing equipment they wait a round, at a share.
func test_special_munitions_go_to_the_frame_about_to_fire() -> void:
	var sk := _fight([_mech("Gun", Die.single(Face.attack(30, L))), _mech("Kit", Die.single(Face.buff("braced", 1)))], [Foe.make("revenant", 500, 1)], [_power("primers", 3, 1)])
	var pol := Policy.make(Policy.GREEDY, 3)
	var gun: Skirmish.MechState = sk.mechs[0]
	assert_true(absf(pol.grant_worth(sk, gun, "charged", 1) - pol.primer_worth(sk, gun, "charged", 1)) < 0.001, "whole on the gun about to fire")
	assert_eq(pol.power_use(sk, 0, true)["mech"], 0, "the gun's Frame")
	assert_eq(pol.grant_worth(sk, sk.mechs[1], "charged", 1), 0.0, "a die with no weapon makes nothing of a Charged")


## Feint is worth the spends it opens: a Sprite behind one the gun cannot hurt, which a Direct gun
## kills once the ranks trade, read in a copy of the fight so the field stays as it stands.
func test_feint_is_worth_the_spends_its_trade_opens() -> void:
	var wall := Foe.make("Wall", 1000, 1)
	wall.armour = 25
	var sniper := Foe.make("Sniper", 20, 40, true)
	var sk := Skirmish.new(7)
	sk.add_mech(_mech("A", Die.single(Face.attack(25, L)), 0))
	sk.add_foes([wall, sniper])
	sk.set_powers([_power("rank_flip", 3)])
	sk.begin()
	for col in range(sk.columns):
		sk.front[col] = null
		sk.back[col] = null
	sk._place(wall, 0, 0)
	sk._place(sniper, 1, 0)
	sk.start_round()
	sk.rerolls_left = 0
	var pol := Policy.make(Policy.GREEDY, 3)
	assert_false(sk.in_direct_reach(sniper), "the sniper stands behind the wall")
	assert_true(pol.flip_worth(sk, 0) > Policy.power_bar(sk, sk.powers[0]), "the trade opens its kill")
	assert_eq([sk.foe_at(0, 0), sk.foe_at(1, 0), sk.flipped_columns], [wall, sniper, []], "read in a copy: the field as it stood")
	pol.play_round(sk)
	assert_false(sniper.alive(), "flipped, then the gun killed the sniper")


# ---------------------------------------------------------------- after the dice

## Decoy turns a blow from a Frame it would wreck onto one whose shield holds it, after the dice.
func test_decoy_turns_a_wrecking_blow_onto_a_frame_that_holds_it() -> void:
	var weak := _mech("Weak", Die.single(Face.blank()), 0, 10)
	var tank := _mech("Tank", Die.single(Face.blank()), 40, 100)
	var foe := Foe.make("revenant", 500, 30)
	var sk := _fight([weak, tank], [foe], [_power("lure")])
	foe.target = sk.mechs[0]
	assert_true(sk.forecast(sk.mechs[0])["destroyed"], "the blow would wreck the weak Frame")
	Policy.make(Policy.GREEDY, 3).play_round(sk)
	assert_eq(foe.target, sk.mechs[1], "lured onto the tank")
	sk.end_round()
	assert_eq([weak.hull, tank.hull], [10, 100], "and both stand")


## Safeguard and Phase Shift go on the Frame the blows fall on, after the dice.
func test_safeguard_and_phase_shift_go_on_the_frame_the_blows_fall_on() -> void:
	for effect in ["barrier_ward", "phase"]:
		var safe := _mech("Safe", Die.single(Face.blank()))
		var hit := _mech("Hit", Die.single(Face.blank()), 0, 100)
		var foe := Foe.make("revenant", 500, 30)
		var sk := _fight([safe, hit], [foe], [_power(effect, 3)])
		foe.target = sk.mechs[1]
		var pol := Policy.make(Policy.GREEDY, 3)
		pol.play_round(sk)
		assert_eq(sk.power_dark_rounds(0) > 0, true, "%s used" % effect)
		var status := "barrier" if effect == "barrier_ward" else "phasing"
		assert_eq([Effects.has(hit, status), Effects.has(safe, status)], [true, false], "%s on the Frame the blow falls on" % effect)


## Lock In after the dice holds a die that showed far more than its mean into the next round; one
## showing its worst is left to roll.
func test_lock_in_holds_a_die_that_showed_its_best_into_the_next_round() -> void:
	var u := _mech("A", Die.of([_gun(5, "test_pea"), _gun(60, "test_cannon"), _gun(5, "test_pea")]))
	var sk := _fight([u], [Foe.make("revenant", 900, 1)], [_power("hold")])
	sk.mechs[0].face_index = 1
	Policy.make(Policy.GREEDY, 3).play_round(sk)
	assert_eq(sk.mechs[0].held_entry, 1, "the cannon, spent, locked into the next round")
	sk.end_round()
	sk.start_round()
	assert_eq(sk.mechs[0].face_index, 1, "and shown as it opens")
	var v := _mech("B", Die.of([_gun(5, "test_pea"), _gun(60, "test_cannon"), _gun(5, "test_pea")]))
	var sk2 := _fight([v], [Foe.make("revenant", 900, 1)], [_power("hold")])
	sk2.mechs[0].face_index = 0
	Policy.make(Policy.GREEDY, 3).play_round(sk2)
	assert_eq(sk2.mechs[0].held_entry, -1, "the pea left to roll")


## Pin Down is worth the stacks its pins hold from their next decay: Brittle's halving, a point a
## stack on a blow a Frame next round, and Ablating's fade, a tick more of its stacks, each at the
## bot's weight; a pin the Sprite holds already, a Ward or no stacks make it worth nothing.
func test_pin_down_is_priced_by_the_stacks_its_pins_hold() -> void:
	var foe := Foe.make("revenant", 500, 1)
	var sk := _fight([_mech("A", Die.single(Face.attack(10, L))), _mech("B", Die.single(Face.attack(10, L)))], [foe], [_power("pin_sear")])
	var pol := Policy.make(Policy.GREEDY, 3)
	var marks := Skirmish.power_marks(sk.powers[0])
	assert_eq(pol.marks_worth(sk, foe, marks), 0.0, "nothing to hold")
	Effects.stack(foe, Effects.STATUS["brittled"], Effects.status_scope(Effects.STATUS["brittled"]), "test", 4)
	Effects.stack(foe, Effects.STATUS["ablating"], Effects.status_scope(Effects.STATUS["ablating"]), "test", 3)
	var brittle := 2.0 * 2.0 * Policy.BRITTLE_WEIGHT   # two stacks the halving would take, a blow a Frame
	var ablate := 3.0 * Policy.ABLATE_WEIGHT           # its three stacks once more
	assert_true(absf(pol.hold_worth(sk, foe, "brittled") - brittle) < 0.001, "Pinned on Brittle")
	assert_true(absf(pol.hold_worth(sk, foe, "ablating") - ablate) < 0.001, "Seared on Ablating")
	assert_true(absf(pol.marks_worth(sk, foe, marks) - brittle - ablate) < 0.001, "the pair, both")
	Effects.stack(foe, Effects.STATUS["pinned"], Effects.status_scope(Effects.STATUS["pinned"]), "test", 1)
	assert_eq(pol.hold_worth(sk, foe, "brittled"), 0.0, "a pin holding it already")
	Effects.grant_buff(foe, "ward", 1, "test", sk.round)
	assert_eq(pol.marks_worth(sk, foe, marks), 0.0, "a Ward turns the pins away")


## Shield Relay's Regenerating is read in a what-if that leaves the Frame as it stood, a grant merged
## into one it carries undone to the stack; a broken shield takes none. Cold Front's Coolant is worth
## the burn its points keep, and nothing on a sealed Frame.
func test_a_regen_and_a_cooling_are_read_in_a_what_if_that_leaves_the_frame_whole() -> void:
	var u := _mech("A", Die.single(Face.attack(10, L)))
	u.shield = 10
	var foe := Foe.make("revenant", 500, 30)
	var sk := _fight([u], [foe], [_power("team_regen", 3, 2)])
	var ms: Skirmish.MechState = sk.mechs[0]
	var def := Effects.regenerating_mech()
	Effects.stack(u, def, Effects.status_scope(def), "test", 2)
	var carried: Array = u.modifiers
	var count := u.modifiers.size()
	var before := sk.forecast(ms)
	var after := Policy._forecast_stacked(sk, ms, def, 3)
	assert_eq(int(after["hull_after"]) - int(before["hull_after"]), 3, "three points more before the blow: three hull kept")
	assert_true(is_same(carried, u.modifiers), "the Frame's own list")
	assert_eq([u.modifiers.size(), Effects.stacks_of(u, "regenerating")], [count, 2], "its stacks as they stood")
	var pol := Policy.make(Policy.GREEDY, 3)
	assert_true(pol.regen_worth(sk, ms, 2) > 0.0, "worth the hull it keeps")
	ms.shield_broken = true
	assert_eq(pol.regen_worth(sk, ms, 2), 0.0, "a broken shield gains none")
	var hot := _mech("Hot", Die.single(Face.attack(10, L)))
	var sk2 := _fight([hot], [Foe.make("revenant", 500, 1)], [_power("team_cooling", 3, 2)])
	var hms: Skirmish.MechState = sk2.mechs[0]
	hms.heat = 62   # two over a cap of sixty
	assert_true(pol.coolant_worth(sk2, hms, 2) >= 2.0 * Policy.HULL_WEIGHT, "its two points keep the burn")
	assert_eq(Effects.stacks_of(hot, "coolant"), 0, "and leave no Coolant behind")
	Effects.stack(hot, Effects.STATUS["sealed"], Effects.status_scope(Effects.STATUS["sealed"]), "test", 1)
	assert_true(Effects.is_sealed(hot), "sealed")
	assert_eq(pol.coolant_worth(sk2, hms, 2), 0.0, "a sealed Frame's cooling stops")
