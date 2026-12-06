extends TestCase

## The one term table (Terms) and shown text's terms (Ryan, 30 October: "standardize the keyword
## colours ... Just groups that kind of make sense ... Stay away from HUD colour"; "highlighting
## keywords in their colour when applicable, and even including the iconography"; "Try bold in
## the colour first"; "Tapping a keyword is exactly what we need"). Names come from the
## vocabulary, never written here, so a rename moves the tests with it.


## The terms the keywords list shows, as it shows them (PauseMenu.glossary): each entry's, and the
## keywords listed with the status they lay.
func _listed(db: ContentDB) -> Array[String]:
	var out: Array[String] = []
	for kind in PauseMenu.glossary(db):
		for e in kind["entries"]:
			out.append(str(e[2]))
			for kw in e[3]:
				out.append(str(kw))
	return out


## A term the list leaves out (its vocabulary's `glossary` false): its tip kept, the list's alone.
func _out(db: ContentDB, id: String) -> bool:
	var g = db.vocabulary.get(id, {}).get("glossary", null)
	return g is bool and not g


## The ids Glyphs draws: an SVG mark, or an arm of its lines read off its source; any other draws a
## bare square.
func _drawn_glyphs() -> Array[String]:
	var src := FileAccess.get_file_as_string("res://game/ui/glyphs.gd").split("static func colour_for")[0]
	var arm := RegEx.new()
	arm.compile("(?m)^\\t\\t(\"[a-z_]+\"(?:, \"[a-z_]+\")*):\\s*$")
	var quoted := RegEx.new()
	quoted.compile("\"([a-z_]+)\"")
	var out: Array[String] = []
	for m in arm.search_all(src):
		for q in quoted.search_all(m.get_string(1)):
			out.append(q.get_string(1))
	for f in DirAccess.get_files_at(Glyphs.MARK_DIR):
		if f.ends_with(".svg"):
			out.append(f.get_basename())
	return out


func _name(id: String) -> String:
	return str(Terms.entry(id)["name"])


func _word(r: EntryReadout, text: String) -> Dictionary:
	for w in r._words:
		if str(w["text"]) == text:
			return w
	return {}


func test_every_term_the_list_shows_has_its_row_and_only_they() -> void:
	var db := ContentDB.load_default()
	var listed := _listed(db)
	assert_true(listed.size() > 40, "the keywords list holds its terms")
	for id in listed:
		assert_true(Terms.has(id), "%s, in the keywords list, has its icon and its colour" % id)
	for k in Terms.ALIASES.keys():
		assert_true(Terms.TABLE.has(str(Terms.ALIASES[k])), "%s reads as %s, a term the table holds" % [k, Terms.ALIASES[k]])   # a retired term leaves no alias behind
	for k in Terms.ENTRY_MARKS.keys():
		assert_true(Terms.TABLE.has(str(Terms.ENTRY_MARKS[k])), "an entry's %s mark reads as a term the table holds" % k)
	for id in Terms.TABLE.keys():
		assert_true(db.vocabulary.has(str(id)), "%s is a vocabulary term" % id)
		assert_true(listed.has(str(id)) or _out(db, str(id)) or str(db.vocabulary[str(id)].get("status", "")) != "implemented", "%s shows in the list, or says why not" % id)
	# Every term the engine runs is listed, but those the list leaves out (Ryan, 30 November: "The
	# glossary should be the place for holistic learning"), and every one is a tip a word or a chip
	# opens: the engine's own concepts are a tutorial's or a help guide's, never a term (1 December:
	# "It's stuff for a tutorial or help guide, not for tips").
	for id in db.vocabulary.keys():
		var e: Dictionary = db.vocabulary[id]
		if str(e.get("status", "")) == "implemented" and PauseMenu.GLOSSARY.any(func(k: Array) -> bool: return str(k[0]) == str(e.get("category", ""))):
			assert_true(listed.has(str(id)) or _out(db, str(id)), "%s, a %s, is listed or says why not" % [id, e.get("category", "")])
			assert_true(Terms.has(str(id)), "%s, a %s, is a term a word or a chip opens" % [id, e.get("category", "")])
	var foes := 0
	for id in listed:
		if str(db.vocabulary[id].get("category", "")) == "foe":
			foes += 1
	assert_true(foes >= 2, "the foes' move keywords have a heading of their own")


