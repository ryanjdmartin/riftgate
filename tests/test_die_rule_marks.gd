extends TestCase

## What the die prints for a rule, on synthetic pieces (Ryan, 17 December): a rule naming a status
## in that status's colour, the hold of a round by the buff its machine gains, no vent its reboot
## says already, a piece's cooling of its own machine at its foot in the cooling's blue, and the
## Booster's two uses one or the other, its gear's act again while it buys an ally's turn,
## and a stepping die's box showing where a jump lands while the die is held over its target.

const L := Face.Reach.DIRECT


func _chip(d: DieFaceView, tag: String) -> Dictionary:
	for c in d.rail_chips():
		if str(c["tag"]) == tag:
			return c
	return {}


func test_a_rule_naming_a_status_wears_that_statuss_colour() -> void:
	var d := DieFaceView.new()
	var pin := Face.attack(2, L, [Face.Keyword.BRITTLE])
	pin.holds = "brittled"
	d.set_face(pin)
	var pinned := _chip(d, DieFaceView.status_mark(str(Effects.HOLDERS["brittled"])))
	assert_false(pinned.is_empty(), "the hold wears its pin's mark")
	assert_eq(pinned.get("colour"), Terms.status_colour(str(Effects.HOLDERS["brittled"])), "in the pin's own colour, a debuff's")
	assert_eq(Terms.status_colour(str(Effects.HOLDERS["brittled"])), Palette.ROLE_DEBUFF, "which is the debuff's red")
	assert_eq(EntryReadout._rule_mark(pin, "holds")["ink"], pinned["colour"], "and its readout line's mark the same")
	var front := Face.buff("overcharged", 2)
	front.front_status = "sapped"
	front.front_stacks = 2
	d.set_face(front)
	var sapped := _chip(d, DieFaceView.status_mark("sapped"))
	assert_eq(sapped.get("colour"), Terms.status_colour("sapped"), "what it lays in front of its target, that status's colour")
	var self_grant := Face.attack(2, L)
	self_grant.self_statuses = [{"status": "hardened", "stacks": 1, "cap": 3}]
	d.set_face(self_grant)
	assert_eq(_chip(d, DieFaceView.status_mark("hardened")).get("colour"), Terms.status_colour("hardened"), "what it grants its own machine, that buff's colour")
	var through := Face.attack(2, L)
	through.ignores_armour = true
	d.set_face(through)
	assert_eq(_chip(d, "ignores_armour").get("colour"), DieFaceView.rule_ink(), "a rule naming no status keeps the rules' ink")
	pin.rule_from["holds"] = "ability"
	d.set_face(pin)
	pinned = _chip(d, DieFaceView.status_mark(str(Effects.HOLDERS["brittled"])))
	assert_eq([pinned.get("colour"), pinned.get("frame")], [Palette.ROLE_ABILITY, "ability"], "one its machine wrote on it wears whence it came")
	d.free()


func test_a_rule_keeping_its_own_mark_wears_the_colour_of_the_status_it_lays() -> void:
	var d := DieFaceView.new()
	var stoker := Face.attack(2, L)
	stoker.self_ablate = 1
	d.set_face(stoker)
	var back := _chip(d, str(DieFaceView.RULE_MARKS["self_ablate"]))
	assert_false(back.is_empty(), "Ablate on itself keeps the flame turned back, never the keyword's plain Ablate")
	assert_eq(back.get("colour"), Terms.status_colour("ablating_mech"), "in the colour of the Ablate it lays on its own machine")
	assert_eq(Terms.status_colour("ablating_mech"), Palette.ROLE_DEBUFF, "a debuff's red")
	assert_eq(EntryReadout._rule_mark(stoker, "self_ablate")["ink"], back["colour"], "and its readout line's mark the same")
	var brace := Face.attack(2, L)
	brace.braces = 1
	d.set_face(brace)
	assert_eq(_chip(d, str(DieFaceView.RULE_MARKS["braces"])).get("colour"), Terms.status_colour("braced"), "a brace in the Armoured's colour, a buff's")
	var web := Face.attack(2, L)
	web.webs = true
	d.set_face(web)
	assert_eq(_chip(d, str(DieFaceView.RULE_MARKS["webs"])).get("colour"), Terms.status_colour("webbed"), "a web in the web's colour, a debuff's")
	d.free()


