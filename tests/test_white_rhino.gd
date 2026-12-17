extends TestCase

## The White Rhino's engines (Ryan's kit of 14 December), on a synthetic passive and pieces: the Drone
## attaches as each round starts to the Sprite whose move this round deals the most in all (its blow,
## times its strikes, times the Frames a blow at every Frame lands on), read without its own Enforced,
## skipping a Sprite carrying Ward and one its machine cannot reach, staying where it is on a tie and
## where no Sprite intends damage; that Sprite carries Enforced (its blows 2 less, an Ability: no Ward
## turns it and no cleanse lifts it); weapons and debuffs Lure a Sprite they hit that carries Enforced;
## the field Lures, Saps and Suppresses its target where it carries Enforced, the Sap spent with the
## stunned turn; the Enforcer leaves with its machine's wreck, holds while its machine is Swallowed and
## docks while its Sprite is down; the armour the Rhino's tiers add; its branches of 16 December
## (Peacekeeper I keeping other Sprites' Buffs off, Peacekeeper II's Enforced at 2 that runs down and
## stays where the Enforcer left, Warden I's Armoured for each Sprite turned onto it, Warden II's Rapid
## for a use that Lures one); and the screen's Enforcer, beam, chips and tip. The statuses are the
## engine's; the passives and their numbers are the test's.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword
const DRONE := {"id": "test_drone", "name": "Test Drone", "description": "", "effects": [{"trigger": "static", "effect": "drone_attach"}, {"trigger": "on_attack", "effect": "lure_enforced"}]}
const STORM := {"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all"], "text": ""}
const BURST := {"id": "burst", "name": "Burst", "kind": "attack", "factor": 1.0, "strikes": 3, "weight": 1, "keywords": [], "text": ""}
const SWALLOW := {"id": "swallow", "name": "Swallow", "kind": "debuff", "effect": "swallow", "value": 2, "weight": 1, "text": ""}


func _rhino(d: Die, hull: int = 100) -> Unit:
	var u := Unit.mech(1, "Rhino", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = hull
	u.hull_max = hull
	u.die = d
	u.grant_passive(DRONE)
	return u


func _other(d: Die = null, uid: int = 2) -> Unit:
	var u := Unit.mech(uid, "Other", Vector2i.ZERO)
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


## The Magnetic Inversion Field as content builds it, its cooldown left out: Indirect, Lure, Sap 2,
## and the Suppress on a target carrying Enforced.
func _field() -> Face:
	var f := Face.attack(0, I, [K.LURE, K.SAP])
	f.sap = 2
	f.suppress_enforced = true
	return f


func _use(sk: Skirmish, mi: int, fi: int, target) -> bool:
	var ms: Skirmish.MechState = sk.mechs[mi]
	ms.assigned = false
	ms.face_index = fi
	return sk.assign(mi, target)


func _enforced(foes: Array) -> int:
	var n := 0
	for f in foes:
		n += Effects.stacks_of(f, "enforced")
	return n


# ---------------------------------------------------------------- the Drone's attach

func test_the_drone_attaches_as_the_round_starts_to_the_sprite_that_intends_the_most() -> void:
	var a := _foe(30, 4)
	var b := _foe(30, 8)
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)))], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_of(ms), b, "on the 8, the most this round")
	assert_eq(sk.drone_owner(b), ms, "its Enforced names its machine")
	assert_eq(_enforced([a, b]), 1, "one Enforced, never two")
	assert_true("\n".join(sk.log).contains("attaches to"), "told as it attaches")
	b.attack = 2
	sk.end_round()
	sk.start_round()
	assert_eq(sk.drone_of(ms), a, "next round onto the 4, now the most")
	assert_false(Effects.has(b, "enforced"), "and off the one it left")
	assert_eq(_enforced([a, b]), 1, "still one")


## Total damage (Ryan, 14 December, of a hit at every Frame: "Total damage, yeah"): a blow at every
## Frame counts on each Frame it lands on, and a move's strikes count each.
func test_it_reads_total_damage_a_blow_at_every_frame_on_each_and_every_strike() -> void:
	var single := _foe(30, 5)
	var storm := _foe(30, 3)
	storm.actions = [STORM]
	var sk := _fight([_rhino(Die.single(Face.attack(1, L))), _other()], [single, storm])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_intent(ms, storm), 6, "3 at each of two Frames")
	assert_eq(sk.drone_intent(ms, single), 5, "5 at one")
	assert_eq(sk.drone_of(ms), storm, "the Storm, 6 in all")
	var burst := _foe(30, 2)
	burst.actions = [BURST]
	var s2 := _fight([_rhino(Die.single(Face.attack(1, L)))], [_foe(30, 5), burst])
	assert_eq(s2.drone_intent(s2.mechs[0], burst), 6, "2 three times")
	assert_eq(s2.drone_of(s2.mechs[0]), burst, "onto the three strikes of 2 over the one of 5")


## On a tie it stays, and with no Sprite intending damage it stays where it is (Ryan, 14 December:
## "Yes" to both); a Sprite whose move lands no blow, or a stunned one, intends none.
func test_on_a_tie_or_with_no_damage_intended_it_stays_where_it_is() -> void:
	var a := _foe(300, 4)
	var b := _foe(300, 6)
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)), 500)], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_of(ms), b, "on the 6")
	a.attack = 6
	sk._attach_drones()
	assert_eq(sk.drone_of(ms), b, "a tie with the first in the strike order: it stays")
	a.attack = 0
	b.attack = 0
	sk._attach_drones()
	assert_eq(sk.drone_of(ms), b, "no Sprite intends damage: it stays where it is")
	a.attack = 9
	Effects.stack(a, Effects.STATUS["suppressed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_eq(sk.drone_intent(ms, a), 0, "a stunned Sprite intends nothing")
	a.action = {"id": "mend", "name": "Mend", "kind": "buff", "effect": "heal", "value": 9, "weight": 1, "text": ""}
	Effects.remove(a, "suppressed")
	assert_eq(sk.drone_intent(ms, a), 0, "nor one whose move lands no blow")
	sk._attach_drones()
	assert_eq(sk.drone_of(ms), b, "so it stays")


## It reads each Sprite without its own Enforced, so it never leaves a Sprite for the damage its own
## Enforced takes off it.
func test_its_own_enforced_never_drives_it_off() -> void:
	var a := _foe(300, 8)
	var b := _foe(300, 4)
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)), 500)], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_of(ms), a, "on the 8")
	assert_eq(sk.foe_blow(a), 6, "which its Enforced holds to 6")
	b.attack = 7
	sk._attach_drones()
	assert_eq(sk.drone_intent(ms, a), 8, "read as the 8 it would deal were the Enforcer not there")
	assert_eq(sk.drone_of(ms), a, "so it stays over the 7")


