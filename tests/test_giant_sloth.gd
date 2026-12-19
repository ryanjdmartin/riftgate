extends TestCase

## The Giant Sloth's engines (Ryan's calls of 29 and 30 November), on a synthetic passive and gun:
## Power from every roll of its own die and every buff it gains, once a grant whatever its stacks, a
## store of two Charges, a Charge its step; a piece whose form is the level of the Charges its store
## holds, every one spent as it is used, the Power toward the next kept; the lights, aimed at any slot,
## a light on each slot of the wave that holds it, its heat paid as it fires and its hits landing as
## the round ends, each light its number on its slot with Spread and Penetrate round it, one use's hits
## with one Resolve; and Aftershock, a weapon's hit bringing another of its number a stack, a hit no use
## makes, gone as its carrier's turn ends. Power, Aftershock and their numbers are the engine's; the
## passive, the gun and their numbers are the test's.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT
const K := Face.Keyword
const FILL := {"id": "test_fill", "name": "Test Fill", "description": "", "effects": [
	{"trigger": "on_rolled", "effect": "stack_status", "value": "power"},
	{"trigger": "on_buffed", "effect": "stack_status", "value": "power", "stacks": 2}]}


## The gun as content writes one: the Penetrate shot, Disrupt and Sap at one Charge, the lights at two.
func _gun() -> Face:
	var f := Face.from_dict({"form_name": "Test Flash", "kind": "attack", "reach": "direct", "power": 5, "keywords": ["penetrate"], "penetrate": 3, "heat": 4,
		"level_store": "power", "levels": [
			{"form_name": "Test Slug", "kind": "attack", "reach": "direct", "power": 4, "keywords": ["disrupt", "sap"], "sap": 2, "heat": 4},
			{"form_name": "Test Burst", "kind": "attack", "reach": "indirect", "power": 6, "keywords": ["cleave", "penetrate", "aftershock"], "cleave": 2, "penetrate": 2, "aftershock": 1, "heat": 8, "lights": true}]})
	f.component = "test_gun"
	f.fixed = true
	return f


