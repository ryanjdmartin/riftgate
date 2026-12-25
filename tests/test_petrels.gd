extends TestCase

## The Storm Petrel's and the Giant Petrel's engines (Ryan's go, 21 October; built 30 October; the
## Storm Petrel's reworked 17 and 18 November), on synthetic passives and entries: the shield every
## point of heat gained stands up, what a spend at a foe lays on its own machine (Hardened Light, up
## to its cap, until the shield breaks; a Ward; Charged), a debuff's Chain; the bank of unspent
## rerolls, the action bought with them, the kill that brings them and the roll on an ally. The
## branches' picks themselves are tests/test_branches.gd's.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword

## The Storm Petrel's passive's shape since 18 November: a point of shield for every point of heat
## it gains, and no shield armour of its own.
const RIOT := {"id": "riot", "name": "Riot", "description": "", "effects": [
	{"trigger": "on_heat_gain", "effect": "shield_per_heat", "value": 1}]}
## The Storm Petrel's branches' shapes (18 November), scoped to its lock (`entry`): its Hardened Light
## a stack for each foe hit, up to 5; a Ward on itself; Charged 2.
const HARDEN := {"id": "harden", "name": "Harden", "description": "", "effects": [
	{"trigger": "static", "effect": "self_status", "status": "hardened", "value": 1, "per_foe": true, "cap": 5, "entry": "test_lure"}]}
const WARD := {"id": "ward_self", "name": "Ward", "description": "", "effects": [
	{"trigger": "static", "effect": "self_status", "status": "ward", "value": 1, "entry": "test_lure"}]}
const CHARGE := {"id": "charge", "name": "Charge", "description": "", "effects": [
	{"trigger": "static", "effect": "self_status", "status": "charged", "value": 2, "entry": "test_lure"}]}


## A lure as the tests' locked piece, its component the one the grants are scoped to; `hardens` prints
## the Hardlight Pulse's own grant on it, Hardened Light 1, up to 3.
func _lure(hardens: bool = false) -> Face:
	var f := Face.attack(0, I, [K.LURE])
	f.component = "test_lure"
	if hardens:
		f.self_statuses = [{"status": "hardened", "stacks": 1, "per_foe": false, "cap": 3}]
	return f
## The Giant Petrel's shape: the team's unspent rerolls banked, up to three.
const BANK := {"id": "bank", "name": "Bank", "description": "", "effects": [
	{"trigger": "static", "effect": "bank_rerolls", "value": 3}]}


func _mech(name: String, d: Die, shield: int = 10, hull: int = 100) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = shield
	u.shield_max = maxi(shield, 16)
	u.hull = hull
	u.hull_max = hull
	u.die = d
	return u


func _foe(hp: int = 30, atk: int = 0, armour: int = 0) -> Foe:
	var f := Foe.make("revenant", hp, atk)
	f.armour = armour
	return f


func _hot(power: int, heat: int) -> Face:
	var f := Face.attack(power, L)
	f.heat = heat
	return f


func _fight(units: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1, 4)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


# ---------------------------------------------------------------- the Storm Petrel

func test_the_heat_a_spend_adds_stands_up_as_much_shield() -> void:
	var u := _mech("Petrel", Die.single(_hot(4, 3)), 5)
	u.grant_passive(RIOT)
	var plain := _mech("Plain", Die.single(_hot(4, 3)), 5)
	var sk := _fight([u, plain], [_foe(30), _foe(30)])
	assert_true(sk.assign(0, sk.front[0]), "the gun spent")
	assert_eq([sk.mechs[0].heat, u.shield], [3, 8], "its heat on the gauge, and as much shield stood up")
	assert_eq(sk.front[0].hp, 26, "the strike alone: the zap left with the shield burn")
	assert_true(sk.assign(1, sk.front[1]), "a machine without the passive")
	assert_eq([sk.mechs[1].heat, plain.shield], [3, 5], "heat and nothing more")


## The round preview reads each gauge as the die in hand's spend leaves it, beside where the round
## leaves it (Ryan, 20 December: "The Storm petrel doesn't preview the shield it gains by heating"):
## the shield a spend's heat stands up shows though the foe's blow takes it back.
func test_the_round_preview_reads_the_shield_a_spends_heat_stands_up_before_the_foes_take_it() -> void:
	var u := _mech("Petrel", Die.single(_hot(4, 3)), 4, 24)
	u.grant_passive(RIOT)
	var sk := _fight([u], [_foe(90, 20)])
	var none: Dictionary = sk.preview_round()["mechs"][0]
	assert_eq([int(none["shield_spend"]), int(none["hull_spend"]), int(none["heat_spend"])], [4, 24, 0], "no die in hand: the gauges as they stand")
	assert_eq(int(none["shield_after"]), 0, "the foe's blow takes the shield")
	var held: Dictionary = sk.preview_round(0, sk.front[0])["mechs"][0]
	assert_eq([int(held["shield_spend"]), int(held["heat_spend"])], [7, 3], "the gun's heat, and as much shield stood up")
	assert_eq(int(held["shield_after"]), 0, "which the foe's blow takes back")
	assert_eq(int(held["hull_after"]), int(none["hull_after"]) + 3, "the hull keeping what that shield took")
	assert_eq([u.shield, sk.mechs[0].heat], [4, 0], "and the fight itself untouched")