## A Ward keeps it off (Ryan, 14 December: "Skip"): it takes the next, told why; and a Sprite its
## machine cannot reach (Phased's rule) is passed by.
func test_a_warded_sprite_and_one_out_of_reach_are_skipped() -> void:
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	Effects.stack(a, Effects.STATUS["ward"], Effects.SKIRMISH, "foe", 1, Effects.DECAY_NONE)
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)), 500)], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_of(ms), b, "its Ward keeps it off the 9: onto the 4")
	assert_true("\n".join(sk.log).contains(Templates.say("log.ward_keeps_off", {"target": a.display_name, "status": str(Effects.status_name("ward")), "name": "Rhino", "piece": Templates.say("log.enforcer")})), "told why")
	var c := _foe(300, 9)
	var d := _foe(300, 4)
	var s2 := _fight([_rhino(Die.single(Face.attack(1, L)), 500)], [c, d])
	s2._recall_drone(s2.mechs[0])
	Effects.grant_for_rounds(c, Effects.STATUS["phased"], "test", s2.round)
	s2._attach_drones()
	assert_eq(s2.drone_of(s2.mechs[0]), d, "a Phased 9 its machine cannot reach: onto the 4")


## Enforced (Ryan, 14 December: "Attacks Gain: Hit: -1 damage dealt", at 2 on his "I'm ok with
## Enforced going to 2"): every blow 2 less, an Ability (his "It could be tagged as ability?"), so no
## Ward turns it, no cleanse lifts it and the Paradox never counts it.
func test_enforced_takes_2_off_every_blow_and_is_an_ability() -> void:
	var a := _foe(300, 8)
	var u := _rhino(Die.single(Face.attack(1, L)), 500)
	var sk := _fight([u], [a])
	assert_true(Effects.has(a, "enforced"), "Enforced")
	assert_eq(sk.foe_blow(a), 6, "8 less 2")
	assert_eq(Effects.status_kind("enforced"), "ability", "an Ability")
	assert_false(Effects.TEAM_MARKS.has("enforced"), "no team mark: no Ward turns it, no cleanse lifts it")
	var had := u.shield + u.hull
	sk.end_round()
	assert_eq(had - (u.shield + u.hull), 6, "its blow lands at 6")


# ---------------------------------------------------------------- the Resolve's Lure

## Weapons and Debuffs Gain (Ryan, 14 December: "Resolve: If any sprite hit has Enforced, Lure it"):
## a weapon at the Sprite, a debuff at it and an area weapon that catches it beside its target each
## turn its pick to the Rhino; a use that never hits it leaves it, and so does another Frame's.
func test_weapons_and_debuffs_lure_an_enforced_sprite_they_hit() -> void:
	var gun := Face.attack(1, L)
	var sap := Face.attack(0, I, [K.SAP])
	sap.sap = 1
	var spread := Face.attack(1, L, [K.CLEAVE])
	spread.cleave = 1
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	var c := _foe(300, 4)
	var sk := _fight([_rhino(Die.of([gun, sap, spread]), 500), _other(null)], [a, b, c])
	var rhino: Skirmish.MechState = sk.mechs[0]
	var other: Skirmish.MechState = sk.mechs[1]
	assert_eq(sk.drone_of(rhino), a, "on the 9")
	a.target = other
	assert_true(_use(sk, 0, 0, c), "a weapon at another Sprite")
	assert_eq(a.target, other, "never hit: its pick stands")
	assert_true(_use(sk, 1, 0, a), "another Frame's weapon at it")
	assert_eq(a.target, other, "another Frame's use lures nothing")
	assert_true(_use(sk, 0, 0, a), "the Rhino's weapon at it")
	assert_eq(a.target, rhino, "Lured onto the Rhino")
	a.target = other
	assert_true(_use(sk, 0, 1, a), "a debuff at it")
	assert_eq(a.target, rhino, "Lured")
	a.target = other
	assert_true(_use(sk, 0, 2, b), "an area weapon at its neighbour")
	assert_eq(a.target, rhino, "caught beside its target, Lured")


## Two Rhinos: each one's weapon Lures a Sprite carrying either's Enforced.
func test_any_enforced_sprite_is_lured_whichever_drone_is_on_it() -> void:
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	var second := _rhino(Die.single(Face.attack(1, L)), 500)
	second.id = 2
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)), 500), second], [a, b])
	var one: Skirmish.MechState = sk.mechs[0]
	var two: Skirmish.MechState = sk.mechs[1]
	assert_eq(sk.drone_of(one), a, "the first Rhino's on the 9")
	assert_eq(sk.drone_of(two), a, "and the second's")
	assert_eq(_enforced([a, b]), 2, "two Enforced, one a Frame, its blows each 2 less")
	a.target = one
	assert_true(_use(sk, 1, 0, a), "the second Rhino's weapon at it")
	assert_eq(a.target, two, "Lured onto the second")


# ---------------------------------------------------------------- the field