func _battery(hull: int = 100) -> Unit:
	var u := Unit.mech(1, "Battery", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = hull
	u.hull_max = hull
	u.die = Die.of([_gun(), Face.attack(3, L), Face.buff("braced", 2)])
	u.grant_passive(FILL)
	return u


func _other(d: Die = null) -> Unit:
	var u := Unit.mech(2, "Other", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	u.die = d if d != null else Die.single(Face.attack(3, L))
	return u


func _foe(hp: int = 60) -> Foe:
	return Foe.make("revenant", hp, 0)


func _fight(units: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1, 4)
	for u in units:
		sk.add_mech(u)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	return sk


## The grid cleared and the foes stood where a test says: [foe, rank, column] each; a massive foe in
## both slots of its column.
func _regrid(sk: Skirmish, cells: Array) -> void:
	for col in range(sk.columns):
		sk.front[col] = null
		sk.back[col] = null
	for cell in cells:
		var f: Foe = cell[0]
		sk._place(f, cell[1], cell[2])
		if f.is_massive():
			sk.back[int(cell[2])] = f


func _power(sk: Skirmish, mi: int = 0) -> int:
	return Effects.stacks_of(sk.mechs[mi].unit, "power")


func _set_power(sk: Skirmish, n: int, mi: int = 0) -> void:
	Effects.remove(sk.mechs[mi].unit, "power")
	if n > 0:
		Effects.stack(sk.mechs[mi].unit, Effects.STATUS["power"], Effects.SKIRMISH, "test", n)


## The Power a Charge takes, Power's own number (the engine's).
func _step() -> int:
	return int(Effects.STATUS["power"]["step"])


func _use(sk: Skirmish, mi: int, fi: int, target) -> bool:
	var ms: Skirmish.MechState = sk.mechs[mi]
	ms.assigned = false
	ms.face_index = fi
	return sk.assign(mi, target)


# ---------------------------------------------------------------- Power

func test_its_own_die_rolling_gives_power_and_no_other_die_does() -> void:
	var sk := _fight([_battery(), _other()], [_foe()])
	assert_eq(_power(sk), 1, "the round's roll of its own die")
	sk.rerolls_left = 5
	assert_true(sk.reroll([1]), "the other machine's die rerolled")
	assert_eq(_power(sk), 1, "another die's roll gives it none")
	assert_true(sk.reroll([0]), "its own die rerolled")
	assert_eq(_power(sk), 2, "a reroll is a roll of its die")
	assert_true(sk.reroll([0, 1]), "both rerolled at once")
	assert_eq(_power(sk), 3, "one roll of its own, one Power")


func test_every_buff_it_gains_gives_its_passive_s_power_once_whatever_its_stacks() -> void:
	var sk := _fight([_battery(), _other()], [_foe()])
	var u: Unit = sk.mechs[0].unit
	_set_power(sk, 0)
	Effects.grant_buff(u, "braced", 3, "test", sk.round)
	assert_eq(_power(sk), 2, "a buff of three stacks, the passive's two Power")
	_set_power(sk, 0)
	Effects.grant_buff(u, "barrier", 1, "test", sk.round)
	Effects.grant_buff(u, "barrier", 1, "test", sk.round)
	assert_eq(_power(sk), 4, "a Barrier and a second grant of it: each grant its two")
	_set_power(sk, 0)
	Effects.stack(u, Effects.STATUS["sapped"], Effects.SKIRMISH, "test", 2)
	assert_eq(_power(sk), 0, "a debuff gives none")
	Effects.grant_buff(u, "overcharged", 2, Effects.WHAT_IF, sk.round)
	assert_eq(_power(sk), 0, "nor a buff the bot only tries")
	Effects.grant_buff(sk.mechs[1].unit, "braced", 2, "test", sk.round)
	assert_eq(_power(sk), 0, "nor an ally's buff")
	# Its own buff spent on itself, as the squad's (the Shoring Jack on the battery).
	assert_true(_use(sk, 0, 2, sk.mechs[0]), "its own buff on itself")
	assert_eq(_power(sk), 2, "its two Power")


func test_power_holds_two_charges_and_the_overflow_is_lost() -> void:
	var sk := _fight([_battery()], [_foe()])
	var u: Unit = sk.mechs[0].unit
	var cap := int(Effects.STATUS["power"]["cap"])
	_set_power(sk, cap - 1)
	Effects.grant_buff(u, "braced", 1, "test", sk.round)
	assert_eq(_power(sk), cap, "a Power short of its cap and a buff's two: up to its cap, the rest lost")
	assert_eq(Effects.charges_of(u, "power"), 2, "two Charges, a Charge its step")
	assert_eq(Effects.store_cap(u, "power"), cap, "its cap the store's own")


# ---------------------------------------------------------------- the levels

func test_the_gun_goes_out_as_the_form_of_its_charges() -> void:
	var sk := _fight([_battery()], [_foe()])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	_set_power(sk, 0)
	var plain := sk.spend_face(ms)
	assert_true(plain.has(K.PENETRATE) and plain.power == 5, "no Charge: the Penetrate shot")
	_set_power(sk, 2 * _step() - 1)
	var one := sk.spend_face(ms)
	assert_true(one.has(K.DISRUPT) and one.sap == 2 and not one.has(K.PENETRATE) and one.power == 4, "one Charge, a Power short of two: Disrupt and Sap, a little lighter, no Penetrate")
	assert_eq(one.component, "test_gun", "the form stands in the gun's slot")
	_set_power(sk, 2 * _step())
	var two := sk.spend_face(ms)
	assert_true(two.lights and two.has(K.AFTERSHOCK) and two.power == 6, "two Charges: the lights")


func test_a_use_spends_every_charge_and_keeps_the_power_toward_the_next() -> void:
	var sk := _fight([_battery()], [_foe(), _foe()])
	var foe: Foe = sk.field_foes()[0]
	_set_power(sk, _step() + 2)
	assert_true(_use(sk, 0, 0, foe), "the gun at one Charge")
	assert_eq(_power(sk), 2, "its one Charge spent, the two toward the next kept")
	assert_eq(Effects.stacks_of(foe, "sapped"), 2, "the form that went out laid its Sap")
	_set_power(sk, 2 * _step())
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "the lights at two Charges")
	assert_eq(_power(sk), 0, "both Charges spent")
	_set_power(sk, _step() - 1)
	var hp := foe.hp
	assert_true(_use(sk, 0, 0, foe), "the gun at no Charge, a Power short of one")
	assert_eq(_power(sk), _step() - 1, "the Penetrate shot spends nothing")
	assert_true(foe.hp < hp, "and hits")


## Ryan, 2 December: "Gamma burst is salvo, tritium slug for the concussion, neutron flash for the
## basic". Each form is named, and the die's title and the log say the form in use.
func test_each_form_wears_its_own_name_on_the_die_and_in_the_log() -> void:
	var sk := _fight([_battery()], [_foe()])
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.face_index = 0
	var db := ContentDB.load_default()
	_set_power(sk, 0)
	assert_eq(EntryReadout.entry_name(sk.spend_face(ms), db), "Test Flash", "no Charge: the piece's own form, by its name")
	_set_power(sk, _step())
	assert_eq(EntryReadout.entry_name(sk.spend_face(ms), db), "Test Slug", "one Charge: its form's name")
	_set_power(sk, 2 * _step())
	var two := sk.entry_in_use(ms, sk.spend_face(ms), null)
	assert_eq(EntryReadout.entry_name(two, db), "Test Burst", "two Charges, the entry as its machine makes it: its form's name")
	assert_eq(Skirmish.entry_word(ms.unit, two), "Test Burst", "and the log says the form it fired")
	assert_eq(Face.from_dict(two.to_dict()).form_name, "Test Burst", "a form's name rides a save")


# ---------------------------------------------------------------- the lights

func test_the_lights_light_the_wave_that_holds_the_slot_aimed_at() -> void:
	var sk := _fight([_battery()], [_foe()])
	assert_eq(sk.light_wave(Vector2i(0, 0)), [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 1), Vector2i(1, 3)] as Array[Vector2i], "front-back-front-back")
	assert_eq(sk.light_wave(Vector2i(1, 3)), [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 1), Vector2i(1, 3)] as Array[Vector2i], "the same wave from any of its slots")
	assert_eq(sk.light_wave(Vector2i(1, 0)), [Vector2i(0, 1), Vector2i(0, 3), Vector2i(1, 0), Vector2i(1, 2)] as Array[Vector2i], "back-front-back-front")
	assert_eq(sk.light_aims().size(), 8, "every slot of the formation an aim, a Sprite's or an empty one")