func test_any_heat_stands_up_shield_to_its_maximum_and_never_on_a_broken_one() -> void:
	# Any source (Ryan, 11 November: "I did mean any source"): equipment's heat, Scorched's extra.
	var probe := Face.attack(0, I, [K.SHOCK])
	probe.heat = 2
	var u := _mech("Petrel", Die.of([probe, _hot(4, 3)]), 4)
	u.grant_passive(RIOT)
	var sk := _fight([u], [_foe(30), _foe(30)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_true(sk.assign(0, sk.front[0]), "the debuff")
	assert_eq([ms.heat, u.shield], [2, 6], "equipment's heat stands up shield as a gun's does")
	var hot := _mech("Scorched", Die.single(_hot(4, 3)), 4)
	hot.grant_passive(RIOT)
	var s2 := _fight([hot], [_foe(30)])
	Effects.stack(hot, Effects.STATUS["scorched"], Effects.SKIRMISH, "foe", 2, Effects.DECAY_NONE)
	assert_true(s2.assign(0, s2.front[0]), "a gun under a foe's Scorched")
	assert_true(s2.mechs[0].heat > 3, "Scorched's extra on the gauge")
	assert_eq(hot.shield, 4 + s2.mechs[0].heat, "and every point of it stood up as shield")
	var full := _mech("Full", Die.single(_hot(4, 6)), 14)
	full.shield_max = 16
	full.grant_passive(RIOT)
	var s3 := _fight([full], [_foe(30)])
	assert_true(s3.assign(0, s3.front[0]), "spent near the top")
	assert_eq(full.shield, 16, "up to its maximum and no further")
	var broken := _mech("Broken", Die.single(_hot(4, 3)), 0)
	broken.grant_passive(RIOT)
	var s4 := _fight([broken], [_foe(30)])
	s4.mechs[0].shield_broken = true
	assert_true(s4.assign(0, s4.front[0]), "spent on a broken shield")
	assert_eq([s4.mechs[0].heat, broken.shield], [3, 0], "the heat lands, and a broken shield takes none of it")


func test_a_shield_cost_is_paid_first_and_the_heat_stands_some_back() -> void:
	var gun := _hot(4, 4)
	gun.shield_cost = 2
	var u := _mech("Petrel", Die.single(gun), 5)
	u.shield_max = 6
	u.grant_passive(RIOT)
	var sk := _fight([u], [_foe(30)])
	assert_true(sk.assign(0, sk.front[0]), "spent")
	assert_eq([u.shield, sk.mechs[0].heat], [6, 4], "the cost first, 5 to 3, then its heat's 4 back up to its maximum of 6")
	var spent := gun.duplicate_face()
	var v := _mech("Petrel", Die.single(spent), 2)
	v.grant_passive(RIOT)
	var s2 := _fight([v], [_foe(30)])
	assert_true(s2.assign(0, s2.front[0]), "a cost that takes the last point")
	assert_eq([v.shield, s2.mechs[0].shield_broken], [0, true], "it breaks itself, and its heat stands up nothing after")


## A spend's own steps on its machine on record (Skirmish.spend_steps; Ryan, 20 December: "Petrel uses
## a corrupted face, gains shield from heat, those should happen in order"), for the screen to play a
## beat each: its price in the order it is paid, its shield cost, a corrupted entry's bite and a
## Volatile's hull, then its heat after its hits and the shield the heat stands up, named by what stood
## it up; each step's gauges before it and as it leaves them, one running on from the last.
func test_a_spend_records_its_own_steps_in_the_order_it_pays_them() -> void:
	var gun := _hot(4, 4)
	gun.shield_cost = 2
	gun.volatile = 3
	var u := _mech("Petrel", Die.single(gun), 9)
	u.grant_passive(RIOT)
	Effects.corrupt_entry(u, 0, "test")
	var foe := _foe(30)
	var sk := _fight([u], [foe])
	var bite := Skirmish.corrupt_bite()
	assert_true(sk.assign(0, sk.front[0]), "spent")
	var steps: Array = sk.spend_steps
	assert_eq(steps.map(func(st: Dictionary) -> String: return str(st["kind"])), ["toll", "bite", "volatile", "heat", "heat_gain"], "its price as paid, then its heat and what the heat stands up")
	assert_eq(steps.map(func(st: Dictionary) -> int: return int(st["n"])), [2, bite, 3, 4, 4], "each with what it moved")
	assert_eq(steps[0]["before"], [9, 100, 0], "the first from the gauges as the die was let go")
	for k in range(1, steps.size()):
		assert_eq(steps[k]["before"], steps[k - 1]["after"], "each from where the last left them (%s)" % str(steps[k]["kind"]))
	assert_eq(steps.back()["after"], [u.shield, u.hull, sk.mechs[0].heat], "the last as the spend leaves them")
	assert_eq(steps[1]["after"], [maxi(0, 7 - bite), 100 - maxi(0, bite - 7), 0], "the bite on the shield first")
	assert_eq([steps[3]["after"][2], foe.hp], [4, 26], "the heat after its hit")
	assert_eq([str(steps[1]["cause"]), str(steps[2]["cause"]), str(steps[4]["cause"])], ["corrupted", ContentDB.load_default().term_name("volatile"), "Riot"], "the bite Corrupted's, the hull its keyword's by name, the shield the passive's that stood it up")
	assert_false(steps.any(func(st: Dictionary) -> bool: return bool(st["broke"])), "nothing broke")
	assert_true(steps.all(func(st: Dictionary) -> bool: return int(st["mech"]) == 0), "all on its own machine")


## What breaks the shield says so, a shield cost and an overheat alike; a spend that may not be made
## leaves nothing on record, a Volatile that wrecks its machine nothing after its hull, and the next
## machine's reboot takes the record with it; heat outside a spend is no step of one.
func test_a_spends_steps_say_what_broke_the_shield_and_go_with_it() -> void:
	var gun := _hot(4, 9)
	gun.shield_cost = 2
	var u := _mech("Petrel", Die.single(gun), 2)
	var sk := _fight([u], [_foe(30)])
	sk.mechs[0].heat_max = 6
	assert_true(sk.assign(0, sk.front[0]), "spent")
	var steps: Array = sk.spend_steps
	assert_eq(steps.map(func(st: Dictionary) -> String: return str(st["kind"])), ["toll", "heat"], "no shield stood up without the passive")
	assert_eq([bool(steps[0]["broke"]), bool(steps[1]["broke"])], [true, false], "the cost took its last point, and the heat found nothing to break")
	var v := _mech("Petrel", Die.single(_hot(4, 9)), 5)
	var s2 := _fight([v], [_foe(30)])
	s2.mechs[0].heat_max = 6
	assert_true(s2.assign(0, s2.front[0]), "spent")
	assert_eq([str(s2.spend_steps[0]["kind"]), bool(s2.spend_steps[0]["broke"]), int(s2.spend_steps[0]["after"][0])], ["heat", true, 0], "heat past the maximum broke it as it climbed")
	s2._add_heat(s2.mechs[0], 2)
	assert_eq(s2.spend_steps.size(), 1, "heat outside a spend is no step of it")
	var costly := _hot(4, 1)
	costly.shield_cost = 99
	var w := _mech("Petrel", Die.single(costly), 5)
	var s3 := _fight([w], [_foe(30)])
	assert_false(s3.assign(0, s3.front[0]), "a cost the shield cannot meet")
	assert_true(s3.spend_steps.is_empty(), "leaves nothing on record")
	var doomed := _hot(4, 1)
	doomed.volatile = 50
	var x := _mech("Petrel", Die.single(doomed), 0, 10)
	var idle := _mech("Kite", Die.single(Face.blank()), 5)
	var s4 := _fight([x, idle], [_foe(30)])
	assert_true(s4.assign(0, s4.front[0]), "a Volatile that wrecks it")
	assert_eq(s4.spend_steps.map(func(st: Dictionary) -> String: return str(st["kind"])), ["volatile"], "its hull and nothing after")
	assert_true(s4.reboot_mech(1), "the next machine reboots")
	assert_true(s4.spend_steps.is_empty(), "and takes the record with it")


func test_hardened_light_takes_a_point_off_every_blow_while_the_shield_stands() -> void:
	var u := _mech("Petrel", Die.single(Face.blank()), 3)
	var sk := _fight([u], [_foe(300, 5), _foe(300, 5)])
	Effects.stack(u, Effects.STATUS["hardened"], Effects.SKIRMISH, "test", 1, Effects.status_decay(Effects.STATUS["hardened"]))
	var fc := sk.forecast(sk.mechs[0])
	assert_eq(int(fc["hull_after"]), 100 - 1 - 5, "the forecast walks it: 4 on a shield of 3, then 5 on bare hull")
	sk.end_round()
	assert_eq([u.shield, u.hull], [0, 94], "the first blow lost a point while the shield stood; the second met none")
	assert_false(Effects.has(u, "hardened"), "and the blow that broke the shield took it whole")


## What a spend at a foe lays on its own machine (Ryan, 18 November: "The Pulse grants one Hardened
## Light at tier 1. Hardened Light only decays when the shield breaks, and has a cap of 3 stacks";
## "The reboot breaks it yes. When it breaks, it loses all of them"): printed on the piece, a stack a
## spend up to its cap, standing through every turn until the shield breaks, a reboot's drop
## included; a branch's grant a stack for each foe hit and a higher cap; the entry as spent says
## them, and a copy of the fight keeps them.
func test_the_pulse_lays_hardened_light_up_to_its_cap_and_a_break_takes_every_stack() -> void:
	var lure := _lure(true)
	lure.heat = 3
	var u := _mech("Petrel", Die.single(lure), 10)
	assert_true(lure.describe().contains("Resolve: Gain 1 Hardened Light, up to 3."), "the entry says its grant: %s" % lure.describe())
	assert_eq(Face.from_dict(lure.to_dict()).self_statuses, lure.self_statuses, "a save keeps the printed grant")
	var sk := _fight([u], [_foe(300), _foe(300), _foe(300)])
	assert_eq(Effects.self_grants(SaveGame.clone_skirmish(sk).mechs[0].unit, lure), Effects.self_grants(u, lure), "a copy of the fight keeps the grant")
	for k in range(4):
		assert_true(sk.assign(0, sk.foe_at(0, 1)), "a lure, the %d" % (k + 1))
		sk.end_round()
		sk.start_round()
	assert_eq(Effects.stacks_of(u, "hardened"), 3, "a stack a spend, never past its cap of 3, and no turn takes one")
	assert_eq(Effects.stacks_next_round(Effects.STATUS["hardened"], 3), 3, "the bot's look a round on reads the same clock")
	var bot := Policy.make(Policy.GREEDY, 1)
	assert_eq(bot.self_grant_worth(sk, sk.mechs[0], lure, sk.foe_at(0, 1)), 0.0, "and a lure at its cap is worth nothing of it")
	assert_true(sk.reboot_mech(0), "the reboot")
	assert_false(Effects.has(u, "hardened"), "its drop breaks the shield, and every stack goes with it")
	assert_true(sk.log.any(func(l: String) -> bool: return l.contains("loses Hardened Light with its Shield")), "the log says so")
	# Laid on a shield broken already, a stack goes at the reboot's drop all the same.
	var bare := _mech("Bare", Die.single(_lure(true)), 10)
	var sb := _fight([bare], [_foe(300), _foe(300)])
	bare.shield = 0
	sb._note_break(sb.mechs[0])
	assert_true(sb.assign(0, sb.foe_at(0, 0)), "a lure with its shield broken")
	assert_eq(Effects.stacks_of(bare, "hardened"), 1, "lays its stack")
	sb.end_round()
	sb.start_round()
	assert_true(sb.reboot_mech(0), "the reboot")
	assert_false(Effects.has(bare, "hardened"), "takes every stack, so none stands on the shield it brings back")
	# A branch's grant (the Defence direction's second step): a stack for each foe hit, up to 5.
	var wide := _lure(true)
	wide.keywords.append(K.CLEAVE)
	var w := _mech("Wide", Die.single(wide), 10)
	w.grant_passive(HARDEN)
	var spent := Effects.effective_face(w, wide)
	assert_eq(spent.self_statuses, [{"status": "hardened", "stacks": 1, "per_foe": true, "cap": 5}], "the piece's grant taken further, the most of each standing")
	assert_true(spent.describe().contains("Resolve: Gain 1 Hardened Light per Sprite hit, up to 5."), "and says it: %s" % spent.describe())
	assert_true(Effects.effective_face(w, Face.attack(0, I, [K.LURE])).self_statuses.is_empty(), "another piece carries none: the grant is its piece's")
	var s2 := _fight([w], [_foe(300, 5), _foe(300, 5), _foe(300, 5)])
	assert_true(s2.assign(0, s2.foe_at(0, 1)), "the lure with Spread at the middle foe")
	assert_eq(Effects.stacks_of(w, "hardened"), 3, "a stack for each foe hit, the two beside it too")
	s2.end_round()
	assert_eq([w.shield, w.hull], [10 - 3 * (5 - 3), 100], "three lured blows of 5, each 3 lighter while its shield stood")
	s2.start_round()
	assert_true(s2.assign(0, s2.foe_at(0, 1)), "a second lure")
	assert_eq(Effects.stacks_of(w, "hardened"), 5, "three more, held at its cap of 5")
	s2.end_round()
	assert_eq([w.shield, Effects.stacks_of(w, "hardened")], [4, 5], "three blows of 5 at 5 off take nothing, and the stacks stand")


func test_a_lure_that_charges_its_machine_shocks_its_next_fires() -> void:
	var lure := _lure()
	var u := _mech("Petrel", Die.of([lure, _hot(1, 1)]), 10)
	u.grant_passive(CHARGE)
	var sk := _fight([u], [_foe(300), _foe(300)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_true(sk.assign(0, sk.front[0]), "the lure")
	assert_eq(Effects.stacks_of(u, "charged"), 2, "Charged 2 on its own machine, the lure, equipment, spending none")
	sk.end_round()
	sk.start_round()
	ms.face_index = 1
	assert_true(sk.assign(0, sk.front[1]), "a gun")
	assert_true(Effects.has(sk.front[1], "shocked"), "the fire carried the Shock")
	assert_eq(Effects.stacks_of(u, "charged"), 1, "and spent a stack")


## A Ward on itself (the Storm Petrel's Defence branch, Ryan, 18 November: "Pulse grants Ward to
## self"): laid as the spend's hits are done, standing through the enemy's turn, gone as its next
## turn starts, as a Ward piece's is.
func test_a_lure_that_wards_its_machine_turns_the_riders_of_the_turn() -> void:
	var lure := _lure()
	var u := _mech("Petrel", Die.single(lure), 10)
	u.grant_passive(WARD)
	assert_true(Effects.effective_face(u, lure).describe().contains("Resolve: Gain Ward."), "the entry says it, no number: a Ward is one")
	var sk := _fight([u], [_foe(300), _foe(300)])
	assert_true(sk.assign(0, sk.front[0]), "the lure")
	assert_true(Effects.has(u, "ward"), "a Ward on its own machine")
	sk.end_round()
	sk.start_round()
	assert_false(Effects.has(u, "ward"), "gone as its next turn starts")


## A debuff's Chain (the Storm Petrel's Pulse, its Striker branch): its ping takes the number it
## prints off each conductor's HP, past armour, and carries nothing else (Ryan, 24 November:
## "Resolve: All Sprites with Shock, Static, or Sonic Needle lose {N} HP"), so the lure stays on its
## target; its target loses nothing, and no Shock is spent.
func test_a_debuffs_chain_lands_its_number_plain_on_every_other_shocked_foe_and_lures_only_its_target() -> void:
	var lure := Face.attack(0, I, [K.LURE, K.CHAIN])
	lure.chain = 3
	var u := _mech("Petrel", Die.single(lure), 10)
	var sk := _fight([u, _mech("Ally", Die.single(Face.blank()))], [_foe(30, 2), _foe(30, 2, 1), _foe(30, 2)])
	var ms: Skirmish.MechState = sk.mechs[0]
	var a: Foe = sk.foe_at(0, 0)
	var b: Foe = sk.foe_at(0, 1)
	var c: Foe = sk.foe_at(0, 2)
	for foe in [a, b, c]:
		foe.target = sk.mechs[1]   # every foe aims at the ally, so a lure shows as a turn
	for foe in [b, c]:
		Effects.stack(foe, Effects.STATUS["shocked"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	Effects.stack(u, Effects.STATUS["overcharged"], Effects.SKIRMISH, "test", 2, Effects.DECAY_NONE)
	assert_true(sk.assign(0, a), "the lure at a foe that carries no Shock")
	assert_eq([a.hp, b.hp, c.hp], [30, 27, 27], "nothing on its target; 3 HP off each conductor, b's armour taking none, Empowered adding nothing")
	assert_true(Effects.has(b, "shocked") and Effects.has(c, "shocked"), "no strike was aimed at them: their Shock stands")
	assert_eq(a.target, ms, "its target turns on it")
	assert_eq([b.target, c.target], [sk.mechs[1], sk.mechs[1]], "the ping lures nobody")


# ---------------------------------------------------------------- the Giant Petrel

func test_the_bank_carries_unspent_rerolls_up_to_its_cap_while_it_fights() -> void:
	var p := _mech("Petrel", Die.single(Face.blank()))
	p.grant_passive(BANK)
	var a := _mech("A", Die.of([Face.attack(1, L), Face.attack(2, L)]))
	var sk := _fight([p, a], [_foe(300), _foe(300)])
	var r := Skirmish.REROLLS_PER_ROUND
	assert_eq(sk.rerolls_left, r, "the round's")
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, r * 2, "the round's fresh, and the last round's banked")
	for n in range(r):
		assert_true(sk.reroll([1]), "a reroll spent")
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, r * 2, "what was left was banked")
	sk.rerolls_left = 9
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, r + 3, "the bank holds three at most")
	sk.reroll_debt = 2
	sk.end_round()
	sk.reroll_debt = 2
	sk.start_round()
	assert_eq(sk.rerolls_left, r + 3 - 2, "a roar's cost comes off the whole")
	p.hull = 0
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, r, "the banker wrecked, nothing banks")


func test_a_team_without_a_banker_keeps_nothing() -> void:
	var a := _mech("A", Die.of([Face.attack(1, L), Face.attack(2, L)]))
	var sk := _fight([a], [_foe(300)])
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND, "never banked")


func _booster() -> Face:
	var f := Face.from_dict({"kind": "buff", "team_rerolls": 1, "keywords": ["rapid"], "ally_action": {"rerolls": 3}})
	return f


func test_the_booster_rallies_itself_or_buys_a_spent_allys_action() -> void:
	var p := _mech("Petrel", Die.of([_booster(), Face.attack(2, L)]))
	var a := _mech("A", Die.of([Face.attack(10, L), Face.attack(20, L)]))
	var sk := _fight([p, a], [_foe(300), _foe(300)])
	var pm: Skirmish.MechState = sk.mechs[0]
	var am: Skirmish.MechState = sk.mechs[1]
	pm.face_index = 0
	assert_eq(sk.machine_targets_for(pm, pm.face()), [pm], "the ally has not spent: itself alone")
	assert_true(sk.assign(0, pm), "on itself")
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND + 1, "the team gains a reroll")
	assert_false(pm.assigned, "Rapid: it acts again")
	sk.end_round()
	sk.start_round()
	am.face_index = 0
	assert_true(sk.assign(1, sk.front[0]), "the ally acts")
	pm.face_index = 0
	sk.rerolls_left = 3   # the price in hand (at two a round, a bank's worth: the engine reads banked or fresh alike)
	assert_true(sk.machine_targets_for(pm, pm.face()).has(am), "a spent ally, three rerolls in hand: a target")
	assert_true(sk.assign(0, am), "the Booster on the spent ally")
	assert_eq(sk.rerolls_left, 0, "three rerolls paid")
	assert_false(am.assigned, "the ally acts again")
	assert_eq(am.face_index, 1, "its die rolled onto another entry, never the one it showed")
	assert_false(pm.assigned, "and the Petrel too: no turn traded")
	assert_true(sk.assign(1, sk.front[0]), "the bought action")
	sk.end_round()
	sk.start_round()
	assert_true(sk.assign(1, sk.front[0]), "the ally acts")
	sk.rerolls_left = 2
	pm.face_index = 0
	assert_false(sk.machine_targets_for(pm, pm.face()).has(am), "two rerolls cannot pay three")


