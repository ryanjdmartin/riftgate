extends TestCase

## The headless player. Synthetic dice throughout: numbers in tens, static faces where the
## exact number matters. Nothing here reads content.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword


## The three rules written on their one piece since 15 November (keywords before), set on a test's
## own entry: damage past a kill spilling behind (the Overrun Gearing's), the Web Bomb's web and
## the Combat Translocator's swap.
func _spiller(f: Face) -> Face:
	f.spills = true
	return f


func _webber(f: Face) -> Face:
	f.webs = true
	return f


func _swapper(f: Face) -> Face:
	f.swaps = true
	return f


func _mech(name: String, d: Die, shield: int = 40, hull: int = 100) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = shield
	u.shield_max = shield
	u.hull = hull
	u.hull_max = hull
	u.die = d
	return u


func _ghoul(hp: int = 30, atk: int = 10) -> Foe:
	return Foe.make("revenant", hp, atk)


func _archer(hp: int = 30, atk: int = 10) -> Foe:
	return Foe.make("archer", hp, atk, true)


## What a foe's last act costs the team when it falls, whole (15 October, the Gargantuan King's
## Meteor; valued 22 October): its blow the moment it falls, on the machine that makes the kill
## (`killer`; nobody when none does, Ryan, 17 November) or every machine for a blow at every
## machine, through each one's shield and armour as they stand, and its fall's steps. The bot
## weighs what a wait could save of it (Policy.last_act_deterrent); the whole price is pinned here.
static func _last_act_cost(sk: Skirmish, f: Foe, killer: Skirmish.MechState = null) -> float:
	var blow := f.last_act()
	if blow.is_empty():
		return Policy.fall_steps_cost(sk, f, killer)
	return Policy._last_blow_cost(sk, f, blow, killer, false) + Policy.fall_steps_cost(sk, f, killer)


