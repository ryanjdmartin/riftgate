extends TestCase

## The Echidna's engines (Ryan's kit of 20 November), on a synthetic passive and pieces: a needle
## on every foe a strike of its weapons or equipment reaches, a stack a strike, or one a use on
## each foe where the passive asks for once a spend (the Echidna's own since 12 December: "just
## resolve apply 1 to targets hit, not 1 per hit"), and on every foe
## whose blow lands on it, a stack a blow whatever the blow dealt ("Striking a foe, or getting
## struck by one, grants that foe a stack"); a needled foe conducting Chain as a Shocked one does;
## the stack that brings a foe to the rule's count firing the bolt, the Chain's number on every
## conductor, that foe included ("targeted at nothing. So the foe that hit 3 stacks and procced it
## would take 2 by definition"), each an arc that lays nothing and spends no Shock, through each
## foe's Brittle, Barrier and armour, then the foe's stacks spent; a bolt from a foe the strike
## felled; a striker its own blow's bolt fells striking no more; a Ward turning the needles away;
## and the branches' tweaks (a bolt that leaves its foe a stack, a sap a stack, a weapon's add a
## stack on its target). The status is the engine's; the passive and its numbers are the test's.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword
const NEEDLE := "sonic_needle"
const NEEDLES := {"id": "test_needles", "name": "Test Needles", "description": "", "effects": [
	{"trigger": "on_attack", "effect": "lay_status", "value": NEEDLE, "stacks": 1},
	{"trigger": "on_struck", "effect": "lay_status", "value": NEEDLE, "stacks": 1},
	{"trigger": "static", "effect": "needles", "status": NEEDLE, "at": 3, "chain": 2}]}


func _mech(d: Die, steps: Array = [], shield: int = 10, hull: int = 100) -> Unit:
	var u := Unit.mech(0, "Echidna", Vector2i.ZERO)
	u.shield = shield
	u.shield_max = shield
	u.hull = hull
	u.hull_max = hull
	u.die = d
	u.grant_passive(NEEDLES)
	if not steps.is_empty():
		u.grant_passive({"id": "test_step", "name": "Test Step", "description": "", "effects": steps})
	return u


func _foe(hp: int = 30, atk: int = 0, armour: int = 0) -> Foe:
	var f := Foe.make("revenant", hp, atk)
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


func _needle(foe: Foe, n: int) -> void:
	Effects.stack(foe, Effects.STATUS[NEEDLE], Effects.SKIRMISH, "mech", n, Effects.DECAY_NONE)


func _status(foe: Foe, id: String) -> void:
	Effects.stack(foe, Effects.STATUS[id], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)


func test_a_strike_lays_a_needle_on_every_foe_it_reaches_a_stack_a_strike() -> void:
	var twin := Face.attack(1, L)
	twin.strikes = 2
	var spread := Face.attack(1, L, [K.CLEAVE])
	spread.cleave = 1
	var probe := Face.attack(0, I, [K.LURE])
	var u := _mech(Die.of([twin, spread, probe]))
	var a := _foe()
	var b := _foe()
	var c := _foe()
	var sk := _fight([u], [a, b, c])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_true(sk.assign(0, a), "two strikes at the first foe")
	assert_eq(Effects.stacks_of(a, NEEDLE), 2, "a needle a strike")
	ms.assigned = false
	ms.face_index = 1
	assert_true(sk.assign(0, b), "a spread at the middle foe")
	assert_eq([Effects.stacks_of(a, NEEDLE), Effects.stacks_of(b, NEEDLE), Effects.stacks_of(c, NEEDLE)], [0, 1, 1], "a needle on every foe the strike reaches, the third on the first firing its bolt")
	assert_false("\n".join(sk.log).contains("needles's"), "the bolt is told as its Frame's Chain")
	ms.assigned = false
	ms.face_index = 2
	assert_true(sk.assign(0, c), "equipment at the last")
	assert_eq(Effects.stacks_of(c, NEEDLE), 2, "equipment's strike lays one too")