func test_the_salvo_brings_rerolls_on_a_kill_and_the_bank_keeps_them() -> void:
	var salvo := Face.attack(5, I)
	salvo.kill_rerolls = 2
	var p := _mech("Petrel", Die.single(salvo))
	p.grant_passive(BANK)
	var sk := _fight([p], [_foe(50), _foe(5)])
	assert_true(sk.assign(0, sk.front[0]), "a shot that kills nothing")
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND, "no kill, no rerolls")
	sk.end_round()
	sk.start_round()
	var before := sk.rerolls_left
	var frail: Foe = sk.front[1] if sk.front[1] != null and sk.front[1].hp == 5 else sk.front[0]
	assert_true(sk.assign(0, frail), "a shot that kills")
	assert_eq(sk.rerolls_left, before + 2, "the kill brings two")
	sk.end_round()
	sk.start_round()
	assert_eq(sk.rerolls_left, Skirmish.REROLLS_PER_ROUND + 3, "banked as the turn ended, up to the cap")


func test_the_uplink_overcharges_an_ally_and_rolls_its_die() -> void:
	var uplink := Face.buff("overcharged", 2)
	uplink.targets = Face.Target.ALLY
	uplink.rolls_target = true
	var p := _mech("Petrel", Die.single(uplink))
	var a := _mech("A", Die.of([Face.attack(10, L), Face.attack(20, L)]))
	var sk := _fight([p, a], [_foe(300)])
	var pm: Skirmish.MechState = sk.mechs[0]
	var am: Skirmish.MechState = sk.mechs[1]
	assert_eq(sk.machine_targets_for(pm, uplink), [am], "allies only")
	am.face_index = 0
	assert_true(sk.assign(0, am), "on the unspent ally")
	assert_eq(Effects.stacks_of(a, "overcharged"), 2, "Empowered 2")
	assert_eq(am.face_index, 1, "its die rolled again, never onto the entry showing")
	sk.end_round()
	sk.start_round()
	am.face_index = 0
	assert_true(sk.assign(1, sk.front[0]), "the ally spends first")
	var stacks := Effects.stacks_of(a, "overcharged")
	assert_true(sk.assign(0, am), "then the Uplink on it")
	assert_eq(Effects.stacks_of(a, "overcharged"), stacks + 2, "the Empowered lands")
	assert_true(am.assigned and am.face_index == 0, "a spent die rolls nothing")


