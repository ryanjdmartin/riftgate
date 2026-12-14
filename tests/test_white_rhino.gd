extends TestCase

## The White Rhino's engines (Ryan's kit of 25 to 27 November), on a synthetic passive and pieces:
## the Drone (every weapon used on a Sprite moves its Enforcer to that use's target, an area weapon's
## included; never a weapon over every Sprite, never equipment, never onto a target the use felled;
## a Ward keeps it off); Invert (Inverted Polarity on the target alone, naming its machine, the
## Sprite's pick turned to that machine at once and the spend still undoable); Inverted Polarity's
## seal (only its machine reaches the Sprite, which reaches that machine alone and itself: another
## machine's die, area and the Sprite's own side pass it by, its blow at every machine lands on its
## machine alone), its blows halved and rounded down, a stack off as its turn ends, the field and
## the Enforcer let go with their machine's wreck; and the lock's Suppress on the Sprite the Enforcer
## is on, through Numbed. The statuses are the engine's; the passive and its numbers are the test's.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword
const DRONE := {"id": "test_drone", "name": "Test Drone", "description": "", "effects": [{"trigger": "on_attack", "effect": "move_drone"}]}


func _rhino(d: Die, hull: int = 100) -> Unit:
	var u := Unit.mech(1, "Rhino", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = hull
	u.hull_max = hull
	u.die = d
	u.grant_passive(DRONE)
	return u


func _other(d: Die = null) -> Unit:
	var u := Unit.mech(2, "Other", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	u.die = d if d != null else Die.single(Face.attack(3, L))
	return u


func _foe(hp: int = 30, atk: int = 0) -> Foe:
	return Foe.make("revenant", hp, atk)


func _fight(units: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1, 4)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


## The Polarity Inversion Field as content builds it: Indirect equipment, Invert 2, the Suppress
## on the Enforcer's Sprite.
func _lock() -> Face:
	var f := Face.attack(0, I, [K.INVERT])
	f.invert = 2
	f.drone_suppress = true
	return f


func _use(sk: Skirmish, mi: int, fi: int, target) -> bool:
	var ms: Skirmish.MechState = sk.mechs[mi]
	ms.assigned = false
	ms.face_index = fi
	return sk.assign(mi, target)


func test_a_weapon_moves_the_enforcer_to_its_target_one_mark_a_machine() -> void:
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)))], [_foe(), _foe()])
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_of(ms), null, "docked as the fight opens")
	assert_true(_use(sk, 0, 0, a), "a weapon at the first Sprite")
	assert_eq(sk.drone_of(ms), a, "the Enforcer on its target")
	assert_eq(sk.drone_owner(a), ms, "the mark names its machine")
	assert_true(_use(sk, 0, 0, b), "a weapon at the second")
	assert_eq(sk.drone_of(ms), b, "it moves to the new target")
	assert_eq(Effects.stacks_of(a, "rhino_drone") + Effects.stacks_of(b, "rhino_drone"), 1, "one mark, never two")


func test_equipment_and_a_weapon_over_every_sprite_leave_it_and_an_area_weapon_moves_it_to_its_target() -> void:
	var weapon := Face.attack(1, L)
	var probe := Face.attack(0, I, [K.LURE])
	var storm := Face.attack(1, Face.Reach.EVERY_FOE)
	var spread := Face.attack(1, L, [K.CLEAVE])
	spread.cleave = 1
	var sk := _fight([_rhino(Die.of([weapon, probe, storm, spread]))], [_foe(), _foe(), _foe()])
	var foes := sk.field_foes()
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, 0, foes[0]), "a weapon at the first")
	assert_true(_use(sk, 0, 1, foes[1]), "equipment at the second")
	assert_eq(sk.drone_of(ms), foes[0], "equipment never moves it")
	assert_true(_use(sk, 0, 2, foes[2]), "a weapon over every Sprite")
	assert_eq(sk.drone_of(ms), foes[0], "nor does a weapon over every Sprite")
	assert_true(_use(sk, 0, 3, foes[1]), "an area weapon at the middle")
	assert_eq(sk.drone_of(ms), foes[1], "an area weapon moves it to its target, not to what else it hit")


func test_a_target_the_weapon_fells_leaves_it_where_it_was() -> void:
	var sk := _fight([_rhino(Die.single(Face.attack(5, L)))], [_foe(), _foe(3)])
	var a: Foe = sk.field_foes()[0]
	var weak: Foe = sk.field_foes()[1]
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, 0, a), "set on the first")
	assert_true(_use(sk, 0, 0, weak), "the weapon fells the second")
	assert_false(weak.alive(), "felled")
	assert_eq(sk.drone_of(ms), a, "the Enforcer stays where it was rather than settle on a wreck")


func test_a_ward_keeps_it_off_and_a_cleanse_takes_it_and_the_field() -> void:
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)))], [_foe(), _foe()])
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, 0, a), "set on the first")
	Effects.stack(b, Effects.STATUS["ward"], Effects.SKIRMISH, "foe", 1, Effects.DECAY_NONE)
	assert_true(_use(sk, 0, 0, b), "a weapon at the warded one")
	assert_eq(sk.drone_of(ms), a, "its Ward keeps the Enforcer off: it stays where it was")
	assert_true(Effects.TEAM_MARKS.has("rhino_drone") and Effects.TEAM_MARKS.has("inverted_polarity"), "a Sprite's cleanse takes the Enforcer and the field, as it takes the drill")


func test_invert_lays_the_field_on_its_target_naming_its_machine_and_turns_the_pick() -> void:
	var sk := _fight([_rhino(Die.single(_lock())), _other()], [_foe(30, 4), _foe()])
	sk.keeps_undo = true
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	var rhino: Skirmish.MechState = sk.mechs[0]
	a.target = sk.mechs[1]
	assert_true(_use(sk, 0, 0, a), "the lock at the first")
	assert_eq(Effects.stacks_of(a, "inverted_polarity"), 2, "Invert 2 on the target")
	assert_eq(Effects.stacks_of(b, "inverted_polarity"), 0, "on the target alone")
	assert_eq(sk.inverter_of(a), rhino, "the field names its machine")
	assert_eq(a.target, rhino, "its pick turns to that machine at once")
	assert_true(sk.can_undo(), "the turn draws nothing, so the spend stays undoable")
	assert_true(sk.undo(), "taken back")
	assert_eq(Effects.stacks_of(sk.field_foes()[0], "inverted_polarity"), 0, "the field gone with the undo")