## Once a spend (Ryan, 12 December, of the Echidna: "just resolve apply 1 to targets hit, not 1 per
## hit"): a use of three strikes lays one needle in its target, and a spread one in each foe it
## reaches. The passive is the test's.
func test_a_needle_asked_once_a_spend_lays_one_a_use_on_each_foe_it_reaches() -> void:
	var triple := Face.attack(1, L)
	triple.strikes = 3
	var spread := Face.attack(1, L, [K.CLEAVE])
	spread.cleave = 1
	var u := Unit.mech(0, "Echidna", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of([triple, spread])
	u.grant_passive({"id": "test_needles_once", "name": "Test Needles", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "lay_status", "value": NEEDLE, "stacks": 1, "once": "spend"},
		{"trigger": "on_struck", "effect": "lay_status", "value": NEEDLE, "stacks": 1},
		{"trigger": "static", "effect": "needles", "status": NEEDLE, "at": 3, "chain": 2}]})
	var a := _foe()
	var b := _foe()
	var c := _foe()
	var sk := _fight([u], [a, b, c])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_true(sk.assign(0, a), "three strikes at the first foe")
	assert_eq(Effects.stacks_of(a, NEEDLE), 1, "one needle a use, however many its strikes")
	assert_eq(a.hp, 27, "and no bolt: the three strikes landed and nothing more")
	ms.assigned = false
	ms.face_index = 1
	assert_true(sk.assign(0, b), "a spread at the middle foe")
	assert_eq([Effects.stacks_of(a, NEEDLE), Effects.stacks_of(b, NEEDLE), Effects.stacks_of(c, NEEDLE)], [2, 1, 1], "one in each foe the use reaches")
	assert_eq(Effects.laid_statuses(u, triple, a)[0][4], true, "the lay says it is once a spend, as the bot reads it")


func test_a_blow_on_it_lays_a_needle_on_its_striker_whatever_it_dealt() -> void:
	var u := _mech(Die.single(Face.blank()))
	var foe := _foe(30, 2)
	foe.action["strikes"] = 2
	var sk := _fight([u], [foe])
	_status_mech(u, "barrier")
	sk.end_round()
	assert_eq(Effects.stacks_of(foe, NEEDLE), 2, "a needle a blow, the one its Barrier took whole among them")
	assert_eq(u.shield, 8, "the second blow on the shield")


## A foe's debuff move is a rider-only hit (the rules), so it lays the needle a blow does: once a
## machine a move, a Ward turning its debuff away or not, and noted with the move it answers.
func test_a_debuff_move_on_it_lays_a_needle_on_its_caster() -> void:
	var u := _mech(Die.single(Face.blank()))
	var foe := _foe(30, 2)
	var sk := _fight([u], [foe])
	foe.action = {"id": "stoke", "name": "Stoke", "kind": "debuff", "effect": "ablate", "value": 1, "text": ""}
	foe.target = sk.mechs[0]
	assert_true(foe.debuff_hits(u), "the forecast reads the move as a hit on it")
	sk.end_round()
	assert_eq(Effects.stacks_of(foe, NEEDLE), 1, "a needle on the foe whose debuff hit it")
	assert_eq(sk.turn_needles.size(), 1, "noted for the screen")
	if sk.turn_needles.size() == 1:
		assert_eq(int(sk.turn_needles[0]["seq"]), int(sk.turn_specials[0]["seq"]), "with the move it answers")


func test_a_debuff_move_at_every_machine_lays_a_needle_once_and_a_turned_one_still_hits() -> void:
	var u := _mech(Die.single(Face.blank()))
	var foe := _foe(30, 2)
	var sk := _fight([u], [foe])
	_status_mech(u, "ward")
	foe.action = {"id": "erupt", "name": "Erupt", "kind": "debuff", "effect": "scorch_all", "value": 1, "text": "", "also": [{"effect": "sap_all", "value": 1}]}
	foe.target = null
	sk.end_round()
	assert_eq(Effects.stacks_of(foe, NEEDLE), 1, "one needle for the move, its two steps one hit, the Ward's turning aside")


func test_a_blows_commit_purge_is_no_hit_of_its_own() -> void:
	var u := _mech(Die.single(Face.blank()))
	var foe := _foe(30, 2)
	var sk := _fight([u], [foe])
	foe.action = {"id": "maw", "name": "Maw", "kind": "attack", "text": "", "before": [{"effect": "dispel", "value": 1}]}
	foe.target = sk.mechs[0]
	sk.end_round()
	assert_eq(Effects.stacks_of(foe, NEEDLE), 1, "the blow's needle alone")


func _status_mech(u: Unit, id: String) -> void:
	Effects.stack(u, Effects.STATUS[id], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)


