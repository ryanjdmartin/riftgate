extends TestCase

## Drives the skirmish screen through its gesture and button handlers without a window, so a
## script error in the UI layer fails the suite instead of waiting for someone to tap it.


func _screen(seed_value: int = 3, massive: Foe = null) -> SkirmishScreen:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(seed_value)
	for id in ["badger", "clydesdale", "kite"]:
		sk.add_mech(db.make_mech(id))
	var ghouls := Unit.pack(1, "ghouls", Vector2i.ZERO, "marsh", 2, 4, "revenant")
	sk.add_foes(db.foes_for(ghouls), ghouls)
	var necros := Unit.pack(2, "necromancers", Vector2i.ZERO, "marsh", 2, 2, "ghost")
	sk.add_foes(db.foes_for(necros), necros)
	if massive != null:
		sk.add_foes([massive])
	var screen := SkirmishScreen.new()
	screen.setup(sk)
	return screen


## A foe's plate as the field draws it (UnitView.intent_chip), the screen refreshed for the move it
## shows now.
func _plate(s: SkirmishScreen, foe: Foe) -> Array:
	s._refresh(false)
	return s._foe_view_for(foe).intent_chip()


## The results `foe`'s blows take where they land, each on its Frame whether its line is drawn or not
## (ArrowLayer.plates), in the order they are drawn.
func _labels_from(s: SkirmishScreen, foe: Foe) -> Array:
	return _plates_from(s, foe).map(func(p: Array) -> String: return str(p[1]))


## The plates of `foe`'s results: [centre, text, colour, dashed, pulsing, where its line starts].
func _plates_from(s: SkirmishScreen, foe: Foe) -> Array:
	var fv := s._foe_view_for(foe)
	if fv == null:
		return []
	var from: Vector2 = s._arrows.get_global_transform().affine_inverse() * fv.intent_anchor_global()
	return s._arrows.plates.filter(func(p: Array) -> bool: return (p[5] as Vector2).is_equal_approx(from))


## The arrows the screen draws from one foe's intent, counted by where they start.
func _arrows_from(s: SkirmishScreen, foe: Foe) -> int:
	var fv := s._foe_view_for(foe)
	if fv == null:
		return 0
	var from: Vector2 = s._arrows.get_global_transform().affine_inverse() * fv.intent_anchor_global()
	return s._arrows.arrows.filter(func(x: Array) -> bool: return (x[0] as Vector2).is_equal_approx(from)).size()


## Jenny's heat lines (Ryan, 10 November: "The heat warning shouldn't fire every time, not
## anymore ... we only need to warn: -Every time we're overheating -The first time we reach over
## the warning threshold, but not again until we've got back under"): the warning once as a
## machine passes three quarters, silent while it stays there, armed again once it is seen back
## under; the overheat for every spend that heats a machine and leaves it over its cap.
func test_the_heat_warning_once_and_the_overheat_every_time() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	var cap := ms.heat_max
	var line := (cap * 3 + 3) / 4   # the first heat at three quarters or past
	assert_true(cap >= 8 and line < cap, "a cap with room between the warning and the burn")
	var before: Array = s._heats()
	ms.heat = line
	assert_eq(s._heat_hook(before), "heat_high", "past three quarters for the first time: warned")
	before = s._heats()
	ms.heat = line + 1
	assert_eq(s._heat_hook(before), "", "hotter and still past it: not again")
	before = s._heats()
	s.sk.mechs[1].heat += 1
	assert_eq(s._heat_hook(before), "", "another machine's spend, the first still hot: not again")
	# Back under and over again with no look between (an undo and the same spend): not again.
	before = s._heats()
	ms.heat = line
	assert_eq(s._heat_hook(before), "", "never seen back under: not again")
	before = s._heats()
	ms.heat = cap + 1
	assert_eq(s._heat_hook(before), "overheat", "over the cap: the overheat")
	before = s._heats()
	ms.heat = cap + 2
	assert_eq(s._heat_hook(before), "overheat", "heated again while over: the overheat, every time")
	before = s._heats()
	s.sk.mechs[1].heat += 1
	assert_eq(s._heat_hook(before), "", "a spend that heats another machine says nothing of the one already over")
	# The turn's end settles it at the cap, still past three quarters: no second warning.
	ms.heat = cap
	before = s._heats()
	s.sk.mechs[1].heat += 1
	assert_eq(s._heat_hook(before), "", "down from the overheat to its cap: not warned again")
	before = s._heats()
	ms.heat = cap + 1
	assert_eq(s._heat_hook(before), "overheat", "over again the next turn: the overheat again")
	# Cooled back under as a round opens, then past the line again: warned again.
	ms.heat = line - 1
	s._heat_rearm()
	before = s._heats()
	ms.heat = line
	assert_eq(s._heat_hook(before), "heat_high", "back under and over again: warned again")
	# Straight from cool to over the cap: the overheat alone, and no warning once it settles.
	var other: Skirmish.MechState = s.sk.mechs[2]
	other.heat = 0
	s._heat_rearm()
	before = s._heats()
	other.heat = other.heat_max + 1
	assert_eq(s._heat_hook(before), "overheat", "cool to over the cap in one spend: the overheat")
	other.heat = other.heat_max
	before = s._heats()
	assert_eq(s._heat_hook(before), "", "settled at its cap: no warning after the overheat")
	s.free()


func test_screen_builds_and_starts_round_one() -> void:
	var s := _screen()
	assert_eq(s.sk.round, 1, "round one started")
	assert_eq(s.sk.state, Skirmish.State.ASSIGN, "assigning")
	assert_eq(s._dice.size(), 3, "three dice views")
	assert_eq(s._end_btn.text, "END TURN", "one end button")
	assert_eq(s._mech_views.size(), 3, "three mech views")   # mechs are models; headless has no renderer and no sprite
	assert_true(s._dice[0].can_tap and s._dice[0].can_drag, "dice read and drag in the same phase")
	s.free()


## A die's gestures (Ryan, 30 October: "tap to inspect for dice"; 23 November: "Die face double
## tap needs to open a display of the whole die, with current buffs and debuffs applied to all
## faces. That leaves only hold to lock the die"): a tap opens its readout and a tap again closes
## it, one readout at a time with the units'; a double-tap opens the whole die at its live
## numbers, the one showing marked; a hold locks or unlocks it, the readouts left as they stand.
func test_a_tap_reads_a_die_a_double_tap_shows_the_die_and_a_hold_locks_it() -> void:
	var s := _screen()
	var d: DieFaceView = s._dice[0]
	assert_true(d.confirm_taps, "the tray's dice wait out the double-tap window")
	d.tapped.emit()
	assert_eq(s._pop, {"die": 0}, "a tap opens the die's readout")
	assert_true(s._details.visible and s._details_entry.visible, "shown, the entry's lines")
	assert_eq(s._details.fill_alpha, 1.0, "opaque over the log's lines")
	assert_false(s.locked[0], "and locks nothing")
	d.tapped.emit()
	assert_true(s._pop.is_empty() and not s._details.visible, "a tap on it again closes it")
	d.held.emit()
	assert_false(s.locked[0], "a hold locks nothing")
	assert_true(s._codex.visible, "it opens the whole die")
	assert_eq(s._codex._faces.get_child_count(), s.sk.mechs[0].die.faces.size(), "every entry a row")
	s._close_codex()
	s._on_mech_tapped(1)
	d.double_tapped.emit()
	assert_true(s.locked[0], "a double-tap locks")
	assert_true(d.locked, "the view shows the lock")
	assert_eq(s._pop, {"mech": 1}, "and leaves the readout open")
	d.double_tapped.emit()
	assert_false(s.locked[0], "a double-tap again unlocks")
	s._close_pop()
	s._replay_shade.visible = true
	d.tapped.emit()
	assert_true(s._pop.is_empty(), "a tap landing late, as the enemy's turn replays, opens nothing")
	s._replay_shade.visible = false
	s._on_mech_held(0)
	d.tapped.emit()
	assert_true(s._pop.is_empty(), "nor one under a codex opened meanwhile")
	s._close_codex()
	s.free()


## Every entry's targeting mark stands under its main mark, never a chip on its rail (Ryan, 2
## November: "Use a straight arrow for direct, and the curved arrow for indirect, and then
## standardize the width of those with the width of the 3 hex symbol"; 3 November: "putting
## targeting underneath"): an arrow under a weapon's sight or equipment's gear aimed at a foe,
## three hexes under a buff (an Integrated shield or vent alike) spent on machines ("center filled for
## self-only, left/right filled for ally only, all filled for self or ally"), the default
## included; a buff and a debuff one equipment mark. A reach over every ally or every foe is a
## keyword's chip.
func test_whom_a_piece_reaches_is_three_hexes_under_its_main_glyph() -> void:
	var shield := Face.shield(4)
	assert_eq(Glyphs.aim_for(shield), "aim_any", "itself or an ally, the default: all three lit")
	shield.targets = Face.Target.SELF
	assert_eq(Glyphs.aim_for(shield), "aim_self", "itself only: the middle")
	shield.targets = Face.Target.ALLY
	assert_eq(Glyphs.aim_for(shield), "aim_ally", "its allies only: the two beside it")
	shield.reaches_all = true
	assert_eq([Glyphs.aim_for(shield), shield.targets], ["aim_every_other_ally", Face.Target.EVERY_OTHER_ALLY], "its allies all at once: its targeting mode, Every Other Ally, its own cell dark under the arch (4 November)")
	assert_true(shield.keywords.is_empty(), "never a keyword")
	var team := Face.shield(4)
	team.reaches_all = true
	assert_eq([Glyphs.aim_for(team), team.targets], ["aim_every_ally", Face.Target.EVERY_ALLY], "itself and its allies all at once: Every Ally, its own cell lit")
	var vent := Face.vent(3)
	vent.targets = Face.Target.SELF
	assert_eq([Glyphs.primary_for(vent), Glyphs.aim_for(vent)], ["vent", "aim_self"], "a vent's steam over the middle hex")
	var buff := Face.buff("overcharged", 1)
	buff.targets = Face.Target.ALLY
	assert_eq([Glyphs.primary_for(buff), Glyphs.aim_for(buff)], ["equipment", "aim_ally"], "a buff: equipment's gear over the hexes")
	var gun := Face.attack(0)
	assert_eq([Glyphs.primary_for(gun), Glyphs.aim_for(gun)], ["equipment", "aim_direct"], "a debuff: the same gear over the straight line")
	assert_eq([Glyphs.primary_for(Face.attack(0, Face.Reach.INDIRECT)), Glyphs.aim_for(Face.attack(0, Face.Reach.INDIRECT))], ["equipment", "aim_indirect"], "or the lobbed one")
	assert_eq([Glyphs.primary_for(Face.attack(4)), Glyphs.aim_for(Face.attack(4))], ["weapon", "aim_direct"], "a weapon: its sight over the line")
	gun.reaches_all = true
	assert_eq([Glyphs.aim_for(gun), gun.reach], ["aim_every_foe", Face.Reach.EVERY_FOE], "over every foe: its targeting mode, Every Foe, and its own mark (4 November)")
	var lure := DieFaceView.new()
	lure.set_face(gun)
	assert_eq(lure.rail_tags(), [] as Array[String], "nothing on the rail: a targeting mode is its mark, never a chip")
	lure.free()
	assert_eq(Glyphs.aim_for(Face.empty_slot()), "", "a blank holds nothing")
	var d := DieFaceView.new()
	var own := Face.shield(4)
	own.targets = Face.Target.SELF
	own.add_keyword(Face.Keyword.CLEANSE)
	d.set_face(own)
	assert_eq(d.rail_tags(), ["cleanse"] as Array[String], "the rail carries its keyword and no self chip")
	own.targets = Face.Target.ALLY
	assert_eq(d.rail_tags(), ["cleanse"] as Array[String], "nor an ally chip")
	d.free()
	var db := ContentDB.load_default()
	var narrowed := 0
	for cid in db.components.keys():
		var comp: Dictionary = db.components[cid]
		if str(comp.get("status", "")) == "planned" or not (comp.get("face", null) is Dictionary):
			continue
		var f := db.build_face(comp["face"])
		var aim := Glyphs.aim_for(f)
		assert_true(aim.begins_with("aim_"), "%s: its main icon holds whom it is aimed at (%s)" % [cid, aim])
		assert_eq(aim in ["aim_self", "aim_ally", "aim_any", "aim_every_ally", "aim_every_other_ally"], f.on_machines(), "%s: the hexes on a piece spent on machines, a line of fire or the formation on one aimed at a foe" % cid)
		if f.on_machines() and f.targets != Face.Target.SELF_ALLY:
			narrowed += 1
	assert_true(narrowed > 0, "content narrows some (%d)" % narrowed)


## The main mark holds what the entry delivers (Ryan, 3 November: "moving the number inside of
## the icon"): equipment, which prints no number, holds what it grants or lays inside its gear (a
## buff's status; a debuff's first keyword that does something to a foe, in content's order; the
## mark of a rule of its own), and the rail never shows it twice; a shield and a vent in one entry
## is one mark, the shield and the steam (the Wake Diffuser, the Sutler's Hoist), its cooling a
## number the die prints, never a rule; a reload cools nothing, its shells its whole mark.
func test_the_main_mark_holds_what_an_entry_delivers() -> void:
	var buff := Face.buff("overcharged", 2)
	assert_eq(DieFaceView.inside_effect(buff), "overcharged", "a buff: its status inside the gear")
	var d := DieFaceView.new()
	d.set_face(buff)
	assert_false(d.rail_tags().has("overcharged"), "and never on the rail too")
	var lure := Face.attack(0, Face.Reach.EVERY_FOE, [Face.Keyword.LURE, Face.Keyword.CRYO])
	assert_eq(DieFaceView.inside_effect(lure), "lure", "a debuff: its first keyword that does something to a foe")
	d.set_face(lure)
	assert_eq(d.rail_tags(), ["cryo"] as Array[String], "the second effect on the rail, the first inside, Every Foe its targeting mark")
	var mines := Face.attack(0)
	mines.gathers_mines = true
	assert_eq(DieFaceView.inside_effect(mines), "mine", "a debuff whose effect is a rule of its own holds that rule's mark")
	d.set_face(mines)
	assert_false(d.rail_tags().has("mine"), "and the rail does not show it again")
	assert_eq(DieFaceView.inside_effect(Face.attack(4, Face.Reach.DIRECT, [Face.Keyword.ABLATE])), "", "a weapon holds its number, never a keyword")
	d.free()
	var hoist := Face.shield(3)
	hoist.vents = 2
	assert_eq(Glyphs.primary_for(hoist), "shield_vent", "a shield that cools: one mark, the shield and the steam")
	assert_eq(Glyphs.primary_for(Face.vent(3)), "vent", "a vent: the steam alone")
	assert_false(hoist.has_unique_rule(), "the Hoist's cooling is a number the die prints, never a rule")
	assert_false(hoist.rule_phrases().has("cools 2"), "nor a rule the hold lists")
	var reload := Face.vent(0)
	reload.reloads_ammo = 2
	assert_eq(Glyphs.primary_for(reload), "ammo", "a reload cools nothing: its shells and its number, no steam")


## A chip on a die entry wears the colour of what put it there (Ryan, 9 December, on the rule as
## proposed, "a chip on a die face takes the colour of whatever put it there": "So Primed would add a
## green ablate to a component, or colour an existing ablate green since its adding to it"): what the
## piece prints its own colour in a box, what a buff adds or raises the buff's green, what its
## machine's passive gives the Ability's white in the Ability's hexagon, what a Sprite did the
## debuff's red.
func test_a_die_chip_wears_the_colour_of_what_put_it_there() -> void:
	var own := Color(0.2, 0.4, 0.6)
	assert_eq(DieFaceView.source_look("", own), [own, ""], "printed: its own colour, boxed")
	assert_eq(DieFaceView.source_look("ability", own), [Palette.ROLE_ABILITY, "ability"], "a passive's, a form's or a module's: the Ability's white in its hexagon")
	assert_eq(DieFaceView.source_look("buff", own), [Palette.ROLE_BUFF, ""], "a buff's: green, boxed")
	assert_eq(DieFaceView.source_look("debuff", own), [Palette.ROLE_DEBUFF, ""], "a Sprite's doing: red, boxed")
	var gun := Face.attack(4, Face.Reach.DIRECT, [Face.Keyword.ABLATE])
	var plain := Face.attack(4, Face.Reach.DIRECT)
	var u := Unit.mech(0, "A", Vector2i.ZERO)
	u.die = Die.of([gun, plain])
	var d := DieFaceView.new()
	d.set_face(Effects.effective_face(u, gun))
	var ablate := _rail_chip_of(d, "ablate")
	assert_eq([ablate.get("colour"), ablate.get("frame")], [Glyphs.colour_for("ablate"), ""], "a printed Ablate: its own colour, boxed")
	Effects.stack(u, Effects.STATUS["primed"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	d.set_face(Effects.effective_face(u, gun))
	assert_eq(_rail_chip_of(d, "ablate").get("colour"), Palette.ROLE_BUFF, "Primed adding to it: the printed Ablate turned green")
	assert_false(gun.keyword_from.has(Face.Keyword.ABLATE), "on the entry in use alone, never the piece")
	d.set_face(Effects.effective_face(u, plain))
	assert_eq(_rail_chip_of(d, "ablate").get("colour"), Palette.ROLE_BUFF, "and the Ablate it adds to a gun that has none, green")
	var v := Unit.mech(0, "B", Vector2i.ZERO)
	var claw := Face.attack(2, Face.Reach.DIRECT)
	claw.component = "test_claw"
	v.die = Die.of([claw])
	v.grant_passive({"id": "test_quick", "name": "Quick", "description": "", "effects": [
		{"trigger": "static", "effect": "grant_keyword", "value": "rapid", "entry": "test_claw"}]}, "branch")
	d.set_face(Effects.effective_face(v, claw))
	var rapid := _rail_chip_of(d, "rapid")
	assert_eq([rapid.get("colour"), rapid.get("frame")], [Palette.ROLE_ABILITY, "ability"], "a Rapid its passive grants: the Ability's white in its hexagon")
	d.corrupted = 1
	assert_eq(_rail_chip_of(d, "corrupt").get("colour"), Palette.ROLE_DEBUFF, "a Corrupted entry: the Sprite's doing, red")
	d.free()


func _rail_chip_of(d: DieFaceView, tag: String) -> Dictionary:
	for c in d.rail_chips():
		if str(c["tag"]) == tag:
			return c
	return {}


## Every rule of its own an entry prints, or its machine writes on it, wears a mark of its own (Ryan,
## 9 December, of the one star they all wore: "I think it's worth trying to replace all stars"), an
## SVG mark the die draws: the spend alone wears none, its Essence the cost along the foot, and a
## further line of a keyword a merge carries colours that keyword's chip instead.
func test_every_rule_wears_a_mark_of_its_own() -> void:
	var unmarked := ["spends", "extra_lines"]
	var lined := ["swap"]   # a mark Glyphs draws in lines, no SVG (the Combat Translocator's, 30 October)
	for kind in DieFaceView.RULE_MARKS.keys():
		var m := str(DieFaceView.RULE_MARKS[kind])
		assert_eq(m.is_empty(), unmarked.has(kind), "%s: a mark, none for the spend and a carried line alone" % kind)
		if not m.is_empty():
			assert_true(Glyphs.has_mark(m) or lined.has(m), "%s: its mark, %s, is drawn" % [kind, m])
	for kind in Face.RULE_FIELDS:
		assert_true(DieFaceView.RULE_MARKS.has(kind) or DieFaceView.STATUS_MARKED.has(kind), "%s: in the table, or a status's own mark" % kind)
	var db := ContentDB.load_default()
	var seen := {}
	for cid in db.components.keys():
		var comp: Dictionary = db.components[cid]
		if str(comp.get("status", "")) == "planned" or not (comp.get("face", null) is Dictionary):
			continue
		var f := db.build_face(comp["face"])
		for kind in f.rule_kinds():
			seen[kind] = true
			if unmarked.has(kind):
				continue
			var m := DieFaceView.chip_glyph(DieFaceView.rule_mark(f, kind))
			assert_true(Glyphs.has_mark(m) or lined.has(m), "%s: its %s rule wears a drawn mark (%s)" % [cid, kind, m])
	assert_true(seen.size() > 10, "content prints many (%d)" % seen.size())


## What a machine's passive adds to an entry stands in its passive box at the rail's foot (Ryan, 4
## November: "Can't we just put the number in the cassowary-type box, call that the 'passive helper
## box' for all these types of effects?"): a stepping die's next entry by its main mark (the
## Cassowary's), the Skua's Ricochet strikes; never beside the main mark, never joined to its number.
## The Storm Petrel's zap stood there until its rework of 17 November.
func test_a_passive_adds_its_box_at_the_rails_foot() -> void:
	var picked := func(d: DieFaceView) -> Array:
		return d.passive_marks().map(func(m: Array) -> Array: return [m[0], DieFaceView.passive_plain(m[1])])
	var d := DieFaceView.new()
	d.set_face(Face.attack(4))
	assert_eq(picked.call(d), [], "a plain weapon: no box")
	d.set_face(Face.attack(3))
	d.next_face = Face.shield(5)
	assert_eq(picked.call(d), [["shield", "5"]], "a stepping die's next entry by its mark and its number (Ryan, 4 November: \"Maybe icon+face number?\")")
	d.next_face = Face.attack(6)
	assert_eq(picked.call(d), [["weapon", "6"]], "a weapon's blow")
	d.next_number = "8"
	assert_eq(picked.call(d), [["weapon", "8"]], "as it would deal it now, the screen's live blow")
	d.next_number = ""
	d.next_face = Face.attack(0, Face.Reach.INDIRECT, [Face.Keyword.LURE])
	assert_eq(picked.call(d), [["equipment", ""]], "equipment: its gear, no number (Ryan, 4 November: \"Why drop the equipment gear icon?\")")
	assert_eq((d.passive_marks()[0][1] as Array)[0][2], "lure", "and what it lays where a number would stand")
	var cooling := Face.shield(2)
	cooling.vents = 3
	d.next_face = cooling
	assert_eq(picked.call(d), [["", "2|3"]], "a shield that cools: the two numbers alone, shield | cool (Ryan, 4 November)")
	assert_eq((d.passive_marks()[0][1] as Array).map(func(r: Array) -> Color: return r[1]), [Palette.SHIELD, Palette.MUTED, Palette.HEAT], "each in its colour")
	d.free()
	var db := ContentDB.load_default()
	var next := Face.shield(5)
	next.component = str(db.components.keys()[0])
	var said := EntryReadout.next_chamber_line(next, 2, db)
	assert_eq(str(said["text"]), "Roll: Moves to II, %s." % db.component_name(next.component), "the tap popup names where the die steps (Ryan, 4 November)")
	assert_eq((said["marks"] as Array)[0]["passive"], ["shield", "5"], "headed by the box the die shows")


## Every number a main mark holds is one size, the size the widest of them fits (Ryan, 3 November:
## "you can measure max width just with the multi-strikes text"; 4 November, a weapon's strikes
## beside its sight as equipment's stacks are): a two-digit blow is the widest the sight holds,
## measured at DieFaceView.NUMBER_SIZE; it fits DieFaceView.NUMBER_ROOM, the room sits inside the
## sight's ring, and every weapon's, shield's and vent's number in content fits it.
func test_every_number_a_main_mark_holds_fits_at_one_size() -> void:
	var mono := Hud.mono()
	var px := DieFaceView.NUMBER_SIZE
	var width := func(t: String) -> float: return mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var db := ContentDB.load_default()
	var most := 1
	for cid in db.components.keys():
		var comp: Dictionary = db.components[cid]
		if str(comp.get("status", "")) == "planned" or not (comp.get("face", null) is Dictionary):
			continue
		var f := db.build_face(comp["face"])
		if not (f.is_weapon() or f.kind == Face.Kind.SHIELD or f.kind == Face.Kind.VENT):
			continue
		most = maxi(most, f.strikes)
		var text := str(f.power)
		assert_true(width.call(text) <= DieFaceView.NUMBER_ROOM, "%s: %s fits at the one size (%.0f)" % [cid, text, width.call(text)])
	assert_true(most > 1, "content strikes more than once (%d)" % most)
	assert_true(width.call("12") <= DieFaceView.NUMBER_ROOM, "the widest, a buffed two-digit blow, fits (%.0f)" % width.call("12"))
	var burst := Face.attack(2)
	burst.strikes = most
	var d := DieFaceView.new()
	d.set_face(burst)
	assert_eq(DieFaceView.die_number(burst), "2", "a weapon's number is a strike's blow alone; its strikes stand beside the sight")
	d.free()
	var s := DieFaceView.MAIN_W * 0.5
	var ring := s * Glyphs.SIGHT_RING - 1.2   # the ring's inner edge, half its line in
	var corner := Vector2(DieFaceView.NUMBER_ROOM * 0.5, mono.get_ascent(px) * 0.4).length()
	assert_true(corner + 2.0 <= ring, "the room's corners clear the sight's ring (%.1f inside %.1f)" % [corner, ring])
	# The ticks cross the ring inward (Ryan, 3 November: "have the sight lines extend inwards of
	# the circle"): the side ones stop short of the widest number.
	var side_tick := s * Glyphs.SIGHT_RING - s * 0.12
	assert_true(side_tick >= DieFaceView.NUMBER_ROOM * 0.5 + 1.0, "the side ticks' ends clear the room (%.1f past %.1f)" % [side_tick, DieFaceView.NUMBER_ROOM * 0.5])


## The die's tap waits out the double-tap window (Ryan, 30 October), so a double-tap never shows a
## tap's work, and the face lights from the touch until the tap lands, so the beat never reads as
## lag; a tap and then a hold or a drag is the hold or the drag. Without the wait (the waiting
## Swap's die, whose double-tap does nothing) a tap lands at once.
func test_a_dies_tap_waits_out_the_double_tap_window_lit() -> void:
	var d := DieFaceView.new()
	d.confirm_taps = true
	var count := {"tap": 0, "double": 0, "held": 0, "drag": 0}
	d.tapped.connect(func() -> void: count["tap"] += 1)
	d.double_tapped.connect(func() -> void: count["double"] += 1)
	d.held.connect(func() -> void: count["held"] += 1)
	d.drag_started.connect(func() -> void: count["drag"] += 1)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = Vector2(50, 50)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.global_position = Vector2(50, 50)
	d._gui_input(press)
	assert_true(d._lit(), "lit the moment it is touched")
	d._gui_input(release)
	assert_eq(count["tap"], 0, "a tap waits out the window")
	assert_true(d._lit(), "the face lit while it waits")
	d._process(0.0)
	assert_eq(count["tap"], 0, "still waiting inside the window")
	d._tap_due = 0.0   # the window run out
	d._process(0.0)
	assert_eq(count["tap"], 1, "then it lands")
	assert_false(d._lit(), "and the light goes")
	d._last_tap_at = -10.0
	d._gui_input(press)
	d._gui_input(release)
	d._gui_input(press)
	d._gui_input(release)
	assert_eq(count["double"], 1, "two quick taps are a double-tap")
	d._tap_due = 0.0 if d._tap_due >= 0.0 else -1.0   # any tap still waiting, its window run out
	d._process(0.0)
	assert_eq(count["tap"], 1, "and its first tap never lands")
	d._last_tap_at = -10.0
	d._gui_input(press)
	d._gui_input(release)
	d._gui_input(press)
	d._press_at -= 1.0   # held past the hold's time
	d._process(0.0)
	d._gui_input(release)
	d._tap_due = 0.0 if d._tap_due >= 0.0 else -1.0   # any tap still waiting, its window run out
	d._process(0.0)
	assert_eq([count["held"], count["tap"]], [1, 1], "a tap and then a hold is the hold")
	d._last_tap_at = -10.0
	d._gui_input(press)
	d._gui_input(release)
	d._gui_input(press)
	var move := InputEventMouseMotion.new()
	move.global_position = Vector2(50, 90)
	d._gui_input(move)
	d._gui_input(release)
	d._tap_due = 0.0 if d._tap_due >= 0.0 else -1.0   # any tap still waiting, its window run out
	d._process(0.0)
	assert_eq([count["drag"], count["tap"]], [1, 1], "a tap and then a drag is the drag")
	d.confirm_taps = false
	d._last_tap_at = -10.0
	d._gui_input(press)
	d._gui_input(release)
	assert_eq(count["tap"], 2, "without the wait a tap lands at once")
	# The window runs from the tap's release to the second touch (Ryan, 9 November: "die face single
	# press delay can be a bit faster, even"), so the second press's own length never spends it.
	d.confirm_taps = true
	d._last_tap_at = -10.0
	d._gui_input(press)
	d._gui_input(release)
	d._gui_input(press)   # the second touch inside the window
	d._last_tap_at -= 1.0   # held long, as a slow finger's second press is: its release is late
	d._gui_input(release)
	assert_eq(count["double"], 2, "a second touch inside the window is a double-tap however long it is held")
	assert_true(DieFaceView.DOUBLE_TAP_SECONDS <= 0.15, "the single tap's wait")
	d.free()


func test_reroll_skips_locked_and_spent_dice() -> void:
	var s := _screen(11)
	s._toggle_lock(0)
	var kept_face := s.sk.mechs[0].face_index
	var before := s.sk.rerolls_left
	s._on_reroll()
	assert_eq(s.sk.rerolls_left, before - 1, "one reroll spent")
	assert_eq(s.sk.mechs[0].face_index, kept_face, "locked die untouched")
	s.free()


## REROLL lights only with a die it can roll (the audit's tenth bug, 8 November): every die
## spent or locked, it goes dark.
func test_reroll_goes_dark_with_every_die_spent_or_locked() -> void:
	var s := _screen(5)
	s._refresh()
	assert_false(s._reroll_btn.disabled, "unspent dice: lit")
	for i in range(s.sk.mechs.size()):
		s.locked[i] = true
	s._refresh()
	assert_true(s._reroll_btn.disabled, "every die locked: dark")
	var before := s.sk.rerolls_left
	s._on_reroll()
	assert_eq(s.sk.rerolls_left, before, "and a press spends nothing")
	s.free()


## A drain shows on REROLL (Ryan, 15 November: "There should be an effect on the reroll button
## when this happens"): a note under the badge says what next round stands to lose while a foe
## announces it, its rings closing in while the loss can still be stopped; the note settles as
## the drain lands, and the round it took from says what it took.
func test_reroll_wears_a_drain_announced_landed_and_taken() -> void:
	var s := _screen(5)
	var sk: Skirmish = s.sk
	s._refresh()
	assert_eq([s._reroll_btn.note, s._reroll_btn.draining], ["", false], "no drain out: no note")
	var roarer: Foe = sk.field_foes()[0]
	roarer.actions.append({"id": "roar", "name": "Roar", "kind": "debuff", "effect": "drain_rerolls", "value": 1, "weight": 1, "text": ""})
	roarer.action = roarer.actions[roarer.actions.size() - 1]
	s._refresh()
	assert_eq([s._reroll_btn.note, s._reroll_btn.draining], ["NEXT -1", true], "a drain announced: what next round stands to lose, the rings closing in")
	assert_eq(s._reroll_btn.badge, "×%d" % sk.rerolls_left, "this round's count stands")
	Effects.grant_for_rounds(roarer, Effects.STATUS["suppressed"], "mech", sk.round)
	s._refresh()
	assert_eq(s._reroll_btn.note, "", "its foe Suppressed, the drain is stopped and the note goes")
	Effects.remove(roarer, "suppressed")
	# Two foes draining two apiece: the note never says more than a round gives.
	roarer.action["value"] = 2
	assert_eq(SkirmishScreen.drain_note(sk)[0], "NEXT -2", "two announced")
	roarer.action["value"] = 1
	# The replay: the note stands, announced, until the drain lands, then settles.
	assert_eq(SkirmishScreen.drain_note(sk, 0, 1), ["NEXT -1", true], "in the enemy's turn, before it lands")
	assert_eq(SkirmishScreen.drain_note(sk, 1, 0), ["NEXT -1", false], "landed: the same words, settled")
	for f in sk.field_foes():
		f.target = sk.mechs[0]
	sk.end_round()
	assert_eq(sk.turn_drains.size(), 1, "the engine tells the screen the drain that landed")
	assert_eq(int(sk.turn_drains[0]["value"]), 1, "and its size")
	sk.start_round()
	assert_eq([sk.rerolls_left, sk.drained], [Skirmish.REROLLS_PER_ROUND - 1, 1], "the round it took from opens a reroll short, and says so")
	for f in sk.field_foes():
		f.action = f.actions[0]
	s._refresh()
	assert_eq([s._reroll_btn.note, s._reroll_btn.draining], ["DRAINED -1", false], "the button says what was taken, with nothing more announced")
	assert_eq(s._reroll_btn.badge, "×%d" % (Skirmish.REROLLS_PER_ROUND - 1), "beside the count it left")
	var copy: Skirmish = SaveGame.clone_skirmish(sk)
	assert_eq(copy.drained, 1, "a save keeps the round's note")
	sk.end_round()
	sk.start_round()
	assert_eq(sk.drained, 0, "and the round after is whole")
	s.free()


## A fall (16 November: a fall is a short list of steps) is its foe's Ability from the start:
## the skull, and its name. A curse at its killer lands on nobody when no machine made the kill,
## and no fall touches the REROLL button: a drain is a move's alone (19 November).
func test_a_fall_shows_on_its_foe_and_leaves_reroll_alone() -> void:
	var s := _screen(5)
	var sk: Skirmish = s.sk
	var root: Foe = sk.field_foes()[0]
	root.on_death = {"act": Foe.fall_act_from({"name": "Last Scream", "effect": "brittle", "value": 2})}
	s._refresh()
	var rows: Array = s._foe_rows(root).filter(func(row) -> bool: return row.size() >= 5 and str(row[4]) == "ability")
	assert_eq(rows.size(), 1, "its fall is its ability")
	if rows.size() == 1:
		assert_eq([str(rows[0][0]), str(rows[0][1]), str(rows[0][2])], ["last_gasp", "", "Last Gasp: Last Scream"], "Last Gasp's mark, no number, and the fall's name")
	root.hp = 0
	sk._last_act(root)
	assert_eq(int(sk.last_acts.back()["cursed"]), -1, "no machine made the kill, so the curse lands on nobody")
	assert_eq(SkirmishScreen.drain_note(sk), ["", false], "and the REROLL button has nothing to say")
	s._reroll_btn._strike_t = -1.0
	s._land_last_act(sk.last_acts.back())
	assert_true(s._reroll_btn._strike_t < 0.0, "nor is it struck as the fall is named")
	s.free()


## RIFTGATE_DRAIN_DEBUG=1: the button wears a drain announced the whole fight and flashes on
## its three seconds, so the note, the rings and the flash are judged running.
func test_the_drain_debug_switch_holds_the_note_and_flashes_the_button() -> void:
	var s := _screen()
	var was := SkirmishScreen.DRAIN_DEBUG
	SkirmishScreen.DRAIN_DEBUG = true
	s._refresh()
	assert_eq([s._reroll_btn.note, s._reroll_btn.draining], ["NEXT -1", true], "the note stands, announced")
	s._reroll_btn._strike_t = -1.0
	s._process(3.1)
	assert_true(s._reroll_btn._strike_t >= 0.0, "and the button flashes on its three seconds")
	SkirmishScreen.DRAIN_DEBUG = was
	s._refresh()
	assert_eq(s._reroll_btn.note, "", "off, nothing is worn")
	s.free()


## A foe Aloft (the Roc while its Stoop gathers, 16 November) reads as out of the dice's reach:
## drawn as a faint ghost under a dashed edge, higher over its shadow, wearing its chip, and no
## target of the die in hand.
func test_a_foe_aloft_is_drawn_out_of_reach_and_is_no_drop_target() -> void:
	var s := _screen(5)
	var sk: Skirmish = s.sk
	var foe: Foe = sk.field_foes()[0]
	s._refresh()
	var view: UnitView = null
	for v in s._view_foe.keys():
		if s._view_foe[v] == foe:
			view = v
	assert_true(view != null, "its view is found")
	if view == null:
		s.free()
		return
	assert_false(view.away, "on the ground it is drawn whole")
	var grounded := view.hover
	Effects.stack(foe, Effects.STATUS["aloft"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	s._refresh()
	assert_true(view.away, "aloft, it is drawn as what no die reaches")
	assert_true(view.hover > grounded, "and higher over its shadow")
	var rows: Array = s._foe_rows(foe).filter(func(row) -> bool: return str(row[2]).contains("Aloft"))
	assert_eq(rows.size(), 1, "it wears the buff's chip")
	if rows.size() == 1:
		assert_eq(str(rows[0][0]), "aloft", "with its own mark")
	for i in range(sk.mechs.size()):
		assert_false(sk.targets_for(i).has(foe), "no machine's die may be dropped on it")
	Effects.remove(foe, "aloft")
	s._refresh()
	assert_false(view.away, "back on the ground, it is drawn whole again")
	# A Phased foe (17 November) is drawn the same, where it stands, under the chip a Phased
	# machine wears, while it is out of reach: of every machine that is not Phased, so with no
	# die in hand, and with the die of such a machine in hand.
	Effects.grant_for_rounds(foe, Effects.STATUS["phased"], "test", sk.round + 1)
	s._refresh()
	assert_true(view.away, "Phased, it is drawn as what no die reaches")
	assert_eq(view.hover, grounded, "and no higher: it has not climbed")
	var faded: Array = s._foe_rows(foe).filter(func(row) -> bool: return str(row[2]).contains("Phased"))
	assert_eq(faded.size(), 1, "it wears Phased's chip")
	for i in range(sk.mechs.size()):
		assert_false(sk.targets_for(i).has(foe), "no die of a machine that is not Phased may be dropped on it")
	# Only a Phased machine reaches it (Ryan, 19 November: "Phased: Cannot be targeted, damaged, or
	# affected in any way by non-phased units"): its die in hand shows the foe whole and a
	# target, and takes the drop; another machine's shows it out of reach and no target. The
	# screen asks the fight, never a rule of its own.
	for i in range(2):
		var dm: Skirmish.MechState = sk.mechs[i]
		dm.die = Die.single(Face.attack(3, Face.Reach.INDIRECT))
		dm.face_index = 0
		dm.assigned = false
	Effects.grant_for_rounds(sk.mechs[0].unit, Effects.STATUS["phased"], "test", sk.round)
	s._drag_from = 0
	s._refresh(false)
	assert_true(sk.targets_for(0).has(foe), "the fight lets a Phased machine's die drop on it")
	assert_false(view.away, "so with that die in hand it is drawn whole")
	assert_true(view.highlight, "and lit as a target")
	assert_true(sk.can_assign(0, foe), "the drop is taken")
	s._drag_from = 1
	s._refresh(false)
	assert_true(view.away and not view.highlight, "the die of a machine that is not Phased in hand: out of reach, and no target")
	assert_false(sk.can_assign(1, foe), "and the drop is refused")
	# A Phased ally is a drop target for a Phased machine's support entry alone.
	for i in range(2):
		sk.mechs[i].die = Die.single(Face.shield(3))
		sk.mechs[i].face_index = 0
	Effects.grant_for_rounds(sk.mechs[2].unit, Effects.STATUS["phased"], "test", sk.round)
	s._drag_from = 0
	s._refresh(false)
	assert_true(s._mech_views[2].highlight, "a Phased machine's shield in hand lights the Phased ally")
	s._drag_from = 1
	s._refresh(false)
	assert_false(s._mech_views[2].highlight, "the shield of a machine that is not Phased does not")
	assert_true(s._mech_views[0].highlight == false and s._mech_views[1].highlight, "it lights itself, and not the other Phased machine")
	# A blow at every machine draws its arrow to each machine its foe reaches.
	s._drag_from = -1
	s.show_all_arrows = true
	var held_action: Dictionary = foe.action
	var other: Foe = sk.field_foes()[1]
	var held_other: Dictionary = other.action
	var storm := {"id": "storm", "name": "Storm", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all"], "text": ""}
	foe.action = storm
	other.action = storm
	s._refresh(false)
	s._refresh_arrows()
	var live := sk.live_mechs().size()
	var unphased := sk.live_mechs().filter(func(m) -> bool: return not Effects.has(m.unit, "phased")).size()
	assert_eq(_arrows_from(s, foe), live, "a Phased foe's storm draws an arrow to every machine, Phased or not")
	assert_eq(_arrows_from(s, other), unphased, "and a storm from a foe that is not Phased none to a Phased machine")
	foe.action = held_action
	other.action = held_other
	s.show_all_arrows = false
	for i in [0, 2]:
		Effects.remove(sk.mechs[i].unit, "phased")
	s._refresh(false)
	# A blow that fades its foe wears Phased's mark on its intent, and never on a round the
	# fade would lay nothing: the foe is Phased already, and none is out two rounds running.
	var bolt := {"kind": "attack", "value": 3, "name": "Test Bolt", "also": [{"effect": "phase"}]}
	var held: Dictionary = foe.action
	foe.action = bolt
	var mark := Terms.glyph("phased")
	assert_false(mark.is_empty(), "Phased has a mark to wear")
	assert_true(SkirmishScreen.intent_riders(foe, [], ["phase"]).filter(func(row) -> bool: return str(row[0]) == mark).is_empty(), "idle, the step wears no mark")
	assert_eq(SkirmishScreen.intent_riders(foe).filter(func(row) -> bool: return str(row[0]) == mark).size(), 1, "live, it wears it once")
	assert_false(Skirmish.fade_lands(foe), "and the engine says a Phased foe's fade is idle")
	# What a blow does before it lands wears its mark first (18 November: a purge ahead of
	# the Pilgrim's knife), in the order it happens.
	foe.action = {"kind": "attack", "value": 3, "name": "Test Knife", "keywords": ["scorch"], "scorch": 1, "before": [{"effect": "dispel", "value": 1}]}
	var ahead: Array = SkirmishScreen.intent_riders(foe)
	assert_eq([str(ahead[0][0]), str(ahead[0][1])], [Terms.glyph("dispel"), "1"], "a purge ahead of the blow wears Purge's mark first, with its number")
	assert_eq(str(ahead[1][0]), Terms.glyph("scorch"), "and the blow's own rider after it")
	foe.action = bolt
	assert_true(s._intent_read(foe, {})[2].filter(func(row) -> bool: return str(row[0]) == mark).is_empty(), "so the chip of a foe out already shows none")
	Effects.remove(foe, "phased")
	assert_true(Skirmish.fade_lands(foe), "back in reach, its fade would land")
	assert_eq(s._intent_read(foe, {})[2].filter(func(row) -> bool: return str(row[0]) == mark).size(), 1, "and its chip says so")
	foe.action = held
	s._refresh()
	assert_false(view.away, "and it is drawn whole again once it is back")
	# An immunity (17 November) is an Ability's chip on the foe, saying what never lands.
	assert_true(s._foe_abilities(foe).filter(func(row) -> bool: return str(row[2]).contains("Immune")).is_empty(), "no immunity, no chip")
	foe.immune = {"suppress": true}
	var said: Array = s._foe_abilities(foe).filter(func(row) -> bool: return str(row[2]).contains("Immune"))
	assert_eq(said.size(), 1, "immune, it wears the Ability's chip")
	if said.size() == 1:
		assert_true(str(said[0][2]) == Templates.say("ability.immune_suppress") and str(said[0][4]) == "ability", "which says what never lands: %s" % str(said[0][2]))
	foe.immune = {}
	s.free()


## A stat too long for its column takes a row of its own (16 November: on a phone a long value
## ran into the size drawn beside it), so no value is drawn over the next.
func test_a_long_stat_takes_a_row_of_its_own() -> void:
	var sb := StatBlock.new()
	sb.custom_minimum_size = Vector2(330, 0)
	sb.set_items([["hp", "48"], ["attack", "18"], ["armour", "1"], ["rank", "FRONT"], ["note", "A VALUE FAR TOO LONG"], ["size", "MASSIVE"]])
	var lay: Array = sb._layout(330.0)
	assert_eq(lay[0][3], [1, 1], "short values sit two to a row")
	assert_eq(lay[0][4], [2, 0], "the long one starts a row")
	assert_eq(lay[0][5], [3, 0], "and what follows starts the next, never beside it")
	assert_eq(int(lay[1]), 4, "four rows, where three had the two overlapping")
	assert_eq(sb.custom_minimum_size.y, StatBlock.ROW_H * 4.0, "and its height follows")
	sb.set_items([["hp", "48"], ["attack", "18"], ["note", "A VALUE FAR TOO LONG"]])
	assert_eq(sb._layout(330.0)[0][2], [1, 0], "a long one last is alone on its row too")
	sb.set_items([["hp", "48"], ["attack", "18"]])
	assert_eq(int(sb._layout(330.0)[1]), 1, "and two short values are one row")
	sb.free()


## REROLL lights while the die in hand would bring the team a reroll, and its badge shows the
## count it would leave (Ryan, 15 November: "We can communicate by highlighting the reroll button
## as part of the preview, if one will be granted"): no buff and no chip stand for the grant.
func test_reroll_lights_while_the_die_in_hand_would_grant_one() -> void:
	var s := _screen(5)
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.die = Die.single(Face.from_dict({"kind": "buff", "team_rerolls": 1, "targets": "self"}))
	ms.die = ms.unit.die
	ms.face_index = 0
	s._refresh()
	assert_false(s._reroll_btn.granting, "no die in hand: unlit")
	assert_eq(s._reroll_btn.badge, "×%d" % s.sk.rerolls_left, "the count as it stands")
	s._drag_from = 0
	s._drag_over = ms
	s._refresh()
	assert_true(s._reroll_btn.granting, "the die over its own machine: REROLL lights")
	assert_eq(s._reroll_btn.badge, "×%d+1" % s.sk.rerolls_left, "and the badge shows the one coming")
	s.sk.rerolls_left = 0
	for i in range(s.sk.mechs.size()):
		s.locked[i] = i != 0
	s._refresh()
	assert_true(s._reroll_btn.granting, "with none left it lights all the same: that is when the grant matters most")
	assert_eq(s._reroll_btn.badge, "×0+1", "none in hand, one coming")
	s._drag_from = -1
	s._drag_over = null
	s._refresh()
	assert_false(s._reroll_btn.granting, "the die set down: unlit again")
	assert_eq(s._reroll_btn.badge, "×0", "and the count alone")
	s.free()


## END TURN asks about a die only where it could be spent (the audit's twelfth bug, 8 November): a
## shield whose cost the machine cannot pay has nowhere to go, so it is no waste.
func test_end_turn_counts_only_dice_with_somewhere_to_go() -> void:
	var s := _screen(5)
	for i in range(s.sk.mechs.size()):
		var costly := Face.shield(10)
		costly.shield_cost = 99
		s.sk.mechs[i].unit.die = Die.single(costly)
		s.sk.mechs[i].die = s.sk.mechs[i].unit.die
		s.sk.mechs[i].face_index = 0
	assert_false(s.sk.can_spend(0), "a shield cost it cannot pay: nowhere to spend it")
	assert_eq(s._unspent_count(), 0, "so END TURN has nothing to ask about")
	s.free()


func test_attack_then_reroll_flow() -> void:
	var s := _screen(5)
	var attacker := -1
	for i in range(3):
		if s.sk.mechs[i].face().is_attack() and not s.sk.targets_for(i).is_empty():
			attacker = i
			break
	assert_true(attacker >= 0, "someone rolled an attack it can aim")
	var target: Foe = s.sk.targets_for(attacker)[0]
	assert_true(s._use_die(attacker, target), "attack lands first")
	assert_false(s.sk.spend_blows.is_empty(), "its blows recorded, to land a strike at a time")
	assert_false(s._reroll_btn.disabled, "reroll still available after attacking")
	s._on_reroll()
	assert_eq(s.sk.rerolls_left, Skirmish.REROLLS_PER_ROUND - 1, "reroll spent after the attack")
	assert_true(s.sk.mechs[attacker].assigned, "spent die stays spent")
	s.free()


func test_drag_onto_a_target_spends_the_face() -> void:
	var s := _screen()
	for i in range(3):
		var ms: Skirmish.MechState = s.sk.mechs[i]
		var f := ms.face()
		if f.is_attack():
			var t := s.sk.targets_for(i)
			assert_true(not t.is_empty(), "attack face has targets")
			assert_true(s._use_die(i, t[0]), "face spent on a foe")
		elif f.kind == Face.Kind.BLANK:
			assert_true(s._use_die(i, null), "blank discarded")
		else:
			assert_true(s._use_die(i, s.sk.mechs[(i + 1) % 3]), "support face spent on an ally")
		if f.has(Face.Keyword.RAPID):
			# A rapid entry gives the turn back (the Laminar Deflector's since 12 October): the die
			# rolls again and the machine acts again.
			assert_false(ms.assigned, "a rapid face gives mech %d its turn back" % i)
			continue
		assert_true(ms.assigned, "mech %d assigned" % i)
		assert_false(s._dice[i].can_drag, "spent die no longer drags")
		s._toggle_lock(i)
		assert_false(s.locked[i], "spent die no longer locks")
		assert_true(s._dice[i].can_tap, "but still reads with a tap")
	s.free()


func test_drop_target_lookup_finds_a_foe_view() -> void:
	var s := _screen()
	var foe: Foe = s.sk.front[0]
	var v := s._foe_view_for(foe)
	assert_true(v != null, "front foe has a view")
	var hit = s._drop_target_at(v.get_global_rect().get_center())
	assert_eq(hit, foe, "the point at the view's centre resolves to the foe")
	var mv := s._mech_views[1]
	var hit2 = s._drop_target_at(mv.get_global_rect().get_center())
	assert_eq(hit2, s.sk.mechs[1], "and a mech view resolves to its mech")
	s.free()


## A unit's readout is a tap toggle, one unit's at a time (Ryan, 29 October: "Change the
## hold-press on player units and enemy units into a tap toggle, only one unit popup allowed at a
## time"): a tap opens it with the arrows that concern the unit, a tap on it again closes it, a
## tap on another unit or a die moves it there, a hold opens it and letting go keeps it, a tap on
## nothing closes it, and it is translucent so the arrows under it show.
func test_a_tap_toggles_a_units_readout() -> void:
	var s := _screen()
	var foe: Foe = s.sk.front[0]
	var v := s._foe_view_for(foe)
	s._on_foe_tapped(v, 0, 0)
	assert_true(s._details.visible, "a tap opens the foe's readout")
	assert_true(s._details.fill_alpha < 1.0, "translucent, the arrows under it showing")
	assert_eq(s._arrows.arrows.size(), 1, "with the arrow it brings")
	s._on_foe_tapped(v, 0, 0)
	assert_false(s._details.visible, "a tap on it again closes it")
	assert_eq(s._arrows.arrows.size(), 0, "and its arrow")
	s._on_foe_tapped(v, 0, 0)
	s._on_mech_tapped(1)
	assert_eq(s._pop, {"mech": 1}, "a tap on another unit moves it there, one at a time")
	var name := s.sk.mechs[1].unit.display_name.to_upper()
	assert_true(s._details_entry.text().begins_with(name), "the machine's readout")
	s._on_mech_held(1)
	assert_true(s._codex.visible, "a hold opens the machine's codex")
	s._close_codex()
	s._open_pop({"mech": 1})
	s._on_die_tapped(0)
	assert_eq(s._pop, {"die": 0}, "a tap on a die moves it to the die")
	assert_eq(s._details.fill_alpha, 1.0, "its readout opaque over the log")
	s._on_mech_tapped(1)
	assert_true(s._details.visible and s._details_entry.text().begins_with(name), "a tap on the machine moves it back")
	assert_true(s._details.fill_alpha < 1.0, "translucent again")
	s._refresh()
	assert_true(s._details.visible and s._details_entry.text().begins_with(name), "and it stays open as the fight refreshes")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	s._gui_input(press)
	assert_false(s._details.visible, "a tap on nothing closes it")
	s._on_foe_tapped(v, 0, 0)
	assert_true(s._details.visible and s._pop == {"foe": foe}, "a tap opens it again")
	s._on_mech_held(0)
	assert_true(s._pop.is_empty() and not s._details.visible, "the codex takes over from it")
	s._close_codex()
	s._toggle_all_arrows(true)
	assert_true(s._arrows.arrows.size() >= 3, "eye shows every arrow")
	s.free()


## A machine's readout rests on its gauges (Ryan, 29 October: "Tighten the bottom of the player
## unit popups to the top of the unit's bounding box, just a bit").
func test_a_machines_readout_rests_on_its_gauges() -> void:
	var s := _screen()
	s._on_mech_tapped(0)
	var v: UnitView = s._mech_views[0]
	var bottom := s._details.position.y + s._details.size.y
	var top := v.position.y + v.drawn_top()
	assert_true(top - bottom >= 0.0 and top - bottom <= SkirmishScreen.POP_GAP + 0.5, "its foot just over the unit's gauges: %.1f over %.1f" % [bottom, top])
	s.free()


## A unit's hold (Ryan, 26 October: "a similar format as the hold press on the die, showing
## resource bars with numbers and modification up/downs if they exist, a list of all chips on
## the unit, and for enemies their current intent in the same format as the die hold press for
## a component"): its name, its gauges with their numbers, a maximum something moved coloured
## with its arrow, its stats as base (change), every chip with what it does; a foe's intent a
## line a mark, the machine it is aimed at named and its blow read against its own, the colours
## the unit's ("Positive and negative are always relative to the unit, not the player").
func test_a_units_hold_reads_its_gauges_its_chips_and_a_foes_intent() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(5))
	m.grant_passive({"id": "t_plate", "name": "Plate", "description": "", "effects": [{"trigger": "static", "effect": "add_stat", "stat": "hull", "value": 10}]})
	sk.add_mech(m)
	var foe := Foe.make("revenant", 30, 4)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.grant_buff(m, "overcharged", 2, "buff", sk.round)
	s._refresh()
	s._open_pop({"mech": 0})
	assert_true(s._details_entry.visible and not s._details_label.visible, "the readout's lines, no text block")
	var lines: Array = s._details_entry.lines
	assert_eq(str(lines[0]["text"]), m.display_name.to_upper(), "its name first")
	var gauges := {}
	var chips: Array[String] = []
	for l in lines:
		if str(l["style"]) == "bar":
			gauges[str(l["label"])] = l
		elif str(l["style"]) == "chip":
			chips.append(str(l["text"]))
	assert_eq(gauges.keys(), ["Shield", "Hull", "Heat"], "its three gauges, as on the field")
	assert_eq(str(gauges["Hull"]["text"]), "Hull %d/%d" % [m.hull, m.hull_max], "each with its numbers")
	var top: Dictionary = gauges["Hull"]["parts"][1]
	assert_eq([int(top["trend"]), bool(top["gain"])], [1, true], "a maximum the passive raised: up, the machine's gain")
	assert_eq(int(gauges["Shield"]["parts"][1]["trend"]), 0, "one nothing moved: plain")
	assert_true(s._details_entry.text().contains("Armour %d" % m.armour), "its armour as a stat, nothing moved: %s" % s._details_entry.text())
	assert_false(s._details_entry.text().contains("Cooling"), "and no cooling, a chassis having none of its own")
	assert_false(s._details_entry.text().contains("breaks the shield"), "no shield-break warning: the gauges preview the blows")
	assert_true(chips.any(func(c: String) -> bool: return c.begins_with("Empowered")), "every chip listed by its name, no word before it (Ryan, 9 December): %s" % str(chips))
	# A foe: its HP, its armour and no attack stat, its intent, its blow a rally raised (the foe's gain: up and green).
	Effects.stack(foe, Effects.STATUS["overcharged"], Effects.SKIRMISH, "test", 2, Effects.DECAY_HALF)
	s._refresh()
	s._open_pop(s._pop_for(s._foe_view_for(foe)))
	var said := s._details_entry.text()
	assert_true(said.begins_with(foe.display_name.to_upper()), "its name first: %s" % said)
	assert_true(said.contains("HP %d/%d" % [foe.hp, foe.hp_max]), "its HP with its numbers")
	for l in s._details_entry.lines:
		if str(l["text"]).begins_with("Armour"):
			assert_false(str(l["text"]).contains("Attack"), "no attack stat beside its armour (Ryan, 9 December: \"the sprite attack stat is useless\"): %s" % str(l["text"]))
	var flines: Array = s._details_entry.lines
	var at := -1
	for k in range(flines.size()):
		if str(flines[k]["text"]) == "INTENT":
			at = k
	assert_true(at > 0, "its intent under a caption")
	assert_eq(str(flines[at + 1]["text"]), str(foe.action.get("name", "")).to_upper(), "the move's name heads it")
	var own := foe.base_damage_of(foe.action)
	assert_eq(str(flines[at + 2]["text"]), "Attack %d (%d +%d)" % [foe.damage(), own, foe.damage() - own], "its blow as it will land, then its own number and what moved it in a bracket (Ryan, 9 December: \"{total} ({base} + {total modifiers})\")")
	var blow: Dictionary = flines[at + 2]["parts"][1]
	assert_eq([int(blow["trend"]), bool(blow["gain"])], [1, true], "harder than its own: the foe's gain, relative to the unit")
	assert_eq(str(flines[at + 3]["text"]), "Target: %s" % foe.target.unit.display_name, "the machine it is aimed at, named")
	s.free()


## The die's readout, a tap (Ryan, 25 October: "only show the visible component"; 26 October: "it just
## turns the iconography into text"): the entry showing, alone, as a list in the order a spend
## runs it: its place and name from content, its number as the die prints it, its heat, its
## target, its keywords, its own rules, then its tags. Its blow is one strike's, the strikes mark and
## their count after it (Ryan, 10 December: "going back to {modified base} x hits instead of total,
## but still using your new hits icon"). A number the live sources moved off the component's own is
## coloured, the base and the sum of what moved it in a bracket after it (9 December: "{total} ({base}
## + {total modifiers})"), never its
## sources listed: green where it is good for the unit, the red-red where it is bad, an arrow on the
## number for which way. The whole die is the codex's.
func test_a_dies_readout_shows_the_entry_showing_with_its_effects_listed() -> void:
	var s := _screen()
	var db := ContentDB.load_default()
	var ms: Skirmish.MechState = s.sk.mechs[1]
	var gun := Face.attack(3, Face.Reach.INDIRECT, [Face.Keyword.CLEAVE, Face.Keyword.ABLATE], 3)
	gun.ablate = 2
	gun.cleave = 2
	gun.strikes = 2
	gun.component = str(db.components.keys()[0])
	gun.tags.append_array(["beam", "flame"])
	ms.die = Die.single(gun)
	ms.face_index = 0
	ms.unit.grant_passive({"id": "t_amp", "name": "Test Amp", "description": "", "effects": [{"trigger": "on_attack", "effect": "add_damage", "value": 2}]})
	s._refresh()
	s._on_die_tapped(1)
	assert_true(s._details.visible and s._details_entry.visible, "the entry's readout shown")
	assert_false(s._details_label.visible, "no heading over it: the entry's name is its first line")
	var lines: Array = s._details_entry.lines
	var texts: Array[String] = []
	for l in lines:
		texts.append(str(l["text"]))
	assert_eq(texts[0], db.component_name(gun.component).to_upper(), "its name, from content")
	assert_eq(str(lines[0]["place"]), "I", "beside its place on the die")
	var sf := s.sk.shown_face(ms, gun)
	var n := s.sk.shown_number(ms, sf)
	var own := EntryReadout.printed_blow(gun)
	assert_eq(n, own + 2, "the passive's two on a strike")
	assert_eq(texts, [texts[0], "Attack %d (%d +2)" % [n, own], "2 hits", "Heat %d" % sf.heat, "Target: Sprite, Indirect", "Spread 2", "Ablate 2", "Tags: Beam, Flame"],
		"a line a mark on the die, in the order a spend runs it, its numbers as the die prints them, and no source listed: %s" % str(texts))
	var attack: Array = lines[1]["parts"]
	assert_eq([int(attack[1]["trend"]), bool(attack[1]["gain"])], [1, true], "the blow moved up by the passive, the machine's gain: coloured, never explained")
	var hits: Array = lines[2]["parts"]
	assert_eq(str(lines[2]["marks"][0]["glyph"]), Terms.glyph("strikes"), "its hits the line under it, headed by their mark (Ryan, 19 December: \"put the hits marker the line under, just like any other icon\")")
	assert_eq([int(hits[0]["trend"]), hits[1].get("terms", [])], [0, ["strikes"]], "their count its own, plain; the words a tap on the Strikes term")
	assert_eq(int(lines[3]["parts"][1]["trend"]), 0, "the heat its own: plain")
	assert_eq(EntryReadout.trend_ink(attack[1]), Palette.GAIN, "a gain in the gain's green")
	assert_true(s._details_entry.text().contains("%d▲ (%d +2)" % [n, own]), "the arrow on the number that moved and no other: %s" % s._details_entry.text())
	var tip := s._details_entry._hits.filter(func(h: Dictionary) -> bool: return h["terms"] == ["strikes"])
	assert_eq(tip.size(), 1, "the hits' words open the Strikes tip on a tap")
	assert_true(s._details_entry.custom_minimum_size.y > 100.0, "sized to its lines: %s" % str(s._details_entry.custom_minimum_size))
	assert_true(s._details.size.y >= s._details_entry.custom_minimum_size.y, "and the panel to it")
	s._on_die_tapped(1)
	assert_false(s._details.visible, "a tap again hides it")
	# A heat a passive raised is bad for the machine: the red-red, its arrow up.
	ms.unit.grant_passive({"id": "t_hot", "name": "Test Hot", "description": "", "effects": [{"trigger": "on_attack", "effect": "add_heat", "value": 2}]})
	s._on_die_tapped(1)
	var heat: Dictionary = {}
	for l in s._details_entry.lines:
		if str(l["text"]).begins_with("Heat"):
			heat = l["parts"][1]
	assert_eq([int(heat.get("trend", 0)), bool(heat.get("gain", true))], [1, false], "more heat than the component's own: a loss")
	assert_eq(EntryReadout.trend_ink(heat), Palette.LOSS, "in the red-red, harm to its unit")
	s._on_die_tapped(1)
	s.free()


## The readout says what kind of piece the entry is on its machine, as the codex says the
## component as built (Ryan, 26 October; the one hybrid, the Whip Scorpion's vents as "vent,
## weapon", left with the vent blast on 12 November).
func test_the_readout_names_the_entrys_type() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[1]
	var vent := Face.vent(4)
	vent.component = str(ContentDB.load_default().components.keys()[0])
	ms.die = Die.single(vent)
	ms.face_index = 0
	s._refresh()
	s._on_die_tapped(1)
	assert_eq(str(s._details_entry.lines[0]["type"]), "Vent", "a vent is a vent")
	s._on_die_tapped(1)
	var rows := EntryReadout.codex_lines(vent, ContentDB.load_default())
	assert_eq(str(rows[0]["type"]), "Vent", "the codex keeps the component as built")
	s.free()


## A split weapon (the Skua's breech) prints its number shared over more strikes: each number its
## own arrow (Ryan, 26 October: "Skua should have down on the damage and up on the count"), a strike's
## share down, rounded down, and its strikes up, read per hit (10 December: "going back to {modified
## base} x hits instead of total").
func test_a_split_weapon_reads_its_blow_down_and_its_strikes_up() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[1]
	var breech := Face.attack(5, Face.Reach.DIRECT, [], 1)
	breech.component = str(ContentDB.load_default().components.keys()[0])
	ms.die = Die.single(breech)
	ms.face_index = 0
	ms.unit.grant_passive({"id": "t_split", "name": "Test Split", "description": "", "effects": [{"trigger": "on_attack", "effect": "split_strikes", "value": 2}]})
	s._refresh()
	s._on_die_tapped(1)
	var parts: Array = s._details_entry.lines[1]["parts"]
	assert_eq(str(s._details_entry.lines[1]["text"]), "Attack 2 (5 -3)", "a hit's share of the number, the share rounded down: %s" % str(s._details_entry.lines[1]["text"]))
	assert_eq(str(s._details_entry.lines[2]["text"]), "2 hits", "hit twice, the line under it")
	assert_eq([int(parts[1]["trend"]), bool(parts[1]["gain"])], [-1, false], "the share down, a loss")
	var hits: Array = s._details_entry.lines[2]["parts"]
	assert_eq([int(hits[0]["trend"]), bool(hits[0]["gain"])], [1, true], "the hits up, a gain")
	assert_true(s._details_entry.text().contains("2▼ (5 -3)") and s._details_entry.text().contains("2▲ hits"), "each arrow on its own number: %s" % s._details_entry.text())
	s._on_die_tapped(1)
	s.free()


## An active effect as the codex lists it: its name and where it comes from, a line of their own in
## bold, then what it does a line an effect (Ryan, 4 December: "titles always on their own line").
func test_an_active_effect_stands_under_its_title() -> void:
	var lines := CodexBox.effect_lines([{"name": "TEST MODULE", "text": "Hull +8.\nHull Damaged: Gain 2 Shield.", "kind": "module", "note": "MODULE"}])
	var texts: Array[String] = []
	for l in lines:
		texts.append(str(l["text"]))
	assert_eq(texts, ["ACTIVE EFFECTS", "TEST MODULE (MODULE)", "Hull +8.", "Hull Damaged: Gain 2 Shield."], "the caption, the title, then its lines: %s" % str(texts))
	assert_true(bool((lines[1]["parts"] as Array)[0].get("bold", false)), "the title in bold")
	assert_false((lines[2]["parts"] as Array).any(func(p: Dictionary) -> bool: return bool(p.get("bold", false))), "its lines with no head of their own")


## The codex's row for a component (Ryan, 26 October): its name with its tags beside it, then
## the hold's lines joined into three, its attributes, its keywords and its own rules, at the
## component's own numbers whatever moves them in the fight, then its passive and its steps, each
## under its name; a line with nothing to say is left out. The plate lays the die out a row a
## component, one column.
func test_the_codex_row_joins_the_holds_lines_into_three() -> void:
	var db := ContentDB.load_default()
	var gun := Face.attack(3, Face.Reach.INDIRECT, [Face.Keyword.CLEAVE, Face.Keyword.ABLATE, Face.Keyword.RAPID], 3)
	gun.ablate = 2
	gun.cleave = 2
	gun.strikes = 2
	gun.component = str(db.components.keys()[0])
	gun.tags.append_array(["beam", "flame"])
	var lines := EntryReadout.codex_lines(gun, db, [["TEST", "A passive's line."]])
	var texts: Array[String] = []
	for l in lines:
		texts.append(str(l["text"]))
	assert_eq(texts, [db.component_name(gun.component).to_upper(), "Attack 3 · 2 hits · Heat 3 · Target: Sprite, Indirect", "Spread 2 · Ablate 2 · Rapid", "TEST", "A passive's line."],
		"its name, its attributes, its keywords, then its passive's name on a line of its own over its line (Ryan, 4 December: \"titles always on their own line\"): %s" % str(texts))
	assert_true(bool((lines[3]["parts"] as Array)[0].get("bold", false)), "the title in bold")
	assert_eq([str(lines[0]["type"]), str(lines[0]["tags"])], ["Weapon", "Beam, Flame"], "its type, then its tags, beside its name")
	var types := {}
	var debuff := Face.attack(0, Face.Reach.INDIRECT, [Face.Keyword.SUPPRESS])
	for f in [gun, Face.shield(4), Face.vent(3), Face.buff("overcharged", 1), debuff]:
		types[EntryReadout.face_type(f)] = true
	assert_eq(types.keys(), ["Weapon", "Shield", "Vent", "Equipment"], "a weapon, a shield, a vent; a buff and a debuff are equipment (Ryan, 26 October)")
	var shield := Face.shield(6)
	shield.targets = Face.Target.SELF
	var plain: Array[String] = []
	for l in EntryReadout.codex_lines(shield, db):
		plain.append(str(l["text"]))
	assert_eq(plain.slice(1), ["Shield 6 · Target: Self"] as Array[String], "a line with nothing to say is left out")
	for l in lines:
		for p in l.get("parts", []):
			assert_eq(int(p.get("trend", 0)), 0, "the codex reads the component as built: nothing moved")


## Equipment says whom it is spent on, in Ryan's words; a debuff prints no number; a gated rider
## says where it lands; a written-out grant prints its passive's line (the star's text).
func test_the_hold_reads_shields_debuffs_buffs_and_grants() -> void:
	var db := ContentDB.load_default()
	var shield := Face.shield(6)
	shield.targets = Face.Target.SELF
	shield.add_keyword(Face.Keyword.CLEANSE)
	var texts: Array[String] = []
	for l in EntryReadout.effects_of(shield):
		texts.append(str(l["text"]))
	assert_eq(texts, ["Shield 6", "Target: Self", "Cleanse"], "its number, its target, its keyword: %s" % str(texts))
	shield.targets = Face.Target.ALLY
	assert_eq(EntryReadout.whom(shield), "Target: Another Frame", "an ally's")
	shield.targets = Face.Target.SELF_ALLY
	assert_eq(EntryReadout.whom(shield), "Target: Any Frame", "either")
	var probe := Face.attack(0, Face.Reach.INDIRECT, [Face.Keyword.SUPPRESS])
	probe.strikes = 2
	probe.gates = {"suppress": {"when": "target_status", "status": "brittled"}}
	var lines := EntryReadout.effects_of(probe)
	assert_eq(str(lines[0]["text"]), "Debuff", "a debuff prints no number")
	assert_eq(str(lines[1]["text"]), "2 hits", "its hits the line under it, by their mark")
	assert_eq(str(lines[2]["text"]), "Target: Sprite, Indirect", "a weapon's target and reach")
	assert_eq(str(lines[3]["text"]), "Suppressed %s" % Effects.gate_text(probe.gates["suppress"]), "a gated rider is its chip, then where it lands (rule 19)")
	assert_eq(Effects.gate_text(probe.gates["suppress"]), "on a Sprite carrying %s" % str(Effects.status_name("brittled")), "its gate in Sprite's word")
	var plain := Face.attack(3, Face.Reach.DIRECT, [Face.Keyword.ABLATE])
	plain.ablate = 2
	assert_true(EntryReadout.effects_of(plain).any(func(l: Dictionary) -> bool: return str(l["text"]) == "Ablate 2"), "an ungated keyword's line is its chip, \"Ablate 2\" (rule 19)")
	assert_eq(str(EntryReadout.effects_of(Face.empty_slot())[0]["text"]), "Comes up blank: nothing fills it", "an empty hardpoint says what it does, its name the title")
	var armed := Face.attack(3, Face.Reach.DIRECT)
	armed.component = str(db.components.keys()[0])
	var dark := Face.disabled_stand_in(armed)
	assert_eq(str(EntryReadout.effects_of(dark)[0]["text"]), "Disabled", "and a dark one that it is dark")
	assert_eq(str(EntryReadout.lines_for(dark, 2, -1, dark, [], [], db)[0]["text"]), db.component_name(dark.component).to_upper(), "its name still the title")
	# A buff's readout says its kind by its name, as a Sprite's buff move does (Ryan's mark of 28
	# November, the text standard's rule 18), and what it grants whom first under its target (rule 16).
	var coil := Face.buff("overcharged", 2)
	var coiled: Array[String] = []
	for l in EntryReadout.effects_of(coil):
		coiled.append(str(l["text"]))
	assert_eq(coiled[0], "Buff", "a buff says its kind first: %s" % str(coiled))
	var gains := "The target gains 2 %s" % str(Effects.status_name("overcharged"))
	assert_true(coiled.has(gains), "and what it grants on a line of its own: %s" % str(coiled))
	assert_true(coiled.find(gains) == coiled.find("Target: Any Frame") + 1, "under its target: %s" % str(coiled))
	var team := Face.buff("overcharged", 2)
	team.targets = Face.Target.EVERY_OTHER_ALLY
	var teamed: Array[String] = []
	for l in EntryReadout.effects_of(team):
		teamed.append(str(l["text"]))
	assert_true(teamed.has("%s gains 2 %s" % [str(db.vocabulary["every_other_ally"]["name"]), str(Effects.status_name("overcharged"))]), "a grant over every other Frame names the group: %s" % str(teamed))
	var shroud := Face.buff("", 1)
	shroud.disrupts_attackers = true
	var said: Array[String] = []
	for l in EntryReadout.effects_of(shroud):
		said.append(str(l["text"]))
	assert_eq(said[0], "Buff", "a buff that grants no status says its kind, as a debuff does: %s" % str(said))
	assert_false(said.any(func(t: String) -> bool: return t.contains(" gains ")), "and no grant line with no name: %s" % str(said))
	var u := Unit.new()
	u.grant_passive({"id": "t_spill", "name": "Spill", "description": "Damage past a kill spills behind.", "effects": [{"trigger": "static", "effect": "spillover", "value": 1}]})
	var gun := Face.attack(4)
	assert_eq(Effects.written_rules(u, gun), ["Damage past a kill spills behind."], "a rule a passive writes on the entry is its passive's line")
	assert_eq(str(EntryReadout.lines_for(gun, 1, -1, gun, [], Effects.written_rules(u, gun), db).back()["text"]), "Damage past a kill spills behind.", "among the rules, last")


## The keywords list (Ryan, 26 October): the pause menu's page, every term the dice and the chips
## print, by kind, each with its codex line; nothing planned shows.
func test_the_keywords_list_holds_every_term_the_dice_print() -> void:
	var db := ContentDB.load_default()
	var names := {}
	var ids := {}
	for kind in PauseMenu.glossary(db):
		for e in kind["entries"]:
			names[str(e[0])] = str(e[1])
			ids[str(e[2])] = true
			for kw in e[3]:
				names[db.term_name(str(kw))] = str(db.vocabulary[kw].get("codex", ""))
				ids[str(kw)] = true
	# Every keyword the dice print is listed, on its own or in the entry of the status it lays, but
	# those the list leaves out, a piece's own (Ryan, 30 November: "The glossary should be the place
	# for holistic learning").
	var out := func(id: String) -> bool: return db.vocabulary.get(id, {}).get("glossary", null) is bool
	for k in Face.KEYWORD_NAMES.keys():
		if k != Face.Keyword.NONE and not out.call(str(Face.KEYWORD_NAMES[k])):
			var term := str(db.vocabulary[Face.KEYWORD_NAMES[k]]["name"])
			assert_true(names.has(term) and not str(names[term]).is_empty(), "%s listed with its codex" % term)
	for r in ["direct", "indirect"]:
		assert_true(names.has(str(db.vocabulary[r]["name"])), "%s listed" % r)
	for sid in Face.KEYWORD_STATUS.values():
		if not out.call(Terms.of_status(str(sid))):
			var st := str(Effects.status_name(sid))
			assert_true(names.has(st), "the status %s listed" % st)
	for id in db.vocabulary.keys():
		if str(db.vocabulary[id].get("status", "")) != "implemented":
			assert_false(ids.has(id), "the planned %s is never shown" % id)
	var s := _screen()
	# A term in shown text takes a tap for its own line, so the list lives in the menu alone (Ryan,
	# 30 October: "And yes remove keywords button").
	for c in s.get_children():
		assert_false(c is HudButton and (c as HudButton).text == "KEYWORDS", "no KEYWORDS button on the field")
	s._open_menu()
	assert_eq(s._menu._page, "paused", "MENU opens on PAUSED")
	s._menu._show_page("keywords")
	assert_true(s._menu._list != null and s._menu._list.get_child(0).get_child_count() > 20, "its KEYWORDS page from there, the list built")
	s._menu.close()
	assert_false(s._menu.visible, "and it closes back to the fight")
	s.free()


## The rules the hold lists last are the ones the entry prints, word for word, for every
## component in content and its charged form; a piece reaching every ally never says every foe.
func test_every_rule_the_hold_lists_is_one_the_entry_prints() -> void:
	var db := ContentDB.load_default()
	var checked := 0
	for cid in db.components.keys():
		var f := db.build_face(db.components[cid].get("face", {}))
		for r in f.rule_phrases():
			assert_true(f.describe().contains(r), "%s prints %s: %s" % [cid, r, f.describe()])
			checked += 1
		if not f.is_attack():
			assert_false(f.describe().contains("every foe"), "%s, spent on machines, reaches no foe: %s" % [cid, f.describe()])
	assert_true(checked > 10, "the rules read: %d" % checked)


func test_every_die_shows_the_place_of_the_entry_it_shows() -> void:
	assert_eq(Hud.roman(1), "I", "one")
	assert_eq(Hud.roman(4), "IV", "four")
	assert_eq(Hud.roman(9), "IX", "nine")
	assert_eq(Hud.roman(14), "XIV", "fourteen")
	assert_eq(Hud.roman(0), "", "no place, no numeral")
	var s := _screen(11)
	for i in range(3):
		assert_eq(s._dice[i].slot, s.sk.mechs[i].face_index + 1, "die %d shows its entry's place, from one" % i)
	s._on_reroll()
	for i in range(3):
		assert_eq(s._dice[i].slot, s.sk.mechs[i].face_index + 1, "die %d's numeral follows the reroll" % i)
	s.free()


func test_a_long_codex_description_takes_two_lines_never_more() -> void:
	var font := Hud.display()
	var text := "20 fires the hopper, +5 a load (3 a shot) (+10 heat)"
	var whole := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	assert_eq(FaceListView._wrapped(font, text, whole + 1.0, 17, 2).size(), 1, "one line when it fits")
	var two := FaceListView._wrapped(font, text, whole * 0.6, 17, 2)
	assert_eq(two.size(), 2, "two when it does not")
	assert_eq(" ".join(two), text, "every word kept, in order")
	assert_eq(FaceListView._wrapped(font, text, 10.0, 17, 2).size(), 2, "never more than two, the rest on the last")


func test_face_descriptions_drop_the_line_word() -> void:
	assert_eq(Face.attack(10, Face.Reach.DIRECT).describe(), "10", "line of fire goes unsaid")
	assert_true(Face.attack(20, Face.Reach.INDIRECT).describe().begins_with("Indirect 20"), "indirect is called out")


func test_double_tap_opens_and_closes_the_codex() -> void:
	var s := _screen()
	var foe: Foe = s.sk.front[0]
	s._on_foe_held(s._foe_view_for(foe))
	assert_true(s._codex.visible, "codex opens for a foe")
	assert_eq(s._codex._title.text, foe.display_name, "titled with the foe's name")
	assert_eq(s._codex._sub.text, "THE MARSH", "the domain's name as the subtitle")
	assert_true(not s._codex._body.text().is_empty(), "foe codex text present")
	assert_true(s._codex._moves.visible and s._codex._moves.text().contains("CLAW"), "implemented moves listed")
	assert_true(s._codex._moves.text().contains("Attack %d" % foe.attack), "its blow at its own number")
	assert_true(s._codex._flavour.text.begins_with("“"), "flavour shown as a quote")
	assert_true(s._codex._flavour.text.contains("tired"), "the foe's own line, not the faction's")
	assert_false(s._codex._faces.visible, "no face list for a foe")
	assert_true(s._codex._panel.custom_minimum_size.x >= 600.0, "codex is wide")
	s._close_codex()
	assert_false(s._codex.visible, "codex closes")
	s._on_mech_held(2)
	assert_true(s._codex.visible, "codex opens for a mech")
	var title := str(ContentDB.load_default().chassis.get(s.sk.mechs[2].unit.chassis_id, {}).get("name", ""))
	assert_true(s._codex._title.text.contains(title), "titled with the chassis name from content")
	var headless := DisplayServer.get_name() == "headless"   # no renderer: the model view cannot draw
	assert_true(headless or (s._codex._sprite.visible and s._codex._sprite.texture != null), "head-on model shown")
	assert_true(s._codex._passives.visible, "kite's passive is shown")
	var passive_name := str(ContentDB.load_default().chassis.get(s.sk.mechs[2].unit.chassis_id, {}).get("passive", {}).get("name", "")).to_lower()
	var shown := s._codex._passives.text().to_lower()
	assert_true(not passive_name.is_empty() and shown.contains(passive_name), "by its name from content")
	var first: Dictionary = s._codex._passives.lines[0]
	assert_eq(first.get("ink", Color.BLACK), Palette.INK, "the chassis's own passive first, in ink (Ryan, 30 October: \"the passive line can go in normal colour\")")
	assert_eq(str(first.get("text", "")).to_lower(), passive_name, "its name a line of its own (Ryan, 4 December: \"the passive name should be on its own line with the text under it, not beside\")")
	assert_true(bool((first["parts"] as Array)[0].get("bold", false)), "in bold")
	var under: Dictionary = s._codex._passives.lines[1]
	assert_false((under["parts"] as Array).any(func(p: Dictionary) -> bool: return bool(p.get("bold", false))), "the text under it with no head of its own: %s" % str(under.get("text", "")))
	assert_true(s._codex._faces.visible and s._codex._faces.get_child_count() == s.sk.mechs[2].die.faces.size(), "a row an entry, one column")
	s._close_codex()
	s.free()


func test_end_turn_asks_only_when_dice_would_be_wasted() -> void:
	var s := _screen(5)
	s._on_end_turn()
	assert_true(s._question.visible, "asks with dice unspent")
	assert_eq(s.sk.round, 1, "nothing happened yet")
	s._question.shut()
	assert_false(s._question.visible, "no keeps the turn")
	# Every die spent where the screen lets it go: a self-only piece on its own machine, and a
	# die that comes back (a reset gun's kill) spent again.
	for sweep in range(12):
		var left := false
		for i in range(3):
			var ms: Skirmish.MechState = s.sk.mechs[i]
			if ms.assigned or not ms.alive() or ms.face() == null:
				continue
			left = true
			var f := ms.face()
			if f.is_attack() and s.sk.targets_for(i).is_empty():
				s._use_die(i, null)   # a dead entry (the Fragmenter with no Ore): passed
			elif f.is_attack():
				s._use_die(i, s.sk.targets_for(i)[0])
			elif f.kind == Face.Kind.BLANK:
				s._use_die(i, null)
			else:
				s._use_die(i, s.sk.machine_targets_for(ms, f)[0])
		if not left:
			break
	assert_eq(s.sk.state, Skirmish.State.ASSIGN, "the fight is still on")
	s._on_end_turn()
	assert_false(s._question.visible, "no question when every die is spent")
	assert_eq(s.sk.round, 2, "the turn ended at once")
	s.free()


func test_end_turn_runs_the_enemy_and_returns_to_the_player() -> void:
	var s := _screen(5)
	var before := 0
	for m in s.sk.mechs:
		before += m.unit.hull + m.unit.shield
	s._on_end_turn()
	s._question.yes()
	assert_eq(s.sk.round, 2, "round two began at once")
	assert_eq(s.sk.state, Skirmish.State.ASSIGN, "back to the player")
	var after := 0
	for m in s.sk.mechs:
		after += m.unit.hull + m.unit.shield
	assert_true(after < before, "the enemy acted in between")
	s.free()


func test_exposed_marker_appears_when_front_dies() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(90))
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 30, 10), Foe.make("archer", 30, 10, true)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._use_die(0, sk.front[0])
	s._end_turn_now()
	assert_true(sk.is_exposed(0), "column exposed in the sim")
	s.free()


func test_a_massive_foe_uses_the_tall_view() -> void:
	# Size, never the role: big is an attribute of any tier (15 October), so a synthetic one.
	var big := Foe.make("colossus", 140, 30)
	big.size = 2
	var s := _screen(3, big)
	var massive_cols := 0
	for col in range(3):
		if s._massive_views[col].visible:
			massive_cols += 1
			assert_false(s._slot_views[0][col].visible, "slot views hidden under a massive foe")
			assert_false(s._slot_views[1][col].visible, "both of them")
	assert_eq(massive_cols, 1, "one column shows the massive foe")
	s.free()


func test_screen_lays_out_four_columns() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(4, 4)
	for id in ["badger", "clydesdale"]:
		sk.add_mech(db.make_mech(id))
	# Ranks hold: four front-rank ghouls fill the front, four back-rank necromancers the back.
	var ghouls := Unit.pack(1, "ghouls", Vector2i.ZERO, "marsh", 2, 4, "revenant")
	sk.add_foes(db.foes_for(ghouls), ghouls)
	var necros := Unit.pack(2, "necromancers", Vector2i.ZERO, "marsh", 2, 4, "ghost")
	sk.add_foes(db.foes_for(necros), necros)
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_eq(s._slot_views[0].size(), 4, "four front views")
	assert_eq(s._massive_views.size(), 4, "four massive views")
	var first: UnitView = s._slot_views[0][0]
	var last: UnitView = s._slot_views[0][3]
	assert_true(first.position.x >= 0.0, "first column inside the screen")
	assert_true(last.position.x + last.size.x <= SkirmishScreen.W, "last column inside the screen")
	assert_true(s._view_foe.size() == 8, "eight foes shown")
	s.free()


## The log off the field (Ryan, 3 December: "log can move to a button popup"): LOG opens every line
## of the fight full screen, the open log follows the fight, and a press puts it away.
func test_the_log_opens_from_its_button_and_holds_every_line() -> void:
	var s := _screen(5)
	assert_true(s._log_btn != null and s._log_btn.text == "LOG", "a LOG button")
	for k in range(12):
		s.sk.log.append("line %d" % k)
	s._refresh()
	assert_false(s._log.visible, "full log closed to start")
	s._log_btn.pressed.emit()
	assert_true(s._log.visible, "LOG opens the full log")
	assert_true(s._log.text.text.contains("line 0") and s._log.text.text.contains("line 11"), "the full log has the whole fight")
	s.sk.log.append("line 12")
	s._refresh()
	assert_true(s._log.text.text.contains("line 12"), "and follows it while open")
	s._log.toggle()
	assert_false(s._log.visible, "and closes it again")
	s.free()


## Synthetic power records, as a fight holds them (Commander.build): content-agnostic.
static func _powers(list: Array) -> Array:
	var out: Array = []
	for p in list:
		out.append({"id": "p_" + str(p[0]), "name": "Power " + str(out.size()), "effect": str(p[0]), "value": int(p[2]) if p.size() > 2 else 0, "cooldown": int(p[1]), "ready": 0})
	return out


func _power_screen(list: Array) -> SkirmishScreen:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(3)
	for id in ["badger", "clydesdale", "kite"]:
		sk.add_mech(db.make_mech(id))
	var ghouls := Unit.pack(1, "ghouls", Vector2i.ZERO, "marsh", 2, 4, "revenant")
	sk.add_foes(db.foes_for(ghouls), ghouls)
	sk.set_powers(_powers(list))
	var screen := SkirmishScreen.new()
	screen.setup(sk)
	return screen


## The commander's powers where the log strip stood (Ryan, 3 December: "Go with two slots, they can
## go where the log is"): a slot each on the row, inside its glass, either side of REROLL and as tall
## and level (Ryan, 4 December: "They and the log/view/target buttons should be the same height"; "I
## think reroll should go between the two powers"); a power is aimed by a drag as a die is, what it
## may land on lit; a power aimed at nothing is used by a tap and read by a double-tap; a used one
## goes dark for its cooldown; a tap reads any other; UNDO takes it back.
func test_the_commanders_powers_sit_where_the_log_stood_and_are_aimed_by_a_drag() -> void:
	var was: Variant = Settings.display.get("skirmish_controls", "middle")
	Settings.display["skirmish_controls"] = "middle"   # the row on its glass: a desk machine may have saved another layout
	var s := _power_screen([["hold", 1], ["rerolls", 2, 2]])
	assert_eq(s._power_views.size(), 2, "a slot a power")
	var glass: Rect2 = s._bg.glass[0]
	var reroll: Rect2 = s._reroll_btn.get_rect()
	for k in range(2):
		var r: Rect2 = s._power_views[k].get_rect()
		assert_true(glass.encloses(r), "slot %d inside the row's glass" % k)
		assert_eq([r.position.y, r.size.y], [reroll.position.y, reroll.size.y], "slot %d as tall as REROLL and level with it" % k)
		assert_true(r.end.y <= s.DIE_Y, "slot %d over the dice" % k)
	assert_true(s._power_views[0].get_rect().end.x < reroll.position.x and reroll.end.x < s._power_views[1].position.x, "REROLL between them")
	assert_true(s._power_views[0].usable and s._power_views[1].usable, "both up with a use to make")
	# A tap reads a power aimed at something.
	s._on_power_tapped(0)
	assert_eq(s._pop, {"power": 0}, "a tap opens its readout")
	var lines: Array = s._details_entry.lines
	assert_true(lines.any(func(l) -> bool: return str(l.get("text", "")) == Templates.say("readout.cooldown", {"n": 1})), "its cooldown read as a component's")
	s._on_power_tapped(0)
	assert_true(s._pop.is_empty(), "a tap again closes it")
	# A drag: the dice it may land on lit, a drop on one lands it.
	s._on_power_drag_started(0)
	assert_eq(s._power_from, 0, "the power in hand")
	assert_true(s._power_views[0].armed, "its slot lit")
	for i in range(3):
		assert_true(s._dice[i].aimed and s._mech_views[i].highlight, "every die a target: %d" % i)
	assert_eq(s.power_target_at(Vector2(-100, -100)), null, "nothing off the field")
	s._on_power_drag_ended(s._dice[1].get_global_rect().get_center())
	assert_eq(s._power_from, -1, "let go")
	assert_eq(s.sk.mechs[1].held_entry, s.sk.mechs[1].face_index, "dropped on a die: the power lands there")
	assert_true(s._dice[1].held_over and s._dice[1].locked and not s._dice[1].spent, "the die wears its lock, still in play")
	assert_false(s._dice[0].aimed, "the lights go with the power")
	assert_eq(s._power_views[0].dark, 2, "the slot dark for the rest of the round and its cooldown")
	assert_false(s._power_views[0].usable or s._power_views[0].can_drag, "and takes no drag")
	# The power aimed at nothing (Ryan, 4 December: "Recalibrate should be a tap, not a drag"): it takes
	# no drag, a hold reads it, a tap uses it, and a tap on it dark reads it.
	var had := s.sk.rerolls_left
	assert_false(s._power_views[1].can_drag, "one aimed at nothing takes no drag")
	s._power_views[1].held.emit()
	assert_eq(s.sk.rerolls_left, had, "a hold spends nothing")
	assert_eq(s._pop.get("power", -1), 1, "it reads the power")
	s._power_views[1].held.emit()
	assert_true(s._pop.is_empty(), "and read again closes it")
	s._on_power_tapped(1)
	assert_eq(s.sk.rerolls_left, had + 2, "a tap: used")
	assert_true(s._power_views[1].dark > 0, "dark")
	s._on_power_tapped(1)
	assert_eq([s.sk.rerolls_left, s._pop.get("power", -1)], [had + 2, 1], "a tap on it dark reads it, using nothing")
	s._on_undo()
	assert_eq(s.sk.rerolls_left, had, "UNDO takes it back")
	assert_eq(s._power_views[1].dark, 0, "up again")
	s._on_undo()
	assert_eq(s.sk.mechs[1].held_entry, -1, "and the lock before it")
	assert_false(s._dice[1].held_over or s._dice[1].locked, "its lock gone")
	s.free()
	Settings.display["skirmish_controls"] = was


## What a power asks before it lands: Direct Order the component, the die's whole set shown, only
## those it may set taking a tap; CANCEL or a tap on the shade puts the power back unused. Retask asks
## nothing (Ryan, 4 December: it flips to the other kind): dropped on a die it lands at once.
func test_a_power_that_asks_opens_its_chooser_and_lands_with_the_answer() -> void:
	var s := _power_screen([["retask", 2], ["call", 3]])
	var ms: Skirmish.MechState = s.sk.mechs[0]
	s._on_power_drag_started(1)
	s._on_power_drag_ended(s._dice[0].get_global_rect().get_center())
	assert_true(s._chooser.visible, "Direct Order asks first")
	assert_eq(s._chooser_for, {"slot": 1, "mech": 0}, "for the die it was dropped on")
	var grid: GridContainer = s._chooser_box.get_child(0)
	assert_eq(grid.get_child_count(), ms.die.faces.size(), "the whole die shown")
	var pool := s.sk.power_choices(1, 0)
	var at := -1
	for k in range(grid.get_child_count()):
		var d: DieFaceView = grid.get_child(k)
		assert_eq(d.can_tap, pool.has(k), "only a component it may set takes a tap: %d" % k)
		if d.can_tap and at < 0:
			at = k
	assert_false(pool.has(ms.face_index), "never the one showing")
	s.close_chooser()
	assert_false(s._chooser.visible, "CANCEL puts it away")
	assert_eq(s.sk.power_dark_rounds(1), 0, "the power unused")
	if at >= 0:
		s._on_power_drag_started(1)
		s._on_power_drag_ended(s._dice[0].get_global_rect().get_center())
		s.choose_power(at)
		assert_false(s._chooser.visible, "an answer closes it")
		assert_eq(ms.face_index, at, "and the die shows the component chosen")
		assert_true(s.sk.power_dark_rounds(1) > 0, "the power used")
	var who := -1
	for i in range(1, 3):
		if s.sk.power_aims(0, i):
			who = i
			break
	assert_true(who >= 0, "a die with a component of the other kind to turn to")
	var was := s.sk.mechs[who].face().is_weapon()
	s._on_power_drag_started(0)
	s._on_power_drag_ended(s._dice[who].get_global_rect().get_center())
	assert_false(s._chooser.visible, "Retask asks nothing")
	assert_true(s.sk.power_dark_rounds(0) > 0, "it lands at once")
	assert_ne(s.sk.mechs[who].face().is_weapon(), was, "the die turned to the other kind")
	s.free()


## A die a commander locks in says so: it wears its lock used or not, a second and heavier set of
## brackets and LOCKED IN, its readout naming the component it keeps; no hold unlocks it and REROLL
## passes it by; the next round opens on that component with the screen's own lock on it.
func test_a_die_locked_in_says_so() -> void:
	var s := _power_screen([["hold", 1]])
	var ms0: Skirmish.MechState = s.sk.mechs[0]
	var at := ms0.face_index
	assert_true(s.use_power(0, 0), "locked in")
	assert_true(s._dice[0].held_over and s._dice[0].locked and not s._dice[0].spent, "the die wears its lock, still in play")
	assert_false(s._reroll_indices().has(0), "REROLL passes it by")
	s._toggle_lock(0)
	assert_eq(s._pop, {"die": 0}, "a hold reads it")
	assert_true(s._dice[0].locked and not s.locked[0], "and leaves the commander's lock as it stands")
	assert_true(s._details_entry.lines.any(func(l) -> bool: return str(l.get("text", "")) == Templates.say("state.held", {"piece": s.sk.entry_name(ms0, at)})), "its readout names what it keeps")
	s._close_pop()
	s._end_turn_now()
	assert_eq(ms0.face_index, at, "the next round opens on the entry it was locked into")
	assert_true(s.locked[0] and not s._reroll_indices().has(0), "the screen's own lock on it, kept from the reroll until unlocked")
	s.free()


## A power aimed at a Sprite lights the Sprites it may land on and lands on the one it is dropped on;
## one over the whole team lands on any Frame it is dropped on; a Decoy dropped on its Sprite waits,
## its aim pinned there and the Frames it may turn the Sprite on lit, a tap on one landing it and a
## tap on nothing putting it back.
func test_powers_aimed_at_a_sprite_the_team_and_a_decoys_frame() -> void:
	var s := _power_screen([["expose", 2, 2], ["team_cooling", 3, 2], ["lure", 2]])
	var foe: Foe = null
	for f in s.sk.field_foes():
		if s.sk.power_aims_foe(2, f):
			foe = f
			break
	assert_true(foe != null, "a Sprite a Decoy may turn")
	var fv := s._foe_view_for(foe)
	var at := fv.get_global_transform() * fv.drawing_rect().get_center()
	s._on_power_drag_started(0)
	assert_true(fv.highlight, "the Sprites it may land on lit")
	assert_false(s._dice[0].aimed or s._mech_views[0].highlight, "no Frame lit for it")
	assert_eq(s.power_target_at(at), foe, "over the Sprite: its target")
	assert_eq(s.power_target_at(s._dice[0].get_global_rect().get_center()), null, "a die is not")
	s._on_power_drag_ended(at)
	assert_eq(Effects.stacks_of(foe, "exposure"), 2, "dropped on the Sprite: painted")
	s._on_power_drag_started(1)
	for i in range(3):
		assert_true(s._dice[i].aimed and s._mech_views[i].highlight, "every Frame lit for the team's power: %d" % i)
	assert_eq(s.power_target_at(s._mech_views[2].get_global_rect().get_center()), 2, "any Frame takes its drop")
	s._on_power_drag_ended(s._mech_views[2].get_global_rect().get_center())
	for m in s.sk.mechs:
		assert_eq(Effects.stacks_of(m.unit, "coolant"), 2, "every Frame gains its Coolant: %s" % m.unit.display_name)
	var to: Array = s.sk.lure_frames(2, foe)
	s._on_power_drag_started(2)
	s._on_power_drag_ended(at)
	assert_eq(s._power_wait, {"slot": 2, "foe": foe}, "dropped on the Sprite: it waits on its Frame")
	assert_true(s._power_views[2].armed and s.sk.power_dark_rounds(2) == 0, "its slot lit, the power unused yet")
	for i in range(3):
		assert_eq(s._mech_views[i].highlight, to.has(i), "the Frames it may turn the Sprite on lit: %d" % i)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	s._gui_input(press)
	assert_true(s._power_wait.is_empty() and s.sk.power_dark_rounds(2) == 0, "a tap on nothing puts it back unused")
	s._on_power_drag_started(2)
	s._on_power_drag_ended(at)
	var off := -1
	for i in range(3):
		if not to.has(i):
			off = i
	if off >= 0:
		s._on_mech_tapped(off)
		assert_false(s._power_wait.is_empty(), "a tap on a Frame it may not turn the Sprite on reads it, the Decoy still waiting")
		s._close_pop()
	s._on_mech_tapped(int(to[0]))
	assert_true(s._power_wait.is_empty(), "a tap on a lit Frame lands it")
	assert_eq(foe.target, s.sk.mechs[int(to[0])], "the Sprite turned on it")
	assert_true(s.sk.power_dark_rounds(2) > 0, "the power used")
	s.free()


## A power over the whole field (Feint) lights every Sprite it may be dropped on and lands on the one
## it is dropped on: the field is drawn with the ranks traded, each Sprite's view in the slot it now
## stands in, and END TURN draws them back where they stood before the Sprites' turn plays.
func test_a_feint_draws_the_ranks_traded_and_back() -> void:
	var s := _power_screen([["rank_flip", 3]])
	var foe: Foe = null
	for f in s.sk.field_foes():
		if not f.is_massive() and s.sk.twin_of(f) == null:
			foe = f
			break
	assert_true(foe != null, "a Sprite alone in its slot")
	var rank := foe.rank
	var col := foe.column
	var fv := s._foe_view_for(foe)
	var at := fv.get_global_transform() * fv.drawing_rect().get_center()
	s._on_power_drag_started(0)
	for f in s.sk.field_foes():
		assert_true(s._foe_view_for(f).highlight, "every Sprite lit: %s" % f.display_name)
	assert_false(s._dice[0].aimed or s._mech_views[0].highlight, "no Frame lit for it")
	assert_eq(s.power_target_at(at), foe, "over a Sprite: its target")
	s._on_power_drag_ended(at)
	assert_eq(foe.rank, 1 - rank, "dropped on a Sprite: the ranks trade")
	assert_true(s._foe_view_for(foe) == s._slot_views[1 - rank][col], "its view drawn in the slot it now stands in")
	s._end_turn_now()
	assert_true(s.sk.flipped_columns.is_empty() and foe.rank == rank, "END TURN: the ranks trade back")
	assert_true(s._foe_view_for(foe) == s._slot_views[rank][col], "drawn where it stood")
	s.free()


func test_a_killed_foe_shows_no_intent_and_no_arrow() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(90))
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 30, 10), Foe.make("revenant", 30, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._toggle_all_arrows(true)
	assert_eq(s._arrows.arrows.size(), 2, "both ghouls aim at the only mech")
	var first: Foe = sk.front[0]
	s._use_die(0, first)
	assert_eq(sk.front[0], null, "the kill cleared its slot at once")
	assert_eq(s._foe_view_for(first), null, "no view holds it any more")
	assert_eq(s._arrows.arrows.size(), 1, "its arrow is gone")
	s.free()


func test_a_suppressed_foe_shows_its_chip_in_place_of_its_intent() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(5, Face.Reach.DIRECT, Face.Keyword.SUPPRESS))
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 30, 10), Foe.make("revenant", 30, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._toggle_all_arrows(true)
	var first: Foe = sk.front[0]
	var v := s._foe_view_for(first)
	assert_eq(v.intent_kind, "attack", "it shows its blow before the spend")
	s._use_die(0, first)
	assert_true(first.alive() and first.is_suppressed(), "struck and suppressed, still standing")
	assert_eq(v.intent_kind, "", "its intent clears")
	assert_eq(str(v.statuses[0][0]), "suppress", "the Suppressed chip leads the row in its place")
	assert_eq(s._arrows.arrows.size(), 1, "only the other foe's arrow stays")
	s._open_pop(s._pop_for(v))
	var text := s._details_entry.text()
	assert_false(text.contains("INTENT") or text.contains("Target:"), "the hold lists no intent and names no target: %s" % text)
	assert_true(text.contains("Suppressed"), "its Suppressed chip says what it does this round")
	s.free()


## A move on one of its own runs its line to its pick (Ryan, 26 November: "Can't we run a dashed
## line to the sprite target?"), from under the caster's intent plate to the top of its pick, and its
## hold names the pick; a stun on that pick, which the cleanse lifts first, leaves its intent, its line
## and its hold's intent showing (his: "a stunned sprite shows no intent line, but on cleanse it does
## show").
func test_a_cleanse_runs_its_line_to_its_pick_and_a_freed_pick_keeps_its_intent() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(5, Face.Reach.DIRECT, Face.Keyword.SUPPRESS))
	sk.add_mech(m)
	var healer := Foe.make("Cleanser", 500, 1)
	healer.content_id = "caster"
	healer.actions = [{"id": "hallow", "name": "Hallow", "kind": "defend", "effect": "cleanse", "weight": 1, "when": "ally_marked", "text": ""}]
	healer.action = healer.actions[0]
	var a := Foe.make("Ghoul", 500, 10)
	a.content_id = "revenant"
	Effects.stack(a, Effects.STATUS["vitriol"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	sk.add_foes([healer, a])
	sk.layout = ["caster", "revenant"]   # the cleanser left, so it acts first
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._toggle_all_arrows(true)
	assert_eq(sk.field_foes(), [healer, a] as Array[Foe], "the cleanser first in strike order")
	assert_eq(healer.ally_pick, a, "its cleanse picks the marked one as the round opens")
	var hv := s._foe_view_for(healer)
	var av := s._foe_view_for(a)
	var inv := s._arrows.get_global_transform().affine_inverse()
	var line := [inv * hv.intent_anchor_global(), inv * av.bar_anchor_global()]
	var to_pick := func() -> bool: return s._arrows.arrows.any(func(x: Array) -> bool: return x[0] == line[0] and x[1] == line[1] and x.size() <= 3)
	assert_true(to_pick.call(), "a line from the cleanser's feet to the top of its pick, drawn as an intent's")
	assert_eq(s._arrows.arrows.size(), 2, "with the pick's own line to the machine")
	s._open_pop(s._pop_for(hv))
	assert_true(s._details_entry.text().contains("Target: Ghoul"), "its hold names its pick: %s" % s._details_entry.text())
	s._use_die(0, a)
	assert_true(a.is_suppressed() and a.freed, "stunned, and freed: the cleanse comes first")
	assert_eq(av.intent_kind, "attack", "so its intent stays")
	assert_true(to_pick.call() and s._arrows.arrows.size() == 2, "and both lines stay")
	s._open_pop(s._pop_for(av))
	assert_true(s._details_entry.text().contains("INTENT"), "its hold keeps its intent: %s" % s._details_entry.text())
	s.free()


func test_the_last_kill_ends_the_fight_without_end_turn() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(90))
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 30, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._use_die(0, sk.front[0])
	assert_eq(sk.outcome, Skirmish.Outcome.VICTORY, "decided by the die")
	assert_true(s._outcome.visible, "the outcome shows at once (headless: no delay)")
	assert_eq(s._outcome.title.text, "VICTORY", "title")
	assert_true(s._end_btn.disabled, "nothing left to end")
	s.free()


## A capped store on the screen (Ryan, 22 October: every store a bar; 10 November: "Resource bars
## like the badgers should be the same shape as the other resource bars, and continuous ...
## nestle under the Heat bar, same shape, divided into four clear segments"): one bar under the
## heat, a gauge's own shape and step, a segment a stack up to its cap, lit to its count, in its
## chip's colour, and no chip; a stack spent from it bursts on the segment that emptied. The
## Honey Badger's Ore, its most three.
func test_a_capped_store_shows_as_a_segmented_bar_under_the_heat_in_its_chips_place() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.add_loads(m, 2)
	s._refresh()
	var v: UnitView = s._mech_views[0]
	var glyph := SkirmishScreen.status_glyph("hopper")
	assert_eq([int(v.store[0]), int(v.store[1])], [2, 3], "two of three segments lit")
	assert_eq(str(v.store[3]), glyph, "the store's own mark, for its burst")
	# The bar is one more gauge in the stack: under the last of them, their width, their height.
	assert_eq(v._store_step(), UnitView.BAR_STEP, "it takes a gauge's step in the stack")
	var first: Rect2 = v._store_cell(0)
	var last: Rect2 = v._store_cell(2)
	assert_true(is_equal_approx(first.position.y, v._bars_top() + v.bars.size() * UnitView.BAR_STEP), "directly under the heat, the last gauge")
	assert_true(is_equal_approx(first.position.x, v.size.x * 0.1) and is_equal_approx(last.end.x, v.size.x * 0.9), "across the gauges' own width")
	assert_eq(first.size.y, UnitView.BAR_H, "a gauge's height")
	# Its units are cells of their own, one width, clear ground between each and the next (Ryan,
	# 10 November: "split them into different bars with borders and whitespace, in the same row").
	for k in range(2):
		var here: Rect2 = v._store_cell(k)
		var next: Rect2 = v._store_cell(k + 1)
		assert_true(next.position.x - here.end.x >= 1.0, "a hairline of ground between cell %d and %d" % [k, k + 1])
		assert_true(is_equal_approx(here.size.x, next.size.x) and is_equal_approx(here.position.y, next.position.y), "one width, one row")
	for r in s._mech_rows(0):
		assert_ne(str(r[0]), glyph, "and no chip for the Ore")
	Effects.spend_stacks(m, "hopper", 1)
	s._refresh()
	v.spend_chip(glyph)
	assert_true(v._spend >= 0.0 and v._spend_glyph == glyph, "the spent stack bursts")
	assert_eq(int(v.store[0]), 1, "one segment left lit")
	assert_true(((v._chip_rects[glyph][0]) as Rect2).encloses(v._store_cell(1)), "the burst on the segment that emptied")
	s.free()


## The Honey Badger's hopper is such a bar, four segments, and what its loads are worth is an
## Armoured chip like any buff's, never an ability's (10 November).
func test_the_badgers_ore_is_a_bar_and_its_armour_an_ability_chip() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.passive = {}
	m.modifiers.clear()
	m.grant_passive({"id": "ore", "name": "Ore", "description": "", "effects": [
		{"trigger": "static", "effect": "fill_hopper", "value": 1, "cap": 4},
		{"trigger": "static", "effect": "hopper_plate", "value": 1, "at": 3}]})
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.add_loads(m, 3)
	s._refresh()
	var v: UnitView = s._mech_views[0]
	assert_eq([int(v.store[0]), int(v.store[1])], [3, 4], "three of four segments lit")
	var chips := 0
	for r in s._mech_rows(0):
		if str(r[0]) == SkirmishScreen.status_glyph("ore_plate"):
			chips += 1
			assert_ne(str(r[5]) if r.size() > 5 else "", "buff", "no buff's chip: an Ability, which no Purge takes")
	assert_eq(chips, 1, "one Ore chip for the armour, and none for the store itself")
	s.free()


## A timed buff spent in two rounds is two grants, each going when its own rounds run out
## (16 October), and one status on the machine: one chip, counting every stack.
func test_a_status_granted_in_two_rounds_is_one_chip_with_every_stack() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.remove(m, "overcharged")
	Effects.grant_buff(m, "overcharged", 1, "buff", sk.round + 1)
	Effects.grant_buff(m, "overcharged", 1, "buff", sk.round + 2)
	s._refresh()
	var texts: Array[String] = []
	for r in s._mech_rows(0):
		if str(r[0]) == SkirmishScreen.status_glyph("overcharged"):
			texts.append(str(r[1]))
	assert_eq(texts, ["2"] as Array[String], "one chip for the status, counting both grants, a plain number (rule 17)")
	s.free()


## The chip texts machine `i` wears for status `id`, one a chip.
func _chips_for(s: SkirmishScreen, i: int, id: String) -> Array[String]:
	var texts: Array[String] = []
	for r in s._mech_rows(i):
		if str(r[0]) == SkirmishScreen.status_glyph(id):
			texts.append(str(r[1]))
	return texts


## Every status is a chip whatever its scope (Ryan, 16 October: the Ammit is Empowered, "so
## anything that interacts with overcharged needs it displayed"). Stacks a battle keeps (the
## Ammit's Empowered from 16 October until its rework of 12 November, its Essence since; here a
## battle's own grant) are a chip with their count; a buff's for the round joins them in the one
## chip, and the hold and the codex each list the status once.
func test_a_status_kept_for_the_battle_is_a_chip_with_its_count() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	m.grant_passive({"id": "keeper", "name": "Keeper", "description": "A rule of its own, and no status.",
		"effects": [{"trigger": "static", "effect": "add_stat", "stat": "hull", "value": 5}]})
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.remove(m, "overcharged")
	Effects.stack(m, Effects.STATUS["overcharged"], Effects.BATTLE, "reward", 2, Effects.DECAY_NONE)   # two stacks the battle keeps
	s._refresh()
	assert_eq(_chips_for(s, 0, "overcharged"), ["2"] as Array[String], "an Empowered chip with its count")
	Effects.grant_buff(m, "overcharged", 1, "buff", sk.round)
	s._refresh()
	assert_eq(_chips_for(s, 0, "overcharged"), ["3"] as Array[String], "a buff's for the round joins it in one chip")
	var held := 0
	for l in s._mech_hold_lines(0):
		if str(l["style"]) == "chip" and str(l["text"]).begins_with("Empowered"):
			held += 1
	assert_eq(held, 1, "the hold lists it once")
	var named := 0
	for note in Effects.explain(m, m.die.faces[0]):
		if note.contains("Empowered"):
			named += 1
	assert_eq(named, 1, "the die's row names it once")
	var listed := 0
	for e in db.codex_for_unit(m)["effects"]:
		if str(e["name"]).begins_with("EMPOWERED"):
			listed += 1
			assert_eq([str(e["name"]), str(e["note"])], ["EMPOWERED 2", "KEPT FOR THE BATTLE"], "the battle's stacks among the active effects, never a reward, with their count; the round's buff is no part of what the battle keeps")
	assert_eq(listed, 1, "and the codex once: the kept stacks, which the battle carries past this fight")
	# What is no status stays in the codex: a passive of its own, and a battle reward.
	Effects.grant(m, Effects.make({"id": "spoils", "name": "Spoils", "description": "Hull +10.",
		"effects": [{"trigger": "static", "effect": "add_stat", "stat": "hull", "value": 10}]}, Effects.BATTLE, "reward"))
	s._refresh()
	var rules := 0
	for r in s._mech_rows(0):
		if str(r[2]).begins_with("Keeper") or str(r[2]).begins_with("Spoils"):
			rules += 1
	assert_eq(rules, 0, "a passive and a battle reward that are no status are no chip")
	assert_true(Effects.is_status("corrupted_1") and Effects.is_status("disabled_0"), "a die entry's Corrupted and Disabled are statuses")
	assert_false(Effects.is_status("keeper") or Effects.is_status("disabled_x"), "a passive is none")
	s.free()


## A foe's brace is Braced, the machines' status (16 October): the foe wears Braced's chip with
## the armour it adds, and a Protect on top is the same chip, whatever scope each grant is in.
func test_a_braced_foe_wears_one_braced_chip() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	sk.add_mech(m)
	var foe := Foe.make("revenant", 300, 10)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	foe.action = {"id": "dig", "name": "Dig", "kind": "defend", "effect": "brace", "value": 10, "weight": 1, "text": ""}
	sk._foe_acts(foe, sk.mechs[0])
	foe.action = {"id": "ward", "name": "Ward", "kind": "defend", "effect": "brace_all", "value": 5, "weight": 1, "text": ""}
	sk._foe_acts(foe, sk.mechs[0])
	var chips: Array = []
	for r in s._foe_rows(foe):
		if str(r[0]) == SkirmishScreen.status_glyph("braced"):
			chips.append(r)
	assert_eq(chips.size(), 1, "one chip for its brace and the Protect on top")
	if chips.size() == 1:
		assert_eq(str(chips[0][1]), "+15", "the armour both add")
		assert_eq(str(chips[0][2]), "Armoured +15", "named Armoured, as a machine's is, with what the chip counts (its meaning a tap on the term), its role its colour")
		assert_eq(str(chips[0][5]), "buff", "and its chip wears a buff's mark")
	s.free()


## A Sprite's Empowered chip is its count, a point a stack: what else moves its blow (its Sapped, its
## rage) is that status's own chip, and the blow's number holds it all.
func test_a_sprites_empowered_chip_is_its_own_count() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	sk.add_mech(m)
	var foe := Foe.make("revenant", 300, 10)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	for st in [["overcharged", 3], ["sapped", 3], ["enraged", 2]]:
		Effects.stack(foe, Effects.STATUS[st[0]], Effects.SKIRMISH, "test", st[1])
	var chips: Array = s._foe_rows(foe).filter(func(r) -> bool: return str(r[2]).begins_with(str(Effects.status_name("overcharged"))))
	assert_eq(chips.map(func(r) -> Array: return [r[1], r[2]]), [["+3", "Empowered +3"]], "three stacks, whatever its Sapped and its rage make of the blow")
	s.free()


## A rally on its way (Ryan, 26 October: "The intents should take into account incoming buffs.
## They should have a pulsing version of the incoming buff as a preview chip"): the foe after the
## rallier shows its lifted blow and wears the preview chip, the rallier none, and both go the
## moment the rallier falls.
func test_an_incoming_rally_lifts_the_intent_and_wears_a_preview_chip_until_the_rallier_falls() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(500, Face.Reach.DIRECT))
	sk.add_mech(m)
	var lord := Foe.make("revenant", 30, 50)
	var howl := {"id": "howl", "name": "Howl", "kind": "buff", "effect": "rally", "value": 5, "weight": 1, "text": ""}
	lord.actions = [Foe.basic_action(), howl]
	var g := Foe.make("revenant", 300, 10)
	sk.add_foes([lord, g])
	var s := SkirmishScreen.new()
	s.setup(sk)
	lord.action = howl
	s._refresh()
	var v := s._foe_view_for(g)
	assert_eq(sk.intent_value(g), 15, "its blow lifted by the Howl on its way")
	var lifted := v.intent_value
	assert_eq(lifted, 15, "the plate that blow as it leaves the foe")
	var previews: Array = []
	for st in v.statuses:
		if st.size() >= 4 and str(st[3]) == "preview":
			previews.append(st)
	assert_eq(previews.size(), 1, "and one preview chip says why")
	if previews.size() == 1:
		assert_eq(str(previews[0][1]), "+5", "at the rally's value")
	# The rallier is Empowered by its own rally too (15 November), so it wears the chip coming.
	var own: Array = s._foe_view_for(lord).statuses.filter(func(st: Array) -> bool: return st.size() >= 4 and str(st[3]) == "preview")
	assert_eq(own.size(), 1, "the rallier wears one too: its own rally reaches it")
	if own.size() == 1:
		assert_eq(str(own[0][1]), "+5", "at the rally's value")
	s._use_die(0, lord)
	assert_false(lord.alive(), "the rallier falls")
	v = s._foe_view_for(g)
	assert_eq(sk.intent_value(g), 10, "the blow drops at once")
	assert_true(v.intent_value < lifted, "and the intent with it")
	for st in v.statuses:
		assert_false(st.size() >= 4 and str(st[3]) == "preview", "and the chip goes")
	s.free()


## Every status on its way wears a pulsing preview chip (Ryan, 26 October: "All incoming chips
## should appear as pulsing opacity versions"): the Ablating a foe's rider leaves on the machine it
## strikes, and none on a foe nothing is on its way to; a foe the round kills wears
## its skull and no chips on the way.
func test_every_status_on_its_way_wears_a_preview_chip() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.blank())
	m.shield = 0
	sk.add_mech(m)
	var g := Foe.make("revenant", 300, 4)
	g.actions[0]["keywords"] = ["ablate"]
	g.actions[0]["ablate"] = 2
	sk.add_foes([g])
	var s := SkirmishScreen.new()
	s.setup(sk)
	g.target = sk.mechs[0]
	s._refresh()
	var previews: Array = s._foe_view_for(g).statuses.filter(func(st) -> bool: return st.size() >= 4 and str(st[3]) == "preview")
	assert_eq(previews.size(), 0, "nothing is on its way to the foe, so it wears no preview chip")
	var mine: Array = s._mech_rows(0).filter(func(r) -> bool: return r.size() >= 5 and str(r[4]) == "preview")
	assert_eq(mine.size(), 1, "the machine wears one")
	if mine.size() == 1:
		assert_eq(str(mine[0][0]), SkirmishScreen.status_glyph("ablating_mech"), "the Ablating its rider leaves")
		assert_eq(str(mine[0][1]), "2", "at the two stacks it lands at")
	# A foe the die in hand kills with an Ablate weapon wears the skull and the Ablate coming, both
	# (Ryan, 26 October: "It should be in addition ... some of those chips might be the cause").
	var torch := Face.attack(1, Face.Reach.DIRECT, Face.Keyword.ABLATE)
	torch.ablate = 3
	m.die = Die.single(torch)
	sk.mechs[0].die = m.die
	sk.mechs[0].face_index = 0
	g.hp = 1
	s._drag_from = 0
	s._drag_over = g
	s._refresh()
	var rows := s._foe_rows(g)
	assert_true(rows.any(func(r) -> bool: return str(r[0]) == "skull" and str(r[1]) == ""), "over it, it wears the skull")
	assert_true(rows.any(func(r) -> bool: return str(r[0]) == "skull" and r.size() > 5 and str(r[5]) == "death"), "Death, by what it is for (the chip roles')")
	assert_true(rows.any(func(r) -> bool: return r.size() >= 5 and str(r[4]) == "preview" and str(r[0]) == "ablate"), "and the Ablate on its way beside it")
	s._drag_from = -1
	s._drag_over = null
	s.free()


## A kill a foe comes back from takes the skull's place in the preview (Ryan, 7 November: "a revive
## or a split SHOULD be a preview chip that shows up, taking the place of a death chip"): the
## rising arrow on a foe that gets back up, the fork on one that splits, and no skull on either.
## The screen plays a fall and a rise only where the engine says one happened (the audit's
## eleventh bug, 8 November): a Purge that takes a foe's Getting Back Up without felling it plays
## no death; a blow that fells a foe that gets back up plays its fall and its rise.
func test_a_purge_that_takes_undying_from_a_standing_foe_plays_no_death() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	var purge := Face.attack(1, Face.Reach.DIRECT, [Face.Keyword.DISPEL])
	purge.dispel = 1
	m.die = Die.single(purge)
	sk.add_mech(m)
	var riser := Foe.make("revenant", 30, 2)
	sk.add_foes([riser])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.stack(riser, Effects.STATUS["risen"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_true(s._use_die(0, riser), "the purge, a scratch")
	assert_false(Effects.has(riser, "risen"), "its Getting Back Up taken")
	assert_eq(s.spend_played, {"dead": [], "rose": []}, "and no fall nor rise played")
	s.free()
	var s2_sk := Skirmish.new(1)
	var m2 := db.make_mech("badger")
	m2.die = Die.single(Face.attack(50, Face.Reach.DIRECT))
	s2_sk.add_mech(m2)
	var back := Foe.make("revenant", 10, 2)
	s2_sk.add_foes([back, Foe.make("revenant", 300, 2)])
	var s2 := SkirmishScreen.new()
	s2.setup(s2_sk)
	Effects.stack(back, Effects.STATUS["risen"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_true(s2._use_die(0, back), "the felling blow")
	assert_eq(s2.spend_played, {"dead": [back], "rose": [back]}, "its fall and its rise played")
	s2.free()


func test_a_foe_that_comes_back_wears_its_return_in_place_of_the_skull() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(50, Face.Reach.DIRECT))
	sk.add_mech(m)
	var riser := Foe.make("revenant", 10, 2)
	var gel := Foe.make("revenant", 10, 2)
	gel.on_death = {"summon": "revenant", "count": 2}
	sk.foe_factory = func(id: String) -> Foe: return Foe.make(id, 5, 1)
	sk.add_foes([riser, gel])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.stack(riser, Effects.STATUS["risen"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	var glyphs := func(f: Foe) -> Array:
		return s._foe_rows(f).filter(func(r) -> bool: return r.size() >= 5 and str(r[4]) == "preview").map(func(r) -> String: return str(r[0]))
	s._drag_from = 0
	s._drag_over = riser
	s._refresh()
	assert_true(glyphs.call(riser).has("rises"), "the die over the riser: it gets back up")
	assert_false(glyphs.call(riser).has("skull"), "and wears no skull")
	s._drag_over = gel
	s._refresh()
	assert_true(glyphs.call(gel).has("splits"), "over the gel: it splits")
	assert_false(glyphs.call(gel).has("skull"), "and wears no skull")
	s._drag_over = riser
	Effects.remove(riser, "risen")
	s._refresh()
	assert_true(glyphs.call(riser).has("skull"), "a foe with nothing to come back with keeps the skull")
	s._drag_from = -1
	s._drag_over = null
	s.free()


## Abilities (Ryan, 8 November: "Nob, and any other enemies with a passive ability, should have an
## unpurgable passive chip that points out what's going on ... It's not a Buff, it's not a Debuff,
## it's labelled as an Ability, so it doesn't get purged"; "Can use this for player units as well,
## like the armadillo's form"): each its glyph in an edged hexagon, ahead of the statuses, its hold
## line naming it an Ability; a Purge takes the buffs and leaves them.
## A buff a passive banks with a cap (one at most here) is a buff and wears
## its chip; only a capped store shows as a bar in its place (the Honey Badger's Ore). Synthetic
## passive.
func test_a_capped_buff_wears_its_chip_and_only_a_store_is_a_bar() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.grant_passive({"id": "test_cap", "name": "Cap", "description": "", "effects": [{"trigger": "on_hull_damage", "effect": "stack_status", "value": "overcharged", "stacks": 1, "cap": 1}]})
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.fire(m, "on_hull_damage", 5)
	Effects.add_loads(m, 2)
	s._refresh()
	assert_eq(Effects.store_cap(m, "overcharged"), 1, "a capped buff")
	var rows: Array = s._mech_rows(0)
	var buff := SkirmishScreen.status_glyph("overcharged")
	assert_true(rows.any(func(r: Array) -> bool: return str(r[0]) == buff), "it wears its chip")
	assert_false(rows.any(func(r: Array) -> bool: return str(r[0]) == SkirmishScreen.status_glyph("hopper")), "the Ore, a store, shows as its bar")
	s.free()


func test_an_ability_wears_its_own_chip_and_no_purge_takes_it() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1, 4)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.blank())
	sk.add_mech(m)
	var nob := db.make_foe("goblin_nob")
	var gel := Foe.make("gel", 30, 1)
	gel.on_death = {"summon": "gel_half", "count": 2, "pair": true}
	var beast := Foe.make("gargantuan_king", 30, 5)
	beast.on_death = {"blow": Foe.death_blow_from({"name": "Meteor", "factor": 1.0, "keywords": ["all"]})}
	var lord := Foe.make("lord", 30, 5)
	lord.drains = true   # a drain is its foe's own Ability since 16 November, no rider on a blow
	var wary := Foe.make("wary", 30, 5, true)   # the back rank: the front holds four
	wary.strikes_when_buffed = true   # the goblins' Timid (20 November), a synthetic carrier
	sk.add_foes([nob, gel, beast, lord, wary])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.stack(m, Effects.STATUS["sealed"], Effects.SKIRMISH, "seal", 1, Effects.DECAY_NONE)
	Effects.grant_buff(m, "overcharged", 2, "buff:overcharge_coil", sk.round)
	Effects.stack(nob, Effects.STATUS["enraged"], Effects.SKIRMISH, "foe:goblin_nob", 2, Effects.DECAY_NONE)
	s._refresh()
	var ability := func(rows: Array) -> Array:
		return rows.filter(func(row) -> bool: return row.size() >= 5 and str(row[4]) == "ability")
	var mine: Array = ability.call(s._mech_rows(0))
	assert_eq(mine.size(), 1, "the seal, the machine's form, is an ability")
	if mine.size() == 1:
		assert_true(str(mine[0][2]).begins_with("Sealed"), "its hold line names it, the hexagon its role")
	assert_true(s._mech_views[0].statuses.any(func(st) -> bool: return st.size() >= 4 and str(st[3]) == "ability"), "and the machine's view draws it on its tile")
	assert_eq(ability.call(s._foe_rows(nob)).size(), 1, "the Nob's rage is its ability")
	assert_true(str(ability.call(s._foe_rows(nob))[0][2]).contains("Gain 1 Enraged"), "which says what goes on, Enraged's growth on what grants it (27 November)")
	assert_true(s._foe_rows(nob).any(func(row) -> bool: return str(row[2]) == "Enraged 2" and (row.size() < 5 or str(row[4]) != "ability")), "and what it has gathered is a buff's chip beside it")
	assert_true(str(ability.call(s._foe_rows(gel))[0][2]) == Templates.say("ability.splits"), "a Gel's split is its ability")
	assert_true(str(ability.call(s._foe_rows(beast))[0][2]).contains("Last Gasp: Meteor"), "a last act is the Gargantuan King's")
	assert_true(str(ability.call(s._foe_rows(lord))[0][2]).begins_with("Drain"), "a drain is its foe's own, named on its chip")
	assert_true(str(ability.call(s._foe_rows(wary))[0][2]).begins_with("Timid"), "a foe that strikes only when buffed says so on its chip")
	Effects.purge(m, 9)
	Effects.purge(nob, 9)
	assert_true(Effects.is_sealed(m), "a Purge leaves the seal")
	assert_false(Effects.has(m, "overcharged"), "and takes the buff")
	assert_eq([nob.rage, Effects.stacks_of(nob, "enraged")], [1, 0], "the rage stays, what it gathered goes")
	s._refresh()
	assert_eq(ability.call(s._foe_rows(nob)).size(), 1, "its chip still there")
	s.free()


## The four buffs a foe's specials grant (the ladder's brief, B; 28 October) wear the machines'
## chips on a foe, each its own mark: Primed's lit flame never the team's Ablating's hollow one,
## Regenerating's heart never Undying's rising, the Barrier's wall and the Ward's struck ring.
func test_a_foes_four_buffs_wear_their_own_chips() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	sk.add_mech(m)
	var foe := Foe.make("revenant", 300, 10)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.stack(foe, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 2)
	Effects.stack(foe, Effects.STATUS["risen"], Effects.SKIRMISH, "foe:revenant", 1, Effects.DECAY_NONE)
	Effects.stack(foe, Effects.STATUS["primed"], Effects.SKIRMISH, "foe:caster", 2, Effects.DECAY_NONE)
	Effects.stack(foe, Effects.STATUS["barrier"], Effects.SKIRMISH, "foe:caster", 1, Effects.DECAY_TURN_ALL)
	Effects.stack(foe, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:caster", 1, Effects.DECAY_TURN_ALL)
	Effects.stack(foe, Effects.STATUS["regenerating"], Effects.SKIRMISH, "foe:caster", 4, Effects.DECAY_TICK)
	var by := {}
	for r in s._foe_rows(foe):
		by[str(r[0])] = r
	for g in ["primed", "barrier", "ward", "regenerating"]:
		assert_true(by.has(g), "a %s chip" % g)
	assert_true(by.has("ablate") and by.has("rises"), "beside the Ablating and the Undying, each its own")
	# The readout names each chip with its count, never what it does (Ryan, 2 November: "unit popups
	# don't need the chips descriptions spelled out now that we can tap keywords").
	if by.has("primed"):
		assert_eq(str(by["primed"][1]), "2", "Primed counts its stacks, a plain number (rule 17)")
		assert_eq(str(by["primed"][2]), "Primed 2", "and the readout names it with them (rule 16: \"Name N\")")
	if by.has("regenerating"):
		assert_eq(str(by["regenerating"][1]), "4", "Regenerating counts its stacks")
		assert_eq(str(by["regenerating"][2]), "Regenerating 4", "and the readout names it with them, its tip what they do")
	if by.has("barrier"):
		assert_eq(str(by["barrier"][2]), "Barrier", "a foe's Barrier by its name alone, its meaning the term's")
	assert_eq(SkirmishScreen.status_glyph("primed"), "primed", "the same chip on a machine")
	s.free()


## A foe whose machine falls before it acts strikes the pick it will make (26 October: no pick is
## open): its own arrow stays on its pick, the intent whatever reads it still needs, and a second,
## dashed the way a lure's turn is drawn, goes to the machine its blow lands on.
func test_a_foe_whose_machine_falls_first_draws_its_arrow_dashed_to_the_machine_it_will_strike() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var a := db.make_mech("badger")
	a.die = Die.single(Face.blank())
	a.shield = 0
	a.hull = 1
	sk.add_mech(a)
	var b := db.make_mech("clydesdale")
	b.die = Die.single(Face.blank())
	sk.add_mech(b)
	var big := Foe.make("revenant", 300, 20)
	var small := Foe.make("revenant", 300, 7)
	sk.add_foes([big, small])
	var s := SkirmishScreen.new()
	s.setup(sk)
	s.show_all_arrows = true
	big.target = sk.mechs[0]
	small.target = sk.mechs[0]
	s._refresh()
	var dashed := s._arrows.arrows.filter(func(x: Array) -> bool: return x.size() > 3 and bool(x[3]))
	var solid := s._arrows.arrows.filter(func(x: Array) -> bool: return not (x.size() > 3 and bool(x[3])))
	assert_eq(solid.size(), 2, "both intents, solid")
	assert_eq(dashed.size(), 1, "and the second's dashed to the machine it will strike")
	assert_eq(int(s._mech_views[1].bars[1][3]), b.hull - 7 + mini(b.shield, 7) if b.shield < 7 else b.hull, "whose gauge reads the blow")
	s.free()


## A foe's ticks preview on its gauge (Ryan, 26 October: Ablating and the other ticks are static
## numbers, "so a hypothetical death at the start of the enemy's turn could be previewed"): the HP
## its Ablating will take at its action is the gauge's pending loss, the whole bar when it kills it
## before it acts, which the machines' forecast already reads.
func test_a_foes_gauge_previews_what_its_ticks_will_take() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(1, Face.Reach.DIRECT))
	sk.add_mech(m)
	var a := Foe.make("revenant", 10, 2)
	var b := Foe.make("revenant", 3, 2)
	sk.add_foes([a, b])
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_eq(int(s._foe_view_for(a).bars[0][3]), 10, "nothing ticking: no change pending")
	var per := Effects.status_value("ablating", "tick_hp")
	Effects.stack(a, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 2)
	Effects.stack(b, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 4)
	s._refresh()
	assert_eq(int(s._foe_view_for(a).bars[0][3]), 10 - 2 * per, "its Ablating's tick pending on its gauge")
	assert_eq(int(s._foe_view_for(b).bars[0][3]), 0, "Ablating that fells it at its action: the whole bar")
	assert_eq(sk.hp_after_ticks(b), 0, "the same number the forecast reads")
	sk.end_round()
	assert_false(b.alive(), "and it burnt to death at its action")
	assert_eq(a.hp, 10 - 2 * per, "the other took what its gauge showed")
	s.free()


## A foe the round will kill wears the machines' destroyed chip and keeps its intent (Ryan, 26
## October: "Intent of a foe thats dying should absolutely NOT lose its intent ... It should get a
## destroyed chip same as the player"); an Ablate hit enough to kill it shows the fall at once, and a
## foe a Cure will heal shows the heal coming on its gauge.
func test_a_foe_the_round_kills_wears_the_destroyed_chip_and_keeps_its_intent() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(1, Face.Reach.DIRECT, [Face.Keyword.ABLATE]))
	sk.add_mech(m)
	var cleric := Foe.make("revenant", 500, 20)
	var cure := {"id": "cure", "name": "Cure", "kind": "defend", "effect": "heal", "value": 3, "weight": 1, "text": ""}
	cleric.actions = [Foe.basic_action(), cure]
	var a := Foe.make("revenant", 3, 2)
	sk.add_foes([cleric, a])
	var s := SkirmishScreen.new()
	s.setup(sk)
	cleric.action = Foe.basic_action()
	s._refresh()
	var skulls := func(v: UnitView) -> int:
		return v.statuses.filter(func(st) -> bool: return str(st[0]) == "skull").size()
	assert_eq(skulls.call(s._foe_view_for(a)), 0, "standing through the round: no skull")
	Effects.stack(a, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 5)
	s._refresh()
	var v := s._foe_view_for(a)
	assert_eq(skulls.call(v), 1, "its Ablating kills it at its action: the destroyed chip")
	assert_eq(v.intent_kind, "attack", "its intent kept")
	assert_eq(int(v.bars[0][3]), 0, "and the whole bar pulsing")
	Effects.remove(a, "ablating")
	a.hp = 1
	cleric.action = cure
	cleric.ally_pick = sk._pick_ally(cleric, [])   # its patient, drawn as the round's opening would (26 November)
	s._refresh()
	v = s._foe_view_for(a)
	assert_eq(int(v.bars[0][3]), 3, "the Cure's heal coming, shown on its gauge before it lands")
	s.free()


func test_the_formation_is_four_wide_by_default() -> void:
	assert_eq(Skirmish.new(1).columns, 4, "four columns unless asked otherwise (Ryan, 23 September)")
	var s := _screen()
	assert_eq(s._slot_views[0].size(), 4, "four front views")
	assert_eq(s._massive_views.size(), 4, "four massive views")
	s.free()


## A fight the enemy's turn decides shows its outcome once that turn has replayed (Ryan, 23
## September): the team on its last hull, END TURN, the blows replayed with the gauges after
## each, then the overlay (there is no withdrawal to end a fight otherwise, the long wall brief).
func test_the_enemy_turn_replays_before_the_outcome() -> void:
	var s := _screen(5)
	for m in s.sk.mechs:
		m.unit.hull = 1
		m.unit.shield = 0
	s._on_end_turn()
	s._question.yes()
	assert_true(s.sk.turn_events.size() > 0, "the enemy struck")
	var ev: Dictionary = s.sk.turn_events[0]
	assert_true(ev.has("shield") and ev.has("hull"), "each blow carries the mech's gauges after it, for the replay")
	assert_eq(s.sk.outcome, Skirmish.Outcome.DEFEAT, "and it wrecked the team")
	assert_true(s._outcome.visible, "the outcome shows once the replay is done (headless: at once)")
	assert_eq(s._outcome.title.text, "WRECKED", "title")
	assert_false(s._replay_shade.visible, "taps are taken again")
	s.free()


func test_the_enemy_beat_follows_the_setting_and_tops_out_at_the_old_instant() -> void:
	var s := _screen()
	Settings.display["enemy_pace"] = 1.0
	assert_eq(s._enemy_beat(), SkirmishScreen.ENEMY_BEAT, "one beat at pace 1")
	Settings.display["enemy_pace"] = Settings.DISPLAY_RANGES["enemy_pace"].y
	assert_true(absf(s._enemy_beat() - 0.12) < 0.01, "the slider's top is the old 0.12 s between blows")
	Settings.display["enemy_pace"] = Settings.DISPLAY_DEFAULTS["enemy_pace"]
	assert_true(Settings.DISPLAY_RANGES.has("enemy_pace"), "and it has a slider range")
	s.free()


func test_the_menu_survives_a_colour_change_and_quits_to_the_host() -> void:
	var s := _screen()
	s._open_menu()
	var menu: PauseMenu = s._menu
	assert_true(menu.is_open(), "the menu opens")
	var was := Settings.hud
	menu.hud_changed.emit()   # what a swatch does after the mask has shown
	assert_true(is_instance_valid(s._menu) and s._menu == menu, "the same menu after the rebuild")
	assert_true(menu.get_parent() == s, "still on the screen")
	assert_eq(s.get_child(s.get_child_count() - 1), menu, "and on top of it")
	assert_true(menu.is_open(), "still open")
	Settings.set_hud(was)
	var quits: Array = []
	s.quit_requested.connect(func() -> void: quits.append(true))
	menu._show_page("quit")
	var pressed := false
	for c in menu._rows.get_children():
		if c is HudButton and c.text == "QUIT":
			c.pressed.emit()
			pressed = true
	assert_true(pressed, "the quit page has a QUIT")
	assert_eq(quits.size(), 1, "the screen asks its host to leave")
	assert_false(menu.is_open(), "and the menu is gone")
	s.free()


## The powers' row (Ryan, 4 December: "I think reroll should go between the two powers, first of all,
## so it's fairly centered for both right and left thumbs"): a slot at each end, REROLL in the middle
## POWER_GAP from each, all three level and as tall. The intent eye ends the bottom row in both places
## for the controls (Ryan, 11 December: "Ok, I cave, we'll put it in the bottom row like you said"),
## slanted as its buttons are ("Slant the eye too. Same shape as the others") and given the 2 px each
## of the row's gaps gave up (12 December: "I think you can afford to go to 12px instead of 14 on the
## bottom. Give the extra 6px to the eye"): END TURN, REBOOT, UNDO and the eye from margin to margin,
## the row's gap between every two; on no pane of its own, and under the replay's shade as the row is.
## LOG stands in the header, left of MENU ("Log can go in the top bar"), and the controls' quick switch
## is gone ("the control layout can be in settings").
func test_the_row_holds_the_powers_either_side_of_reroll_and_the_eye_ends_the_bottom_row() -> void:
	var was: Variant = Settings.display.get("skirmish_controls", "middle")
	for controls in Settings.SKIRMISH_CONTROLS:
		Settings.display["skirmish_controls"] = controls
		var s := _power_screen([["hold", 1], ["rerolls", 2, 2]])
		var left: Rect2 = s._power_views[0].get_rect()
		var right: Rect2 = s._power_views[1].get_rect()
		var reroll: Rect2 = s._reroll_btn.get_rect()
		for r in [left, right, reroll]:
			assert_eq([r.position.y, r.size.y], [s.ROW_Y, SkirmishScreen.POWERS_H], "%s: on the row, as tall as it" % controls)
		assert_eq([left.position.x, left.size.x, right.size.x, right.end.x], [12.0, SkirmishScreen.POWER_W, SkirmishScreen.POWER_W, s.W - 12.0], "%s: a slot at each end" % controls)
		assert_eq([reroll.position.x - left.end.x, right.position.x - reroll.end.x], [SkirmishScreen.POWER_GAP, SkirmishScreen.POWER_GAP], "%s: REROLL between them" % controls)
		assert_eq(reroll.get_center().x, s.W * 0.5, "%s: in the middle" % controls)
		var eye_r: Rect2 = s._eye.get_rect()
		var undo: Rect2 = s._undo_btn.get_rect()
		var end_turn: Rect2 = s._end_btn.get_rect()
		var reboot: Rect2 = s._reboot_btn.get_rect()
		assert_eq(eye_r, Rect2(s.W - 16.0 - SkirmishScreen.EYE_W, s.BOTTOM_Y, SkirmishScreen.EYE_W, SkirmishScreen.BOTTOM_BTN.y), "%s: the eye EYE_W wide at the row's end, at its margin" % controls)
		assert_eq([eye_r.position.y, eye_r.size.y], [end_turn.position.y, end_turn.size.y], "%s: as tall as the row and level with it" % controls)
		assert_eq([end_turn.position.x, end_turn.size.x, undo.size.x], [16.0, SkirmishScreen.BOTTOM_BTN.x, SkirmishScreen.UNDO_W], "%s: END TURN at the left margin, and UNDO narrowed for the eye" % controls)
		assert_eq([reboot.position.x - end_turn.end.x, undo.position.x - reboot.end.x, eye_r.position.x - undo.end.x], [SkirmishScreen.BOTTOM_GAP, SkirmishScreen.BOTTOM_GAP, SkirmishScreen.BOTTOM_GAP], "%s: the row's gap between every two of its buttons" % controls)
		assert_eq([reboot.position.y, undo.position.y], [s.BOTTOM_Y, s.BOTTOM_Y], "%s: all on the row" % controls)
		assert_true(s._eye.slant_px > 0.0 and [s._end_btn.slant_px, s._reboot_btn.slant_px, s._undo_btn.slant_px].all(func(k: float) -> bool: return k == s._eye.slant_px), "%s: the eye slanted as the row's buttons are" % controls)
		assert_false(s._bg.glass.has(eye_r), "%s: on no pane of its own" % controls)
		assert_true(s._eye.get_index() < s._replay_shade.get_index() and s._undo_btn.get_index() < s._replay_shade.get_index(), "%s: under the replay's shade with the rest of the row, so a tap while the foes act reaches none of it" % controls)
		if controls == "middle":
			var glass: Rect2 = s._bg.glass[0]
			assert_eq(s._bg.glass.size(), 1, "%s: the console's pane alone" % controls)
			assert_true(glass.encloses(left) and glass.encloses(right) and glass.encloses(reroll), "%s: the row on the console's glass" % controls)
			assert_true(glass.end.y >= s.DIE_Y + SkirmishScreen.DIE_SIZE, "%s: one pane running on under the dice, no floor in the gap (\"keep the mask in the gap between\"; \"that faint divider line between dice and buttons can go\")" % controls)
			assert_true(glass.end.y <= s.MECH_Y and s._foes_ground().end.y <= s.ROW_Y, "%s: between the foes' ground and the machines" % controls)
			assert_true(glass.position.y >= s.FRONT_Y + s.slot_size.y + float(SkirmishScreen.FIELD_OVER_CONSOLE[1]) - 0.01, "%s: clear of the front rank (\"a minimum distance between the front rank and the commander buttons so they don't touch\")" % controls)
			assert_true(left.position.y - glass.position.y >= float(SkirmishScreen.CONSOLE_PAD_TOP[1]) - 0.01 and glass.end.y - (s.DIE_Y + SkirmishScreen.DIE_SIZE) >= float(SkirmishScreen.CONSOLE_PAD_FOOT[1]) - 0.01, "%s: the glass padded over the row and under the dice" % controls)
		else:
			assert_true(s._bg.glass.is_empty(), "%s: no pane: the console stands under the field" % controls)
		var log_r: Rect2 = s._log_btn.get_rect()
		assert_true(log_r.end.y <= s.BACK_Y and log_r.end.x <= s.W - 96.0, "%s: LOG in the header, left of MENU" % controls)
		assert_false("_switch" in s, "%s: no quick switch" % controls)
		s.free()
	Settings.display["skirmish_controls"] = was


## REROLL's word stands whole in the middle of the button, clear of its glyph at the left and its
## count at the right, a grant's longer count ("×1+1") included.
func test_reroll_keeps_its_word_clear_of_its_glyph_and_its_count() -> void:
	var s := _power_screen([["hold", 1], ["rerolls", 2, 2]])
	var b: HudButton = s._reroll_btn
	var tw := Hud.display_bold().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.font_size).x
	var glyph_end := b.size.y * 0.5 + minf(b.size.x, b.size.y) * 0.21   # Glyphs.draw at the left, min(w, h) x 0.42 across
	for count in ["×2", "×3+2"]:
		var count_x := b.size.x - 16.0 - Hud.mono().get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, b.badge_size).x
		assert_true(b.size.x * 0.5 - tw * 0.5 >= glyph_end + 4.0, "the word clear of the glyph")
		assert_true(b.size.x * 0.5 + tw * 0.5 <= count_x - 4.0, "and of the count %s" % count)
	s.free()


## The header holds the round as a tag and the fight's clock, and nothing more of the fight (Ryan, 4
## December: "A lot of that stuff is flavour, and useless. Lets just go ROUND 1 . timer and scrap the
## terrain and "assign.""): no ground's name, no phase's word, the music ticker in the room they left.
func test_the_header_holds_the_round_and_the_clock_alone() -> void:
	var s := _power_screen([["hold", 1], ["rerolls", 2, 2]])
	assert_eq(s._header.text, Templates.say("hud.round", {"n": s.sk.round}), "the round in the tag")
	assert_eq(s._clock_label.text, "00:00", "the fight's clock beside it, from nothing")
	s._clock_sec = 75
	assert_eq(s._clock_text(), "01:15", "in minutes and seconds")
	var ground := ContentDB.load_default().term_name(s.sk.ground).to_upper()
	for l in s.find_children("*", "Label", true, false) + s.find_children("*", "HudButton", true, false):
		var t := str(l.get("text"))
		if l.get_global_rect().end.y <= s.BACK_Y:
			assert_false(t.contains(ground) or t.contains("ASSIGN") or t.contains("PHASE"), "no ground and no phase in the header (%s)" % t)
	var tag: Rect2 = s._header.get_rect()
	assert_true(Hud.mono().get_string_size(Templates.say("hud.round", {"n": 88}), HORIZONTAL_ALIGNMENT_LEFT, -1, s._header.font_size).x <= tag.size.x - 2.0 * s._header.slant_px, "the tag holds a round of two figures")
	assert_true(s._clock_label.get_rect().position.x >= tag.end.x and s._clock_label.get_rect().end.x <= s._log_btn.position.x, "the clock between the tag and LOG")
	s.free()


## Every power in content fits its name to a slot at an end of the row: on one line, or two at a
## space, never past its room (PowerSlotView.name_fit).
func test_every_powers_name_fits_its_slot() -> void:
	var s := _power_screen([["hold", 1], ["rerolls", 2, 2]])
	var db := ContentDB.load_default()
	var font := Hud.display_bold()
	for p in Commander.build(Commander.ids(db), db):
		var pv := PowerSlotView.new()
		pv.size = s.power_slot_rect(0).size
		pv.show_power(p, 0, true)
		var fit := PowerSlotView.name_fit(str(p["name"]).to_upper(), font, pv.name_room())
		for line in fit[0]:
			assert_true(font.get_string_size(str(line), HORIZONTAL_ALIGNMENT_LEFT, -1, int(fit[1])).x <= pv.name_room(), "%s fits its slot" % p["name"])
		pv.free()
	s.free()


## The powers' row stands a gap over the die faces on any glass, with the controls in the middle or at
## the bottom (Ryan, 4 December: "I would maybe use some of the space to create a bit of a gap between
## the new buttons and the die faces"). In the middle the console keeps its size on a taller glass,
## and the room the glass adds between the front rank and the machines goes ROOM_OVER_CONSOLE over it
## and the rest under it ("Don't give ALL of the new space to the field on a larger screen ... Some
## can go between the die row and the machines").
func test_the_powers_row_stands_a_gap_over_the_dice_on_any_glass() -> void:
	var was: Variant = Settings.display.get("skirmish_controls", "middle")
	for mode in ["middle", "bottom"]:
		Settings.display["skirmish_controls"] = mode
		var s := _screen()
		var row: Rect2 = s._reroll_btn.get_rect()
		assert_eq(s.DIE_Y - row.end.y, SkirmishScreen.POWERS_DICE_GAP, "%s: the gap from the row's REROLL to the die faces" % mode)
		assert_eq(s.DIE_Y - s.power_slot_rect(0).end.y, SkirmishScreen.POWERS_DICE_GAP, "%s: and from the powers' slots" % mode)
		s.H = 1488.0   # the 1080 phone, a glass with room to spare (the 16:9 floor gives some of its gaps)
		s._lay_rows()
		var dice_at := s.DIE_Y
		var console := s.DIE_Y + SkirmishScreen.DIE_SIZE - s.ROW_Y
		var over := s.ROW_Y - (s.FRONT_Y + s.slot_size.y)
		var under := s.MECH_Y - (s.DIE_Y + SkirmishScreen.DIE_SIZE)
		s.H = 1488.0 * 1.25   # a taller phone's glass
		s._lay_rows()
		assert_true(s.DIE_Y > dice_at, "%s: the dice move down a taller glass" % mode)
		assert_eq(s.DIE_Y - (s.ROW_Y + SkirmishScreen.POWERS_H), SkirmishScreen.POWERS_DICE_GAP, "%s: the same gap there" % mode)
		if mode == "middle":
			assert_true(is_equal_approx(s.DIE_Y + SkirmishScreen.DIE_SIZE - s.ROW_Y, console), "the console keeps its size")
			var grew_over := s.ROW_Y - (s.FRONT_Y + s.slot_size.y) - over
			var grew_under := s.MECH_Y - (s.DIE_Y + SkirmishScreen.DIE_SIZE) - under
			assert_true(grew_over > 0.0 and grew_under > 0.0, "the room the glass adds goes over the console and under it")
			assert_true(is_equal_approx(grew_over / (grew_over + grew_under), SkirmishScreen.ROOM_OVER_CONSOLE), "the field over it taking its share, the rest between the dice and the machines")
		s.free()
	Settings.display["skirmish_controls"] = was


func test_replay_steps_order_specials_among_blows_and_name_only_the_named() -> void:
	# The plaque (decided 9 October): a special always announces, a boss's blow announces
	# once per move, a plain blow never; the steps follow the sim's order, not the lists'.
	var s := _screen(5)
	var before := s._before_enemy_turn()
	var ghoul: Foe = s.sk.field_foes()[0]
	var boss := Foe.make("colossus", 140, 30)
	boss.size = 2
	boss.action = {"id": "storm", "name": "Bone Storm", "kind": "attack", "strikes": 3}
	var blow := {"mech": 0, "absorbed": 0, "through": 10, "blocked": false, "broke_shield": false, "shield": 0, "hull": 50}
	var b1 := blow.duplicate(); b1["foe"] = boss; b1["seq"] = 1; b1["name"] = "Bone Storm"; b1["boss"] = true
	var b2 := blow.duplicate(); b2["foe"] = boss; b2["seq"] = 2; b2["name"] = "Bone Storm"; b2["boss"] = true
	var b3 := blow.duplicate(); b3["foe"] = ghoul; b3["seq"] = 4; b3["name"] = "Claw"; b3["boss"] = false
	s.sk.turn_events = [b1, b2, b3]
	s.sk.turn_specials = [{"foe": ghoul, "name": "Protect", "kind": "defend", "seq": 3}]
	var steps := s._replay_steps(before)
	assert_eq(steps.size(), 4, "three blows and a special")
	var seqs: Array = []
	for st in steps:
		seqs.append(int(st["seq"]))
	assert_eq(seqs, [1, 2, 3, 4], "in the sim's order")
	assert_eq(str(steps[0]["announce"]), "Bone Storm", "the boss's move is announced before its first strike")
	assert_eq(str(steps[1]["announce"]), "", "and not again for its second")
	assert_eq(str(steps[2]["announce"]), "Protect", "the special is announced")
	assert_true((steps[2]["blow"] as Array).is_empty(), "and lands no blow")
	assert_eq(str(steps[3]["announce"]), "", "a plain blow shows no plaque")
	assert_eq((steps[3]["blow"] as Array).size(), 10, "and lands as before, with the striker's family and the struck machine's maker for the sound")
	s.free()


## A foe whose action a stun took has its own beat in the replay (Ryan, 9 December: "There needs to
## be a suppressed animation or something to indicate it's skipping its action"): at its place in the
## order, naming nothing, and played on its view as a stall, the stun's name rising off it.
func test_a_lost_action_is_a_beat_of_the_replay_and_stalls_its_foe() -> void:
	var s := _screen(5)
	var before := s._before_enemy_turn()
	var foes := s.sk.field_foes()
	var held: Foe = foes[0]
	var striker: Foe = foes[1] if foes.size() > 1 else foes[0]
	var blow := {"mech": 0, "absorbed": 0, "through": 10, "blocked": false, "broke_shield": false, "shield": 0, "hull": 50, "foe": striker, "seq": 2, "name": "Claw", "boss": false}
	s.sk.turn_events = [blow]
	s.sk.turn_skips = [{"foe": held, "seq": 1}]
	var steps := s._replay_steps(before)
	assert_eq(steps.size(), 2, "a blow and a lost action")
	assert_true(bool(steps[0].get("skip", false)), "the lost action first, in the sim's order")
	assert_eq(steps[0]["foe"], held, "the stunned foe's")
	assert_eq(str(steps[0]["announce"]), "", "naming nothing")
	assert_true((steps[0]["blow"] as Array).is_empty(), "and landing nothing")
	var v := s._foe_view_for(held)
	s._land_skip(v)
	assert_true(v._stall >= 0.0, "its view plays the stall")
	assert_eq(v._stall_word, str(Effects.status_name("suppressed")).to_upper(), "the stun's own name rising off it")
	assert_eq(v._stall_glyph, SkirmishScreen.status_glyph("suppressed"), "its Suppressed chip flaring")
	s.free()


## A Sprite's own turn's end is a beat of the replay after its move (Ryan, 20 December: "end of turn
## effects ... should happen in order, breaking it down"): at its place in the sim's order, naming
## nothing, and landed on its view as a tick: the status's chip flares and counts off the stack that
## went, and its gauge steps to what the tick left.
func test_a_sprites_own_ticks_are_beats_after_its_move() -> void:
	var s := _screen(5)
	var before := s._before_enemy_turn()
	var foes := s.sk.field_foes()
	var a: Foe = foes[0]
	var b: Foe = foes[1] if foes.size() > 1 else foes[0]
	var blow := {"mech": 0, "absorbed": 0, "through": 10, "blocked": false, "broke_shield": false, "shield": 0, "hull": 50, "name": "Claw", "boss": false}
	var first := blow.duplicate(); first["foe"] = a; first["seq"] = 0
	var second := blow.duplicate(); second["foe"] = b; second["seq"] = 2
	s.sk.turn_events = [first, second]
	var tick := {"foe": a, "seq": 1, "status": "ablating", "n": 2, "hp": a.hp - 2, "left": 2}
	s.sk.turn_ticks = [tick]
	var steps := s._replay_steps(before)
	assert_eq(steps.size(), 3, "two blows and a tick")
	assert_eq(steps[1].get("tick"), tick, "the tick after its foe's move, before the next foe's, in the sim's order")
	assert_eq([str(steps[1]["announce"]), (steps[1]["blow"] as Array).size()], ["", 0], "naming nothing and landing no blow")
	var v := s._foe_view_for(a)
	var glyph := SkirmishScreen._foe_glyph("ablating")
	v.statuses = v.statuses + [[glyph, "3", SkirmishScreen._foe_chip_colour("ablating"), "status", "debuff"]]
	s._land_tick(tick, v)
	assert_eq([v._spend_glyph, v._spend_text], [glyph, "-1"], "its Ablating chip flares, a stack going off it")
	var row: Array = v.statuses.filter(func(c) -> bool: return str(c[0]) == glyph)[0]
	assert_eq(str(row[1]), "2", "and counts what is left")
	assert_eq(int(v.bars[0][0]), a.hp - 2, "its gauge steps to what the tick left")
	s.free()


## The player's turn's end lands a step at a time on its machine (Ryan, 20 December: "getting ablate
## and knell and overheat should happen in order, breaking it down"): each step's chip flares and
## counts off the stack that went, and every gauge it moved steps to what it left.
func test_the_turns_end_lands_a_step_at_a_time_on_its_machine() -> void:
	var s := _screen(5)
	var before := s._before_enemy_turn()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	assert_eq(before["gauges"][0], [ms.unit.shield, ms.unit.hull, ms.heat], "the gauges to wind back to, the heat with them")
	var v := s._mech_views[0]
	var glyph := SkirmishScreen.status_glyph("ablating_mech")
	v.statuses = v.statuses + [[glyph, "3", SkirmishScreen._chip_colour("ablating_mech"), "status", "debuff"]]
	var was := [10, 50, 4]
	var st := {"mech": 0, "kind": "ablate", "status": "ablating_mech", "n": 3, "shield": 7, "hull": 50, "heat": 4, "broke": false, "left": 2}
	s._land_end_step(st, was)
	assert_eq([int(v.bars[0][0]), int(v.bars[1][0]), int(v.bars[2][0])], [7, 50, 4], "its gauges step to what the step left")
	assert_eq([v._spend_glyph, v._spend_text], [glyph, "-1"], "its Ablating chip flares, a stack going off it")
	var row: Array = v.statuses.filter(func(c) -> bool: return str(c[0]) == glyph)[0]
	assert_eq(str(row[1]), "2", "and counts what is left")
	var burn := {"mech": 0, "kind": "burn", "status": "overheated", "n": 2, "shield": 7, "hull": 48, "heat": 4, "broke": false, "left": 0}
	s._land_end_step(burn, [7, 50, 4])
	assert_eq([v._spend_glyph, v._spend_text, int(v.bars[1][0])], ["heat", "", 48], "the burn flares the Overheated chip, counting nothing off it, and takes its hull")
	var last := {"mech": 0, "kind": "ablate", "status": "ablating_mech", "n": 2, "shield": 5, "hull": 48, "heat": 4, "broke": false, "left": 0}
	s._land_end_step(last, [7, 48, 4])
	assert_false(v.statuses.any(func(c) -> bool: return str(c[0]) == glyph), "a last stack gone takes its chip")
	s.free()


## The replay lights no machine while its turn's end lands (Ryan, 21 December: "You don't need those
## highlight boxes. It's distracting"): its chips and numbers say what acts. The foe acting after it
## is lit as ever (2 November).
func live_test_the_turns_end_lights_no_machine_and_the_foes_still_light() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(5)
	var chassis := ""
	for id in db.chassis.keys():
		if db.chassis_runnable(str(id)):
			chassis = str(id)
			break
	sk.add_mech(db.make_mech(chassis))
	sk.add_foes([Foe.make("dummy", 900, 0)])
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s: SkirmishScreen = load("res://game/skirmish/skirmish_screen.tscn").instantiate()
	s.setup(sk)
	vp.add_child(s)
	var before := s._before_enemy_turn()
	var g: Array = before["gauges"][0]
	var cooled := maxi(0, int(g[2]) - 1)
	sk.turn_end = [
		{"mech": 0, "kind": "ablate", "status": "ablating_mech", "n": 1, "shield": maxi(0, int(g[0]) - 1), "hull": int(g[1]), "heat": int(g[2]), "broke": false, "left": 0},
		{"mech": 0, "kind": "cool", "status": "coolant", "n": 1, "shield": maxi(0, int(g[0]) - 1), "hull": int(g[1]), "heat": cooled, "broke": false, "left": 0},
	]
	var foe: Foe = sk.field_foes()[0]
	sk.turn_events = [{"mech": 0, "absorbed": 0, "through": 1, "blocked": false, "broke_shield": false, "shield": 0, "hull": int(g[1]) - 1, "foe": foe, "seq": 1, "name": "Claw", "boss": false}]
	s._play_enemy_turn(before, func() -> void: pass)
	var v := s._mech_views[0]
	var machine_lit := false
	var landed := false
	var foe_lit := false
	for k in range(200):
		for tw in (Engine.get_main_loop() as SceneTree).get_processed_tweens():
			if tw.is_valid():
				tw.custom_step(0.05)
		machine_lit = machine_lit or s._mech_views.any(func(m: UnitView) -> bool: return m.acting)
		landed = landed or (int(v.bars[2][0]) == cooled and int(v.bars[0][0]) == maxi(0, int(g[0]) - 1))
		if s._lit != null and s._lit == s._foe_view_for(foe):
			foe_lit = true
			break
	assert_true(landed, "the turn's end landed on its machine")
	assert_false(machine_lit, "and lit no machine")
	assert_true(foe_lit, "the foe acting after it is lit")
	vp.free()


## A spend's own steps on its machine a beat each (Ryan, 20 December: "Petrel uses a corrupted face,
## gains shield from heat, those should happen in order"): the cause flaring (Corrupted's chip for its
## bite, the Overheated chip as heat first passes the maximum, a passive's name rising where it has no
## chip), its gauges stepping and held there, and nothing lighting the machine (Ryan, 21 December:
## "You don't need those highlight boxes").
func test_a_spends_own_steps_land_a_beat_each_on_its_machine() -> void:
	var s := _screen(5)
	var v := s._mech_views[0]
	var top: int = s.sk.mechs[0].heat_max
	s._land_spend_step(0, {"mech": 0, "kind": "bite", "cause": "corrupted", "n": 3, "before": [10, 50, 2], "after": [7, 50, 2], "broke": false})
	assert_eq([int(v.bars[0][0]), int(v.bars[1][0]), int(v.bars[2][0])], [7, 50, 2], "its gauges step to what the bite left")
	assert_eq(s._shown_gauges[0], [7, 50, 2], "and hold there")
	assert_eq([v._spend_glyph, v._spend_text], [SkirmishScreen.status_glyph("corrupted"), ""], "Corrupted's chip flares, counting nothing off it")
	s._land_spend_step(0, {"mech": 0, "kind": "heat", "cause": "", "n": 4, "before": [7, 50, top - 1], "after": [0, 50, top + 3], "broke": true})
	assert_eq([v._spend_glyph, int(v.bars[0][0]), int(v.bars[2][0])], ["heat", 0, top + 3], "heat past the maximum flares the Overheated chip, the shield gone")
	s._land_spend_step(0, {"mech": 0, "kind": "heat_gain", "cause": "Riot", "n": 3, "before": [4, 50, 6], "after": [7, 50, 6], "broke": false})
	assert_eq([v._word_text, int(v.bars[0][0])], ["Riot", 7], "a passive with no chip names itself rising off the machine, the shield standing up")
	assert_true(not v.acting and s._lit == null, "nothing lights the machine")
	s.free()


## Its steps are its own, heat on heat one climb (the Incinerator's with its first hit and the spend's
## own), and land on the blows' clock (_spend_schedule): its price a beat a step from the die let go,
## its turn to fire once the price is paid, its heat and what the heat brings a beat a step after its
## last hit, after any last act.
func test_a_spends_steps_are_its_own_and_land_price_first_and_heat_after_its_hits() -> void:
	var s := _screen(5)
	var toll := {"mech": 0, "kind": "toll", "cause": "", "n": 2, "before": [9, 50, 0], "after": [7, 50, 0], "broke": false}
	var first := {"mech": 0, "kind": "heat", "cause": "", "n": 2, "before": [7, 50, 0], "after": [7, 50, 2], "broke": false}
	var rest := {"mech": 0, "kind": "heat", "cause": "", "n": 3, "before": [7, 50, 2], "after": [0, 50, 5], "broke": true}
	var gain := {"mech": 0, "kind": "heat_gain", "cause": "Riot", "n": 1, "before": [0, 50, 5], "after": [1, 50, 5], "broke": false}
	s.sk.spend_steps = [toll, {"mech": 1, "kind": "heat", "cause": "", "n": 1, "before": [5, 40, 0], "after": [5, 40, 1], "broke": false}, first, rest, gain]
	var own := s._own_steps(0)
	assert_eq(own.map(func(st: Dictionary) -> String: return str(st["kind"])), ["toll", "heat", "heat_gain"], "its own, heat on heat one step")
	assert_eq([int(own[1]["n"]), own[1]["before"], own[1]["after"], bool(own[1]["broke"])], [5, [7, 50, 0], [0, 50, 5], true], "the climb whole, from its first to its last")
	assert_eq(int(first["n"]), 2, "the record itself untouched")
	var beat := SkirmishScreen.SPEND_BEAT
	var sch := s._spend_schedule(0, [toll], [own[1], gain], [7, 50, 0], 2.0, false)
	var at: Array = sch.map(func(e: Array) -> float: return float(e[0]))
	var what: Array = sch.map(func(e: Array) -> String: return (e[1] as Callable).get_method())
	assert_eq(what, ["_land_spend_step", "_spend_fires", "_land_spend_step", "_land_spend_step"], "its price, its fire, its heat, the shield")
	var want := [SkirmishScreen.PRICE_AT, beat, 2.0 + beat, 2.0 + 2.0 * beat]
	for k in range(want.size()):
		assert_true(is_equal_approx(float(at[k]), float(want[k])), "%s at %.2f s (%.2f)" % [what[k], float(want[k]), float(at[k])])
	var acted := s._spend_schedule(0, [], [own[1]], [7, 50, 0], 2.0, true)
	assert_eq(acted.size(), 1, "no price, no turn of its own to fire: its heat alone")
	assert_true(is_equal_approx(float(acted[0][0]), 2.0 + SkirmishScreen.LAST_ACT_AFTER + beat), "its heat after a last act lands")
	s.free()


## A last act that struck the spend's own machine lets its gauges go to what the act left, its spend's
## heat still to land (_after_acts); a machine with nothing to come to what the fight has.
func test_a_last_act_on_the_spender_leaves_its_heat_to_land_after() -> void:
	var s := _screen(5)
	var foe: Foe = s.sk.field_foes()[0]
	s._shown_gauges[0] = [5, 50, 2]
	s._shown_gauges[1] = [4, 30]
	s._after_acts[0] = [3, 40, 2]
	s._land_last_act({"foe": foe, "name": "Throes", "mechs": [0, 1], "gauges": [[5, 50], [4, 30]]})
	assert_eq(s._shown_gauges.get(0), [3, 40, 2], "its killer as the act left it, its heat to come")
	assert_false(s._shown_gauges.has(1), "the other let go to what the fight has")
	s._release_blows()
	assert_true(s._after_acts.is_empty() and s._shown_gauges.is_empty(), "the spend's end lets both go")
	s.free()


func test_the_plaque_shows_a_name_in_its_pixel_face() -> void:
	var p := Plaque.new()
	p.px = 4.0
	p.announce("1000 Needles", 1.0)
	assert_true(p.is_showing(), "showing")
	assert_eq(p.text, "1000 NEEDLES", "upper case, the face has no lower")
	assert_eq(p.size, p.size_for("1000 NEEDLES"), "sized to its name")
	assert_true(p.size.x > p.size_for("FIRE").x, "a longer name, a wider window")
	assert_eq(Plaque.glyph_rows("A").size(), 7, "seven rows a glyph")
	assert_eq(Plaque.glyph_rows("~"), Plaque.glyph_rows(" "), "a character the face lacks is a space")
	var s := _screen(5)
	assert_true(s._plaque != null, "the screen carries one")
	s._announce("Protect")
	assert_true(s._plaque.is_showing(), "and announces on it")
	assert_true(s._plaque.position.x > 0.0 and s._plaque.position.x + s._plaque.size.x < SkirmishScreen.W, "centred over the foes")
	s.free()
	p.free()


## The predator sense (the funnel-web, 18 October): while an ambusher's die is read or dragged
## the foes' ground dims and the foes its entry can reach that show no intent on it are marked;
## and a webbed or acid-eaten foe wears its chip, the web's pointing at the neighbour it catches.
func test_the_predator_sense_marks_the_foes_looking_away_while_the_die_is_read_or_dragged() -> void:
	var ambush := {"id": "ambush_t", "name": "Ambush", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "lay_status", "value": "vitriol", "stacks": 1, "when": "target_no_intent", "damaging": true}]}
	var s := _screen(7)
	var i := 0
	var ms: Skirmish.MechState = s.sk.mechs[i]
	for k in range(ms.die.faces.size()):
		if ms.die.faces[k].is_weapon():
			ms.face_index = k
			break
	assert_true(ms.face().is_weapon(), "the first machine shows a weapon")
	ms.unit.grant_passive(ambush)
	for foe in s.sk.field_foes():
		foe.target = s.sk.mechs[1]
	s._refresh()
	assert_false(s._prey.on, "off until the die is read or dragged")
	var reach := s.sk.targets_for(i)
	assert_true(reach.size() >= 2, "foes in reach to mark")
	s._on_die_tapped(i)
	assert_true(s._prey.on, "on while the die's readout is open")
	assert_eq(s._prey.marks.size(), reach.size(), "every foe in reach looks at another machine: every one marked")
	s._on_die_tapped(i)
	assert_false(s._prey.on, "off when it closes")
	var t: Foe = reach[0]
	t.target = ms
	s._on_drag_started(i)
	assert_true(s._prey.on, "on while the die is dragged")
	assert_eq(s._prey.marks.size(), reach.size() - 1, "the foe that turned on it loses its eyes")
	assert_false(s.prey_for(i).has(t), "the read is the foe's intent on the machine")
	s._on_drag_ended(Vector2(-100, -100))
	assert_false(s._prey.on, "off when the drag ends")
	assert_true(s.prey_for(1).is_empty(), "a machine without the read marks nothing")
	# The read asks for a weapon's hit, so a debuff showing marks nothing (26 October: a debuff
	# is equipment, and "hitting a foe with a weapon" passes it by).
	var kept := ms.die
	ms.die = Die.single(Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["lure"]}))
	ms.face_index = 0
	assert_true(ms.face().is_debuff(), "the machine shows a debuff")
	assert_true(s.prey_for(i).is_empty(), "a debuff marks no prey for a rule that asks for a weapon's hit")
	assert_false(s.prey_for(i, true).is_empty(), "the debug switch marks for anything aimed at a foe")
	ms.die = kept
	var foe: Foe = s.sk.front[0]
	Effects.stack(foe, Effects.STATUS["webbed"], Effects.SKIRMISH, "mech", 1, Effects.DECAY_NONE)
	Effects.stack(foe, Effects.STATUS["vitriol"], Effects.SKIRMISH, "mech", 2)
	Effects.stack(foe, Effects.STATUS["brittled"], Effects.SKIRMISH, "mech", 3, Effects.DECAY_HALF)
	Effects.stack(foe, Effects.STATUS["cryoed"], Effects.SKIRMISH, "mech", 2, Effects.DECAY_NONE)
	s._refresh()
	var glyphs: Array = []
	for r in s._foe_rows(foe):
		glyphs.append(r[0])
		if r[0] == "web":
			assert_eq(r[1], ">", "the web's chip points at the neighbour it catches, to its right")
		if r[0] == "brittle":
			assert_eq(r[1], "3", "Brittle's chip counts its stacks, the extra every blow deals")
		if r[0] == "cryo":
			assert_eq(r[1], "2", "Cryo's chip counts its stacks (21 October: it had none)")
	assert_true(glyphs.has("web") and glyphs.has("vitriol"), "a webbed, acid-eaten foe wears both chips: %s" % str(glyphs))
	assert_true(glyphs.has("brittle") and glyphs.has("cryo"), "and Brittle and Cryo wear theirs: %s" % str(glyphs))
	# A foe that takes wears its Ability while it holds a piece, its number the piece's (Ryan, 16
	# November: "make it his ability, a number that fluctuates depending on what he's currently
	# holding"; 9 December: "Appropriated only needs to show when something is appropriated").
	assert_false(glyphs.has("taken"), "a foe that takes nothing wears none")
	foe.actions.append({"id": "take", "name": "Take", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": [], "text": "", "also": [{"effect": "appropriate"}]})
	var held: Array = s._foe_rows(foe).filter(func(r) -> bool: return r[0] == "taken")
	assert_eq(held.size(), 0, "a foe that takes but holds nothing yet wears none")
	Effects.stack(foe, Effects.STATUS["appropriated"], Effects.SKIRMISH, "test", 6, Effects.DECAY_NONE)
	held = s._foe_rows(foe).filter(func(r) -> bool: return r[0] == "taken")
	assert_eq(held.size(), 1, "holding a piece, one chip")
	assert_eq([str(held[0][1]), str(held[0][4])], ["6", "ability"], "an Ability, its number the piece's")
	assert_eq(str(held[0][2]), "%s 6" % str(Effects.status_name("appropriated")), "and the readout says it")
	s.free()


## The lure preview (the lure-all's forecast, 22 October): while a die whose entry Lures every foe
## is read or dragged, the foes it would turn draw dashed arrows to its machine, its gauges read
## the lured blows and the heat its passive banks from them, and the machine they left reads none;
## closed, all goes back.
func test_a_lure_in_hand_previews_its_turn_with_dashed_arrows_and_the_gauges() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var a := db.make_mech("badger")
	a.die = Die.single(Face.from_dict({"kind": "attack", "reach": "every_foe", "power": 0, "keywords": ["lure"], "braces": 2}))
	a.grant_passive({"id": "heat_a_blow", "name": "Heat a Blow", "description": "", "effects": [{"trigger": "on_struck", "effect": "gain_heat", "value": 10}]})
	sk.add_mech(a)
	sk.add_mech(db.make_mech("clydesdale"))
	sk.add_foes([Foe.make("revenant", 300, 10), Foe.make("revenant", 300, 10)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	for f in sk.field_foes():
		f.target = sk.mechs[1]
	s._refresh()
	var heat_before := int(s._mech_views[0].bars[2][3])
	assert_eq(heat_before, sk.mechs[0].heat, "the heat as it stands")
	s._on_die_tapped(0)
	var dashed := s._arrows.arrows.filter(func(x: Array) -> bool: return x.size() > 3 and bool(x[3]))
	assert_eq(dashed.size(), 2, "both foes' arrows dashed to the lure, unasked")
	assert_eq(int(s._mech_views[0].bars[2][3]), sk.mechs[0].heat + 20, "its heat gauge banks its passive's ten a lured blow")
	assert_eq(int(s._mech_views[1].bars[1][3]), sk.mechs[1].unit.hull, "the machine they left keeps its hull")
	s._on_die_tapped(0)
	assert_eq(int(s._mech_views[0].bars[2][3]), heat_before, "its readout closed, the gauge goes back")
	assert_true(s._arrows.arrows.filter(func(x: Array) -> bool: return x.size() > 3 and bool(x[3])).is_empty(), "and the dashed arrows with it")
	for f in sk.field_foes():
		assert_eq(f.target, sk.mechs[1], "nothing turned for real")
	s._on_drag_started(0)
	assert_eq(s._arrows.arrows.filter(func(x: Array) -> bool: return x.size() > 3 and bool(x[3])).size(), 2, "dragged anywhere, the same preview")
	s._on_drag_ended(Vector2(-100, -100))
	sk.front[0].target = sk.mechs[0]
	s._on_die_tapped(0)
	assert_eq(s._arrows.arrows.filter(func(x: Array) -> bool: return x.size() > 3 and bool(x[3])).size(), 1, "the one it would turn dashed")
	assert_eq(s._arrows.arrows.filter(func(x: Array) -> bool: return x.size() <= 3 or not bool(x[3])).size(), 1, "and the one on it already solid, every blow it would take shown")
	s._on_die_tapped(0)
	s.free()


## The Barrier and the Ward wear chips of their own, one colour, a buff's (4 December: the chips in
## their roles' colours), parted by what sits inside the shield (21 October), and a dark entry shows
## its rounds left on the die and in the hold.
func test_the_barrier_and_the_ward_wear_chips_and_a_dark_entry_counts_its_rounds() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	Effects.grant_buff(ms.unit, "barrier", 1, "test", s.sk.round)
	Effects.grant_buff(ms.unit, "ward", 1, "test", s.sk.round)
	s._refresh()
	var rows := {}
	for r in s._mech_rows(0):
		rows[r[0]] = r
	assert_true(rows.has("barrier") and rows.has("ward"), "both chips: %s" % str(rows.keys()))
	assert_eq(rows["barrier"][3], Palette.ROLE_BUFF, "the Barrier in a buff's colour")
	assert_eq(rows["ward"][3], Palette.ROLE_BUFF, "and the Ward, parted from it by its glyph")
	Effects.disable_entry(ms.unit, ms.face_index, "cooldown", s.sk.round + 1)
	s._refresh()
	assert_eq(s._dice[0].dark, 2, "the die shows the entry dark with two rounds left")
	var dark_state: Array = s._entry_states(ms, ms.face_index)[0]
	assert_eq(str(dark_state[0]), "On Cooldown (2 turns left)", "and so does the hold, in Ryan's words")
	assert_eq(str((dark_state[1] as Dictionary).get("glyph", "")), "cooldown", "by the clock the die shows along its foot")
	Effects.disable_entry(ms.unit, ms.face_index, "foe:x", s.sk.round)
	s._refresh()
	assert_true(str(s._entry_states(ms, ms.face_index)[0][0]).begins_with("Jammed"), "a foe's jam says so, cleansable")
	s.free()


## A stepping die (the Cassowary's, 21 October) shows its next chamber on the die and in the
## hold, and the store its double spends (its Spun Up, 18 December) is a bar of six cells under the
## heat, glowing and pulsing whole while full, never a chip.
func test_a_stepping_die_shows_its_next_chamber_and_its_charge_bar() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.grant_passive({"id": "test_step", "name": "Step", "description": "", "effects": [
		{"trigger": "static", "effect": "step_die", "value": 1}]})
	var charged: Skirmish.MechState = s.sk.mechs[1]
	charged.unit.grant_passive({"id": "test_charge", "name": "Charge", "description": "", "effects": [
		{"trigger": "static", "effect": "commit_double", "value": "spun_up", "cap": 6, "times": 2}]})
	Effects.stack(charged.unit, Effects.STATUS["spun_up"], Effects.SKIRMISH, "charge", 5, Effects.DECAY_NONE)
	s._refresh()
	var n := ms.die.faces.size()
	assert_true(s._dice[0].next_face != null, "the die carries its next chamber")
	assert_eq(s._dice[0].next_face.kind, ms.die.faces[(ms.face_index + 1) % n].kind, "the one it steps to")
	var bar: Array = s._mech_views[1].store
	assert_eq([int(bar[0]), int(bar[1]), bool(bar[4])], [5, 6, true], "five of six cells lit, on a bar that glows when full")
	assert_eq(str(bar[3]), "chambers", "its mark the revolver's chambers")
	assert_false(s._mech_views[1]._store_glows(), "five is not full: no glow")
	Effects.stack(charged.unit, Effects.STATUS["spun_up"], Effects.SKIRMISH, "charge", 1, Effects.DECAY_NONE)
	s._refresh()
	assert_eq(int(s._mech_views[1].store[0]), 6, "six lit")
	assert_true(s._mech_views[1]._store_glows(), "and the whole bar glows: the next weapon doubles")
	assert_true(s._mech_views[1]._has_pending(), "and pulses, the view drawing on")
	for r in s._mech_rows(1):
		assert_false(str(r[2]).begins_with("Spun Up"), "the store is its bar, never a chip")
	assert_true(s._dice[1].next_face == null, "a die that rolls shows none")
	assert_true(s._mech_views[2].store.is_empty(), "nor a store the machine has none of")
	# A tap shows the entry alone, no cylinder (Ryan, 24 November: "single tap on the cassowary die
	# doesn't need to show the whole circle"); the double-tap's whole die keeps it.
	s._on_die_tapped(0)
	assert_true(s._details.visible, "the stepping die's readout opens")
	assert_eq(s._details.find_children("*", "CylinderView", true, false).size(), 0, "and shows no cylinder")
	s._on_die_tapped(0)
	# The codex prints the order: its cylinder, no chamber lit and every gap's arrow, between fights.
	var entry := ContentDB.load_default().codex_for_unit(ms.unit)
	assert_true(bool(entry["steps"]), "the codex knows the die steps")
	assert_false(bool(ContentDB.load_default().codex_for_unit(s.sk.mechs[1].unit)["steps"]), "and that a die that rolls does not")
	var box := CodexBox.new()
	box.open(entry)
	assert_true(box._ring.visible and box._ring.faces.size() == n and box._ring.next == -1, "its cylinder, every gap's arrow")
	box.free()
	s.free()


## The aim's tether runs from under the die (Ryan, 5 December: "move the crosshair line to under the
## die instead of over"): no dash falls on the die's face, the first leaves from its edge, laid as if
## from its middle, and the last stops short of the crosshair's ring; a crosshair inside its own ring
## of the die draws none.
func test_the_aim_tether_runs_from_under_the_die() -> void:
	var aim := AimLayer.new()
	var face := Rect2(Vector2(100, 600), Vector2(120, 120))
	for to in [Vector2(160, 100), Vector2(500, 200), Vector2(-200, 640), Vector2(160, 1100)]:
		aim.aim(face, to, false, Color.WHITE)
		var leaves: float = AimLayer._leaves(face, face.get_center(), (to - face.get_center()).normalized())
		var from_edge := false
		for t in [0.0, 0.37, 0.71, 1.1]:
			var dashes := aim.tether_dashes(t)
			assert_false(dashes.is_empty(), "a tether toward %s" % str(to))
			for k in range(dashes.size()):
				var p: Vector2 = dashes[k]
				assert_false(face.grow(-0.5).has_point(p), "no dash on the die's face: %s" % str(p))
				assert_true(p.distance_to(to) >= AimLayer.RADIUS + 1.0, "none inside the crosshair's ring")
			var first := face.get_center().distance_to(dashes[0])
			assert_true(first >= leaves - 0.01, "the first dash from the face's edge on")
			from_edge = from_edge or absf(first - leaves) < 0.01
		assert_true(from_edge, "and one leaving from the edge itself, as from under the die")
	aim.aim(face, face.get_center() + Vector2(0, -40), false, Color.WHITE)
	assert_true(aim.tether_dashes(0.0).is_empty(), "a crosshair on the die draws no tether")
	aim.free()


## A Swap's two targets on the screen (Ryan, 21 October): drop the die on the first target and
## it waits there, the second targets lit; a tap on one spends it; a tap on the die reads it;
## a tap on nothing sets it back, once no readout is open (30 October); dragging the die again
## picks it back up; a reroll or the turn's end sets it back in the tray first.
func test_a_swap_waits_on_its_first_target_for_a_tap_on_the_second() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.die.faces[ms.face_index] = Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "swaps": true})
	var first: Foe = s.sk.targets_for(0)[0]
	s._begin_second(0, first)
	assert_eq(s._pending["primary"], first, "the die waits on its first target")
	assert_true(s._aim.active and s._aim.pinned, "the crosshair pinned there")
	assert_true(s._dice[0].can_drag, "and the die can be picked back up")
	assert_true(s._forecast_for(0).has("coming"), "the gauges still read the round preview while it waits, the die uncounted (the audit's Bug 16: the bot's estimate stood in here)")
	assert_eq(s._dice[0].modulate.a, 1.0, "the die stays in its tray, tethered to the crosshair")
	var second = null
	for x in s.sk.swap_targets(first):
		if x is Foe:
			second = x
			break
	assert_true(second != null, "a second foe to swap with")
	var lit := false
	for v in s._view_foe.keys():
		if s._view_foe[v] == second:
			lit = v.highlight
	assert_true(lit, "the second targets light")
	var a := Vector2i(first.rank, first.column)
	var b := Vector2i(second.rank, second.column)
	s._on_slot_tapped(b.x, b.y)
	assert_true(s._pending.is_empty(), "a tap on the second spends it")
	assert_eq(Vector2i(first.rank, first.column), b, "and they trade places")
	assert_false(s._aim.active, "the crosshair let go")
	s.free()
	var t := _screen()
	var tm: Skirmish.MechState = t.sk.mechs[0]
	tm.die.faces[tm.face_index] = Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "swaps": true})
	t._begin_second(0, t.sk.targets_for(0)[0])
	t._on_die_tapped(0)
	assert_eq(t._pop, {"die": 0}, "a tap on the waiting die reads it")
	assert_true(t._details.visible and t._details_entry.visible, "its readout shown")
	assert_false(t._pending.is_empty(), "and the Swap still waits")
	t._on_die_tapped(0)
	assert_true(t._pop.is_empty(), "a tap again closes it")
	t._dice[0].double_tapped.emit()
	assert_eq(t._pop, {"die": 0}, "a double-tap opens it too: a die being spent has nothing to lock")
	assert_false(t.locked[0], "and locks nothing")
	var nothing := InputEventMouseButton.new()
	nothing.button_index = MOUSE_BUTTON_LEFT
	nothing.pressed = true
	t._gui_input(nothing)
	assert_true(t._pop.is_empty() and not t._pending.is_empty(), "a tap on nothing closes the readout first, the Swap still waiting")
	t._gui_input(nothing)
	assert_true(t._pending.is_empty(), "a second sets the Swap back")
	assert_false(t._aim.active, "the crosshair gone from its first target")
	assert_false(tm.assigned, "home in the tray, unspent")
	assert_eq(t._dice[0].modulate.a, 1.0, "and shown there")
	t._begin_second(0, t.sk.targets_for(0)[0])
	t._dice[0].drag_started.emit()
	assert_true(t._pending.is_empty() and t._drag_from == 0, "dragging it again picks it back up")
	assert_true(t._pop.is_empty() and not t._details.visible, "and the die in hand closes its readout")
	t._on_drag_ended(Vector2(-100, -100))
	assert_false(tm.assigned, "set back in the tray, unspent")
	t._begin_second(0, t.sk.targets_for(0)[0])
	t._on_reroll()
	assert_true(t._pending.is_empty(), "a reroll sets it back first")
	t.free()


## The Lammergeier's Mines on the screen (9 November: "the chip shows the damage instead of the
## stacks, with the tooltip showing the riders"), on a synthetic passive: a spend at a foe leaves its
## Mine, and the foe wears the sea mine's chip with the damage, its readout naming the riders; no
## empty slot lights for a dragged weapon.
func test_a_mined_foe_wears_its_mine_chip_with_the_damage_and_the_riders_in_its_readout() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.grant_passive({"id": "bay", "name": "Bay", "description": "", "effects": [{"trigger": "static", "effect": "mine_on_spend", "value": 2}]})
	ms.die.faces[ms.face_index] = Face.attack(1, Face.Reach.INDIRECT, [Face.Keyword.ABLATE])
	ms.die.faces[ms.face_index].ablate = 2
	s._drag_from = 0
	s._refresh()
	for rank in range(2):
		for col in range(s.sk.columns):
			if s.sk.foe_at(rank, col) == null:
				assert_false(s._slot_views[rank][col].highlight, "no empty slot lights for a weapon")
	s._drag_from = -1
	var foe: Foe = s.sk.targets_for(0)[0]
	assert_true(s._use_die(0, foe), "spent at a foe")
	s._refresh()
	var v: UnitView = s._foe_view_for(foe)
	var chip: Array = []
	for row in v.statuses:
		if str(row[0]) == "mine":
			chip = row
	assert_false(chip.is_empty(), "the foe wears the Mine's chip")
	assert_eq(str(chip[1]), "2", "with its damage")
	var said := ""
	for row in s._foe_rows(foe):
		if str(row[0]) == "mine":
			said = str(row[2])
	assert_true(said.contains("Mine 2: Ablate 2"), "its readout names the riders: %s" % said)
	s.free()


## The Swallowtail's muster on the screen (21 October; never primed since 22 October), synthetic:
## the gauge under the heat with a notch a charge; with a charge up the die shows the charged
## form under its double frame, unasked, and a drop spends it and the muster; with none, the
## plain form.
func test_a_mustering_machines_die_shows_its_charged_form_when_a_charge_is_up() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.grant_passive({"id": "deck", "name": "Deck", "description": "", "effects": [{"trigger": "static", "effect": "muster", "value": 3, "cap": 2, "kill": 2}]})
	var flare := Face.attack(0, Face.Reach.INDIRECT, [Face.Keyword.EXPOSE])
	flare.charged = {"muster": 1, "keywords": ["suppress"]}
	ms.die.faces[ms.face_index] = flare
	Effects.remove(ms.unit, "muster")
	s._refresh()
	var bars: Array = s._mech_views[0].bars
	assert_eq(bars.size(), 4, "the Muster's gauge under the heat")
	assert_eq(int(bars[3][4]), 3, "a notch a charge")
	assert_false(s._dice[0].glow, "no charge: the plain form, no glow")
	assert_false(s._dice[0].face.has(Face.Keyword.SUPPRESS), "without its Suppress")
	Effects.stack(ms.unit, Effects.STATUS["muster"], Effects.SKIRMISH, "test", 3, Effects.DECAY_NONE)
	s._refresh()
	assert_true(s._dice[0].glow, "a charge up: the die glows")
	assert_true(s._dice[0].face.has(Face.Keyword.SUPPRESS), "and shows the charged form")
	var foe: Foe = s.sk.targets_for(0)[0]
	assert_true(s._use_die(0, foe), "dropped on a foe")
	assert_true(Effects.has(foe, "suppressed"), "the charged form lands")
	assert_eq(Effects.muster_charges(ms.unit), 0, "and the muster is spent")
	s.free()


## The Musk Ox's magazine on the screen (21 October), synthetic: a bar under the heat, a notch an
## ammo; the die prints a gun's price in ammo where its heat would be, DRY when it cannot pay.
func test_a_forging_machine_shows_its_magazine_and_each_guns_price() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.grant_passive({"id": "forge", "name": "Forge", "description": "", "effects": [{"trigger": "static", "effect": "forge", "value": 10, "start": 3, "per_round": 1, "per_heat": 10, "vent": 3, "shield": 2}]})
	ms.ammo_max = 10
	ms.ammo = 3
	var ray := Face.attack(30, Face.Reach.INDIRECT)
	ray.heat = 30
	ms.die.faces[ms.face_index] = ray
	s._refresh()
	var bars: Array = s._mech_views[0].bars
	assert_eq([int(bars[bars.size() - 1][0]), int(bars[bars.size() - 1][1])], [3, 10], "the magazine's bar")
	assert_eq(s._dice[0].face.ammo, 3, "the die prints the gun's price")
	assert_false(s._dice[0].face.dry, "which the magazine can pay")
	ms.ammo = 2
	s._refresh()
	assert_true(s._dice[0].face.dry, "and DRY when it cannot")
	s.free()


## END TURN pulses once no die can be spent, rerolls left or not (Ryan, 25 October).
func test_end_turn_pulses_once_nothing_is_left_to_spend() -> void:
	var s := _screen(5)
	var any := false
	for i in range(s.sk.mechs.size()):
		any = any or s.sk.can_spend(i)
	assert_eq(s._end_btn.pulse, not any, "it pulses only when nothing can be spent")
	for i in range(s.sk.mechs.size()):
		s.sk.mechs[i].assigned = true
	s._refresh(false)
	assert_true(s.sk.rerolls_left > 0, "rerolls are left")
	assert_true(s._end_btn.pulse, "and it pulses all the same: every die is spent")
	s.free()


## A twin slot (the Gel's pair, 26 October): the left half's view takes the slot's left half and
## the right half's view the other, each its own target; a plain slot is one view again.
func test_a_twin_slot_shows_both_halves() -> void:
	var s := _screen()
	var lead: Foe = s.sk.front[0]
	var half := Foe.make("gel_small", 2, 1)
	s.sk._set_contents(Vector2i(0, 0), [lead, half])
	s._refresh(false)
	var tv: UnitView = s._twin_views[0][0]
	assert_true(tv.visible, "the right half shows")
	assert_eq(s._view_foe.get(tv, null), half, "its own view, its own target")
	assert_eq(s._slot_views[0][0].size.x, SkirmishScreen.SLOT_W * 0.5, "the left half takes half the slot")
	# One half falls: the other keeps its half of the slot, never the whole (Ryan, 2 November: "a half
	# unit should not take the full unit slot when it's other half dies, only when both are vacated
	# does it return to a full size slot").
	var home := s._home[s._slot_views[0][0]] as Vector2
	s.sk.twins.clear()
	s._refresh(false)
	assert_false(tv.visible, "the fallen half's view goes")
	assert_eq(s._slot_views[0][0].size.x, SkirmishScreen.SLOT_W * 0.5, "the survivor keeps its half")
	assert_eq(s._home[s._slot_views[0][0]], home, "on its own side")
	s.sk.front[0] = null
	s._refresh(false)
	assert_eq(s._slot_views[0][0].size.x, SkirmishScreen.SLOT_W, "both gone: one view across the slot again")
	s.free()


## The right half survives its twin: it stays on the right of its slot, drawn by the slot's own view.
## A half shown alone after a resume (no side remembered) is still a half, on the left.
func test_a_right_half_alone_keeps_the_right_of_its_slot() -> void:
	var s := _screen()
	var lead: Foe = s.sk.front[0]
	var half := Foe.make("gel_small", 2, 1)
	s.sk._set_contents(Vector2i(0, 0), [lead, half])
	s._refresh(false)
	var left_x: float = (s._home[s._slot_views[0][0]] as Vector2).x
	s.sk._set_contents(Vector2i(0, 0), [half, null])   # the left half falls; the right keeps the slot alone
	s._refresh(false)
	var v: UnitView = s._slot_views[0][0]
	assert_eq(s._view_foe.get(v, null), half, "the slot's view draws the survivor")
	assert_eq((s._home[v] as Vector2).x, left_x + SkirmishScreen.SLOT_W * 0.5, "on the right, where it stood")
	assert_eq(v.size.x, SkirmishScreen.SLOT_W * 0.5, "at half a slot")
	var halves := SkirmishScreen.pair_halves()
	assert_false(halves.is_empty(), "content names the pair's halves")
	var resumed := Foe.make(str(halves.keys()[0]), 2, 1)
	resumed.content_id = str(halves.keys()[0])
	assert_true(s.is_half(resumed), "a half no screen has shown is one by its content")
	s.free()


## An area weapon in hand brackets a twin slot's pair as one slot (Ryan, 26 October); a
## single-target one brackets each half its own.
func test_an_area_weapon_brackets_a_pair_as_one_slot() -> void:
	var s := _screen()
	var lead: Foe = s.sk.front[0]
	var half := Foe.make("gel_small", 2, 1)
	s.sk._set_contents(Vector2i(0, 0), [lead, half])
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.die = Die.single(Face.attack(3, Face.Reach.DIRECT, Face.Keyword.CLEAVE))
	ms.face_index = 0
	s._drag_from = 0
	s._refresh(false)
	assert_eq(s._pair_marks.rects.size(), 1, "one bracket round the pair")
	assert_false(s._slot_views[0][0].highlight or s._twin_views[0][0].highlight, "and none on either half alone")
	ms.die = Die.single(Face.attack(3, Face.Reach.DIRECT))
	s._refresh(false)
	assert_true(s._pair_marks.rects.is_empty(), "a single-target weapon: no slot bracket")
	assert_true(s._slot_views[0][0].highlight and s._twin_views[0][0].highlight, "each half bracketed on its own")
	s._drag_from = -1
	s.free()


## A foe ready to get back up that burns down in the enemy's turn stands again in its slot, and
## the screen plays its fall and its return after the turn (26 October).
func test_a_foe_getting_back_up_in_the_enemy_turn_is_shown() -> void:
	var s := _screen(5)
	var foe: Foe = s.sk.front[0]
	Effects.stack(foe, Effects.STATUS["risen"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	Effects.stack(foe, Effects.STATUS["ablating"], Effects.SKIRMISH, "test", 5, Effects.DECAY_TICK)
	foe.hp = 1
	s._end_turn_now()
	assert_true(s.sk.field_foes().has(foe), "it stood again")
	assert_eq(foe.hp, foe.hp_max, "whole")
	assert_false(Effects.has(foe, "risen"), "its charge spent")
	s.free()


## A gauge wears its scale (Ryan, 2 November: "Tick on the ones, a bigger or more prominent tick
## on the 5s, reduce to ticking on 5s only if the 1s get crowded on a particular bar"): every
## point while the ones stand TICK_PITCH apart, the fives alone where they would crowd, the tens
## past that, none on a one-point bar.
func test_a_bar_ticks_its_ones_and_its_fives_alone_where_the_ones_crowd() -> void:
	assert_eq(Hud.tick_step(136.8, 12), 1, "a machine's heat: every point")
	assert_eq(Hud.tick_step(136.8, 16), 1, "its shield: every point")
	assert_eq(Hud.tick_step(136.8, 34), 1, "a hull of 34 still fits its ones")
	assert_eq(Hud.tick_step(136.8, 36), 5, "a hull of 36 crowds them: the fives alone")
	assert_eq(Hud.tick_step(56.0, 6), 1, "a foe's small gauge: every point")
	assert_eq(Hud.tick_step(56.0, 48), 5, "a boss's: the fives")
	assert_eq(Hud.tick_step(56.0, 72), 10, "a bigger one's: the tens")
	assert_eq(Hud.tick_step(56.0, 1), 0, "a one-point bar has no scale")
	assert_eq(Hud.tick_step(0.0, 10), 0, "nor a bar with no width")


## A keyword with a number says it: a Purge's stacks, and the arc of a debuff that carries Chain (the
## Storm Petrel's Striker), beside a weapon's; a debuff's area has no blow to number.
func test_a_debuffs_purge_and_chain_say_their_numbers() -> void:
	var db := ContentDB.load_default()
	var f := db.build_face({"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["dispel", "chain", "cleave"], "dispel": 2, "chain": 3, "heat": 1})
	assert_true(f.is_debuff(), "a debuff")
	var said: Array = []
	for l in EntryReadout.lines_for(f, 1, -1, f, [], [], db):
		said.append(EntryReadout.line_text(l))
	for words in ["Purge 2", "Chain 3", "Spread"]:
		assert_true(said.has(words), "%s on a line of its own: %s" % [words, said])
	assert_true(f.describe().contains("Purge 2") and f.describe().contains("Chain 3"), "and in the compact line: %s" % f.describe())


## Every icon on a die face is in its readout (Ryan, 2 November: "any icon on a die face NEEDS to
## be represented in the popup, star icon before the unique effect for instance"): for every
## component in content, the die's big glyph, each keyword chip, each rule's own mark (9 December:
## the star they all wore replaced), equipment's status chip, the marks of its costs and the three
## hexes of whom it reaches each stand at the head of a line of its readout.
func test_every_mark_on_a_die_face_heads_a_line_of_its_readout() -> void:
	var db := ContentDB.load_default()
	for cid in db.components.keys():
		var comp: Dictionary = db.components[cid]
		if str(comp.get("status", "")) == "planned" or not (comp.get("face", null) is Dictionary):
			continue
		var f := db.build_face(comp["face"])
		f.component = str(cid)
		var heads: Array[String] = []
		var texts: Array[String] = []
		for l in EntryReadout.lines_for(f, 1, -1, f, [], [], db):
			texts.append(str(l.get("text", "")))
			for m in l.get("marks", []):
				heads.append(str(m.get("glyph", "")))
		var wanted: Array[String] = [Glyphs.primary_for(f)]
		for k in f.keywords:
			wanted.append(DieFaceView.chip_glyph(str(Face.KEYWORD_NAMES[k])))   # the term's mark, as the rail draws it (Volatile Gas's cloud, Expose's eye)
		for g in DieFaceView.rule_marks(f):
			wanted.append(DieFaceView.chip_glyph(g))   # each rule its own mark (9 December)
		var granted := DieFaceView.status_chip(f)
		if not granted.is_empty():
			wanted.append(Terms.glyph(granted))   # equipment's status, inside its gear
		if f.vents > 0:
			wanted.append("vent")     # a shield's cooling, under the steam off its top (3 November)
		if f.strikes > 1 and f.is_weapon():
			wanted.append(Terms.glyph("strikes"))   # a weapon's hits, beside its number (19 December: "the line under, just like any other icon")
		# The costs along the foot, each a mark and a number (Ryan, 2 November).
		if f.heat > 0:
			wanted.append("heat")
		if f.volatile > 0:
			wanted.append("hull")
		if f.cooldown_rounds() > 0:
			wanted.append("cooldown")   # the cooldown's clock, a cost (2 November)
		if f.shield_cost > 0:
			wanted.append("shield")
		for g in wanted:
			assert_true(heads.has(g), "%s: the die's %s mark heads a readout line (%s)" % [cid, g, str(heads)])
		var aim := Glyphs.aim_for(f)
		if not aim.is_empty():
			assert_true(heads.has(aim), "%s: the die's hexes head its target line (%s)" % [cid, str(heads)])


## The die's readout lines each with the mark it says: a synthetic shield for an ally (the Puffin's
## Backwash Ionizer until its rework of 19 November), its glyph on its number, the three hexes on its
## target, and a lock and a corruption on their states.
func test_a_dies_readout_heads_each_line_with_its_mark() -> void:
	var db := ContentDB.load_default()
	var f := db.build_face({"kind": "shield", "power": 3, "targets": "ally", "keywords": []})
	var lines := EntryReadout.lines_for(f, 1, -1, f, [["Locked: a reroll skips it", EntryReadout.mark("lock", Palette.HUD, false)]], [], db)
	var by := {}
	for l in lines:
		for m in l.get("marks", []):
			by[str(m["glyph"])] = l
	assert_eq(str(by.get("shield", {}).get("text", "")), "Shield 3", "the shield's glyph on its number")
	var target: Dictionary = {}
	for l in lines:
		if str(l.get("text", "")) == "Target: Another Frame":
			target = l
	assert_false(target.is_empty(), "whom it reaches, in words")
	assert_eq((target.get("marks", []) as Array).map(func(m: Dictionary) -> String: return str(m.get("glyph", ""))), ["aim_ally"], "headed by the three hexes the die draws, the two beside lit")
	assert_false(bool((target.get("marks", [{}]) as Array)[0].get("box", true)), "bare, as the die draws them under its glyph")
	assert_eq(str(by.get("lock", {}).get("style", "")), "state", "the lock on its state")
	var readout := EntryReadout.new()
	readout.set_lines(lines)
	var boxed := 0
	var bare := 0
	for c in readout._chips:
		if bool(c["box"]):
			boxed += 1
		else:
			bare += 1
	assert_eq([boxed, bare], [0, 3], "the big glyph, the hexes and the lock bare, and no keyword's chip on a piece that carries none")
	readout.free()


## A foe's intent chip carries its blow's riders (Ryan, 2 November: "Enemy intents with a rider need
## to show that rider as part of the intent chip"): each keyword its move carries by its term's mark,
## a numbered one with its stacks.
func test_a_foes_intent_chip_carries_its_riders() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	sk.add_mech(db.make_mech("badger"))
	var foe := Foe.make("revenant", 30, 4)
	foe.actions = [{"id": "rake", "name": "Rake", "kind": "attack", "weight": 1, "keywords": ["all", "scorch"], "scorch": 2}]
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var v := s._foe_view_for(foe)
	assert_eq(v.intent_strikes, 1, "no strikes mark after the number for a single blow")
	var riders: Array = v.intent_riders
	assert_eq(riders.size(), 2, "both riders inside the chip")
	if riders.size() == 2:
		assert_eq([str(riders[0][0]), str(riders[0][1])], [Terms.glyph("all"), ""], "the blow at every machine by its mark, the Frames it lands on its lines'")
		assert_eq([str(riders[1][0]), str(riders[1][1])], [Terms.glyph("scorch"), "2"], "the scorch with its stacks")
	var plain := UnitView.chip_width(Hud.mono(), ["sword", "4", Palette.ENEMY, "intent", []])
	assert_true(UnitView.chip_width(Hud.mono(), ["sword", "4", Palette.ENEMY, "intent", riders]) > plain + 30.0, "the chip grows to hold them")
	# Its readout names the move with no copy of the chip at its head (Ryan, 9 December: "the intent
	# preview in the popup can be removed"): the plate under the foe is the chip.
	s._on_foe_tapped(v, 0, 0)
	var head := {}
	for l in s._details_entry.lines:
		if str(l.get("style", "")) == "name":
			head = l
	assert_false(head.is_empty(), "the move's name heads its lines")
	assert_true((head.get("marks", []) as Array).is_empty(), "and wears no chip")
	s.free()


## A special's chip is its kind's (the Cinder Tortoise's Withdraw, a brace: the defend kite with its
## value), and its readout names the move.
func test_a_specials_intent_chip_is_its_kinds() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	sk.add_mech(db.make_mech("badger"))
	var foe := Foe.make("revenant", 30, 4)
	foe.actions = [{"id": "withdraw", "name": "Withdraw", "kind": "defend", "effect": "brace", "value": 3, "weight": 1}]
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var chip := _plate(s, foe)
	assert_eq([str(chip[0]), str(chip[1])], [Glyphs.intent_for("defend"), "3"], "the defend mark and its value, as under the foe")
	s._open_pop(s._pop_for(s._foe_view_for(foe)))
	assert_true(s._details_entry.text().contains("WITHDRAW"), "the move named under it")
	s.free()


## A move with no blow wears the mark of what it lays (Ryan, 9 December: "Half slimes engulf doesn't
## show the ablate chip"): its own effect is its first step, its stacks on the mark and no number
## beside its kind's, and a move whose number its mark does not carry keeps it.
func test_a_debuff_moves_chip_wears_what_it_lays() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	sk.add_mech(db.make_mech("badger"))
	var foe := Foe.make("revenant", 30, 4)
	foe.actions = [{"id": "engulf", "name": "Engulf", "kind": "debuff", "effect": "ablate", "value": 1, "weight": 1, "text": "The target gains {value} Ablate."}]
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var chip := _plate(s, foe)
	assert_eq([str(chip[0]), str(chip[1])], [Glyphs.intent_for("debuff"), ""], "the debuff mark, its number on what it lays")
	var riders: Array = chip[4]
	assert_eq(riders.map(func(r) -> Array: return [str(r[0]), str(r[1])]), [[Terms.glyph("ablate"), "1"]], "the Ablate mark with its stacks")
	var v := s._foe_view_for(foe)
	assert_eq(v.intent_value, 0, "the plate under the foe the same")
	assert_false(v.intent_pending, "and no preview pulse for a number no preview moves")
	assert_eq(v.intent_riders.size(), 1, "its mark on the plate")
	foe.actions = [{"id": "stone", "name": "Stone", "kind": "debuff", "effect": "jam", "weight": 1, "text": ""}]   # a move it holds, as the round preview's copy reads it
	foe.action = foe.actions[0]
	assert_eq(_plate(s, foe)[4].map(func(r) -> String: return str(r[0])), [Terms.glyph("jam")], "a jam wears Jammed's mark")
	foe.actions = [{"id": "withdraw", "name": "Withdraw", "kind": "defend", "effect": "brace", "value": 3, "weight": 1}]
	foe.action = foe.actions[0]
	var plate := _plate(s, foe)
	assert_eq([str(plate[1]), (plate[4] as Array).size()], ["3", 0], "a move with no mark of its own keeps its number")
	s.free()


## Every card says what its move lays and how much (Ryan, 19 December: "Yes, fix the cards that miss
## their marks"): a doom by the doom it names, a swallow's and a purge's numbers on their marks (a purge
## that names none its one, as the fight lays it), a drain by REROLL's mark and the rerolls it takes, on
## a blow's card too, and a move at every Frame by the Every Frame mark first, its readout's target the
## same.
func test_every_debuff_card_wears_what_it_lays_and_how_much() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	sk.add_mech(db.make_mech("badger"))
	var foe := Foe.make("revenant", 30, 4)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var card := func(move: Dictionary) -> Array:
		foe.actions = [move]
		foe.action = move
		foe.target = sk.mechs[0]
		var chip := _plate(s, foe)
		return [str(chip[1]), (chip[4] as Array).map(func(r) -> Array: return [str(r[0]), str(r[1])])]
	var debuff := func(effect: String, more: Dictionary) -> Dictionary:
		var move := {"id": "test_move", "name": "Test Move", "kind": "debuff", "effect": effect, "weight": 1, "text": ""}
		move.merge(more, true)
		return move
	var doom := str(Effects.DOOMS[0])
	assert_eq(card.call(debuff.call("doom", {"doom": doom, "value": 2})), ["", [[Terms.glyph(doom), "2"]]], "a doom wears the mark of the doom it names, its stacks on it")
	assert_eq(card.call(debuff.call("swallow", {"value": 2})), ["", [[Terms.glyph("swallow"), "2"]]], "a swallow its rounds on its mark")
	assert_eq(card.call(debuff.call("dispel", {})), ["", [[Terms.glyph("dispel"), "1"]]], "a purge that names no number its one, as the fight lays it")
	var every_mark := Terms.glyph("all")
	assert_eq(card.call(debuff.call("scorch_all", {"value": 4})), ["", [[every_mark, ""], [Terms.glyph("scorch"), "4"]]], "a move at every Frame wears the Every Frame mark first")
	var shriek: Dictionary = debuff.call("drain_rerolls", {"value": 1, "also": [{"effect": "sap_all", "value": 1}]})
	var reroll := Terms.glyph("team_rerolls")
	assert_false(reroll.is_empty(), "REROLL's mark is a term's")
	assert_eq(card.call(shriek), ["", [[every_mark, ""], [reroll, "-1"], [Terms.glyph("sap"), "1"]]], "a drain wears REROLL's mark and what it takes, and its Sap at every Frame the Every Frame mark")
	assert_eq(card.call(debuff.call("drain_rerolls", {"value": 2})), ["", [[reroll, "-2"]]], "a drain alone lands on no Frame")
	var mug := {"id": "test_blow", "name": "Test Blow", "kind": "attack", "weight": 1, "keywords": [], "also": [{"effect": "drain_rerolls", "value": 1}], "text": ""}
	var blow: Array = card.call(mug)
	assert_false(str(blow[0]).is_empty(), "a blow keeps its number")
	assert_eq(blow[1], [[reroll, "-1"]], "and its drain step wears REROLL's mark")
	assert_eq(card.call(debuff.call("ablate", {"value": 1, "also": [{"effect": "scorch_all", "value": 2}]}))[1], [[Terms.glyph("ablate"), "1"], [Terms.glyph("scorch"), "2"]], "a move aimed at one Frame wears no Every Frame mark")
	# Its readout's target says the same as its card.
	var every := str(db.vocabulary.get("all", {}).get("name", ""))
	var target := func(move: Dictionary) -> String:
		return str((EntryReadout.move_lines(foe, move, db).back() as Dictionary).get("text", ""))
	assert_eq(target.call(shriek), Templates.say("move.target", {"whom": every}), "the drain's Sap at every Frame: its target Every Frame")
	assert_eq(target.call(debuff.call("drain_rerolls", {"value": 1})), Templates.say("move.target", {"whom": Templates.say("foe_target.team_rerolls")}), "a drain alone: the team's rerolls")
	assert_false(Foe.lands_on_every(mug), "a blow says every Frame by its own keyword")
	# The readout's targets say every Frame for the steps the fight lands on every machine, and no other.
	var said_every: Array = EntryReadout.MOVE_TARGETS.keys().filter(func(e): return EntryReadout.MOVE_TARGETS[e] == "every_machine")
	said_every.sort()
	var lands_every: Array = Foe.MACHINE_AREA_EFFECTS.duplicate()
	lands_every.sort()
	assert_eq(said_every, lands_every, "the readout's every-Frame targets are the fight's every-machine steps")
	s.free()


## A unit's readout names its chips, never spells them out (Ryan, 2 November: "unit popups don't need
## the chips descriptions spelled out now that we can tap keywords"): each chip line its status's
## name and count, the name a term a tap opens.
func test_a_units_readout_names_its_chips_without_their_descriptions() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	sk.add_mech(m)
	var foe := Foe.make("revenant", 30, 4)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.stack(foe, Effects.STATUS["ablating"], Effects.SKIRMISH, "mech", 3)
	Effects.grant_buff(m, "overcharged", 2, "buff", sk.round)
	s._refresh()
	var chips: Array[String] = []
	for l in s._foe_hold_lines(foe):
		if str(l["style"]) == "chip":
			chips.append(str(l["text"]))
	assert_true(chips.has("Ablate 3"), "a foe's Ablating by its name and stacks, no word before it (Ryan, 9 December): %s" % str(chips))
	var mine: Array[String] = []
	for l in s._mech_hold_lines(0):
		if str(l["style"]) == "chip":
			mine.append(str(l["text"]))
	assert_true(mine.has("%s 2" % str(Effects.status_name("overcharged"))), "a machine's Empowered the same, by its shown name: %s" % str(mine))
	var readout := EntryReadout.new()
	readout.set_lines(s._foe_hold_lines(foe))
	var terms: Array = []
	for h in readout._hits:
		terms.append_array(h["terms"])
	assert_true(terms.has("ablating"), "the name a term, its meaning a tap away")
	readout.free()
	s.free()


## An open readout takes every tap on it (Ryan, 2 November: "i managed to reroll when trying to click
## a keyword on a unit popup since it was underneath. Popups intuitively should prevent triggering
## things behind them, even other popup triggers"): its panel stops the press, and what it holds
## lets one through only to a term.
func test_an_open_readout_takes_every_tap_on_it() -> void:
	var s := _screen()
	s._on_mech_tapped(0)
	assert_true(s._details.visible, "open")
	assert_eq(s._details.mouse_filter, Control.MOUSE_FILTER_STOP, "the panel stops every press on it")
	assert_eq(s._details_entry.mouse_filter, Control.MOUSE_FILTER_PASS, "its lines take one on a term alone")
	assert_false(s._details_entry._has_point(Vector2(-50.0, -50.0)), "nothing off a term")
	s.free()


## The foe acting in the enemy's turn is lit, one at a time (Ryan, 2 November: "enemies need to
## highlight during their attacks, starting right before"); the replay lights the next a part of
## the beat before its move lands, out of the beat after the last blow, so the turn keeps its pace.
func test_the_acting_foe_is_lit_one_at_a_time() -> void:
	var s := _screen()
	var views := s._live_foe_views()
	assert_true(views.size() >= 2, "foes on the field")
	s._spotlight(views[0])
	assert_true(views[0].acting, "the first lit")
	s._spotlight(views[1])
	assert_true(views[1].acting and not views[0].acting, "the next lit puts the last out")
	s._spotlight(null)
	assert_false(views[1].acting, "and none at the turn's end")
	assert_true(SkirmishScreen.ACT_LEAD > 0.0 and SkirmishScreen.ACT_LEAD < 1.0, "the lead a part of the beat")
	s.free()


## A spend's blows land a strike at a time (Ryan, 2 November: "flechette pod and other multistrikes
## need to clearly show the strikes in order, with individual ticks of damage ... damage needs to be
## timed to the animation across the board"): the sim records every blow in the order it landed, its
## strike, what it took and the HP it left; the screen lands each at its strike's beat, and a foe the
## spend killed dies at the spend's death check, after its last blow (Ryan, 7 November).
func test_a_bursts_blows_land_a_strike_at_a_time() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	var gun := Face.attack(2)
	gun.strikes = 3
	m.die = Die.single(gun)
	sk.add_mech(m)
	var foe := Foe.make("revenant", 5, 1)
	var other := Foe.make("revenant", 30, 1)
	sk.add_foes([foe, other])
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_true(s._use_die(0, foe), "spent")
	var blows: Array = sk.spend_blows
	assert_eq(blows.size(), 3, "three blows for three strikes: %s" % str(blows))
	if blows.size() == 3:
		assert_eq([int(blows[0]["strike"]), int(blows[1]["strike"]), int(blows[2]["strike"])], [0, 1, 2], "in order, a strike each")
		assert_eq([int(blows[0]["hp"]), int(blows[1]["hp"]), int(blows[2]["hp"])], [3, 1, -1], "each with the HP it left")
		assert_eq(int(blows[0]["taken"]), 2, "and what it took")
	assert_eq(SkirmishScreen._strikes_of(blows), 3, "three strikes")
	var deaths := s._land_blows(blows, 0.5, {}, [foe], {foe: 5})
	assert_true(is_equal_approx(float(deaths[foe]), 0.5 + 2.0 * SkirmishScreen.STRIKE_GAP), "it dies after the third, its killing blow and the last: %s" % str(deaths))
	assert_true(s._shown_hp.is_empty() and s._stand_ins.is_empty(), "off the tree nothing is held back: the gauges read the fight")
	s.free()


## Nothing a spend fires is cut short on the screen (Ryan, 7 November: "Animate wasted shots.
## Anything truncated confuses the player"): a multi-hit that kills with its first hit still lands
## its later hits, on the corpse, and the foe dies after the last.
func test_every_hit_lands_on_the_screen_one_on_a_corpse_included() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1, 3)
	var m := db.make_mech("badger")
	var burst := Face.attack(10)
	burst.strikes = 3
	m.die = Die.single(burst)
	sk.add_mech(m)
	var frail := Foe.make("revenant", 4, 1)
	var other := Foe.make("revenant", 30, 1)
	sk.add_foes([frail, other])
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_true(s._use_die(0, frail), "the burst spent")
	var blows: Array = sk.spend_blows
	assert_eq(blows.size(), 3, "three hits recorded, two on the corpse: %s" % str(blows))
	assert_eq(SkirmishScreen._strikes_of(blows), 3, "three beats")
	var deaths := s._land_blows(blows, 0.5, {}, [frail], {frail: 4})
	assert_true(is_equal_approx(float(deaths[frail]), 0.5 + 2.0 * SkirmishScreen.STRIKE_GAP), "it dies after the third hit, at the death check: %s" % str(deaths))
	s.free()


## Ricochet on the screen (the Skua's, 11 November; a synthetic passive): each of its strikes a
## beat of its own, quick on its shot's heels; the die's passive box says how many a shot gets;
## the status is a chip like any buff, and its once-a-round mark never one.
func test_a_ricochet_lands_on_its_own_quick_beat_and_shows_in_the_passive_box() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1, 2)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(3))
	m.grant_passive({"id": "skip", "name": "Skip", "description": "", "effects": [{"trigger": "on_damage", "effect": "stack_status", "value": "ricochet", "once": "round"}]})
	sk.add_mech(m)
	var foe := Foe.make("revenant", 30, 1)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.stack(m, Effects.STATUS["ricochet"], Effects.SKIRMISH, "test", 2, Effects.DECAY_NONE)
	s._refresh()
	assert_eq(s._dice[0].ricochet, 2, "the die carries the two strikes more")
	assert_true(s._dice[0].passive_marks().any(func(x: Array) -> bool: return str(x[0]) == "ricochet" and str(x[1]) == "+2"), "in its passive box: %s" % str(s._dice[0].passive_marks()))
	assert_true(s._mech_rows(0).any(func(r: Array) -> bool: return str(r[2]).contains("Ricochet")), "the status a chip")
	assert_true(s._use_die(0, foe), "spent")
	var blows: Array = sk.spend_blows
	assert_eq(SkirmishScreen._strikes_of(blows), 3, "three beats, the shot and its two: %s" % str(blows))
	var beats := SkirmishScreen._beats(blows)
	assert_true(is_equal_approx(beats[1], SkirmishScreen.RICOCHET_GAP) and is_equal_approx(beats[2], 2.0 * SkirmishScreen.RICOCHET_GAP), "each quick on the heels of the one before: %s" % str(beats))
	assert_true(SkirmishScreen._is_ricochet(blows, 1) and not SkirmishScreen._is_ricochet(blows, 0), "the shot is a strike, what follows a Ricochet")
	assert_eq(s._view_struck(blows, 2, {}, null), s._foe_view_for(foe), "a Ricochet is aimed at its shot's foe")
	assert_eq(Effects.stacks_of(m, "ricochet"), 3, "the spend earned its stack")
	s._refresh()
	assert_false(s._mech_rows(0).any(func(r: Array) -> bool: return str(r[2]).strip_edges().is_empty() or str(r[2]).contains("once")), "the gate's mark is no chip: %s" % str(s._mech_rows(0)))
	assert_eq(s._dice[0].ricochet, 0, "a spent die prints none")
	s.free()


## A last act lands its damage with the act: the sim records each struck machine's gauges as the
## act met them, for the screen to hold until it is named.
func test_a_last_act_records_the_gauges_it_met() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.attack(10))
	sk.add_mech(m)
	var bomb := Foe.make("revenant", 4, 3)
	bomb.on_death = {"blow": {"name": "Parting Shot", "factor": 1.0, "keywords": ["all"]}}
	sk.add_foes([bomb, Foe.make("revenant", 30, 1)])
	sk.begin()
	sk.start_round()
	var shield := m.shield
	var hull := m.hull
	assert_true(sk.assign(0, bomb), "spent on it")
	assert_eq(sk.last_acts.size(), 1, "its last act landed")
	if sk.last_acts.size() == 1:
		assert_eq(sk.last_acts[0]["gauges"], [[shield, hull]], "the gauges it met")
		assert_true(m.shield < shield or m.hull < hull, "and it struck")


## The Polar Bear's form reads on its die and its view (Ryan, 2 November: "armadillo needs indication
## when a die face will transform it, like a die chip or something. It also needs some highlight or
## something when it is transforming, and a better indication of what form it's in"): open, a buff
## it may spend on itself wears the seal chip and its readout says so (its trigger since 11
## November); sealed, a weapon wears the opening one; sealed, the view wears its shell; the Sealed
## chip the seal's own mark. Its stock die as content deals it.
func test_the_polar_bears_form_reads_on_its_die_and_its_view() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("polar_bear")
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 30, 1)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var ms: Skirmish.MechState = sk.mechs[0]
	var buff := -1
	var gun := -1
	for k in range(m.die.faces.size()):
		var f: Face = m.die.faces[k]
		if f.kind == Face.Kind.BUFF and f.can_target_self() and buff < 0:
			buff = k
		elif f.is_weapon() and gun < 0:
			gun = k
	assert_true(buff >= 0 and gun >= 0, "its die carries a buff it may spend on itself and a gun")
	ms.face_index = buff
	s._refresh()
	assert_eq(s._dice[0].form_mark, "seal", "open, its buff wears the seal chip")
	s._on_die_tapped(0)
	assert_true(s._details_entry.text().contains("gain Sealed."), "and its readout says so: %s" % s._details_entry.text())
	s._close_pop()
	assert_false(s._mech_views[0].shell, "open: no shell")
	assert_true(s._use_die(0, ms), "the buff spent on itself")
	assert_true(Effects.is_sealed(m), "sealed")
	assert_true(s._mech_views[0].shell, "the view wears its shell")
	sk.end_round()
	sk.start_round()
	ms.face_index = gun
	s._refresh()
	assert_eq(s._dice[0].form_mark, "unseal", "sealed, a weapon wears the opening chip")
	assert_eq(SkirmishScreen.status_glyph("sealed"), "seal", "the Sealed chip wears the seal's own mark")
	assert_eq(Terms.glyph("sealed"), "seal", "and the term in text")
	var other := db.make_mech("badger")
	var plain := Skirmish.MechState.new()
	plain.unit = other
	assert_eq(SkirmishScreen.form_mark(plain, other.die.faces[0]), "", "a machine with no form has no such chip")
	s.free()


func test_a_shot_crossing_the_field_follows_its_weapon() -> void:
	# The game's own (Ryan, 14 November: "Let's keep it"), no switch over it.
	assert_false(Settings.DISPLAY_DEFAULTS.has("shot_trails"), "no setting turns it off")
	# Synthetic components: the trail reads the tags and the reach, never an id.
	assert_eq(ShotTrail.kind_for({"tags": ["blade", "melee"], "face": {"reach": "direct"}}), -1, "melee lunges, no trail")
	assert_eq(ShotTrail.kind_for({"tags": ["beam"], "face": {"reach": "indirect"}}), ShotTrail.BEAM, "a laser is a beam whatever its reach")
	assert_eq(ShotTrail.kind_for({"tags": ["ballistic"], "face": {"reach": "indirect"}}), ShotTrail.ARC, "an indirect shot lobs")
	assert_eq(ShotTrail.kind_for({"tags": [], "face": {"reach": "direct"}}), ShotTrail.TRACER, "a direct shot is a tracer")
	var t := ShotTrail.make(ShotTrail.ARC, Vector2(300, 900), Vector2(100, 300), Color.ORANGE, 0.0, 0.05)
	assert_eq(t.flight, ShotTrail.MIN_FLIGHT, "a blow whose sound lands at once still flies")
	assert_true(t.arc_at(0.0).is_equal_approx(t.from) and t.arc_at(1.0).is_equal_approx(t.to), "the arc leaves the muzzle and lands on its target")
	var top := INF
	for k in range(21):
		top = minf(top, t.arc_at(float(k) / 20.0).y)
	assert_true(top < t.to.y, "the lob peaks above its target and drops onto it")
	assert_true(t.arc_at(0.5).x > (t.from.x + t.to.x) * 0.5, "and bows out to the side it came from, so it never lies along the shot")
	t._process(ShotTrail.MIN_FLIGHT + ShotTrail.HOLD + ShotTrail.FADE + 0.01)
	assert_true(t.is_queued_for_deletion(), "gone once it has landed and faded")


func test_a_shotgun_tagged_melee_fires_a_tracer() -> void:
	# Ryan, 3 November: "It's a shotgun, thematically". Synthetic components.
	assert_eq(ShotTrail.kind_for({"tags": ["ballistic", "melee"], "shape": "barrel", "face": {"reach": "direct"}}), ShotTrail.TRACER, "a shotgun tagged melee fires a tracer")
	assert_eq(ShotTrail.kind_for({"tags": ["blade", "melee"], "shape": "none", "face": {"reach": "direct"}}), -1, "a claw lunges, no trail")


## UNDO (Ryan, 2 November: "undo to your last roll"): a spend taken back on the screen, the
## button wearing no count (24 November: "undo doesn't need the count on it anywhere"), the
## button off once nothing is left, and the trail showing the round's bar under its opening lines.
func test_undo_takes_back_the_last_spend_and_wears_no_count() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.die = Die.single(Face.attack(1, Face.Reach.DIRECT))   # a scratch: the foe stands to be read after
	ms.die = ms.unit.die
	ms.face_index = 0
	s._refresh()
	assert_true(s._undo_btn.disabled, "nothing to take back as the round opens")
	assert_eq(s._undo_btn.badge, "", "and no reach to say")
	var foe: Foe = s.sk.front[0]
	var hp := foe.hp
	var opened := s.sk.log.size()
	assert_true(s._log_text().find(SkirmishScreen.ROLL_BAR) >= 0, "the round's bar in the trail")
	assert_true(s._use_die(0, foe), "the die spent")
	assert_eq(s.sk.front[0].hp, hp - 1, "the blow landed")
	assert_false(s._undo_btn.disabled, "the undo opens")
	assert_eq(s._undo_btn.badge, "", "and no count on it")
	var text := s._log_text()
	assert_true(text.find(SkirmishScreen.ROLL_BAR) < text.rfind("> "), "the bar sits under the opening lines, the spend's after it")
	s._on_undo()
	assert_eq([s.sk.front[0].hp, s.sk.mechs[0].assigned, s.sk.log.size()], [hp, false, opened], "the spend taken back")
	assert_true(s._undo_btn.disabled, "and nothing is left")
	s.free()


## UNDO opens once a spend's blow has played, on the clock that shut it (Ryan, 9 November:
## "skirmish undo, it doesn't work anymore": a tween timed to the same moment ran a frame ahead of
## the clock and left the button shut for good), and it sits bottom-right, END TURN's mirror, where
## the withdrawal was (Ryan: "Undo at least should move there").
func test_undo_opens_once_the_blow_has_played_and_sits_before_the_eye() -> void:
	var s := _screen()
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.die = Die.single(Face.attack(1, Face.Reach.DIRECT))
	ms.die = ms.unit.die
	ms.face_index = 0
	s._refresh()
	assert_true(s._use_die(0, s.sk.front[0]), "the die spent")
	s._undo_from = Time.get_ticks_msec() + 100000   # its blow still playing
	s._undo_waiting = true
	s._refresh_undo()
	assert_true(s._undo_btn.disabled, "shut while the blow plays")
	s._process(0.016)
	assert_true(s._undo_btn.disabled, "and still, before the clock passes the mark")
	s._undo_from = Time.get_ticks_msec() - 1   # the clock past it
	s._process(0.016)
	assert_false(s._undo_btn.disabled, "then it opens of its own accord, nothing else asked")
	assert_false(s._undo_waiting, "and stops waiting")
	assert_eq(s._undo_btn.get_rect(), s.undo_rect(), "where the bottom row puts it, the intent eye past it")
	assert_eq(s._undo_btn.position.y, s._end_btn.position.y, "on END TURN's row")
	assert_true(s._undo_btn.state_marked, "its on and off read by its edge")
	s.free()


## A foe's intent arrow leaves from under the middle of its plate (Ryan, 9 November: "the lines should
## come from the intent chip, and always from the intent chip's middle"; 24 November, the bottom centre
## of the drawing, the plate then over it; 2 December, the bottom centre of the plate under the drawing;
## 5 December: "Let's put the intent lines originating from under the center of the intent chip") and lands
## on the top of the machine's gauges, and the ranks stand slightly apart, the front a little left and
## the back a little right ("A slight offset or squeezing would fix the rest"), so one column's two
## foes at the machine below draw two lines; the outer foes' chip rows, held on the glass, keep their
## gap to their neighbours' (his question: "What happens to back rank enemies with a lot of chips if
## they're that close to the right edge?").
func test_an_intent_arrow_leaves_its_chips_middle_and_the_ranks_stand_slightly_apart() -> void:
	var s := _screen()
	for col in range(s.sk.columns):
		var f: UnitView = s._slot_views[0][col]
		var b: UnitView = s._slot_views[1][col]
		assert_eq(b.position.x - f.position.x, 2.0 * SkirmishScreen.RANK_SHIFT, "column %d: the back a little right of the front" % col)
		assert_true(f.position.x >= 0.0 and b.position.x + b.size.x <= SkirmishScreen.W, "column %d on the glass" % col)
	var last := s.sk.columns - 1
	var outer: UnitView = s._slot_views[1][last]
	var inner: UnitView = s._slot_views[1][last - 1]
	var oc := outer.position.x + outer.size.x * 0.5
	var start := minf(oc - outer.chip_wrap * 0.5, SkirmishScreen.W - 2.0 - outer.chip_wrap)   # its widest row, held on the glass
	var inner_end := inner.position.x + inner.size.x * 0.5 + inner.chip_wrap * 0.5
	assert_true(start - inner_end >= 6.0 - 0.01, "the back rank's last foe's widest row keeps its gap to its neighbour's")
	var fv := s._foe_view_for(s.sk.front[0])
	var plate := fv.intent_rect()
	var vis := fv.drawing_rect()
	assert_true(plate.size.x > 0.0 and plate.position.y >= vis.end.y, "the intent stands under the foe, apart from its chips (Ryan, 2 December: \"intents beneath\")")
	assert_false(fv.chip_layout().any(func(c: Array) -> bool: return str((c[1] as Array)[3]) == "intent"), "no intent among the chips over it")
	assert_eq(fv.intent_anchor_global(), fv.get_global_transform() * plate.get_center(), "its line leaves from under the centre of its plate")
	s._toggle_all_arrows(true)
	var inv := s._arrows.get_global_transform().affine_inverse()
	var from := inv * fv.intent_anchor_global()
	assert_true(s._arrows.arrows.any(func(x: Array) -> bool: return (x[0] as Vector2).is_equal_approx(from)), "and the line drawn starts there")
	var mv: UnitView = s._mech_views[s.sk.mechs.find(s.sk.front[0].target)] if s.sk.mechs.find(s.sk.front[0].target) >= 0 else s._mech_views[0]
	var top := mv.bar_anchor_global()
	assert_true(top.y < mv.anchor_global().y, "a machine's lines land on the top of its gauges, above its middle")
	var left: Vector2 = inv * mv.bar_anchor_at(0.0)
	var right: Vector2 = inv * mv.bar_anchor_at(1.0)
	var lands := func(x: Array) -> bool:
		var to: Vector2 = x[1]
		return (x[0] as Vector2).is_equal_approx(from) and is_equal_approx(to.y, left.y) and to.x >= left.x - 0.01 and to.x <= right.x + 0.01
	assert_true(s._arrows.arrows.any(lands) or s.sk.front[0].target == null, "and its line ends there, along the top of the gauges, apart from the others there")
	s._chips._process(0.0)
	assert_true(fv.chips_apart, "the foe's chips drawn over the lines, by the chip layer")
	s.free()


## A Sprite's stack (Ryan, 2 December, of his thumb over a foe while a die is aimed: "health bar spans
## the full width like it does for the Frames, chips go on top", "Intents can afford to be big, so they
## can take up a whole row"): its chips over its gauge, each further row over the last, the gauge across
## the view over the drawing, the drawing on its feet line and its plate under it at its own size.
## The whole stack is the view, so a die dropped on its chips, its gauge or its plate lands on the foe.
func test_a_sprites_stack_runs_chips_gauge_drawing_plate() -> void:
	var s := _screen()
	var foe: Foe = s.sk.front[0]
	for id in ["ablating", "brittled", "shocked", "cryoed", "vitriol", "sapped"]:
		Effects.stack(foe, Effects.STATUS[id], Effects.SKIRMISH, "mech", 2)
	s._refresh(false)
	var fv := s._foe_view_for(foe)
	assert_true(fv.stacked and fv.bars_above, "stacked, its gauge across it")
	assert_eq(fv.stack_rows, s.foe_rows, "keeping the rows of chips its glass gives it")
	var vis := fv.drawing_rect()
	var bars_top := fv._bars_top()
	assert_true(bars_top + fv.bars.size() * UnitView.BAR_STEP <= vis.position.y, "the gauge over the drawing")
	var chips := fv.chip_layout()
	assert_true(chips.size() >= 6, "every status a chip")
	var rows: Array = []
	for c in chips:
		var r: Rect2 = c[0]
		assert_true(r.end.y <= bars_top, "every chip over the gauge")
		if not rows.has(r.position.y):
			rows.append(r.position.y)
	assert_true(rows.size() >= 2, "six statuses wrap to a second row")
	assert_eq(rows[0], rows.max(), "the first row nearest the gauge")
	assert_eq(rows[1], rows[0] - UnitView.chip_h() - UnitView.row_gap(), "the next over it, so a row that comes never moves the rows shown")
	assert_true(absf(vis.end.y - fv.feet_y) < 1.0, "the drawing on its feet line")
	var plate := fv.intent_rect()
	assert_true(plate.size.x > 0.0 and plate.position.y >= fv.feet_y and plate.end.y <= fv.size.y + 0.01, "the plate under the feet line, inside the view")
	assert_eq(plate.size.y, UnitView.INTENT_H, "at its own size (Ryan, 12 December: \"Go with normal size\")")
	var room := s.slot_size.y - UnitView.stack_above(s.foe_rows, 0.0) - UnitView.stack_below()
	assert_true(absf(fv._silhouette().size.y - room) < 0.01, "the drawing at the size its rows were laid for")
	var first: Rect2 = chips[0][0]
	for p in [first.get_center(), Vector2(fv.size.x * 0.5, bars_top + 2.0), plate.get_center()]:
		assert_eq(s._drop_target_at(fv.get_global_transform() * p), foe, "a die dropped at %s lands on the foe" % p)
	s.free()


## A move that lays two statuses at every Frame with a two-digit blow: a plate wider than a column
## of four, so two side by side would touch (11 December's busiest renders).
func _wide_move(f: Foe) -> void:
	var move := {"id": "wide", "name": "Wide", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": ["all", "scorch", "ablate"], "scorch": 2, "ablate": 2, "text": ""}
	f.actions = [move]
	f.action = move
	f.attack = 22


## A field of four columns, its front rank `foes`, refreshed.
func _plates_screen(foes: Array) -> SkirmishScreen:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(4, 4)
	for id in ["badger", "clydesdale"]:
		sk.add_mech(db.make_mech(id))
	sk.add_foes(foes)
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._refresh(false)
	return s


## The plates in rank `rank`'s row as the field draws them (a massive foe's in the front rank's):
## [view, its plate on the screen], left to right.
func _plate_row(s: SkirmishScreen, rank: int) -> Array:
	var row: Array = []
	for col in range(s.sk.columns):
		var views: Array = [s._slot_views[rank][col], s._twin_views[rank][col]]
		if rank == 0:
			views.append(s._massive_views[col])
		for v: UnitView in views:
			var r := v.intent_rect()
			if v.visible and r.size.x > 0.0:
				row.append([v, Rect2(r.position + s._home.get(v, v.position), r.size)])
	row.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Rect2).position.x < (b[1] as Rect2).position.x)
	return row


## Each two plates side by side in `row` clear a chip's gap, or are both as narrow as they go; and
## each is drawn at its own height and at the width its padding's share gives it.
func _assert_row_fits(row: Array, what: String) -> void:
	for k in range(row.size() - 1):
		var a: UnitView = row[k][0]
		var b: UnitView = row[k + 1][0]
		var clear := (row[k + 1][1] as Rect2).position.x - (row[k][1] as Rect2).end.x
		var floored := a.intent_pad == SkirmishScreen.PLATE_PAD_MIN and b.intent_pad == SkirmishScreen.PLATE_PAD_MIN
		assert_true(clear >= UnitView.CHIP_GAP - 0.01 or floored, "%s: two side by side clear a chip's gap, or are both as narrow as they go (%.1f apart)" % [what, clear])
	for p in row:
		var v: UnitView = p[0]
		var r: Rect2 = p[1]
		var w := v.plate_widths()
		assert_true(v.intent_pad >= SkirmishScreen.PLATE_PAD_MIN and v.intent_pad <= 1.0, "%s: its padding's share between the least and all of it" % what)
		assert_eq(r.size.y, UnitView.INTENT_H, "%s: at its own height" % what)
		assert_true(absf(r.size.x - (w.x + w.y * v.intent_pad)) < 0.01, "%s: as wide as its marks and its padding's share" % what)


## The Sprites' plates stand at their own size, their padding narrowed where two would touch (Ryan,
## 12 December: "Go with normal size and squeeze padding evenly as needed"): plates clear of each
## other keep all of their padding; two side by side that would come within a chip's gap narrow
## alike until they clear it; and a plate whose neighbour changes fits anew.
func test_plates_that_would_touch_narrow_their_padding_alike() -> void:
	var foes: Array = []
	for k in range(4):
		foes.append(Foe.make("wide", 300, 5))
	var s := _plates_screen(foes)
	var row := _plate_row(s, 0)
	assert_eq(row.size(), 4, "a plate a Sprite")
	for p in row:
		assert_eq((p[0] as UnitView).intent_pad, 1.0, "a plain blow's plate, clear of its neighbours, keeps all of its padding")
	for f in foes:
		_wide_move(f)
	s._refresh(false)
	row = _plate_row(s, 0)
	_assert_row_fits(row, "four wide plates")
	for p in row:
		assert_true((p[0] as UnitView).intent_pad < 1.0, "every plate in a row of touching ones narrowed")
	# Two alone side by side narrow alike, and fit anew once one of them is plain again.
	for f in foes.slice(2):
		f.actions = [Foe.basic_action()]
		f.action = f.actions[0]
	s._refresh(false)
	var a := s._foe_view_for(foes[0])
	var b := s._foe_view_for(foes[1])
	var pair := _plate_row(s, 0).filter(func(p: Array) -> bool: return p[0] == a or p[0] == b)
	assert_eq(pair.size(), 2, "the two wide plates")
	_assert_row_fits(_plate_row(s, 0), "two wide plates")
	assert_true(a.intent_pad < 1.0 and is_equal_approx(a.intent_pad, b.intent_pad), "two side by side narrowed alike (%.2f, %.2f)" % [a.intent_pad, b.intent_pad])
	foes[1].actions = [Foe.basic_action()]
	foes[1].action = foes[1].actions[0]
	s._refresh(false)
	assert_eq([a.intent_pad, b.intent_pad], [1.0, 1.0], "its neighbour plain again, each keeps all of its padding")
	s.free()


## A massive foe's plate stands in the front rank's row and fits there with its neighbours': dealt
## first, it stands on the first column's centre and the plate beside it a column less the front
## rank's shift away (the Rotbloom's Bad Breath beside a Rust Monster, 11 December's renders).
func test_a_massive_foes_plate_fits_in_the_front_ranks_row() -> void:
	var big := Foe.make("colossus", 300, 9)
	big.size = 2
	var foes: Array = [big, Foe.make("wide", 300, 5), Foe.make("wide", 300, 5)]
	var s := _plates_screen(foes)
	assert_eq(s.sk.foe_at(0, 0), big, "the heaviest hitter dealt to the first column")
	for f in foes:
		_wide_move(f)
	s._refresh(false)
	var mv := s._foe_view_for(big)
	assert_true(mv != null and mv.massive, "the massive foe in its tall view")
	var row := _plate_row(s, 0)
	assert_true(row.any(func(p: Array) -> bool: return p[0] == mv), "its plate in the front rank's row")
	_assert_row_fits(row, "a massive foe's plate among the front rank's")
	assert_true(mv.intent_pad < 1.0, "a wide plate beside its neighbours narrowed")
	s.free()


## Stacks on their way join the chip of that status the unit wears (Ryan, 24 November: "if a unit
## has 1 Brittle and another one is inbound, the original brittle chip should have the preview
## effect and show 2"), by the status the chip stands for and whatever its number counts (2
## December: a Sonic Needle's count toward its bolt "adds another chip to the side, instead of
## previewing an increased count"; Sapped's sign), its readout on one line ("Debuff: Brittle (+1
## incoming)"). A status the unit lacks joins ahead of the abilities, one no row draws stands as its
## own chip, and a row that is no status, or a status coming at no more, stays as it is.
func test_incoming_stacks_join_the_chip_the_unit_wears() -> void:
	var col := Color(0.8, 0.2, 0.1)
	var now: Array = [
		["skull", "", "Defeated this round", col, "preview"],
		SkirmishScreen.status_row("brittled", "brittle", "", "Brittle", col),
		SkirmishScreen.status_row("sonic_needle", "sonic_needle", "2/3", "Sonic Needle 2 of 3", col),
		SkirmishScreen.status_row("sapped", "sap", "-1", "Sapped", col),
		SkirmishScreen.status_row("shocked", "shocked", "×2", "Shocked", col),
		["overcharge", "", "Enrage", col, "ability"],
	]
	var after: Array = [
		["skull", "", "Defeated this round", col, "preview"],
		SkirmishScreen.status_row("brittled", "brittle", "2", "Brittle 2", col),
		SkirmishScreen.status_row("sonic_needle", "sonic_needle", "3/3", "Sonic Needle 3 of 3", col),
		SkirmishScreen.status_row("sapped", "sap", "-3", "Sapped 3", col),
		SkirmishScreen.status_row("shocked", "shocked", "×2", "Shocked", col),
		SkirmishScreen.status_row("cryoed", "cryo", "2", "Cryo 2", col),
		["overcharge", "", "Enrage", col, "ability"],
	]
	var coming := {"brittled": {"stacks": 1}, "sonic_needle": {"stacks": 1}, "sapped": {"stacks": 2}, "shocked": {"stacks": 1},
		"cryoed": {"stacks": 2}, "gassed": {"stacks": 2, "name": "Volatile Gas"}}
	var glyph := func(id: String) -> String: return id
	var colour := func(_id: String) -> Color: return col
	var out := SkirmishScreen.join_coming(now, after, coming, glyph, colour)
	assert_eq(out.map(func(r: Array) -> String: return str(r[0])), ["skull", "brittle", "sonic_needle", "sap", "shocked", "cryo", "gassed", "overcharge"],
		"each status coming joins the chip it changes, the ones the unit lacks ahead of the abilities")
	assert_eq([str(out[1][1]), str(out[1][4]), str(out[1][2])], ["2", "preview", "Brittle 2 (+1 incoming)"], "the Brittle it wears shows 2, pulsing, its readout on one line")
	assert_eq([str(out[2][1]), str(out[2][4])], ["3/3", "preview"], "a needle joins its count toward the bolt, never a chip beside it")
	assert_true(str(out[2][2]).ends_with("(+1 incoming)"), "and says what is coming")
	assert_eq([str(out[3][1]), str(out[3][2])], ["-3", "Sapped 3 (+2 incoming)"], "Sapped keeps its sign")
	assert_eq([str(out[4][1]), str(out[4][4])], ["×2", "status"], "a status coming at no more than it shows stays as it is")
	assert_eq([str(out[5][1]), str(out[5][4]), str(out[5][2])], ["2", "preview", "Cryo 2 (incoming)"], "a status the unit lacks comes whole")
	assert_eq([str(out[6][1]), str(out[6][2])], ["2", "Volatile Gas 2 (incoming)"], "and one no row draws stands as its own chip")
	assert_eq(str(out[0][2]), "Defeated this round", "a row that is no status untouched")
	var named := SkirmishScreen.join_coming([now[1]], [after[1]], {"brittled": {"stacks": 1}}, glyph, colour, [], {"brittled": "Hobgoblin"})
	assert_eq(str(named[0][2]), "Brittle 2 (+1 incoming from Hobgoblin)", "a note names who sends it")
	var bites := SkirmishScreen.join_coming([SkirmishScreen.status_row("corrupted_1", "corrupt", "", "Corrupted", col)], [SkirmishScreen.status_row("corrupted", "corrupt", "3", "Corrupted 3", col)],
		{"corrupted_1": {"stacks": 1}, "corrupted_3": {"stacks": 1}}, glyph, colour)
	assert_eq([bites.size(), str(bites[0][1]), str(bites[0][2])], [1, "3", "Corrupted 3 (+2 incoming)"], "every corrupted entry one status")
	assert_eq(UnitView.corner_text("+2"), "2", "a square chip's count wears no sign")
	assert_eq(UnitView.corner_text("-3"), "3", "of either kind")


## A swallow on its way is one chip on the machine it takes (Ryan, 2 December: "Floraison shows two
## incoming Swallowed on the target"): the wait and the Swallowed it lands as are one status.
func test_a_swallow_on_its_way_is_one_chip_on_its_machine() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1, 3)
	for k in range(2):   # never the last Frame able to act
		var m := db.make_mech("badger")
		m.die = Die.single(Face.blank())
		sk.add_mech(m)
	var flo := Foe.make("floraison", 900, 10)
	flo.actions = [{"id": "swallow", "name": "Swallow", "kind": "debuff", "effect": "swallow", "value": 2, "weight": 1, "text": ""}]
	sk.add_foes([flo])
	var s := SkirmishScreen.new()
	s.setup(sk)
	flo.action = flo.actions[0]
	flo.target = sk.mechs[0]
	s._refresh()
	var held: Array = s._mech_rows(0).filter(func(r: Array) -> bool: return str(r[0]) == SkirmishScreen.status_glyph("swallowed"))
	assert_eq(held.size(), 1, "one Swallowed chip on the machine it takes")
	if held.size() == 1:
		assert_eq([str(held[0][1]), str(held[0][4])], ["2", "preview"], "at the rounds it will be out, pulsing as coming")
	assert_false(s._mech_rows(1).any(func(r: Array) -> bool: return str(r[0]) == SkirmishScreen.status_glyph("swallowed")), "and none on the other")
	s.free()


## Corrupted entries are one chip (Ryan, 2 December: "Corrupted doesn't stack together. I get why,
## but its clutter. It should be a single stack"), their stacks together; the die marks which.
func test_corrupted_entries_are_one_chip() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 0)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	Effects.corrupt_entry(m, 0, "foe:x", 1)
	Effects.corrupt_entry(m, 1, "foe:x", 2)
	var bites: Array = s._mech_rows(0).filter(func(r: Array) -> bool: return str(r[0]) == "corrupt")
	assert_eq(bites.size(), 1, "one chip for both entries")
	if bites.size() == 1:
		assert_eq([str(bites[0][1]), str(bites[0][2])], ["3", "Corrupted 3"], "their stacks together")
	s.free()


## A Sap dragged over a foe lowers the number its intent shows while it is aimed, pulsing as a coming
## change does (Ryan, 2 December: "A sapped drag over a target doesn't change its intent number like
## it should"), and the number is the foe's own again once the die leaves it.
func test_a_sap_aimed_at_a_foe_lowers_its_intent_while_aimed() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.single(Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["sap"], "sap": 2}))
	sk.add_mech(m)
	var foe := Foe.make("revenant", 300, 10)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	foe.target = sk.mechs[0]
	s._refresh()
	var v := s._foe_view_for(foe)
	var blow := v.intent_value
	assert_false(v.intent_pending, "no die over it: its own number")
	s._drag_from = 0
	s._drag_over = foe
	s._refresh()
	v = s._foe_view_for(foe)
	assert_eq(v.intent_value, blow - 2, "the Sap over it takes its two off the blow")
	assert_true(v.intent_pending, "pulsing as the preview's")
	s._drag_from = -1
	s._drag_over = null
	s._refresh()
	v = s._foe_view_for(foe)
	assert_eq([v.intent_value, v.intent_pending], [blow, false], "and its own again once the die leaves it")
	s.free()


## A gain the die in hand brings that the round takes back shows on the gauge as both (Ryan, 20
## December: "The Storm petrel doesn't preview the shield it gains by heating"): the gauge's height on
## the spend, the shield its heat stands up, beside where the round leaves it, the foe's blow taking it.
func test_a_gauge_shows_the_shield_a_spends_heat_stands_up_though_the_round_takes_it() -> void:
	var sk := Skirmish.new(1)
	var u := Unit.mech(0, "Test", Vector2i.ZERO)
	u.shield = 4
	u.shield_max = 12
	u.hull = 24
	u.hull_max = 24
	u.heat_max = 12
	u.die = Die.single(Face.attack(2, Face.Reach.DIRECT, [], 3))
	u.grant_passive({"id": "hot_shield", "name": "Hot Shield", "description": "", "effects": [{"trigger": "on_heat_gain", "effect": "shield_per_heat", "value": 1}]})
	sk.add_mech(u)
	var foe := Foe.make("revenant", 300, 20)
	sk.add_foes([foe])
	sk.begin()
	sk.start_round()
	foe.target = sk.mechs[0]
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._refresh()
	var bars: Array = s._mech_views[0].bars
	assert_eq([int(bars[0][3]), int(bars[0][7])], [0, 4], "no die in hand: the blow takes the shield, and nothing raises it first")
	var hull_plain := int(bars[1][3])
	s._drag_from = 0
	s._drag_over = foe
	s._refresh()
	bars = s._mech_views[0].bars
	assert_eq([int(bars[0][3]), int(bars[0][7])], [0, 7], "the gun over the foe: its heat's 3 stood up, then taken")
	assert_eq(int(bars[1][3]), hull_plain + 3, "the hull keeping what that shield took")
	assert_eq([int(bars[2][3]), int(bars[2][7])], [3, 3], "and its heat on its gauge")
	s._drag_from = -1
	s._drag_over = null
	s._refresh()
	assert_eq(int(s._mech_views[0].bars[0][7]), 4, "the die off it, the gauge as it stands")
	s.free()


## A plain machine and a foe, in the player's turn, for the intent's tests: the machine's die the
## faces given, the foe's move the one given, aimed at the machine; `frames` more plain machines
## beside it and `foes` more foes, with no blow, beside the first.
func _intent_fight(faces: Array, move: Dictionary, power: int = 5, frames: int = 0, foes: int = 0) -> SkirmishScreen:
	var sk := Skirmish.new(1)
	for k in range(1 + frames):
		var u := Unit.mech(k, "Test" if k == 0 else "Other", Vector2i.ZERO)
		u.hull = 100
		u.hull_max = 100
		u.die = Die.of(faces) if k == 0 else Die.single(Face.attack(1))
		sk.add_mech(u)
	var foe := Foe.make("revenant", 300, power)
	sk.add_foes([foe])
	for k in range(foes):
		sk.add_foes([Foe.make("revenant", 300, 0)])
	sk.begin()
	sk.start_round()
	foe.actions = [move]
	foe.action = move
	foe.target = sk.mechs[0]
	sk.mechs[0].face_index = 0
	var s := SkirmishScreen.new()
	s.setup(sk)
	return s


## A Sprite's plate says the blow one strike deals as it leaves it, its hits by the strikes mark after
## it (Ryan, 10 December: "show the output from the attacker on the intent chip, going back to
## {modified base} x hits instead of total, but still using your new hits icon since the X was
## ambiguous before"), whatever the Frame it meets; its line says what its blows take off that
## Frame's shield and hull ("on the intent LINE show the resulting total on the target"), and a blow
## at every Frame one line a Frame, each its own ("That solves the 'all frames' scenario"); its hold
## reads as the plate, its hits the line under its blow as the die's are (19 December: "Make the Sprite
## readout's hits match too"), whom it is aimed at its last line (9 December: "target closes the popup
## yes").
func test_a_sprites_plate_says_its_blow_and_its_line_what_lands() -> void:
	var s := _intent_fight([Face.attack(1)], {"id": "jab", "name": "Jab", "kind": "attack", "weight": 1, "strikes": 2})
	var u: Unit = s.sk.mechs[0].unit
	var foe: Foe = s.sk.front[0]
	u.shield = 3
	u.armour = 2
	s.show_all_arrows = true
	s._refresh()
	var v := s._foe_view_for(foe)
	assert_eq([v.intent_value, v.intent_strikes], [5, 2], "one strike's 5 as it leaves the Sprite, over its two hits, whatever shield and armour it meets")
	assert_eq(v.intent_chip()[5], 2, "the plate carries the strikes for their mark")
	assert_eq(_labels_from(s, foe), ["6"], "its line what lands: the first blow's 5, the shield taking 3 and armour the 2 past it; the second meets armour alone and 3 pass")
	assert_eq(s._arrows.arrows.map(func(x: Array) -> Vector2: return x[1]), [s._arrows.get_global_transform().affine_inverse() * s._mech_views[0].bar_anchor_global()],
		"a lone line on the top centre of the Frame's gauges (24 November: \"The intents should point to the top center of the machine's health bar\")")
	s._open_pop(s._pop_for(v))
	var lines: Array = s._details_entry.lines
	var at := -1
	for k in range(lines.size()):
		if str(lines[k]["text"]).begins_with("Attack"):
			at = k
	assert_eq(str(lines[at]["text"]), "Attack 5", "its hold the plate's blow, nothing moving it")
	var hits: Dictionary = lines[at + 1]
	assert_eq(str(hits["text"]), "2 hits", "its hits the line under it")
	assert_eq((hits["marks"] as Array).map(func(m: Dictionary) -> Array: return [m["glyph"], m["ink"], m["box"]]), [[Terms.glyph("strikes"), Palette.ROLE_INTENT, false]],
		"headed by the strikes mark, bare, in the colour its plate draws it")
	assert_eq(str(lines[lines.size() - 1]["text"]), "Target: Test", "whom it is aimed at, last")
	# The only mark among the move's lines: it takes its own room, and the blow and the target keep the
	# edge rather than standing in a column of no marks.
	var x := {}
	for w in s._details_entry._words:
		if str(w["text"]) in ["Attack", "2", "Target:"] and not x.has(str(w["text"])):
			x[str(w["text"])] = (w["at"] as Vector2).x
	assert_eq([x.get("Attack", -1.0), x.get("2", -1.0), x.get("Target:", -1.0)], [0.0, EntryReadout.mark_indent(1), 0.0], "the blow and the target at the edge, the hits' words past their mark")
	s.free()
	var all := _intent_fight([Face.attack(1)], {"id": "rake", "name": "Rake", "kind": "attack", "weight": 1, "keywords": ["all"]}, 5, 1)
	var first: Unit = all.sk.mechs[0].unit
	first.shield = 3
	first.armour = 2
	all.show_all_arrows = true
	all._refresh()
	var raker: Foe = all.sk.front[0]
	assert_eq(all._foe_view_for(raker).intent_value, 5, "a blow at every Frame: its plate the one blow")
	var dealt: Dictionary = all._round["foes"][raker]["dealt"]
	assert_eq(dealt, {0: 3, 1: 5}, "the first's shield takes 3 and armour the 2 past it; the second has neither")
	assert_eq(_labels_from(all, raker), ["3", "5"], "a line a Frame, each carrying its own")
	all.free()


## A move with no blow at every Frame draws a line to each Frame it reaches, as a blow at every Frame
## does (Ryan, 20 December: "Yes, it should draw to everything, just like an attack all does"), each
## with no number, since it deals no damage, and shown when asked, as every line is. Neither draws one
## to a Swallowed Frame, out of the fight.
func test_a_move_with_no_blow_at_every_frame_draws_a_line_to_each() -> void:
	var s := _intent_fight([Face.attack(1)], {"id": "test_scream", "name": "Test Scream", "kind": "debuff", "effect": "sap_all", "value": 1, "weight": 1, "text": ""}, 5, 2)
	var screamer: Foe = s.sk.front[0]
	screamer.target = null
	s._refresh()
	assert_eq(_arrows_from(s, screamer), 0, "no line unasked")
	s.show_all_arrows = true
	s._refresh()
	assert_eq(_arrows_from(s, screamer), 3, "the eye on: a line to each of the three Frames")
	assert_eq(_labels_from(s, screamer), [], "none with a number")
	Effects.lay_timer(s.sk.mechs[2].unit, Effects.STATUS["swallowed"], "test", 2)
	s._refresh()
	assert_eq(_arrows_from(s, screamer), 2, "none to a Swallowed Frame")
	var rake := {"id": "rake", "name": "Rake", "kind": "attack", "weight": 1, "keywords": ["all"]}
	screamer.actions = [rake]
	screamer.action = rake
	s._refresh()
	assert_eq(_arrows_from(s, screamer), 2, "and a blow at every Frame passes it by too")
	assert_eq(_labels_from(s, screamer), ["5", "5"], "its two lines each carrying what lands")
	s.free()


## The lines onto one Frame stand apart along the top of its gauges in the order their blows land, so
## the results they carry never stack, each blow meeting what the blows before it left; and a result
## the die in hand changes shows unasked, pulsing, on the line's own place (Ryan, 9 December: "I would
## like all changes to show when hovering"; 10 December: "on the intent LINE show the resulting total
## on the target").
func test_the_lines_on_one_frame_stand_apart_each_with_what_lands() -> void:
	var sap := Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "keywords": ["sap"], "sap": 2})
	var s := _intent_fight([sap], {"id": "jab", "name": "Jab", "kind": "attack", "weight": 1}, 5, 0, 1)
	var u: Unit = s.sk.mechs[0].unit
	u.shield_max = 3
	u.shield = 3
	var a: Foe = s.sk.front[0]
	var b: Foe = s.sk.front[1]
	b.attack = 4
	b.actions = [{"id": "jab", "name": "Jab", "kind": "attack", "weight": 1}]
	b.action = b.actions[0]
	b.target = s.sk.mechs[0]
	s.show_all_arrows = true
	s._refresh()
	assert_eq([_labels_from(s, a), _labels_from(s, b)], [["5"], ["4"]], "the first takes the shield's 3 and 2 of hull; the second meets no shield")
	var inv := s._arrows.get_global_transform().affine_inverse()
	var ends := s._arrows.arrows.map(func(x: Array) -> Vector2: return x[1])
	assert_eq(ends, [inv * s._mech_views[0].bar_anchor_at(0.25), inv * s._mech_views[0].bar_anchor_at(0.75)], "apart along its gauges, the first to strike on the left")
	s.show_all_arrows = false
	s._drag_from = 0
	s._drag_over = a
	s._refresh(false)
	assert_eq([_labels_from(s, a), _labels_from(s, b)], [["3"], ["4"]], "the Sap over the first: the shield taking all its 3; the second's 4 unchanged, shown as every number is")
	assert_eq(s._arrows.arrows.size(), 1, "the first's line alone shown unasked, the one the die changes")
	assert_true(bool(_plates_from(s, a)[0][4]) and not bool(_plates_from(s, b)[0][4]), "its number pulsing as the preview's, the other still")
	assert_true(s._arrows.is_processing(), "drawn every frame while it pulses")
	assert_eq(s._arrows.arrows[0][1], inv * s._mech_views[0].bar_anchor_at(0.25), "in its own place, whichever lines show")
	s._drag_from = -1
	s._drag_over = null
	s._refresh(false)
	assert_true(s._arrows.arrows.is_empty(), "the die gone, nothing open and the eye off: no line")
	assert_eq([_labels_from(s, a), _labels_from(s, b)], [["5"], ["4"]], "and every number still showing (Ryan, 10 December: \"Is there a case to be made for always displaying them even if no lines?\")")
	assert_false(s._arrows.is_processing(), "drawn once, nothing crawling or pulsing")
	s.free()


## Past four results on one Frame, a row a rank, the back rank's over the front's, each row left to right
## as its Sprites stand, so a number's place says whose it is with no line drawn (Ryan, 10 December: "the
## worst case scenario is 8 numbers of 2 digits. I think it's reasonable to do two rows of 4, if we have
## the height"); four or fewer stand in one row whatever their ranks, and a row of four two-digit
## numbers keeps within the Frame's own pitch.
func test_past_four_results_on_a_frame_stand_in_a_row_a_rank() -> void:
	var sk := Skirmish.new(1)
	for k in range(2):
		var u := Unit.mech(k, "Test", Vector2i.ZERO)
		u.hull = 900
		u.hull_max = 900
		u.die = Die.single(Face.attack(1))
		sk.add_mech(u)
	for k in range(8):
		var f := Foe.make("revenant", 300, 1)
		f.prefers_back = k >= 4
		sk.add_foes([f])
	sk.begin()
	sk.start_round()
	var s := SkirmishScreen.new()
	s.setup(sk)
	var foes: Array = s.sk.field_foes()
	assert_eq(foes.size(), 8, "eight Sprites on the field")
	var k := 0
	for f in foes:
		f.attack = 11 + k
		f.actions = [{"id": "jab", "name": "Jab", "kind": "attack", "weight": 1}]
		f.action = f.actions[0]
		f.target = s.sk.mechs[0]
		k += 1
	s.show_all_arrows = false
	s._refresh()
	assert_true(s._arrows.arrows.is_empty(), "no line asked for")
	var plates: Array = s._arrows.plates
	assert_eq(plates.size(), 8, "and every Sprite's result on the Frame all the same")
	assert_true(plates.all(func(p: Array) -> bool: return str(p[1]).length() == 2), "each of two digits")
	var inv := s._arrows.get_global_transform().affine_inverse()
	var top: float = (inv * s._mech_views[0].bar_anchor_at(0.0)).y
	var rank_of := func(p: Array) -> int:
		for f in foes:
			if (p[5] as Vector2).is_equal_approx(inv * s._foe_view_for(f).intent_anchor_global()):
				return (f as Foe).rank
		return -1
	for r in [0, 1]:
		var row := plates.filter(func(p: Array) -> bool: return is_equal_approx((p[0] as Vector2).y, ArrowLayer.plate_y(top, r)))
		assert_eq(row.size(), 4, "row %d holds four" % r)
		assert_true(row.all(func(p: Array) -> bool: return rank_of.call(p) == r), "the %s rank's" % ["front", "back"][r])
		row.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).x < (b[0] as Vector2).x)
		for i in range(1, row.size()):
			assert_true((row[i][5] as Vector2).x >= (row[i - 1][5] as Vector2).x, "left to right as their Sprites stand")
			var apart: float = (row[i][0] as Vector2).x - (row[i - 1][0] as Vector2).x
			assert_true(apart >= (ArrowLayer.plate_width(str(row[i][1])) + ArrowLayer.plate_width(str(row[i - 1][1]))) * 0.5 + ArrowLayer.PLATE_GAP - 0.01, "never touching")
		var span: float = (row[3][0] as Vector2).x - (row[0][0] as Vector2).x + ArrowLayer.plate_width(str(row[0][1])) * 0.5 + ArrowLayer.plate_width(str(row[3][1])) * 0.5
		assert_true(span <= SkirmishScreen.PITCH, "four of two digits within a Frame's pitch: %.1f" % span)
	for f in [s.sk.front[2], s.sk.front[3], s.sk.back[2], s.sk.back[3]]:
		(f as Foe).target = s.sk.mechs[1]
	s._refresh()
	var between: float = ((inv * s._mech_views[0].bar_anchor_global()).x + (inv * s._mech_views[1].bar_anchor_global()).x) * 0.5
	var on_first := s._arrows.plates.filter(func(p: Array) -> bool: return (p[0] as Vector2).x < between)
	assert_eq(on_first.size(), 4, "four on the first Frame")
	assert_true(on_first.all(func(p: Array) -> bool: return is_equal_approx((p[0] as Vector2).y, ArrowLayer.plate_y(top, 0))), "in one row, the ranks mixed")
	var twins: Array = []   # a twin slot's pair counts two: six in the front rank, two behind
	for n in range(8):
		twins.append({"from": Vector2(n * 10.0, 0.0), "rank": 0 if n < 6 else 1, "label": "12"})
	s._lay_plates(twins, s._mech_views[0], inv)
	var row_of := func(l: Dictionary) -> int: return roundi((ArrowLayer.plate_y(top, 0) - (l["at"] as Vector2).y) / (ArrowLayer.LABEL_H + ArrowLayer.PLATE_GAP))
	assert_eq(twins.map(row_of), [0, 0, 0, 0, 1, 1, 2, 2], "a rank past four runs on in a row over it, the back rank's over both")
	assert_true(twins.slice(0, 4).all(func(l: Dictionary) -> bool: return (l["to"] as Vector2).is_equal_approx(Vector2((l["at"] as Vector2).x, top))), "the bottom row's lines ending on the gauges' top under their numbers")
	assert_true(twins.slice(4).all(func(l: Dictionary) -> bool: return l["to"] == l["at"]), "a line higher up in its own")
	s.free()


## The die prints one strike's blow from its machine, its hits by the strikes mark (Ryan, 10 December:
## "It shows the attacker output when not held"); held over a Sprite, what its spend takes off it, the
## strikes mark dropped ("When hovered over a target, the die should drop the hits marker and show the
## total damage on the die. We can't put it on the tether because the thumb will cover it"): a
## Shocked double on its first strike, a Barrier taking a blow whole (9 December: "dragging over a
## sprite should 100% show barrier and shocked"); and the Sprite's chips its blow reads pulse while it
## is held there ("when hovering a Sprite with buffs or debuffs that affect incoming damage, like
## armour, brittle, shock, etc, those should pulse").
func test_the_die_prints_its_blow_and_over_a_sprite_what_its_spend_takes() -> void:
	var gun := Face.attack(3)
	gun.strikes = 2
	var s := _intent_fight([gun], {"id": "jab", "name": "Jab", "kind": "attack", "weight": 1}, 0, 0, 1)
	var foe: Foe = s.sk.front[0]
	var other: Foe = s.sk.front[1]
	s._refresh()
	assert_eq([s._dice[0].shown_number, s._dice[0].total_shown], ["3", false], "in hand, one strike's 3, its two hits by the strikes mark")
	Effects.stack(foe, Effects.STATUS["shocked"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	s._drag_from = 0
	s._drag_over = foe
	s._refresh(false)
	assert_eq([s._dice[0].shown_number, s._dice[0].total_shown], ["9", true], "over a Shocked Sprite, the total: its first strike doubled, 6, then 3, the strikes mark dropped")
	assert_true(s._foe_view_for(foe).reading.has(SkirmishScreen.status_glyph("shocked")), "its Shocked chip pulsing")
	assert_true(s._foe_view_for(other).reading.is_empty(), "nothing on a Sprite it is not over")
	Effects.remove(foe, "shocked")
	Effects.stack(foe, Effects.STATUS["barrier"], Effects.SKIRMISH, "foe", 1, Effects.DECAY_ROUND)
	s._refresh(false)
	assert_eq([s._dice[0].shown_number, s._dice[0].total_shown], ["3", true], "over a Barrier, its first strike taken whole")
	assert_true(s._foe_view_for(foe).reading.has(SkirmishScreen.status_glyph("barrier")), "its Barrier pulsing")
	s._drag_from = -1
	s._drag_over = null
	s._refresh(false)
	assert_eq([s._dice[0].shown_number, s._dice[0].total_shown], ["3", false], "out of the hand, one strike's blow again")
	assert_true(s._foe_view_for(foe).reading.is_empty(), "and nothing pulses")
	s.free()


## Every change the die in hand makes to a Sprite's intent shows on its plate (Ryan, 9 December: "I
## would like all changes to show when hovering"): a stun's lost turn strikes the plate through over
## the blow it would have dealt, a Disrupt's switch shows the move it would make in its place, each
## pulsing as the preview's.
func test_the_die_in_hand_shows_a_lost_turn_and_a_switched_move_on_the_plate() -> void:
	var stun := Face.attack(0, Face.Reach.DIRECT, [Face.Keyword.SUPPRESS])
	var turn := Face.attack(0, Face.Reach.DIRECT, [Face.Keyword.DISRUPT])
	var s := _intent_fight([stun, turn], {"id": "jab", "name": "Jab", "kind": "attack", "weight": 1})
	var foe: Foe = s.sk.front[0]
	foe.actions.append({"id": "withdraw", "name": "Withdraw", "kind": "defend", "effect": "brace", "value": 3, "weight": 1})
	s._refresh()
	var v := s._foe_view_for(foe)
	var blow := v.intent_value
	assert_true(blow > 0 and not v.intent_pending and not v.intent_lost, "no die over it: its own plate")
	s._drag_from = 0
	s._drag_over = foe
	s._refresh(false)
	v = s._foe_view_for(foe)
	assert_true(v.intent_pending and v.intent_lost, "the stun over it: the turn it takes strikes the plate through, pulsing")
	assert_eq([v.intent_kind, v.intent_value], ["attack", blow], "over the blow it would have dealt")
	assert_true(v.intent_chip()[6], "the plate drawn struck")
	s.sk.mechs[0].face_index = 1
	s._refresh(false)
	v = s._foe_view_for(foe)
	assert_true(v.intent_pending and not v.intent_lost, "a Disrupt over it: its plate pulsing")
	assert_eq([v.intent_kind, v.intent_value], ["defend", 3], "the move it would make in its place")
	s._drag_from = -1
	s._drag_over = null
	s._refresh(false)
	v = s._foe_view_for(foe)
	assert_eq([v.intent_kind, v.intent_value, v.intent_pending], ["attack", blow, false], "and its own once the die leaves it")
	s.free()


## A foe the die in hand sends to another Frame shows where its blow lands now, unasked (Ryan, 9
## December: "I would like all changes to show when hovering"): a spend whose heat will burn its own
## Frame out as the turn ends sends the foe on it to the next, its arrow there drawn dashed beside its
## own, with no arrow asked for.
func test_a_foe_the_die_in_hand_sends_elsewhere_shows_its_new_arrow() -> void:
	var hot := Face.attack(1, Face.Reach.DIRECT, [], 100)   # 40 past a plain machine's 60
	var s := _intent_fight([hot], {"id": "jab", "name": "Jab", "kind": "attack", "weight": 1}, 5, 1)
	var u: Unit = s.sk.mechs[0].unit
	u.hull = 2
	var foe: Foe = s.sk.front[0]
	s.show_all_arrows = false
	s._refresh()
	assert_eq(_arrows_from(s, foe), 0, "no die in hand and nothing open: no arrow")
	assert_eq(_labels_from(s, foe), [str(s._round["foes"][foe]["dealt"][0])], "its result on its pick all the same")
	s._drag_from = 0
	s._drag_over = foe
	s._refresh(false)
	assert_true(bool(s._round["mechs"][0]["destroyed"]), "the spend's burn fells its own Frame as the turn ends")
	assert_eq(s._round["foes"][foe]["struck"], [1], "and the foe's blow lands on the other")
	assert_eq(_arrows_from(s, foe), 2, "its arrows shown unasked: its own pick, and the Frame it lands on")
	assert_true(s._arrows.arrows.any(func(a) -> bool: return a.size() > 3 and bool(a[3])), "that one dashed")
	var lands := int(s._round["foes"][foe]["dealt"][1])
	assert_true(lands > 0, "its blow takes something off the other")
	assert_eq(_labels_from(s, foe), [str(lands)], "its own pick, which falls first, carries no number; the Frame it lands on what its blow takes there")
	s.free()


## The Sprite a weapon or a debuff in hand is held over shows every line of its intent, whatever the
## die changes (Ryan, 19 December: "When I hover a sprite that's a valid target with a weapon or
## debuff, I want to see all its intent lines. Right now only a lure does that"): a blow at every
## Frame a line to each, a move on one of its own its line to its pick; another Sprite's lines stay
## hidden, and a die over a Frame shows none.
func test_a_sprite_held_over_shows_every_line_of_its_intent() -> void:
	var tag := Face.from_dict({"kind": "attack", "reach": "direct", "power": 0, "keywords": ["brittle"], "brittle": 1})
	var s := _intent_fight([Face.attack(1), tag], {"id": "rake", "name": "Rake", "kind": "attack", "weight": 1, "keywords": ["all"]}, 5, 1, 1)
	var a: Foe = s.sk.front[0]
	var b: Foe = s.sk.front[1]
	b.attack = 4
	b.actions = [{"id": "jab", "name": "Jab", "kind": "attack", "weight": 1}]
	b.action = b.actions[0]
	b.target = s.sk.mechs[1]
	s.show_all_arrows = false
	s._refresh()
	assert_true(s._arrows.arrows.is_empty(), "nothing in hand, nothing open and the eye off: no line")
	s._drag_from = 0
	s._drag_over = a
	s._refresh(false)
	assert_true(_plates_from(s, a).all(func(p: Array) -> bool: return not bool(p[4])), "the weapon's 1 changes none of its results")
	assert_eq(_arrows_from(s, a), 2, "held over with a weapon, its line to each Frame its blow reaches")
	assert_eq(_arrows_from(s, b), 0, "the other Sprite's stays hidden")
	s._drag_over = b
	s._refresh(false)
	assert_eq([_arrows_from(s, a), _arrows_from(s, b)], [0, 1], "held over the other, its line alone")
	s.sk.mechs[0].face_index = 1
	s._drag_over = a
	s._refresh(false)
	assert_true(s._held_over_foe() == a and s.sk.spend_face(s.sk.mechs[0]).is_debuff(), "a debuff in hand, held over the first")
	assert_eq([_arrows_from(s, a), _arrows_from(s, b)], [2, 0], "the same lines")
	s._drag_over = s.sk.mechs[1]
	s._refresh(false)
	assert_true(s._held_over_foe() == null and s._arrows.arrows.is_empty(), "over a Frame: no Sprite's lines")
	s.sk.mechs[0].die = Die.of([Face.attack(1), tag, Face.from_dict({"kind": "attack", "reach": "direct", "power": 2, "lights": true})])
	s.sk.mechs[0].face_index = 2
	s._drag_over = Vector2i(a.rank, a.column)
	assert_eq(s._held_over_foe(), a, "lights aimed at a Sprite's slot: the Sprite standing there")
	s._drag_over = Vector2i(1, a.column)
	assert_eq(s._held_over_foe(), null, "an empty slot: none")
	s.sk.mechs[0].face_index = 1
	# A move on one of its own: its line to its pick.
	b.actions = [{"id": "cure", "name": "Cure", "kind": "defend", "effect": "heal", "value": 3, "weight": 1, "text": ""}]
	b.action = b.actions[0]
	b.ally_pick = a
	s._drag_over = b
	s._refresh(false)
	var inv := s._arrows.get_global_transform().affine_inverse()
	var line := [inv * s._foe_view_for(b).intent_anchor_global(), inv * s._foe_view_for(a).bar_anchor_global()]
	assert_true(s._arrows.arrows.any(func(x: Array) -> bool: return x[0] == line[0] and x[1] == line[1]), "held over the healer: its line to the one it heals")
	s._drag_over = a
	s._refresh(false)
	assert_false(s._arrows.arrows.any(func(x: Array) -> bool: return x[0] == line[0] and x[1] == line[1]), "held over the one it heals: the healer's line is the healer's, hidden")
	s._drag_from = -1
	s._drag_over = null
	s._refresh(false)
	assert_true(s._arrows.arrows.is_empty(), "the die gone: no line")
	s.free()


## The die's view shows each entry as the fight has it (Ryan, 2 December: "showing the faces AS THEY
## ARE NOW ... applying empowered, sapped, and other effects", and "the affected faces"): an Empowered
## machine's weapons at their lifted blows, read against the pieces as built, and a corrupted entry
## with its corruption a line at its head and a mark on its tile.
func test_the_die_view_shows_each_entry_as_the_fight_has_it() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.die = Die.of([Face.attack(5, Face.Reach.DIRECT), Face.attack(3, Face.Reach.DIRECT)])
	sk.add_mech(m)
	sk.add_foes([Foe.make("revenant", 300, 0)])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var ms: Skirmish.MechState = sk.mechs[0]
	Effects.stack(m, Effects.STATUS["overcharged"], Effects.SKIRMISH, "test", 2)
	Effects.corrupt_entry(m, 1, "foe:x", 2)
	var live := s._live_faces(ms)
	var shown := s._shown_faces(ms)
	assert_eq(int(live[0]["shown"]), sk.shown_number(ms, shown[0]), "each weapon at the blow it would deal now")
	assert_true(int(live[0]["shown"]) > 5 and int(live[1]["shown"]) > 3, "lifted by its Empowered")
	assert_eq(str(live[0]["number"]), str(live[0]["shown"]), "its tile prints it")
	assert_eq([int(live[0]["corrupted"]), int(live[1]["corrupted"])], [0, 2], "the corrupted entry's stacks for its tile")
	var lit := EntryReadout.codex_lines(shown[0], db, [], live[0])
	assert_ne(str(lit), str(EntryReadout.codex_lines(shown[0], db)), "its row says the lifted number, the codex's the piece's own")
	var bitten := EntryReadout.codex_lines(shown[1], db, [], live[1])
	assert_true(bitten.size() > 1 and str(bitten[1].get("text", "")).begins_with("Corrupted 2"), "the corruption a line under its name")
	s._open_die_view(0)
	assert_true(s._codex.is_open(), "the double-tap's view opens")
	s.free()


## A status says what it is (Ryan, 9 November: "Buffs and debuffs ... need to be clearly labeled as
## such, so that it's clear what gets purged"): its row's line begins Buff or Debuff and its chip
## carries the word for its mark; an ability keeps its own.
func test_a_status_row_says_buff_or_debuff_and_its_chip_carries_it() -> void:
	var buff := SkirmishScreen.status_row("overcharged", "overcharge", "2", "Empowered 2", Palette.HEAT)
	assert_eq(str(buff[2]), "Empowered 2", "a buff's line")
	assert_eq(str(buff[5]), "buff", "and its chip's mark")
	var debuff := SkirmishScreen.status_row("ablating", "ablate", "2", "Ablate 2", Palette.HEAT)
	assert_eq(str(debuff[2]), "Ablate 2", "a debuff's line")
	assert_eq(str(debuff[5]), "debuff", "and its chip's mark")
	var plain := SkirmishScreen.status_row("no_such_status", "rapid", "", "Neither", Palette.INK)
	assert_eq([str(plain[2]), str(plain[5])], ["Neither", ""], "one that is neither keeps its words and wears no mark")
	var s := _screen()
	var m: Unit = s.sk.mechs[0].unit
	Effects.grant_buff(m, "overcharged", 2, "buff", s.sk.round)
	s._refresh()
	var v: UnitView = s._mech_views[0]
	assert_true(v.statuses.any(func(st: Array) -> bool: return st.size() >= 5 and str(st[4]) == "buff"), "the machine's view carries the buff's mark")
	s.free()


## REBOOT's word (the Whip Scorpion's Death Ray, Ryan, 23 November: "Reboot is replaced with
## "Death Ray" when holding its die"; "Holding the death ray changes reboot to "Cancel," and cancelling
## returns the die to what it was before"): REBOOT with no die in hand or another machine's, the
## piece's word with the die of a machine whose reboot fires one, CANCEL while the piece is up; a
## drop on it brings the piece up and a drop again stands it down, the die back as it was, nothing
## vented. Synthetic passive.
func test_reboot_wears_the_pieces_word_and_cancel_while_it_is_up() -> void:
	var s := _screen(5)
	var ms: Skirmish.MechState = s.sk.mechs[0]
	var ray := Face.attack(4, Face.Reach.DIRECT)
	ray.component = "test_ray"
	ms.unit.die.faces.append(ray)
	ms.unit.grant_passive({"id": "rayed", "name": "Rayed", "description": "", "effects": [{"trigger": "static", "effect": "reboot_piece", "piece": "test_ray", "label": "Death Ray"}]})
	ms.face_index = 0
	assert_eq(SkirmishScreen.reboot_word(null), "REBOOT", "no die in hand")
	assert_eq(SkirmishScreen.reboot_word(s.sk.mechs[1]), "REBOOT", "another machine's die")
	assert_eq(SkirmishScreen.reboot_word(ms), "DEATH RAY", "its die in hand: the piece's word")
	# The control itself wears the word, not the function alone (the second mechanics audit,
	# 24 December: a second write put REBOOT back over it for every machine but a burrower).
	s._drag_from = 0
	s._dress_reboot()
	assert_eq(s._reboot_btn.text, "DEATH RAY", "and the control reads it with that die in hand")
	s._drag_from = 1
	s._dress_reboot()
	assert_eq(s._reboot_btn.text, "REBOOT", "REBOOT with another machine's")
	s._drag_from = -1
	var heat := ms.heat
	assert_true(s._do_reboot(0), "its die dropped on the control")
	assert_eq(ms.face().component, "test_ray", "the piece is up")
	assert_false(ms.rebooting, "and nothing vented")
	assert_eq(SkirmishScreen.reboot_word(ms), "CANCEL", "the control offers to stand it down")
	s._drag_from = 0
	s._dress_reboot()
	assert_eq(s._reboot_btn.text, "CANCEL", "and reads CANCEL with the die in hand again")
	s._drag_from = -1
	s._dress_reboot()
	assert_eq(s._reboot_btn.text, "REBOOT", "REBOOT at rest")
	assert_true(s._do_reboot(0), "dropped again")
	assert_eq([ms.face_index, ms.ray_from, ms.heat], [0, -1, heat], "the die shows what it did")
	# Held over REBOOT, the die shows what the drop brings up, at its number; over CANCEL, what it
	# goes back to.
	s._drag_from = 0
	s._reboot_hover = true
	s._refresh(false)
	assert_eq(s._dice[0].face.component, "test_ray", "over REBOOT the die shows the piece")
	assert_eq(s._dice[0].shown_number, s.sk.shown_number_text(ms, s.sk.shown_face(ms, ray, null), null), "at the number it would fire for now")
	s._reboot_hover = false
	assert_true(s._do_reboot(0), "brought up")
	s._reboot_hover = true
	s._refresh(false)
	assert_eq(s._dice[0].face, ms.die.faces[0], "over CANCEL, the entry it goes back to")
	s._drag_from = -1
	s._reboot_hover = false
	s.free()


## A burrower's die in hand burrows on the control (Ryan, 16 November: "Instead of Reboot, it
## Burrows"): the one word, asked in the one place the control's word is. Synthetic passive.
func test_reboot_reads_burrow_with_a_burrowers_die_in_hand() -> void:
	var s := _screen(5)
	var ms: Skirmish.MechState = s.sk.mechs[0]
	ms.unit.grant_passive({"id": "digs", "name": "Digs", "description": "", "effects": [{"trigger": "static", "effect": "burrow", "piece": "test_drill"}]})
	assert_eq(SkirmishScreen.reboot_word(ms), "BURROW", "its die in hand: it burrows there")
	assert_eq(SkirmishScreen.reboot_word(s.sk.mechs[1]), "REBOOT", "another machine's reboots")
	s._drag_from = 0
	s._dress_reboot()
	assert_eq(s._reboot_btn.text, "BURROW", "and the control says so")
	s._drag_from = -1
	s._dress_reboot()
	assert_eq(s._reboot_btn.text, "REBOOT", "REBOOT at rest")
	s.free()


## Sapped wears a chip of its own on the foe (11 November): the blade and the arrow down, its
## stacks as the blow it takes off.
func test_a_sapped_foe_wears_its_chip() -> void:
	var s := _screen(5)
	var foe: Foe = s.sk.front[0]
	s.sk._close_lays(_lays_of(s.sk, foe, "sapped", 2))
	var found := false
	for r in s._foe_rows(foe):
		if r is Array and r.size() >= 3 and str(r[0]) == "sap" and str(r[1]) == "-2":
			found = true
	assert_true(found, "the chip: the sap glyph and -2")
	s.free()


## Every status the team lays on a foe wears its chip there, on its term's mark, and the same mark
## on its way (22 November: the Echidna's needles were laid on every foe its Howitzer hit and worn
## by none, its chip never written, and on its way a needle, a Pin, a Sear and the Mole's drill
## each wore a star). A status the chips forget fails here, not on the phone.
func test_every_status_the_team_lays_wears_its_chip_on_its_terms_mark() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	sk.add_mech(db.make_mech("badger"))
	var foe := Foe.make("revenant", 300, 10)
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	for id in Effects.TEAM_MARKS:
		foe.modifiers.clear()
		Effects.stack(foe, Effects.STATUS[id], Effects.SKIRMISH, "mech", 2, Effects.DECAY_NONE)
		var mark := Terms.glyph(Terms.of_status(id))
		assert_false(mark.is_empty(), "%s is a term with a mark" % id)
		var worn: Array = s._foe_rows(foe).filter(func(r) -> bool: return str(r[0]) == mark and (r.size() < 5 or str(r[4]) != "preview"))
		assert_eq(worn.size(), 1, "a foe carrying %s wears its chip, on its term's mark" % id)
		var coming: Array = SkirmishScreen._coming_rows({id: {"stacks": 1, "name": str(Effects.status_name(id))}}, [], func(i: String) -> String: return SkirmishScreen._foe_glyph(i), func(i: String) -> Color: return SkirmishScreen._foe_chip_colour(i))
		assert_eq(str(coming[0][0]), mark, "and %s on its way wears the same mark" % id)
	s.free()


## The Howitzer's case (Ryan, 22 November: "Echidna howitzer didn't apply needle to all foes hit,
## just the target ... Or it did but it doesn't show it, actually"): a Spread and Penetrate strike
## from a machine whose passive lays a needle on every foe it reaches shows a needle's chip on all
## four, each counting toward the stacks its rule fires them at. The passive is the test's.
func test_a_spread_strike_shows_its_needles_on_every_foe_it_reached() -> void:
	var u := Unit.mech(0, "Needler", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	var gun := Face.attack(4, Face.Reach.INDIRECT, [Face.Keyword.CLEAVE, Face.Keyword.PENETRATE])
	gun.cleave = 1
	gun.penetrate = 1
	u.die = Die.single(gun)
	u.grant_passive({"id": "test_needles", "name": "Test Needles", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "lay_status", "value": "sonic_needle", "stacks": 1},
		{"trigger": "static", "effect": "needles", "status": "sonic_needle", "at": 3, "chain": 2}]})
	var sk := Skirmish.new(1, 3)
	sk.add_mech(u)
	var foes: Array = []
	for i in range(6):
		foes.append(Foe.make("revenant", 30, 0, i >= 3))
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_true(sk.assign(0, sk.front[1]), "the gun at the front rank's middle foe")
	var shown := 0
	for f in sk.field_foes():
		var laid := Effects.stacks_of(f, "sonic_needle")
		var chips: Array = s._foe_rows(f).filter(func(r) -> bool: return str(r[0]) == Terms.glyph("sonic_needle"))
		assert_eq(chips.size(), 1 if laid > 0 else 0, "a foe wears the needle's chip exactly when it carries a needle")
		if laid > 0 and chips.size() == 1:
			shown += 1
			assert_eq(str(chips[0][1]), "1/3", "its chip counts the stack toward the three that fire it")
			assert_eq(str(chips[0][2]), "Sonic Needle 1 of 3", "and its readout names it with them, a debuff")
	assert_eq(shown, 4, "the target, the two beside it and the one behind it each show theirs")
	s.free()


## The spines in the needle's lay on the screen (Ryan, 2 December: "is there a way to actually
## incorporate the spines into when it applies Sonic Needle"): a spend's needles land on beats of
## their own after its strikes, the second quick on the first's heels, and none is a strike, so the
## machine fires its own strikes alone; nor is a Chain's ping, which was counted as one from the day
## Chain became a ping (24 November) to 2 December, a shot past the weapon's own. The needled
## Sprite's chip shows what it had until a needle lands, then steps. The passive is the test's.
func test_a_spends_needles_and_a_chains_ping_land_after_its_strikes_and_fire_no_shot() -> void:
	var u := Unit.mech(0, "Needler", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.hull = 100
	u.hull_max = 100
	var twin := Face.attack(1, Face.Reach.DIRECT)
	twin.strikes = 2
	u.die = Die.single(twin)
	u.grant_passive({"id": "test_needles", "name": "Test Needles", "description": "", "effects": [
		{"trigger": "on_attack", "effect": "lay_status", "value": "sonic_needle", "stacks": 1},
		{"trigger": "static", "effect": "needles", "status": "sonic_needle", "at": 3, "chain": 2}]})
	var sk := Skirmish.new(1, 2)
	sk.add_mech(u)
	var foe := Foe.make("revenant", 30, 0)
	sk.add_foes([foe])
	sk.begin()
	sk.start_round()
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_true(s._use_die(0, foe), "two strikes, a needle each")
	var blows: Array = sk.spend_blows
	var kinds: Array = blows.map(func(x: Dictionary) -> String: return "%s@%d" % [str(x["kind"]), int(x["strike"])])
	assert_eq(kinds, ["strike@0", "strike@1", "needle@2", "needle@3"], "the strikes, then the needles on beats of their own")
	assert_eq(SkirmishScreen._strikes_of(blows), 2, "two strikes: the needles fire no shot")
	var beats := SkirmishScreen._beats(blows)
	assert_eq(beats.size(), 5, "every beat a blow landed on, and one past the last: %s" % str(beats))
	if beats.size() == 5:
		assert_true(is_equal_approx(beats[2] - beats[1], SkirmishScreen.NEEDLE_AFTER), "the first needle its own beat past the last strike: %s" % str(beats))
		assert_true(is_equal_approx(beats[3] - beats[2], SkirmishScreen.NEEDLE_GAP), "the second quick on its heels: %s" % str(beats))
	var chip := func() -> String:
		var rows: Array = s._foe_rows(foe).filter(func(r) -> bool: return str(r[0]) == Terms.glyph("sonic_needle"))
		return str(rows[0][1]) if not rows.is_empty() else ""
	s._shown_needles[foe] = 1
	assert_eq(chip.call(), "1/3", "held, the chip shows what the needles have not yet brought")
	if blows.size() == 4:
		s._land_spend_blow(blows[3], 0)
	assert_eq(chip.call(), "2/3", "a needle landing steps it to the stacks it brought")
	s._release_blows()
	assert_true(s._shown_needles.is_empty(), "let go once the blows have landed")
	assert_eq(chip.call(), "2/3", "the chip reads the fight")
	s.free()
	var db := ContentDB.load_default()
	var sk2 := Skirmish.new(1, 2)
	var m := db.make_mech("badger")
	var arc := Face.attack(3, Face.Reach.DIRECT, [Face.Keyword.CHAIN])
	arc.chain = 2
	m.die = Die.single(arc)
	sk2.add_mech(m)
	var a := Foe.make("revenant", 30, 1)
	var b := Foe.make("revenant", 30, 1)
	sk2.add_foes([a, b])
	Effects.stack(b, Effects.STATUS["shocked"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	var s2 := SkirmishScreen.new()
	s2.setup(sk2)
	assert_true(s2._use_die(0, a), "the Chain gun at the first foe")
	assert_true(sk2.spend_blows.any(func(x: Dictionary) -> bool: return str(x["kind"]) == "chain" and x["foe"] == b), "its ping on the Shocked one: %s" % str(sk2.spend_blows))
	assert_eq(SkirmishScreen._strikes_of(sk2.spend_blows), 1, "one strike: the ping is no shot of the gun's")
	s2.free()


## The offhand's form shows on the weapons it rides, never on its machine (Ryan, 22 November: "it's
## ability does not need to appear as a chip on the unit. The ability should appear as a chip on
## its die faces"; 2 December: "The weapons should still show the offhand effect on them, since the
## passive is worded as 'weapons gain.' It was just the actual Offhand keyword that was
## redundant"): a star on a weapon's rail and the held die's line naming the form, on weapons
## alone; no term names the offhand, and a tap on a form's name opens its line. On a synthetic passive.
func test_an_offhand_shows_on_its_weapons_never_its_machine_and_each_forms_name_taps_open_its_line() -> void:
	var forms := [
		{"trigger": "static", "effect": "offhand", "id": "glimmer_rifle", "slot": "rifle", "name": "Glimmer Rifle", "description": "To the right for 2.",
			"riders": [{"trigger": "static", "effect": "side_strike", "value": 2}]},
		{"trigger": "static", "effect": "offhand", "id": "glimmer_sword", "slot": "sword", "name": "Glimmer Sword", "description": "Again for half.",
			"riders": [{"trigger": "static", "effect": "strike_again", "value": 50}]},
		{"trigger": "static", "effect": "offhand", "id": "glimmer_kite", "slot": "shield", "name": "Glimmer Kite", "description": "Armoured 2.",
			"riders": [{"trigger": "static", "effect": "self_status", "status": "braced", "value": 2}]}]
	var passive := {"id": "test_offhand", "name": "Test Offhand", "effects": forms,
		"description": "{self} carries 3 offhand armaments, the Glimmer Rifle, Glimmer Sword, and Glimmer Kite."}
	var debuff := Face.attack(0, Face.Reach.DIRECT, [Face.Keyword.BRITTLE])
	debuff.brittle = 1
	var u := Unit.mech(0, "Test", Vector2i.ZERO)
	u.hull = 100
	u.hull_max = 100
	u.die = Die.of([Face.attack(4), debuff])
	u.grant_passive(passive)
	var sk := Skirmish.new(1)
	sk.add_mech(u)
	sk.add_foes([Foe.make("revenant", 30, 0)])
	sk.begin()
	assert_eq(Effects.held_form(u), "Glimmer Rifle", "the fight opens on its first form")
	var s := SkirmishScreen.new()
	s.setup(sk)
	assert_false(s._mech_rows(0).any(func(r) -> bool: return str(r[2]).contains("Glimmer")), "the machine wears no chip for its offhand")
	s.free()
	var ms: Skirmish.MechState = sk.mechs[0]
	var gun: Face = u.die.faces[0]
	assert_eq(SkirmishScreen._offhand_of(ms, gun), ["Glimmer Rifle", "To the right for 2."], "a weapon shows the form riding it, its name and its line")
	assert_true(SkirmishScreen._offhand_of(ms, debuff).is_empty(), "a debuff carries none: weapons alone")
	# In the passive box at the rail's foot, as Ricochet's (Ryan, 9 December: "I think macaque offhand
	# should go in the lower box like Ricochet, so it can show the current offhand icon and the number
	# or effect there"): its slot's mark and what it gives, in the Ability's colour, nothing for it on the rail.
	var s2 := SkirmishScreen.new()
	s2.setup(sk)
	var box: Array = s2._offhand_box(ms, gun)
	assert_eq([box[0], DieFaceView.passive_plain(box[1]), box[2]], ["offhand_rifle", "2", Terms.group_colour("ability")], "the rifle's mark and the blow it lands to the right, in the Ability's colour")
	assert_true(s2._offhand_box(ms, debuff).is_empty(), "a debuff carries none")
	var d := DieFaceView.new()
	d.offhand = box
	d.face = gun
	assert_false(d.rail_tags().any(func(t: String) -> bool: return t.begins_with("offhand")), "nothing for it on the rail: %s" % str(d.rail_tags()))
	assert_eq(d.passive_marks(), [box], "the box at the rail's foot")
	d.face = debuff
	assert_true(d.passive_marks().is_empty(), "and a debuff wears none")
	d.free()
	var line := EntryReadout.offhand_line("Glimmer Rifle", "To the right for 2.", box)
	assert_eq(str(line["text"]), "Glimmer Rifle: To the right for 2.", "the held die's line names the form and says its line")
	assert_eq(line["marks"][0]["passive"], ["offhand_rifle", box[1]], "headed by the box the die shows")
	s2.free()
	# A form's name is a term of its own wherever text names it, its tip the form's line: what the
	# weapon it rides gains. The forms come from content, so the passive rides a test chassis.
	var db := ContentDB.load_default()
	assert_false(db.vocabulary.has("offhand"), "no term stands for the offhand")
	var c: Dictionary = (db.chassis[db.chassis.keys()[0]] as Dictionary).duplicate(true)
	c["id"] = "test_offhand_frame"
	c["passive"] = passive
	c.erase("branches")
	db.chassis["test_offhand_frame"] = c
	Terms.reset()
	var named := {}
	for seg in Terms.split(str(passive["description"])):
		for id in seg["terms"]:
			if str(id).begins_with(Terms.FORM):
				named[str(seg["text"])] = str(id)
	for form in forms:
		assert_true(named.has(str(form["name"])), "the text names %s as a term" % form["name"])
		var e := Terms.entry(str(named.get(str(form["name"]), "")), db)
		assert_eq(str(e["name"]), str(form["name"]), "its tip is headed by its name")
		assert_eq(str(e["codex"]), str(form["description"]), "and says its line: %s" % form["name"])
	db.chassis.erase("test_offhand_frame")
	Terms.reset()
	assert_true(Terms.split("Glimmer Rifle")[0]["terms"].is_empty(), "a form no dealt chassis carries is no term")


## Each form's box says what it gives (Ryan, 9 December): the sword's hit again by its number over
## the foe in hand, a status laid on the machine by its mark and stacks (a set for every Sprite the
## spend reaches, counted over the foe in hand), a status that counts no stacks by its mark alone, a
## keyword added by its mark and number; and every slot the content's forms name has its mark, so a
## renamed slot fails the build until its mark follows. On synthetic passives.
func test_each_offhand_form_s_box_says_what_it_gives_and_every_slot_has_its_mark() -> void:
	var forms := [
		{"trigger": "static", "effect": "offhand", "id": "t_sword", "slot": "sword", "name": "T Sword", "description": "",
			"riders": [{"trigger": "static", "effect": "strike_again", "value": 50}]},
		{"trigger": "static", "effect": "offhand", "id": "t_pavise", "slot": "shield", "name": "T Pavise", "description": "",
			"riders": [{"trigger": "static", "effect": "self_status", "status": "braced", "value": 1, "per_foe": true, "plus": 1}]},
		{"trigger": "static", "effect": "offhand", "id": "t_bazooka", "slot": "rifle", "name": "T Bazooka", "description": "",
			"riders": [{"trigger": "static", "effect": "grant_keyword", "value": "cleave", "number": 2, "adds": true},
				{"trigger": "static", "effect": "grant_keyword", "value": "penetrate", "number": 2, "adds": true}]},
		{"trigger": "static", "effect": "offhand", "id": "t_buckler", "slot": "shield", "name": "T Buckler", "description": "",
			"riders": [{"trigger": "static", "effect": "self_status", "status": "barrier", "value": 1},
				{"trigger": "static", "effect": "self_status", "status": "ward", "value": 1}]}]
	var spray := Face.attack(5, Face.Reach.DIRECT, [Face.Keyword.CLEAVE])
	spray.cleave = 1
	var u := Unit.mech(0, "Test", Vector2i.ZERO)
	u.hull = 100
	u.hull_max = 100
	u.die = Die.single(spray)
	u.grant_passive({"id": "test_offhand", "name": "Test Offhand", "description": "", "effects": forms})
	var sk := Skirmish.new(1, 4)
	sk.add_mech(u)
	var foes: Array = []
	for k in range(3):
		var f := Foe.make("revenant", 100, 0)
		f.armour = 1
		foes.append(f)
	sk.add_foes(foes)
	sk.begin()
	sk.start_round()
	var ms: Skirmish.MechState = sk.mechs[0]
	var s := SkirmishScreen.new()
	s.setup(sk)
	var box: Array = s._offhand_box(ms, spray)
	assert_eq([box[0], DieFaceView.passive_plain(box[1])], ["offhand_sword", "2"], "the sword: half of 5, rounded down")
	assert_eq(DieFaceView.passive_plain(s._offhand_box(ms, spray, foes[1])[1]), "1", "over a foe, less its armour")
	Effects.hold_form(u, forms[1])
	box = s._offhand_box(ms, spray)
	assert_eq([box[0], box[1][0][2], DieFaceView.passive_plain(box[1])], ["offhand_shield", Terms.glyph(Terms.of_status("braced")), "2"], "the pavise with no foe in hand: one Sprite's set and the one more")
	assert_eq(DieFaceView.passive_plain(s._offhand_box(ms, spray, foes[1])[1]), "4", "over the middle foe a Spread reaches three: three and one")
	Effects.hold_form(u, forms[2])
	box = s._offhand_box(ms, spray)
	assert_eq([box[0], box[1].map(func(r: Array) -> String: return str(r[2]) if r.size() > 2 else str(r[0]))], ["offhand_rifle", [Terms.glyph("cleave"), "2", " ", Terms.glyph("penetrate"), "2"]], "the bazooka: each keyword's mark and number")
	Effects.hold_form(u, forms[3])
	box = s._offhand_box(ms, spray)
	assert_eq(box[1].map(func(r: Array) -> String: return str(r[2]) if r.size() > 2 else str(r[0])), [Terms.glyph("barrier"), Terms.glyph("ward")], "the buckler's: marks alone, no count for a status that counts none")
	s.free()
	# Every slot the content's forms name has its mark.
	var db := ContentDB.load_default()
	var slots := {}
	for id in db.chassis:
		var c: Dictionary = db.chassis[id]
		var effs: Array = (c.get("passive", {}) as Dictionary).get("effects", []) if c.get("passive") is Dictionary else []
		for br in c.get("branches", []):
			for st in (br as Dictionary).get("steps", []):
				effs = effs + ((st as Dictionary).get("effects", []) as Array)
		for e in effs:
			if e is Dictionary and str(e.get("effect", "")) == "offhand":
				slots[str(e.get("slot", ""))] = true
	assert_false(slots.is_empty(), "the content carries an offhand")
	for slot in slots:
		assert_true(Glyphs.has_mark(SkirmishScreen.OFFHAND_MARK + str(slot)), "the %s slot has its mark" % slot)


## Nor in the round preview: the die dragged over a foe turns the offhand to its next form, and the
## machine wears no chip for it there either, while what the form lays on it still comes (a shield's
## Armoured); a spent entry's own cooldown is no chip in the preview, as it is none standing (Ryan, 2
## December: "Cooldown is not a debuff, and should not be a chip"). One rule for both
## (SkirmishScreen._chipless): the preview's chips kept a list of their own that named neither, so
## the next form came as a star (Ryan, 4 December: the Macaque's star on itself as it used the shield).
func test_the_round_preview_wears_no_chip_the_machine_will_not() -> void:
	var shield := {"trigger": "static", "effect": "offhand", "id": "shield", "slot": "shield", "name": "Shield", "description": "Armoured 2.",
		"riders": [{"trigger": "static", "effect": "self_status", "status": "braced", "value": 2}]}
	var rifle := {"trigger": "static", "effect": "offhand", "id": "rifle", "slot": "rifle", "name": "Rifle", "description": "To the right for 2.",
		"riders": [{"trigger": "static", "effect": "side_strike", "value": 2}]}
	var gun := Face.attack(3)
	gun.cooldown = 1
	var u := Unit.mech(0, "Line", Vector2i.ZERO)
	u.shield = 10
	u.shield_max = 10
	u.die = Die.of([gun, Face.attack(1)])
	u.grant_passive({"id": "test_offhand", "name": "Test Offhand", "description": "", "effects": [shield, rifle]})
	var foe := Foe.make("revenant", 300, 0)
	var sk := Skirmish.new(1, 4)
	sk.add_mech(u)
	sk.add_foes([foe])
	sk.begin()
	sk.start_round()
	sk.mechs[0].face_index = 0
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._round = sk.preview_round(0, foe)
	var coming: Dictionary = s._forecast_for(0)["coming"]
	assert_eq(str(coming.get("offhand", {}).get("name", "")), "Rifle", "the spend turns the offhand to its next form in the preview")
	assert_false(coming.has("disabled_0"), "and the entry's cooldown is no status coming")
	var rows: Array = s._mech_rows(0)
	assert_false(rows.any(func(r) -> bool: return str(r[2]).contains("Rifle") or str(r[0]).begins_with("offhand")), "no chip for the next form: %s" % str(rows))
	assert_false(rows.any(func(r) -> bool: return str(r[0]) == "blank"), "nor for the cooldown")
	assert_true(rows.any(func(r) -> bool: return str(r[0]) == SkirmishScreen.status_glyph("braced") and r.size() > 4 and str(r[4]) == "preview"), "the shield's Armoured still comes: %s" % str(rows))
	s.free()


## A mark laid as every source lays one (Skirmish._lay), its line and its count closed.
static func _lays_of(sk: Skirmish, foe: Foe, sid: String, n: int) -> Skirmish.Lays:
	var lays := Skirmish.Lays.new()
	sk._lay(foe, sid, n, lays)
	return lays


func test_an_ability_chip_is_an_edged_hexagon() -> void:
	# Ryan, 4 December: "Make Ability edged not solid"; "Go hex for Ability icons. Not sure if it
	# should be pointy top though. Point top stands out but could cause vertical spacing issues";
	# then "Go with Pointy top, it stands out more."
	var tile := Rect2(Vector2(10, 20), Vector2(UnitView.TILE, UnitView.TILE))
	var c := tile.get_center()
	var r := UnitView.TILE * 0.5 * UnitView.ABILITY_HEX
	var g := UnitView.TILE_GLYPH * 0.5
	var glyph_box := [c + Vector2(-g, -g), c + Vector2(g, -g), c + Vector2(g, g), c + Vector2(-g, g)]
	var pointy := UnitView.ability_outline(tile)
	assert_eq(pointy.size(), 6, "a hexagon has six corners")
	var span := _span(pointy)
	assert_true(absf(span.size.y - 2.0 * r) < 0.01 and span.size.x <= UnitView.TILE, "pointy-top, a little taller than the tile and no wider: %s" % str(span.size))
	for corner in glyph_box:
		assert_true(Geometry2D.is_point_in_polygon(corner, pointy), "it holds the glyph's box whole")
	# Its tips stand in the gaps (his "vertical spacing issues"): two in rows one over the other keep
	# their edges apart, and a Sprite's first row keeps clear of its gauge.
	var tip := (span.size.y - UnitView.TILE) * 0.5
	assert_true(2.0 * tip + UnitView.ABILITY_EDGE < UnitView.TILE_ROW_GAP, "two rows' tips clear of each other: %.1f of %.1f" % [2.0 * tip + UnitView.ABILITY_EDGE, UnitView.TILE_ROW_GAP])
	assert_true(tip + UnitView.ABILITY_EDGE * 0.5 < UnitView.STACK_CHIP_GAP, "and of the gauge under a Sprite's first row")
	assert_eq(UnitView._spend_outline(tile, 4.0, true), pointy, "a spent Ability bursts in its hexagon")
	assert_eq(UnitView._spend_outline(tile, 4.0, false), Hud.cut(tile, 4.0), "a status in its square")
	assert_eq(UnitView.chip_width(Hud.mono(), ["lock", "", Palette.ROLE_ABILITY, "ability"]), UnitView.TILE, "its slot a square chip's")


## The box round an outline's points.
static func _span(pts: PackedVector2Array) -> Rect2:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	return box


## A chip wears its role's colour (Ryan, 2 December: "a standard colour for Buff, Debuff, Ability,
## Intent, and Danger (death/overheat damage/whatever)"; 4 December: "Whole, for sure"): the plate is
## the intent, the skull is Death (4 December: "So that just leaves Death") in the pure red ("Death
## in the pure red"), the overheat and the burn it forecasts keep heat's red (2 December: "use said
## red for heat and heat-related things"), and a chip with no role keeps its own colour; a readout's
## line of a chip wears what the field draws; Death's solid trial is a darker pure red inside a black
## border ("it wants a border, I guess in black ... a little darker, even"), and a headless run draws
## it edged.
func test_a_chip_wears_its_role_s_colour() -> void:
	assert_eq(UnitView.chip_role(["sword", "4", Palette.ENEMY, "intent", []]), "intent", "the plate is the intent")
	assert_eq(UnitView.chip_role(["skull", "", Palette.LOSS, "preview", [], "death"]), "death", "the skull is Death")
	assert_eq(UnitView.chip_role(["heat", "3", Palette.HEAT, "status", [], "debuff"]), "heat", "the overheat itself is heat")
	assert_eq(UnitView.chip_role(["heat", "5", Palette.HEAT, "preview", [], "debuff"]), "heat", "and so is the burn it forecasts, the same chip coming")
	assert_eq(UnitView.chip_role(["lock", "", Palette.SHIELD, "ability", [], ""]), "ability", "an ability")
	assert_eq(UnitView.chip_role(["ablate", "2", Palette.HEAT, "status", [], "debuff"]), "debuff", "a debuff")
	assert_eq(UnitView.chip_role(["primed", "2", Palette.HEAT, "preview", [], "buff"]), "buff", "a buff, coming or worn")
	assert_eq(UnitView.chip_role(["muster", "3", Palette.INK, "status", [], ""]), "", "a store has none")
	assert_eq(UnitView.role_colour("heat", Palette.INK), Palette.HEAT, "heat draws heat's red")
	assert_eq(UnitView.role_colour("debuff", Palette.INK), Palette.ROLE_DEBUFF, "a role its colour")
	assert_eq(UnitView.role_colour("death", Palette.INK), Palette.ROLE_DEATH, "Death its own red")
	assert_eq(UnitView.role_colour("", Palette.INK), Palette.INK, "no role, its own")
	assert_eq(UnitView.row_colour(["splits", "", "Splits", Palette.ENEMY, "ability"]), Palette.ROLE_ABILITY, "a readout's line of a chip in what the field draws: an ability's")
	assert_eq(UnitView.row_colour(["shield_vent", "", "Rebooting", Palette.HUD]), Palette.HUD, "and one with no role its own")
	var red := Palette.ROLE_DEATH_SOLID
	assert_true(red.g == 0.0 and red.b == 0.0 and red.r < Palette.ROLE_DEATH.r, "Death's solid tile a darker pure red: %s" % red.to_html(false))
	assert_true(UnitView.DEATH_BORDER >= 2.0, "inside a black border")


## A Sprite's intent wears one colour on its plate, its words and its lines (Ryan, 5 December: "Intent
## chips and lines need to be the same colour, regardless of what we do"), whatever ROLE_INTENT is picked.
func test_an_intents_plate_words_and_lines_wear_one_colour() -> void:
	var s := _screen()
	s.show_all_arrows = true
	s._refresh_arrows()
	assert_false(s._arrows.arrows.is_empty(), "the foes' lines show")
	for a in s._arrows.arrows:
		assert_eq(a[2], Palette.ROLE_INTENT, "a line in the intent's colour")
	assert_eq(_plate(s, s.sk.front[0])[2], Palette.ROLE_INTENT, "the field's plate in it")
	assert_eq(UnitView.role_colour("intent", Palette.INK), Palette.ROLE_INTENT, "a plate's role the same")
	assert_eq(Terms.colour("countdown"), Palette.ROLE_INTENT, "and its words")
	var hue := Color("ffffff")
	var was := Palette.ROLE_INTENT
	Palette.ROLE_INTENT = hue
	s._refresh_arrows()
	var lines: Array = s._arrows.arrows.duplicate()
	var chip := _plate(s, s.sk.front[0])
	var word := Terms.colour("lure")
	Palette.ROLE_INTENT = was
	assert_eq(chip[2], hue, "a pick laid, the plate takes it")
	assert_eq(word, hue, "the words")
	assert_false(lines.is_empty(), "the lines still show")
	for a in lines:
		assert_eq(a[2], hue, "and every line from a foe")
	assert_eq(Palette.ROLE_INTENT, Color("7f3ae6"), "reset, the bright violet again")
	s.free()


## A foe's HP in the hull's colour whatever the HUD (Ryan, 4 December: "the HUD should not change
## the enemy HP bars. Those should be Hull colour"): its gauge, its hold's line and the stand-in
## that plays out its death.
func test_a_foes_hp_wears_the_hulls_colour_whatever_the_hud() -> void:
	var was := Palette.HUD
	Palette.HUD = Color(Settings.HUD_OPTIONS["blue"])
	var s := _screen()
	var foe: Foe = s.sk.front[0]
	s._refresh()
	var gauge: Color = s._foe_view_for(foe).bars[0][2]
	var line: Dictionary = {}
	for l in s._foe_hold_lines(foe):
		if l is Dictionary and str(l.get("label", "")) == "HP":
			line = l
	Palette.HUD = was
	assert_eq(gauge, Palette.HULL, "its gauge in the hull's colour under the blue HUD")
	assert_false(line.is_empty(), "its hold reads its HP")
	assert_eq(line.get("colour"), Palette.HULL, "in the hull's colour too")
	s.free()


## The intent lines under the dice (Ryan, 4 December: "intent lines should draw under the dice"),
## in the field's band: over the foes and the field's layer, under the log, the dice, the controls
## and the machines, with the foes' chips and the aim over them.
func test_the_intent_lines_draw_under_the_dice() -> void:
	var s := _screen()
	var at := s._arrows.get_index()
	assert_eq(s._arrows.get_parent(), s, "the lines a layer of the screen's own")
	assert_true(s._field_layer.get_index() < at, "over the field's band")
	assert_false(s._live_foe_views().is_empty(), "foes on the field")
	for v in s._live_foe_views():
		assert_true(v.get_parent() == s and v.get_index() < at, "and over every foe")
	for d in s._dice:
		assert_true(d.get_index() > at, "every die over them")
	for v in s._mech_views:
		assert_true(v.get_index() > at, "every machine over them")
	for pv in s._power_views:
		assert_true(pv.get_index() > at, "the powers' slots over them")
	assert_true(s._reroll_btn.get_index() > at and s._reboot_btn.get_index() > at, "and the dice's controls")
	assert_true(s._chips.get_index() > at and s._aim.get_index() > at, "the foes' chips and the aim over them")
	s.free()


## A unit's readout carries the round's change to each gauge (Ryan, 9 December: "On unit tap, incoming
## health/shield/heat changes should appear in the popup, both as pulsing overlays, and as a
## parentheses number to the right of the actual bar numbers, coloured appropriately"): the bar its
## coming value, which pulses, and the change bracketed after its numbers, a loss red and a gain
## green for its unit, heat's rise a loss.
func test_a_gauges_line_carries_the_rounds_change() -> void:
	var hull := EntryReadout.coming(EntryReadout.bar_line("Hull", 30, 40, 40, Palette.HULL), 25)
	assert_eq(str(hull["text"]), "Hull 30/40 (-5)", "its change after its numbers")
	assert_eq(int(hull["after"]), 25, "the bar's coming value")
	var change: Dictionary = (hull["parts"] as Array)[3]
	assert_eq([str(change["text"]), int(change["trend"]), bool(change["gain"])], ["-5", -1, false], "a loss, down")
	assert_eq(EntryReadout.trend_ink(change), Palette.LOSS, "in the loss's red")
	var heat := EntryReadout.coming(EntryReadout.bar_line("Heat", 2, 10, 10, Palette.HEAT), 5, true)
	var rise: Dictionary = (heat["parts"] as Array)[3]
	assert_eq([str(rise["text"]), int(rise["trend"]), bool(rise["gain"])], ["+3", 1, false], "heat's rise a loss")
	var mend := EntryReadout.coming(EntryReadout.bar_line("HP", 10, 30, 30, Palette.HULL), 14)
	assert_eq(EntryReadout.trend_ink((mend["parts"] as Array)[3]), Palette.GAIN, "a heal the gain's green")
	var still := EntryReadout.bar_line("Shield", 5, 10, 10, Palette.SHIELD)
	assert_eq(str(EntryReadout.coming(still.duplicate(true), 5)["text"]), "Shield 5/10", "unchanged, nothing after it")
	var r := EntryReadout.new()
	r.set_lines([hull])
	assert_true(r._pulsing, "a gauge's change breathes")
	assert_eq(int(r._bars[0]["after"]), 25, "its bar laid out with it")
	r.set_lines([still])
	assert_false(r._pulsing, "and none, still")
	r.free()


## A machine's readout reads its gauges' change off the round's forecast, as its gauges on the field
## pulse it: a blow on its way shows on its shield or its hull.
func test_a_machines_readout_shows_the_blow_on_its_way() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	sk.add_mech(m)
	var foe := Foe.make("revenant", 30, 4)
	foe.actions = [{"id": "claw", "name": "Claw", "kind": "attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": [], "text": ""}]
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	s._open_pop({"mech": 0})
	var changed := false
	for l in s._details_entry.lines:
		if str(l.get("style", "")) == "bar" and l.has("after"):
			changed = true
			assert_true(str(l["text"]).ends_with(")"), "its change bracketed after its numbers: %s" % str(l["text"]))
	assert_true(changed, "the claw on its way shows on a gauge: %s" % s._details_entry.text())
	s.free()


## A unit's readout draws each chip in the frame the field draws it in (Ryan, 9 December: no word
## before a chip's name, "the colours say that"): an Ability's line its hexagon, a coming chip's its
## dashed pulse, Death's its solid tile, a status's its box.
func test_a_readouts_chip_line_takes_the_fields_frame() -> void:
	var col := Color(0.8, 0.2, 0.1)
	assert_eq(UnitView.row_frame(["overcharge", "", "Enrage", col, "ability"]), "ability", "an Ability's hexagon")
	assert_eq(UnitView.row_frame(["skull", "", "Wrecked", col, "preview", "death"]), "death", "Death's solid tile")
	var brittle := SkirmishScreen.status_row("brittled", "brittle", "", "Brittle", col)
	assert_eq(UnitView.row_frame(SkirmishScreen._incoming_row(brittle, 0, "")), "preview", "a coming chip's dashed pulse")
	assert_eq(UnitView.row_frame(brittle), "", "a status's box")
	assert_eq(str(brittle[2]), "Brittle", "its name alone, no word before it")
	var r := EntryReadout.new()
	r.set_lines([EntryReadout.chip_line("overcharge", Palette.ROLE_ABILITY, "Enrage: Gain 1 Enraged.", "ability")])
	assert_eq(str(r._chips[0]["frame"]), "ability", "the readout lays it out in its frame")
	assert_false(r._pulsing, "an Ability holds still")
	r.set_lines([EntryReadout.chip_line("brittle", Palette.ROLE_DEBUFF, "Brittle (incoming)", "preview")])
	assert_true(r._pulsing, "a coming chip breathes")
	r.free()


## A unit's armour in its readout (Ryan, 9 December: "Armour on any unit popup or codex only needs to
## show if it's greater than zero. If the unit has an Armoured buff, then the line should show on the
## tap (not codex) with the total number, with the same kind of readout"): none at nothing, a machine's
## or a foe's; the total with its base and each source after it in a bracket, the source's change in
## the gain's green and its mark after it, a tap on the mark its tip; never in the codex, which is the
## machine between fights.
func test_armour_shows_above_nothing_and_its_sources_on_the_tap() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var m := db.make_mech("badger")
	m.armour = 0
	sk.add_mech(m)
	var foe := Foe.make("revenant", 30, 4)
	foe.armour = 0
	sk.add_foes([foe])
	var s := SkirmishScreen.new()
	s.setup(sk)
	var armour_line := func(lines: Array) -> Dictionary:
		for l in lines:
			if str(l.get("text", "")).begins_with("Armour"):
				return l
		return {}
	var has_armour := func(codex: Dictionary) -> bool:
		return (codex["stat_items"] as Array).any(func(it) -> bool: return str(it[0]) == "armour")
	assert_true(armour_line.call(s._mech_hold_lines(0)).is_empty(), "a machine with none shows none")
	assert_true(armour_line.call(s._foe_hold_lines(foe)).is_empty(), "nor a foe")
	assert_false(has_armour.call(db.codex_for_unit(m)), "nor the machine's codex")
	assert_false(has_armour.call(db.codex_for_foe(foe)), "nor the foe's")
	Effects.grant_buff(m, "braced", 2, "buff", sk.round)
	var line: Dictionary = armour_line.call(s._mech_hold_lines(0))
	var named := str(Effects.status_name("braced"))
	assert_eq(str(line.get("text", "")), "Armour 2 (0 +2 %s)" % named, "its total, then its base and the Armoured it carries")
	var parts: Array = line.get("parts", [])
	if parts.size() == 7:
		assert_eq([int(parts[1]["trend"]), bool(parts[1]["gain"])], [1, true], "the total up off its base, the unit's gain")
		assert_eq(parts[4]["ink"], Palette.GAIN, "the source's change in the gain's green")
		assert_eq([str(parts[5]["glyph"]), Array(parts[5]["terms"])], [Terms.glyph("braced"), ["braced"]], "and its mark after it, a tap its tip")
	else:
		assert_true(false, "seven parts: %s" % str(parts))
	assert_false(has_armour.call(db.codex_for_unit(m)), "never in the codex: the fight's buff is no part of the machine between fights")
	Effects.grant(m, Effects.make({"id": "test_plate", "name": "Test Plate", "description": "", "effects": [{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 1}]}, Effects.BATTLE, "reward"))
	assert_eq(str(armour_line.call(s._mech_hold_lines(0)).get("text", "")), "Armour 3 (1 +2 %s)" % named, "what it carries between fights is the codex's number, the base: the fight's sources alone follow it")
	assert_true(has_armour.call(db.codex_for_unit(m)), "and the codex shows that number")
	Effects.stack(foe, Effects.STATUS["braced"], Effects.SKIRMISH, "brace", 3)
	assert_eq(str(armour_line.call(s._foe_hold_lines(foe)).get("text", "")), "Armour 3 (0 +3 %s)" % named, "a foe's the same")
	s.free()


## The round's turn shows on the top bar (Ryan, 9 December: "We need a visual indication of round
## changes in skirmish. Nothing as extreme as an overlay, maybe something in the top bar?"): the cue
## plays as the header's number turns, and not as the fight opens or the same round refreshes.
func test_the_round_s_turn_plays_on_the_top_bar() -> void:
	var s := _screen()
	var sk := s.sk
	s._refresh(false)
	assert_false(s._round_cue.playing(), "the fight's first round shows without the cue")
	s._refresh(false)
	assert_false(s._round_cue.playing(), "nor does a refresh of the same round")
	sk.end_round()
	sk.start_round()
	assert_false(s._round_cue.playing(), "the turn waits for the header to show the new number")
	s._refresh(false)
	assert_true(s._round_cue.playing(), "the number turns and the bar plays the cue")
	assert_eq(str(s._header.text), Templates.say("hud.round", {"n": sk.round}), "the header shows the new round")
	s.free()


## A spend let go in a live fight (_use_die): the fight has it all at once, and its machine's gauges
## hold where they stood as the die was let go until its own steps land, its price before it fires and
## its heat after its hits; the next spend lands what is left of them at once (_flush_blows).
func live_test_a_spend_holds_its_machines_gauges_until_its_steps_land() -> void:
	var db := ContentDB.load_default()
	var sk := Skirmish.new(1)
	var chassis := ""
	for id in db.chassis.keys():
		if db.chassis_runnable(str(id)):
			chassis = str(id)
			break
	var m := db.make_mech(chassis)
	var gun := Face.attack(4, Face.Reach.DIRECT)
	gun.heat = 3
	gun.volatile = 2
	m.die = Die.single(gun)
	sk.add_mech(m)
	sk.add_foes([Foe.make("dummy", 900, 0)])
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s: SkirmishScreen = load("res://game/skirmish/skirmish_screen.tscn").instantiate()
	s.setup(sk)
	vp.add_child(s)
	var v := s._mech_views[0]
	var was := [m.shield, m.hull, sk.mechs[0].heat]
	assert_true(s._use_die(0, sk.front[0]), "spent")
	assert_eq([m.hull, sk.mechs[0].heat], [int(was[1]) - 2, int(was[2]) + 3], "the fight has its hull cost and its heat at once")
	assert_eq(s._shown_gauges.get(0), was, "its gauges held where they stood as the die was let go")
	assert_eq([int(v.bars[1][0]), int(v.bars[2][0])], [int(was[1]), int(was[2])], "and drawn so")
	assert_true(s._blows_tw != null, "its steps waiting on the blows' clock")
	s._flush_blows()
	assert_eq([int(v.bars[1][0]), int(v.bars[2][0])], [m.hull, sk.mechs[0].heat], "the next spend lands them at once")
	vp.free()
