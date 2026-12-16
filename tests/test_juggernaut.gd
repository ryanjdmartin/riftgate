extends TestCase

## Juggernaut and its two directions (the Wild Boar's kit, Ryan, 3 December: "I think we keep it
## simple for T1"), on synthetic passives and pieces: held while a Barrier or Armoured stands, its
## weapons ignoring armour, its weapons Direct with Penetrate 2; Unstoppable's cleanse as it is
## gained, its immunity and Penetrate's stun; Unbreakable's Armoured kept to a third, rounded down,
## and its Armour on every hit of its weapons.

const L := Face.Reach.DIRECT
const FORM := {"id": "test_form", "name": "Form", "description": "", "effects": [
	{"trigger": "static", "effect": "juggernaut_form"},
	{"trigger": "static", "effect": "set_reach", "value": "direct", "when": "weapon"},
	{"trigger": "static", "effect": "grant_keyword", "value": "penetrate", "number": 2, "adds": true, "weapon_only": true}]}
const CLEANSING := {"id": "test_cleansing", "name": "Cleansing", "description": "", "effects": [
	{"trigger": "on_juggernaut", "effect": "cleanse_self"},
	{"trigger": "static", "effect": "immune", "value": "debuffs", "when": "juggernaut"}]}
const STUNNING := {"id": "test_stunning", "name": "Stunning", "description": "", "effects": [
	{"trigger": "static", "effect": "penetrate_suppress", "weapon_only": true}]}
const CARRYING := {"id": "test_carrying", "name": "Carrying", "description": "", "effects": [
	{"trigger": "static", "effect": "armoured_carry", "value": 3}]}
const WEIGHTED := {"id": "test_weighted", "name": "Weighted", "description": "", "effects": [
	{"trigger": "static", "effect": "armour_damage", "when": "juggernaut", "weapon_only": true}]}


## The Plow's shape: Armoured 2 on itself, Rapid.
func _plow() -> Face:
	return Face.from_dict({"kind": "buff", "status": "braced", "stacks": 2, "rounds": 1, "targets": "self", "keywords": ["rapid"]})


func _boar(faces: Array, passives: Array = [FORM]) -> Unit:
	var u := Unit.mech(0, "Boar", Vector2i.ZERO)
	u.shield = 40
	u.shield_max = 40
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of(faces)
	for p in passives:
		u.grant_passive(p)
	return u


func _fight(u: Unit, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1)
	sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


func test_juggernaut_holds_while_a_barrier_or_armoured_stands() -> void:
	var gun := Face.attack(3, L)
	var u := _boar([gun])
	assert_false(Effects.juggernaut(u), "bare, it holds none")
	assert_false(Effects.grants_ignore_armour(u, gun), "and its gun meets armour")
	Effects.grant_buff(u, "braced", 2, "test", 1)
	assert_true(Effects.juggernaut(u), "Armoured: Juggernaut")
	assert_true(Effects.grants_ignore_armour(u, gun), "its weapons ignore armour while it holds")
	Effects.remove(u, "braced")
	assert_false(Effects.juggernaut(u), "gone with the Armoured")
	Effects.grant_buff(u, "barrier", 1, "test", 1)
	assert_true(Effects.juggernaut(u), "a Barrier gives it too")
	var plain := _boar([gun], [])
	Effects.grant_buff(plain, "braced", 2, "test", 1)
	assert_false(Effects.juggernaut(plain), "no passive names it: none")
	assert_true(Effects.is_ability("juggernaut"), "an Ability, so no Purge takes it")


func test_its_weapons_are_direct_with_penetrate_two() -> void:
	var mortar := Face.from_dict({"kind": "attack", "reach": "indirect", "power": 3, "heat": 5})
	var probe := Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"]})
	var beam := Face.from_dict({"kind": "attack", "reach": "direct", "power": 2, "keywords": ["penetrate"], "penetrate": 2, "heat": 4})
	var u := _boar([mortar, probe, beam])
	assert_eq(Effects.effective_face(u, beam, null).number_of(Face.Keyword.PENETRATE), 4, "added to a gun's own Penetrate (Ryan, 16 December)")
	assert_eq(Effects.effective_reach(u, mortar), Face.Reach.DIRECT, "an Indirect gun turned Direct")
	assert_eq(Effects.effective_reach(u, probe), Face.Reach.INDIRECT, "a debuff keeps its reach")
	assert_eq(Effects.effective_face(u, mortar, null).number_of(Face.Keyword.PENETRATE), 2, "its weapons Penetrate 2")
	assert_false(Effects.effective_face(u, probe, null).has(Face.Keyword.PENETRATE), "equipment none")