## The list is for holistic learning, never every mechanic (Ryan, 30 November: "It also spoils
## hidden or undiscovered content - finding a new chassis should be exciting"): a term it leaves
## out keeps its tip, which its chip and its name still open; a keyword that lays a status is
## listed in that status's entry, after its lines, as the engine pairs them.
func test_the_list_leaves_a_pieces_own_terms_out_and_lists_a_keyword_with_its_status() -> void:
	var db := ContentDB.load_default()
	var listed := _listed(db)
	var left := 0
	for id in db.vocabulary.keys():
		if _out(db, str(id)):
			left += 1
			assert_false(listed.has(str(id)), "%s, left out, is not listed" % id)
			if Terms.has(str(id)) and not Terms.UNMATCHED.has(str(id)):
				assert_false(str(Terms.entry(str(id), db)["codex"]).is_empty(), "%s keeps its tip" % id)
	assert_true(left > 0, "the list leaves terms out")
	for k in Face.KEYWORD_STATUS.keys():
		var kw: String = Face.KEYWORD_NAMES[k]
		var term := Terms.of_status(str(Face.KEYWORD_STATUS[k]))
		if not _out(db, kw) and not _out(db, term):
			assert_eq(db.vocabulary[kw].get("glossary", null), term, "%s is listed with %s, the status it lays" % [kw, term])
	var held := 0
	for kind in PauseMenu.glossary(db):
		var names: Array = []
		for e in kind["entries"]:
			names.append(str(e[0]))
			var lines := str(e[1]).split("\n")
			var at := 0
			for kw in e[3]:
				held += 1
				assert_eq(str(db.vocabulary[kw]["glossary"]), str(e[2]), "%s sits in its status's entry" % kw)
				# One name for both, fully merged (Ryan, 30 November: "rename them all. Then the entries
				# can be fully merged in the glossary"): the keyword wears the status's name, and its
				# lines come first, then the status's own.
				assert_eq(db.term_name(str(kw)), str(e[0]), "%s wears the name of the status it lays" % kw)
				for kl in Templates.with_self(str(db.vocabulary[kw]["codex"]), {"self": Templates.say("self.none")}).split("\n"):
					assert_eq(lines[at], kl, "%s's line on top of %s's entry" % [kw, e[0]])
					at += 1
			if not (e[3] as Array).is_empty():
				assert_eq("\n".join(lines.slice(at)), Templates.with_self(str(db.vocabulary[str(e[2])]["codex"]), {"self": Templates.say("self.none")}), "then %s's own lines" % e[0])
		var sorted := names.duplicate()
		sorted.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		assert_eq(names, sorted, "%s runs in its names' order" % kind["title"])
	assert_true(held > 0, "a keyword sits in its status's entry")
	# On a fresh load: a keyword folded onto a listed status shows in that entry, never apart, and a
	# status the vocabulary leaves out leaves the list.
	var fresh := ContentDB.new()
	fresh.load_dir(ContentDB.DIR)
	var status_id := ""
	var keyword_id := ""
	for id in fresh.vocabulary.keys():
		var e: Dictionary = fresh.vocabulary[id]
		if str(e.get("status", "")) != "implemented" or e.has("glossary") or not Terms.has(str(id)):
			continue
		if status_id.is_empty() and str(e.get("category", "")) == "status":
			status_id = str(id)
		elif keyword_id.is_empty() and str(e.get("category", "")) == "keyword":
			keyword_id = str(id)
	assert_false(status_id.is_empty() or keyword_id.is_empty(), "a listed status and keyword to try")
	fresh.vocabulary[keyword_id]["glossary"] = status_id
	var found := false
	for kind in PauseMenu.glossary(fresh):
		for e in kind["entries"]:
			assert_false(str(e[2]) == keyword_id, "the folded keyword is not listed apart")
			if str(e[2]) == status_id:
				found = (e[3] as Array).has(keyword_id)
	assert_true(found, "the folded keyword sits in its status's entry")
	fresh.vocabulary[status_id]["glossary"] = false
	assert_false(_listed(fresh).has(status_id), "a status left out leaves the list")


func test_a_term_draws_a_real_icon_in_a_meaning_never_a_hud_preset() -> void:
	var drawn := _drawn_glyphs()
	assert_true(drawn.size() > 40, "Glyphs' marks and arms read")
	for id in Terms.TABLE.keys():
		var g := Terms.glyph(str(id))
		assert_true(g.is_empty() or drawn.has(g), "%s's icon (%s) is one Glyphs draws" % [id, g])
		assert_true(Terms.GROUPS.has(Terms.group(str(id))), "%s sits in a group" % id)
		for preset in Settings.HUD_OPTIONS.keys():
			assert_ne(Terms.colour(str(id)), Settings.HUD_OPTIONS[preset], "%s never wears the %s preset" % [id, preset])


func test_the_die_and_the_chips_wear_each_terms_one_colour() -> void:
	for k in Face.KEYWORD_NAMES.keys():
		var id := str(Face.KEYWORD_NAMES[k])
		if not id.is_empty():
			assert_eq(Glyphs.colour_for(id), Terms.colour(id), "the die's %s mark in its term's colour" % id)
	var checked := 0
	for sid in Effects.STATUS.keys():
		var term := Terms.of_status(str(sid))
		if term.is_empty():
			continue
		checked += 1
		assert_eq(SkirmishScreen._foe_chip_colour(str(sid)), Terms.colour(term), "a foe's %s chip in its term's colour" % sid)
		assert_eq(SkirmishScreen._chip_colour(str(sid)), Terms.colour(term), "a machine's %s chip in its term's colour" % sid)
	assert_true(checked > 25, "the engine's statuses map to their terms")


## A term wears the colour its chip would (Ryan, 4 December: "I think die marks and readouts should
## follow the same colours, yes"): a status its kind's, buff, debuff or ability, the overheat heat's
## red, Broken a debuff as its chip says; a keyword or a Sprite's rider the kind of the status it
## lays, one that lays nothing plain, but what moves an intent (Lure, Disrupt) the intent's; and a
## group is its role's colour, the chips' own.
func test_a_terms_colour_is_its_chips_role() -> void:
	var db := ContentDB.load_default()
	var statuses := 0
	for id in Terms.TABLE.keys():
		var e: Dictionary = db.vocabulary.get(str(id), {})
		if str(e.get("category", "")) != "status":
			continue
		var kind := Effects.status_kind(Terms.engine_status(str(id)))
		if ["buff", "debuff", "ability"].has(kind):
			statuses += 1
			assert_eq(Terms.group(str(id)), kind, "%s, a %s, wears its kind's colour" % [id, kind])
	assert_true(statuses > 60, "the statuses read: %d" % statuses)
	assert_eq(Terms.group("overheated"), "heat", "the overheat keeps heat's red")
	assert_eq(Terms.group("broken"), "debuff", "Broken a debuff, as its chip says")
	assert_eq(Terms.group("ability"), "ability", "the word Ability its role's own")
	# A keyword the kind of what it lays; a Sprite's rider the same (the engine's status for each).
	var lays := {}
	for k in Face.KEYWORD_STATUS.keys():
		lays[str(Face.KEYWORD_NAMES[k])] = str(Face.KEYWORD_STATUS[k])
	lays.merge({"scorch": "scorched", "jam": "disabled", "corrupt": "corrupted", "swallow": "swallowed"})
	for id in lays.keys():
		assert_eq(Terms.group(str(id)), Effects.status_kind(str(lays[id])), "%s wears what it lays, %s" % [id, lays[id]])
	for k in Face.KEYWORD_NAMES.keys():
		var id := str(Face.KEYWORD_NAMES[k])
		if not id.is_empty() and not lays.has(id):
			assert_eq(Terms.group(id), "intent" if ["lure", "disrupt"].has(id) else "plain", "%s lays nothing" % id)
	for g in ["buff", "debuff", "ability", "intent"]:
		assert_eq(Terms.group_colour(g), UnitView.role_colour(g, Palette.INK), "the %s group is its role's colour" % g)
	assert_eq(Terms.group_colour("heat"), UnitView.role_colour("heat", Palette.INK), "and heat heat's")