func test_a_needled_foe_conducts_chain() -> void:
	var arc := Face.attack(3, L, [K.CHAIN])
	arc.chain = 2
	var u := _mech(Die.single(arc))
	var a := _foe()
	var b := _foe()
	var c := _foe()
	var sk := _fight([u], [a, b, c])
	_needle(b, 1)
	assert_eq(Array(sk.conducting_foes(null)), [b], "a needle conducts")
	assert_eq(Array(sk.conductors(arc, a)), [b], "so Chain arcs to it")
	assert_true(sk.assign(0, a), "the Chain gun at the first foe")
	assert_eq([a.hp, b.hp, c.hp], [27, 28, 30], "the arc on the needled foe, nothing on the plain one")
	assert_eq(Effects.stacks_of(b, NEEDLE), 1, "an arc lays no needle")


func test_the_third_needle_fires_chain_2_on_every_conductor_its_own_foe_included() -> void:
	var u := _mech(Die.single(Face.attack(1, L)))
	var a := _foe()
	var b := _foe()
	var c := _foe()
	var d := _foe()
	var sk := _fight([u], [a, b, c, d])
	_needle(a, 2)
	_needle(b, 1)
	_status(c, "shocked")
	assert_true(sk.assign(0, a), "a strike lays the third needle")
	assert_eq([a.hp, b.hp, c.hp, d.hp], [27, 28, 28, 30], "the bolt's 2 on every conductor, the foe it fired from among them")
	assert_eq(Effects.stacks_of(a, NEEDLE), 0, "every stack on that foe consumed")
	assert_eq(Effects.stacks_of(b, NEEDLE), 1, "the others' stand, and an arc lays none")
	assert_true(Effects.has(c, "shocked"), "no strike aimed at a conductor: its Shock stands")


func test_the_bolt_pings_past_brittle_a_barrier_and_armour() -> void:
	var u := _mech(Die.single(Face.attack(0, I, [K.LURE])))
	var a := _foe()
	var brittle := _foe()
	var barred := _foe()
	var plated := _foe(30, 0, 1)
	var sk := _fight([u], [a, brittle, barred, plated])
	_needle(a, 2)
	for f in [brittle, barred, plated]:
		_needle(f, 1)
	_status(brittle, "brittled")
	_status(barred, "barrier")
	assert_true(sk.assign(0, a), "equipment lays the third needle")
	assert_eq([a.hp, brittle.hp, barred.hp, plated.hp], [28, 28, 28, 28], "Chain's 2 HP on each conductor, its foe included: no Brittle adds, no Barrier or armour takes it")
	assert_true(Effects.has(barred, "barrier"), "the Barrier stands: the ping is no blow")


func test_two_needles_on_a_foe_at_two_fire_once_and_leave_one() -> void:
	var twin := Face.attack(1, L)
	twin.strikes = 2
	var u := _mech(Die.single(twin))
	var a := _foe()
	var sk := _fight([u], [a])
	_needle(a, 2)
	assert_true(sk.assign(0, a), "two strikes on a foe at two")
	assert_eq(a.hp, 30 - 2 - 2, "the two strikes and one bolt")
	assert_eq(Effects.stacks_of(a, NEEDLE), 1, "a stack at a time: the bolt at the third, the fourth left")


func test_a_foe_the_strike_fells_fires_its_bolt_all_the_same() -> void:
	var u := _mech(Die.single(Face.attack(3, L)))
	var a := _foe(2)
	var b := _foe()
	var sk := _fight([u], [a, b])
	_needle(a, 2)
	_needle(b, 1)
	assert_true(sk.assign(0, a), "the strike fells the foe at two")
	assert_false(a.alive(), "it falls")
	assert_eq(b.hp, 28, "and its third needle's bolt still arcs to the other conductor")


func test_a_striker_its_own_blows_bolt_fells_strikes_no_more() -> void:
	var u := _mech(Die.single(Face.blank()))
	var foe := _foe(2, 3)
	foe.action["strikes"] = 2
	var sk := _fight([u], [foe])
	_needle(foe, 2)
	sk.end_round()
	assert_false(foe.alive(), "its first blow's needle fired the bolt on it, and it fell")
	assert_eq(u.shield, 7, "its second blow never landed")
	# A blow at every machine stops at the machine whose needle felled it.
	var first := _mech(Die.single(Face.blank()))
	var next := Unit.mech(1, "B", Vector2i.ZERO)
	next.die = Die.single(Face.blank())
	var whole := next.shield + next.hull
	var storm := _foe(2, 3)
	storm.action["keywords"] = ["all"]
	var s2 := _fight([first, next], [storm])
	_needle(storm, 2)
	s2.end_round()
	assert_false(storm.alive(), "its blow on the first brought the bolt")
	assert_eq([first.shield, next.shield + next.hull], [7, whole], "and it never reached the second")