func test_the_bank_rides_in_a_copy_and_a_save() -> void:
	var p := _mech("Petrel", Die.single(Face.blank()))
	p.grant_passive(BANK)
	var sk := _fight([p], [_foe(300)])
	sk.end_round()
	assert_eq(sk.banked, Skirmish.REROLLS_PER_ROUND, "the round's rerolls banked as the turn ended")
	var copy := SaveGame.clone_skirmish(sk)
	assert_eq(copy.banked, Skirmish.REROLLS_PER_ROUND, "the planner's copy carries the bank")
	copy.start_round()
	assert_eq(copy.rerolls_left, Skirmish.REROLLS_PER_ROUND * 2, "and spends it")


# ---------------------------------------------------------------- the bot

func test_the_bot_prices_the_shield_its_heat_stands_up_and_what_its_lure_lays_on_itself() -> void:
	var gun := _hot(4, 3)
	var u := _mech("Petrel", Die.single(gun), 4)
	u.grant_passive(RIOT)
	var sk := _fight([u], [_foe(30, 6), _foe(30, 6)])
	var ms: Skirmish.MechState = sk.mechs[0]
	var bot := Policy.make(Policy.GREEDY, 1)
	assert_eq(Policy.heat_of(sk, ms, gun), 3, "its heat on the gauge, whole")
	assert_eq(Policy.heat_shield_gain(sk, ms, gun), 3, "a point of shield a point of heat, on a shield that stands")
	assert_true(bot.shield_gain_worth(sk, ms, 3) > 0.0, "worth what it keeps of the blows coming")
	ms.shield_broken = true
	assert_eq(Policy.heat_shield_gain(sk, ms, gun), 0, "a broken shield takes none")
	ms.shield_broken = false
	u.shield = u.shield_max
	assert_eq(Policy.heat_shield_gain(sk, ms, gun), 0, "a full one has no room")
	u.shield = 6
	ms.heat = ms.heat_max - 2
	assert_eq(Policy.heat_shield_gain(sk, ms, gun), 0, "nor does a spend past its maximum, whose overheat breaks it")
	ms.heat = 0
	var lure := Face.attack(0, I, [K.LURE])
	lure.self_statuses = [{"status": "hardened", "stacks": 1, "per_foe": true}]   # the entry as its branches make it
	assert_true(bot.self_grant_worth(sk, ms, lure, sk.front[0]) > 0.0, "Hardened against the blows its lure draws")
	var charge := Face.attack(0, I, [K.LURE])
	charge.self_statuses = [{"status": "charged", "stacks": 2}]
	assert_true(bot.self_grant_worth(sk, ms, charge, sk.front[0]) > 0.0, "Charged on its next fires")
	assert_eq(bot.self_grant_worth(sk, ms, Face.attack(0, I, [K.LURE]), sk.front[0]), 0.0, "a lure with no grant is worth none of it")
	# An entry that lays a status on its own machine and carries no Lure is priced too (the
	# Macaque's Aile Booster on its Valkyrie steps: the bot threw on it, its grant's worth lost).
	var plain := Face.attack(0, I)
	plain.self_statuses = [{"status": "charged", "stacks": 2}]
	assert_eq(bot.self_grant_worth(sk, ms, plain, sk.front[0]), bot.self_grant_worth(sk, ms, charge, sk.front[0]), "Charged is worth the same with no Lure on the entry")
	var guard := Face.attack(0, I)
	guard.self_statuses = [{"status": "hardened", "stacks": 1, "per_foe": true}]
	for foe in sk.field_foes():
		foe.target = null
	assert_eq(bot.self_grant_worth(sk, ms, guard, sk.front[0]), 0.0, "Hardened with no Lure and no foe aiming at it stands against nothing")
	sk.front[0].target = ms
	assert_true(bot.self_grant_worth(sk, ms, guard, sk.front[0]) > 0.0, "and against the foe that aims at it")
	assert_true(bot.self_grant_worth(sk, ms, guard, sk.front[0]) <= bot.self_grant_worth(sk, ms, lure, sk.front[0]), "never more than the same grant on a lure, which draws the rest on")