func test_greedy_takes_the_kill_over_the_scratch() -> void:
	var sk := Skirmish.new(3)
	sk.add_mech(_mech("A", Die.single(Face.attack(30, L))))
	sk.add_foes([_ghoul(30, 20), _ghoul(90, 10)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	pol.play_round(sk)
	var dead := 0
	for f in [sk.front[0], sk.front[1]]:
		if f == null:
			dead += 1
	assert_eq(dead, 1, "the die went on the ghoul it could kill")
	assert_eq(sk.dealt.size(), 0, "nothing waits: two foes, two slots")
	assert_eq(int(pol.spends.get("", 0)), 1, "one spend tallied under the entry's component")


func test_greedy_shields_the_machine_about_to_die() -> void:
	var sk := Skirmish.new(3)
	var tank := _mech("Tank", Die.single(Face.shield(20)), 40, 100)
	var weak := _mech("Weak", Die.single(Face.attack(10, L)), 40, 20)
	weak.shield = 10   # a sliver standing, with room for more: a shield at nothing is broken and takes none
	sk.add_mech(tank)
	sk.add_mech(weak)
	sk.add_foes([_ghoul(300, 30)])
	sk.begin()
	sk.start_round()
	sk.front[0].target = sk.mechs[1]   # its pick, set: the test is the shield's, not the aim's
	assert_true(sk.forecast(sk.mechs[1])["destroyed"], "the ghoul would wreck the weak machine")
	Policy.make(Policy.GREEDY).play_round(sk)
	assert_eq(weak.shield, 30, "the tank's shield went on the weak machine, not itself")
	assert_eq(tank.shield, 40, "and the tank kept its own")
	sk.end_round()
	assert_eq(weak.hull, 20, "so it lived: the shield took the whole thirty")


func test_greedy_vents_before_it_burns() -> void:
	var sk := Skirmish.new(3)
	var hot := _mech("Hot", Die.single(Face.vent(30)), 40, 100)
	sk.add_mech(hot)
	sk.add_foes([_ghoul(300, 1)])
	sk.begin()
	sk.start_round()
	sk.mechs[0].heat = 80   # twenty over a cap of sixty
	assert_eq(int(sk.forecast(sk.mechs[0])["overheat"]), 20, "twenty would burn at the round's end")
	Policy.make(Policy.GREEDY).play_round(sk)
	assert_eq(sk.mechs[0].heat, 50, "vented")
	sk.end_round()
	assert_eq(hot.hull, 100, "no burn: the vent was spent on the one who needed it")


## The cautious persona (30 October, the heat report's): heat above its line is priced as an
## overheat's hull, so a vent is worth taking where no overheat looms, and a hot spend above
## the line costs what an overheat would; the rungs as they are pay nothing under the cap.
func test_the_cautious_persona_prices_heat_above_its_line() -> void:
	var sk := Skirmish.new(3)
	sk.add_mech(_mech("Hot", Die.single(Face.vent(30)), 40, 100))
	sk.add_foes([_ghoul(300, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = 45   # under the cap of sixty: no overheat looms
	assert_eq(int(sk.forecast(ms)["overheat"]), 0, "nothing would burn")
	var plain := Policy.make(Policy.GREEDY)
	var careful := Policy.make(Policy.GREEDY)
	careful.cool_above = 50
	assert_eq(plain.caution_line(ms), -1, "the persona off")
	assert_eq(careful.caution_line(ms), 30, "half of sixty")
	assert_true(absf(careful.vent_score(sk, ms, 30) - plain.vent_score(sk, ms, 30) - 15.0 * Policy.HULL_WEIGHT) < 0.001, "the vent's worth gains the fifteen over the line, as hull")
	assert_true(absf(careful.vent_score(sk, ms, 10) - plain.vent_score(sk, ms, 10) - 10.0 * Policy.HULL_WEIGHT) < 0.001, "a smaller vent, what it takes off")
	var gun := Face.attack(10, L, [], 8)
	assert_eq(plain.heat_cost(sk, ms, gun), 0.0, "the greedy pays nothing under the cap")
	assert_eq(careful.heat_cost(sk, ms, gun), 8.0 * Policy.HULL_WEIGHT, "the persona pays for every point above its line")
	ms.heat = 26
	assert_eq(careful.heat_cost(sk, ms, gun), 4.0 * Policy.HULL_WEIGHT, "from under the line, only the part past it")


## The overheat's what-if switch (30 October): the bot prices an overheat at the hull it burns, on
## the spend that causes it and on the vent that saves it.
func test_the_bot_prices_an_overheat_at_its_burn() -> void:
	var sk := Skirmish.new(3)
	sk.add_mech(_mech("Hot", Die.single(Face.vent(30)), 40, 100))
	sk.add_foes([_ghoul(300, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var pol := Policy.make(Policy.GREEDY)
	var gun := Face.attack(10, L, [], 10)
	ms.heat = 55   # the gun would end the turn five past the cap of sixty
	var cost_plain := pol.heat_cost(sk, ms, gun)
	ms.heat = 70   # ten past it: the vent of ten saves the whole burn
	var vent_plain := pol.vent_score(sk, ms, 10)
	Skirmish.overheat_scale = 2
	var vent_doubled := pol.vent_score(sk, ms, 10)
	ms.heat = 55
	var cost_doubled := pol.heat_cost(sk, ms, gun)
	Skirmish.overheat_scale = 1
	# The first turn past the maximum breaks the shield, and what stands there burns again: the
	# burn twice over, and the forty of shield it would lose.
	assert_true(absf(cost_plain - (5.0 * 2.0 + 40.0) * Policy.HULL_WEIGHT) < 0.001, "five past the cap: its burn now and again, and the shield the overheat breaks: %f" % cost_plain)
	assert_true(absf(cost_doubled - (10.0 * 2.0 + 40.0) * Policy.HULL_WEIGHT) < 0.001, "doubled, the hull it burns, the shield the same: %f" % cost_doubled)
	assert_true(absf(vent_doubled - vent_plain - 10.0 * Policy.HULL_WEIGHT) < 0.001, "the vent saves twice the hull")


## The overheat's other what-if priced (30 October): the spend that starts an overheat pays for
## the corruption it lays; nothing while it is off.
func test_the_bot_prices_an_overheats_corruption() -> void:
	var sk := Skirmish.new(3)
	sk.add_mech(_mech("Hot", Die.of([Face.vent(30), Face.attack(10, L, [], 10)]), 40, 100))
	sk.add_foes([_ghoul(300, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var pol := Policy.make(Policy.GREEDY)
	assert_eq(pol.overheat_marks_cost(ms, 0, 30), 0.0, "off: nothing")
	Skirmish.overheat_corrupt = 1
	var corrupt := pol.overheat_marks_cost(ms, 0, 5)
	var again := pol.overheat_marks_cost(ms, 5, 10)
	Skirmish.overheat_corrupt = 0
	assert_true(corrupt > 0.0, "the spend that starts the overheat pays for its corruption")
	assert_eq(again, 0.0, "one overheat a turn: a spend that only deepens it lays no more")


## The shield persona (30 October, the support ladders' bot): a shield left standing past this
## round's blows is worth the hull it turns next round, the foes' blows on an average machine at
## a share for the round away, where the rungs bank it at a fifth of a point.
func test_the_shield_persona_values_a_standing_shield_by_next_rounds_blows() -> void:
	var sk := Skirmish.new(3)
	var a := _mech("A", Die.single(Face.shield(8)), 40, 100)
	a.shield = 0
	sk.add_mech(a)
	sk.add_mech(_mech("B", Die.single(Face.attack(5, L)), 40, 100))
	var g := _ghoul(300, 10)
	sk.add_foes([g])
	sk.begin()
	sk.start_round()
	g.target = sk.mechs[1]   # the blow this round falls on the other machine: the shield on A saves nothing now
	var ms: Skirmish.MechState = sk.mechs[0]
	var plain := Policy.make(Policy.GREEDY)
	var ahead := Policy.make(Policy.GREEDY)
	ahead.shield_ahead = true
	assert_true(absf(ahead.next_round_hull(sk, ms) - 5.0) < 0.001, "a blow of ten over two machines")
	var p := plain.shield_score(sk, ms, 8)
	var q := ahead.shield_score(sk, ms, 8)
	assert_true(absf(p - 8.0 * Policy.BANK_WEIGHT) < 0.001, "the rungs bank the eight: %f" % p)
	assert_true(absf(q - (5.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE + 3.0 * Policy.BANK_WEIGHT)) < 0.001, "the persona: five of it turns next round's blow, the rest banks: %f" % q)
	# Next round's blow is the roll's mean, not this round's pick (2 November): a brace at the
	# same weight halves it, and a blow on every machine lands whole at its weight.
	g.actions.append({"id": "cower", "kind": "defend", "effect": "brace", "value": 2, "weight": 1})
	assert_true(absf(ahead.next_round_hull(sk, ms) - 2.5) < 0.001, "ten over two machines at one weight, nothing at the other: %f" % ahead.next_round_hull(sk, ms))
	g.actions.append({"id": "sweep", "factor": 1.0, "strikes": 1, "weight": 2, "keywords": ["all"]})
	assert_true(absf(ahead.next_round_hull(sk, ms) - 6.25) < 0.001, "the sweep's ten whole at two weights of four: %f" % ahead.next_round_hull(sk, ms))
	g.actions.append({"id": "wind_up", "factor": 3.0, "strikes": 1, "weight": 1, "keywords": [], "then": "sweep"})
	assert_true(absf(ahead.next_round_hull(sk, ms) - 20.0 / 3.0) < 0.001, "the wind-up's thirty over two beside the ten over two and the brace, three weights, its follow-up (the sweep) never rolled: %f" % ahead.next_round_hull(sk, ms))


## The aggressor's habit (the refit pass, 9 November): a block is worth a share of what the rung
## reads, so the bot rerolls it away for a gun and spends one only when its die is stuck showing
## it; a buff that is no block keeps its worth. The hull the blocks keep is read as the gap
## between the two.
func test_the_aggressor_values_a_block_at_a_share_and_never_rerolls_for_one() -> void:
	var wall := Face.buff("barrier")
	var coil := Face.buff("overcharged", 2)
	assert_true(Policy.is_block(wall) and Policy.is_block(Face.buff("braced", 2)) and Policy.is_block(Face.buff("ward")) and Policy.is_block(Face.buff("phased")), "a Barrier, Armoured, a Ward and Phased are blocks")
	assert_false(Policy.is_block(coil) or Policy.is_block(Face.attack(10, L)) or Policy.is_block(Face.shield(8)) or Policy.is_block(null), "a damage buff, a gun and a shield are none")
	var gun := Face.attack(10, L)
	var sk := Skirmish.new(1)
	sk.add_mech(_mech("A", Die.of([wall, coil, gun]), 20, 100))
	sk.add_foes([_ghoul(500, 60)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var plain := Policy.make(Policy.GREEDY)
	var bold := Policy.make(Policy.GREEDY)
	bold.guard_weight = 0.05
	var p := plain.machine_spend_score(sk, ms, ms, wall)
	assert_true(p > plain.attack_score(sk, ms, gun, sk.front[0]), "the rung takes the Barrier over its gun against a blow of sixty: %f" % p)
	assert_true(absf(bold.machine_spend_score(sk, ms, ms, wall) - p * 0.05) < 0.001, "the aggressor reads it at its share")
	assert_eq(bold.machine_spend_score(sk, ms, ms, coil), plain.machine_spend_score(sk, ms, ms, coil), "a buff that is no block at its whole worth")
	# A die of the Barrier and a gun (a reroll never lands on the same entry): the rung ends every
	# round behind the Barrier, the aggressor on the gun, and it pays the blow for it.
	for seed in range(1, 9):
		for habit in [1.0, 0.05]:
			var s2 := Skirmish.new(seed)
			var m := _mech("B", Die.of([wall, gun]), 20, 100)
			s2.add_mech(m)
			var g := _ghoul(500, 60)
			s2.add_foes([g])
			s2.begin()
			s2.start_round()
			var pol := Policy.make(Policy.GREEDY, seed)
			pol.guard_weight = habit
			pol.play_round(s2)
			s2.end_round()
			if habit == 1.0:
				assert_eq([m.hull, g.hp], [100, 500], "seed %d: the rung's Barrier takes the blow whole, and nothing is fired" % seed)
			else:
				assert_eq([m.hull, g.hp], [60, 490], "seed %d: the aggressor fires, and the sixty lands on its twenty of shield" % seed)
	# Stuck with it, the aggressor spends it all the same: a die of the Barrier alone.
	var s3 := Skirmish.new(2)
	var lone := _mech("C", Die.single(wall), 20, 100)
	s3.add_mech(lone)
	s3.add_foes([_ghoul(500, 60)])
	s3.begin()
	s3.start_round()
	var stuck := Policy.make(Policy.GREEDY, 2)
	stuck.guard_weight = 0.05
	stuck.play_round(s3)
	s3.end_round()
	assert_eq(lone.hull, 100, "the block it could not reroll away is still spent")


func test_greedy_rerolls_a_face_under_the_average() -> void:
	# A die of one blank and one big gun: whichever shows first, the bot ends the round on
	# the gun, having rerolled the blank away (a reroll never lands on the same entry).
	var die := Die.of([Face.blank(), Face.attack(30, L)])
	var wins := 0
	for seed in range(1, 21):
		var sk := Skirmish.new(seed)
		sk.add_mech(_mech("A", die))
		sk.add_foes([_ghoul(30, 1)])
		sk.begin()
		sk.start_round()
		var pol := Policy.make(Policy.GREEDY, seed)
		pol.play_round(sk)
		if sk.outcome == Skirmish.Outcome.VICTORY:
			wins += 1
		assert_true(pol.rerolls <= Skirmish.REROLLS_PER_ROUND, "never more rerolls than the round allows")
	assert_eq(wins, 20, "every seed ends with the ghoul dead: the blank was always rerolled")


func test_random_never_rerolls_and_still_finishes() -> void:
	var die := Die.of([Face.blank(), Face.attack(30, L)])
	var sk := Skirmish.new(5)
	sk.add_mech(_mech("A", die, 40, 100))
	sk.add_foes([_ghoul(30, 1), _ghoul(30, 1)])
	sk.begin()
	var pol := Policy.make(Policy.RANDOM, 5)
	var outcome := pol.play(sk)
	assert_eq(pol.rerolls, 0, "random play never rerolls")
	assert_eq(outcome, Skirmish.Outcome.VICTORY, "and a ghoul that hits for one cannot stop it")
	assert_eq(sk.state, Skirmish.State.DONE, "the fight was played to its end")
	assert_true(pol.rounds >= 2, "two ghouls took at least two rounds")
	assert_eq(int(pol.spends.get("", 0)) + int(pol.spends.get("empty", 0)), pol.rounds, "one spend a round, gun or blank")


func test_a_fight_nobody_can_finish_stalls() -> void:
	var u := _mech("A", Die.single(Face.blank()), 0, 100)
	u.armour = 10
	var sk := Skirmish.new(1)
	sk.add_mech(u)
	sk.add_foes([_ghoul(30, 10)])   # armour eats the whole blow, the die does nothing
	sk.begin()
	var pol := Policy.make(Policy.GREEDY)
	pol.play(sk)
	assert_true(pol.stalled, "stalled, not looping forever")
	assert_eq(pol.rounds, Policy.MAX_ROUNDS, "after the round cap")
	assert_eq(sk.outcome, Skirmish.Outcome.NONE, "the skirmish itself is undecided")
	assert_true(pol.stalemate, "and a stalemate: nothing changed for ten rounds running (the long wall brief, section 5)")


## A fight that moves every round is no stalemate, however long (the long wall brief, section 5:
## ten rounds running with no foe's HP, no machine's hull or shield changed).
func test_a_fight_that_moves_is_no_stalemate() -> void:
	var u := _mech("A", Die.single(Face.attack(1, L)), 0, 900)
	var sk := Skirmish.new(1)
	sk.add_mech(u)
	sk.add_foes([_ghoul(40, 1)])
	sk.begin()
	var pol := Policy.make(Policy.GREEDY)
	pol.play(sk)
	assert_true(pol.rounds > Policy.STALEMATE_ROUNDS, "a long fight")
	assert_false(pol.stalemate, "that moved every round")


## The fight bot plays a losing fight to its end (the long wall brief 3.5: there is no
## withdrawal, and the withdrawing persona went with it).
func test_the_fight_bot_plays_a_losing_fight_to_its_end() -> void:
	var sk := Skirmish.new(2)
	sk.add_mech(_mech("A", Die.single(Face.attack(10, L)), 0, 100))
	sk.add_foes([_ghoul(300, 30)])
	sk.begin()
	var pol := Policy.make(Policy.GREEDY)
	var outcome := pol.play(sk)
	assert_eq(outcome, Skirmish.Outcome.DEFEAT, "fought to the wreck")
	assert_true(sk.mechs[0].unit.hull <= 0, "nothing left of it")


func test_greedy_holds_a_die_rather_than_burn_out() -> void:
	var sk := Skirmish.new(1)
	var frail := _mech("Frail", Die.single(Face.attack(10, L, K.NONE, 80)), 40, 15)   # eighty heat on a cap of sixty: twenty over, on fifteen hull
	sk.add_mech(frail)
	sk.add_foes([_ghoul(300, 1)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	pol.play_round(sk)
	assert_false(sk.mechs[0].assigned, "the die was held: the spend would have burnt the machine out")
	assert_eq(pol.spends.size(), 0, "nothing tallied")
	sk.end_round()
	assert_true(frail.hull > 0, "and it lives")
	var bold := _mech("Bold", Die.single(Face.attack(10, L, K.NONE, 80)), 40, 100)
	var sk2 := Skirmish.new(1)
	sk2.add_mech(bold)
	sk2.add_foes([_ghoul(300, 1)])
	sk2.begin()
	sk2.start_round()
	Policy.make(Policy.GREEDY).play_round(sk2)
	assert_false(sk2.mechs[0].assigned, "ten damage for thirty hull of burn is held too")


func test_shield_only_die_is_spent_on_the_one_machine() -> void:
	var sk := Skirmish.new(1)
	var u := _mech("A", Die.single(Face.shield(10)), 40, 100)
	u.shield = 10
	sk.add_mech(u)
	sk.add_foes([_ghoul(30, 1)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	pol.play_round(sk)
	assert_true(sk.mechs[0].assigned, "the shield was spent")
	assert_eq(sk.mechs[0].unit.shield, 20, "on itself, the only machine")


func test_greedy_holds_a_volatile_die_that_would_wreck_the_machine() -> void:
	# At the single-digit scale the bot's weights are set to (the stock pass, 22 October): a
	# blow of 3 kills a foe of 3 HP that hits for 1, and the bite is 3.
	var sk := Skirmish.new(3)
	var bomb := Face.attack(3, L)
	bomb.volatile = 3
	sk.add_mech(_mech("A", Die.single(bomb), 8, 3))
	sk.add_foes([_ghoul(3, 1)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(Policy.volatile_cost(sk, ms, ms.face()) > Policy.DEATH_WEIGHT, "the bite would finish the machine, and the bot knows the price")
	pol.play_round(sk)
	assert_true(sk.front[0] != null and sk.front[0].alive(), "the kill is not taken")
	assert_eq(sk.mechs[0].unit.hull, 3, "the machine stands")
	var s2 := Skirmish.new(3)
	var bomb2 := Face.attack(3, L)
	bomb2.volatile = 3
	s2.add_mech(_mech("B", Die.single(bomb2), 8, 30))
	s2.add_foes([_ghoul(3, 1)])
	s2.begin()
	s2.start_round()
	Policy.make(Policy.GREEDY).play_round(s2)
	assert_eq(s2.front[0], null, "with hull to spare the kill is worth the bite")
	assert_eq(s2.mechs[0].unit.hull, 27, "paid for")


## The gated stuns (22 October): the bot values a gated Suppress only where its gate is open,
## reads a consumer's blow with the stacks in, and gives up the ticks it eats.
func test_greedy_values_a_gated_stun_where_it_lands_and_prices_what_a_consumer_eats() -> void:
	var gun := Face.attack(3, I, [K.SUPPRESS])
	gun.gates = {"suppress": {"when": "target_status", "status": "brittled"}}
	var sk := Skirmish.new(3)
	sk.add_mech(_mech("A", Die.single(gun), 40, 100))
	var plain := _ghoul(100, 20)
	var marked := _ghoul(100, 20)
	sk.add_foes([plain, marked])
	sk.begin()
	sk.start_round()
	Effects.stack(marked, Effects.STATUS["brittled"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_HALF)
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	var on_marked := pol.attack_score(sk, ms, gun, marked)
	var on_plain := pol.attack_score(sk, ms, gun, plain)
	var open_part := on_marked - pol.expected_damage(sk, ms, gun, marked)
	var shut_part := on_plain - pol.expected_damage(sk, ms, gun, plain)
	assert_true(open_part > shut_part + 1.0, "the stun counts only where the gate is open (%s against %s)" % [open_part, shut_part])
	var charge := Face.attack(2, L)
	charge.consumes = "ablating"
	charge.per_consumed = 1
	var plain_charge := Face.attack(2, L)
	Effects.stack(plain, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 3)
	assert_eq(int(pol.damage_outcomes(sk, ms, charge, plain)[0][0]), 5, "the bot reads the blow with the three stacks in")
	var eat := pol.attack_score(sk, ms, charge, plain) - pol.expected_damage(sk, ms, charge, plain)
	var keep := pol.attack_score(sk, ms, plain_charge, plain) - pol.expected_damage(sk, ms, plain_charge, plain)
	assert_true(eat < keep, "and gives up the ticks the stacks would have dealt (%s against %s)" % [eat, keep])


## Instant (12 November): a spend that gives its machine its turn back, Rapid's or Instant's, is
## worth about the die's own average blow more; a piece Instant during its machine's Rage (the
## Nemesis's Knuckles of Fury, 23 November: Face.during) is read by the bot through the entry as its
## machine makes it (Effects.effective_face), so it counts only in the Rage, its die then the fist
## alone. Synthetic passive and piece.
func test_greedy_values_an_instant_spend_as_another_roll() -> void:
	var fist := Face.attack(10, L)
	fist.component = "test_fist"
	fist.during = "rage"
	fist.during_keywords = [Face.Keyword.INSTANT]
	var gun := Face.attack(20, L)
	var sk := Skirmish.new(3)
	var m := _mech("A", Die.of([fist, gun]), 0, 200)
	m.grant_passive({"id": "fury", "name": "Fury", "description": "", "effects": [{"trigger": "static", "effect": "rage_form", "piece": "test_fist"}]})
	sk.add_mech(m)
	sk.add_foes([_ghoul(500, 10)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	var g: Foe = sk.front[0]
	ms.face_index = 0
	assert_false(Effects.effective_face(m, fist).has(Face.Keyword.INSTANT), "calm: the plain fist")
	var bare := pol.attack_score(sk, ms, fist, g)
	Effects.stack(m, Effects.STATUS["rage"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_true(Effects.effective_face(m, fist).has(Face.Keyword.INSTANT), "raging: Instant")
	assert_eq(snappedf(pol.attack_score(sk, ms, fist, g) - bare, 0.01), snappedf(Policy.ROLL_AGAIN_WEIGHT * 10.0, 0.01),
		"Instant: another roll, the die's average blow (the fist alone, its die in the Rage)")


func test_the_bot_reads_a_shocked_foe_as_taking_double() -> void:
	var sk := Skirmish.new(1)
	var f := Face.attack(20, L)
	sk.add_mech(_mech("A", Die.single(f), 40, 100))
	var g := _ghoul(500, 10)
	sk.add_foes([g])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(pol.expected_damage(sk, ms, f, g), 20.0, "plain")
	Effects.stack(g, Effects.STATUS["shocked"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_eq(pol.expected_damage(sk, ms, f, g), 40.0, "doubled while the shock stands")
	var burst := Face.attack(20, L)
	burst.strikes = 3
	assert_eq(pol.expected_damage(sk, ms, burst, g), 80.0, "only the first of three blows is doubled")


## A flat buff lands on every strike, so the bot counts Empowered once a strike of the ally's
## gun showing: twice on a split gun (the Skua's), once on a plain one.
func test_greedy_counts_a_flat_buff_once_a_strike_of_the_allys_gun() -> void:
	var split := {"id": "split", "name": "Split", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "split_strikes", "value": 2}]}
	var sk := Skirmish.new(1, 2)
	var coil := Face.buff("overcharged", 2)
	var plain := _mech("P", Die.single(Face.attack(4, L)), 40, 100)
	var skua := _mech("S", Die.single(Face.attack(4, L)), 40, 100)
	skua.grant_passive(split)
	sk.add_mech(_mech("B", Die.single(coil), 40, 100))
	sk.add_mech(plain)
	sk.add_mech(skua)
	sk.add_foes([_ghoul(100, 10), _ghoul(100, 10)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var on_plain := pol.buff_score(sk, sk.mechs[1], coil)
	var on_skua := pol.buff_score(sk, sk.mechs[2], coil)
	assert_true(on_plain > 0.0, "worth something on a gun showing")
	assert_true(absf(on_skua - 2.0 * on_plain) < 0.001, "twice as much on a gun that strikes twice")
	# A primer is worth what its rider leaves (15 November, a placeholder): Primed an Ablate 1 a
	# stack on the fires to come, a stack's tick at the bot's weight for a point of Ablating.
	var tick := float(Effects.STATUS["ablating"]["effects"][0]["value"])
	assert_eq(pol.buff_score(sk, sk.mechs[1], Face.buff("primed", 2)), 2.0 * tick * Policy.ABLATE_WEIGHT, "Primed 2: two stacks of Ablating to come")


func test_greedy_lures_when_it_saves_the_glass_machine() -> void:
	var sk := Skirmish.new(2, 2)
	var klaxon := Face.attack(0, I, K.LURE)
	klaxon.add_keyword(K.CLEAVE)
	var plain := Face.attack(0, I)
	var tank := _mech("Tank", Die.of([klaxon, plain]), 40, 200)
	var glass := _mech("Glass", Die.single(Face.blank()), 0, 15)
	sk.add_mech(tank)
	sk.add_mech(glass)
	sk.add_foes([_ghoul(500, 10), _ghoul(500, 10)])
	sk.begin()
	sk.start_round()
	for f in sk.field_foes():
		f.target = sk.mechs[1]   # both on the glass
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(pol.lure_score(sk, ms, sk.field_foes()) > Policy.DEATH_WEIGHT, "the lure saves a machine, and the bot sees it")
	assert_true(pol.attack_score(sk, ms, klaxon, sk.front[0]) > Policy.DEATH_WEIGHT, "so the klaxon spent on either ghoul is worth a life")
	assert_eq(pol.attack_score(sk, ms, plain, sk.front[0]), 0.0, "a plain entry of no damage is worth nothing")
	assert_true(pol.face_value(sk, ms, klaxon) > pol.face_value(sk, ms, plain), "so the klaxon is the better entry")
	# A disrupt is worth the blow it turns into a quieter move, and nothing when there is none.
	var g: Foe = sk.front[0]
	g.actions = [Foe.basic_action(), {"id": "roar", "name": "Roar", "kind": "debuff", "effect": "drain_rerolls", "value": 1, "weight": 1, "text": ""}]
	g.action = g.actions[0]
	assert_eq(Policy.disrupt_score(sk, g), 10.0 * Policy.HULL_WEIGHT, "the roar is quieter than the blow")
	assert_eq(Policy.disrupt_score(sk, sk.front[1]), 0.0, "a foe with only its blow cannot be moved")


## A rallier's threat is what its rally adds to the blows after it this round (26 October), so
## killing, Suppressing or Disrupting it weighs the fodder it lifts, and the forecast reads the
## lifted blows.
func test_the_bot_reads_a_rallier_by_the_blows_its_rally_lifts() -> void:
	var sk := Skirmish.new(3, 3)
	sk.add_mech(_mech("A", Die.single(Face.attack(10, L)), 0, 300))
	var lord := _ghoul(500, 50)
	var howl := {"id": "howl", "name": "Howl", "kind": "buff", "effect": "rally", "value": 5, "weight": 1, "text": ""}
	lord.actions = [Foe.basic_action(), howl]
	sk.add_foes([lord, _ghoul(500, 10), _ghoul(500, 10)])
	sk.begin()
	sk.start_round()
	assert_true(sk.front[0] == lord, "the rallier acts first")
	lord.action = howl
	assert_eq(sk.incoming_for(sk.mechs[0]), 30, "the forecast reads both lifted blows")
	assert_eq(Policy._threat_now(lord, sk), 10.0, "the rallier threatens what its rally adds: 5 on each of two blows")
	assert_eq(Policy.suppress_worth(sk, lord), 10.0, "and a Suppress on it is worth that")
	assert_eq(Policy.disrupt_score(sk, lord), 0.0, "a Disrupt turning it to its 50 is worth nothing")
	lord.action = lord.actions[0]
	assert_eq(Policy._threat_now(lord, sk), 50.0, "on its blow it threatens its blow")


func test_the_bot_weighs_a_blow_at_every_machine_on_each_and_no_lure_turns_it() -> void:
	var sk := Skirmish.new(2, 2)
	var tank := _mech("Tank", Die.single(Face.attack(0, I, K.LURE)), 40, 200)
	var glass := _mech("Glass", Die.single(Face.blank()), 0, 10)
	sk.add_mech(tank)
	sk.add_mech(glass)
	sk.add_foes([_ghoul(500, 10)])
	sk.begin()
	sk.start_round()
	var storm: Foe = sk.front[0]
	storm.actions = [{"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all"], "text": ""},
		{"id": "roar", "name": "Roar", "kind": "debuff", "effect": "drain_rerolls", "value": 1, "weight": 1, "text": ""}]
	storm.action = storm.actions[0]
	storm.target = sk.mechs[1]   # named the glass, for a lure to have something to turn
	assert_eq(Policy.disrupt_score(sk, storm), 20.0 * Policy.HULL_WEIGHT, "turning it to its roar saves the blow on both machines")
	var pol := Policy.make(Policy.GREEDY)
	assert_eq(pol.lure_score(sk, sk.mechs[0], [storm]), 0.0, "a lure saves nothing: the blow lands on both whoever it names")
	assert_true(sk.forecast(sk.mechs[1])["destroyed"], "the glass is wrecked by it either way, the forecast says")
	assert_eq(sk.incoming_for(sk.mechs[0]), 10, "and the tank takes it too")


func test_greedy_values_the_spill_behind_a_dying_foe() -> void:
	var sk := Skirmish.new(1, 1)
	var plain := Face.attack(50, L)
	var ram := _spiller(Face.attack(50, L))
	sk.add_mech(_mech("A", Die.of([plain, ram]), 40, 100))
	sk.add_foes([_ghoul(20, 10), _archer(40, 10)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	var a := pol.attack_score(sk, ms, plain, sk.front[0])
	var b := pol.attack_score(sk, ms, ram, sk.front[0])
	assert_true(b > a + 29.0, "the thirty that spills into the archer counts")


func test_greedy_spends_a_free_reroll_before_the_teams() -> void:
	var director := {"id": "director", "name": "Battery Director", "description": "", "effects": [
		{"trigger": "static", "effect": "free_reroll", "value": 1}]}
	var sk := Skirmish.new(5)
	var a := _mech("A", Die.of([Face.blank(), Face.attack(30, L), Face.attack(30, L), Face.attack(30, L)]), 40, 100)
	a.grant_passive(director)
	sk.add_mech(a)
	sk.add_foes([_ghoul(500, 10)])
	sk.begin()
	sk.start_round()
	sk.mechs[0].face_index = 0   # the blank
	var pol := Policy.make(Policy.GREEDY)
	pol._greedy_rerolls(sk)
	assert_true(sk.mechs[0].face_index != 0, "the blank was rerolled")
	assert_eq(sk.mechs[0].free_rerolls, 0, "with the machine's own reroll")
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND, "the team's untouched")


func test_greedy_values_a_cleanse_where_there_is_something_to_clear() -> void:
	var sk := Skirmish.new(1)
	var plain := Face.vent(20)
	var scrub := Face.vent(20)
	scrub.add_keyword(K.CLEANSE)
	var m := _mech("A", Die.of([plain, scrub, Face.attack(20, L)]), 40, 100)
	sk.add_mech(m)
	sk.add_foes([_ghoul(500, 10)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(pol.machine_spend_score(sk, ms, ms, scrub), pol.machine_spend_score(sk, ms, ms, plain), "nothing to clear: a cleanse vent is a vent")
	Effects.corrupt_entry(m, 2, "foe:x", 2)
	assert_true(pol.machine_spend_score(sk, ms, ms, scrub) > pol.machine_spend_score(sk, ms, ms, plain), "a corrupted gun makes the cleanse worth more")
	Effects.disable_entry(m, 2, "cooldown", sk.round)
	var before := pol.cleanse_score(sk, ms)
	Effects.disable_entry(m, 2, "foe:x", sk.round + 1)
	assert_true(pol.cleanse_score(sk, ms) > before, "a foe's disable is worth clearing, a cooldown is not")


## A foe's cleanse lifts a stun on its pick, drawn as the round opens (Ryan, 26 November): a stun
## laid there is worth nothing to the bot, the pick freed still threatens its blow, the cleanse is
## worth the blow it frees, and a stun on a foe no cleanse picked holds.
func test_the_bot_reads_a_cleanse_of_a_stun_at_the_blow_it_frees() -> void:
	var sk := Skirmish.new(1, 3)
	sk.add_mech(_mech("A", Die.single(Face.attack(1, L)), 40, 100))
	var healer := Foe.make("caster", 500, 1)
	healer.actions = [{"id": "cleanse", "name": "Cleanse", "kind": "defend", "effect": "cleanse", "weight": 1, "when": "ally_marked", "text": ""}]
	healer.action = healer.actions[0]
	var g := _ghoul(500, 10)
	var h := _ghoul(500, 10)
	sk.add_foes([healer, g, h])
	sk.begin()
	if sk.field_foes()[0] != healer:
		sk._swap(sk.field_foes()[0], healer)   # the cleanser strikes first
	Effects.stack(g, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 1)
	sk.start_round()
	assert_eq(healer.ally_pick, g, "the cleanse picks the marked ghoul as the round opens")
	var before := Policy._cleanse_worth(healer, sk)
	var blow := float(sk.foe_blow(g) * g.strikes())
	assert_true(blow > 0.0, "the ghoul shows a blow")
	assert_eq(Policy.suppress_worth(sk, g), 0.0, "a stun on the cleanse's pick is worth nothing: the cleanse lifts it first")
	assert_true(Policy.suppress_worth(sk, h) > 0.0, "one on the other ghoul holds")
	assert_true(sk._suppress(g), "the stun lands")
	sk._refresh_freed()
	assert_true(g.freed, "freed, the cleanse coming first")
	assert_true(is_equal_approx(Policy._threat_now(g, sk), blow), "so it still threatens its blow")
	assert_true(is_equal_approx(Policy._cleanse_worth(healer, sk) - before, blow), "and the cleanse is worth the blow it frees")
	assert_true(sk._suppress(h), "a stun on the other")
	sk._refresh_freed()
	assert_eq(Policy._threat_now(h, sk), 0.0, "holds: a stunned foe no cleanse frees threatens nothing")


func test_greedy_values_a_shock_by_the_doubled_blow_to_come() -> void:
	var sk := Skirmish.new(1, 1)
	var projector := Face.attack(0, L, K.SHOCK)
	var plain := Face.attack(0, L)
	var m := _mech("A", Die.of([projector, plain]), 40, 100)
	sk.add_mech(m)
	sk.add_mech(_mech("B", Die.single(Face.attack(30, L)), 40, 100))
	var g := _ghoul(500, 10)
	sk.add_foes([g])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(pol.attack_score(sk, ms, plain, g), 0.0, "an entry of no damage is worth nothing")
	assert_true(pol.attack_score(sk, ms, projector, g) > 0.0, "a shock is worth the team's next blow again")
	Effects.stack(g, Effects.STATUS["shocked"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_eq(pol.attack_score(sk, ms, projector, g), 0.0, "and nothing on a foe already carrying one")


## 23 October: a Shock is worth the blow it will double, the biggest an ally still to act shows
## on that foe, so a projector of no damage beside a big gun survives the rerolls every rung
## shares; with no hitter in hand it falls back to the team's average blow and reads as the
## bad roll it then is.
func test_a_shock_is_worth_the_hitter_in_hand_and_survives_the_rerolls() -> void:
	var sk := Skirmish.new(1, 1)
	var projector := Face.attack(0, L, K.SHOCK)
	sk.add_mech(_mech("A", Die.of([projector, Face.attack(10, L)]), 40, 100))
	sk.add_mech(_mech("B", Die.single(Face.attack(30, L)), 40, 100))
	var g := _ghoul(500, 10)
	sk.add_foes([g])
	sk.begin()
	sk.start_round()
	sk.mechs[0].face_index = 0   # the projector
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(pol.shock_cash(sk, ms, g), 30.0, "the hitter in hand is the blow a shock doubles")
	assert_true(pol.face_value(sk, ms, projector) > pol.reroll_worth(sk, ms), "so the projector beats its die's average")
	pol._greedy_rerolls(sk)
	assert_eq(sk.mechs[0].face_index, 0, "and is kept through the rerolls")

	var lone := Skirmish.new(1, 1)
	lone.add_mech(_mech("A", Die.of([projector, Face.attack(10, L)]), 40, 100))
	lone.add_mech(_mech("B", Die.single(Face.shield(20)), 40, 100))
	var h := _ghoul(500, 10)
	lone.add_foes([h])
	lone.begin()
	lone.start_round()
	lone.mechs[0].face_index = 0
	var pol2 := Policy.make(Policy.GREEDY)
	var ms2: Skirmish.MechState = lone.mechs[0]
	assert_eq(pol2.shock_cash(lone, ms2, h), Policy._team_raw_attack_mean(lone), "no hitter in hand: the team's average blow")
	pol2._greedy_rerolls(lone)
	assert_true(lone.mechs[0].face_index != 0, "and the projector is rerolled for the gun")


## The funnel-web's valuations (18 October): an ambush bite on a foe looking away is worth
## Vitriol's ticks on what the blow leaves, as the engine ticks it; a web the blows its burst
## will stop.
func test_greedy_bites_the_foe_looking_away() -> void:
	var ambush := {"id": "ambush_t", "name": "Ambush", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "lay_status", "value": "vitriol", "stacks": 1, "when": "target_no_intent", "damaging": true}]}
	var sk := Skirmish.new(3, 2)
	var a := _mech("A", Die.single(Face.attack(10, L)), 0, 500)
	a.grant_passive(ambush)
	var b := _mech("B", Die.single(Face.shield(10)), 40, 500)
	sk.add_mech(a)
	sk.add_mech(b)
	var looking := _ghoul(200, 10)
	var away := _ghoul(200, 10)
	sk.add_foes([looking, away])
	sk.begin()
	sk.start_round()
	looking.target = sk.mechs[0]
	away.target = sk.mechs[1]
	var pol := Policy.make(Policy.GREEDY)
	var f := a.die.faces[0]
	assert_true(pol.attack_score(sk, sk.mechs[0], f, away) > pol.attack_score(sk, sk.mechs[0], f, looking), "the foe looking away is worth the bite")
	var share := Effects.status_value("vitriol", "tick_hp_share")   # the status's number, a field the loops move
	var hp := 138
	var due := 0
	for stacks in [3, 2, 1]:
		var tick: int = hp * share * int(stacks) / 100
		due += tick
		hp -= tick
	assert_eq(int(Policy.dot_payout("vitriol", 3, 138)), due, "a bite's three stacks on 138 HP: the share a stack, three ticks, each on what the last left")
	assert_eq(int(Policy.dot_payout("ablating", 3, 500)), 6, "Ablating's flat ticks: three, two, one stacks of a point (18 October)")
	pol.play_round(sk)
	assert_eq(Effects.stacks_of(away, "vitriol"), 1, "and the die went there")
	assert_eq(Effects.stacks_of(looking, "vitriol"), 0, "not on the one looking")


func test_greedy_values_a_web_by_the_turns_its_burst_takes() -> void:
	var sk := Skirmish.new(3, 3)
	var a := _mech("A", Die.single(_webber(Face.attack(0, L))), 0, 500)
	sk.add_mech(a)
	var small := _ghoul(500, 10)
	var mid := _ghoul(500, 20)
	var big := _ghoul(500, 40)
	sk.add_foes([small, mid, big])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	assert_eq(pol.web_score(sk, big), 60.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE, "a web on the big one: its next turn and the middle one's, caught beside it, each a round ahead")
	assert_eq(pol.web_score(sk, small), 30.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE, "on the small one: its own and the middle one's to its left")
	Effects.grant_for_rounds(big, Effects.STATUS["suppressed"], "mech", sk.round)
	assert_false(Policy.web_stuns(big), "a foe stunned this round ends it Numbed, and the burst only strips a stack")
	assert_eq(pol.web_score(sk, big), 20.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE, "so a web on it is worth the catch alone")
	Effects.remove(big, "suppressed")
	Effects.stack(mid, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 2, Effects.DECAY_NONE)
	assert_eq(pol.web_score(sk, big), 40.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE, "a foe with two of Numbed ends the round with one: the burst strips it and stuns nothing")
	Effects.remove(mid, "numbed")
	Effects.stack(mid, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_eq(pol.web_score(sk, big), 60.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE, "one stack is gone by the round's end, so the burst lands")
	Effects.remove(mid, "numbed")
	# A foe already suppressed through the next round takes nothing from the burst, as the fight
	# reads it (Skirmish.suppressed_through): the bot reads the same.
	Effects.grant_for_rounds(mid, Effects.STATUS["suppressed"], "mech", sk.round + 1)
	assert_false(Policy.web_stuns(mid, sk), "a stun already through the next round leaves the burst nothing to take")
	assert_eq(pol.web_score(sk, big), 40.0 * Policy.HULL_WEIGHT * Policy.AHEAD_SHARE, "so the web on the big one is worth its own turn alone")
	Effects.remove(mid, "suppressed")
	pol.play_round(sk)
	assert_true(Effects.has(big, "webbed"), "greedy webs the big one")
	assert_eq(pol.web_score(sk, big), 0.0, "and a web on a webbed foe is worth nothing more")


## Brittle (21 October): the bot values it as damage in hand for the team's blows still to come,
## so a Brittle spray beats the same spray without it while the team has blows to land, and is
## worth less once the team has spent.
func test_greedy_values_brittle_by_the_team_blows_still_to_come() -> void:
	var sk := Skirmish.new(3)
	var brittle := Face.attack(5, L, K.BRITTLE)
	brittle.brittle = 3
	var plain := Face.attack(5, L)
	sk.add_mech(_mech("A", Die.single(brittle), 0, 200))
	sk.add_mech(_mech("B", Die.single(Face.attack(10, L)), 0, 200))
	sk.add_foes([_ghoul(200)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var with := pol.attack_score(sk, sk.mechs[0], brittle, sk.front[0])
	var without := pol.attack_score(sk, sk.mechs[0], plain, sk.front[0])
	assert_true(with > without, "Brittle is worth the team's blows still to come")
	sk.mechs[1].assigned = true
	var spent := pol.attack_score(sk, sk.mechs[0], brittle, sk.front[0])
	assert_true(spent < with and spent > without, "less once the team has spent, and the halved stacks still count for next round")


## A Barrier and a Ward (21 October) are worth what the forecast keeps with them up: the
## Barrier the one big blow, the Ward the needles' riders; nothing a second time.
func test_greedy_values_a_barrier_by_the_blow_it_takes_and_a_ward_by_what_it_turns_away() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var wall := Face.buff("barrier")
	var ward := Face.buff("ward")
	var sk := Skirmish.new(1)
	var m := _mech("A", Die.of([wall, ward, Face.attack(10, L)]), 20, 100)
	sk.add_mech(m)
	sk.add_foes([_ghoul(500, 60)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(pol.machine_spend_score(sk, ms, ms, wall) > 0.0, "a Barrier against a blow of sixty is worth the forty it keeps off the hull")
	assert_eq(pol.machine_spend_score(sk, ms, ms, ward), 0.0, "and a Ward against a plain blow nothing")
	Effects.grant_buff(m, "barrier", 1, "test", sk.round)
	assert_eq(pol.barrier_score(sk, ms), 0.0, "a second Barrier adds nothing")
	var s2 := Skirmish.new(1)
	var n := _mech("B", Die.of([wall, ward, Face.attack(10, L)]), 40, 100)
	s2.add_mech(n)
	var needler := _ghoul(500, 10)
	needler.actions[0]["strikes"] = 4
	needler.actions[0]["keywords"] = ["scorch"]
	s2.add_foes([needler])
	s2.begin()
	s2.start_round()
	var ns: Skirmish.MechState = s2.mechs[0]
	assert_true(pol.machine_spend_score(s2, ns, ns, ward) > 0.0, "four scorching needles: the Ward turns every scorch away")
	assert_true(pol.machine_spend_score(s2, ns, ns, wall) > 0.0, "and the Barrier takes one of the four")


## The bot's read of a foe's four buffs (the ladder's brief, B; 28 October; placeholders): a
## sheltering foe threatens the biggest weapon blow a machine still to act shows on it, a warding
## one nothing, a stoker 2 a stack on every other foe it primes, a knitter its value for each of
## three actions, a primed foe its blow and 2 a stack; a Barrier eats a weapon's first blow in the
## damage read, and a Ward leaves the marks a blow would lay worth nothing.
func test_greedy_gives_a_barrier_nothing_against_a_blow_that_purges_first() -> void:
	# A blow may purge before it lands (18 November: the Pilgrim's knife). The bot's Barrier is
	# worth what the forecast says it keeps off the hull, and the forecast reads the purge.
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1)
	var m := _mech("A", Die.of([Face.buff("barrier"), Face.attack(10, L)]), 20, 100)
	sk.add_mech(m)
	var walker := _ghoul(500, 60)
	sk.add_foes([walker])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	walker.target = ms
	assert_true(pol.barrier_score(sk, ms) > 0.0, "against a plain blow of sixty a Barrier is worth the forty it keeps off the hull")
	var knife: Dictionary = walker.action.duplicate(true)
	knife["before"] = Foe.also_from([{"effect": "dispel", "value": 1}], "Knife")
	walker.action = knife
	assert_eq(pol.barrier_score(sk, ms), 0.0, "and against one that purges first, nothing: the Barrier is gone before the blow")
	Effects.grant_buff(m, "ward", 1, "test", sk.round)
	assert_true(pol.barrier_score(sk, ms) > 0.0, "behind a Ward the purge is turned away and the Barrier is worth its blow again")


func test_the_bot_prices_what_a_purge_takes_and_a_brace_it_thins() -> void:
	# A foe's Purge had no price (19 November: the Waste's needles carry one ahead of the blow), so
	# no read saw the stack it took. A purge is a threat by what its machine carries, a brace a
	# purging blow strips is worth less, and a stack gained under a purge is worth what is left.
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1)
	var m := _mech("A", Die.of([Face.buff("ricochet"), Face.attack(10, L)]), 0, 100)
	sk.add_mech(m)
	var needle := _ghoul(500, 6)
	sk.add_foes([needle])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	needle.target = ms
	var plain := Policy._threat_now(needle, sk)
	var purging: Dictionary = needle.action.duplicate(true)
	purging["before"] = Foe.also_from([{"effect": "dispel", "value": 1}], "Needles")
	var plain_action: Dictionary = needle.action
	needle.action = purging
	assert_eq(Policy._threat_now(needle, sk), plain, "a purge on a machine that carries nothing costs nothing more than the blow")
	Effects.grant_buff(m, "ricochet", 3, "test", sk.round)
	assert_eq(Policy.purge_cost(ms, 1), Policy.RICOCHET_WORTH, "a Purge 1 takes one stack of Ricochet, at what the bot pays to gain one")
	assert_eq(Policy.purge_cost(ms, 5), 3.0 * Policy.RICOCHET_WORTH, "and never more stacks than the machine carries")
	assert_true(Policy._threat_now(needle, sk) > plain, "so the foe whose blow purges is the greater threat to a machine with stacks to lose")
	assert_eq(Policy.purges_coming(sk, ms), 1, "the bot counts the purges aimed at a machine this round")
	# A stack gained under the purge: three held and one gained, one purged, is one more than
	# without it; with every stack going, a stack more is still gone.
	var swoop := Face.buff("ricochet")
	assert_eq(pol.buff_score(sk, ms, swoop), Policy.RICOCHET_WORTH, "a stack gained still stands after the purge takes one of four")
	Effects.remove(m, "ricochet")
	assert_eq(pol.buff_score(sk, ms, swoop), 0.0, "and one gained alone is the one the purge takes")
	# A brace: two stacks against a blow of six on a bare hull keep two points off it; a purge
	# ahead of the blow takes one of the two first.
	needle.action = plain_action
	var whole := pol.brace_score(sk, ms, 2)
	needle.action = purging
	var thinned := pol.brace_score(sk, ms, 2)
	assert_true(whole > 0.0, "a brace keeps hull against a plain blow")
	assert_eq(thinned, whole / 2.0, "and half of it against a blow that purges first, a stack of the two gone before it lands")
	Effects.grant_buff(m, "ward", 1, "test", sk.round)
	assert_eq(Policy.purges_coming(sk, ms), 0, "behind a Ward no purge is coming")
	assert_eq(Policy._threat_now(needle, sk), plain, "and the purge costs nothing")


func test_the_bot_reads_a_foes_barrier_ward_priming_and_regrowth() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1, 3)
	var gun := Face.attack(10, L)
	var torch := Face.attack(10, L, [K.ABLATE])
	torch.ablate = 3
	sk.add_mech(_mech("A", Die.single(gun), 40, 200))
	sk.add_mech(_mech("B", Die.single(torch), 40, 200))
	var caster := Foe.make("caster", 500, 1)
	var g1 := _ghoul(500, 10)
	var g2 := _ghoul(500, 10)
	sk.add_foes([caster, g1, g2])
	sk.begin()
	sk.start_round()
	var moves := {"barrier": ["defend", 0], "ward_all": ["buff", 0], "prime": ["buff", 2], "regenerate": ["defend", 4]}
	var worth := {}
	for effect in moves:
		caster.action = {"id": effect, "name": effect, "kind": moves[effect][0], "effect": effect, "weight": 1, "text": ""}
		if int(moves[effect][1]) > 0:
			caster.action["value"] = int(moves[effect][1])
		worth[effect] = Policy._threat_now(caster, sk)
	assert_eq(worth["barrier"], 10.0, "a Barrier: the biggest weapon blow a machine still to act shows on it")
	assert_eq(worth["ward_all"], 0.0, "a Ward: nothing")
	assert_eq(worth["prime"], 8.0, "a priming: 2 a stack, two stacks on each of two others")
	assert_eq(worth["regenerate"], 10.0, "a regrowth: its four stacks, a point each and one fewer an action, 4, 3, 2 and 1")
	var plain := Policy._threat_now(g1, sk)
	Effects.stack(g1, Effects.STATUS["primed"], Effects.SKIRMISH, "foe:caster", 3, Effects.DECAY_NONE)
	assert_eq(Policy._threat_now(g1, sk), plain + 6.0, "a primed foe threatens its blow and 2 a stack")
	var a: Skirmish.MechState = sk.mechs[0]
	var b: Skirmish.MechState = sk.mechs[1]
	Effects.stack(g1, Effects.STATUS["barrier"], Effects.SKIRMISH, "foe:caster", 1, Effects.DECAY_TURN_ALL)
	assert_eq(pol.expected_damage(sk, a, gun, g1), 0.0, "a Barrier eats a weapon's first blow")
	var twice := Face.attack(10, L)
	twice.strikes = 2
	assert_eq(pol.expected_damage(sk, a, twice, g1), 10.0, "and the second lands")
	var bare := pol.attack_score(sk, b, torch, g2)
	var bare_gun := pol.attack_score(sk, a, gun, g2)
	Effects.stack(g2, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:caster", 1, Effects.DECAY_TURN_ALL)
	assert_true(pol.attack_score(sk, b, torch, g2) < bare, "a Ward leaves the Ablate worth nothing")
	assert_eq(pol.attack_score(sk, a, gun, g2), bare_gun, "and a plain gun as it was")


## The bot's worth of the player's Purge (the ladder's brief, C; 28 October; placeholders), by
## what the foe carries: Undying its maximum HP whatever the blow does, a Barrier the
## biggest weapon blow an ally still to act shows on it (nothing when its own weapon pops it),
## Armoured its stacks for each allied blow to come, Empowered its value, Primed 2 a stack,
## Regenerating what the stacks it takes would have regrown, a Ward nothing, a bare foe nothing; the attack
## score carries it.
func test_the_bot_prices_a_purge_by_what_the_foe_carries() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1, 3)
	var null_field := Face.attack(0, I, [K.DISPEL])
	null_field.dispel = 9
	var gun := Face.attack(10, L, [K.DISPEL])
	gun.dispel = 9
	var null1 := Face.attack(0, I, [K.DISPEL])   # Purge 1
	sk.add_mech(_mech("A", Die.single(null_field), 40, 200))
	sk.add_mech(_mech("B", Die.single(Face.attack(12, L)), 40, 200))
	var g := _ghoul(100, 10)
	sk.add_foes([g])
	sk.begin()
	sk.start_round()
	var a: Skirmish.MechState = sk.mechs[0]
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 0.0, "a bare foe: nothing")
	Effects.stack(g, Effects.STATUS["risen"], Effects.SKIRMISH, "foe:revenant", 1, Effects.DECAY_NONE)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 0.0), 100.0, "Undying: its maximum HP, whatever the blow")
	Effects.remove(g, "risen")
	Effects.stack(g, Effects.STATUS["barrier"], Effects.SKIRMISH, "foe:caster", 1, Effects.DECAY_TURN_ALL)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 12.0, "a Barrier: the biggest weapon blow an ally still to act shows on it")
	assert_eq(pol.purge_worth(sk, a, gun, g, 1.0), 0.0, "nothing when its own weapon's blow pops it")
	Effects.remove(g, "barrier")
	Effects.stack(g, Effects.STATUS["braced"], Effects.SKIRMISH, "foe:revenant", 2, Effects.DECAY_ROUND)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 2.0, "Armoured: its stacks for the one allied blow to come")
	assert_eq(pol.purge_worth(sk, a, null1, g, 1.0), 1.0, "a Purge 1 takes one of the two (2 November)")
	Effects.remove(g, "braced")
	Effects.stack(g, Effects.STATUS["overcharged"], Effects.SKIRMISH, "foe:caster", 3, Effects.DECAY_HALF)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 3.0, "Empowered: its value")
	Effects.remove(g, "overcharged")
	Effects.stack(g, Effects.STATUS["primed"], Effects.SKIRMISH, "foe:caster", 2, Effects.DECAY_NONE)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 4.0, "Primed: 2 a stack")
	assert_eq(pol.purge_worth(sk, a, null_field, g, 0.5), 2.0, "at the odds the foe outlives the blow")
	Effects.remove(g, "primed")
	Effects.stack(g, Effects.STATUS["regenerating"], Effects.SKIRMISH, "foe:caster", 4, Effects.DECAY_TICK)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 10.0, "Regenerating: what the stacks the Purge takes would have regrown, 4, 3, 2 and 1")
	Effects.remove(g, "regenerating")
	Effects.stack(g, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:caster", 1, Effects.DECAY_TURN_ALL)
	assert_eq(pol.purge_worth(sk, a, null_field, g, 1.0), 0.0, "a Ward: nothing, since it turns the Purge away")
	Effects.remove(g, "ward")
	Effects.stack(g, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 2, Effects.DECAY_NONE)
	assert_true(pol.purge_worth(sk, a, null1, g, 1.0) > 0.0, "Numbed: a stack stripped is a step toward a stun")
	var bare := pol.attack_score(sk, a, null_field, g)
	Effects.stack(g, Effects.STATUS["primed"], Effects.SKIRMISH, "foe:caster", 5, Effects.DECAY_NONE)
	assert_eq(pol.attack_score(sk, a, null_field, g), bare + 10.0, "the attack score carries it")


## A printed cooldown costs its entry the rounds it sits out after this one (21 October; the count
## since 12 November), the share of the die's rolls it would have shown; Rapid's own switch-off,
## ending with the round, costs nothing.
func test_greedy_prices_a_printed_cooldown_by_the_rounds_it_stays_dark() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1)
	var plain := Face.attack(30, L)
	var slow := Face.attack(30, L)
	slow.cooldown = 2
	var zap := Face.attack(30, L, [K.RAPID])
	var once := Face.attack(30, L)
	once.cooldown = 1
	sk.add_mech(_mech("A", Die.of([plain, slow, Face.attack(10, L), Face.attack(10, L)]), 40, 100))
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var base := pol.attack_score(sk, ms, plain, sk.front[0])
	assert_true(absf(pol.attack_score(sk, ms, slow, sk.front[0]) - base * 0.5) < 0.01, "two rounds sat out after this one on a four-entry die: half its worth")
	assert_true(absf(Policy.cooldown_cost(ms, once, base) - base * 0.25) < 0.01, "a cooldown of one sits out the next round: a quarter")
	assert_eq(Policy.cooldown_cost(ms, zap, base), 0.0, "Rapid's own switch-off ends with the round: nothing")


## A stepping die's reroll is worth the entry it steps to, known in advance (the Cassowary's
## dial, 21 October), so the greedy bot turns it only toward a better chamber.
func test_greedy_turns_a_stepping_die_toward_a_better_chamber() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1)
	var u := _mech("A", Die.of([Face.attack(10, L), Face.attack(40, L), Face.attack(5, L), Face.attack(5, L)]), 40, 100)
	u.grant_passive({"id": "test_step", "name": "Step", "description": "", "effects": [{"trigger": "static", "effect": "step_die", "value": 1}]})
	sk.add_mech(u)
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_eq(pol.reroll_worth(sk, ms), pol.face_value(sk, ms, ms.die.faces[1]), "the next chamber's worth, not the die's mean")
	pol._greedy_rerolls(sk)
	assert_eq(ms.face_index, 1, "the ten turns to the forty, and the forty holds against a five")
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND - 1, "one reroll spent")


## A plain Rapid entry (4 November): spent, its machine acts again, so the bot values it at its
## blow plus the die's own average blow, where it had valued the blow alone.
func test_greedy_values_a_rapid_entry_by_its_action_again() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var quick := Face.attack(5, L, [K.RAPID])
	var plain := Face.attack(5, L)
	var sk := Skirmish.new(1)
	sk.add_mech(_mech("A", Die.of([quick, plain, Face.attack(5, L)]), 40, 100))
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var foe: Foe = sk.front[0]
	var extra := pol.attack_score(sk, ms, quick, foe) - pol.attack_score(sk, ms, plain, foe)
	assert_true(absf(extra - Policy.ROLL_AGAIN_WEIGHT * 5.0) < 0.001, "the action again: the die's average blow, 5")


## The same for a Rapid shield (the Laminar Deflector's kind), spent on its own machine.
func test_greedy_values_a_rapid_shield_by_its_action_again() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var quick := Face.shield(6)
	quick.keywords = [K.RAPID]
	var plain := Face.shield(6)
	var sk := Skirmish.new(1)
	sk.add_mech(_mech("A", Die.of([quick, Face.attack(4, L), Face.attack(4, L)]), 0, 100))
	sk.add_foes([_ghoul(500, 6)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var extra := pol.machine_spend_score(sk, ms, ms, quick) - pol.machine_spend_score(sk, ms, ms, plain)
	assert_true(absf(extra - Policy.ROLL_AGAIN_WEIGHT * 8.0 / 3.0) < 0.001, "the action again: two fours over three entries")


## A stepping die's Rapid rolls at random, as any die's does (the Cassowary's, Ryan, 18 December:
## "rapid or instant does a fully random roll"), so its spend's score adds the action again as any
## Rapid entry's does.
func test_a_stepping_die_values_a_rapid_entry_by_its_action_again() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var quick := Face.attack(5, L, [K.RAPID])
	var plain := Face.attack(5, L)
	var sk := Skirmish.new(1)
	var u := _mech("A", Die.of([quick, plain, Face.attack(5, L)]), 40, 100)
	u.grant_passive({"id": "test_step", "name": "Step", "description": "", "effects": [{"trigger": "static", "effect": "step_die", "value": 1}]})
	sk.add_mech(u)
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var foe: Foe = sk.front[0]
	var extra := pol.attack_score(sk, ms, quick, foe) - pol.attack_score(sk, ms, plain, foe)
	assert_true(absf(extra - Policy.ROLL_AGAIN_WEIGHT * 5.0) < 0.001, "the action again: the die's average blow, 5")


## A stepping die's cycle (3 November): the greedy bot weighs where the dial rests for the next
## round, so it holds a chamber when the one after it opens the next round better than now.
func test_greedy_holds_a_stepping_die_to_open_the_next_round_on_its_better_chamber() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := _stepper([20, 21, 2, 2])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	pol._greedy_rerolls(sk)
	assert_eq(ms.face_index, 0, "the twenty holds: a step would spend the twenty-one now and open on a two")
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND, "no reroll spent")


## The cycle reaches past the next chamber: two steps through a weak one to the big gun.
func test_greedy_steps_a_stepping_die_through_a_weak_chamber_to_a_big_one() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := _stepper([10, 5, 40, 5])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_eq(int(pol.cycle_plan(sk, ms, 3)["steps"]), 2, "two steps to the forty")
	pol._greedy_rerolls(sk)
	assert_eq(ms.face_index, 2, "the ten steps past the five to the forty")
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND - 2, "two rerolls spent")


## A chamber that acts again rolls a stepping die at random (a Rapid or an Instant entry, Ryan, 18
## December: "rapid or instant does a fully random roll"), so the cycle reads it as a roll, the die's
## mean in the place of the chamber after it, its landing no step's.
func test_the_cycle_reads_a_chamber_that_acts_again_as_a_roll() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var flash := Face.buff("ward", 1, 1)
	flash.keywords = [K.INSTANT]
	var sk := Skirmish.new(1)
	var u := _mech("A", Die.of([Face.attack(10, L, [K.RAPID]), Face.attack(2, L), flash, Face.attack(30, L)]), 40, 100)
	u.grant_passive({"id": "test_step", "name": "Step", "description": "", "effects": [{"trigger": "static", "effect": "step_die", "value": 1}]})
	sk.add_mech(u)
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 1
	assert_eq(pol.cycle_read(sk, ms)["rolls"], [true, false, true, false], "the Rapid and the Instant chambers roll; the rest step")


## The rerolls a piece's use gives the team at its Resolve (the Cassowary's Quickdraw I on its
## Negentropy Spinner, Ryan, 18 December: "Negentropy Spinner Gains: Resolve: Gain 1 reroll") are each
## a team reroll more, as a buff's own are.
func test_a_piece_whose_use_gains_a_reroll_is_worth_a_reroll_more() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var spinner := Face.from_dict({"kind": "buff", "targets": "self", "keywords": ["cleanse"]})
	spinner.component = "test_spinner"
	var sk := Skirmish.new(1)
	var u := _mech("A", Die.of([spinner, Face.attack(4, L), Face.attack(4, L)]), 40, 100)
	sk.add_mech(u)
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var bare := pol.machine_spend_score(sk, ms, ms, spinner)
	u.grant_passive({"id": "test_draw", "name": "Draw", "description": "", "effects": [
		{"trigger": "on_use", "effect": "gain_rerolls", "value": 1, "entry": "test_spinner"}]})
	var drawn := pol.machine_spend_score(sk, ms, ms, spinner)
	assert_true(absf(drawn - bare - Policy.REROLL_SHARE * Policy._team_raw_attack_mean(sk)) < 0.001, "a team reroll more (%f over %f)" % [drawn, bare])


func _stepper(powers: Array) -> Skirmish:
	var sk := Skirmish.new(1)
	var faces: Array = []
	for p in powers:
		faces.append(Face.attack(int(p), L))
	var u := _mech("A", Die.of(faces), 40, 100)
	u.grant_passive({"id": "test_step", "name": "Step", "description": "", "effects": [{"trigger": "static", "effect": "step_die", "value": 1}]})
	sk.add_mech(u)
	sk.add_foes([_ghoul(500, 1)])
	sk.begin()
	sk.start_round()
	return sk


## The seal (the Polar Bear's Lockdown, valued 21 October): a buff a machine with a seal spends
## on itself (its trigger since 11 November) is worth the armour it stands behind this round's
## blows, less its heat, on top of what the buff grants.
func test_greedy_values_the_seal_by_the_blows_its_armour_turns() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1)
	var buff := Face.buff("overcharged", 1)
	var u := _mech("A", Die.of([buff, Face.attack(10, L)]), 0, 200)
	u.grant_passive({"id": "test_seal", "name": "Seal", "description": "", "effects": [{"trigger": "static", "effect": "seal_form"}]})
	sk.add_mech(u)
	sk.add_foes([_ghoul(500, 30), _ghoul(500, 30)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(pol.seal_score(sk, ms) > 0.0, "twenty armour against two blows of thirty is worth the forty it keeps off")
	var on_self := pol.machine_spend_score(sk, ms, ms, buff)
	assert_true(absf(on_self - (pol.buff_score(sk, ms, buff) + pol.seal_score(sk, ms))) < 0.001, "spent on itself, the buff is worth what it grants and the seal besides")
	Effects.stack(u, Effects.STATUS["sealed"], Effects.SKIRMISH, "seal", 1, Effects.DECAY_NONE)
	assert_eq(pol.seal_score(sk, ms), 0.0, "and nothing once sealed")


## A Swap's second target (the Dingo's Combat Translocator, a first reading of 21 October): the
## bot brings a back-rank foe forward, where Direct fire reaches it, rather than sending one back.
func test_greedy_swaps_a_back_foe_forward() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1, 3)
	sk.add_mech(_mech("A", Die.single(_swapper(Face.attack(0, Face.Reach.INDIRECT))), 40, 100))
	var front := _ghoul(100, 10)
	var caster := _archer(100, 30)
	sk.add_foes([front, caster])
	sk.begin()
	sk.start_round()
	var opts := pol.options_for(sk, 0)
	assert_true(opts.all(func(o: Dictionary) -> bool: return o.has("second")), "every option carries its second target")
	assert_true(Policy.swap_score(sk, caster, Vector2i(0, caster.column)) > 0.0, "the caster pulled forward is worth something")
	assert_true(Policy.swap_score(sk, front, Vector2i(1, front.column + 1)) < 0.0, "a front foe sent back is a loss")
	pol.play_round(sk)
	assert_eq(caster.rank, 0, "the bot pulls the caster into the front")


## A Swap that bunches (the Dingo's Translocator, 22 October): a foe moved beside another in the
## row an ally's Spread will hit is worth what that Spread then deals past its target; read in a
## what-if, the foes put back; nothing sent off alone, and nothing once the ally has acted.
func test_greedy_swaps_to_bunch_foes_under_an_allys_spread() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1, 4)
	sk.add_mech(_mech("Dingo", Die.single(_swapper(Face.attack(0, I))), 40, 100))
	sk.add_mech(_mech("Sprayer", Die.single(Face.attack(10, L, [K.CLEAVE])), 40, 100))
	var a := _ghoul(100, 10)
	var b := _ghoul(100, 10)
	sk.add_foes([a, b])
	sk.begin()
	sk.start_round()
	sk.front[b.column] = null
	sk._place(b, 0, 3)
	sk._place(a, 0, 0)
	var dingo: Skirmish.MechState = sk.mechs[0]
	assert_true(pol.bunching_score(sk, dingo, b, Vector2i(0, 1)) > 0.0, "b moved beside a: the Spread reaches both")
	assert_eq([b.rank, b.column, sk.front[3] == b, sk.front[1] == null], [0, 3, true, true], "read in a what-if, the foes put back")
	assert_eq(pol.bunching_score(sk, dingo, b, Vector2i(1, 3)), 0.0, "sent back alone it bunches nothing")
	var best: Dictionary = {}
	for o in pol.options_for(sk, 0):
		if best.is_empty() or float(o["score"]) > float(best["score"]):
			best = o
	assert_true(sk.assign(0, best["target"], best["second"]), "the bot's best swap is spent")
	assert_true(a.rank == 0 and b.rank == 0 and absi(a.column - b.column) == 1, "and leaves the two side by side under the Spread")
	sk.end_round()
	sk.start_round()
	sk.front[b.column] = null
	sk._place(b, 0, 3)
	assert_true(sk.assign(1, a), "the Sprayer spends first")
	assert_eq(pol.bunching_score(sk, sk.mechs[0], b, Vector2i(0, 1)), 0.0, "and a swap after it bunches for nobody")


## The boss mechanics for the bot (15 October; valued 22 October): a running Countdown's blow is
## worth ending with a kill, at its discount for each round its count still runs, and at 0 a
## Suppress or a Disrupt holds it a round, worth the delay; a part whose fall opens its core is worth a share of
## the core, and nothing once the core is open or while another part keeps it guarded; a last
## act costs its blow on the machines it lands on, so the kill that sets it off is worth less.
func test_greedy_reads_a_countdown_a_core_and_a_last_act() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var sk := Skirmish.new(1, 3)
	sk.add_mech(_mech("A", Die.single(Face.attack(10, I)), 40, 100))
	var tyrant := Foe.make("tyrant_t", 100, 40)
	var storm := {"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": [], "countdown": 2, "text": ""}
	var brace := {"id": "brace", "name": "Brace", "kind": "defend", "effect": "brace", "value": 1, "weight": 1, "text": ""}
	tyrant.actions = [storm, brace]
	var plain := _ghoul(100, 10)
	sk.add_foes([tyrant, plain])
	sk.begin()
	sk.start_round()
	assert_true(tyrant.counting() and tyrant.charge == 2, "its count begins at 2")
	assert_eq(str(tyrant.action.get("id", "")), "brace", "and it braces meanwhile, the Storm no roll's")
	var counted := Policy.countdown_threat(tyrant, sk)
	assert_true(is_equal_approx(counted, 40.0 * 0.75 * 0.75), "its Storm at the discount of two rounds: %s" % counted)
	assert_eq(Policy.countdown_threat(plain, sk), 0.0, "a foe with no count running")
	var kill := Face.attack(200, I)
	var gun := Face.attack(200, I)
	var with_count := pol.attack_score(sk, sk.mechs[0], kill, tyrant)
	tyrant.pending = {}
	tyrant.charge = 0
	assert_true(with_count > pol.attack_score(sk, sk.mechs[0], gun, tyrant), "and a kill ends it, worth more than the same kill on a foe with no count")
	# At 0 its Storm is the round's move, which a Suppress or a Disrupt holds a round, never cancels.
	tyrant.pending = storm
	tyrant.action = storm
	tyrant.target = sk.mechs[0]
	tyrant.last_special = ""
	assert_eq(Policy.countdown_threat(tyrant, sk), 0.0, "at 0 the Storm is the round's own threat, no count's")
	var now := Policy._threat_now(tyrant, sk)
	assert_true(now > 0.0, "and a threat now: %s" % now)
	assert_true(is_equal_approx(Policy.suppress_worth(sk, tyrant), now * (1.0 - Policy.COUNTDOWN_DISCOUNT)), "a Suppress holds it a round, worth the delay")
	assert_true(is_equal_approx(Policy.disrupt_score(sk, tyrant), now * (1.0 - Policy.COUNTDOWN_DISCOUNT) * Policy.HULL_WEIGHT), "and so does a Disrupt, into its brace")
	tyrant.pending = {}
	tyrant.action = brace
	# A climb on the ground (29 November): its dive the next turn, at a round's discount, what a
	# kill, a stun or a Disrupt there stops.
	var roc := Foe.make("roc_t", 100, 20)
	roc.actions = [{"id": "stoop", "name": "Stoop", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": [], "aloft": true, "text": ""}]
	roc.action = roc.actions[0]
	assert_true(roc.climbing() and not roc.attacks(), "on the ground it climbs, landing nothing this turn")
	assert_true(is_equal_approx(Policy.climb_threat(roc, null), 20.0 * Policy.COUNTDOWN_DISCOUNT), "its dive at a round's discount: %s" % Policy.climb_threat(roc, null))
	assert_true(is_equal_approx(Policy.suppress_worth(null, roc), 20.0 * Policy.COUNTDOWN_DISCOUNT), "and a stun there is worth it: %s" % Policy.suppress_worth(null, roc))
	Effects.stack(roc, Effects.STATUS["aloft"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_eq(Policy.climb_threat(roc, null), 0.0, "up, its dive is this round's own threat")
	# The core: guarded while all its parts stand, any one's fall opens it.
	var s2 := Skirmish.new(1, 3)
	s2.add_mech(_mech("A", Die.single(Face.attack(10, I)), 40, 100))
	var core := Foe.make("hilt", 200, 10)
	core.content_id = "hilt"
	core.part_ids = ["eye", "eye"]
	core.guard = "all"
	var e1 := Foe.make("eye", 20, 5)
	e1.content_id = "eye"
	var e2 := Foe.make("eye", 20, 5)
	e2.content_id = "eye"
	s2.add_foes([core, e1, e2])
	s2.begin()
	s2.start_round()
	assert_true(Effects.has(core, "guarded"), "the core guarded while both stand")
	assert_true(Policy.core_opening(s2, e1) > 0.0, "either part's fall opens it")
	assert_eq(Policy.core_opening(s2, core), 0.0, "the core opens nothing")
	core.guard = "any"
	assert_eq(Policy.core_opening(s2, e1), 0.0, "under any, the other part keeps it guarded")
	e2.hp = 0
	assert_true(Policy.core_opening(s2, e1) > 0.0, "and the last part standing opens it")
	# The last act.
	var s3 := Skirmish.new(1, 3)
	s3.add_mech(_mech("A", Die.single(Face.attack(40, I)), 0, 100))
	var beast := Foe.make("gargantuan_king", 30, 20)
	beast.on_death = {"blow": Foe.death_blow_from({"name": "Meteor", "factor": 1.0, "keywords": ["all"]})}
	var calm := Foe.make("gargantuan_king", 30, 20)
	s3.add_foes([beast, calm])
	s3.begin()
	s3.start_round()
	assert_true(is_equal_approx(_last_act_cost(s3, beast), 20.0 * Policy.HULL_WEIGHT), "its Meteor's twenty on the bare machine")
	assert_eq(_last_act_cost(s3, calm), 0.0, "a foe without one costs nothing")
	# What argues against the kill is what a wait could save (18 November): the blow is paid
	# whenever the foe falls, so only the share a raised shield would take holds the bot back.
	assert_eq(Policy.last_act_deterrent(s3, beast), 0.0, "a machine with no shield to raise saves nothing by waiting")
	s3.mechs[0].unit.shield_max = 12
	assert_true(is_equal_approx(Policy.last_act_deterrent(s3, beast), 12.0 * (Policy.HULL_WEIGHT - Policy.SHIELD_LOSS_WEIGHT)), "a shield of 12 down: a reboot first would put twelve of the twenty on the shield")
	s3.mechs[0].unit.shield = 12
	assert_eq(Policy.last_act_deterrent(s3, beast), 0.0, "and with it whole the kill waits on nothing")
	assert_true(is_equal_approx(_last_act_cost(s3, beast), 12.0 * Policy.SHIELD_LOSS_WEIGHT + 8.0 * Policy.HULL_WEIGHT), "the blow's whole price stands beside it")
	s3.mechs[0].unit.shield = 0
	s3.mechs[0].unit.shield_max = 0
	# A fall's steps (16 November), each at the price the same effect has from a move.
	var howler := Foe.make("gargantuan_king", 30, 20)
	howler.on_death = {"act": Foe.fall_act_from({"name": "Last Howl", "effect": "rally", "value": 2})}
	var root := Foe.make("gargantuan_king", 30, 20)
	root.on_death = {"act": Foe.fall_act_from({"name": "Last Scream", "effect": "brittle", "value": 2})}
	var loud := Foe.make("gargantuan_king", 30, 20)
	loud.on_death = {"act": Foe.fall_act_from({"name": "Loud Scream", "effect": "brittle_all", "value": 2})}
	var s4 := Skirmish.new(1, 3)
	s4.add_mech(_mech("A", Die.single(Face.attack(40, I)), 0, 100))
	s4.add_foes([howler, root, loud, Foe.make("gargantuan_king", 30, 20)])
	s4.begin()
	s4.start_round()
	assert_true(is_equal_approx(_last_act_cost(s4, howler), 2.0 * 2.0 * Policy.HULL_WEIGHT), "a fall that rallies costs its number on each foe still standing")
	assert_eq(_last_act_cost(s4, root), 0.0, "a scream at its killer, with no killer, costs nothing")
	assert_true(is_equal_approx(_last_act_cost(s4, root, s4.mechs[0]), 3.0 * Policy.HULL_WEIGHT), "with one, its Brittle 2 and the 1 it halves to, a point a blow")
	assert_true(is_equal_approx(_last_act_cost(s4, loud), 3.0 * Policy.HULL_WEIGHT), "a scream at every machine costs that on each, whoever kills it")
	# A curse lands on the machine that makes the kill: the one weighing the spend pays for it.
	var gazer := Foe.make("gargantuan_king", 30, 20)
	gazer.on_death = {"act": Foe.fall_act_from({"name": "Last Gaze", "effect": "jam"})}
	assert_eq(_last_act_cost(s4, gazer), 0.0, "a curse with no killer costs nothing: a tick's kill dodges it")
	assert_true(is_equal_approx(_last_act_cost(s4, gazer, s4.mechs[0]), 40.0), "and with one, the entry it would lose")
	# The one fall that pays (17 November): a foe whose fall takes back the readiness it gave is
	# worth the second kill it spares, the whole HP of each foe it readied.
	var binder := Foe.make("binder", 30, 20)
	binder.content_id = "binder"
	binder.on_death = {"act": Foe.fall_act_from({"name": "Unbound", "effect": "unready_all"})}
	assert_eq(_last_act_cost(s4, binder), 0.0, "nothing readied: its fall is worth nothing either way")
	Effects.stack(howler, Effects.STATUS["risen"], Effects.SKIRMISH, "foe:binder", 1, Effects.DECAY_NONE)
	Effects.stack(root, Effects.STATUS["risen"], Effects.SKIRMISH, "foe:other", 1, Effects.DECAY_NONE)
	assert_true(is_equal_approx(_last_act_cost(s4, binder), -30.0), "one foe it readied stands: its fall pays that foe's HP, and no other's")
	Effects.remove(howler, "risen")
	Effects.remove(root, "risen")
	beast.on_death = {"blow": Foe.death_blow_from({"name": "Meteor", "factor": 1.0, "keywords": ["all"], "also": [{"effect": "brittle_all", "value": 2}]})}
	assert_true(is_equal_approx(_last_act_cost(s3, beast), 20.0 * Policy.HULL_WEIGHT + 3.0 * Policy.HULL_WEIGHT * float(s3.live_mechs().size())), "and a blow's steps add to its blow")
	beast.on_death = {"blow": Foe.death_blow_from({"name": "Meteor", "factor": 1.0, "keywords": ["all"]})}
	beast.target = s3.mechs[0]
	calm.target = s3.mechs[0]
	var f40 := Face.attack(40, I)
	assert_true(is_equal_approx(pol.attack_score(s3, s3.mechs[0], f40, beast), pol.attack_score(s3, s3.mechs[0], f40, calm)), "with no shield to raise, the kill that sets off a Meteor is worth what any kill is: the blow is paid whenever it falls")
	s3.mechs[0].unit.shield_max = 12
	assert_true(pol.attack_score(s3, s3.mechs[0], f40, beast) < pol.attack_score(s3, s3.mechs[0], f40, calm), "with a shield down that a reboot would raise, it is worth less this round")
	s3.mechs[0].unit.shield = 12
	assert_true(is_equal_approx(pol.attack_score(s3, s3.mechs[0], f40, beast), pol.attack_score(s3, s3.mechs[0], f40, calm)), "and with the shield whole it is worth the same again")


## The Lammergeier's Mines for the bot (9 November), on a synthetic passive: a spend that leaves a
## Mine is worth more where neighbours stand to take its blast, a kill of a mined foe is worth its
## blast at once, the drone is worth the Mine it sets off now, and the gather the bigger blast round
## its target.
func test_greedy_weighs_a_mine_its_blast_on_a_kill_the_detonation_and_the_gather() -> void:
	var bay := {"id": "bay", "name": "Bay", "description": "", "effects": [{"trigger": "static", "effect": "mine_on_spend", "value": 2}]}
	var sk := Skirmish.new(3, 3)
	var gun := Face.attack(1, Face.Reach.INDIRECT)
	var m := _mech("Bomber", Die.single(gun), 40, 100)
	m.grant_passive(bay)
	sk.add_mech(m)
	var plain := _mech("Plain", Die.single(gun), 40, 100)
	sk.add_mech(plain)
	var a := _ghoul(100, 0)
	var b := _ghoul(100, 0)
	var c := _ghoul(100, 0)
	sk.add_foes([a, b, c])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var bomber: Skirmish.MechState = sk.mechs[0]
	var other: Skirmish.MechState = sk.mechs[1]
	assert_true(pol.mine_worth(sk, bomber, gun, b, 0.0) > pol.mine_worth(sk, bomber, gun, a, 0.0), "the middle foe has two neighbours to its blast, the end one one")
	assert_eq(pol.mine_worth(sk, other, gun, b, 0.0), 0.0, "a machine that leaves none: nothing")
	sk._add_mine(b, 10, {})
	assert_true(pol.mine_worth(sk, other, gun, b, 1.0) > 15.0, "a sure kill of a mined foe blows its 10 on both neighbours")
	var drone := Face.attack(1, Face.Reach.INDIRECT)
	drone.detonates = true
	assert_true(pol.mine_worth(sk, bomber, drone, b, 0.0) > pol.mine_worth(sk, bomber, gun, b, 0.0), "the drone sets the Mine off now")
	var gather := Face.attack(0, Face.Reach.INDIRECT, [Face.Keyword.EXPOSE])
	gather.gathers_mines = true
	sk._add_mine(a, 6, {})
	assert_true(pol.mine_worth(sk, bomber, gather, b, 0.0) > 0.0, "gathering the end foe's Mine onto the middle foe adds a neighbour to its blast")
	assert_true(pol.mine_worth(sk, bomber, gather, c, 0.0) < pol.mine_worth(sk, bomber, gather, b, 0.0), "onto the other end, less")


## A move's steps (17 November): the bot's read of a foe's threat counts what the move it
## shows does beside its blow, and what a special of its own costs, each by the one table a
## fall's steps use (Policy.effect_cost). Synthetic foes; the lone machine's die is one 40.
func test_a_foes_threat_counts_every_step_of_its_move() -> void:
	var sk := Skirmish.new(1, 3)
	sk.add_mech(_mech("A", Die.single(Face.attack(40, I)), 0, 100))
	var thief := Foe.make("mugger", 30, 20)
	var plain := Foe.make("mugger", 30, 20)
	var ally := Foe.make("mugger", 30, 20)
	sk.add_foes([thief, plain, ally])
	sk.begin()
	sk.start_round()
	var me: Skirmish.MechState = sk.mechs[0]
	var blow := Foe.basic_action()
	for f in [thief, plain, ally]:
		f.action = blow
		f.target = me
	var base := Policy._threat_now(plain, sk)
	assert_true(is_equal_approx(base, 20.0), "a plain blow threatens its number: %s" % base)
	# A blow and then a stolen reroll, one move (the Thief's Mug).
	var mug := blow.duplicate()
	mug["also"] = [{"effect": "drain_rerolls", "value": 1}]
	thief.action = mug
	var reroll := Policy.REROLL_SHARE * 40.0 / Policy.HULL_WEIGHT
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base + reroll), "a blow that steals a reroll threatens both: %s" % Policy._threat_now(thief, sk))
	var pol := Policy.make(Policy.GREEDY)
	var f40 := Face.attack(40, I)
	assert_true(pol.attack_score(sk, me, f40, thief) > pol.attack_score(sk, me, f40, plain), "so the kill that stops it is worth more than the same kill beside it")
	assert_true(is_equal_approx(Policy.suppress_worth(sk, thief), base + reroll), "and a stun stops the whole move, its step with it")
	Effects.stack(thief, Effects.STATUS["suppressed"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_eq(Policy._threat_now(thief, sk), 0.0, "a foe held this round threatens nothing, by blow or by step")
	Effects.remove(thief, "suppressed")
	# A bite that feeds its foe: the points it regrows are points of ours undone.
	var devour := blow.duplicate()
	devour["also"] = [{"effect": "recover", "value": 3}]
	thief.action = devour
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base), "whole, it regrows nothing")
	thief.hp -= 5
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base + 3.0 / Policy.HULL_WEIGHT), "hurt, its three: %s" % Policy._threat_now(thief, sk))
	thief.hp = thief.hp_max
	# A bolt that fades its foe: next round's blow, the one only a Phased machine can answer.
	var bolt := blow.duplicate()
	bolt["also"] = [{"effect": "phase"}]
	thief.action = bolt
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base + 20.0 * Policy.AHEAD_SHARE), "a fade adds its next blow at a round ahead's share: %s" % Policy._threat_now(thief, sk))
	Effects.stack(me.unit, Effects.STATUS["phasing"], Effects.SKIRMISH, "buff", 1, Effects.DECAY_NONE)
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base), "nothing while a machine of ours waits for Phased itself: it will reach the foe where it goes")
	Effects.remove(me.unit, "phasing")
	Effects.grant_for_rounds(thief, Effects.STATUS["phased"], "test", sk.round + 1)
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base), "a foe Phased already fades no further, so the step is worth nothing")
	Effects.remove(thief, "phased")
	plain.hp = 0
	ally.hp = 0
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), base), "nor does the last foe standing fade")
	plain.hp = plain.hp_max
	ally.hp = ally.hp_max
	# A special of its own is priced by the same table, where it counted nothing.
	thief.action = {"id": "scream", "name": "Scream", "kind": "debuff", "effect": "drain_rerolls", "value": 1, "weight": 1, "text": ""}
	thief.target = null
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), reroll), "a scream of its own, a reroll's worth: %s" % Policy._threat_now(thief, sk))
	thief.action = {"id": "gaze", "name": "Gaze", "kind": "debuff", "effect": "jam", "weight": 1, "text": ""}
	thief.target = me
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), 40.0 / Policy.HULL_WEIGHT), "a jam, the entry its machine would lose")
	Effects.grant_buff(me.unit, "ward", 1, "test", sk.round)
	assert_eq(Policy._threat_now(thief, sk), 0.0, "and nothing where a Ward turns it")
	Effects.remove(me.unit, "ward")
	# A heal and then a cleanse of the same foe (the Cleric's Cure): the points it gives
	# back, and the team's marks on its patient.
	thief.action = {"id": "cure", "name": "Cure", "kind": "defend", "effect": "heal", "value": 4, "weight": 1, "text": "", "also": [{"effect": "cleanse"}]}
	thief.target = null
	assert_eq(Policy._threat_now(thief, sk), 0.0, "nobody hurt, nobody marked: a cure with no patient")
	ally.hp -= 10
	thief.ally_pick = sk._pick_ally(thief, [])   # its patient, drawn as the round opens would (26 November)
	assert_eq(thief.ally_pick, ally, "its patient the hurt one")
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), 4.0 / Policy.HULL_WEIGHT), "its four on the hurt one")
	Effects.stack(ally, Effects.STATUS["ablating"], Effects.SKIRMISH, "test", 2, Effects.status_decay(Effects.STATUS["ablating"]))
	assert_true(is_equal_approx(Policy._threat_now(thief, sk), (4.0 + 2.0) / Policy.HULL_WEIGHT), "and the two stacks it would lift off the same foe: %s" % Policy._threat_now(thief, sk))



## The bot and Phased's rule (Ryan, 19 November: "Phased: Cannot be targeted, damaged, or affected
## in any way by non-phased units"). Its options are the engine's, so a Phased machine's die goes on
## a Phased foe and no other machine's does. It prices what a Phased machine's own entry and its own
## heat cost it as on any machine. Phased is worth the blows of the foes that are not Phased, and
## nothing against a Phased foe's. A Lure on a Phased machine is worth the pick of a foe that can
## target it. And a foe's blow or special at every machine counts the machines that foe reaches.
func test_the_bot_plays_by_phaseds_rule() -> void:
	var sk := Skirmish.new(1, 2)
	var gun := Face.attack(10, I)
	var p := _mech("P", Die.single(gun), 40, 100)
	var n := _mech("N", Die.single(gun.duplicate_face()), 0, 100)
	sk.add_mech(p)
	sk.add_mech(n)
	var ghost := _ghoul(200, 5)
	var solid := _ghoul(200, 7)
	sk.add_foes([ghost, solid])
	sk.begin()
	sk.start_round()
	Effects.grant_for_rounds(p, Effects.STATUS["phased"], "test", sk.round)
	Effects.grant_for_rounds(ghost, Effects.STATUS["phased"], "test", sk.round)
	var pm: Skirmish.MechState = sk.mechs[0]
	var nm: Skirmish.MechState = sk.mechs[1]
	ghost.target = nm
	solid.target = nm
	var pol := Policy.make(Policy.GREEDY)
	var mine: Array = pol.options_for(sk, 0).map(func(o) -> Foe: return o["target"])
	var theirs: Array = pol.options_for(sk, 1).map(func(o) -> Foe: return o["target"])
	assert_true(mine.has(ghost) and mine.has(solid), "a Phased machine's options: every foe, the Phased one among them")
	assert_eq(theirs, [solid], "a machine that is not Phased has none on the Phased foe")
	# Its own entry's hull cost and its own heat, priced on a Phased machine as on any.
	var hot := Face.attack(10, I, [], 20)
	hot.volatile = 3
	pm.heat_max = 10
	nm.heat_max = 10
	assert_true(is_equal_approx(Policy.volatile_cost(sk, pm, hot), 3.0 * Policy.HULL_WEIGHT), "a Volatile entry's hull, on a Phased machine too")
	assert_true(pol.heat_cost(sk, pm, hot) > 0.0, "and the heat that would burn it")
	assert_eq(int(sk.forecast(pm)["burn"]), 0, "nothing burns it yet")
	pm.heat = 15
	assert_eq(int(sk.forecast(pm)["burn"]), 5 * Skirmish.overheat_scale, "the forecast the bot reads burns a Phased machine past its maximum")
	pm.heat = 0
	# What Phased is worth on the machine the foes are on: the blows of the foe that is not Phased.
	assert_true(is_equal_approx(pol.phased_score(sk, nm), 7.0 * Policy.HULL_WEIGHT), "Phased keeps off the 7 of the foe that is not Phased, and none of the Phased foe's 5 (%s)" % pol.phased_score(sk, nm))
	solid.target = pm
	assert_true(is_equal_approx(pol.phased_score(sk, nm), 0.0), "and is worth nothing against a Phased foe alone")
	solid.target = nm
	# A Lure on the Phased machine turns the Phased foe's pick, and no other's.
	assert_eq(pol.lure_score(sk, pm, [solid]), 0.0, "a foe that cannot target it has no pick to turn")
	assert_true(pol.lure_score(sk, pm, [ghost]) > 0.0, "the Phased foe's blow, turned onto its shield, is hull saved")
	# A foe's blow or special at every machine counts the machines it reaches.
	var storm := {"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all"], "text": ""}
	ghost.action = storm
	solid.action = storm
	assert_true(is_equal_approx(Policy._threat_now(solid, sk), 7.0) and is_equal_approx(Policy._threat_now(ghost, sk), 10.0), "a storm from a foe that is not Phased counts the one machine it reaches, a Phased foe's both")
	var erupt := {"effect": "scorch_all", "value": 2}
	assert_true(is_equal_approx(Policy.effect_cost(sk, ghost, erupt, null), 2.0 * Policy.effect_cost(sk, solid, erupt, null)) and Policy.effect_cost(sk, solid, erupt, null) > 0.0, "and so does a special at every machine")
	solid.on_death = {"blow": Foe.death_blow_from({"name": "Meteor", "factor": 1.0, "keywords": ["all"]})}
	var on_one := _last_act_cost(sk, solid, nm)
	assert_true(is_equal_approx(on_one, 7.0 * Policy.HULL_WEIGHT), "a last act at every machine from a foe that is not Phased: the one machine it reaches (%s)" % on_one)
	Effects.grant_for_rounds(solid, Effects.STATUS["phased"], "test", sk.round)
	assert_true(is_equal_approx(_last_act_cost(sk, solid, nm), on_one + 7.0 * Policy.SHIELD_LOSS_WEIGHT), "and Phased, the same foe's lands on the Phased machine's shield as well")
	Effects.remove(solid, "phased")
	# And it plays a round by it: the Phased machine's die on the one foe left, a Phased one.
	var s2 := Skirmish.new(1, 1)
	var p2 := _mech("P", Die.single(Face.attack(10, I)), 0, 100)
	var n2 := _mech("N", Die.single(Face.attack(10, I)), 0, 100)
	s2.add_mech(p2)
	s2.add_mech(n2)
	var lone := _ghoul(200, 0)
	s2.add_foes([lone])
	s2.begin()
	s2.start_round()
	Effects.grant_for_rounds(p2, Effects.STATUS["phased"], "test", s2.round)
	Effects.grant_for_rounds(lone, Effects.STATUS["phased"], "test", s2.round)
	Policy.make(Policy.GREEDY).play_round(s2)
	assert_eq(lone.hp, 190, "the Phased machine's gun lands on the Phased foe, and the other machine's has nowhere to go")