func test_the_lights_pay_their_heat_now_and_land_nothing_until_the_round_ends() -> void:
	var foes := [_foe(), _foe(), _foe(), _foe(), _foe(), _foe(), _foe(), _foe()]
	var sk := _fight([_battery()], foes)
	_regrid(sk, [[foes[0], 0, 0], [foes[1], 0, 1], [foes[2], 0, 2], [foes[3], 0, 3], [foes[4], 1, 0], [foes[5], 1, 1], [foes[6], 1, 2], [foes[7], 1, 3]])
	var ms: Skirmish.MechState = sk.mechs[0]
	_set_power(sk, 2 * _step())
	var heat := ms.heat
	assert_false(_use(sk, 0, 0, foes[0]), "the lights aim at a slot, never a Sprite")
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "aimed at the front rank's first slot")
	assert_eq(ms.heat, heat + 8, "its heat paid as it fires")
	for f in foes:
		assert_eq(f.hp, 60, "no hit as it fires")
	assert_eq(sk.lights.size(), 1, "one use's lights stand")
	sk.end_round()
	# The wave front-back-front-back: under a light 6 and a stack; between lights 4 and two stacks in
	# an edge column, 6 and three in a middle one (the brief's table).
	var want := [[foes[0], 6, 1], [foes[1], 6, 3], [foes[2], 6, 1], [foes[3], 4, 2], [foes[4], 4, 2], [foes[5], 6, 1], [foes[6], 6, 3], [foes[7], 6, 1]]
	for w in want:
		var f: Foe = w[0]
		assert_eq(60 - f.hp, int(w[1]), "%s at front/back %d, column %d: its hits, no Aftershock of its own use" % [f.display_name, f.rank, f.column])
		assert_eq(Effects.stacks_of(f, "aftershocked"), int(w[2]), "a stack a hit, a centre's included")
	assert_true(sk.lights.is_empty(), "the lights burst and go")
	assert_eq(sk.light_bursts.size(), 1, "the burst recorded for the screen")


func test_a_massive_sprite_meets_each_light_once() -> void:
	var big := _foe(200)
	big.size = 2
	var sk := _fight([_battery()], [big])
	_regrid(sk, [[big, 0, 1]])
	_set_power(sk, 2 * _step())
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "the wave front-back-front-back")
	sk.end_round()
	assert_eq(200 - big.hp, 10, "a middle column: its own light's 6 and a clip from each side")
	assert_eq(Effects.stacks_of(big, "aftershocked"), 3, "three hits, three stacks")