func test_a_wreck_lays_no_needle() -> void:
	var u := _mech(Die.single(Face.blank()), [], 0, 2)
	var foe := _foe(30, 5)
	var sk := _fight([u], [foe])
	sk.end_round()
	assert_false(sk.mechs[0].alive(), "the blow wrecks it")
	assert_eq(Effects.stacks_of(foe, NEEDLE), 0, "and a wreck lays nothing")


func test_a_ward_turns_the_needles_away_and_a_cleanse_counts_them() -> void:
	var u := _mech(Die.single(Face.attack(1, L)))
	var a := _foe()
	var b := _foe()
	var sk := _fight([u], [a, b])
	_status(a, "ward")
	assert_true(sk.assign(0, a), "a strike on a Warded foe")
	assert_eq(Effects.stacks_of(a, NEEDLE), 0, "its Ward turns the needle away")
	_needle(b, 1)
	assert_eq(Effects.team_marks(b), 1, "a team's mark, which a foe's cleanse takes")


func test_a_bolt_that_leaves_a_stack_fires_again_two_needles_on() -> void:
	var u := _mech(Die.single(Face.attack(0, I, [K.LURE])), [{"trigger": "static", "effect": "needles", "keeps": 1}])
	var a := _foe()
	var sk := _fight([u], [a])
	_needle(a, 2)
	assert_true(sk.assign(0, a), "the third needle")
	assert_eq([a.hp, Effects.stacks_of(a, NEEDLE)], [28, 1], "the bolt, and its stacks down to one")
	sk._close_lays(_lays_of(sk, a, NEEDLE, 1))
	assert_eq([a.hp, Effects.stacks_of(a, NEEDLE)], [28, 2], "the next needle short of the count")
	sk._close_lays(_lays_of(sk, a, NEEDLE, 1))
	assert_eq([a.hp, Effects.stacks_of(a, NEEDLE)], [26, 1], "and the one after fires it again")


func test_a_sapping_needle_takes_its_number_off_the_foes_blow_a_stack() -> void:
	var u := _mech(Die.single(Face.blank()), [{"trigger": "static", "effect": "needles", "sap": 1}])
	var foe := _foe(30, 5)
	var sk := _fight([u], [foe])
	var whole := sk.foe_blow(foe)
	sk._close_lays(_lays_of(sk, foe, NEEDLE, 2))
	assert_eq(sk.foe_blow(foe), whole - 2, "a point off its blow for each needle")
	sk._close_lays(_lays_of(sk, foe, NEEDLE, 1))
	assert_eq(sk.foe_blow(foe), whole, "and the bolt's spent needles take their sap with them")


func test_a_weapons_add_a_stack_on_its_target_reads_the_needles() -> void:
	var gun := Face.attack(3, L)
	var u := _mech(Die.single(gun), [{"trigger": "on_attack", "effect": "add_damage", "value": 1, "per_target": NEEDLE, "when": "weapon"}])
	var foe := _foe()
	var plain := _foe()
	_fight([u], [foe, plain])
	_needle(foe, 2)
	assert_eq(int(Effects.attack(u, gun, 3, 0, foe)["damage"]), 5, "+1 for each needle in the foe it is aimed at")
	assert_eq(int(Effects.attack(u, gun, 3, 0, plain)["damage"]), 3, "nothing on a foe without one")


func test_a_needle_with_no_machine_to_fire_it_lands_as_any_status() -> void:
	var gun := Face.attack(1, L)
	var plain := Unit.mech(0, "Plain", Vector2i.ZERO)
	plain.shield = 10
	plain.shield_max = 10
	plain.hull = 100
	plain.hull_max = 100
	plain.die = Die.single(gun)
	var a := _foe()
	var sk := _fight([plain], [a])
	_needle(a, 2)
	sk._close_lays(_lays_of(sk, a, NEEDLE, 1))
	assert_eq([a.hp, Effects.stacks_of(a, NEEDLE)], [30, 3], "no rule in the fight, no bolt")