func test_shown_text_cuts_out_its_terms() -> void:
	var brittle := _name("brittle")
	var spread := _name("cleave")
	var found := {}
	for seg in Terms.split("A foe carrying %s takes more, and %s 2 hits beside it." % [brittle, spread]):
		if not (seg["terms"] as Array).is_empty():
			found[str(seg["text"])] = seg["terms"]
	assert_true(found.has(brittle) and (found[brittle] as Array).has("brittle"), "a keyword by its name")
	assert_true(found.has(spread + " 2"), "with its number")
	if _name("brittled") == brittle:
		assert_eq(found[brittle], ["brittle", "brittled"], "a name two terms share: the keyword's, then its status's")
	var verb: String = Terms.verb_forms(_name("disrupt"))[0]
	var segs := Terms.split("It %s the foe." % verb)
	assert_true(segs.size() == 3 and (segs[1]["terms"] as Array).has("disrupt"), "a keyword's verb form (%s)" % verb)
	assert_eq(Terms.verb_forms(_name("suppress")), [] as Array[String], "a keyword named for the status it lays takes no verb form (%s)" % _name("suppress"))
	assert_true((Terms.split(spread.to_lower() + " it")[0]["terms"] as Array).is_empty(), "a word in lower case is no term")
	# A name that holds a term's word (a component's, a foe's) is no term there, unless the
	# name is a term's own.
	var db := ContentDB.load_default()
	var read := 0
	for table in [db.components, db.modules, db.chassis, db.foes]:
		for key in (table as Dictionary).keys():
			var n := str((table as Dictionary)[key].get("name", "")) if (table as Dictionary)[key] is Dictionary else ""
			if n.is_empty():
				continue
			read += 1
			var at := 0
			for seg in Terms.split("the %s fires" % n):
				var t := str(seg["text"])
				if not (seg["terms"] as Array).is_empty() and at >= 4 and at < 4 + n.length():
					assert_eq(t, n, "no term inside %s" % n)
				at += t.length()
	assert_true(read > 50, "every name read")


func test_a_term_reads_bold_in_its_colour_with_its_icon() -> void:
	var name := _name("ablating")
	var r := EntryReadout.new()
	r.set_lines([EntryReadout.prose_line("It leaves %s on the foe." % name)], 400.0)
	var w := _word(r, name)
	assert_false(w.is_empty(), "the term laid out as a word of its own")
	assert_eq(w.get("font"), Hud.display_bold(), "bold")
	assert_eq(w.get("ink"), Terms.colour("ablating"), "in its colour")
	assert_eq(str(w.get("glyph")), Terms.glyph("ablating"), "its icon before it")
	assert_eq(w.get("glyph_ink"), Terms.colour("ablating"), "in the same colour")
	assert_true(float(w.get("icon", 0.0)) > 0.0, "the icon taking its room")
	assert_eq(_word(r, "It").get("ink"), Palette.INK, "the words round it plain")
	assert_eq(r.text(), "It leaves %s on the foe." % name, "the line's text unchanged")
	# Against a bracket or a comma it stays against it.
	r.set_lines([EntryReadout.prose_line("knocks it out (%s), and" % name)], 400.0)
	var open := _word(r, "(")
	var term := _word(r, name)
	var after := _word(r, "),")
	assert_eq(float(term.get("x", -1.0)), float(open.get("x", 0.0)) + float(open.get("w", 0.0)), "the bracket against it")
	assert_eq(float(after.get("x", -1.0)), float(term.get("x", 0.0)) + float(term.get("w", 0.0)), "and the comma after it")
	# A chip's own name wears its colour without a second icon: its box is beside it.
	r.set_lines([EntryReadout.chip_line(Terms.glyph("ablating"), Terms.colour("ablating"), "%s: it burns" % name)], 400.0)
	var head := _word(r, name)
	assert_eq(head.get("ink"), Terms.colour("ablating"), "the chip's name in its colour")
	assert_eq(float(head.get("icon", 0.0)), 0.0, "and no icon of its own")
	r.free()


func test_a_tap_on_a_term_opens_its_entry_and_a_tap_off_it_falls_through() -> void:
	var r := EntryReadout.new()
	var name := _name("barrier")   # a status no keyword shares its name with, so the tap opens it alone
	r.set_lines([EntryReadout.prose_line("A plain start, then %s." % name)], 400.0)
	assert_eq(r._hits.size(), 1, "one term to tap")
	var at: Vector2 = (r._hits[0]["rect"] as Rect2).get_center()
	assert_true(r._has_point(at), "a tap on the term is the readout's")
	assert_false(r._has_point(_word(r, "plain")["at"]), "a tap on a plain word falls through to what lies under")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	r._gui_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at + Vector2(3.0, 2.0)
	r._gui_input(release)
	var tip := KeywordTip.current()
	assert_true(tip != null and tip.terms == ["barrier"], "the tap opens its tip")
	var codex := str(Terms.entry("barrier")["codex"])
	assert_true(tip != null and tip.text().contains(name) and tip.text().contains(codex.substr(0, 24)), "its name over its line from the keywords list")
	# A term in the tip opens its own in its place.
	var brittle := _name("brittle")
	r.open_tip(["brittle", "brittled"], Rect2(10, 10, 40, 20))
	assert_true(KeywordTip.current() == tip and tip.terms == ["brittle", "brittled"], "the open tip moves to the next term, both of a shared name")
	KeywordTip.close_open()
	assert_true(KeywordTip.current() == null, "and it closes")
	# A press that travels is a drag, never a tap.
	r._gui_input(press)
	release.position = at + Vector2(0.0, 40.0)
	r._gui_input(release)
	assert_true(KeywordTip.current() == null, "a drag opens nothing")
	assert_true(brittle.length() > 0, "names from the vocabulary")
	r.free()