func test_the_field_seals_the_sprite_and_its_machine_to_each_other() -> void:
	var sk := _fight([_rhino(Die.single(_lock())), _other()], [_foe(), _foe()])
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	var rhino: Skirmish.MechState = sk.mechs[0]
	var other: Skirmish.MechState = sk.mechs[1]
	assert_true(_use(sk, 0, 0, a), "the lock at the first")
	assert_true(Skirmish.reaches(rhino, a) and Skirmish.reaches(a, rhino), "its machine and the Sprite reach each other")
	assert_false(Skirmish.reaches(other, a), "no other machine reaches it")
	assert_false(Skirmish.reaches(a, other), "it reaches no other machine")
	assert_false(Skirmish.reaches(b, a) or Skirmish.reaches(a, b), "nor its own side, either way")
	assert_true(Skirmish.reaches(a, a), "it reaches itself")
	assert_false(sk.targets_for_face(other, Face.attack(3, L)).has(a), "another machine's die passes it by")
	assert_true(sk.targets_for_face(rhino, Face.attack(3, L)).has(a), "its machine's does not")
	assert_eq(Array(sk.own_side(a)), [a], "its own side is itself alone")
	assert_false(sk.own_side(b).has(a), "a rally or a cleanse of its pack passes it by")
	assert_eq(Array(sk.targetable_mechs(a)), [rhino], "it may pick its machine alone")


func test_its_blow_at_every_machine_lands_on_its_machine_alone_and_halved() -> void:
	var storm := Foe.make("storm", 500, 9)
	storm.actions = [{"id": "storm", "name": "Needle Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all"], "text": ""}]
	storm.action = storm.actions[0]
	var rhino_unit := _rhino(Die.single(_lock()))
	var other_unit := _other()
	var sk := _fight([rhino_unit, other_unit], [storm])
	assert_eq(storm.damage(), 9, "its blow as it stands")
	assert_true(_use(sk, 0, 0, storm), "the lock on it")
	assert_eq(storm.damage(), 4, "half, rounded down")
	sk.end_round()
	assert_eq(rhino_unit.shield, 6, "its blow at every machine lands on its machine, halved")
	assert_eq([other_unit.shield, other_unit.hull], [10, 100], "and on no other")


func test_a_stack_goes_as_its_turn_ends_so_it_holds_two_rounds() -> void:
	var sk := _fight([_rhino(Die.single(_lock()), 500), _other()], [_foe(30, 1)])
	var a: Foe = sk.field_foes()[0]
	assert_true(_use(sk, 0, 0, a), "the lock")
	sk.end_round()
	assert_eq(Effects.stacks_of(a, "inverted_polarity"), 1, "a stack off as its turn ends")
	sk.start_round()
	assert_false(Skirmish.reaches(sk.mechs[1], a), "still sealed through the next round")
	sk.end_round()
	assert_eq(Effects.stacks_of(a, "inverted_polarity"), 0, "gone after its second turn")
	assert_true(Skirmish.reaches(sk.mechs[1], a), "and reached by all again")


func test_the_lock_suppresses_the_sprite_the_enforcer_is_on_through_numbed() -> void:
	var sk := _fight([_rhino(Die.of([Face.attack(1, L), _lock()]))], [_foe(), _foe()])
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	assert_true(_use(sk, 0, 1, a), "the lock with the Enforcer docked")
	assert_false(a.is_suppressed() or b.is_suppressed(), "no Enforcer out, nothing Suppressed")
	assert_true(_use(sk, 0, 0, b), "a weapon sets it on the second")
	Effects.stack(b, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_true(_use(sk, 0, 1, a), "the lock again")
	assert_false(b.is_suppressed(), "its Numbed takes the stun")
	assert_eq(Effects.stacks_of(b, "numbed"), 0, "and loses its stack")
	assert_true(_use(sk, 0, 1, a), "and again")
	assert_true(b.is_suppressed(), "the Sprite the Enforcer is on is Suppressed")
	assert_false(a.is_suppressed(), "the lock's own target is inverted, not Suppressed: it splits its focus")


## The bot's read of what a use gains its target (Skirmish.use_gains, held to what lands): the field
## counts once, its stacks its clock, and the lock's Suppress counts where the Enforcer is on the
## lock's own target.
func test_the_read_of_the_lock_counts_its_suppress_where_the_enforcer_is_on_its_target() -> void:
	var sk := _fight([_rhino(Die.of([Face.attack(1, L), _lock()]))], [_foe(), _foe()])
	var ms: Skirmish.MechState = sk.mechs[0]
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	assert_true(_use(sk, 0, 0, a), "a weapon sets the Enforcer on the first")
	var lock: Face = ms.die.faces[1]
	var at_b := sk.use_gains(ms, lock, b)
	assert_eq(int(at_b.get("inverted_polarity", 0)), 1, "the lock at the other: the field, once")
	assert_false(at_b.has("suppressed"), "and no Suppress there")
	var at_a := sk.use_gains(ms, lock, a)
	assert_eq(int(at_a.get("inverted_polarity", 0)), 1, "at the Sprite the Enforcer is on: the field")
	assert_eq(int(at_a.get("suppressed", 0)), 1, "and the Suppress")
	assert_true(_use(sk, 0, 1, a), "the lock at it")
	assert_true(a.is_suppressed(), "Suppressed as read")
	assert_eq(Effects.stacks_of(a, "inverted_polarity"), 2, "and held for its two rounds")


func test_a_wrecked_rhino_lets_its_sprite_go_and_its_enforcer_leaves() -> void:
	var killer := _foe(30, 60)
	var marked := _foe(80)
	var sk := _fight([_rhino(Die.of([Face.attack(1, L), _lock()]), 1), _other()], [killer, marked])
	var rhino: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, 0, marked), "the Enforcer set on the second")
	assert_true(_use(sk, 0, 1, killer), "and the lock on the first, Suppressing the second")
	assert_eq(sk.inverter_of(killer), rhino, "sealed to the Rhino")
	sk.end_round()
	assert_false(rhino.alive(), "its halved blow still wrecks the Rhino")
	assert_eq(Effects.sealed_to(killer), -1, "the field goes with its machine")
	assert_eq(Effects.stacks_of(marked, "rhino_drone"), 0, "and the Enforcer leaves its Sprite")
	assert_true(Skirmish.reaches(sk.mechs[1], killer), "the other machine reaches it again")