func test_a_rounds_hold_wears_the_buff_its_machine_gains() -> void:
	var tap := Face.from_dict({"kind": "buff", "status": "overcharged", "targets": "self", "holds_all": "overcharged"})
	var buff := str(Effects.ROUND_HOLDERS["overcharged"])
	assert_eq(DieFaceView.rule_mark(tap, "holds_all"), DieFaceView.status_mark(buff), "the buff's own mark, the same as its chip on the machine")
	assert_eq(DieFaceView.rule_colour(tap, "holds_all"), Terms.status_colour(buff), "in its colour")
	var none := Face.from_dict({"kind": "buff", "status": "overcharged", "targets": "self"})
	none.holds_all = "nothing_holds_this"
	assert_eq(DieFaceView.rule_mark(none, "holds_all"), "hold", "a hold with no buff of its own keeps the hold's mark")
	assert_eq(DieFaceView.rule_colour(none, "holds_all"), DieFaceView.rule_ink(), "in the rules' ink")


func test_a_vent_its_reboot_says_wears_no_chip() -> void:
	var d := DieFaceView.new()
	var ray := Face.attack(2, L)
	ray.vents_all = true
	ray.reboots = true
	d.set_face(ray)
	var tags := d.rail_tags()
	assert_true(tags.has(DieFaceView.RULE_MARKS["reboots"]), "the reboot's mark")
	assert_false(tags.has(DieFaceView.RULE_MARKS["vents_all"]), "and no vent beside it: the reboot says it")
	var said: Array = ray.rule_lines().map(func(l: Array) -> String: return str(l[0]))
	assert_true(said.has("vents_all"), "the readout still says when the heat goes")
	var vent := Face.attack(2, L)
	vent.vents_all = true
	d.set_face(vent)
	assert_true(d.rail_tags().has(DieFaceView.RULE_MARKS["vents_all"]), "a vent with no reboot keeps its chip")
	d.free()


func test_a_piece_that_cools_its_machine_prints_the_cooling_at_its_foot() -> void:
	var d := DieFaceView.new()
	var fists := Face.from_dict({"kind": "attack", "reach": "direct", "power": 5, "heat": 0, "self_vent": 3})
	d.set_face(fists)
	assert_eq(d.cost_marks(), [["coolant", 3, Palette.COOL, false]], "the cooling along the foot, by coolant's mark, in the cooling's blue")
	assert_false(d.rail_tags().has("coolant"), "and no chip on the rail")
	var hot := Face.from_dict({"kind": "attack", "reach": "direct", "power": 5, "heat": 2, "self_vent": 3})
	d.set_face(hot)
	assert_eq(d.cost_marks().map(func(c: Array) -> String: return str(c[0])), ["heat", "coolant"], "beside the heat it would add, after it")
	var m: Dictionary = EntryReadout._rule_mark(fists, "self_vent")
	assert_eq([m["glyph"], m["ink"], m["box"]], ["coolant", Palette.COOL, false], "its readout line headed as the foot prints it, bare")
	assert_ne(Palette.COOL, Palette.SHIELD, "a blue of its own, never the shield's")
	var live := fists.duplicate_face()
	live.cools_now = 1
	d.set_face(live)
	assert_eq(d.cost_marks(), [["coolant", 1, Palette.COOL, false]], "in a fight, what it would take off now")
	live.cools_now = 0
	d.set_face(live)
	assert_eq(d.cost_marks(), [["coolant", 0, Palette.COOL, false]], "a nought included")
	var ray := Face.from_dict({"kind": "attack", "reach": "direct", "power": 2, "vents_all": true, "reboots": true})
	d.set_face(ray)
	assert_false(d.cost_marks().any(func(c: Array) -> bool: return str(c[0]) == "coolant"), "a gun that vents it all prints no count off a fight")
	ray.cools_now = 4
	d.set_face(ray)
	assert_eq(d.cost_marks(), [["coolant", 4, Palette.COOL, false]], "in one, the heat it would vent now")
	d.free()