func test_the_keywords_list_heads_each_term_with_its_icon_in_its_colour() -> void:
	var menu := PauseMenu.new()
	menu._show_page("keywords")
	var heads := 0
	var col: Node = menu._list.get_child(0)
	for c in col.get_children():
		if c is EntryReadout:
			var l: Dictionary = (c as EntryReadout).lines[0]
			if str(l.get("style", "")) == "term":
				var w := _word(c, str(l["text"]).split(" ")[0])
				assert_eq(w.get("ink"), Terms.colour(str(l["term"])), "%s in its colour" % l["text"])
			for each in (c as EntryReadout).lines:
				if str((each as Dictionary).get("style", "")) == "term":
					heads += 1   # one an entry: a keyword merged into its status's has none of its own
	var entries := 0
	for kind in PauseMenu.glossary(ContentDB.load_default()):
		entries += (kind["entries"] as Array).size()
	assert_eq(heads, entries, "a head an entry")
	menu.free()


## A full stop glued to a term never starts a row alone (the keywords list's Jammed, 30 November):
## it hangs past the edge instead, at any width.
func test_a_full_stop_after_a_term_never_wraps_alone() -> void:
	var line := "Resolve: The component shown by each Frame hit gains Jammed. Then Brittle, then Exposed."
	for width in range(160, 640, 4):
		var r := EntryReadout.new()
		r.set_lines([EntryReadout.prose_line(line, 17)], float(width))
		var starts := {}
		for w in r._words:
			var top := float(w["top"])
			if not starts.has(top) or float(w["x"]) < float(starts[top]["x"]):
				starts[top] = w
		for top in starts.keys():
			assert_false(EntryReadout._is_punctuation(str(starts[top]["text"])), "no row starts with %s at width %d" % [starts[top]["text"], width])
		r.free()


## The keywords list files every status by what it is to its unit (Ryan, 9 November), and a term's
## tip says so over it: a buff's, that a Purge takes it.
func test_the_keywords_list_files_the_statuses_by_buff_debuff_and_ability() -> void:
	var db := ContentDB.load_default()
	var seen := {}
	for kind in PauseMenu.glossary(db):
		var title := str(kind["title"])
		for e in kind["entries"]:
			var what := Effects.status_kind(Terms.engine_status(str(e[2])))
			if title.begins_with("BUFFS"):
				assert_eq(what, "buff", "%s under BUFFS is a buff" % e[0])
			elif title.begins_with("DEBUFFS"):
				assert_eq(what, "debuff", "%s under DEBUFFS is a debuff" % e[0])
			elif title.begins_with("ABILITIES"):
				assert_eq(what, "ability", "%s under ABILITIES is an ability" % e[0])
			seen[title.split(" ")[0]] = true
	for t in ["BUFFS", "DEBUFFS"]:
		assert_true(seen.has(t), "a heading for the %s" % t.to_lower())   # the abilities' too, while the list holds one: today each is a piece's own (30 November)
	assert_true(str(Terms.entry("overcharged", db)["heading"]).begins_with("BUFF"), "a buff's tip says so")
	assert_true(str(Terms.entry("ablating", db)["heading"]).begins_with("DEBUFF"), "and a debuff's")
	assert_true(str(Terms.entry("sealed", db)["heading"]).begins_with("ABILITY"), "and an ability's")


## A tip says the sum its unit carries (Ryan, 23 November: "All buffs and debuffs need to have
## their current sum mentioned in their in-game tips"): {N} filled from the unit whose readout is
## open, and {caster} with who laid it; with none open the sum's aside goes and N stands in.
func test_a_tip_fills_the_sum_its_unit_carries() -> void:
	var line := "On Hit: +1 damage per stack ({N}).\nTurn End: Reduce stacks by half, rounded down."
	assert_eq(KeywordTip.filled("overcharged", line, {"overcharged": {"N": 4}}), "On Hit: +1 damage per stack (4).\nTurn End: Reduce stacks by half, rounded down.", "the unit's sum")
	assert_eq(KeywordTip.filled("overcharged", line, {}), "On Hit: +1 damage per stack.\nTurn End: Reduce stacks by half, rounded down.", "with no unit, no aside")
	assert_eq(KeywordTip.filled("penetrate", "dealing {N} damage", {}), "dealing N damage", "a keyword's number stands as N")
	assert_eq(KeywordTip.filled("swallowed", "upon {caster} losing", {"swallowed": {"N": 2, "caster": "Floraison"}}), "upon Floraison losing", "who laid it")
	assert_eq(KeywordTip.filled("swallowed", "upon {caster} losing", {}), "upon its caster losing", "or its caster")
	var was := Templates.self_name
	Templates.self_name = ""
	assert_eq(KeywordTip.filled("lure", "Hit: Change intended target to {self}.", {}), "Hit: Change intended target to this Frame.", "{self} with no Frame open")
	Templates.self_name = Templates.self_of(Unit.mech(1, "Nemesis", Vector2i.ZERO))
	assert_eq(KeywordTip.filled("lure", "Hit: Change intended target to {self}.", {}), "Hit: Change intended target to the Nemesis.", "and the Frame open, by name (27 November)")
	Templates.self_name = was
	var db := ContentDB.load_default()
	for id in db.vocabulary.keys():
		var said := KeywordTip.filled(str(id), str(db.vocabulary[id].get("codex", "")), {})
		assert_false(said.contains("{"), "%s's tip leaves no mark unfilled: %s" % [id, said])
	KeywordTip.fills = {}