## The Swallowtail for the bot (21 October; the charge never primed since 22 October), synthetic:
## the bot weighs the die as it will go out, so with a charge up and an ally yet to act the
## Screens' options are Phased's, and it queues Phased on the ally the foes are on: granted as
## the round ends since 15 November, so worth the next round's blows on a machine that stands
## through this one, and nothing on one this round would wreck.
func test_greedy_weighs_the_charged_form_the_die_will_spend() -> void:
	var deck := {"id": "deck", "name": "Deck", "description": "", "effects": [{"trigger": "static", "effect": "muster", "value": 3, "cap": 2, "kill": 2}]}
	var screens := Face.shield(10)
	screens.targets = Face.Target.ALLY
	screens.reaches_all = true
	screens.charged = {"muster": 1, "status": "phased", "reaches_all": true, "not_acted": true}
	var sk := Skirmish.new(3, 2)
	var c := _mech("Carrier", Die.single(screens), 40, 100)
	c.grant_passive(deck)
	sk.add_mech(c)
	var a := _mech("A", Die.single(Face.attack(10, L)), 0, 100)
	sk.add_mech(a)
	sk.add_foes([_ghoul(300, 40), _ghoul(300, 40)])
	sk.begin()
	sk.start_round()
	Effects.stack(c, Effects.STATUS["muster"], Effects.SKIRMISH, "test", 3, Effects.DECAY_NONE)
	for f in sk.field_foes():
		f.target = sk.mechs[1]
	var pol := Policy.make(Policy.GREEDY)
	var opts := pol.options_for(sk, 0)
	assert_false(opts.is_empty(), "the Screens have options")
	assert_eq(sk.spend_face(sk.mechs[0]).buff_status, "phased", "and they are the charged form's")
	assert_true(pol.phased_score(sk, sk.mechs[1]) > 0.0, "Phased is worth the blows it would keep off a machine that stands")
	a.hull = 10
	assert_eq(pol.phased_score(sk, sk.mechs[1]), 0.0, "and nothing on one this round's blows would wreck: it never phases")
	a.hull = 100
	pol.play_round(sk)
	assert_true(Effects.has(a, "phasing") and not Effects.has(a, "phased"), "the bot queues Phased on the ally the foes are on")
	assert_eq(Effects.muster_charges(c), 0, "the charge went with it")