## The heat a cooling piece would take off its own machine now, as the spend takes it (Ryan, 17
## December: "is it possible to dynamically show the cooling to zero as a number like the knuckles
## does?"): a gun that vents it all, the whole gauge; one that cools by a count, as much of it as the
## gauge holds once the use's own heat has landed; and the die as shown carries it.
func test_the_die_shows_the_heat_a_cooling_piece_would_take_off_now() -> void:
	var fists := Face.from_dict({"kind": "attack", "reach": "direct", "power": 5, "heat": 0, "self_vent": 3})
	var hot := Face.from_dict({"kind": "attack", "reach": "direct", "power": 5, "heat": 1, "self_vent": 3})
	var ray := Face.from_dict({"kind": "attack", "reach": "direct", "power": 2, "vents_all": true, "power_per_heat": 1, "per_heat": 2})
	var plain := Face.attack(2, L)
	var sk := Skirmish.new(1)
	var u := Unit.mech(0, "A", Vector2i.ZERO)
	u.shield = 40
	u.shield_max = 40
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of([fists, hot, ray, plain])
	sk.add_mech(u)
	sk.add_foes([Foe.make("revenant", 300, 0)])
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	for case in [[0, 0, 1, 0], [2, 2, 3, 2], [5, 3, 3, 5]]:
		ms.heat = int(case[0])
		assert_eq([sk.use_cooling(ms, fists), sk.use_cooling(ms, hot), sk.use_cooling(ms, ray)], [case[1], case[2], case[3]], "at %d heat: the count as far as the gauge holds it, its own heat first; the vent all of it" % case[0])
		assert_eq(sk.shown_face(ms, fists).cools_now, case[1], "the die as shown carries it")
		assert_eq(sk.shown_face(ms, ray).cools_now, case[3], "and the ray's")
	assert_eq(sk.shown_face(ms, plain).cools_now, -1, "a piece that cools nothing carries none")


func test_what_a_piece_gains_during_a_status_is_its_readouts_line_never_a_chip() -> void:
	var d := DieFaceView.new()
	var fists := Face.from_dict({"kind": "attack", "reach": "direct", "power": 5, "during": {"status": "rage", "keywords": ["instant"]}})
	d.set_face(fists)
	assert_true(fists.rule_kinds().has("during"), "a rule of the piece's own")
	assert_false(d.rail_tags().has(DieFaceView.rule_mark(fists, "during")), "a condition: no chip on the rail, the machine's form marks it while it holds")
	var m: Dictionary = EntryReadout._rule_mark(fists, "during")
	assert_eq([m["glyph"], m["ink"]], [DieFaceView.chip_glyph(DieFaceView.status_mark("rage")), Terms.status_colour("rage")], "its readout line headed by the status's own mark, in its colour")
	d.free()


func test_a_spends_line_is_headed_by_the_count_it_spends() -> void:
	var tap := Face.from_dict({"kind": "buff", "status": "overcharged", "targets": "self", "spends": "essence", "spends_up_to": 5})
	var m: Dictionary = EntryReadout._rule_mark(tap, "spends")
	assert_eq([m["glyph"], m["ink"], m["box"]], [Terms.glyph(Terms.of_status("essence")), Terms.status_colour("essence"), false], "the count's own mark, bare, as the foot prints it")
	assert_false(str(m["glyph"]).is_empty(), "never an empty box")


func _booster() -> Face:
	return Face.from_dict({"kind": "buff", "team_rerolls": 1, "keywords": ["rapid"], "ally_action": {"rerolls": 3}})


func test_the_booster_says_one_use_or_the_other() -> void:
	var booster := _booster()
	var lines: Array = booster.rule_lines().filter(func(l: Array) -> bool: return str(l[0]) == "team_rerolls")
	assert_eq(str(lines[0][1]), Templates.say("rule.team_rerolls_self", {"n": 1}), "its reroll on itself alone")
	assert_true(booster.describe().contains(Templates.say("rule.team_rerolls_self", {"n": 1})), "and its whole text the same")
	var horn := Face.from_dict({"kind": "buff", "team_rerolls": 1, "targets": "self"})
	lines = horn.rule_lines().filter(func(l: Array) -> bool: return str(l[0]) == "team_rerolls")
	assert_eq(str(lines[0][1]), Templates.say("rule.team_rerolls", {"n": 1}), "a piece with no ally use: its reroll plain")