## Every glossary tip follows the standard's mechanical parts (docs/text_standard.md; Ryan,
## 24 November: "New content additions need to know and follow the format"): no semicolon, the
## words that left the text (foe, machine, enemy, blow, strike, falls), {N} on a status only where
## a line counts per stack, and a capital after every label. What a tip says is his; this only
## holds its shape.
func test_every_tip_keeps_the_standards_shape() -> void:
	var db := ContentDB.load_default()
	var gone := RegEx.new()
	gone.compile("(?i)\\b(foes?|foe's|machines?|machine's|enemy|enemies|blows?|strikes?|struck|falls|fell|felled|entry|entries)\\b")   # "entry" since 29 November: "Go with component everywhere"
	# Damage lands three ways, each its verb (Ryan, 24 November: "I like hit for N, suffer N damage,
	# and lose N hull as the format examples that we want"): "take N damage" says none of them.
	var took := RegEx.new()
	took.compile("(?i)\\b(takes?|deals?) (\\d+|\\{N\\}) (hull )?damage\\b")
	var labels := ["Turn Start", "Turn End", "Round End", "Commit", "On Hit", "When Hit", "After Hit", "After Being Hit", "Resolve",
		"When defeated", "Reboot", "Shield Broken", "Hull Damaged", "Skirmish Start", "Suppressed", "Burrowed",
		"Hit By Weapon", "Hit"]
	var shown := 0
	for kind in PauseMenu.GLOSSARY:
		for id in db.vocabulary.keys():
			var e: Dictionary = db.vocabulary[id]
			if str(e.get("category", "")) != str(kind[0]) or str(e.get("status", "")) != "implemented":
				continue
			shown += 1
			var tip := str(e.get("codex", ""))
			assert_false(tip.contains(";"), "%s: no semicolon (%s)" % [id, tip])
			var m := gone.search(tip)
			assert_true(m == null, "%s: says '%s', a word the standard retired" % [id, m.get_string() if m != null else ""])
			var t := took.search(tip)
			assert_true(t == null, "%s: says '%s': a hit is 'hit for N', the rest 'suffer N damage' or 'lose N Hull' (the standard's rule 39)" % [id, t.get_string() if t != null else ""])
			# A status that never stacks is consumed or removed, never reduced (Ryan, 24 November:
			# "non-stacking statuses shouldn't say 'reduce to 0,' they can just say 'Consumed' or
			# 'Removed' just like Shock"): one that renews, counts nothing and keeps no timer.
			if str(kind[0]) == "status":
				var sid := Terms.engine_status(str(id))
				var d: Dictionary = Effects.STATUS.get(sid, {})
				if not d.is_empty() and Effects.status_stacking(d) == "renew" and not Effects.is_timer(sid) and not Effects.is_counted(sid):
					assert_false(tip.to_lower().contains("stacks"), "%s never stacks: its tip says Consumed or Removed (%s)" % [id, tip])
			# A grant is a block (Ryan, 26 November: "I want the block of things applied to the weapon or
			# whatever to be visually blocked"): an indented line hangs under an "X Gain:" line or another
			# of its block, and "On Hit" is gone with the block's bare events.
			var in_block := false
			for raw in tip.split("\n"):
				var line := raw.strip_edges(true, false)
				if raw.begins_with(EntryReadout.BLOCK_MARK):
					assert_true(in_block, "%s: an indented line hangs under an \"X Gain:\" line: %s" % [id, tip])
				else:
					in_block = line.ends_with("Gain:") or line.ends_with("Gains:")
					# A status's line for its carrier's uses sits in their block (Ryan, 30 November:
					# "Remember 'weapons gain' and not just resolve on a chassis or buff"); a line that
					# reads the carrier being hit by another's use ("Resolve: If hit, ...") is the
					# carrier's own event, as When Hit is.
					if str(kind[0]) == "status" and not line.begins_with("Resolve: If hit,"):
						assert_false(_opens_with_use_event(line), "%s: a use's event goes under the block of what gains it, never bare: %s" % [id, line])
				assert_false(line.begins_with("On Hit:") or line.begins_with("On Weapon Hit:"), "%s: a grant's hit is \"Hit:\" in its block, a component's own too (rule 41): %s" % [id, line])
				# A carrier's own event is bare too (Ryan's mark of 28 November, B: "Reboot:",
				# "Suppressed:", "Burrowed:"), so no line of a tip opens with "On".
				assert_false(line.begins_with("On "), "%s: an event is bare, never \"On X\" (rule 10): %s" % [id, line])
				if str(kind[0]) == "status" and line.contains("{N}"):
					assert_true(line.contains("per stack ({N})"), "%s: a status's {N} follows a per-stack amount: %s" % [id, line])
				for label in labels:
					if line.begins_with(label + ": "):
						var rest: String = line.substr(label.length() + 2)
						assert_true(not rest.is_empty() and rest[0] == rest[0].to_upper(), "%s: a capital after %s: %s" % [id, label, line])
	assert_true(shown > 100, "every tip read: %d" % shown)