## The field (Ryan, 14 December: "Debuff, Indirect, Cooldown 1, Heat 3. Lure. Sapped 2. If the target
## has Enforced, it gains Suppressed"): on a Sprite without Enforced it Lures and Saps; on one carrying
## Enforced it Suppresses it too, and its Sapped goes with the stunned turn (his "Your read is correct
## with my intent").
func test_the_field_lures_saps_and_suppresses_its_target_where_it_carries_enforced() -> void:
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	var u := _rhino(Die.single(_field()), 500)
	var other := _other(null)
	var sk := _fight([u, other], [a, b])
	var rhino: Skirmish.MechState = sk.mechs[0]
	a.target = sk.mechs[1]
	b.target = sk.mechs[1]
	assert_eq(sk.drone_of(rhino), a, "the Enforcer on the 9")
	assert_true(_use(sk, 0, 0, b), "the field at the 4")
	assert_eq(b.target, rhino, "Lured")
	assert_eq(Effects.stacks_of(b, "sapped"), 2, "Sapped 2")
	assert_false(b.is_suppressed(), "no Enforced: no stun")
	assert_true(_use(sk, 0, 0, a), "the field at the 9")
	assert_true(a.is_suppressed(), "Enforced: Suppressed")
	assert_eq(Effects.stacks_of(a, "sapped"), 2, "and Sapped")
	assert_eq(a.target, rhino, "and Lured")
	var rhino_had := u.shield + u.hull
	var other_had := other.shield + other.hull
	sk.end_round()
	assert_eq(other.shield + other.hull, other_had, "nothing reaches the other Frame")
	assert_eq(rhino_had - (u.shield + u.hull), 2, "the 4 lands on the Rhino Sapped to 2, the 9 stunned")
	assert_eq(Effects.stacks_of(a, "sapped"), 0, "its Sapped spent with its stunned turn")
	assert_eq(Effects.stacks_of(b, "sapped"), 0, "and the 4's with its turn")