## The Musk Ox for the bot (21 October), synthetic: a forging machine's gun costs its price at
## what an ammo buys; a dry gun is no option; the salvo is worth its number on every foe, less its reserve.
func test_greedy_prices_a_forged_gun_in_ammo_and_weighs_the_salvo() -> void:
	var forge := {"id": "forge", "name": "Forge", "description": "", "effects": [{"trigger": "static", "effect": "forge", "value": 10, "start": 3, "per_round": 1, "per_heat": 10, "vent": 3, "shield": 2}]}
	var ray := Face.attack(30, L)
	ray.heat = 30
	var salvo := Face.attack(20, Face.Reach.EVERY_FOE)
	salvo.spends_magazine = true
	var sk := Skirmish.new(3, 2)
	var m := _mech("Ox", Die.of([ray, salvo]), 40, 200)
	m.grant_passive(forge)
	sk.add_mech(m)
	sk.add_foes([_ghoul(300, 0), _ghoul(300, 0)])
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(pol.ammo_worth(sk, ms) > 0.0, "an ammo is worth something to a forging machine")
	var free := Policy.make(Policy.GREEDY)
	var plain := _mech("Plain", Die.single(ray.duplicate_face()), 40, 200)
	var s2 := Skirmish.new(3, 2)
	s2.add_mech(plain)
	s2.add_foes([_ghoul(300, 0), _ghoul(300, 0)])
	s2.begin()
	s2.start_round()
	assert_true(pol.attack_score(sk, ms, ray, sk.front[0]) < free.attack_score(s2, s2.mechs[0], ray, s2.front[0]), "the forged gun is worth its blow less its three ammo")
	assert_true(pol.attack_score(sk, ms, salvo, sk.front[0]) > 0.0, "its number on a full field is worth firing")
	# The reserve (3 November): only the ammo the ray's next spend needs counts against the salvo,
	# so a fuller magazine costs it nothing more.
	var at_three := pol.attack_score(sk, ms, salvo, sk.front[0])
	ms.ammo = 10
	assert_eq(pol.magazine_reserve(ms), 3, "the ray's next spend")
	assert_true(absf(pol.attack_score(sk, ms, salvo, sk.front[0]) - at_three) < 0.001, "past the reserve the magazine it empties is free")
	ms.ammo = 0
	ms.face_index = 0
	assert_true(pol.options_for(sk, 0).is_empty(), "a dry gun is no option")
	ms.face_index = 1
	assert_true(pol.options_for(sk, 0).is_empty(), "nor an empty salvo")