## A grant's block draws in from its "X Gain:" line, beside one bar (Ryan, 26 November: "I want the
## block of things applied to the weapon or whatever to be visually blocked").
func test_a_grants_block_draws_indented_beside_a_bar() -> void:
	var lines := [EntryReadout.prose_line("Weapons Gain:"), EntryReadout.prose_line("  Hit: +2 damage dealt per stack (3)."),
		EntryReadout.prose_line("  Resolve: Reduce stacks to 0."), EntryReadout.prose_line("Turn End: Removed.")]
	assert_true(bool(lines[1].get("block", false)) and str(lines[1]["text"]).begins_with("Hit:"), "an indented line is the block's, its spaces off its words")
	assert_false(bool(lines[0].get("block", false)) or bool(lines[3].get("block", false)), "the lines around it are not")
	var r := EntryReadout.new()
	r.set_lines(lines, 400.0)
	assert_eq(r._blocks.size(), 2, "a bar beside each of the block's lines")
	assert_true((r._blocks[1] as Rect2).position.y <= (r._blocks[0] as Rect2).end.y + 0.5, "the second joined to the first: one bar down the block")
	r.free()


## A Frame's text names it with {self}, never "this Frame" or "this machine" (Ryan, 27 November:
## "Use self everywhere, it's more future proof"; the text standard's rule 3): every shown text in
## content, the glossary's tips, the chassis' passives and upgrades, the components' and modules'
## words and the templates, the trigger notes the player never reads aside.
func test_shown_text_names_its_frame_with_self() -> void:
	var db := ContentDB.load_default()
	var said := RegEx.new()
	said.compile("\\b[Tt]his (Frame|machine)\\b")
	var found: Array[String] = []
	for id in db.vocabulary.keys():
		var e: Dictionary = db.vocabulary[id]
		if str(e.get("category", "")) != "trigger" and said.search(str(e.get("codex", ""))) != null:
			found.append("vocabulary %s" % id)
	for id in db.chassis.keys():
		var c: Dictionary = db.chassis[id]
		if said.search(str((c.get("passive", {}) as Dictionary).get("description", ""))) != null:
			found.append("passive %s" % id)
		for b in c.get("branches", []):
			for st in (b as Dictionary).get("steps", []):
				if said.search(str((st as Dictionary).get("description", ""))) != null:
					found.append("upgrade %s" % id)
	for id in db.components.keys():
		var comp: Dictionary = db.components[id]
		if said.search(str(comp.get("codex", "")) + " " + JSON.stringify(comp.get("text", {}))) != null:
			found.append("component %s" % id)
	for id in db.modules.keys():
		if said.search(JSON.stringify((db.modules[id] as Dictionary).get("text", {}))) != null:
			found.append("module %s" % id)
	for id in Templates.table().keys():
		if str(id) != "self.none" and said.search(JSON.stringify(Templates.table()[id].get("text", ""))) != null:
			found.append("template %s" % id)
	assert_eq(found, [] as Array[String], "every Frame's text says {self}")


## A passive, an upgrade and a module rule granted to a Frame name it where they say {self}, filled
## as they are granted, so every readout that lists them reads its name.
func test_a_granted_passive_names_its_frame() -> void:
	var u := Unit.mech(1, "Nemesis", Vector2i.ZERO)
	u.grant_passive({"id": "test_rage", "name": "Fury", "description": "Turn Start: {self} gains Rage.", "effects": [{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 0, "line": "When Hit: {self} gains 1 Heat."}]})
	var rows := Effects.describe(u)
	var row: Array = rows.filter(func(r) -> bool: return str(r[5]) == "test_rage")[0]
	assert_eq(str(row[1]), "Turn Start: The Nemesis gains Rage.", "its description names it, a capital after the label")
	var m = u.modifiers.filter(func(x) -> bool: return x.id == "test_rage")[0]
	assert_eq(str(m.effects[0]["line"]), "When Hit: The Nemesis gains 1 Heat.", "and a rule's own line")


## A status never grows itself (Ryan, 27 November, of Paradox: "I don't think stacks should be able
## to multiply themselves, so it should be the baboon applying it, as the source"; the standard's
## rule 37: "A status's trigger lives on what grants it"): no status's tip gains its own stacks.
## Its stacks come from what lays them, which says so: the Baboon's passive, the Ammit's, the
## Echidna's, the Nob's Enrage.
func test_no_status_grows_itself() -> void:
	var db := ContentDB.load_default()
	var found: Array[String] = []
	for id in db.vocabulary.keys():
		var e: Dictionary = db.vocabulary[id]
		if str(e.get("category", "")) != "status":
			continue
		var name := str(e.get("name", id))
		var own := RegEx.new()
		own.compile("\\bGains? (\\d+|\\{N\\}|a) (stacks?|%s)\\b|stacks? (gained|applied)" % name)
		for line in str(e.get("codex", "")).split("\n"):
			if own.search(line) != null:
				found.append("%s: %s" % [id, line])
	assert_eq(found, [] as Array[String], "every status's stacks come from what lays them")


## A payoff's number is its status's own (Ryan, 27 November, his A: the payoff stays on the status
## and its number moves onto it; the standard's rule 24): Paradox's count, a Sonic Needle's count
## and its bolt's Chain, Essence's step, each the one its tip says, so neither moves alone.
func test_a_payoffs_number_is_its_statuss_own() -> void:
	var db := ContentDB.load_default()
	var tip := func(id: String) -> String: return str(db.vocabulary[id].get("codex", ""))
	assert_true(tip.call("paradox").contains("At %d or more stacks" % int(Effects.STATUS["paradox"]["count"])), "Paradox's count: %s" % tip.call("paradox"))
	assert_true(tip.call("sonic_needle").contains("At %d or more stacks: The Echidna fires Chain %d" % [int(Effects.STATUS["sonic_needle"]["at"]), int(Effects.STATUS["sonic_needle"]["chain"])]), "the needle's count and Chain: %s" % tip.call("sonic_needle"))
	assert_eq(tip.call("essence").count("per %d Essence" % int(Effects.STATUS["essence"]["step"])), 2, "Essence's step, on both its flares: %s" % tip.call("essence"))



