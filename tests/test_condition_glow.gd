extends TestCase

## The glow of a condition met (Ryan, 14 December: "If a face has a condition that is met that
## enhances or changes it, regardless of the origin of that condition, it should pulse or glow";
## 15 December: "Anything you might consider a gate, an if-then being true. Ignores Armour is not
## a condition. It's on all the time ... Empowered is not a condition. It's also just on"), on
## synthetic pieces and passives: Skirmish.condition_met, the die's rail without the reminders,
## and the die on the screen.

const L := Face.Reach.DIRECT
const I := Face.Reach.INDIRECT


func _fight(f: Face, passive: Array = [], foes: Array = []) -> Skirmish:
	var sk := Skirmish.new(1, 3)
	var u := Unit.mech(0, "Test", Vector2i.ZERO)
	u.shield = 40
	u.shield_max = 40
	u.hull = 100
	u.hull_max = 100
	u.die = Die.single(f)
	if not passive.is_empty():
		u.grant_passive({"id": "test_glow", "name": "Glow", "description": "", "effects": passive})
	sk.add_mech(u)
	sk.add_foes(foes if not foes.is_empty() else [Foe.make("revenant", 20, 0), Foe.make("revenant", 20, 0), Foe.make("revenant", 20, 0)])
	sk.begin()
	sk.start_round()
	return sk


func _met(sk: Skirmish, target: Foe = null, taken: int = -1) -> bool:
	var ms: Skirmish.MechState = sk.mechs[0]
	return sk.condition_met(ms, ms.face(), target, taken)


func test_a_plain_entry_and_an_always_on_rule_never_glow() -> void:
	var sk := _fight(Face.attack(4, L))
	var foe: Foe = sk.front[0]
	assert_false(_met(sk) or _met(sk, foe, 4), "a plain weapon: nothing to meet")
	var through := Face.attack(4, L)
	through.ignores_armour = true
	sk = _fight(through)
	assert_false(_met(sk) or _met(sk, sk.front[0], 4), "Ignores Armour is on all the time")
	sk = _fight(Face.attack(4, L))
	Effects.stack(sk.mechs[0].unit, Effects.STATUS["overcharged"], Effects.SKIRMISH, "test", 2)
	assert_false(_met(sk) or _met(sk, sk.front[0], 6), "Empowered is just on")
	var ray := Face.attack(4, L)
	ray.vents_all = true
	sk = _fight(ray)
	assert_false(_met(sk) or _met(sk, sk.front[0], 9), "spending heat is what it does")
	var burner := Face.attack(4, L)
	burner.spends_shield = true
	sk = _fight(burner)
	assert_false(_met(sk) or _met(sk, sk.front[0], 9), "burning the shield is what it does")


func test_a_printed_condition_glows_over_the_target_it_holds_on() -> void:
	var driver := Face.attack(4, L)
	driver.finisher = 2
	var sk := _fight(driver)
	var foe: Foe = sk.front[0]
	assert_false(_met(sk), "a finisher in the tray: no target, no glow")
	assert_false(_met(sk, foe, 4), "over a whole Sprite")
	foe.hp = 10
	assert_true(_met(sk, foe, 8), "at half its HP: it glows")
	var coriolis := Face.attack(2, L)
	coriolis.power_per_missing = 1
	coriolis.per_missing = 5
	sk = _fight(coriolis)
	foe = sk.front[0]
	foe.hp = 17
	assert_false(_met(sk, foe, 2), "short of a step missing")
	foe.hp = 15
	assert_true(_met(sk, foe, 3), "a step missing: the bonus is live")
	var salvo := Face.attack(4, L)
	salvo.kill_rerolls = 1
	sk = _fight(salvo)
	foe = sk.front[0]
	assert_false(_met(sk, foe, 4), "a reroll on a kill, no kill previewed")
	foe.hp = 4
	assert_true(_met(sk, foe, 4), "over a Sprite the blow would kill")