## The Booster's gear holds what it would do (Ryan, 17 December: "The immelman should change its icon
## when hovered to the appropriate one. When empowered, the default should be to show the extra action
## one, and change back to reroll when hovered over self"): its act again while a turn is for sale and
## over the ally it buys, glowing there; its reroll over itself and while none is.
func test_the_boosters_gear_holds_its_act_again_while_it_buys_a_turn_and_its_reroll_over_itself() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	for id in db.chassis.keys().slice(0, 3):
		sk.add_mech(db.make_mech(id))
	sk.add_foes([Foe.make("revenant", 300, 0), Foe.make("revenant", 300, 0)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var pm: Skirmish.MechState = sk.mechs[0]
	var am: Skirmish.MechState = sk.mechs[1]
	pm.die = Die.of([_booster(), Face.attack(2, L)])
	pm.face_index = 0
	pm.assigned = false
	am.assigned = false
	sk.rerolls_left = 3
	assert_false(sk.condition_met(pm, pm.face(), null, -1, am), "an ally yet to act: no turn to buy")
	am.assigned = true
	assert_true(sk.condition_met(pm, pm.face(), null, -1, am), "a spent ally, the price in hand: it buys a turn")
	assert_false(sk.condition_met(pm, pm.face(), null, -1, pm), "on itself it gains its reroll, no condition")
	var act := str(DieFaceView.RULE_MARKS["action_price"])
	var reroll := str(DieFaceView.RULE_MARKS["team_rerolls"])
	s._refresh(false)
	assert_false(s._dice[0].glow, "in the tray, no target: no glow")
	assert_eq(str(s._dice[0].gear()[0]), act, "a turn for sale: its gear holds its act again")
	assert_false(s._dice[0].rail_tags().has(act) or s._dice[0].rail_tags().has(reroll), "and neither on the rail: the gear holds one, and it does one or the other")
	s._drag_from = 0
	s._drag_over = am
	s._refresh(false)
	assert_true(s._dice[0].glow, "held over the spent ally: it glows")
	assert_eq(str(s._dice[0].gear()[0]), act, "its act again in its gear")
	assert_eq(DieFaceView.held_ink(s._dice[0].face, s._dice[0].gear()), DieFaceView.rule_ink(), "in the rules' ink")
	sk.rerolls_left = 2
	s._refresh(false)
	assert_false(s._dice[0].glow, "two rerolls cannot pay three: no glow")
	assert_eq(str(s._dice[0].gear()[0]), reroll, "and its reroll")
	sk.rerolls_left = 3
	s._drag_over = pm
	s._refresh(false)
	assert_false(s._dice[0].glow, "over itself: no glow")
	assert_eq(str(s._dice[0].gear()[0]), reroll, "its reroll in its gear")
	assert_false(s._dice[0].rail_tags().has(act), "and no act again on the rail")
	am.assigned = false
	s._drag_from = -1
	s._drag_over = null
	s._refresh(false)
	assert_eq(str(s._dice[0].gear()[0]), reroll, "in the tray with no turn for sale, its reroll")
	s.free()


## A stepping die's box shows its next chamber, and, while a Rapid or Instant entry is held over a
## target it may be spent on, the reroll's mark in its place, its act again a random roll (the
## Cassowary's: Ryan, 17 December, "spinner should keep the next, but change to the jump when its
## being hovered"; 18 December, "rapid or instant does a fully random roll").
func test_a_rapid_entry_held_over_its_target_shows_a_random_roll_in_the_box() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	for id in db.chassis.keys().slice(0, 3):
		sk.add_mech(db.make_mech(id))
	sk.add_foes([Foe.make("revenant", 300, 0)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var pm: Skirmish.MechState = sk.mechs[0]
	pm.unit.grant_passive({"id": "test_step", "name": "Step", "description": "", "effects": [{"trigger": "static", "effect": "step_die", "value": 1}]})
	var faces: Array = [Face.from_dict({"kind": "buff", "targets": "self", "keywords": ["rapid", "cleanse"]})]
	for p in [1, 2, 3]:
		var g := Face.attack(p, L)
		g.component = "test_gun_%d" % p
		faces.append(g)
	pm.die = Die.of(faces)
	pm.face_index = 0
	pm.assigned = false
	s._refresh(false)
	assert_eq(s._dice[0].next_face.component, "test_gun_1", "in the tray, its next chamber")
	assert_false(s._dice[0].next_random, "a step's")
	s._drag_from = 0
	s._drag_over = pm
	s._refresh(false)
	assert_true(s._dice[0].next_random, "held over its Frame, its act again a random roll")
	assert_eq(str(s._dice[0].passive_marks().back()[0]), "reroll", "the reroll's mark in the box")
	s._drag_over = null
	s._refresh(false)
	assert_false(s._dice[0].next_random, "held over nothing, its next chamber again")
	pm.face_index = 1
	s._drag_over = sk.front[0]
	s._refresh(false)
	assert_false(s._dice[0].next_random, "an entry that rolls nothing, held over its target, keeps its next chamber")
	s.free()