## The planner (the stock pass's second chunk, 22 October) rolls a decision out over two rounds
## on copies of the fight. A Shock on either of two foes nobody can hurt again this round is a
## tie on the greedy's one-round read, and the greedy takes the first; the planner places it on
## the foe the next round's blow of thirty kills, doubled, and its rollouts leave the real fight
## as it stood.
func test_the_planner_places_a_setup_where_the_next_round_cashes_it() -> void:
	var shocked := {}
	var lines := {}
	for kind in [Policy.GREEDY, Policy.PLANNER]:
		var sk := Skirmish.new(4, 2)
		sk.add_mech(_mech("A", Die.single(Face.attack(0, L, K.SHOCK)), 40, 300))
		sk.add_mech(_mech("B", Die.single(Face.attack(30, L)), 40, 300))
		sk.add_foes([_ghoul(60, 1), _ghoul(500, 10)])
		sk.begin()
		sk.start_round()
		sk.mechs[1].assigned = true   # B has spent: A's Shock is the round's last die
		var big: Foe = sk.front[0]
		var small: Foe = sk.front[1]
		assert_eq(big.hp, 500, "the heavier hitter stands left, first on the greedy's list")
		var pol := Policy.make(kind, 4)
		var ms: Skirmish.MechState = sk.mechs[0]
		assert_eq(pol.attack_score(sk, ms, ms.face(), big), pol.attack_score(sk, ms, ms.face(), small), "the one-round read ties the two")
		var mark := sk.log.size()
		pol.play_round(sk)
		shocked[kind] = "small" if Effects.has(small, "shocked") else ("big" if Effects.has(big, "shocked") else "none")
		lines[kind] = sk.log.size() - mark
		assert_eq(big.hp + small.hp, 560, "%s: no foe's hit points moved" % Policy.kind_name(kind))
		if kind == Policy.PLANNER:
			assert_eq(pol.plans, 1, "the planner weighed the one decision")
			assert_eq(pol.plan_changes, 1, "and spent otherwise than the greedy")
	assert_eq(shocked[Policy.GREEDY], "big", "the greedy takes the first of the tie")
	assert_eq(shocked[Policy.PLANNER], "small", "the planner shocks the foe the next round kills")
	assert_eq(lines[Policy.PLANNER], lines[Policy.GREEDY], "and the real fight's log holds its one spend, nothing of the rollouts'")