func test_another_machines_area_passes_an_inverted_sprite_by() -> void:
	var spread := Face.attack(5, L, [K.CLEAVE])
	spread.cleave = 5
	var sk := _fight([_rhino(Die.single(_lock())), _other(Die.single(spread))], [_foe(), _foe(), _foe()])
	var foes := sk.field_foes()
	assert_true(_use(sk, 0, 0, foes[1]), "the lock on the middle Sprite")
	assert_true(_use(sk, 1, 0, foes[0]), "the other machine's area at the first")
	assert_eq(foes[1].hp, 30, "the inverted Sprite takes none of it")


## The bot's price for the kit (30 November, a first cut): the field read as a Lure's turn is, the
## Sprite's blow onto its machine at half and a death prevented counted as one, the what-if leaving
## nothing behind; a blow at every machine onto its machine alone; the lock's Suppress on the
## Enforcer's Sprite at a Suppress's price, a step on a Numbed one, nothing behind a Ward or with the
## Enforcer docked, and the field on the Sprite that Suppress stops worth its rounds after alone; the
## Drone's set-up by the gap in threat at the lock's share of the die; and the greedy rung lays the
## field on the Sprite that would wreck the glass machine.
func test_the_bot_prices_the_field_the_lock_and_the_set_up() -> void:
	var gun := Face.attack(1, I)
	var glass := _other(Die.single(Face.blank()))
	glass.shield = 0
	glass.shield_max = 0
	glass.hull = 15
	glass.hull_max = 15
	var a := _foe(60, 10)
	var b := _foe(60, 8)
	var sk := _fight([_rhino(Die.of([_lock(), gun])), glass], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	var gm: Skirmish.MechState = sk.mechs[1]
	a.target = gm
	b.target = gm
	var pol := Policy.make(Policy.GREEDY)
	var on_a := pol.invert_score(sk, ms, a, 2)
	# 10 and 8 wreck the glass; the field turns the 10 onto the Rhino's shield at 5: 7 hull kept and a
	# death prevented, and the round after keeps off 5 at its share.
	var expect := 7.0 * Policy.HULL_WEIGHT + Policy.DEATH_WEIGHT + 5.0 * Policy.HULL_WEIGHT * Policy.INVERT_AHEAD
	assert_true(is_equal_approx(on_a, expect), "the field on the 10: %s, %s expected" % [on_a, expect])
	assert_eq(a.target, gm, "the what-if leaves the pick as it was")
	assert_false(Effects.has(a, "inverted_polarity"), "and lays nothing")
	assert_true(on_a > pol.invert_score(sk, ms, b, 2), "the 10 the better Sprite to hold than the 8")
	assert_true(pol.attack_score(sk, ms, _lock(), a) >= on_a, "the lock's price carries the field's")
	# The lock's Suppress, on the Sprite its Enforcer is on.
	assert_eq(Policy.drone_lock_worth(sk, ms, a, 0.0), 0.0, "nothing with the Enforcer docked")
	assert_true(_use(sk, 0, 1, b), "a weapon sets it on the 8")
	assert_true(is_equal_approx(Policy.drone_lock_worth(sk, ms, a, 0.0), 8.0 * Policy.HULL_WEIGHT), "the lock stops the 8")
	Effects.stack(b, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_true(is_equal_approx(Policy.drone_lock_worth(sk, ms, a, 0.0), 4.0 * Policy.HULL_WEIGHT), "a step toward it on a Numbed Sprite")
	Effects.remove(b, "numbed")
	var ward := Effects.grant_for_rounds(b, Effects.STATUS["ward"], "test", sk.round)
	assert_eq(Policy.drone_lock_worth(sk, ms, a, 0.0), 0.0, "nothing behind a Ward")
	b.modifiers.erase(ward)
	# The field where the Suppress stops the Sprite: its rounds after alone; elsewhere, read with the
	# Suppressed Sprite's blow already gone (the glass then lives either way: no death to count twice).
	var after_only := Policy.invert_round_worth(sk, b, false) * Policy.HULL_WEIGHT * Policy.INVERT_AHEAD
	assert_true(is_equal_approx(pol.invert_score(sk, ms, b, 2, b), after_only), "the field on the Sprite the lock stops: its round after alone")
	var beside := pol.invert_score(sk, ms, a, 2, b)
	assert_true(beside < Policy.DEATH_WEIGHT, "the field beside the lock's Suppress counts no death the Suppress already prevents (%s)" % beside)
	assert_false(b.is_suppressed(), "the what-if lifts the Suppress it read")
	# A blow at every machine, onto the Rhino alone at half.
	var storm := {"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all"], "text": ""}
	b.action = storm
	assert_true(is_equal_approx(Policy.invert_round_worth(sk, b, false), 12.0), "a round of the field keeps the 8 off the glass and 4 off the Rhino")
	assert_true(pol.invert_score(sk, ms, b, 2) > Policy.DEATH_WEIGHT, "and this round it saves the glass")
	b.action = Foe.basic_action()
	# The Drone's set-up: the gap in threat, at the lock's share of the die.
	var setup := Policy.drone_setup_worth(sk, ms, a)
	assert_true(is_equal_approx(setup, 2.0 * 0.5 * Policy.HULL_WEIGHT * Policy.DRONE_SHARE), "moving it from the 8 to the 10 (%s)" % setup)
	assert_eq(Policy.drone_setup_worth(sk, ms, b), 0.0, "nothing onto the Sprite it is on")
	var bare := _fight([_rhino(Die.single(gun.duplicate_face()))], [_foe(60, 10)])
	assert_eq(Policy.drone_setup_worth(bare, bare.mechs[0], bare.field_foes()[0]), 0.0, "nothing with no lock on the die")
	# The greedy rung, the lock in hand: the field on the 10.
	var g2 := _other(Die.single(Face.blank()))
	g2.shield = 0
	g2.shield_max = 0
	g2.hull = 15
	g2.hull_max = 15
	var a2 := _foe(60, 10)
	var b2 := _foe(60, 8)
	var s2 := _fight([_rhino(Die.single(_lock())), g2], [a2, b2])
	a2.target = s2.mechs[1]
	b2.target = s2.mechs[1]
	Policy.make(Policy.GREEDY).play_round(s2, false)
	assert_eq(s2.inverter_of(a2), s2.mechs[0], "the greedy lays the field on the 10")
	assert_eq(a2.target, s2.mechs[0], "its pick on the Rhino")


## The Enforcer on the skirmish's screen (EnforcerLayer), headless on its placeholder: docked until
## the Rhino's weapon has landed on a Sprite, then out of the bay and round that Sprite; onto the
## next Sprite its weapon lands on; a beat's hang over a Sprite that falls and home to dock; the
## lock's spark on the Sprite it rings; and down with its machine.
func test_the_screen_flies_the_enforcer_to_its_sprite_and_home() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	sk.add_mech(db.make_mech("white_rhino"))
	sk.add_mech(db.make_mech("badger"))
	var ghouls := Unit.pack(1, "ghouls", Vector2i.ZERO, "marsh", 2, 4, "revenant")
	var pack := db.foes_for(ghouls)
	for f in pack:
		f.hp = 300   # a gun's blow never fells one here
		f.hp_max = 300
	sk.add_foes(pack, ghouls)
	var s := SkirmishScreen.new()
	s.setup(sk)
	var layer: EnforcerLayer = s._enforcers
	assert_true(layer != null and layer.has_drones(), "a drone for the Rhino")
	var d = layer._drones[0]
	assert_eq(d.state, EnforcerLayer.DOCKED, "docked as the fight opens")
	var ms: Skirmish.MechState = sk.mechs[0]
	var gun := -1
	for k in range(ms.die.faces.size()):
		if ms.die.faces[k].is_weapon():
			gun = k
			break
	assert_true(gun >= 0, "the Rhino's die carries a weapon")
	ms.face_index = gun
	var aims := sk.targets_for_face(ms, ms.face())
	assert_true(aims.size() >= 2, "two Sprites in its reach")
	var first: Foe = aims[0]
	assert_true(s._use_die(0, first), "its weapon on the first")
	assert_eq(sk.drone_of(ms), first, "the Enforcer's mark on it")
	_run(layer, 0.1)
	assert_eq(d.state, EnforcerLayer.DOCKED, "still docked while the blow lands")
	_run(layer, 3.0)
	assert_eq(d.state, EnforcerLayer.RING_ON, "out and round it once the blow has landed")
	assert_eq(d.goal, first, "the Sprite it rings")
	assert_true(d.node.visible, "drawn")
	# The lock's spark on the Sprite it rings.
	layer.zap(0, 0.0)
	_run(layer, 0.05)
	assert_true(d.zap_t >= 0.0, "the spark plays")
	# Onto the next Sprite its weapon lands on.
	var second: Foe = aims[1]
	ms.assigned = false
	ms.face_index = gun
	assert_true(s._use_die(0, second), "its weapon on the second")
	_run(layer, 3.0)
	assert_eq(d.goal, second, "round the second")
	assert_eq(d.state, EnforcerLayer.RING_ON, "ringing it")
	# Its Sprite falls: a hang, then home.
	second.hp = 0
	_run(layer, EnforcerLayer.HANG * 0.5)
	assert_eq(d.state, EnforcerLayer.HANG_ON, "a beat over the empty slot")
	_run(layer, 3.0)
	assert_eq(d.state, EnforcerLayer.DOCKED, "home and docked")
	assert_false(d.node.visible, "the flying drone gone into the bay")
	# Out again, and down with its machine.
	ms.assigned = false
	ms.face_index = gun
	assert_true(s._use_die(0, first), "its weapon on the first again")
	_run(layer, 3.0)
	assert_eq(d.state, EnforcerLayer.RING_ON, "out again")
	layer.machine_lost(0)
	assert_eq(d.state, EnforcerLayer.FALLING, "the wreck drops it")
	_run(layer, EnforcerLayer.FALL + 0.1)
	assert_eq(d.state, EnforcerLayer.GONE, "and it goes out")
	s.free()


## The drone's chips (Ryan, 9 December: "The drone on the rhino shouldn't be a debuff when it's docked.
## It should be ability coloured, and say 'Askari Enforcement Drone: Docked.' When on an enemy, it
## should say the same thing but 'deployed.'"): at home, its machine's Ability by its rule's name; out,
## no chip on its machine and the Sprite's chip by the same name, a debuff's as the mark a Cleanse
## knocks off; and a passive whose id is the mark's never wears the mark's chip on its machine.
func test_the_drone_is_its_machines_ability_docked_and_the_sprites_chip_deployed() -> void:
	var named := DRONE.duplicate(true)
	named["id"] = "rhino_drone"   # the mark's own id, as a chassis may name its passive
	var u := Unit.mech(1, "Rhino", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	u.die = Die.single(Face.attack(3, L))
	u.grant_passive(named)
	var foe := _foe(300)
	var sk := Skirmish.new(1, 4)
	sk.add_mech(u)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var docked := Templates.say("chip.drone_docked", {"name": "Test Drone"})
	var rows: Array = s._mech_rows(0)
	var home := rows.filter(func(r: Array) -> bool: return str(r[2]) == docked)
	assert_eq(home.size(), 1, "docked, its machine wears the drone: %s" % str(rows))
	if home.size() == 1:
		assert_eq(str(home[0][4]), "ability", "an Ability's chip")
		assert_eq(UnitView.row_colour(home[0]), Palette.ROLE_ABILITY, "in the Ability's colour")
	assert_false(rows.any(func(r: Array) -> bool: return r.size() > 5 and str(r[5]) == "debuff"), "and no debuff: its passive is no mark on it")
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_true(s._use_die(0, foe), "its weapon on the Sprite")
	assert_eq(sk.drone_of(ms), foe, "the drone out on it")
	assert_false(s._mech_rows(0).any(func(r: Array) -> bool: return str(r[2]) == docked), "deployed, its machine wears none")
	var deployed := Templates.say("chip.drone_deployed", {"name": "Test Drone"})
	var out := s._foe_rows(foe).filter(func(r: Array) -> bool: return str(r[2]) == deployed)
	assert_eq(out.size(), 1, "the Sprite wears it by the same name: %s" % str(s._foe_rows(foe)))
	if out.size() == 1:
		assert_eq(str(out[0][5]), "debuff", "a debuff's chip, the mark a Cleanse knocks off")
	s.free()


## Steps a layer's clock in frames.
func _run(layer: EnforcerLayer, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		layer._process(1.0 / 30.0)
		t += 1.0 / 30.0


## The seal on the screen (Ryan, 30 November: "The seal should be represented as some kind of tether or
## beam between the two, not repurposing the phased look"): the held Sprite is drawn solid, never away;
## the layer holds a tether from the Rhino to it once the lock has landed, reaching out, and lets it go
## when the field ends.
func test_the_screen_draws_the_seal_as_a_tether_never_the_phased_look() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	sk.add_mech(db.make_mech("white_rhino"))
	sk.add_mech(db.make_mech("badger"))
	var ghouls := Unit.pack(1, "ghouls", Vector2i.ZERO, "marsh", 2, 4, "revenant")
	var pack := db.foes_for(ghouls)
	for f in pack:
		f.hp = 300
		f.hp_max = 300
	sk.add_foes(pack, ghouls)
	var s := SkirmishScreen.new()
	s.setup(sk)
	var layer: EnforcerLayer = s._enforcers
	var ms: Skirmish.MechState = sk.mechs[0]
	var lock := -1
	for k in range(ms.die.faces.size()):
		if ms.die.faces[k].has(K.INVERT):
			lock = k
	assert_true(lock >= 0, "the Rhino's die carries its lock")
	ms.face_index = lock
	var held: Foe = sk.targets_for_face(ms, ms.face())[0]
	assert_true(s._use_die(0, held), "the lock on a Sprite")
	assert_eq(Effects.sealed_to(held), ms.unit.id, "sealed to the Rhino")
	assert_false(s._foe_view_for(held).away, "drawn solid: the seal has its tether, not Phased's look")
	assert_true(Skirmish.out_of_reach(held, sk.mechs[1]), "though the other machine cannot reach it")
	_run(layer, 0.1)
	assert_false(layer._tethers.has(held), "no tether while the lock's blow lands")
	_run(layer, 2.0)
	assert_true(layer._tethers.has(held) and is_equal_approx(layer._tethers[held].k, 1.0), "the tether has reached it")
	assert_eq(layer._tethers[held].mi, 0, "from the Rhino")
	held.modifiers = held.modifiers.filter(func(m) -> bool: return m.id != "inverted_polarity")
	_run(layer, 1.0)
	assert_false(layer._tethers.has(held), "the field gone, the tether drawn back")
	s.free()


const SWALLOW := {"id": "swallow", "name": "Swallow", "kind": "debuff", "effect": "swallow", "value": 2, "weight": 1, "text": ""}


## A swallow never takes the last machine in the fight, reach aside (Ryan, 30 November: "last in the
## fight should be last in the fight, not last in reach"): the Sprite sealed to the Rhino swallows it
## while another Frame stands, and the field breaks as the swallow lands (his "If the Rhino leaves the
## field for any reason like wreck or swallow ... the tether should break"); alone, the Rhino is never
## taken; and a swallower that reaches one machine beside a Phased one takes the one it reaches.
func test_a_sealed_sprite_swallows_its_rhino_while_another_frame_stands_and_the_field_breaks() -> void:
	var biter := _foe(300, 0)
	biter.actions = [SWALLOW, Foe.basic_action()]
	var sk := _fight([_rhino(Die.single(_lock())), _other()], [biter])
	var rhino: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, 0, biter), "the lock on the swallower")
	assert_eq(Effects.sealed_to(biter), rhino.unit.id, "sealed")
	assert_true(sk.legal_actions(biter).any(func(a) -> bool: return str(a.get("id", "")) == "swallow"), "its swallow may be drawn: two Frames stand in the fight")
	biter.action = SWALLOW
	biter.target = rhino
	sk.end_round()
	assert_true(Skirmish.is_swallowed(rhino), "the Rhino is swallowed, though its Sprite reaches it alone")
	assert_eq(Effects.sealed_to(biter), -1, "and the field breaks as it is taken")
	# Alone, the Rhino is never taken.
	var lone := _foe(300, 0)
	lone.actions = [SWALLOW, Foe.basic_action()]
	var s2 := _fight([_rhino(Die.single(_lock()))], [lone])
	assert_true(_use(s2, 0, 0, lone), "the lock")
	assert_false(s2.legal_actions(lone).any(func(a) -> bool: return str(a.get("id", "")) == "swallow"), "no swallow drawn on the last Frame in the fight")
	lone.action = SWALLOW
	lone.target = s2.mechs[0]
	s2.end_round()
	assert_false(Skirmish.is_swallowed(s2.mechs[0]), "the last Frame in the fight is never taken")
	# A Phased Frame stays in the fight: a swallower that cannot reach it takes the one it reaches.
	var flo := _foe(300, 0)
	flo.actions = [SWALLOW, Foe.basic_action()]
	var s3 := _fight([_other(), _rhino(Die.single(_lock()))], [flo])
	Effects.grant_for_rounds(s3.mechs[1].unit, Effects.STATUS["phased"], "test", s3.round)
	flo.action = SWALLOW
	flo.target = s3.mechs[0]
	s3.end_round()
	assert_true(Skirmish.is_swallowed(s3.mechs[0]), "it swallows the one it reaches, a Phased Frame still in the fight")


## The field breaks when the two part in Phased (Ryan, 30 November: "or flips Phased such that it no
## longer matches its target's state"), whichever flipped, and holds while both are Phased; a lock
## across a Phased mismatch lays nothing.
func test_the_field_breaks_when_the_frame_and_its_sprite_part_in_phased() -> void:
	var held := _foe(300, 0)
	var sk := _fight([_rhino(Die.single(_lock())), _other()], [held, _foe(300, 0)])
	var rhino: Skirmish.MechState = sk.mechs[0]
	assert_true(_use(sk, 0, 0, held), "the lock")
	assert_eq(Effects.sealed_to(held), rhino.unit.id, "sealed")
	sk._phase_at_once(rhino, "test")
	assert_eq(Effects.sealed_to(held), -1, "the Rhino Phased and its Sprite not: the field breaks")
	# Both Phased, it holds; the Sprite's Phased gone, it breaks.
	var h2 := _foe(300, 0)
	var s2 := _fight([_rhino(Die.single(_lock())), _other()], [h2, _foe(300, 0)])
	Effects.grant_for_rounds(s2.mechs[0].unit, Effects.STATUS["phased"], "test", s2.round)
	Effects.grant_for_rounds(h2, Effects.STATUS["phased"], "test", s2.round)
	assert_true(_use(s2, 0, 0, h2), "a Phased Rhino's lock on a Phased Sprite")
	assert_eq(Effects.sealed_to(h2), s2.mechs[0].unit.id, "it holds: their Phased matches")
	s2._break_fields()
	assert_eq(Effects.sealed_to(h2), s2.mechs[0].unit.id, "and stays held")
	Effects.remove(h2, "phased")
	s2._break_fields()
	assert_eq(Effects.sealed_to(h2), -1, "the Sprite's Phased gone and the Rhino's not: it breaks")
	# A lock across a Phased mismatch lays nothing.
	var h3 := _foe(300, 0)
	var s3 := _fight([_rhino(Die.single(_lock())), _other()], [h3, _foe(300, 0)])
	Effects.grant_for_rounds(s3.mechs[0].unit, Effects.STATUS["phased"], "test", s3.round)
	assert_true(_use(s3, 0, 0, h3), "a Phased Rhino's lock on a Sprite that is not")
	assert_eq(Effects.stacks_of(h3, "inverted_polarity"), 0, "no field: it could not hold")


## A complete isolation (Ryan, 30 November: "It cannot be externally Cleansed, since it cannot be
## targeted or affected"; "It can cleanse itself"; "It is not affected by externally applied team-wide
## buffs"; "Team-wide buffs it uses only affect itself"): another Sprite's Cleanse, heal, Empowered,
## Ward and Armoured pass the held Sprite by; its own Cleanse lifts its own field; its own team-wide
## buffs land on itself alone.
func test_the_held_sprite_is_isolated_from_its_own_side_both_ways() -> void:
	var held := _foe(300, 0)
	var other := _foe(300, 0)
	var sk := _fight([_rhino(Die.single(_lock())), _other()], [held, other])
	assert_true(_use(sk, 0, 0, held), "the lock")
	held.hp = 200
	other.hp = 290
	assert_eq(sk.own_side(other), [other] as Array[Foe], "the other Sprite's side is itself alone")
	assert_eq(sk.own_side(held), [held] as Array[Foe], "and so is the held one's")
	assert_eq(sk.cleanse_target(other), null, "another Sprite's Cleanse finds nothing on its side to lift")
	assert_eq(sk.heal_target(other), other, "its heal finds only itself, though the held one is the more hurt")
	# Another Sprite's team-wide buffs pass it by.
	sk._foe_acts(other, null, {"effect": "rally", "value": 2})
	sk._foe_acts(other, null, {"effect": "ward_all"})
	assert_eq(Effects.stacks_of(held, "overcharged"), 0, "no Empowered from another Sprite")
	assert_false(Effects.has(held, "ward"), "no Ward from another Sprite")
	assert_true(Effects.stacks_of(other, "overcharged") > 0, "the other Sprite's own Empowered lands on itself")
	# Its own reach only itself.
	var kindled_other := Effects.stacks_of(other, "overcharged")
	sk._foe_acts(held, null, {"effect": "rally", "value": 2})
	assert_true(Effects.stacks_of(held, "overcharged") > 0, "its own Empowered lands on itself")
	assert_eq(Effects.stacks_of(other, "overcharged"), kindled_other, "and on nobody else")
	# Its own Cleanse lifts its own field: its pick, drawn as the round opens, is itself.
	assert_eq(sk.cleanse_target(held), held, "its Cleanse finds itself")
	held.ally_pick = sk.cleanse_target(held)
	sk._foe_acts(held, null, {"effect": "cleanse"})
	assert_eq(Effects.sealed_to(held), -1, "and lifts its own field")


## The turret held on its Sprite while tethered (Ryan, 30 November: "The turret should stay aimed at its
## target while tethered. The body can turn under it if it needs to for aiming the main guns or other
## animations"): a held aim keeps the turret's line on the field (its own turn plus the body's) on its
## bearing while the body pivots to aim a hull gun, over the turret's own acts, and lets go when asked.
func test_a_held_turret_keeps_its_line_while_the_body_turns_under_it() -> void:
	var v := MechView3D.make("white_rhino", "minerva", "clean", "", MechView3D.YAW_FRONT, Vector2i(96, 96), false)
	var rig := v.rig
	assert_true(rig.joints.has("turret"), "the Rhino's turret is a joint")
	rig.hold_aim("turret", 25.0)
	for k in range(60):
		rig.tick(1.0 / 30.0)
	assert_true(rig.aim_held("turret"), "held")
	assert_true(absf(_line(rig) - 25.0) < 1.0, "the turret on its bearing (%s)" % _line(rig))
	rig.aim(MechRig.BODY, -30.0, 1.0)   # the hull guns take aim the other way
	for k in range(12):
		rig.tick(1.0 / 30.0)
	assert_true(absf(rig.body_yaw() + 30.0) < 2.0, "the body has turned under it (%s)" % rig.body_yaw())
	assert_true(absf(_line(rig) - 25.0) < 1.0, "and the turret keeps its line on the field (%s)" % _line(rig))
	rig.release_aim("turret")
	for k in range(90):
		rig.tick(1.0 / 30.0)
	assert_false(rig.aim_held("turret"), "let go")
	v.free()


## The turret's line on the field: its own turn from rest plus the body's, degrees to the left.
func _line(rig: MechRig) -> float:
	var own := rad_to_deg((rig.joints["turret"] as Node3D).rotation.y - (rig._rest["turret"] as Vector3).y)
	return own + rig.body_yaw()


# ---------------------------------------------------------------- its branches (Ryan, 1 December)

const TOLL := {"id": "test_toll", "name": "Test Toll", "description": "", "effects": [{"trigger": "static", "effect": "field_toll", "value": 2}]}
const OPEN := {"id": "test_open", "name": "Test Open", "description": "", "effects": [{"trigger": "static", "effect": "open_field"}]}
const REBOOT_HUSH := {"id": "test_reboot_hush", "name": "Test Reboot Hush", "description": "", "effects": [{"trigger": "static", "effect": "reboot_enforcer"}]}
const ROUND_END := {"id": "test_round_end", "name": "Test Round End", "description": "", "effects": [{"trigger": "static", "effect": "enforcer_round_end", "value": 2, "status": "exposure", "stacks": 1}]}


## Warden I (Ryan, 1 December: "When an Inverted Sprite attacks, it loses 2 HP"; "Damage it after"):
## once its attack on the Rhino has landed, the Sprite its field holds loses the toll, off its HP
## alone, and one the toll fells has landed its blow first. A field laid without the step takes none.
func test_warden_i_a_held_sprite_loses_its_toll_after_each_attack_lands() -> void:
	var u := _rhino(Die.single(_lock()), 500)
	u.grant_passive(TOLL)
	var a := _foe(30, 6)
	var low := _foe(2, 6)
	var sk := _fight([u, _rhino(Die.single(_lock()), 500)], [a, low])
	assert_true(_use(sk, 0, 0, a), "the toll's field on the first")
	assert_true(_use(sk, 1, 0, low), "and a plain field on the low one")
	var lower: Unit = sk.mechs[1].unit
	var before := [u.shield + u.hull, lower.shield + lower.hull]
	sk.end_round()
	assert_true(u.shield + u.hull < int(before[0]), "its attack landed on its Rhino")
	assert_eq(a.hp, 28, "then it lost 2 HP")
	assert_true("\n".join(sk.log).contains("-2 HP (Inverted Polarity)"), "told as a change with its cause")
	assert_true(lower.shield + lower.hull < int(before[1]), "the low one's blow landed on its own Rhino")
	assert_true(low.alive(), "and a field without the step took nothing from it")
	var sk2 := _fight([_rhino(Die.single(_lock()), 500)], [_foe(2, 6)])
	sk2.mechs[0].unit.grant_passive(TOLL)
	var weak: Foe = sk2.field_foes()[0]
	var rhino: Unit = sk2.mechs[0].unit
	assert_true(_use(sk2, 0, 0, weak), "a toll's field on a Sprite at 2 HP")
	var had := rhino.shield + rhino.hull
	sk2.end_round()
	assert_true(rhino.shield + rhino.hull < had, "its blow lands first")
	assert_false(weak.alive(), "then the toll fells it")


## Warden II (Ryan, 1 December: "All Frames can target and damage Inverted Sprites"; "its changing the
## Inverted status to 'Cannot be targeted, damaged, or affected in any way by other Sprites'"): every
## Frame reaches the Sprite its field holds, aims at it and lays on it; its own side still does not,
## and it still picks its Rhino alone.
func test_warden_ii_every_frame_reaches_the_held_sprite_and_its_own_side_still_does_not() -> void:
	var u := _rhino(Die.single(_lock()))
	u.grant_passive(OPEN)
	var gun := Face.attack(3, L, [K.ABLATE])
	gun.ablate = 2
	var sk := _fight([u, _other(Die.single(gun))], [_foe(), _foe()])
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	var rhino: Skirmish.MechState = sk.mechs[0]
	var other: Skirmish.MechState = sk.mechs[1]
	assert_true(_use(sk, 0, 0, a), "the opened field on the first")
	assert_true(Skirmish.reaches(other, a), "another Frame reaches it")
	assert_true(sk.targets_for_face(other, Face.attack(3, L)).has(a), "and its die may aim at it")
	assert_false(Skirmish.reaches(b, a) or Skirmish.reaches(a, b), "its own side still does not, either way")
	assert_false(sk.own_side(b).has(a), "a rally or a cleanse of its pack still passes it by")
	assert_eq(Array(sk.targetable_mechs(a)), [rhino], "and it still picks its Rhino alone")
	assert_true(_use(sk, 1, 0, a), "the other Frame's gun at it")
	assert_eq(a.hp, 27, "its damage lands")
	assert_eq(Effects.stacks_of(a, "ablating"), 2, "and its riders")


## Peacekeeper I (Ryan, 1 December: "Reboot: The Enforcer Suppresses its target"): the Rhino's reboot
## Suppresses the Sprite its Enforcer is on, as the lock's Resolve does; nothing with the Enforcer
## docked.
func test_peacekeeper_i_its_reboot_suppresses_the_enforcers_sprite() -> void:
	var u := _rhino(Die.of([Face.attack(1, L), _lock()]))
	u.grant_passive(REBOOT_HUSH)
	var sk := _fight([u], [_foe(), _foe()])
	var a: Foe = sk.field_foes()[0]
	assert_true(sk.reboot_mech(0), "a reboot with the Enforcer docked")
	assert_false(a.is_suppressed(), "nothing Suppressed")
	sk.end_round()
	sk.start_round()
	assert_true(_use(sk, 0, 0, a), "a weapon sets the Enforcer on the first")
	sk.end_round()
	sk.start_round()
	assert_true(sk.reboot_mech(0), "the reboot")
	assert_true(a.is_suppressed(), "its Enforcer's Sprite is Suppressed")
	assert_true("\n".join(sk.log).contains("Suppressed (Rhino's Enforcer)"), "told as the lock's is")


## Peacekeeper II (Ryan, 1 December: "Round End: The Enforcer hits its target for 2 and applies 1
## Exposed"): as the round ends the Sprite its Enforcer is on takes a hit for 2, through its armour,
## and gains exactly 1 Exposed (its own count is 2), so it holds through the next player turn; nothing
## with the Enforcer docked.
func test_peacekeeper_ii_as_the_round_ends_the_enforcer_hits_its_sprite_and_exposes_it() -> void:
	var u := _rhino(Die.single(Face.attack(1, L)))
	u.grant_passive(ROUND_END)
	var a := _foe(30, 0)
	var b := _foe(30, 0)
	var sk := _fight([u], [a, b])
	sk.end_round()
	assert_eq([a.hp, b.hp], [30, 30], "the Enforcer docked: no hit")
	sk.start_round()
	assert_true(_use(sk, 0, 0, a), "a weapon sets the Enforcer on the first")
	assert_eq(a.hp, 29, "its own hit")
	sk.end_round()
	assert_eq(a.hp, 27, "the round's end: the Enforcer hits it for 2")
	assert_eq(Effects.stacks_of(a, "exposure"), 1, "and it gains exactly 1 Exposed")
	assert_eq(b.hp, 30, "the other is untouched")
	Effects.stack(a, Effects.STATUS["braced"], Effects.SKIRMISH, "foe:test", 1, Effects.DECAY_NONE)
	sk.start_round()
	sk.end_round()
	assert_eq(a.hp, 26, "a hit meets its armour: 2 less 1")


## The bot's prices for the branches: the reboot's Suppress at the lock's own price, the round end's
## hit and Exposed as a gap where the Enforcer moves, and the toll in the field's worth.
func test_the_bot_prices_the_warden_and_the_peacekeeper() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var u := _rhino(Die.of([Face.attack(1, L), _lock()]))
	var sk := _fight([u, _other()], [_foe(30, 8), _foe(30, 8)])
	var ms: Skirmish.MechState = sk.mechs[0]
	var a: Foe = sk.field_foes()[0]
	var b: Foe = sk.field_foes()[1]
	var plain_field := pol.invert_score(sk, ms, a, 2)
	assert_eq(Policy.reboot_worth(sk, ms), 0.0, "no reboot's Suppress without the step")
	assert_eq(pol.enforcer_round_gap(sk, ms, a), 0.0, "no round end without the step")
	u.grant_passive(TOLL)
	assert_true(pol.invert_score(sk, ms, a, 2) > plain_field, "the toll adds to the field's worth")
	u.grant_passive(REBOOT_HUSH)
	u.grant_passive(ROUND_END)
	assert_eq(Policy.reboot_worth(sk, ms), 0.0, "the Enforcer docked: nothing to Suppress")
	assert_true(pol.enforcer_round_gap(sk, ms, a) > 0.0, "moving it onto a Sprite brings the round end's hit and Exposed there")
	assert_true(_use(sk, 0, 0, a), "a weapon sets it on the first")
	assert_true(Policy.reboot_worth(sk, ms) > 0.0, "and a reboot would Suppress it")
	assert_eq(pol.enforcer_round_gap(sk, ms, a), 0.0, "nothing more onto the Sprite it is on")


## Warden II's field reads its own tip on its Sprite (Ryan, 1 December: "the change to the debuff text
## carries the rest"; his line "Cannot be targeted, damaged, or affected in any way by other Sprites"):
## the template is the field's own tip with his line in place of the isolation line and every other
## line the same, and the screen's tip for a Sprite such a field holds reads it, a plain field's the
## vocabulary's own.
func test_warden_ii_s_field_reads_its_own_tip_on_its_sprite() -> void:
	var db := ContentDB.load_default()
	var term := Terms.of_status("inverted_polarity")
	var base := str(Terms.entry(term, db)["codex"]).split("\n")
	var open := Templates.say("term.inverted_polarity_open").split("\n")
	assert_eq(open.size(), base.size(), "line for line with the field's own tip")
	var differ: Array[String] = []
	for k in range(base.size()):
		if base[k] != open[k]:
			differ.append(open[k])
	assert_eq(differ, ["Cannot be targeted, damaged, or affected in any way by other Sprites."] as Array[String], "his line in place of the isolation line, the rest the field's own")
	for opened in [false, true]:
		var u := _rhino(Die.single(_lock()))
		if opened:
			u.grant_passive(OPEN)
		var sk := _fight([u, _other()], [_foe(), _foe()])
		var held: Foe = sk.field_foes()[0]
		assert_true(_use(sk, 0, 0, held), "the lock")
		var s := SkirmishScreen.new()
		s.setup(sk)
		var tip: Dictionary = s.term_fills(held).get(term, {})
		if opened:
			assert_eq(str(tip.get("codex", "")), "\n".join(open), "an opened field's Sprite reads the Warden II tip")
		else:
			assert_false(tip.has("codex"), "a plain field's Sprite reads the vocabulary's own")
		s.free()