func test_gaining_juggernaut_cleanses_once_and_turns_debuffs_away() -> void:
	var u := _boar([_plow(), Face.attack(3, L)], [FORM, CLEANSING])
	var sk := _fight(u, [Foe.make("revenant", 500, 0)])
	Effects.stack(u, Effects.STATUS["sapped"], Effects.SKIRMISH, "foe:test", 2)
	assert_true(Effects.has(u, "sapped"), "a Debuff a Sprite laid")
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	assert_true(sk.assign(0, ms), "the Plow on itself")
	assert_true(Effects.juggernaut(u), "Juggernaut gained")
	assert_false(Effects.has(u, "sapped"), "and with it the Debuff cleansed")
	assert_true("\n".join(sk.log).contains("gains Juggernaut"), "the log says it is gained")
	assert_eq(Effects.stack(u, Effects.STATUS["sapped"], Effects.SKIRMISH, "foe:test", 2), null, "a Debuff lands on nothing while it holds")
	Effects.grant_buff(u, "braced", 2, "test", sk.round)
	var told := sk.log.filter(func(line) -> bool: return str(line).contains("gains Juggernaut")).size()
	assert_eq(told, 1, "more Armoured on a Juggernaut gains nothing again")
	Effects.remove(u, "braced")
	Effects.stack(u, Effects.STATUS["sapped"], Effects.SKIRMISH, "foe:test", 2)
	assert_true(Effects.has(u, "sapped"), "without it a Debuff lands again")
	var bare := _boar([_plow()], [FORM])
	var sk2 := _fight(bare, [Foe.make("revenant", 500, 0)])
	Effects.stack(bare, Effects.STATUS["sapped"], Effects.SKIRMISH, "foe:test", 2)
	sk2.mechs[0].face_index = 0
	assert_true(sk2.assign(0, sk2.mechs[0]), "the Plow without the direction")
	assert_true(Effects.juggernaut(bare) and Effects.has(bare, "sapped"), "Juggernaut alone cleanses nothing")


func test_penetrate_suppresses_the_sprite_behind_and_not_the_target() -> void:
	var u := _boar([Face.attack(3, L)], [FORM, STUNNING])
	var front := Foe.make("revenant", 500, 0)
	var back := Foe.make("archer", 500, 0, true)
	var sk := Skirmish.new(1)
	sk.add_mech(u)
	sk.add_foes([front, back])
	sk.begin()
	for col in range(sk.columns):
		sk.front[col] = null
		sk.back[col] = null
	sk._place(front, 0, 0)
	sk._place(back, 1, 0)
	sk.start_round()
	sk.mechs[0].face_index = 0
	assert_true(sk.assign(0, front), "the gun at the front Sprite")
	assert_eq(500 - back.hp, 2, "Penetrate's 2 behind it")
	assert_true(sk.suppressed_through(back, sk.round), "the Sprite behind is Suppressed")
	assert_false(sk.suppressed_through(front, sk.round), "the target is not")


func test_armoured_keeps_a_third_rounded_down_as_its_turn_starts() -> void:
	var u := _boar([Face.attack(3, L)], [FORM, CARRYING])
	Effects.grant_buff(u, "braced", 7, "test", 1)
	Effects.turn_opens(u, 2)
	assert_eq(Effects.stacks_of(u, "braced"), 2, "7 to a third, rounded down")
	Effects.turn_opens(u, 3)
	assert_eq(Effects.stacks_of(u, "braced"), 0, "2 to none: the Plow's 2 alone carries nothing")
	Effects.grant_buff(u, "braced", 5, "test", 3)
	Effects.turn_opens(u, 4)
	assert_eq(Effects.stacks_of(u, "braced"), 1, "5 to 1")
	var plain := _boar([Face.attack(3, L)])
	Effects.grant_buff(plain, "braced", 7, "test", 1)
	Effects.turn_opens(plain, 2)
	assert_eq(Effects.stacks_of(plain, "braced"), 0, "without the direction it goes whole")


func test_its_weapons_add_its_armour_while_it_holds_juggernaut() -> void:
	var u := _boar([Face.attack(3, L)], [FORM, WEIGHTED])
	u.armour = 1
	var foe := Foe.make("revenant", 500, 0)
	var sk := _fight(u, [foe])
	sk.mechs[0].face_index = 0
	assert_true(sk.assign(0, foe), "no Juggernaut")
	assert_eq(500 - foe.hp, 3, "its gun's own 3")
	sk.end_round()
	sk.start_round()
	Effects.grant_buff(u, "braced", 2, "test", sk.round)
	var hp := foe.hp
	sk.mechs[0].face_index = 0
	assert_true(sk.assign(0, foe), "with Armoured 2 on its base 1")
	assert_eq(hp - foe.hp, 6, "3 and its whole Armour, 3")


func test_the_rage_is_immune_by_its_own_rule() -> void:
	var u := _boar([Face.attack(3, L)], [])
	Effects.stack(u, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1)
	assert_eq(Effects.stack(u, Effects.STATUS["sapped"], Effects.SKIRMISH, "foe:test", 2), null, "a raging Frame takes no Debuff")
	Effects.remove(u, "rage")
	Effects.stack(u, Effects.STATUS["sapped"], Effects.SKIRMISH, "foe:test", 2)
	assert_true(Effects.has(u, "sapped"), "and takes it again once its Rage ends")
