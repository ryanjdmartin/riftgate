extends TestCase

## The Puffin's engines (Ryan, 11 November: "it MOVES heat around. Using an equipment on an ally
## moves some of its heat to the Puffin. A locked piece can transfer the Puffins heat to another
## unit along with a buff based on heat moved"; "just allies"; 19 November: "I think 4 for the
## Puffin. We can try empowered for 2"; 5 December: "Move Heat from the Puffin to the target until
## the target has 75% heat (rounded down)", 60 since the 7th), on synthetic passives and entries:
## the pull equipment spent on an ally fires, taking up to its number of the ally's heat onto the
## spender, or all of it; the dump that fills an ally to its share of its maximum for a stack of its
## status for every step passed, the rest staying; the Heatsink's even split over every other
## Frame; the burn's share; Maximum Overdrive's Ablate on the next weapon's target; the bot's reads.

const L := Face.Reach.DIRECT

## The pull's shape: equipment spent on an ally takes up to 4 of its heat.
const PULL := {"id": "pull", "name": "Pull", "description": "", "effects": [
	{"trigger": "on_buff_granted", "effect": "pull_heat", "value": 4}]}


func _mech(name: String, d: Die, heat_max: int = 12, hull: int = 100) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = 6
	u.shield_max = 6
	u.hull = hull
	u.hull_max = hull
	u.heat_max = heat_max
	u.die = d
	return u


func _fight(units: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1, 4)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


## A buff for itself or an ally: Empowered 1.
func _coil() -> Face:
	return Face.from_dict({"kind": "buff", "status": "overcharged", "stacks": 1})


## The dump's shape: the spender's heat to one ally until it holds 60% of its maximum, Empowered 1
## for every 2 passed.
func _dump() -> Face:
	return Face.from_dict({"kind": "buff", "status": "overcharged", "targets": "ally", "passes_heat": true, "heat_per_stack": 2, "pass_to_pct": 60})


## The Heatsink's split, its shape: the spender's heat split evenly over every other Frame, each share held to
## 60% of that Frame's maximum, Empowered 1 for every 2 a Frame takes.
func _pump() -> Face:
	return Face.from_dict({"kind": "buff", "status": "overcharged", "targets": "every_other_ally", "passes_heat": true, "heat_per_stack": 2, "pass_to_pct": 60})


func test_equipment_on_an_ally_takes_up_to_the_pulls_number_of_its_heat() -> void:
	var u := _mech("Puffin", Die.single(_coil()))
	u.grant_passive(PULL)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)))
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	sk.mechs[1].heat = 7
	sk.mechs[0].heat = 2
	assert_true(sk.assign(0, sk.mechs[1]), "the buff on the ally")
	assert_eq([sk.mechs[1].heat, sk.mechs[0].heat], [3, 6], "4 of the ally's 7 onto the spender's 2")
	assert_eq(Effects.stacks_of(ally, "overcharged"), 1, "and the buff landed as ever")
	assert_true(sk.log.any(func(l: String) -> bool: return l.contains("Puffin takes 4 Heat off Ally")), "the log says so")
	assert_eq(Effects.granted_pull(u), 4, "the bot and the readout read its number")
	assert_eq(Effects.effect_text(PULL["effects"][0]), "an ally this machine spends equipment on: takes up to 4 of its heat onto this machine", "reads as a sentence")


func test_the_pull_takes_what_the_ally_has_and_never_fires_on_itself_or_a_weapon() -> void:
	var u := _mech("Puffin", Die.of([_coil(), Face.attack(3, L, [], 3)]))
	u.grant_passive(PULL)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)))
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	sk.mechs[1].heat = 2
	sk.mechs[0].face_index = 0
	assert_true(sk.assign(0, sk.mechs[1]), "the buff on a cool ally")
	assert_eq([sk.mechs[1].heat, sk.mechs[0].heat], [0, 2], "the 2 it carries, no more")
	sk.end_round()
	sk.start_round()
	sk.mechs[0].heat = 5
	sk.mechs[0].face_index = 0
	assert_true(sk.assign(0, sk.mechs[0]), "the buff on itself")
	assert_eq(sk.mechs[0].heat, 5, "no ally, no pull")
	sk.end_round()
	sk.start_round()
	sk.mechs[1].heat = 9
	sk.mechs[0].heat = 0
	sk.mechs[0].face_index = 1
	assert_true(sk.assign(0, sk.front[0]), "a weapon at a foe")
	assert_eq([sk.mechs[1].heat, sk.mechs[0].heat], [9, 3], "a weapon pulls nothing: only its own heat")