## Every passive, upgrade step and module rule follows the standard's mechanical parts, as the
## glossary's tips and the Sprite moves' lines do (docs/text_standard.md; the terminology line's
## pass of 30 November): no semicolon, none of the words that left the text, the three damage
## verbs, an event bare with a capital after its label, and a grant's indented line under its
## "X Gain:" line. What a line says is Ryan's; this holds its shape. A chassis in design and a
## module rule not yet built are not shown, so not read.
func test_every_passive_upgrade_and_module_rule_keeps_the_standards_shape() -> void:
	var db := ContentDB.load_default()
	var gone := RegEx.new()
	gone.compile("(?i)\\b(foes?|foe's|machines?|machine's|enemy|enemies|blows?|strikes?|struck|falls|fell|felled|entry|entries)\\b")
	var took := RegEx.new()
	took.compile("(?i)\\b(takes?|deals?) (\\d+|\\{N\\}) (hull )?damage\\b")
	var labels := ["Turn Start", "Turn End", "Round Start", "Round End", "Commit", "Hit", "When Hit", "After Hit", "After Being Hit", "Resolve",
		"When defeated", "Reboot", "Shield Broken", "Hull Damaged", "Skirmish Start", "Roll", "Barrier", "Buffed"]
	var texts: Array = []   # [where, text, whether a use's event must sit in a block]
	for id in db.chassis.keys():
		var c: Dictionary = db.chassis[id]
		if str(c.get("status", "")) == "planned":
			continue
		var p: Dictionary = c.get("passive", {}) if c.get("passive") is Dictionary else {}
		if not p.is_empty():
			texts.append(["%s's passive" % id, str(p.get("description", "")), true])
		# An armament's own line (the Macaque's offhand) is the tip its name opens, what the weapon
		# it rides gains, so it reads bare, as a keyword's own line does.
		for eff in p.get("effects", []):
			if eff is Dictionary and eff.has("description"):
				texts.append(["%s's %s" % [id, eff.get("name", "")], str(eff["description"]), false])
		for b in c.get("branches", []):
			for i in range((b as Dictionary).get("steps", []).size()):
				var st: Dictionary = b["steps"][i]
				texts.append(["%s's %s %d" % [id, b.get("name", ""), i + 1], str(st.get("description", "")), true])
				for eff in st.get("effects", []):
					if eff is Dictionary and eff.has("description"):
						texts.append(["%s's %s" % [id, eff.get("name", "")], str(eff["description"]), false])
	for id in db.modules.keys():
		var t = (db.modules[id] as Dictionary).get("text", null)
		if t is Dictionary and str(t.get("status", "implemented")) == "implemented":
			texts.append(["the %s module" % id, str(t.get("description", "")), true])
	for pair in texts:
		var where := str(pair[0])
		var text := str(pair[1])
		assert_false(text.contains(";"), "%s: no semicolon (%s)" % [where, text])
		var m := gone.search(text)
		assert_true(m == null, "%s: says '%s', a word the standard retired (%s)" % [where, m.get_string() if m != null else "", text])
		assert_true(took.search(text) == null, "%s: a hit is 'hit for N', the rest 'suffer N damage' or 'lose N' (rule 39): %s" % [where, text])
		var in_block := false
		for raw in text.split("\n"):
			var line := raw.strip_edges(true, false)
			if raw.begins_with(EntryReadout.BLOCK_MARK):
				assert_true(in_block, "%s: an indented line hangs under an \"X Gain:\" line: %s" % [where, text])
			else:
				in_block = line.ends_with("Gain:") or line.ends_with("Gains:")
				# A use's event sits in the block of what gains it (Ryan, 30 November: "Remember
				# 'weapons gain' and not just resolve on a chassis or buff").
				if bool(pair[2]):
					assert_false(_opens_with_use_event(line), "%s: a use's event goes under the block of what gains it, never bare: %s" % [where, line])
			assert_false(line.begins_with("On "), "%s: an event is bare, never \"On X\" (rule 10): %s" % [where, line])
			for label in labels:
				if line.begins_with(label + ": "):
					var rest: String = line.substr(label.length() + 2)
					assert_true(not rest.is_empty() and rest[0] == rest[0].to_upper(), "%s: a capital after %s: %s" % [where, label, line])
	assert_true(texts.size() > 60, "every passive, step and module rule read: %d" % texts.size())


## Does a line open with one of a use's events (rule 31: Commit, Hit, After Hit, After Being Hit,
## Resolve)? On a passive, a step, a module or a status, such a line belongs in the block of what
## gains it ("Weapons Gain:", "All Components Gain:", a piece's own name); a component's own line
## may be bare, the use being its own.
static func _opens_with_use_event(line: String) -> bool:
	for ev in ["Commit", "Hit", "After Hit", "After Being Hit", "Resolve"]:
		if line.begins_with(ev + ": "):
			return true
	return false