## A grant priced as a buff, any status with no price of its own in the bot (Empowered, Armoured,
## Overcharged: the Macaque's Aile Booster on its Valkyrie steps), laid by the entry the die
## shows. The buff's price reads that entry's blow and the blow reads the grant, so the bot once
## asked itself its worth without end; before that a mistyped list threw on every such entry
## with no Lure and hid it. It answers now: the grant is priced, the entry is worth more with it
## than without, and the bot is out of the pricing once it has answered.
func test_the_bot_prices_a_grant_laid_by_the_entry_the_die_shows_and_never_asks_forever() -> void:
	var bare := Face.attack(6, I)
	var boosted := Face.attack(6, I)
	boosted.self_statuses = [{"status": "overcharged", "stacks": 1}]   # Empowered, by its engine id
	var u := _mech("Lancer", Die.single(boosted))
	var sk := _fight([u], [_foe(300), _foe(300)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	ms.assigned = false
	var bot := Policy.make(Policy.GREEDY, 1)
	var target: Foe = sk.targets_for_face(ms, boosted)[0]
	var with_grant := bot.self_grant_worth(sk, ms, boosted, target)
	assert_true(with_grant > 0.0, "Empowered laid on its own machine by the entry the die shows is priced (%s)" % str(with_grant))
	assert_true(bot.attack_score(sk, ms, boosted, target) > bot.attack_score(sk, ms, bare, target), "and the entry is worth more for it")
	assert_eq(bot._pricing_grant, 0, "the bot is out of the pricing once it has answered")
	assert_eq(bot.self_grant_worth(sk, ms, bare, target), 0.0, "an entry that lays nothing is worth none of it")


func test_the_bot_holds_rerolls_for_an_action_worth_its_price_and_buys_it() -> void:
	var p := _mech("Petrel", Die.of([_booster(), Face.attack(1, L)]))
	var a := _mech("A", Die.of([Face.attack(30, L), Face.attack(29, L)]))
	var sk := _fight([p, a], [_foe(900), _foe(900)])
	sk.mechs[0].face_index = 0
	sk.mechs[1].face_index = 1
	sk.rerolls_left = 3   # the price in hand, as a bank would leave it
	var bot := Policy.make(Policy.GREEDY, 1)
	assert_eq(bot._action_reserve(sk), 3, "the Booster showing, an ally's action worth its price: three kept from the looks")
	bot.play_round(sk)
	assert_true(sk.log.any(func(l: String) -> bool: return l.contains("spends 3 rerolls")), "the ally spent, the Booster bought its action: %s" % str(sk.log))


func test_the_bot_prices_rerolls_paid_mid_round_by_what_the_bank_carries() -> void:
	var p := _mech("Petrel", Die.of([_booster(), Face.attack(4, L)]))
	p.grant_passive(BANK)
	var a := _mech("A", Die.of([Face.attack(4, L), Face.attack(4, L)]))
	var sk := _fight([p, a], [_foe(900)])
	var rv := Policy.reroll_value(sk)
	assert_true(rv > 0.0, "a reroll is worth a share of the team's blow")
	sk.rerolls_left = 3
	assert_eq(Policy.bank_delta(sk, -3), 3.0 * rv, "three left and a bank of three: paying three gives up three banked")
	sk.rerolls_left = 6
	assert_eq(Policy.bank_delta(sk, -3), 0.0, "six left: the bank keeps three whatever is paid")
	assert_eq(Policy.bank_delta(sk, 2), 0.0, "and two more bring nothing past its cap")
	sk.rerolls_left = 1
	assert_eq(Policy.bank_delta(sk, 2), 2.0 * rv, "one left: a kill's two fill the bank")
	p.hull = 0
	assert_eq(Policy.bank_delta(sk, 2), 0.0, "no banker standing: a reroll mid-round is lost at the turn's end")


func test_the_bot_buys_no_action_worth_less_than_its_price() -> void:
	var p := _mech("Petrel", Die.of([_booster(), Face.attack(9, L)]))
	var a := _mech("A", Die.of([Face.attack(1, L), Face.attack(2, L)]))
	var sk := _fight([p, a], [_foe(900), _foe(900)])
	sk.mechs[0].face_index = 0
	sk.rerolls_left = 3   # the price in hand, so what is read is the worth and not the purse
	var bot := Policy.make(Policy.GREEDY, 1)
	assert_eq(bot._action_reserve(sk), 0, "a small die's action is worth less than three looks: nothing kept")
	bot.play_round(sk)
	assert_false(sk.log.any(func(l: String) -> bool: return l.contains("spends 3 rerolls")), "and none bought")


# ---------------------------------------------------------------- the validator

func test_the_validator_holds_the_petrels_fields_to_their_kinds() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	var base: Dictionary = db.components["twin_autoguns"].duplicate(true)
	base.erase("basic")   # a synthetic piece of its own tier, never a basic
	var cases := {
		"bad_regen": [{"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"], "regenerates": {"status": "regenerating", "stacks": 3}}, "regenerates"],
		"bad_self_kind": [{"kind": "buff", "status": "overcharged", "self_statuses": [{"status": "hardened"}]}, "self_statuses"],
		"bad_self_status": [{"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"], "self_statuses": [{"status": "phased"}]}, "self_statuses"],
		"bad_self_stacks": [{"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"], "self_statuses": [{"status": "hardened", "stacks": 0}]}, "self_statuses"],
		"bad_self_cap": [{"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"], "self_statuses": [{"status": "hardened", "stacks": 2, "cap": 1}]}, "self_statuses"],
		"bad_self_key": [{"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"], "self_statuses": [{"status": "hardened", "rounds": 2}]}, "self_statuses"],
		"bad_debuff_chain": [{"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure", "chain"]}, "chain"],
		"bad_price": [{"kind": "attack", "reach": "direct", "power": 2, "ally_action": {"rerolls": 3}}, "ally_action"],
		"bad_price_self": [{"kind": "buff", "team_rerolls": 1, "targets": "self", "ally_action": {"rerolls": 3}}, "ally_action"],
		"bad_roll": [{"kind": "attack", "reach": "direct", "power": 2, "rolls_target": true}, "rolls_target"],
		"bad_kill": [{"kind": "attack", "reach": "direct", "power": 2, "kill_rerolls": 0}, "kill_rerolls"],
	}
	for cid in cases.keys():
		var comp := base.duplicate(true)
		comp["face"] = cases[cid][0]
		comp["tier"] = 2
		db.components[cid] = comp
	var errs := db.validate()
	for cid in cases.keys():
		assert_true(errs.any(func(e: String) -> bool: return e.begins_with("component %s" % cid) and e.contains(str(cases[cid][1]))), "%s is refused" % cid)
	var good := base.duplicate(true)
	good["face"] = {"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure", "chain"], "chain": 3, "heat": 3,
		"self_statuses": [{"status": "hardened", "stacks": 1, "cap": 3}, {"status": "ward"}]}
	good["tier"] = 2
	db.components["good_lure"] = good
	for e in db.validate():
		assert_false(e.begins_with("component good_lure"), "a hot lure with Chain 3 that hardens itself up to 3 and wards itself passes: %s" % e)
	var grants := {"id": "g", "name": "G", "description": "", "effects": [
		{"trigger": "static", "effect": "self_status", "status": "phased", "value": 1},
		{"trigger": "static", "effect": "self_status", "status": "hardened", "value": 0},
		{"trigger": "static", "effect": "self_status", "status": "charged", "value": 2, "per_foe": "yes", "cap": 1}]}
	var gerrs: Array[String] = []
	db._validate_passive("passive g", grants, gerrs)
	assert_true(gerrs.any(func(e: String) -> bool: return e.contains("self_status lays one of")), "Phased, granted as the round ends by its own path, is no grant a spend lays: %s" % str(gerrs))
	assert_true(gerrs.any(func(e: String) -> bool: return e.contains("the stacks it lays")), "a grant of nothing is refused")
	assert_true(gerrs.any(func(e: String) -> bool: return e.contains("per_foe is true or false")), "per_foe is a switch")
	assert_true(gerrs.any(func(e: String) -> bool: return e.contains("cap is the most stacks")), "and a cap under the grant is refused")
	var fine: Array[String] = []
	db.components["test_lure"] = good.duplicate(true)   # the piece the grants are scoped to
	db._validate_passive("passive h", HARDEN, fine)
	db._validate_passive("passive c", CHARGE, fine)
	db._validate_passive("passive w", WARD, fine)
	assert_eq(fine, [] as Array[String], "Hardened for each foe and Charged 2 pass")
	var p := {"id": "p", "name": "P", "description": "", "effects": [{"trigger": "static", "effect": "shield_per_heat", "value": 1}, {"trigger": "on_heat_gain", "effect": "shield_per_heat", "value": 0}, {"trigger": "static", "effect": "bank_rerolls", "value": 0}]}
	var perrs: Array[String] = []
	db._validate_passive("passive p", p, perrs)
	assert_eq(perrs.filter(func(e: String) -> bool: return e.contains("shield_per_heat")).size() >= 2, true, "the hook off its trigger, and a hook of nothing, are refused: %s" % str(perrs))
	assert_true(perrs.any(func(e: String) -> bool: return e.contains("bank_rerolls")), "a bank of nothing is refused")