func test_the_bot_prices_the_bolt_a_needle_brings() -> void:
	var u := _mech(Die.single(Face.attack(0, I, [K.LURE])))
	var a := _foe()
	var b := _foe()
	var sk := _fight([u], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	var bot := Policy.new()
	_needle(b, 1)
	var short := bot.needle_worth(sk, ms, a, 1, a.hp)
	_needle(a, 2)
	var brings := bot.needle_worth(sk, ms, a, 1, a.hp)
	assert_true(brings > short, "the needle that fires the bolt is worth more than one short of it")
	assert_eq(Policy.needle_bolts(2, 2, 3, 0), [1, 1], "two on a foe at two: one bolt, one left")
	assert_eq(Policy.needle_bolts(2, 2, 3, 1), [1, 2], "a bolt that leaves one: the first fires it, the second stands")
	assert_eq(Policy.needle_bolts(2, 3, 3, 1), [2, 1], "and every second needle after fires it again")


func test_the_bot_prices_the_needle_a_lured_debuff_caster_brings() -> void:
	var lure := Face.attack(0, I, [K.LURE])
	var u := _mech(Die.single(lure))
	var other := Unit.mech(1, "Other", Vector2i.ZERO)
	other.die = Die.single(Face.blank())
	var foe := _foe(30, 2)
	var sk := _fight([u, other], [foe])
	foe.action = {"id": "hush", "name": "Hush", "kind": "debuff", "effect": "jam", "text": ""}
	foe.target = sk.mechs[1]
	var bot := Policy.new()
	assert_true(bot.lured_needles(sk, sk.mechs[0], lure, [foe]) > 0.0, "a debuff caster turned onto it brings a needle")
	foe.action = {"id": "knit", "name": "Knit", "kind": "defend", "effect": "regenerate", "value": 1, "text": ""}
	assert_eq(bot.lured_needles(sk, sk.mechs[0], lure, [foe]), 0.0, "a move that lands on no machine brings none")


func test_chain_strikes_a_needled_target_too() -> void:
	# Chain strikes every conductor (Ryan, 21 November: "Any conductor"): a needle in its own target
	# stays through the strike, so the arc strikes it as well.
	var arc := Face.attack(3, L, [K.CHAIN])
	arc.chain = 2
	var u := _mech(Die.single(arc))
	var a := _foe()
	var b := _foe()
	var sk := _fight([u], [a, b])
	_needle(a, 1)
	assert_eq(Array(sk.conductors(arc, a)), [a], "its needled target conducts its own arc")
	assert_true(sk.assign(0, a), "the Chain gun at the needled foe")
	assert_eq(a.hp, 30 - 3 - 2, "the strike, then the arc")
	assert_eq(b.hp, 30, "and nothing on a foe that conducts nothing")


## The needles and Phased's rule (Ryan, 19 November: "Phased: Cannot be targeted, damaged, or
## affected in any way by non-phased units"). The bolt is the Echidna's, since it fires it (Ryan,
## 27 November: "worded in the Echidna passive as "the echidna fires" so that should be the
## source"): from an Echidna that is not Phased it passes a Phased conductor by, and from a Phased
## one it pings every conductor, whatever the foe it fires in. A Phased machine's needles are
## needles still, its rule firing the bolt. And what a machine lays on its striker is the
## machine's to land: a Phased striker takes no needle from a machine that is not Phased.
func test_a_needles_bolt_is_the_echidnas_and_a_phased_striker_takes_a_phased_machines_needle_alone() -> void:
	for faded in [false, true]:   # the Echidna
		for held in [false, true]:   # the foe its bolt fires in
			var u := _mech(Die.single(Face.attack(1, I)))
			var a := _foe()
			var plain := _foe()
			var ghost := _foe()
			var sk := _fight([u], [a, plain, ghost])
			Effects.grant_for_rounds(ghost, Effects.STATUS["phased"], "test", sk.round)
			if faded:
				Effects.grant_for_rounds(u, Effects.STATUS["phased"], "test", sk.round)
			if held:
				Effects.grant_for_rounds(a, Effects.STATUS["phased"], "test", sk.round)
			_needle(a, 2)
			_needle(plain, 1)
			_needle(ghost, 1)
			var who := "%s, in %s" % ["a Phased Echidna" if faded else "an Echidna that is not Phased", "a Phased foe" if held else "a foe that is not Phased"]
			var rule := Effects.needle_rule(u)
			var bolt := Policy.new().bolt_worth(sk, sk.mechs[0], rule, a, a.hp)
			if faded or not held:
				assert_true(is_equal_approx(bolt, 6.0 if faded else 4.0), "the bot prices the bolt on the conductors the Echidna reaches (%s: %s)" % [who, bolt])
				assert_true(sk.assign(0, a), "it lays the third needle (%s)" % who)
				assert_eq(Effects.stacks_of(a, NEEDLE), 0, "and its rule fires the bolt (%s)" % who)
				assert_eq([a.hp, plain.hp, ghost.hp], [30 - 1 - 2, 28, 28 if faded else 30], "the bolt of %s: the foe it fires in, the conductor that is not Phased, and the Phased one" % who)
				continue
			# An Echidna that is not Phased lays no needle on a Phased foe (its strike finds no such
			# target; a blow struck back, below), so none of its bolts fires in one. Fired there all the
			# same, it is the Echidna's still: the foe it fires in is passed by with the other Phased one.
			assert_true(is_equal_approx(bolt, 2.0), "the bot prices such a bolt on the one conductor that Echidna reaches (%s: %s)" % [who, bolt])
			assert_false(sk.assign(0, a), "it has no strike at a Phased foe (%s)" % who)
			_needle(a, 1)
			sk._needle_bolt(sk.mechs[0], a, rule)
			assert_eq(Effects.stacks_of(a, NEEDLE), 0, "a bolt fired there spends its foe's stacks (%s)" % who)
			assert_eq([a.hp, plain.hp, ghost.hp], [30, 28, 30], "and reaches what its Echidna reaches, never what its foe does (%s)" % who)
	for faded in [false, true]:
		var u := _mech(Die.single(Face.blank()))
		var striker := _foe(30, 3)
		var sk := _fight([u], [striker])
		Effects.grant_for_rounds(striker, Effects.STATUS["phased"], "test", sk.round)
		if faded:
			Effects.grant_for_rounds(u, Effects.STATUS["phased"], "test", sk.round)
		sk.end_round()
		assert_eq(u.shield, 7, "the Phased foe's blow lands on the machine, Phased or not")
		assert_eq(Effects.stacks_of(striker, NEEDLE), 1 if faded else 0, "and it takes the needle of a struck machine only where that machine is Phased too")


## A mark laid as every source lays one (Skirmish._lay), its line and its count closed.
static func _lays_of(sk: Skirmish, foe: Foe, sid: String, n: int) -> Skirmish.Lays:
	var lays := Skirmish.Lays.new()
	sk._lay(foe, sid, n, lays)
	return lays


## The spines in the needle's lay (Ryan, 2 December: "is there a way to actually incorporate the
## spines into when it applies Sonic Needle"): each needle a spend lays is a blow of its own beat for
## the screen, after everything the use landed, which takes nothing, naming the machine whose bristle
## flies it and the stacks it brings; the bolt its third fires is a blow on every conductor a beat
## after it, naming the bristle, the foe it fired in and what it left there; and the needle that
## fired it carries the pings and what it left.
func test_a_spends_needles_and_their_bolt_are_blows_of_their_own_for_the_screen() -> void:
	var u := _mech(Die.single(Face.attack(1, L)))
	var a := _foe()
	var b := _foe()
	var sk := _fight([u], [a, b])
	_needle(a, 2)
	_needle(b, 1)
	assert_true(sk.assign(0, a), "a strike lays the third needle")
	var kinds: Array = sk.spend_blows.map(func(x: Dictionary) -> String: return "%s@%d" % [str(x["kind"]), int(x["strike"])])
	assert_eq(kinds, ["strike@0", "needle@1", "bolt@2", "bolt@2"], "the strike, its needle a beat on, the bolt a beat past that on both conductors")
	if kinds.size() != 4:
		return
	var needle: Dictionary = sk.spend_blows[1]
	assert_eq([needle["foe"], int(needle["by"]), str(needle["status"]), int(needle["after"]), int(needle["taken"]), bool(needle["weapon"])], [a, 0, NEEDLE, 3, 0, false], "the needle: its foe, the bristle it leaves, the stacks it brings, nothing taken, no weapon's")
	assert_eq(int(needle["left"]), 0, "and what its bolt left on that foe")
	assert_eq(needle["bolt"], [[a, 2, 27], [b, 2, 28]], "and every conductor its bolt pinged, with what each lost and had after")
	for k in [2, 3]:
		var bolt: Dictionary = sk.spend_blows[k]
		assert_eq([int(bolt["by"]), str(bolt["status"]), bolt["from"], int(bolt["left"]), int(bolt["taken"])], [0, NEEDLE, a, 0, 2], "a bolt's ping names the bristle, the foe it fired in and what it left there")
	assert_eq([sk.spend_blows[2]["foe"], sk.spend_blows[3]["foe"]], [a, b], "one on each conductor")


## And the needles a struck Echidna answers blows with are noted for the foes' turn's replay, each
## with the blow it answers (its turn_events seq), the stacks it brings and the bolt it fires: what
## it left and every conductor it pinged.
func test_a_struck_echidnas_needles_are_noted_with_the_blows_they_answer() -> void:
	var u := _mech(Die.single(Face.blank()))
	var foe := _foe(30, 2)
	foe.action["strikes"] = 2
	var sk := _fight([u], [foe])
	_needle(foe, 1)
	sk.end_round()
	assert_eq(sk.turn_events.size(), 2, "two blows")
	assert_eq(sk.turn_needles.size(), 2, "a needle answering each")
	if sk.turn_events.size() != 2 or sk.turn_needles.size() != 2:
		return
	var first: Dictionary = sk.turn_needles[0]
	var second: Dictionary = sk.turn_needles[1]
	assert_eq([int(first["seq"]), int(second["seq"])], [int(sk.turn_events[0]["seq"]), int(sk.turn_events[1]["seq"])], "each with the blow it answers")
	assert_eq([first["foe"], int(first["mech"]), str(first["status"]), int(first["after"]), int(first["left"])], [foe, 0, NEEDLE, 2, -1], "the first brings its striker's second stack and fires nothing")
	assert_eq([int(second["after"]), int(second["left"]), second["bolt"]], [3, 0, [[foe, 2, 28]]], "the second its third, and the bolt it fires spends them, pinging the striker")
	assert_eq(foe.hp, 28, "the bolt's 2")
	assert_true(sk.spend_blows.filter(func(x: Dictionary) -> bool: return str(x["kind"]) in ["needle", "bolt"]).is_empty(), "the foes' turn notes no spend's blow")


## The Echidna's needles fly from its beads (its sidecar's emitters, MechRig.emit): the banks taking
## turns from the front back, every bead a part a glow lights, the status one the engine knows; its
## rig hands them out in that turn, round again after the last, each flaring as it goes, and a status
## its model names no part for leaves from none. Every model's emitters name engine statuses.
func test_the_echidnas_needles_leave_its_beads_in_turn() -> void:
	var side := MechRig.load_sidecar("echidna")
	var beads: Array = (side.get("emitters", {}) as Dictionary).get(NEEDLE, [])
	assert_eq(beads, ["needle_l1", "needle_r1", "needle_l2", "needle_r2", "needle_l3", "needle_r3", "needle_l4", "needle_r4", "needle_l5", "needle_r5"], "the banks taking turns, front to back")
	for p in beads:
		assert_true((side.get("glow_parts", []) as Array).has(p), "%s is lit" % p)
	for f in DirAccess.get_files_at("res://art/models"):
		if not f.ends_with(".rig.json"):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://art/models/" + f))
		if d is Dictionary:
			for sid in (d.get("emitters", {}) as Dictionary).keys():
				assert_true(Effects.STATUS.has(sid), "%s's parts leave for %s, a status the engine knows" % [f, sid])
	var view := MechView3D.make("echidna", "minerva", "clean", "", MechView3D.YAW_FRONT, Vector2i(64, 64), false, {}, [])
	var rig: MechRig = view.rig
	var order: Array = []
	for k in range(beads.size() + 1):
		order.append(rig.emit(NEEDLE))
	assert_eq(order, beads + [beads[0]], "the rig hands them out in turn, round again after the last")
	var mats := rig._lit_materials(str(beads[0]))
	assert_false(mats.is_empty(), "the bead has a light to raise")
	if not mats.is_empty():
		var rest := MechRig._rest_of(mats[0])
		rig.tick(MechRig.FLASH_UP + 0.02)
		assert_true((mats[0] as StandardMaterial3D).emission_energy_multiplier > rest * 2.0, "and it flares as its needle leaves")
	assert_eq(rig.emit_all(NEEDLE), beads, "the bolt flares the whole bristle")
	assert_eq(rig.emit("paradox"), "", "a status its model names no part for leaves from none")
	view.free()