func test_a_pull_may_take_the_spender_past_its_maximum_and_it_burns() -> void:
	var u := _mech("Puffin", Die.single(_coil()), 12)
	u.grant_passive(PULL)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)), 12)
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	sk.mechs[0].heat = 10
	sk.mechs[1].heat = 15
	assert_true(sk.assign(0, sk.mechs[1]), "the buff on an overheating ally")
	assert_eq([sk.mechs[1].heat, sk.mechs[0].heat], [11, 14], "its overheat taken first, the spender past its own maximum")
	var hull := u.hull
	sk.end_round()
	assert_eq(hull - u.hull, 2, "the spender burns its 2 past the maximum as the turn ends")


func test_the_dump_fills_the_ally_to_its_share_and_the_rest_stays() -> void:
	var u := _mech("Puffin", Die.single(_dump()), 18)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)), 12)
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = 9
	sk.mechs[1].heat = 1
	assert_eq(sk.heat_passed(ms, sk.mechs[1], ms.face()), 6, "60% of 12 is 7, rounded down: 6 more on the ally's 1")
	assert_eq(sk.shown_face(ms, ms.face()).buff_stacks, 3, "the die shows what the heat it would pass grants now: 3 for 6")
	assert_eq(sk.pass_preview(ms, ms.face()), {"heat": 6, "stacks": 3}, "the readout's preview, the most a Frame could take")
	assert_eq(sk.machine_targets_for(ms, ms.face()).has(ms), false, "an ally only, never itself")
	assert_true(sk.assign(0, sk.mechs[1]), "the dump on the ally")
	assert_eq([ms.heat, sk.mechs[1].heat], [3, 7], "6 passed, the ally at its share, 3 staying on the spender")
	assert_eq(Effects.stacks_of(ally, "overcharged"), 3, "Empowered 1 for every 2 passed")
	assert_true(sk.log.any(func(l: String) -> bool: return l.contains("Puffin passes 6 Heat to Ally")), "the log says so")
	var said := _dump().describe()
	assert_true(said.contains("Resolve: Move Heat from this Frame to the target until the target has 60% of Max Heat, rounded down."), "its text says how far it fills: %s" % said)
	assert_true(said.contains("Resolve: The target gains 1 Empowered per 2 Heat moved."), "and the stacks that makes: %s" % said)
	var back := Face.from_dict(_dump().to_dict())
	assert_eq([back.passes_heat, back.heat_per_stack, back.pass_to_pct], [true, 2, 60], "the rule survives the save")


func test_the_dump_passes_its_overheat_and_none_to_an_ally_at_its_share() -> void:
	var u := _mech("Puffin", Die.single(_dump()), 18)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)), 12)
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = 20
	assert_true(sk.assign(0, sk.mechs[1]), "the dump of an overheating spender on a cold ally")
	assert_eq([ms.heat, sk.mechs[1].heat], [13, 7], "7 passed, its overheat first: the spender under its maximum, the ally at its share and never past its own")
	assert_eq(Effects.stacks_of(ally, "overcharged"), 3, "3 for 7")
	sk.end_round()
	sk.start_round()
	ms.heat = 10
	sk.mechs[1].heat = 8
	var had := Effects.stacks_of(ally, "overcharged")
	assert_eq(sk.heat_passed(ms, sk.mechs[1], ms.face()), 0, "an ally past its share takes none")
	assert_eq(sk.pass_preview(ms, ms.face()), {"heat": 0, "stacks": 0}, "and the die shows none")
	assert_true(sk.assign(0, sk.mechs[1]), "the dump spent all the same")
	assert_eq([ms.heat, sk.mechs[1].heat], [10, 8], "nothing moves")
	assert_eq(Effects.stacks_of(ally, "overcharged"), had, "and nothing more is granted")


func test_the_dump_pulls_nothing_and_too_little_heat_grants_nothing() -> void:
	var u := _mech("Puffin", Die.single(_dump()))
	u.grant_passive(PULL)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)))
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	sk.mechs[0].heat = 1
	sk.mechs[1].heat = 6
	assert_true(sk.assign(0, sk.mechs[1]), "the dump of 1")
	assert_eq([sk.mechs[0].heat, sk.mechs[1].heat], [0, 7], "its heat goes the other way: no pull rides it")
	assert_eq(Effects.stacks_of(ally, "overcharged"), 0, "1 heat makes no stack")