## Blind play (the bible's section 2: "a team that spends each die on the nearest foe"; the rung
## since 22 October): every weapon on the nearest foe, the front rank before the back and left
## before right, whatever a kill elsewhere would give; every buff on its own
## machine; a die held only where its heat would burn the machine.
func test_blind_play_spends_on_the_nearest_foe_and_its_own_machine() -> void:
	var sk := Skirmish.new(2, 2)
	var gun := _mech("Gun", Die.single(Face.attack(10, L)), 40, 100)
	var wall := _mech("Wall", Die.single(Face.shield(20)), 40, 100)
	var hot := _mech("Hot", Die.single(Face.attack(10, L, K.NONE, 80)), 40, 100)   # eighty heat on a cap of sixty
	gun.shield = 10
	wall.shield = 10
	for u in [gun, wall, hot]:
		sk.add_mech(u)
	sk.add_foes([_ghoul(300, 1), _ghoul(10, 1)])
	sk.begin()
	sk.start_round()
	var near: Foe = sk.front[0]
	var weak: Foe = sk.front[1]
	var pol := Policy.make(Policy.BLIND, 2)
	pol.play_round(sk)
	assert_eq(near.hp, 290, "the gun hit the nearest foe")
	assert_eq(weak.hp, 10, "not the one it could kill")
	assert_eq(wall.shield, 30, "the shield went on its own machine")
	assert_eq(gun.shield, 10, "not on the thinner gun beside it")
	assert_false(sk.mechs[2].assigned, "the hot gun was held")
	assert_eq(Policy.kind_name(Policy.BLIND), "blind", "the rung's name, as the runner reads it")
	assert_eq(Policy.kind_name(Policy.PLANNER), "planner", "and the planner's")


