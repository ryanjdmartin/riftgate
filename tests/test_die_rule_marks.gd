extends TestCase

## What the die prints for a rule, on synthetic pieces (Ryan, 17 December): a rule naming a status
## in that status's colour, the hold of a round by the buff its machine gains, no vent its reboot
## says already, a piece's cooling of its own machine at its foot in the cooling's blue, and the
## Booster's two uses one or the other, its act again on the rail while it buys an ally's turn.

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


func test_the_booster_glows_and_shows_its_act_again_over_an_ally_it_buys_a_turn() -> void:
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
	s._refresh(false)
	assert_false(s._dice[0].glow, "in the tray, no target: no glow")
	assert_false(s._dice[0].rail_tags().has(DieFaceView.RULE_MARKS["action_price"]), "and no act again on the rail")
	s._drag_from = 0
	s._drag_over = am
	s._refresh(false)
	assert_true(s._dice[0].glow, "held over the spent ally: it glows")
	assert_true(s._dice[0].rail_tags().has(DieFaceView.RULE_MARKS["action_price"]), "and shows its act again")
	sk.rerolls_left = 2
	s._refresh(false)
	assert_false(s._dice[0].glow or s._dice[0].rail_tags().has(DieFaceView.RULE_MARKS["action_price"]), "two rerolls cannot pay three: neither")
	sk.rerolls_left = 3
	s._drag_over = pm
	s._refresh(false)
	assert_false(s._dice[0].glow or s._dice[0].rail_tags().has(DieFaceView.RULE_MARKS["action_price"]), "over itself: neither")
	s.free()