func test_the_heat_passed_answers_the_allys_heat_gain() -> void:
	var u := _mech("Puffin", Die.single(_dump()))
	var petrel := _mech("Petrel", Die.single(Face.attack(3, L)))
	petrel.grant_passive({"id": "gen", "name": "Gen", "description": "", "effects": [
		{"trigger": "on_heat_gain", "effect": "shield_per_heat", "value": 1}]})
	petrel.shield_max = 20
	var sk := _fight([u, petrel], [Foe.make("revenant", 50, 0)])
	petrel.shield = 4
	sk.mechs[0].heat = 6
	assert_true(sk.assign(0, sk.mechs[1]), "the dump on a machine that turns heat to shield")
	assert_eq(petrel.shield, 10, "a point of shield for each of the 6 it gained")


func test_the_bot_reads_the_pull_and_the_dump() -> void:
	var u := _mech("Puffin", Die.of([_coil(), _dump()]))
	u.grant_passive(PULL)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)))
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 3)])
	var ms: Skirmish.MechState = sk.mechs[0]
	var bot := Policy.make(Policy.GREEDY, 1)
	sk.mechs[1].heat = 8
	assert_true(bot.pull_score(sk, ms, sk.mechs[1]) > 0.0, "cooling a hot ally under its own maximum is worth something")
	assert_eq(bot.pull_score(sk, ms, ms), 0.0, "on itself, nothing")
	ms.heat = 10
	assert_true(bot.pull_score(sk, ms, sk.mechs[1]) < bot.vent_score(sk, sk.mechs[1], 4), "a pull that takes the spender past its maximum costs its burn")
	ms.heat = 8
	sk.mechs[1].heat = 0
	assert_true(bot.dump_score(sk, ms, sk.mechs[1], _dump()) > 0.0, "its heat as Empowered on an ally about to fire")
	sk.mechs[1].heat = 8
	assert_eq(bot.dump_score(sk, ms, sk.mechs[1], _dump()), 0.0, "an ally past its share takes nothing")
	sk.mechs[1].heat = 0
	ms.heat = 0
	assert_eq(bot.dump_score(sk, ms, sk.mechs[1], _dump()), 0.0, "an empty gauge passes nothing")


func test_the_validator_holds_the_dump_and_the_pull_to_their_shapes() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	var face := {"kind": "buff", "status": "overcharged", "targets": "ally", "passes_heat": true, "heat_per_stack": 2, "pass_to_pct": 60}
	db.components["test_dump"] = {"id": "test_dump", "name": "Test Dump", "maker": str(db.components.values()[0].get("maker", "")), "tier": 2, "shape": "dish", "codex": "", "flavour": "", "design": {"stage": "draft", "fantasy": "A test."}, "face": face.duplicate(), "passive": null, "tags": []}
	var said := func() -> Array:
		return db.validate().filter(func(e: String) -> bool: return e.contains("test_dump"))
	assert_eq(said.call(), [], "the dump's shape is sound")
	db.components["test_dump"]["face"]["targets"] = "every_other_ally"
	assert_eq(said.call(), [], "the Heatsink's split is sound too")
	db.components["test_dump"]["face"]["targets"] = "self_ally"
	assert_true((said.call() as Array).any(func(e: String) -> bool: return e.contains("lands on one ally or on every other Frame")), "on allies only")
	db.components["test_dump"]["face"] = face.duplicate()
	db.components["test_dump"]["face"].erase("pass_to_pct")
	assert_true((said.call() as Array).any(func(e: String) -> bool: return e.contains("pass_to_pct")), "it says how far it fills the ally")
	db.components["test_dump"]["face"]["pass_to_pct"] = 120
	assert_true((said.call() as Array).any(func(e: String) -> bool: return e.contains("pass_to_pct")), "never past the ally's maximum")
	db.components["test_dump"]["face"] = face.duplicate()
	db.components["test_dump"]["face"]["stacks"] = 3
	assert_true((said.call() as Array).any(func(e: String) -> bool: return e.contains("no stacks")), "its stacks are the heat's, never printed")
	db.components["test_dump"]["face"] = face.duplicate()
	db.components["test_dump"]["face"].erase("heat_per_stack")
	assert_true((said.call() as Array).any(func(e: String) -> bool: return e.contains("heat_per_stack")), "it says the heat a stack stands for")
	db.components["test_dump"]["face"] = face.duplicate()
	db.chassis["test_frame"] = {"id": "test_frame", "fixed": ["test_dump"], "passive": PULL.duplicate(true)}
	assert_eq(db.pull_passive_name("test_dump"), "Pull", "the dump's line that it sets off no pull names the passive that pulls on its Frame")
	db.chassis["test_frame"]["status"] = "planned"
	assert_eq(db.pull_passive_name("test_dump"), "", "never a Frame in design")
	db.chassis.erase("test_frame")
	db.components.erase("test_dump")
	var errs: Array[String] = []
	db._validate_passive("test pull", {"id": "pull", "name": "Pull", "description": "A pull.", "effects": [{"trigger": "static", "effect": "pull_heat", "value": 4}]}, errs)
	assert_true(errs.any(func(e: String) -> bool: return e.contains("pull_heat is on_buff_granted's")), "the pull fires on equipment spent on an ally")
	errs.clear()
	db._validate_passive("test pull", {"id": "pull", "name": "Pull", "description": "A pull.", "effects": [{"trigger": "on_buff_granted", "effect": "pull_heat", "all": true}]}, errs)
	assert_eq(errs, [] as Array[String], "or all of the ally's heat")
	db._validate_passive("test pull", {"id": "pull", "name": "Pull", "description": "A pull.", "effects": [{"trigger": "on_buff_granted", "effect": "pull_heat", "all": true, "value": 4}]}, errs)
	assert_true(errs.any(func(e: String) -> bool: return e.contains("never both")), "a number or all, never both")
	errs.clear()
	db._validate_passive("test burn", {"id": "burn", "name": "Burn", "description": "A burn.", "effects": [{"trigger": "static", "effect": "burn_share", "value": 100}]}, errs)
	assert_true(errs.any(func(e: String) -> bool: return e.contains("burn_share")), "a share of the burn, under the whole of it")