## The bot reads a Gel's pair as the resolver does (26 October): a Spread filling the hopper
## beside a twin slot fills for both halves.
func test_the_bot_counts_both_halves_of_a_pair() -> void:
	var sk := Skirmish.new(3, 3)
	var fill := Face.attack(3, L, K.CLEAVE)
	var fire := Face.attack(3, L)
	fire.empties_hopper = true
	var a := _mech("A", Die.of([fill, fire]))
	a.grant_passive({"id": "ore", "name": "Ore", "description": "", "effects": [{"trigger": "static", "effect": "fill_hopper", "value": 1, "cap": 6}]})
	sk.add_mech(a)
	var target := _ghoul(500, 10)
	sk.add_foes([target, _ghoul(400, 10)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var pol := Policy.make(Policy.GREEDY)
	var plain := pol.hopper_fill_score(sk, ms, fill, target)
	var lead: Foe = sk.front[1]
	sk._set_contents(Vector2i(0, 1), [lead, _ghoul(5, 2)])
	assert_true(pol.hopper_fill_score(sk, ms, fill, target) > plain, "the pair beside it loads twice")


## The bot reads Chain as the resolver deals it (the conductor, 28 October; its charge, and a Shock
## read by an aimed strike alone, 29 October): each Shocked foe on the field takes Chain's number
## flat (21 November), the conductors' charges standing; with no conductor the Chain gun is a
## plain gun (the charge retired 3 November: Chain is the arcs alone).
func test_the_bot_reads_a_chains_arcs() -> void:
	var sk := Skirmish.new(1, 3)
	var gun := Face.attack(4, L, [K.CHAIN], 3)
	gun.chain = 2
	var plain := Face.attack(4, L, [], 3)
	var m := _mech("A", Die.of([gun, plain]), 40, 100)
	sk.add_mech(m)
	var aim := _ghoul(100)
	var a := _ghoul(100)
	var b := _ghoul(100)
	sk.add_foes([aim, a, b])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var pol := Policy.new()
	var lead := pol.attack_score(sk, ms, gun, aim) - pol.attack_score(sk, ms, plain, aim)
	assert_true(absf(lead) < 0.001, "with no conductor the Chain gun is a plain gun: %f" % lead)
	for foe in [a, b]:
		Effects.stack(foe, Effects.STATUS["shocked"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_true(absf(pol.arcs_worth(sk, ms, gun, aim, 0.0) - 4.0) < 0.001, "two conductors: Chain 2 flat each, no strike aimed at them (21 November: the arcs read apart)")
	assert_eq(pol.damage_outcomes(sk, ms, gun, a), [[8.0, 1.0]], "the same foe aimed at: the blow doubled")
	lead = pol.attack_score(sk, ms, gun, aim) - pol.attack_score(sk, ms, plain, aim)
	assert_true(absf(lead - 4.0) < 0.001, "two conductors, Chain 2 each: %f" % lead)


## The bot reads a foe past the target as the resolver deals it (area by shape, numbered: Ryan,
## 28 October): its shape's number through the firer's modifiers, judged on that foe, then its
## own statuses and armour; and a consumer gives up every foe's stacks it eats, each its own.
func test_the_bot_reads_each_foe_past_the_target_at_its_shapes_number() -> void:
	var sk := Skirmish.new(1, 3)
	var sweep := Face.attack(6, L, K.CLEAVE)
	sweep.cleave = 2
	var m := _mech("A", Die.single(sweep), 40, 100)
	m.grant_passive({"id": "test_edge", "name": "Edge", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "add_damage", "value": 1, "when": "target_status"}]})
	sk.add_mech(m)
	var marked := _ghoul(100)
	var aim := _ghoul(100)
	var plain := _ghoul(100)
	sk.add_foes([marked, aim, plain])
	sk.begin()
	sk.start_round()
	Effects.stack(marked, Effects.STATUS["brittled"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_HALF)
	var ms: Skirmish.MechState = sk.mechs[0]
	var pol := Policy.new()
	assert_eq(pol.damage_outcomes(sk, ms, sweep, aim), [[6.0, 1.0]], "the clean target: the roll alone")
	assert_eq(pol.damage_outcomes(sk, ms, sweep, marked, Skirmish.AREA_ROW), [[4.0, 1.0]], "the marked neighbour: Spread 2, the point its status earns, its Brittle")
	assert_eq(pol.damage_outcomes(sk, ms, sweep, plain, Skirmish.AREA_ROW), [[2.0, 1.0]], "the plain one: Spread 2")
	var before := pol.attack_score(sk, ms, sweep, aim)
	sweep.cleave = 4
	assert_true(pol.attack_score(sk, ms, sweep, aim) > before, "a bigger Spread is worth more")
	# A consumer through a Spread: every foe it strikes eats its own, so the ticks each gives up count.
	var charge := Face.attack(2, L, K.CLEAVE)
	charge.cleave = 1
	charge.consumes = "ablating"
	var dry := charge.duplicate_face()
	dry.consumes = ""
	Effects.stack(plain, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 3)
	var lost: float = pol.attack_score(sk, ms, dry, aim) + float(pol.damage_outcomes(sk, ms, charge, plain, Skirmish.AREA_ROW)[0][0]) - float(pol.damage_outcomes(sk, ms, dry, plain, Skirmish.AREA_ROW)[0][0]) - pol.attack_score(sk, ms, charge, aim)
	assert_true(lost > 0.0, "the neighbour's Ablating eaten costs the ticks it would have dealt: %f" % lost)


## The bot's read of a last act (Policy.last_act_cost) against the blow its fall lands: each blow
## the engine's own on a machine (Skirmish.blow_on), so a Barrier standing takes it as it takes the
## blow (the read's own copy once passed it by), and a shield takes its share first.
func test_the_read_of_a_last_act_is_the_blow_that_lands() -> void:
	for guard in ["bare", "barrier", "shielded"]:
		var sk := Skirmish.new(1, 3)
		var u := _mech("A", Die.single(Face.attack(40, I)), 10 if guard == "shielded" else 0, 100)
		sk.add_mech(u)
		var beast := Foe.make("gargantuan_king", 30, 20)
		beast.on_death = {"blow": Foe.death_blow_from({"name": "Meteor", "factor": 1.0, "keywords": ["all"]})}
		sk.add_foes([beast])
		sk.begin()
		sk.start_round()
		if guard == "barrier":
			Effects.grant_buff(u, "barrier", 1, "test", sk.round)
		var read := _last_act_cost(sk, beast)
		var shield := u.shield
		var hull := u.hull
		assert_true(sk.assign(0, beast), "%s: the kill" % guard)
		var lost := float(shield - u.shield) * Policy.SHIELD_LOSS_WEIGHT + float(hull - u.hull) * Policy.HULL_WEIGHT
		assert_true(is_equal_approx(read, lost), "%s: the read %.2f, what the fall landed %.2f" % [guard, read, lost])


## The bot's read of a Sprite's act on a Frame asks the engine's one question (Skirmish.turned_by): a
## Rage turns a debuff away as a Ward does, and only a Ward turns a purge, which lays none.
func test_the_bot_reads_a_sprites_act_through_the_one_question() -> void:
	var sk := Skirmish.new(1, 3)
	var u := _mech("A", Die.single(Face.attack(4, I)), 10, 100)
	sk.add_mech(u)
	var foe := Foe.make("revenant", 30, 5)
	sk.add_foes([foe])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var curse := {"effect": "brittle", "value": 2}
	var purge := {"effect": "dispel", "value": 2}
	Effects.stack(u, Effects.STATUS["ricochet"], Effects.SKIRMISH, "test", 2, Effects.DECAY_NONE)   # a buff for a purge to take
	assert_true(Policy.effect_cost(sk, foe, curse, ms) > 0.0, "a curse on a bare Frame costs")
	assert_true(Policy.effect_cost(sk, foe, purge, ms) > 0.0, "and a purge")
	Effects.stack(u, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1, Effects.DECAY_NONE)
	assert_eq(Policy.effect_cost(sk, foe, curse, ms), 0.0, "a Rage turns the curse away, as the engine does")
	assert_true(Policy.effect_cost(sk, foe, purge, ms) > 0.0, "and lets the purge land, which lays no debuff")
	Effects.grant_buff(u, "ward", 1, "test", sk.round)
	assert_eq(Policy.effect_cost(sk, foe, purge, ms), 0.0, "a Ward turns the purge away too")