## Every Sprite move's line follows the standard's mechanical parts, as the glossary's tips do
## (docs/text_standard.md; rule 27, Ryan's mark of 28 November: "That's the prose we should be
## cutting"): no semicolon, none of the words that left the text, the three damage verbs, and a
## capital after every label. What a line says is his; this holds its shape.
func test_every_sprite_moves_line_keeps_the_standards_shape() -> void:
	var db := ContentDB.load_default()
	var gone := RegEx.new()
	gone.compile("(?i)\\b(foes?|foe's|machines?|machine's|enemy|enemies|blows?|strikes?|struck|falls|fell|felled|entry|entries)\\b")
	var took := RegEx.new()
	took.compile("(?i)\\b(takes?|deals?) (\\d+|\\{value\\}|\\{damage\\}) (hull )?damage\\b")
	var labels := ["Turn Start", "Turn End", "Round Start", "Round End", "Commit", "When Hit", "After Hit", "Resolve", "When defeated", "Hit"]
	var read := 0
	for id in db.foes.keys():
		var f: Dictionary = db.foes[id]
		var moves: Array = (f.get("actions", []) as Array).filter(func(a) -> bool: return str(a.get("status", "")) == "implemented")
		var fall = f.get("on_death", {})
		if fall is Dictionary:
			for k in ["act", "blow"]:
				if (fall as Dictionary).get(k) is Dictionary:
					moves.append(fall[k])
		for a in moves:
			var text := str(a.get("text", ""))
			if text.is_empty():
				continue
			read += 1
			assert_false(text.contains(";"), "%s's %s: no semicolon (%s)" % [id, a.get("name", ""), text])
			var m := gone.search(text)
			assert_true(m == null, "%s's %s: says '%s', a word the standard retired (%s)" % [id, a.get("name", ""), m.get_string() if m != null else "", text])
			assert_true(took.search(text) == null, "%s's %s: a hit is 'hit for N', the rest 'suffer N damage' or 'lose N' (rule 39): %s" % [id, a.get("name", ""), text])
			for line in text.split("\n"):
				for label in labels:
					if line.begins_with(label + ": "):
						var rest: String = line.substr(label.length() + 2)
						assert_true(not rest.is_empty() and rest[0] == rest[0].to_upper(), "%s's %s: a capital after %s: %s" % [id, a.get("name", ""), label, line])
	assert_true(read > 50, "every move with a rule read: %d" % read)


## Every Sprite and Every Frame are each one name for both sides' uses (the standard's rule 2; Ryan,
## 30 November, his yes to the Sprites' entry): a tap on either opens the reach's tip and the Sprite
## move's, so a Sprite's rally reads its own entry beside the weapon's.
func test_every_sprite_and_every_frame_each_open_both_sides_entries() -> void:
	Terms.reset()
	var db := ContentDB.load_default()
	for pair in [["every_foe", "every_sprite"], ["every_ally", "all"]]:
		var name := str(db.vocabulary[pair[0]]["name"])
		assert_eq(name, str(db.vocabulary[pair[1]]["name"]), "%s and %s share a name" % pair)
		var runs := Terms.split("Target: %s" % name)
		var ids: Array = runs.back()["terms"] if not runs.is_empty() else []
		assert_true(ids.has(pair[0]) and ids.has(pair[1]), "a tap on %s opens both: %s" % [name, str(ids)])
	var rally := Terms.split(Templates.say("move.target", {"whom": Templates.say("foe_target.every_foe")}))
	assert_true((rally.back()["terms"] as Array).has("every_sprite"), "a Sprite's rally names its own entry")


## A chip's mark is an SVG to the house standard (Ryan, 5 December: "let's go with your
## recommendation, custom svg"): every term's mark but the die's reach marks has one, each
## rasterises at a chip's size on the phone, and each ships as it is (a "keep" import beside it,
## since an imported SVG would ship only as a texture). The die's grammar stays lines.
func test_every_chip_mark_is_an_svg_that_ships_and_draws() -> void:
	var marks: Array[String] = []
	for f in DirAccess.get_files_at(Glyphs.MARK_DIR):
		if f.ends_with(".svg"):
			marks.append(f.get_basename())
	assert_true(marks.size() > 60, "the marks are there: %d" % marks.size())
	for id in Terms.TABLE.keys():
		var g := Terms.glyph(str(id))
		if g.is_empty() or g.begins_with("aim_"):
			continue
		assert_true(Glyphs.has_mark(g), "%s's mark (%s) is an SVG" % [id, g])
	for marks_at in Terms.STACK_GLYPHS.values():
		for g in marks_at:
			assert_true(Glyphs.has_mark(str(g)), "the state mark %s is an SVG" % g)
	for g in marks:
		var imp := FileAccess.get_file_as_string(Glyphs.MARK_DIR + g + ".svg.import")
		assert_true(imp.contains("importer=\"keep\""), "%s ships as it is" % g)
		var t := Glyphs.mark_texture(g, 36)
		assert_true(t != null and t.get_width() == 36, "%s rasterises at a chip's size on the phone" % g)
		var img := t.get_image()
		var inked := 0
		var soft := 0
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var a := img.get_pixel(x, y).a
				if a > 0.5:
					inked += 1
				elif a > 0.05:
					soft += 1
		assert_true(inked > 60, "%s holds ink at that size" % g)
		assert_true(soft > 0, "%s's edges are smoothed" % g)
		assert_eq([img.get_pixel(0, 0).a, img.get_pixel(35, 35).a], [0.0, 0.0], "%s keeps its margin" % g)
	for g in ["weapon", "equipment", "vent", "aim_direct", "aim_every_foe"]:
		assert_false(Glyphs.has_mark(g), "the die's %s stays its lines" % g)


## The bare skull is Death's (Ryan, 5 December: "Don't use the skull for anything other than
## death"; a death's rider adds to it, 6 December): no term wears it bare, and a status a weapon carries (Primed, Charged, Supercooled) wears a
## mark of its own beside the status it lays ("we could add a little something to it like how pinned
## does it").
func test_the_skull_is_deaths_alone_and_a_carried_status_has_its_own_mark() -> void:
	for id in Terms.TABLE.keys():
		assert_ne(Terms.glyph(id), "skull", "%s wears no skull" % id)
	assert_true(Glyphs.has_mark("skull"), "Death's chip keeps it")
	for pair in [["primed", "ablate"], ["charged", "shocked"], ["supercooled", "cryo"]]:
		assert_ne(Terms.glyph(pair[0]), Terms.glyph(pair[1]), "%s is not %s's mark" % pair)
	assert_eq(Terms.glyph("risen"), "rises", "Undying wears the mark of a foe that rises")