func test_a_store_that_pays_glows_in_the_tray() -> void:
	var flare := Face.attack(0, I, [Face.Keyword.EXPOSE])
	flare.charged = {"muster": 1, "keywords": ["suppress"]}
	var sk := _fight(flare, [{"trigger": "static", "effect": "muster", "value": 3, "cap": 2, "kill": 2}])
	var u: Unit = sk.mechs[0].unit
	Effects.remove(u, "muster")
	assert_false(_met(sk), "no Muster: the plain form")
	Effects.stack(u, Effects.STATUS["muster"], Effects.SKIRMISH, "test", 3, Effects.DECAY_NONE)
	assert_true(_met(sk), "its Muster will be paid")
	sk = _fight(Face.attack(4, L), [{"trigger": "static", "effect": "hit_charge", "value": "sustained_recoil", "cap": 5, "times": 2}])
	u = sk.mechs[0].unit
	Effects.stack(u, Effects.STATUS["sustained_recoil"], Effects.SKIRMISH, "test", 4, Effects.DECAY_NONE)
	assert_false(_met(sk), "a store one short")
	Effects.stack(u, Effects.STATUS["sustained_recoil"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_true(_met(sk), "full: the next weapon hit discharges it")
	sk.mechs[0].die = Die.single(Face.shield(4))
	assert_false(_met(sk), "a weapon's alone")


func test_a_passive_condition_glows_while_it_holds() -> void:
	var sk := _fight(Face.attack(4, L), [{"trigger": "on_attack", "effect": "add_damage", "value": 1, "when": "target_status", "status": "brittled"}])
	var foe: Foe = sk.front[0]
	assert_false(_met(sk) or _met(sk, foe, 4), "a bonus against a status the Sprite does not carry")
	Effects.stack(foe, Effects.STATUS["brittled"], Effects.SKIRMISH, "test", 1)
	assert_true(_met(sk, foe, 5), "it carries it")
	assert_false(_met(sk), "and in the tray, with no target, none")
	sk = _fight(Face.attack(4, L), [{"trigger": "on_attack", "effect": "multiply_printed", "value": 2, "when": "target_unhurt"}])
	foe = sk.front[0]
	assert_true(_met(sk, foe, 8), "an opener over a Sprite at Max HP")
	foe.hp -= 1
	assert_false(_met(sk, foe, 4), "and over a hurt one, none")
	sk = _fight(Face.attack(4, L), [{"trigger": "static", "effect": "grant_keyword", "value": "rapid", "weapon_only": true, "when": "self_status", "status": "sustained_recoil", "stacks": 2}])
	Effects.stack(sk.mechs[0].unit, Effects.STATUS["sustained_recoil"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_false(_met(sk), "a state its machine is short of")
	Effects.stack(sk.mechs[0].unit, Effects.STATUS["sustained_recoil"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_true(_met(sk), "its machine carries it: in the tray")
	sk = _fight(Face.attack(4, L), [{"trigger": "on_kill", "effect": "refill_shield"}])
	foe = sk.front[0]
	assert_false(_met(sk, foe, 4), "a kill's refill, no kill previewed")
	assert_true(_met(sk, foe, 20), "over a kill")


func test_a_rank_bonus_glows_on_its_rank_and_a_pair_over_both_never() -> void:
	var back: Foe = Foe.make("archer", 20, 0, true)
	var sk := _fight(Face.attack(4, I), [{"trigger": "on_attack", "effect": "add_damage", "value": 1, "when": "target_rank", "rank": "back", "reach": "indirect"}],
			[Foe.make("revenant", 20, 0), back])
	assert_eq(back.rank, 1, "the archer stands behind")
	assert_true(_met(sk, back, 5), "an Indirect weapon over the back rank")
	assert_false(_met(sk, sk.front[0], 4), "and over the front, none")
	sk = _fight(Face.attack(4, I), [
		{"trigger": "static", "effect": "grant_keyword", "value": "penetrate", "when": "target_rank", "rank": "back", "number": 1},
		{"trigger": "static", "effect": "grant_keyword", "value": "cleave", "when": "target_rank", "rank": "front", "number": 1}],
			[Foe.make("revenant", 20, 0), Foe.make("archer", 20, 0, true)])
	for foe in sk.field_foes():
		assert_false(_met(sk, foe, 4), "one of its two always holds: no condition")
	sk = _fight(Face.attack(4, L), [{"trigger": "static", "effect": "grant_keyword", "value": "cleave", "when": "sealed"}])
	assert_false(_met(sk) or _met(sk, sk.front[0], 4), "a form with a mark of its own is no condition here")


func test_the_rail_drops_a_conditions_reminder_and_keeps_an_always_on_rule() -> void:
	var d := DieFaceView.new()
	var driver := Face.attack(4, L)
	driver.finisher = 2
	driver.ignores_armour = true
	d.set_face(driver)
	var tags: Array = d.rail_chips().map(func(c: Dictionary) -> String: return str(c["tag"]))
	assert_true(tags.has("ignores_armour"), "Ignores Armour keeps its chip")
	assert_false(tags.has("finisher"), "the finisher's reminder is the readout's alone")
	assert_true(driver.rule_kinds().has("finisher"), "which still reads it out")
	var salvo := Face.attack(4, L)
	salvo.kill_rerolls = 1
	d.set_face(salvo)
	assert_eq(d.rail_chips().size(), 0, "a reroll on a kill: no chip")
	for kind in DieFaceView.CONDITION_KINDS:
		assert_true(DieFaceView.RULE_MARKS.has(kind) or DieFaceView.STATUS_MARKED.has(kind), "%s is a rule the readout marks" % kind)
	d.free()


func test_the_die_glows_in_the_tray_and_over_the_sprite_it_holds_on() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	for id in db.chassis.keys().slice(0, 3):
		sk.add_mech(db.make_mech(id))
	sk.add_foes([Foe.make("revenant", 20, 0), Foe.make("revenant", 20, 0)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var ms: Skirmish.MechState = sk.mechs[0]
	var driver := Face.attack(4, L)
	driver.finisher = 2
	ms.die = Die.single(driver)
	ms.face_index = 0
	ms.assigned = false
	var foe: Foe = sk.front[0]
	foe.hp = 8
	s._refresh(false)
	var base: bool = sk.condition_met(ms, ms.face())
	assert_eq(s._dice[0].glow, base, "in the tray the die shows what its machine holds")
	s._drag_from = 0
	s._drag_over = foe
	s._refresh(false)
	assert_true(s._dice[0].glow, "held over a Sprite at half its HP: it glows")
	var live: Array = s._live_faces(ms)
	assert_eq(bool(live[0]["glow"]), base, "the whole die's view carries each entry's glow")
	ms.assigned = true
	s._refresh(false)
	assert_false(s._dice[0].glow, "a spent die never glows")
	s.free()