## The field's Suppress lands as any Suppress does: a Numbed stack takes it in the stun's place.
func test_the_fields_suppress_meets_numbed_as_any_suppress() -> void:
	var a := _foe(300, 9)
	var sk := _fight([_rhino(Die.single(_field()), 500)], [a])
	Effects.stack(a, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_true(_use(sk, 0, 0, a), "the field at the Enforced Sprite")
	assert_false(a.is_suppressed(), "its Numbed takes the stun")
	assert_eq(Effects.stacks_of(a, "numbed"), 0, "and loses its stack")


# ---------------------------------------------------------------- where the Enforcer goes

## A wrecked Rhino's Enforcer leaves its Sprite (Ryan, 30 November: "If the Rhino leaves the field for
## any reason like wreck ... the tether should break"); a Swallowed one's holds where it was and picks
## no other while its Frame is out of the fight; a Sprite that falls leaves it docked until the next
## round starts.
func test_the_enforcer_leaves_with_its_wreck_holds_while_swallowed_and_docks_while_its_sprite_is_down() -> void:
	var killer := _foe(300, 60)
	var sk := _fight([_rhino(Die.single(Face.attack(1, L)), 1), _other(null)], [killer, _foe(300, 4)])
	var rhino: Skirmish.MechState = sk.mechs[0]
	rhino.unit.shield = 0
	killer.target = rhino
	assert_eq(sk.drone_of(rhino), killer, "on the 60")
	sk.end_round()
	assert_false(rhino.alive(), "its blow wrecks the Rhino")
	assert_false(Effects.has(killer, "enforced"), "and the Enforcer leaves its Sprite")
	assert_true("\n".join(sk.log).contains(Templates.say("log.let_go", {"name": "Rhino", "piece": Templates.say("log.enforcer"), "target": killer.display_name})), "told as it leaves")
	# Swallowed, it holds.
	var biter := _foe(300, 0)
	biter.actions = [SWALLOW, Foe.basic_action()]
	var x := _foe(300, 5)
	var y := _foe(300, 3)
	var s2 := _fight([_rhino(Die.single(Face.attack(1, L)), 500), _other(null)], [biter, x, y])
	var r2: Skirmish.MechState = s2.mechs[0]
	assert_eq(s2.drone_of(r2), x, "on the 5")
	biter.action = SWALLOW
	biter.target = r2
	s2.end_round()
	assert_true(Skirmish.is_swallowed(r2), "the Rhino is swallowed")
	y.attack = 9
	s2.start_round()
	assert_eq(s2.drone_of(r2), x, "its Enforcer holds where it was, though the 3 now intends 9")
	# Its Sprite down, docked until the next round.
	var p := _foe(300, 8)
	var q := _foe(300, 4)
	var s3 := _fight([_rhino(Die.single(Face.attack(1, L)), 500)], [p, q])
	var r3: Skirmish.MechState = s3.mechs[0]
	assert_eq(s3.drone_of(r3), p, "on the 8")
	p.hp = 0
	s3._clear_dead()
	assert_eq(s3.drone_of(r3), null, "its Sprite down: docked")
	s3.end_round()
	s3.start_round()
	assert_eq(s3.drone_of(r3), q, "out again onto the next as the round starts")


# ---------------------------------------------------------------- its tiers and branches

## The Rhino gains armour with its tiers (Ryan, 14 December: "one of the few that should gain armour as
## its tier is upgraded"), base armour 1 at tier one (his "going to 2 base armour at T1 is a whole lot of
## passive safety"): its chassis's own lift adds 1 a tier over the standard one, which carries none.
func test_the_rhino_gains_an_armour_a_tier_and_a_chassis_without_the_lift_does_not() -> void:
	var db := ContentDB.load_default()
	var tiers: Array = []
	for t in [1, 2, 3]:
		tiers.append(Effects.stat(db.make_mech("white_rhino", 0, Vector2i.ZERO, null, [], [], t), "armour"))
	assert_eq(tiers, [1, 2, 3], "armour 1, 2 and 3 at tiers one to three")
	var other := ""
	for id in db.chassis.keys():
		if id != "white_rhino" and int(db.chassis[id].get("tier", 1)) == 1 and not db.chassis[id].has("tier_lift") and str(db.chassis[id].get("status", "")) != "planned":
			other = str(id)
			break
	assert_false(other.is_empty(), "a tier one chassis without its own lift")
	var base := Effects.stat(db.make_mech(other), "armour")
	assert_eq(Effects.stat(db.make_mech(other, 0, Vector2i.ZERO, null, [], [], 3), "armour"), base, "%s's armour holds through its tiers" % other)


## Both directions are offered (Ryan, 16 December: Warden's steps back with Peacekeeper's new ones): each
## a pick alone or mixed, and an upgrade offers either.
func test_both_directions_are_offered() -> void:
	var db := ContentDB.load_default()
	assert_eq(db.branch_error("white_rhino", ["warden", "warden"]), "", "Warden both steps")
	assert_eq(db.branch_error("white_rhino", ["peacekeeper", "peacekeeper"]), "", "Peacekeeper both steps")
	assert_eq(db.branch_error("white_rhino", ["warden", "peacekeeper"]), "", "or one of each")
	var offered: Array = db.upgrade_picks("white_rhino", [])
	offered.sort()
	assert_eq(offered, ["peacekeeper", "warden"], "an upgrade offers both")


const SHUT := {"id": "test_shut", "name": "Test Shut", "description": "", "effects": [{"trigger": "static", "effect": "enforced_shuts_buffs"}]}
const LINGER := {"id": "test_linger", "name": "Test Linger", "description": "", "effects": [{"trigger": "static", "effect": "enforced_lingers", "value": 2}]}
const DRAWN := {"id": "test_drawn", "name": "Test Drawn", "description": "", "effects": [{"trigger": "static", "effect": "drawn_armour", "value": 1}]}
const RAPID_LURE := {"id": "test_rapid_lure", "name": "Test Rapid Lure", "description": "", "effects": [{"trigger": "static", "effect": "rapid_on_lure"}]}


## A Sprite's move for the tests below.
func _move(effect: String, value: int = 2, kind: String = "buff") -> Dictionary:
	return {"id": "test_" + effect, "name": "Test " + effect.capitalize(), "kind": kind, "effect": effect, "value": value, "weight": 1, "text": ""}


## Peacekeeper I (Ryan, 16 December: "Enforced gains: This Sprite is unaffected by Buffs from its
## allies"): no Buff another Sprite lays lands on a Sprite carrying its Enforced (a brace at every Sprite
## and one beside, a rally, a Ward, Primed, Undying), each told as it is kept off; without the step every
## one lands.
func test_peacekeeper_i_keeps_every_other_sprites_buff_off_its_enforced_sprite() -> void:
	for mv in [["brace_all", "braced"], ["brace_beside", "braced"], ["rally", "overcharged"], ["ward_all", "ward"], ["prime", "primed"], ["revive_once_ally", "risen"]]:
		for shut in [true, false]:
			var u := _rhino(Die.single(Face.attack(1, L)), 500)
			if shut:
				u.grant_passive(SHUT)
			var b := _foe(300, 0)
			var a := _foe(300, 9)
			var sk := _fight([u], [b, a])
			assert_eq(sk.drone_of(sk.mechs[0]), a, "%s: the Enforcer on the 9" % mv[0])
			b.action = _move(str(mv[0]))
			b.ally_pick = a
			sk.end_round()
			var kept := Templates.say("log.enforced_keeps_off", {"target": a.display_name, "status": str(Effects.status_name("enforced")), "buff": str(Effects.status_name(str(mv[1])))})
			if shut:
				assert_false(Effects.has(a, str(mv[1])), "%s: none on the Enforced Sprite" % mv[0])
				assert_true("\n".join(sk.log).contains(kept), "%s: told as it is kept off" % mv[0])
			else:
				assert_true(Effects.has(a, str(mv[1])), "%s: without the step it lands" % mv[0])
				assert_false("\n".join(sk.log).contains(kept), "%s: and nothing is kept off" % mv[0])


## What Peacekeeper I leaves (the session's readings of 16 December): a Sprite's own Buff lands on itself
## and its other Buffs on the rest; a heal and a cleanse are no Buff, so they land; a Buff it carried
## before stays; and the forecasts (a rally coming, a Buff coming) read it as the move will land.
func test_peacekeeper_i_leaves_its_own_buffs_heals_cleanses_and_what_it_carried() -> void:
	var u := _rhino(Die.single(Face.attack(1, L)), 500)
	u.grant_passive(SHUT)
	var b := _foe(300, 12)
	var a := _foe(300, 9)
	var sk := _fight([u], [b, a])
	assert_eq(sk.field_foes()[0], b, "the 12 dealt first: it acts ahead of the 9")
	b.action = _move("rally")
	sk._attach_drones()
	assert_eq(sk.drone_of(sk.mechs[0]), a, "its rally intends no damage: the Enforcer onto the 9")
	assert_true(sk.buffs_reach(a, a), "its own Buffs reach it")
	assert_true(sk.buffs_reach(a, b), "and the others")
	assert_false(sk.buffs_reach(b, a), "another's reach it not")
	assert_true(sk.rallies_on(a).is_empty(), "no rally forecast on it")
	assert_false(sk.buffed_or_coming(a), "nor a Buff coming")
	sk._recall_drone(sk.mechs[0])
	assert_eq(sk.rallies_on(a).size(), 1, "the Enforcer gone: the rally reaches it again")
	assert_true(sk.buffed_or_coming(a), "and a Buff is coming")
	sk._attach_drones()
	assert_eq(sk.drone_of(sk.mechs[0]), a, "back on it")
	a.action = _move("brace_all", 2, "defend")
	b.action = _move("heal", 4, "defend")
	b.ally_pick = a
	a.hp = 200
	sk.end_round()
	assert_true(Effects.has(a, "braced"), "its own brace lands on it")
	assert_true(Effects.has(b, "braced"), "and on the other")
	assert_eq(a.hp, 204, "a heal is no Buff: it lands")
	var c := _foe(300, 0)
	var d := _foe(300, 9)
	Effects.stack(d, Effects.STATUS["overcharged"], Effects.SKIRMISH, "foe:test", 2)
	var v := _rhino(Die.single(Face.attack(1, L)), 500)
	v.grant_passive(SHUT)
	var s2 := _fight([v], [c, d])
	assert_eq(s2.drone_of(s2.mechs[0]), d, "the Enforcer on the 9")
	assert_true(Effects.has(d, "overcharged"), "the Empowered it carried before stays")
	Effects.stack(d, Effects.STATUS["brittled"], Effects.SKIRMISH, "mech", 2)
	c.action = _move("cleanse", 1, "defend")
	c.ally_pick = d
	s2.end_round()
	assert_false(Effects.has(d, "brittled"), "a cleanse is no Buff: it lands")


## Peacekeeper II (Ryan, 16 December: "When the Enforcer attaches to a Sprite, it gains Enforced 2
## instead. Enforced gains: Round end: Reduce Enforced by 1. At 0 stacks, remove Enforced"; "Yes it should
## re-up to 2 if it stays put. The spirit of the change is to allow 2 Enforced targets at once"): its
## Enforced lands at 2, its blows 2 less at any count; a stack goes as each round ends and is back as
## the next starts while the Enforcer stays, on a tie and with no damage intended too; a Sprite it leaves
## keeps its stacks and two carry it until they run out; one it comes back to is at 2, never more.
func test_peacekeeper_ii_lands_at_2_runs_down_and_stays_where_the_enforcer_left() -> void:
	var u := _rhino(Die.single(Face.attack(1, L)), 500)
	u.grant_passive(LINGER)
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	var sk := _fight([u], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	var named := str(Effects.status_name("enforced"))
	assert_eq(sk.drone_of(ms), a, "on the 9")
	assert_eq(Effects.stacks_of(a, "enforced"), 2, "at 2")
	assert_eq(sk.foe_blow(a), 7, "its blows 2 less: its stacks are its clock, never its strength")
	assert_true("\n".join(sk.log).contains(Templates.say("term.stacks", {"n": 2, "term": named})), "told at 2")
	sk.end_round()
	assert_eq(Effects.stacks_of(a, "enforced"), 1, "a stack gone as the round ends")
	sk.start_round()
	assert_eq(sk.drone_of(ms), a, "it stays on the 9")
	assert_eq(Effects.stacks_of(a, "enforced"), 2, "back to 2")
	sk.end_round()
	a.attack = 0
	b.attack = 0
	sk.start_round()
	assert_eq(sk.drone_of(ms), a, "no Sprite intends damage: it stays")
	assert_eq(Effects.stacks_of(a, "enforced"), 2, "and is back to 2")
	sk.end_round()
	a.attack = 9
	b.attack = 12
	sk.start_round()
	assert_eq(sk.drone_of(ms), b, "onto the 12")
	assert_eq(Effects.stacks_of(b, "enforced"), 2, "at 2")
	assert_eq(Effects.stacks_of(a, "enforced"), 1, "the 9 keeps its 1")
	assert_eq(sk.drone_owner(a), null, "with no Enforcer on it")
	assert_eq(sk.enforcers_of(a).size(), 1, "the Rhino's Enforced all the same")
	assert_eq(sk.enforcers_of(a)[0] if not sk.enforcers_of(a).is_empty() else null, ms, "its machine's")
	assert_eq(sk.foe_blow(a), 7, "its blows still 2 less")
	sk.end_round()
	assert_false(Effects.has(a, "enforced"), "run out as the round ends")
	assert_true("\n".join(sk.log).contains(Templates.say("log.loses", {"name": a.display_name, "status": named})), "told as it goes")
	assert_eq(Effects.stacks_of(b, "enforced"), 1, "the 12 down to 1")
	sk.start_round()
	a.attack = 20
	sk._attach_drones()
	assert_eq(sk.drone_of(ms), a, "onto the 20")
	assert_eq(Effects.stacks_of(b, "enforced"), 2, "the 12 keeps the 2 it was back to")
	b.attack = 30
	sk._attach_drones()
	assert_eq(sk.drone_of(ms), b, "and back to the 30 it left")
	assert_eq(Effects.stacks_of(b, "enforced"), 2, "at 2, never more")
	assert_eq(b.modifiers.filter(func(m) -> bool: return m.id == "enforced").size(), 1, "one Enforced")


## Under Peacekeeper II a wrecked Rhino's Enforced stays on its Sprite on its stacks, as on any Sprite its
## Enforcer leaves, and runs out as the rounds end.
func test_peacekeeper_ii_a_wrecks_enforced_runs_out_on_its_stacks() -> void:
	var killer := _foe(300, 60)
	var u := _rhino(Die.single(Face.attack(1, L)), 1)
	u.grant_passive(LINGER)
	var sk := _fight([u, _other(null)], [killer, _foe(300, 4)])
	var rhino: Skirmish.MechState = sk.mechs[0]
	rhino.unit.shield = 0
	killer.target = rhino
	assert_eq(sk.drone_of(rhino), killer, "on the 60")
	sk.end_round()
	assert_false(rhino.alive(), "its blow wrecks the Rhino")
	assert_eq(Effects.stacks_of(killer, "enforced"), 1, "its Enforced stays, a stack gone as the round ends")
	sk.start_round()
	assert_eq(Effects.stacks_of(killer, "enforced"), 1, "no re-up from a wreck")
	sk.end_round()
	assert_false(Effects.has(killer, "enforced"), "and runs out")


## Warden I (Ryan, 16 December: "When any Sprite changes its intended target to the White Rhino, the
## Rhino gains 1 Armoured. That way the commander power unambiguously works as well"): a Lure's turn
## gives 1 Armoured a Sprite turned, two at once two; a Sprite already on it, and the picks the round
## opens with, give none.
func test_warden_i_a_sprite_turned_onto_the_rhino_gives_it_armoured() -> void:
	var lure := Face.attack(0, I, [K.LURE])
	var wide := Face.attack(0, I, [K.LURE, K.CLEAVE])
	wide.cleave = 1
	var u := _rhino(Die.of([lure, wide]), 500)
	u.grant_passive(DRAWN)
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	var sk := _fight([u, _other(null)], [a, b])
	var rhino: Skirmish.MechState = sk.mechs[0]
	var other: Skirmish.MechState = sk.mechs[1]
	assert_eq(Effects.stacks_of(u, "braced"), 0, "the picks the round opens with give none")
	a.target = other
	assert_true(_use(sk, 0, 0, a), "the Lure at the 9")
	assert_eq(a.target, rhino, "turned onto the Rhino")
	assert_eq(Effects.stacks_of(u, "braced"), 1, "1 Armoured")
	assert_true("\n".join(sk.log).contains(Templates.say("log.gains", {"target": "Rhino", "n": 1, "status": str(Effects.status_name("braced"))})), "told")
	assert_true(_use(sk, 0, 0, a), "again, at a Sprite already on it")
	assert_eq(Effects.stacks_of(u, "braced"), 1, "no change: none")
	a.target = other
	b.target = other
	assert_true(_use(sk, 0, 1, b), "a Lure that reaches both")
	assert_eq([a.target, b.target], [rhino, rhino], "both turned")
	assert_eq(Effects.stacks_of(u, "braced"), 3, "1 Armoured each")


## Warden I reads every change of a pick onto the Rhino, its cause whatever it is (his "That way the
## commander power unambiguously works as well"): Decoy's turn, and a pick drawn again as a Sprite
## strikes because its Frame fell, its Armoured standing before the blow it drew.
func test_warden_i_decoy_and_a_pick_drawn_again_give_it_armoured_too() -> void:
	var u := _rhino(Die.single(Face.attack(1, L)), 500)
	u.grant_passive(DRAWN)
	var c := _foe(300, 9)
	var sk := Skirmish.new(1, 4)
	sk.add_mech(u)
	sk.add_mech(_other(null))
	sk.add_foes([c])
	sk.set_powers([{"id": "test_lure", "name": "Test Lure", "effect": "lure", "value": 0, "cooldown": 1, "ready": 0}])
	sk.begin()
	sk.start_round()
	c.target = sk.mechs[1]
	assert_true(sk.use_power(0, 0, c), "Decoy onto the Rhino")
	assert_eq(c.target, sk.mechs[0], "turned")
	assert_eq(Effects.stacks_of(u, "braced"), 1, "1 Armoured")
	var v := _rhino(Die.single(Face.attack(1, L)), 500)
	v.grant_passive(DRAWN)
	v.shield = 0
	var e := _foe(300, 9)
	var s2 := _fight([v, _other(null)], [e])
	e.target = s2.mechs[1]
	s2.mechs[1].unit.hull = 0
	var had := v.hull
	var blow := s2.foe_blow(e)
	s2.end_round()
	assert_eq(Effects.stacks_of(v, "braced"), 1, "its Frame down, the strike's pick drawn again onto the Rhino: 1 Armoured")
	assert_true(Effects.stat(v, "armour") >= 1, "on its armour")
	assert_eq(had - v.hull, blow - Effects.stat(v, "armour"), "standing before the blow it drew")


## Warden II (Ryan, 16 December: "Weapons and Debuffs gain: Resolve: If any Sprite was Lured, this gains
## Rapid"): a use whose Lure turns a Sprite onto the Rhino is Rapid from its Resolve, its die rolling
## again for free and the component dark for the round, told; the die's own component never carries it;
## a Lure that turns none (its Sprite already on the Rhino) gains nothing.
func test_warden_ii_a_use_that_lures_a_sprite_is_rapid() -> void:
	var lure := Face.attack(0, I, [K.LURE])
	var u := _rhino(Die.of([lure, Face.attack(1, L)]), 500)
	u.grant_passive(RAPID_LURE)
	var a := _foe(300, 9)
	var sk := _fight([u, _other(null)], [a])
	var ms: Skirmish.MechState = sk.mechs[0]
	a.target = sk.mechs[1]
	assert_true(_use(sk, 0, 0, a), "the Lure at the 9")
	assert_eq(a.target, ms, "turned onto the Rhino")
	assert_false(ms.assigned, "Rapid: the Rhino acts again")
	assert_eq(ms.face_index, 1, "its die rolled again, never onto the Lure")
	assert_true(Effects.is_entry_disabled(u, 0), "the Lure dark for the round")
	assert_false(ms.die.faces[0].has(K.RAPID), "the die's own component never carries it")
	assert_true("\n".join(sk.log).contains(" gains " + ContentDB.load_default().term_name("rapid")), "told")
	var v := _rhino(Die.of([Face.attack(0, I, [K.LURE]), Face.attack(1, L)]), 500)
	v.grant_passive(RAPID_LURE)
	var b := _foe(300, 9)
	var s2 := _fight([v, _other(null)], [b])
	b.target = s2.mechs[0]
	assert_true(_use(s2, 0, 0, b), "the Lure at a Sprite already on the Rhino")
	assert_true(s2.mechs[0].assigned, "turns none: no Rapid, its turn spent")
	assert_false(Effects.is_entry_disabled(v, 0), "and nothing dark")


# ---------------------------------------------------------------- the bot

## The bot's read of the kit (a first cut): the field's Suppress counted in what a use gains where its
## target carries Enforced and priced as a Suppress is there, nothing where it carries none; a field
## that stuns its target never prices a turn of its pick; the Resolve's Lure priced where a hit turns an
## Enforced Sprite off a glass Frame; the greedy rung lays the field where its stun saves the glass;
## Warden's prices are the next test's.
func test_the_bot_prices_the_fields_stun_and_the_lure() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var gun := Face.attack(1, L)
	var a := _foe(300, 9)
	var b := _foe(300, 9)
	var glass := _other(Die.single(Face.blank()))
	glass.shield = 0
	glass.shield_max = 0
	var u := _rhino(Die.of([_field(), gun]), 500)
	var sk := _fight([u, glass], [a, b])
	var ms: Skirmish.MechState = sk.mechs[0]
	var field: Face = ms.die.faces[0]
	var plain := _field()
	plain.suppress_enforced = false
	assert_eq(sk.drone_of(ms), a, "on the first 9, the tie's first")
	assert_eq(int(sk.use_gains(ms, field, a).get("suppressed", 0)), 1, "the field at it: a Suppress gained")
	assert_false(sk.use_gains(ms, field, b).has("suppressed"), "at the other: none")
	assert_true(Policy.field_stuns(sk, ms, field, a), "it stuns the Enforced Sprite")
	assert_false(Policy.field_stuns(sk, ms, field, b), "not the other")
	a.target = ms
	b.target = ms
	assert_true(pol.attack_score(sk, ms, field, a) > pol.attack_score(sk, ms, plain, a), "its stun adds to the field's price on the Enforced Sprite")
	assert_true(is_equal_approx(pol.attack_score(sk, ms, field, b), pol.attack_score(sk, ms, plain, b)), "and nothing on the other")
	Effects.stack(a, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	assert_false(Policy.field_stuns(sk, ms, field, a), "a Numbed stack first: no stun this use")
	Effects.remove(a, "numbed")
	var on_rhino := pol.attack_score(sk, ms, gun, a)
	a.target = sk.mechs[1]
	assert_true(pol.attack_score(sk, ms, gun, a) > on_rhino, "the weapon's Lure is worth the 7 it turns off the glass Frame")
	# The greedy rung, the field in hand: on the Enforced 12, whose stun saves the glass from the 3 and the 10.
	var g2 := _other(Die.single(Face.blank()))
	g2.shield = 0
	g2.shield_max = 0
	g2.hull = 9
	g2.hull_max = 9
	var big := _foe(300, 12)
	var small := _foe(300, 3)
	var s2 := _fight([_rhino(Die.single(_field()), 500), g2], [big, small])
	big.target = s2.mechs[1]
	small.target = s2.mechs[1]
	assert_eq(s2.drone_of(s2.mechs[0]), big, "the Enforcer on the 12")
	pol.play_round(s2, false)
	assert_true(big.is_suppressed(), "the greedy stuns the 12")


## The bot's read of Warden (16 December): a Lure's turn onto the Rhino is worth its Warden I Armoured too,
## standing through the blow it draws, the what-if leaving nothing behind; a use whose Lure turns a
## Sprite is worth its action again under Warden II, and a Lure that turns none promises none.
func test_the_bot_prices_wardens_armoured_and_rapid() -> void:
	var pol := Policy.make(Policy.GREEDY)
	var lure := Face.attack(0, I, [K.LURE])
	var u := _rhino(Die.of([lure, Face.attack(3, L)]), 500)
	u.shield = 0
	var a := _foe(300, 9)
	var sk := _fight([u, _other(null)], [a])
	var ms: Skirmish.MechState = sk.mechs[0]
	a.target = sk.mechs[1]
	var plain := pol.lure_score(sk, ms, [a])
	u.grant_passive(DRAWN)
	assert_true(pol.lure_score(sk, ms, [a]) > plain, "Warden I: the turn is worth its Armoured too")
	assert_eq(a.target, sk.mechs[1], "the what-if leaves its pick")
	assert_eq(Effects.stacks_of(u, "braced"), 0, "and no Armoured")
	var before := pol.attack_score(sk, ms, lure, a)
	u.grant_passive(RAPID_LURE)
	assert_true(pol.attack_score(sk, ms, lure, a) > before, "Warden II: a Lure that turns it acts again")
	assert_eq(Policy.turn_odds(sk, ms, [a], a, 0.0), 1.0, "it turns for sure")
	a.target = ms
	assert_eq(Policy.turn_odds(sk, ms, [a], a, 0.0), 0.0, "on the Rhino already: no turn, no Rapid")


# ---------------------------------------------------------------- the screen

## Steps a layer's clock in frames.
func _run(layer: EnforcerLayer, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		layer._process(1.0 / 30.0)
		t += 1.0 / 30.0


func _screen() -> SkirmishScreen:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	sk.add_mech(db.make_mech("white_rhino"))
	sk.add_mech(db.make_mech("badger"))
	var ghouls := Unit.pack(1, "ghouls", Vector2i.ZERO, "marsh", 2, 4, "revenant")
	var pack := db.foes_for(ghouls)
	for f in pack:
		f.hp = 300   # nothing here fells one
		f.hp_max = 300
	sk.add_foes(pack, ghouls)
	var s := SkirmishScreen.new()
	s.setup(sk)
	return s


## The Enforcer on the skirmish's screen (EnforcerLayer), headless on its placeholder: out of the bay
## and round the Sprite it attached to as the round started; onto another when it attaches there; a
## beat's hang over a Sprite that falls and home to dock; its spark on the Sprite it rings; and down
## with its machine.
func test_the_screen_flies_the_enforcer_to_its_sprite_and_home() -> void:
	var s := _screen()
	var sk := s.sk
	var layer: EnforcerLayer = s._enforcers
	assert_true(layer != null and layer.has_drones(), "a drone for the Rhino")
	var d = layer._drones[0]
	var ms: Skirmish.MechState = sk.mechs[0]
	var first := sk.drone_of(ms)
	assert_true(first != null, "attached as the first round started")
	_run(layer, 3.0)
	assert_eq(d.state, EnforcerLayer.RING_ON, "out and round it")
	assert_eq(d.goal, first, "the Sprite it rings")
	assert_true(d.node.visible, "drawn")
	layer.zap(0, 0.0)
	_run(layer, 0.05)
	assert_true(d.zap_t >= 0.0, "the spark plays")
	# Onto another Sprite as it attaches there.
	var second: Foe = null
	for f in sk.field_foes():
		if f != first and Skirmish.reaches(ms, f):
			second = f
			break
	sk._recall_drone(ms)
	var m := Effects.make(Effects.STATUS["enforced"], Effects.SKIRMISH, Skirmish.drone_source(ms))
	m.stacks = 1
	Effects.grant(second, m)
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
	sk._clear_dead()
	sk._attach_drones()
	_run(layer, 3.0)
	assert_eq(d.state, EnforcerLayer.RING_ON, "out again as it attaches")
	layer.machine_lost(0)
	assert_eq(d.state, EnforcerLayer.FALLING, "the wreck drops it")
	_run(layer, EnforcerLayer.FALL + 0.1)
	assert_eq(d.state, EnforcerLayer.GONE, "and it goes out")
	s.free()


## The field's beam (Ryan, 14 December: "We can adapt the existing visuals to the new kit, no need to
## throw them out completely. Not the turret aim hold, obviously"): the field's shot is the beam its
## seal wore, drawn by the layer in place of a trail; it reaches its Sprite, holds a beat and lets go.
## Its stun on the Sprite the Enforcer rings sparks the drone across.
func test_the_fields_shot_is_its_beam_reaching_holding_and_letting_go() -> void:
	var s := _screen()
	var sk := s.sk
	var layer: EnforcerLayer = s._enforcers
	var ms: Skirmish.MechState = sk.mechs[0]
	var fi := -1
	var gun := ""
	for k in range(ms.die.faces.size()):
		if EnforcerLayer.fires_field(ms.die.faces[k]):
			fi = k
		elif ms.die.faces[k].is_weapon():
			gun = ms.die.faces[k].component
	assert_true(fi >= 0, "the Rhino's die carries its field")
	assert_true(layer.draws_shot(0, ms.die.faces[fi].component), "the layer draws the field's shot")
	assert_false(not gun.is_empty() and layer.draws_shot(0, gun), "and no weapon's")
	assert_false(layer.draws_shot(1, ms.die.faces[fi].component), "nor another Frame's")
	var on := sk.drone_of(ms)
	assert_true(on != null, "the Enforcer out")
	_run(layer, 3.0)
	ms.face_index = fi
	assert_true(s._use_die(0, on), "the field on the Enforcer's Sprite")
	assert_true(on.is_suppressed(), "which it stuns")
	assert_eq(layer._fires.size(), 1, "its beam on its way")
	assert_true(layer._drones[0].zap_at >= 0.0, "and the drone's spark with the stun")
	var reached := false
	for k in range(60):
		_run(layer, 1.0 / 30.0)
		if layer._tethers.size() == 1 and is_equal_approx(layer._tethers[0].k, 1.0):
			reached = true
			break
	assert_true(reached, "the beam reaches its Sprite")
	assert_eq(layer._tethers[0].mi, 0, "from the Rhino")
	assert_eq(layer._tethers[0].foe, on, "onto its target")
	_run(layer, EnforcerLayer.HOLD + EnforcerLayer.SNAP + EnforcerLayer.LET_GO + 0.2)
	assert_true(layer._tethers.is_empty(), "it holds a beat and lets go")
	s.free()


## The drone's chips (Ryan, 9 December: "It should be ability coloured, and say 'Askari Enforcement
## Drone: Docked.'"; Enforced on the Sprite, 14 December): at home, its machine's Ability by its rule's
## name; out, no chip on its machine and the Sprite's Enforced in an Ability's colour, no debuff.
func test_the_drone_is_its_machines_ability_docked_and_the_sprite_wears_enforced() -> void:
	var foe := _foe(300, 0)
	var sk := Skirmish.new(1, 4)
	sk.add_mech(_rhino(Die.single(Face.attack(3, L))))
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_eq(sk.drone_of(sk.mechs[0]), null, "no Sprite intends damage: docked")
	var docked := Templates.say("chip.drone_docked", {"name": "Test Drone"})
	var rows: Array = s._mech_rows(0)
	var home := rows.filter(func(r: Array) -> bool: return str(r[2]) == docked)
	assert_eq(home.size(), 1, "docked, its machine wears the drone: %s" % str(rows))
	if home.size() == 1:
		assert_eq(str(home[0][4]), "ability", "an Ability's chip")
		assert_eq(UnitView.row_colour(home[0]), Palette.ROLE_ABILITY, "in the Ability's colour")
	foe.attack = 5
	sk._attach_drones()
	assert_eq(sk.drone_of(sk.mechs[0]), foe, "out on the Sprite")
	assert_false(s._mech_rows(0).any(func(r: Array) -> bool: return str(r[2]) == docked), "deployed, its machine wears none")
	var named := str(Effects.status_name("enforced"))
	var out := s._foe_rows(foe).filter(func(r: Array) -> bool: return str(r[2]) == named)
	assert_eq(out.size(), 1, "the Sprite wears Enforced: %s" % str(s._foe_rows(foe)))
	if out.size() == 1:
		assert_eq(str(out[0][5]), "", "no buff or debuff: an Ability")
		assert_eq(UnitView.row_colour(out[0]), Palette.ROLE_ABILITY, "in the Ability's colour")
	s.free()


## Peacekeeper's Enforced on the screen (16 December): under Peacekeeper II its chip counts its stacks, as
## a timer's, on a Sprite its Enforcer has left as well; its tip takes the lines the steps give it; the
## base kit's chip counts none and its tip is its own.
func test_the_enforced_chip_counts_its_clock_and_its_tip_takes_the_steps() -> void:
	var a := _foe(300, 9)
	var b := _foe(300, 4)
	var u := _rhino(Die.single(Face.attack(3, L)), 500)
	u.grant_passive(SHUT)
	u.grant_passive(LINGER)
	var sk := Skirmish.new(1, 4)
	sk.add_mech(u)
	sk.add_foes([a, b])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var ms: Skirmish.MechState = sk.mechs[0]
	assert_eq(sk.drone_of(ms), a, "on the 9")
	var named := str(Effects.status_name("enforced"))
	var on_a: Array = s._foe_rows(a).filter(func(r: Array) -> bool: return str(r[2]).begins_with(named))
	assert_eq(on_a.size(), 1, "the Sprite wears Enforced: %s" % str(s._foe_rows(a)))
	if on_a.size() == 1:
		assert_eq(str(on_a[0][1]), "2", "its chip counts its 2")
		assert_eq(str(on_a[0][2]), Templates.say("term.count", {"term": named, "n": 2}), "and says it")
	var n := "%+d" % Effects.status_value_static("enforced", "add_attack")
	var term := Terms.of_status("enforced")
	assert_eq(str((s.term_fills(a).get(term, {}) as Dictionary).get("codex", "")), Templates.say("term.enforced_shut_ticks", {"n": n}), "its tip takes both steps' lines")
	b.attack = 12
	sk._attach_drones()
	assert_eq(sk.drone_of(ms), b, "onto the 12")
	var left: Array = s._foe_rows(a).filter(func(r: Array) -> bool: return str(r[2]).begins_with(named))
	assert_eq(left.size(), 1, "the Sprite it left still wears Enforced")
	if left.size() == 1:
		assert_eq(str(left[0][1]), "2", "on its stacks")
	var c := _foe(300, 9)
	var v := Skirmish.new(1, 4)
	v.add_mech(_rhino(Die.single(Face.attack(3, L)), 500))
	v.add_foes([c])
	var s2 := SkirmishScreen.new()
	s2.setup(v)
	var plain: Array = s2._foe_rows(c).filter(func(r: Array) -> bool: return str(r[2]) == named)
	assert_eq(plain.size(), 1, "the base kit's chip")
	if plain.size() == 1:
		assert_eq(str(plain[0][1]), "", "counts none")
	assert_false((s2.term_fills(c).get(term, {}) as Dictionary).has("codex"), "and its tip is its own")
	s.free()
	s2.free()