func test_a_sprite_out_of_reach_is_passed_by_and_an_empty_slot_still_bursts() -> void:
	var aloft := _foe()
	var beside := _foe()
	var sk := _fight([_battery()], [aloft, beside])
	_regrid(sk, [[aloft, 0, 0], [beside, 0, 3]])
	Effects.stack(aloft, Effects.STATUS["aloft"], Effects.SKIRMISH, "test", 1)
	_set_power(sk, 2 * _step())
	assert_true(_use(sk, 0, 0, Vector2i(0, 2)), "the wave holding the front's first and third slots")
	sk.end_round()
	assert_eq(aloft.hp, 60, "an Aloft Sprite under a light is passed by")
	assert_eq(60 - beside.hp, 4, "the empty third slot's light still clips the Sprite beside it, and the last column's back light reaches it")


## Ryan, 1 December: "wrecked they should still go off - the salvo is launched at that point".
func test_a_wrecked_battery_s_lights_still_burst() -> void:
	var foe := _foe()
	var sk := _fight([_battery(), _other()], [foe])
	_regrid(sk, [[foe, 0, 0]])
	_set_power(sk, 2 * _step())
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "lights laid")
	sk.mechs[0].unit.hull = 0
	sk.end_round()
	assert_eq(60 - foe.hp, 6, "the salvo was launched: its light bursts on its slot")
	assert_eq(Effects.stacks_of(foe, "aftershocked"), 1, "its Aftershock with it")
	assert_true(sk.lights.is_empty(), "and the lights are gone")


## A Commit double on a synthetic passive (the Cassowary's at a full Spun Up, Ryan, 18 December).
const DOUBLE := {"id": "test_double", "name": "Double", "description": "", "effects": [
	{"trigger": "static", "effect": "commit_double", "value": "spun_up", "cap": 6, "times": 2}]}


## Ryan, 1 December: "I'd use the burst bonuses as fired". The burst brings the machine as it fired:
## a buff it carried then counts though it is gone by the round's end, one gained since never does,
## and what a weapon's use takes goes with the shot (a store spent whole at Commit, its double on the
## burst's base, a save kept).
func test_the_burst_brings_the_bonuses_as_fired() -> void:
	var foe := _foe()
	var sk := _fight([_battery()], [foe])
	_regrid(sk, [[foe, 0, 0]])
	var u: Unit = sk.mechs[0].unit
	u.grant_passive(DOUBLE)
	_set_power(sk, 2 * _step())
	Effects.grant_buff(u, "overcharged", 3, "test", sk.round)
	Effects.stack(u, Effects.STATUS["spun_up"], Effects.SKIRMISH, "test", 6, Effects.DECAY_NONE)
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "the lights fired Empowered and at a full Spun Up")
	assert_false(Effects.has(u, "spun_up"), "the shot takes its Spun Up as it fires")
	Effects.remove(u, "overcharged")
	Effects.grant_buff(u, "barrier", 1, "test", sk.round)   # a buff since: no bonus, and the burst never reads it
	var saved := SaveGame.clone_skirmish(sk)
	var kept: Foe = saved.field_foes()[0]
	sk.end_round()
	assert_eq(60 - foe.hp, 6 * 2 + 3, "its light bursts with what the shot carried, its base doubled before Empowered 3")
	saved.end_round()
	assert_eq(60 - kept.hp, 6 * 2 + 3, "a save keeps the double its light fired with")
	var copy := _fight([_battery()], [_foe()])
	var target: Foe = copy.field_foes()[0]
	_regrid(copy, [[target, 0, 0]])
	_set_power(copy, 2 * _step())
	assert_true(_use(copy, 0, 0, Vector2i(0, 0)), "the same shot, bare")
	Effects.grant_buff(copy.mechs[0].unit, "overcharged", 3, "test", copy.round)   # gained after it fired
	copy.end_round()
	assert_eq(60 - target.hp, 6, "a buff gained after the shot adds nothing")


func test_the_lights_ride_a_save_and_the_forecast_shows_the_burst() -> void:
	var foe := _foe()
	var sk := _fight([_battery()], [foe])
	_regrid(sk, [[foe, 0, 0]])
	_set_power(sk, 2 * _step())
	sk.mechs[0].face_index = 0
	var pv := sk.preview_round(0, Vector2i(0, 0))
	assert_eq(int(pv["foes"][foe]["hp"]), 54, "the forecast with the die in hand: the burst as the round ends")
	assert_true((pv["foes"][foe]["coming"] as Dictionary).has("aftershocked"), "and its Aftershock coming")
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "lights laid")
	var copy := SaveGame.clone_skirmish(sk)
	assert_eq(copy.lights.size(), 1, "a copy keeps them")
	assert_eq(copy.lights[0]["slots"], sk.lights[0]["slots"], "on the same slots")
	assert_eq(int(sk.preview_round()["foes"][foe]["hp"]), 54, "and the round's forecast bursts them")