func test_a_pull_of_all_takes_the_allys_whole_heat_in_its_slot() -> void:
	var u := _mech("Puffin", Die.single(_coil()), 18)
	u.grant_passive({"id": "pull", "name": "Pull", "description": "", "effects": [
		{"trigger": "on_buff_granted", "effect": "pull_heat", "value": 6, "slot": "pull"}]})
	u.grant_passive({"id": "step", "name": "Step", "description": "", "effects": [
		{"trigger": "on_buff_granted", "effect": "pull_heat", "all": true, "slot": "pull"}]}, "branch")
	var ally := _mech("Ally", Die.single(Face.attack(3, L)), 12)
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	assert_eq(Effects.granted_pull(u), Effects.PULL_ALL, "the bot and the readout read all")
	sk.mechs[1].heat = 14
	sk.mechs[0].heat = 1
	assert_true(sk.assign(0, sk.mechs[1]), "the buff on an overheating ally")
	assert_eq([sk.mechs[1].heat, sk.mechs[0].heat], [0, 15], "all 14 onto the spender, the step's grant standing in the passive's slot")
	assert_true(sk.log.any(func(l: String) -> bool: return l.contains("Puffin takes 14 Heat off Ally")), "the log says so")


func test_a_burn_share_halves_the_overheats_burn_rounded_down_and_the_shield_still_breaks() -> void:
	var u := _mech("Puffin", Die.single(_coil()), 12)
	u.grant_passive({"id": "half", "name": "Half", "description": "", "effects": [
		{"trigger": "static", "effect": "burn_share", "value": 50}]})
	var sk := _fight([u], [Foe.make("revenant", 50, 0)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = 17
	assert_eq(Effects.burn_share(u), 50, "its share")
	assert_eq(int(sk.forecast(ms)["burn"]), 2, "the forecast: 5 past the maximum burn 2, rounded down")
	var hull := u.hull
	sk.end_round()
	assert_eq(hull - u.hull, 2, "and the burn the same")
	assert_eq(u.shield, 0, "its first overheat still breaks the shield")
	assert_eq(Skirmish.burn_for(ms, 1), 0, "1 past burns nothing")


## A burn that rounds down to nothing takes no Hull, so nothing says it did and nothing that waits
## on lost Hull hears it.
func test_a_burn_of_nothing_is_no_hull_lost() -> void:
	var u := _mech("Puffin", Die.single(_coil()), 12)
	u.grant_passive({"id": "half", "name": "Half", "description": "", "effects": [
		{"trigger": "static", "effect": "burn_share", "value": 50},
		{"trigger": "on_hull_damage", "effect": "stack_status", "value": "overcharged", "stacks": 2}]})
	var sk := _fight([u], [Foe.make("revenant", 50, 0)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = 13
	var hull := u.hull
	var from := sk.log.size()
	sk._burn_overheated()
	assert_eq([u.hull, u.shield], [hull, 0], "its overheat broke the shield and burnt no Hull")
	assert_eq(Effects.stacks_of(u, "overcharged"), 0, "so Hull Damaged grants nothing")
	assert_false("\n".join(sk.log.slice(from)).contains("-0"), "and the log names no loss")
	assert_true(sk.turn_end_of("burn").all(func(st: Dictionary) -> bool: return bool(st["broke"])), "the turn's end shows the break, and no burn without one")
	var ahead: Dictionary = sk.preview_round()["mechs"][0]
	assert_eq([int(ahead["overheat"]), int(ahead["burn"])], [1, 0], "and the round ahead reads the stack it carries, burning nothing")
	ms.heat = 14
	sk._burn_overheated()
	assert_eq([u.hull, Effects.stacks_of(u, "overcharged")], [hull - 1, 2], "a burn of 1 is Hull lost and heard")


func test_the_heat_pump_splits_the_heat_evenly_over_every_other_frame() -> void:
	var u := _mech("Puffin", Die.single(_pump()), 18)
	var allies: Array = []
	for n in ["A", "B", "C"]:
		allies.append(_mech(n, Die.single(Face.attack(3, L)), 12))
	var sk := _fight([u] + allies, [Foe.make("revenant", 50, 0)])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = 18
	assert_eq(sk.pass_preview(ms, ms.face()), {"heat": 18, "stacks": 3}, "the readout's preview: 18 moved, 3 the most any Frame gains")
	assert_eq(sk.shown_face(ms, ms.face()).buff_stacks, 3, "the die shows 3")
	assert_true(sk.assign(0, sk.mechs[1]), "the pump dropped on one Frame reaches them all")
	assert_eq([ms.heat, sk.mechs[1].heat, sk.mechs[2].heat, sk.mechs[3].heat], [0, 6, 6, 6], "an 18 Heat Puffin gives each ally 6 Heat (Ryan, 7 December)")
	for a in allies:
		assert_eq(Effects.stacks_of(a, "overcharged"), 3, "and 3 Empowered")
	sk.end_round()
	sk.start_round()
	for a in allies:
		Effects.remove(a, "overcharged")
	ms.heat = 18
	sk.mechs[1].heat = 0
	sk.mechs[2].heat = 0
	sk.mechs[3].heat = 3
	assert_true(sk.assign(0, sk.mechs[1]), "a Frame with less room")
	assert_eq([ms.heat, sk.mechs[1].heat, sk.mechs[2].heat, sk.mechs[3].heat], [2, 6, 6, 7], "its share held to its 60%, what it could not take staying on the spender")
	assert_eq(Effects.stacks_of(allies[2], "overcharged"), 2, "2 for the 4 it took")
	sk.end_round()
	sk.start_round()
	ms.heat = 7
	for i in [1, 2, 3]:
		sk.mechs[i].heat = 0
	assert_true(sk.assign(0, sk.mechs[1]), "a split that does not come out even")
	assert_eq([ms.heat, sk.mechs[1].heat, sk.mechs[2].heat, sk.mechs[3].heat], [1, 2, 2, 2], "2 each, rounded down, the 1 left staying")


func test_the_heat_pump_pulls_nothing_and_its_text_says_its_split() -> void:
	var u := _mech("Puffin", Die.single(_pump()), 18)
	u.grant_passive(PULL)
	var ally := _mech("Ally", Die.single(Face.attack(3, L)), 12)
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	sk.mechs[0].heat = 4
	sk.mechs[1].heat = 2
	assert_true(sk.assign(0, sk.mechs[1]), "the pump on its one ally")
	assert_eq([sk.mechs[0].heat, sk.mechs[1].heat], [0, 6], "its heat goes the other way: no pull rides it")
	var said := _pump().describe()
	assert_true(said.contains("Resolve: Split this Frame's Heat evenly between every other Frame, rounded down."), "its text says its split: %s" % said)
	assert_true(said.contains("Resolve: No Frame takes Heat past 60% of Max Heat, rounded down."), "its cap: %s" % said)
	assert_true(said.contains("Resolve: Each Frame gains 1 Empowered per 2 Heat it takes."), "and its stacks: %s" % said)


func test_the_bot_reads_the_heat_pump_whole() -> void:
	var u := _mech("Puffin", Die.single(_pump()), 18)
	var a := _mech("A", Die.single(Face.attack(3, L)), 12)
	var b := _mech("B", Die.single(Face.attack(3, L)), 12)
	var sk := _fight([u, a, b], [Foe.make("revenant", 50, 3)])
	var ms: Skirmish.MechState = sk.mechs[0]
	var bot := Policy.make(Policy.GREEDY, 1)
	ms.heat = 12
	assert_true(bot.pump_score(sk, ms, _pump()) > 0.0, "its heat as Empowered on two allies about to fire")
	assert_eq(bot.machine_spend_score(sk, ms, sk.mechs[1], _pump()), bot.machine_spend_score(sk, ms, sk.mechs[2], _pump()), "the same wherever it is dropped")
	ms.heat = 0
	assert_eq(bot.pump_score(sk, ms, _pump()), 0.0, "an empty gauge passes nothing")


func test_maximum_overdrive_lays_every_stack_as_ablate_on_the_next_weapons_target() -> void:
	var gun := Face.from_dict({"kind": "attack", "reach": "direct", "power": 1, "keywords": ["cleave"], "cleave": 1})
	var u := _mech("Ally", Die.single(gun))
	var sk := _fight([u], [Foe.make("revenant", 50, 0), Foe.make("revenant", 50, 0)])
	var ms: Skirmish.MechState = sk.mechs[0]
	Effects.grant_buff(u, "max_overdrive", 4, "test", sk.round)
	var target: Foe = sk.front[0]
	assert_eq(sk.entry_in_use(ms, ms.face(), target).overdrive, 4, "the weapon as used carries its machine's 4")
	assert_eq(int(sk.use_gains(ms, sk.entry_in_use(ms, ms.face(), target), target).get("ablating", 0)), 4, "the read ahead counts the 4 Ablate it lays")
	assert_true(sk.assign(0, target), "the weapon at the target")
	assert_eq(Effects.stacks_of(target, "ablating"), 4, "every stack as Ablate on the target, once")
	var others := 0
	for foe in sk.front:
		if foe != null and foe != target:
			others += 1
			assert_true(foe.hp < 50, "the Spread reached the Sprite beside it (%d HP)" % foe.hp)
			assert_eq(Effects.stacks_of(foe, "ablating"), 0, "and it takes no Ablate")
	assert_eq(others, 1, "the other Sprite beside it")
	assert_eq(Effects.stacks_of(u, "max_overdrive"), 0, "and the stacks are removed")


func test_maximum_overdrive_waits_for_a_weapon_and_the_injector_may_grant_it() -> void:
	var dump := _dump()
	dump.component = "test_injector"
	var u := _mech("Puffin", Die.single(dump), 18)
	u.grant_passive({"id": "step", "name": "Step", "description": "", "effects": [
		{"trigger": "static", "effect": "buff_status", "value": "max_overdrive", "entry": "test_injector"}]}, "branch")
	var debuff := Face.from_dict({"kind": "attack", "reach": "direct", "power": 0, "keywords": ["brittle"], "brittle": 1})
	var ally := _mech("Ally", Die.of([debuff, Face.attack(2, L)]), 12)
	var sk := _fight([u, ally], [Foe.make("revenant", 50, 0)])
	sk.mechs[0].heat = 8
	assert_true(sk.assign(0, sk.mechs[1]), "the Injector on the ally")
	assert_eq(Effects.stacks_of(ally, "max_overdrive"), 3, "Maximum Overdrive in the place of Empowered: 3 for the 7 passed")
	assert_eq(Effects.stacks_of(ally, "overcharged"), 0, "and no Empowered")
	sk.mechs[1].face_index = 0
	assert_true(sk.assign(1, sk.front[0]), "a Debuff at the Sprite")
	assert_eq(Effects.stacks_of(ally, "max_overdrive"), 3, "a Debuff spends none")
	assert_eq(Effects.stacks_of(sk.front[0], "ablating"), 0, "and lays none")
	var bot := Policy.make(Policy.GREEDY, 1)
	var made := Face.from_dict({"kind": "buff", "status": "max_overdrive", "stacks": 2})
	assert_true(bot.buff_score(sk, sk.mechs[1], made) > 0.0, "the bot reads it as Ablate to come")