func test_a_kill_at_the_burst_is_the_battery_s() -> void:
	var foe := _foe(5)
	var u := _battery()
	u.grant_passive({"id": "test_kill", "name": "Test Kill", "description": "", "effects": [{"trigger": "on_kill", "effect": "stack_status", "value": "overcharged"}]})
	var other := _foe()
	var sk := _fight([u], [foe, other])
	_regrid(sk, [[foe, 0, 0], [other, 0, 3]])
	_set_power(sk, 2 * _step())
	assert_true(_use(sk, 0, 0, Vector2i(0, 0)), "lights laid")
	var kills := sk.team_kills
	sk.end_round()
	assert_false(foe.alive(), "the burst kills")
	assert_eq(sk.team_kills, kills + 1, "a kill of the team's")
	assert_true(Effects.has(u, "overcharged"), "its kill trigger fires")


# ---------------------------------------------------------------- Aftershock

func test_aftershock_brings_another_hit_on_every_weapon_hit_and_none_of_its_own() -> void:
	var gun := Face.attack(3, L, [K.CLEAVE])
	gun.cleave = 1
	var a := _foe()
	var b := _foe()
	var sk := _fight([_other(Die.single(gun))], [a, b])
	_regrid(sk, [[a, 0, 0], [b, 0, 1]])
	Effects.stack(a, Effects.STATUS["aftershocked"], Effects.SKIRMISH, "test", 2)
	Effects.stack(b, Effects.STATUS["aftershocked"], Effects.SKIRMISH, "test", 1)
	assert_true(_use(sk, 0, 0, a), "a weapon with Spread at the first")
	assert_eq(60 - a.hp, 3 + 4, "its hit and Aftershock's, two a stack, once")
	assert_eq(60 - b.hp, 1 + 2, "a Spread hit sets it off too")
	assert_eq(Effects.stacks_of(a, "aftershocked"), 2, "the stacks stand until its turn ends")


func test_aftershock_s_hit_meets_armour_brittle_and_a_barrier() -> void:
	var a := _foe()
	var sk := _fight([_other(Die.single(Face.attack(3, L)))], [a])
	_regrid(sk, [[a, 0, 0]])
	Effects.stack(a, Effects.STATUS["aftershocked"], Effects.SKIRMISH, "test", 2)
	Effects.stack(a, Effects.STATUS["brittled"], Effects.SKIRMISH, "test", 1)
	a.armour = 1
	assert_true(_use(sk, 0, 0, a), "a weapon's hit")
	assert_eq(60 - a.hp, (3 + 1 - 1) + (4 + 1 - 1), "Brittle adds to both hits and the armour takes from both")
	var b := _foe()
	var sk2 := _fight([_other(Die.single(Face.attack(3, L)))], [b])
	_regrid(sk2, [[b, 0, 0]])
	Effects.stack(b, Effects.STATUS["aftershocked"], Effects.SKIRMISH, "test", 1)
	Effects.grant_buff(b, "barrier", 1, "test", sk2.round)
	assert_true(_use(sk2, 0, 0, b), "a weapon's hit on a Barrier")
	assert_eq(60 - b.hp, 2, "the Barrier eats the hit and its Aftershock lands")


func test_equipment_sets_off_no_aftershock() -> void:
	var probe := Face.attack(0, I, [K.SAP])
	var a := _foe()
	var sk := _fight([_other(Die.single(probe))], [a])
	_regrid(sk, [[a, 0, 0]])
	Effects.stack(a, Effects.STATUS["aftershocked"], Effects.SKIRMISH, "test", 3)
	assert_true(_use(sk, 0, 0, a), "a debuff's hit")
	assert_eq(a.hp, 60, "only a weapon's hit brings another")


func test_aftershock_goes_as_its_carriers_turn_ends() -> void:
	var a := _foe()
	var sk := _fight([_other()], [a])
	_regrid(sk, [[a, 0, 0]])
	Effects.stack(a, Effects.STATUS["aftershocked"], Effects.SKIRMISH, "test", 2)
	sk.end_round()
	assert_eq(Effects.stacks_of(a, "aftershocked"), 0, "every stack gone as its turn ended")
