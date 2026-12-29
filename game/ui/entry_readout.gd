class_name EntryReadout
extends Control

## The die's hold (Ryan, 25 and 26 October): the entry showing, alone, its iconography as text
## ("it just turns the iconography into text, basically"). Its place on the die and its name,
## what holds on it now (a cooldown with its turns left, a foe's switch-off, corruption), its
## codex, then a line for each mark the die carries: its number as the die prints it, its heat
## and its costs, its target, then its keywords (how it lands, what it leaves on each foe hit,
## Rapid's or Instant's turn after), then its own rules and a written-out grant's (each by its own
## mark; "unique effects last"), then its tags. A number the live sources have moved off the component's own is
## coloured rather than its sources listed (Ryan, 26 October: listing them "reads to me like
## we're expecting the player to do math"; "just change the font colour and add the arrow"):
## green where the change is good for its unit, the red-red (LOSS) where it is bad (more heat, a
## smaller blow), relative to the unit and never to the player ("Positive and negative are
## always relative to the unit"), its arrow attached to the number that moved, so a split
## weapon's smaller blow and its extra strike each say so ("Skua should have down on the damage
## and up on the count"), and it reads without the hue. What a keyword means is the keywords list's (the pause menu,
## and the button under the eye). No flavour yet.
##
## A term the keywords list defines reads bold in its colour with its icon before it, wherever
## shown text names it (Ryan, 30 October: "in codex and help text, we should be highlighting
## keywords in their colour when applicable, and even including the iconography"; "Try bold in
## the colour first, and I'll judge"), the colour and the icon the one table's (Terms); a tap on
## it opens its entry where it stands (KeywordTip; "Tapping a keyword is exactly what we need").
## The readout claims a tap on a term alone, so every other tap falls through as it did.

## The content width at the readout's panel width (460, less the panel's margins).
const WIDTH := 432.0
const LEADING := 3.0      # between two lines of text
const BREATH := 9.0       # between the name block and the effects, and before the tags
const ARROW_GAP := 2.0    # between a moved number and its arrow
const BAR_X := 74.0       # a gauge's bar, after its label
const BAR_W := 220.0
const BAR_H := 13.0
const CHIP := 22.0        # a chip's box, its text beside it
const CHIP_INDENT := 32.0
const MARK_GAP := 4.0     # between two marks at a line's head
const MARKED := ["effect", "rule"]   # the lines that share the marks' column, when any of them has a mark
const PASSIVE_PX := 15    # a number in a passive box mark
const ICON := 0.86        # a term's icon, a share of its text's size
const ICON_GAP := 3.0     # between a term's icon and its word
const TAP_GROW := 6.0     # a term's tap area past its word, for a thumb
const TAP_SLOP := 14.0    # how far a press may travel and still be a tap
## A grant's block (Ryan, 26 November: "I want the block of things applied to the weapon or whatever
## to be visually blocked, so it's clear when subsequent lines are part of the grant or not"): a tip's
## line that opens with two spaces belongs to the "X Gain:" line above it, drawn indented beside a bar.
const BLOCK_MARK := "  "
const BLOCK_INDENT := 20.0  # a block's words, in from the line above
const BLOCK_BAR_X := 6.0    # its bar, down the indent's middle
const BLOCK_BAR_W := 3.0

var lines: Array = []   # the readout as built, each {style, text, parts, place}: what tests read
var _words: Array = []  # the words as laid out, each {text, font, px, ink, at, arrow, w, icon, glyph, terms}
var _bars: Array = []   # the gauges as laid out, each {rect, frac, colour, now, top, after}
var _chips: Array = []  # the chips' boxes as laid out, each {rect, glyph, colour, frame}
var _pulsing := false   # a coming chip or a gauge's coming change on show: drawn again every frame, so it breathes
var _hits: Array = []   # the terms as laid out, each {rect, terms}: where a tap opens one
var _blocks: Array = [] # a grant's block bars as laid out, each a Rect2
var _press_at := Vector2.ZERO
var _press_terms: Array = []


func _init() -> void:
	# A tap lands here on a term alone (_has_point), so the rest falls through to what lies under.
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(_delta: float) -> void:
	if _pulsing and is_visible_in_tree():
		queue_redraw()   # on the field's one clock (UnitView.PENDING_RATE), so the readout breathes with the board


## The quieter face's ink: halfway from the ink to the muted grey (the tags row).
static func hint_ink() -> Color:
	return Palette.INK.lerp(Palette.MUTED, 0.5)


## The readout's lines for `f`, the entry as its machine shows it now (Skirmish.shown_face), at
## `place` on its die (from one). `shown` is its blow as the die prints it, one strike's
## (Skirmish.shown_number: every modifier in; -1, the entry's own), `base` the component as
## built, whose numbers a highlight is read against, `states` what holds on it now, `grants`
## the written-out grants' lines (Effects.printed_grants), `types` what kind of piece it is on
## its machine (face_types), beside its name; its tags are the shown entry's, a passive's
## change in. A state is its words, or [words, mark()] when the die shows a mark for it (the
## lock, the corruption); `extra` is what the screen adds for a mark the die prints from its
## machine (a stepping die's next chamber), each a line with its mark, after the entry's own.
static func lines_for(f: Face, place: int, shown: int, base: Face, states: Array, grants: Array, db: ContentDB, types: Array = [], extra: Array = [], cooldown: int = -1) -> Array:
	var out: Array = []
	if f == null:
		return out
	var comp: Dictionary = db.components.get(f.component, {}) if not f.component.is_empty() else {}
	var title := entry_name(f, db).to_upper() if not f.component.is_empty() else f.describe().to_upper()
	out.append({"style": "title", "text": title, "place": Hud.roman(place), "type": ", ".join(PackedStringArray(types))})
	for st in states:
		# One line a state, so the mark the die shows for it (the lock, the corruption) stands at its head.
		if st is Array and (st as Array).size() >= 2:
			out.append(marked(text_line("state", str(st[0])), [st[1]]))
		else:
			out.append(text_line("state", str(st)))
	var codex := Templates.with_self(str(comp.get("codex", "")))   # {self}: the Frame whose die it is, by name (Templates.self_name)
	if not codex.is_empty():
		out.append(text_line("codex", codex))
	out.append_array(effects_of(f, shown, base, cooldown))
	out.append_array(extra)
	for g in grants:
		# A rule its machine writes on the entry (the Gearing's spill, Effects.written_rules), by its
		# mark in the Ability's hexagon: here alone, the die wearing no chip for it.
		out.append(marked(text_line("rule", str(g), "rule"), [source_mark(DieFaceView.rule_mark(f, "spills"), "ability", DieFaceView.rule_ink())]))
	if not f.tags.is_empty():
		var names: Array[String] = []
		for t in f.tags:
			names.append(capital(t))
		out.append(text_line("tags", Templates.say("readout.tags", {"tags": ", ".join(names)})))
	return out


## What the entry does, a line each: its number as the die prints it (`shown`), its heat (or its
## ammo) and its costs beside it, its target (Ryan, 26 October: "Swap heat and target places"), then its keywords below
## them, how it lands, what it leaves on each foe hit, Rapid's or Instant's turn after, then its own
## rules (Face.rule_phrases). `base`, the component as built, is what each number is read
## against; null reads `f` as its own. Each line carries its group, for the codex's three lines:
## "attr" (its number, its heat and ammo, its target), "kw" (its keywords) and "rule" (its own
## rules).
## `cooldown`: the rounds a spend darkens it as its machine has it (Skirmish.cooldown_of, the
## Kite's two); -1 reads the entry's own.
static func effects_of(f: Face, shown: int = -1, base: Face = null, cooldown: int = -1) -> Array:
	var out: Array = []
	if base == null:
		base = f
	# Each line carries the die's mark it says in words (Ryan, 2 November: every icon on a die face
	# represented in the popup): the big glyph on what the piece is, a keyword's chip on its line,
	# each rule's own mark on its lines (DieFaceView.rule_mark), the marks beside the heat on theirs,
	# the three hexes on whom it is spent on; a chip in the colour and the frame of whence it came,
	# as the rail draws it (DieFaceView.source_look).
	var main := mark(Glyphs.primary_for(f), Palette.HUD, false)
	var does: Dictionary = {}   # what a buff does, a line of its own under its target (rule 18)
	if f.kind == Face.Kind.BLANK:
		# The title names what was there; the line says what the blank does.
		if f.disabled:
			out.append(marked(text_line("effect", capital(f.describe()), "attr"), [main]))
		else:
			out.append(marked(text_line("effect", Templates.say("readout.blank_empty"), "attr"), [main]))
		return out
	# Its number one hit's, read against the component's own (Ryan, 10 December: "going back to
	# {modified base} x hits instead of total"), and what the fight moved off the component's own blow
	# in a bracket after it (9 December: "{total} ({base} + {total modifiers})"); its hits the line
	# under it, headed by their mark as every other line is by its own (19 December: "On the die
	# readout, put the hits marker the line under, just like any other icon"), a split weapon's extra
	# hit a gain under its smaller number (26 October).
	match f.kind:
		Face.Kind.ATTACK:
			if f.is_debuff():
				out.append(marked(parts_line("effect", Templates.parts("kind.debuff"), "attr"), [main]))
			else:
				var own := printed_blow(base)
				var n: int = shown if shown >= 0 else printed_blow(f)
				out.append(marked(parts_line("effect", Templates.parts("kind.attack", {"n": num(str(n), n, own)}) + moved_by(n, own), "attr"), [main]))
			var hits := hits_line(f.strikes, base.strikes, Palette.HUD)
			if not hits.is_empty():
				out.append(hits)
		Face.Kind.BUFF:
			# Its kind by its name, the word a Sprite's buff move says (Ryan's mark of 28 November, the
			# text standard's rule 18: "Attack N, Buff or Debuff, the same three words on both sides");
			# what it does is a line of its own under its target (does).
			out.append(marked(parts_line("effect", Templates.parts("kind.buff"), "attr"), [main]))
			if f.act_again:
				does = marked(text_line("effect", capital(Templates.say("rule.act_again")), "kw"), [_rule_mark(f, "act_again")])
			elif f.turns_die:
				does = marked(text_line("effect", capital(Templates.say("rule.turns_die")), "kw"), [_rule_mark(f, "turns_die")])
			elif not f.buff_status.is_empty():
				# A buff that grants no status (the Retrocausal Shroud, the Immelmann Booster) is its kind
				# alone, as a debuff's line is, its keywords and its rules saying what it does.
				var status_name := Effects.status_name(f.buff_status)
				# What a buff grants against the component's own; one that spends a count for its
				# stacks (the Quintessence Tap) grants what it would take now, its own rule and no change
				# a live source made, so its number reads plain.
				var own_stacks := f.buff_stacks if not f.spends.is_empty() or f.passes_heat else base.buff_stacks
				var stacks := num(str(f.buff_stacks), f.buff_stacks, own_stacks)
				# Whom first, then what it gains, the number first (rule 16: "The target gains 2
				# Empowered"); a targeting mode over every Frame names its group by its term.
				var line := Templates.parts("readout.grants", {"status": status_name, "n": stacks})
				if f.targets == Face.Target.EVERY_ALLY or f.targets == Face.Target.EVERY_OTHER_ALLY:
					var group := "every_ally" if f.targets == Face.Target.EVERY_ALLY else "every_other_ally"
					line = Templates.parts("readout.grants_group", {"group": str(ContentDB.load_default().vocabulary.get(group, {}).get("name", group)), "status": status_name, "n": stacks})
				# Phased lands as the round ends (Ryan, 15 November: "all sources of Phased should say 'at
				# the end of this round, grant Phased'"), save in the trial that grants it at once.
				if f.buff_status == "phased" and not Skirmish.phase_at_once:
					line = Templates.parts("readout.grants_round_end", {"status": status_name})
				if f.buff_rounds > 1:
					line.append(word(Templates.say("count.rounds", {"n": f.buff_rounds})))
				# The status's chip at the line's head, as the die's rail carries it with its stacks
				# (DieFaceView.status_chip): the words themselves wear no second icon.
				var granted := DieFaceView.status_chip(f)
				if not granted.is_empty():
					for p in line:
						_bare(p)
				does = marked(parts_line("effect", line, "kw"), [mark(Terms.glyph(granted), Terms.colour(granted))] if not granted.is_empty() else [])
		Face.Kind.SHIELD:
			if f.fills_shield:
				out.append(marked(text_line("effect", capital(Templates.say("entry.fills_shield")), "attr"), [main, _rule_mark(f, "fills_shield")]))
			else:
				out.append(marked(parts_line("effect", _capital_first(Templates.parts("entry.shield", {"n": num(str(f.power), f.power, base.power)})), "attr"), [main]))
			if f.vents > 0:
				# A shield that also cools (the Sutler's Hoist), the cooling first: its number under
				# the steam the die draws off the shield's top (Ryan, 3 November).
				out.append(marked(parts_line("effect", Templates.parts("readout.vent_first", {"n": num(str(f.vents), f.vents, base.vents)}), "attr"), [mark("vent", Palette.HUD, false)]))
		Face.Kind.VENT:
			# A reload is a vent that cools nothing, its ammo its number, the shells' mark its whole
			# main mark (Ryan, 2 November: one piece on one machine wears no main mark of its own).
			if f.power <= 0 and f.reloads_ammo > 0:
				out.append(_loads_line(f, base))
			else:
				out.append(marked(parts_line("effect", _capital_first(Templates.parts("entry.vent", {"n": num(str(f.power), f.power, base.power)})), "attr"), [main]))
				if f.reloads_ammo > 0:
					out.append(_loads_line(f, base))
	if f.ammo > 0:
		# A forging machine's gun (the Musk Ox's): its price in ammo, by the shells' mark.
		var ammo := Templates.parts("readout.ammo_dry" if f.dry else "readout.ammo", {"n": num(str(f.ammo), f.ammo, base.ammo, true)})
		out.append(marked(parts_line("effect", ammo, "attr"), [mark("ammo", Palette.LOSS if f.dry else Palette.SELECT, false)]))
	if f.heat > 0 or base.heat > 0:
		# The costs, each by the mark the die prints it with along its foot (Ryan, 2 November).
		out.append(marked(parts_line("effect", Templates.parts("readout.heat", {"n": num(str(f.heat), f.heat, base.heat, true)}), "attr"), [mark("heat", Palette.HEAT, false)]))
	# The entry's costs past heat, beside it as the die prints them (Ryan, 26 October: Volatile a
	# cost printed beside the heat, a keyword with a chip until then, and a shield cost beside it):
	# the hull a spend bites, the shield it takes first. Less is the gain.
	if f.volatile > 0 or base.volatile > 0:
		out.append(marked(parts_line("effect", Templates.parts("readout.hull_cost", {"n": num(str(f.volatile), f.volatile, base.volatile, true)}), "attr"), [mark("hull", Palette.HULL, false)]))
	if f.shield_cost > 0 or base.shield_cost > 0:
		var shield_cost := Templates.parts("readout.shield_cost_short" if f.short else "readout.shield_cost", {"n": num(str(f.shield_cost), f.shield_cost, base.shield_cost, true)})
		out.append(marked(parts_line("effect", shield_cost, "attr"), [mark("shield", Palette.LOSS if f.short else Palette.SHIELD, false)]))
	if not f.spends.is_empty():
		# A count its machine spends for its stacks (the Quintessence Tap's Essence): what it would take
		# now, by the count's own mark, as the die prints it along its foot.
		var spent_term := Terms.of_status(f.spends)
		var spent := Templates.parts("readout.consumes_short" if f.short else "readout.consumes", {"n": f.buff_stacks, "status": Face.status_name(f.spends)})
		out.append(marked(parts_line("effect", spent, "attr"), [mark(Terms.glyph(spent_term), Palette.LOSS if f.short else Terms.status_colour(f.spends), false)]))
	# The rounds it goes dark once spent, a cost by its clock along the die's foot (Ryan, 2
	# November: "Cooldown should be a cost in the bottom section as well").
	var cd := cooldown if cooldown >= 0 else f.cooldown_rounds()
	if cd > 0:
		var clock := Templates.parts("readout.cooldown", {"n": num(str(cd), cd, base.cooldown_rounds(), true)})
		_bare(clock[0])
		out.append(marked(parts_line("effect", clock, "attr"), [mark("cooldown", Palette.INK, false)]))
	# Whom it is aimed at, headed by the targeting mark the die draws under its number
	# (Glyphs.aim_for: a line of fire for Direct, lobbed for Indirect, the enemy's formation lit for
	# Every Foe; the three hexes for a piece spent
	# on machines, under an arch for Every Ally and Every Other Ally), bare as the mark is. An area past the
	# target is its keyword's line (Spread, Penetrate), as the die chips it.
	# The words bare: the reach's term stays a term (tap it), its icon the line's own mark, never
	# a second one shrunk into the words (the formation reads as a blob at the text's size).
	var aimed := (Templates.say("target.every_foe") if f.reach == Face.Reach.EVERY_FOE else Templates.say("target.enemy", {"reach": capital(Face.REACH_NAMES[f.reach])})) if f.kind == Face.Kind.ATTACK else whom(f)
	var target := parts_line("effect", [_bare(word(aimed))], "attr")
	var aim := Glyphs.aim_for(f)
	if not aim.is_empty():
		marked(target, [mark(aim, Palette.HUD, false)])
	out.append(target)
	if not does.is_empty():
		out.append(does)
	var land: Array = []   # how it lands
	var lays: Array = []   # what it leaves on each foe hit
	var after: Array = []  # Rapid's or Instant's turn
	for kl in f.keyword_lines():
		# Each line of a keyword, under its own condition (a merge's further line beside its own).
		var k := int(kl["keyword"])
		var n := int(kl["number"])
		var own := 0 if kl.get("extra", false) else base.number_of(k)   # what the component prints, so a change reads as one
		# Its name as the list writes it (Every Foe), so the word is the term's and taps open it.
		var label := Face.keyword_label(k).capitalize()
		var gate := Effects.gate_text(kl["gate"]) if not (kl["gate"] as Dictionary).is_empty() else ""
		# The keyword's chip, as the die boxes it, the gate's mark beside it when a gate is the entry's
		# own rule; the chip is the term's icon, so the word itself wears none.
		var kw_name: String = Face.KEYWORD_NAMES[k]
		var chip := [source_mark(DieFaceView.chip_glyph(kw_name), str(f.keyword_from.get(k, "")), Glyphs.colour_for(kw_name))]
		if not gate.is_empty():
			chip.append(_rule_mark(f, "gates"))
		var line: Dictionary
		if Face.KEYWORD_STATUS.has(k):
			var numbered := [Face.Keyword.ABLATE, Face.Keyword.CRYO, Face.Keyword.BRITTLE, Face.Keyword.SAP, Face.Keyword.VOLATILE_GAS, Face.Keyword.AFTERSHOCK].has(k) and n > 0
			var count: Dictionary = num(str(n), n, own) if numbered else {}
			# The line is its chip on the die (Ryan's mark of 28 November, the text standard's rule 19:
			# "Apply Ablate 2 on hit" became "Ablate 2"); a gate, the line's own condition, says where it lands.
			var parts: Array
			if gate.is_empty():
				parts = Templates.parts("term.count", {"term": label, "n": count}) if numbered else [word(label)]
			else:
				parts = Templates.parts("readout.apply_n", {"keyword": label, "n": count, "where": word(gate)}) if numbered \
					else Templates.parts("readout.apply", {"keyword": label, "where": word(gate)})
			_bare(parts[0])
			lays.append(marked(parts_line("effect", parts, "kw"), chip))
		elif Face.ACT_AGAIN_KEYWORDS.has(k):
			after.append(marked(parts_line("effect", [_bare(word(label))], "kw"), chip))
		elif k in [Face.Keyword.LURE, Face.Keyword.DISRUPT]:
			lays.append(marked(parts_line("effect", [_bare(word(label))], "kw"), chip))
		elif k in [Face.Keyword.DISPEL, Face.Keyword.CHAIN] or (Face.AREA_KEYWORDS.has(k) and not f.is_debuff()):
			# Area by shape, numbered (Ryan, 28 October): what each foe past the target takes, its
			# change from the component's own marked as every number's is (the drum's Spread 1);
			# Chain's the same, what each Shocked conductor takes, plain (29 October: no strike is
			# aimed at it, so its charge stands), a debuff's too; and a Purge's stacks off each buff.
			var counted := Templates.parts("term.count", {"term": label, "n": num(str(n), n, own)})
			_bare(counted[0])
			(lays if k == Face.Keyword.DISPEL else land).append(marked(parts_line("effect", counted, "kw"), chip))
		else:
			land.append(marked(parts_line("effect", [_bare(word(label))], "kw"), chip))
	out.append_array(land)
	out.append_array(lays)
	out.append_array(after)
	var said := {}   # the rules' kinds with a line of their own
	for l in f.rule_lines():
		var kind := str(l[0])
		said[kind] = true
		out.append(marked(text_line("rule", capital(str(l[1])), "rule"), [_rule_mark(f, kind)]))
	# A rule the die marks with no line of its own (a charged form's act again or full shield): its
	# mark on what the piece does, so every mark the die shows heads a line.
	for kind in f.rule_kinds():
		if said.has(kind) or DieFaceView.rule_mark(f, kind).is_empty():
			continue
		var m := _rule_mark(f, kind)
		var on_a_line := out.any(func(l: Dictionary) -> bool: return (l.get("marks", []) as Array).any(func(x: Dictionary) -> bool: return str(x.get("glyph", "")) == str(m["glyph"])))
		if not on_a_line:
			marked(out[0], [m])
	return out


## A rule's mark at its line's head, as the die draws it: its own mark (DieFaceView.rule_mark) in its
## colour (DieFaceView.rule_colour: the rules' ink, or the status it names) in a box, or in the colour
## and the frame of whence it came where its machine wrote it on the entry (Face.rule_from); the
## cooling of its own machine bare in the cooling's blue, and a count it spends bare in that count's
## colour, each as the die's foot prints it.
static func _rule_mark(f: Face, kind: String) -> Dictionary:
	if kind == "self_vent":
		return mark("coolant", Palette.COOL, false)
	if kind == "spends":
		return mark(Terms.glyph(Terms.of_status(f.spends)), Terms.status_colour(f.spends), false)
	return source_mark(DieFaceView.chip_glyph(DieFaceView.rule_mark(f, kind)), str(f.rule_from.get(kind, "")), DieFaceView.rule_colour(f, kind))


## A reload's line: the ammo it adds, by the shells' mark.
static func _loads_line(f: Face, base: Face) -> Dictionary:
	return marked(parts_line("effect", _capital_first(Templates.parts("entry.reloads", {"n": num(str(f.reloads_ammo), f.reloads_ammo, base.reloads_ammo)})), "attr"), [mark("ammo", Palette.SELECT, false)])


## Parts with the first one's first letter a capital: a template the compact line runs on in
## lower case ("shield {n}") heading a readout's line.
static func _capital_first(parts: Array) -> Array:
	if not parts.is_empty():
		parts[0]["text"] = capital(str(parts[0]["text"]))
	return parts


## A part whose terms wear no icon of their own: its line's mark is the icon.
static func _bare(p: Dictionary) -> Dictionary:
	p["icon"] = false
	return p


## The codex's row for a component (Ryan, 26 October: "each component row has a line for basic
## attributes, a line for keywords, and a line for unique component effects"): its name, its
## type (face_type) and its tags beside it, then the hold's lines joined by group, at the
## component's own numbers, and after its own `rules`, [NAME, text] pairs (its passive, then each
## step on it), each under its name. A line with nothing to say is left out. `live` (the die's
## view: SkirmishScreen._live_faces) reads the entry as the fight has it (Ryan, 2 December:
## "showing the faces AS THEY ARE NOW"): what holds on it a line each under its name with the
## die's mark for it, its numbers as it would deal them now, each a live source moved lit against
## the piece as built.
static func codex_lines(f: Face, db: ContentDB, rules: Array = [], live: Dictionary = {}) -> Array:
	var title := entry_name(f, db).to_upper() if not f.component.is_empty() else f.describe().to_upper()
	var tags: Array[String] = []
	for t in f.tags:
		tags.append(capital(t))
	var out: Array = [{"style": "name", "text": title, "type": face_type(f), "tags": ", ".join(tags), "parts": [word(title)], "place": ""}]
	for st in live.get("states", []):
		if st is Array and (st as Array).size() >= 2:
			out.append(marked(text_line("state", str(st[0])), [st[1]]))
		else:
			out.append(text_line("state", str(st)))
	var marks := effects_of(f, int(live.get("shown", -1)), live.get("base", null), int(live.get("cooldown", -1)))
	# A burrower's drill (the Mole's Inertia Drill): what it does is its machine's burrow rule,
	# said on its own row in the templates' words, at the rule's numbers.
	var burrow := db.burrow_of_piece(f.component) if db != null else {}
	if not burrow.is_empty():
		marks.append(text_line("rule", capital(Templates.say("rule.drill", {"laid": str(Effects.status_name("applied_momentum"))})), "rule"))
	out.append_array(joined(marks))
	for r in rules:
		out.append_array(titled_lines(str(r[0]), str(r[1])))
	return out


## What kinds of piece an entry is on its machine, for the die's hold: the engine's kinds
## (Effects.kinds_of), its own then any a passive adds there (Ryan, 26 October: "Hybrid cases can
## exist. Such as the steam vents, they get tagged as a hybrid 'vent, weapon' on that machine";
## "If a passive or other effect alters labels or tags, the same rule applies"), so the label
## and the rules read one source. `f` is the entry as the machine shows it, its rewrites in, so
## the drum's shot from a debuff reads as the weapon it fires as. The codex reads the component
## as built and never asks this.
static func face_types(f: Face, u = null) -> Array[String]:
	var out: Array[String] = []
	for k in Effects.kinds_of(u, f):
		out.append(capital(k))
	return out


## What kind of piece an entry is as built, as its main icon on the die says it (Ryan, 26
## October: "Face type is either Weapon, Shield, Vent, or Equipment. Equipment is the label for
## all 4 forms of buff and debuff faces"); a blank is none.
static func face_type(f: Face) -> String:
	var own := Effects.kinds_of(null, f)
	return capital(own[0]) if not own.is_empty() else ""


## Lines of one group each, in the order attributes, keywords, rules, each a group's lines' parts
## run together with a dot between: the codex's way of saying what the hold says a line a mark.
static func joined(marks: Array) -> Array:
	var out: Array = []
	for g in ["attr", "kw", "rule"]:
		var parts: Array = []
		for l in marks:
			if str(l.get("group", "")) != g:
				continue
			if not parts.is_empty():
				parts.append(word("·"))
			parts.append_array(l.get("parts", [word(str(l.get("text", "")))]))
		if not parts.is_empty():
			out.append(parts_line("row_" + g, parts, g))
	return out


## A foe's move, a line a mark in the die's order (Ryan, 26 October: a foe's intent "in the same
## format as the die hold press for a component"): its name, its blow (or what kind of move it is) and
## its hits, when it lands and on what condition, its riders, its text, then whom it is aimed at last
## (Ryan, 9 December: "target closes the popup yes"). Its blow is one strike's, its hits the line under
## it by the strikes mark (Ryan, 10 December: "going back to {modified base} x hits instead of total,
## but still using your new hits icon"; 19 December: "Make the Sprite readout's hits match too"). `live`
## reads it in a fight: `blow` one strike's as its plate reads it
## (SkirmishScreen._intent_read: its kin and the rallies on their way in it; -1, the blow as it would
## leave the foe now), and what moved it off the move's own number in a bracket after it (9 December:
## "{total} ({base} + {total modifiers})"), coloured relative to the foe (Ryan: "Positive and negative
## are always relative to the unit, not the player": a harder blow is green), `target` the machine it
## is aimed at; the codex reads it at its own numbers. What its strikes take off a Frame is its intent
## line's on the field. Groups as effects_of's.
static func move_lines(f: Foe, a: Dictionary, db: ContentDB, live: bool = false, target: String = "", blow: int = -1) -> Array:
	var out: Array = []
	var name := str(a.get("name", "")).to_upper()
	out.append({"style": "title", "text": name, "parts": [word(name)], "place": ""})
	var own := f.base_damage_of(a)
	var dmg := f.damage_of(a) if live else own
	# The word an attack carries for whom it goes for (17 November): in the codex it is the
	# target's line whole, and in a fight it follows the machine it picked.
	var aim := f.aim_of(a)
	var word_for := "" if aim.is_empty() else (Templates.say("aim." + aim) if Templates.has("aim." + aim) else aim)
	var at_target := "" if target.is_empty() else (Templates.say("move.target_aimed", {"target": target, "aim": word_for}) if not word_for.is_empty() else target)
	var everyone := str(db.vocabulary.get("all", {}).get("name", "all"))   # the term, so it reads as one (Terms)
	var falls := str(a.get("id", "")) == "last_act"   # its Last Gasp, used when it is defeated
	var whom := ""   # its target's line, the readout's last
	if Foe.is_attack_action(a):
		var n := maxi(1, int(a.get("strikes", 1)))
		var hit := blow if live and blow >= 0 else dmg
		var line := Templates.parts("kind.attack", {"n": num(str(hit), hit, own) if live else str(hit)})
		var borrowed := not Foe.power_status(a).is_empty() and (not live or not Effects.has(f, Foe.power_status(a)))
		if borrowed:
			line = [word(Templates.say("move.attack_borrowed"))]   # a borrowed swing (30 October): its number is the piece it took
		elif live:
			line.append_array(moved_by(hit, own))
		if int(a.get("swarm", 0)) > 0 and not live:
			line.append(word(Templates.say("move.swarm", {"n": int(a["swarm"])})))
		if int(a.get("per_kill", 0)) > 0 and not live:
			line.append(word(Templates.say("move.per_kill", {"n": int(a["per_kill"])})))   # a grudge (30 October)
		out.append(parts_line("effect", line, "attr"))
		# Its hits the line under it, as the die's are (Ryan, 19 December: "Make the Sprite readout's hits
		# match too"), the strikes mark in the colour its plate draws it; the only mark among the move's
		# lines, so it takes its own room and the others keep the edge.
		var hits := {} if borrowed else hits_line(n, n, Palette.ROLE_INTENT)
		if not hits.is_empty():
			hits["apart"] = true
			out.append(hits)
		if Array(a.get("keywords", [])).has("all"):
			whom = everyone
		elif falls:
			whom = Templates.say("foe_target.killer")   # a Last Gasp at one Frame lands on its killer
		else:
			whom = at_target if live and not target.is_empty() else _anyone(word_for)
	else:
		var kind := Templates.say("kind." + Foe.kind_of(a)) if Templates.has("kind." + Foe.kind_of(a)) else capital(Foe.kind_of(a))
		# A move with no blow at every Frame (Foe.lands_on_every) says Every Frame, as a blow at every
		# Frame does (Ryan, 19 December: "Yes, fix the cards that miss their marks").
		var key := "every_machine" if Foe.lands_on_every(a) else str(MOVE_TARGETS.get(str(a.get("effect", "")), "any_machine"))
		if key == "every_machine":
			whom = everyone   # the term, as a blow at every machine says it
		elif key == "any_machine" and falls:
			whom = Templates.say("foe_target.killer")   # a Last Gasp at one Frame lands on its killer (the term's tip)
		elif key == "any_machine":
			whom = at_target if live and not target.is_empty() else _anyone(word_for)
		elif live and not target.is_empty() and Foe.ALLY_PICKED.has(str(a.get("effect", ""))):
			whom = target   # in a fight, its pick among its own, drawn as the round opened (26 November)
		else:
			whom = Templates.say("foe_target." + key)
		out.append(text_line("effect", kind, "attr"))
	if str(a.get("id", "")) == "last_act":
		out.append(text_line("effect", Templates.say("move.last_act"), "attr"))   # its last act (15 October)
	if bool(a.get("once", false)):
		out.append(text_line("effect", Templates.say("move.once"), "attr"))   # a special used once (30 October)
	if Foe.climbs(a):
		out.append(text_line("effect", Templates.say("move.climbs"), "attr"))   # a climb (29 November): Aloft on the ground, the hit the next turn
	var count := Foe.countdown_of(a)
	if count > 0:
		# A move a Countdown counts toward (29 November): the stacks it starts at, or in a fight the
		# stacks left while its count runs.
		var left := f.charge if live and f.counting() and str(f.pending.get("id", "")) == str(a.get("id", "")) else count
		out.append(text_line("effect", Templates.say("move.countdown", {"n": left}), "attr"))
	# A follow-up pair says nothing of itself (Ryan, 29 November, of the "Then" line and the Committed
	# chip: "Drop both"): the rhythm is the player's to learn, each move's intent shown in its round.
	var whens := Foe.whens_of(a)
	if not whens.is_empty():
		var said := ""
		for w in whens:
			var one := Templates.say("when." + str(w)) if Templates.has("when." + str(w)) else str(w)
			said = one if said.is_empty() else Templates.say("move.or", {"first": said, "next": one})
		out.append(text_line("effect", capital(said), "attr"))
	for k in a.get("keywords", []):
		if str(k) == "all":
			continue   # its target says it
		var label := str(db.vocabulary.get(str(k), {}).get("name", str(k)))
		if Foe.NUMBERED_RIDERS.has(str(k)):
			label = Templates.say("term.count", {"term": label, "n": f.rider(a, str(k))})
		out.append(text_line("effect", label, "kw"))
	# Its line is its rule (Ryan's mark of 28 November, the text standard's rule 27), one effect a
	# line (rule 24): a line break in the move's text starts the next.
	var text := f.text_of(a, dmg)
	for line in text.split("\n", false):
		out.append(text_line("rule", line, "rule"))
	out.append(text_line("effect", Templates.say("move.target", {"whom": whom}), "attr"))
	return out


## Whom a move aimed at any machine says it goes for: its aim's words, or any machine.
static func _anyone(word_for: String) -> String:
	return Templates.say("foe_target.any_machine") if word_for.is_empty() else capital(word_for)


## A foe's move's name by its id, or the id when it has none.
static func _move_name(f: Foe, id: String) -> String:
	for o in f.actions:
		if str(o.get("id", "")) == id:
			return str(o.get("name", id))
	return id


## The codex's row for a foe's move: its name, then move_lines' groups joined, at its own numbers.
static func codex_move_lines(f: Foe, a: Dictionary, db: ContentDB) -> Array:
	var marks := move_lines(f, a, db)
	var head: Dictionary = marks.pop_front()
	head["style"] = "name"
	head["tags"] = ""
	return [head] + joined(marks)


## Whom a foe's move that is no blow acts on, by its effect (Foe.ACTION_EFFECTS): the template
## that says it (foe_target.<key>, content/templates.json); a debuff aimed at a machine is any
## machine, as a blow is, and one at every machine is said by the term's name (Every Frame).
const MOVE_TARGETS := {
	"brace": "self", "recover": "self", "revive_once": "self", "barrier": "self", "regenerate": "self", "golden": "self",
	"heal": "most_hurt_own", "brace_all": "every_foe", "brace_beside": "beside", "revive_once_ally": "one_of_own",
	"cleanse": "most_marked_own", "prime": "every_other_foe", "ward_all": "every_foe",
	"summon": "empty_places", "rally": "every_foe", "merge": "kinds_on_field", "appropriate": "any_machine",
	"drain_rerolls": "team_rerolls", "brittle_all": "every_machine", "sap_all": "every_machine", "scorch_all": "every_machine", "corrupt_all": "every_machine",
	"unready_all": "every_foe_readied", "phase": "self",
}


## Whom a shield, a vent or a buff is spent on (Ryan's words, 26 October), Every Ally and Every
## Other Ally among them (targeting modes since 4 November).
static func whom(f: Face) -> String:
	match f.targets:
		Face.Target.SELF:
			return Templates.say("target.self")
		Face.Target.ALLY:
			return Templates.say("target.other_ally")
		Face.Target.EVERY_ALLY:
			return Templates.say("target.every_ally_unready" if f.not_acted else "target.every_ally")
		Face.Target.EVERY_OTHER_ALLY:
			return Templates.say("target.every_other_ally_unready" if f.not_acted else "target.every_other_ally")
	return Templates.say("target.ally_or_self")


static func capital(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## A mark at a line's head (Ryan, 2 November: "any icon on a die face NEEDS to be represented in
## the popup, star icon before the unique effect for instance"): the mark on the die, or on a
## unit's chip, that the line says in words, boxed as the die boxes its chips or bare as it draws
## its main glyph and the marks beside its heat.
static func mark(glyph: String, ink: Color, boxed: bool = true, frame: String = "") -> Dictionary:
	return {"glyph": glyph, "ink": ink, "box": boxed, "frame": frame}


## A die chip's mark as the rail draws it (DieFaceView.source_look): its glyph in the colour and the
## frame of whence it came, an Ability's hexagon or a box.
static func source_mark(glyph: String, source: String, own: Color) -> Dictionary:
	var look := DieFaceView.source_look(source, own)
	return mark(glyph, look[0], true, str(look[1]))


## The die's passive box as a mark (DieFaceView.passive_marks: [glyph, text, Color]): what the
## machine's passive adds to the entry, a dashed box holding its mark or its number or both, at
## the head of the line that says it (Ryan, 4 November: "the tap popup will clarify").
static func passive_mark(glyph: String, text: Variant, ink: Color) -> Dictionary:
	return {"passive": [glyph, text], "ink": ink}


## How wide a passive box mark is: a chip's width, or what it holds and a margin.
static func passive_width(m: Dictionary) -> float:
	var held: Array = m.get("passive", ["", ""])
	var tw := 0.0
	for r in DieFaceView.passive_runs(held[1], Palette.HUD):
		tw += DieFaceView.run_width(r, Hud.mono(), PASSIVE_PX)
	var inner := (13.0 if not str(held[0]).is_empty() else 0.0) + (2.0 if not str(held[0]).is_empty() and tw > 0.0 else 0.0) + tw
	return maxf(CHIP, inner + 8.0)


## `l` with `marks` at its head (mark()), after any it carries; returns it.
static func marked(l: Dictionary, marks: Array) -> Dictionary:
	var all: Array = l.get("marks", [])
	all.append_array(marks)
	l["marks"] = all
	return l


## A line of one plain part.
static func text_line(style: String, text: String, group: String = "") -> Dictionary:
	return parts_line(style, [word(text)], group)


## A line of parts, each {text, trend, gain, glue}: plain words, or a number a live source moved;
## a glued part sits against the one before it, no space between. Its `text` is the parts
## joined, for tests and the log.
static func parts_line(style: String, parts: Array, group: String = "") -> Dictionary:
	var t := ""
	for p in parts:
		t += ("" if t.is_empty() or bool(p.get("glue", false)) else " ") + str(p.get("label", p["text"]))   # a mark alone by its name
	return {"style": style, "text": t, "parts": parts, "place": "", "group": group}


static func word(text: String) -> Dictionary:
	return {"text": text, "trend": 0, "gain": false}


## A number with what moves it, as a readout writes a total (Ryan, 9 December: "{Attack icon} Attack
## {net total, coloured if over or under base} ({base} + {modifiers with icons...})", "to avoid doing
## math"): `label`, the total coloured with its arrow where it is off `base`, then in a bracket the
## base and each source's change, its sign first and its mark after it, an increase in the gain's
## green and a reduction in the loss's red (the sign its structure), a multiply by its "×". `sources`
## are [{"add", "mult", "glyph", "ink", "term", "name"}]: a source with no mark of its own says its
## name. None, the total alone.
static func chain_parts(label: String, total: int, base: int, sources: Array) -> Array:
	var out: Array = [word(label), num(str(total), total, base)]
	var shown := sources.filter(func(s: Dictionary) -> bool: return int(s.get("add", 0)) != 0 or float(s.get("mult", 1.0)) != 1.0)
	if shown.is_empty():
		return out
	out.append(word("("))
	var b := word(str(base))
	b["glue"] = true
	out.append(b)
	for s in shown:
		var add := int(s.get("add", 0))
		var mult := float(s.get("mult", 1.0))
		var up := add > 0 if add != 0 else mult > 1.0
		var said := ("%+d" % add) if add != 0 else ("×%s" % (str(int(mult)) if is_equal_approx(mult, roundf(mult)) else str(mult)))
		out.append({"text": said, "trend": 0, "gain": false, "bold": true, "ink": Palette.GAIN if up else Palette.LOSS, "icon": false})
		var glyph := str(s.get("glyph", ""))
		var term := str(s.get("term", ""))
		if glyph.is_empty():
			out.append(_bare(word(str(s.get("name", "")))))
		else:
			out.append({"text": "", "label": str(s.get("name", "")), "trend": 0, "gain": false, "glyph": glyph, "glyph_ink": s.get("ink", Palette.INK), "terms": [term] if not term.is_empty() else []})
	out.append({"text": ")", "trend": 0, "gain": false, "glue": true})
	return out


## A use's hits or a move's, a line of their own under its blow (Ryan, 19 December: "put the hits marker
## the line under, just like any other icon. So it would have the icon, then "2 hits""; "Make the Sprite
## readout's hits match too"): the strikes mark at its head in `ink`, the colour the die or the plate
## draws it in beside its number, then how many, read against the piece's or the move's own `own`, its
## words a tap on the Strikes term; none for a single hit.
static func hits_line(n: int, own: int, ink: Color) -> Dictionary:
	if n <= 1 and own <= 1:
		return {}
	var count := num(str(n), n, own)
	count["count"] = true
	var said := Templates.parts("readout.hits", {"n": count})
	for p in said:
		if not p.has("count"):
			p["terms"] = ["strikes"]
	return marked(parts_line("effect", said, "attr"), [mark(Terms.glyph("strikes"), ink, false)])


## What moved a number off its base, in a bracket after it (Ryan, 9 December: "Maybe I'm overthinking
## it and it should just be {total} ({base} + {total modifiers})"): the base, then the sum of every
## change, its sign first, in the gain's green or the loss's red for the unit whose number it is
## (more is the gain unless `less_is_gain`); nothing where nothing moved it.
static func moved_by(total: int, base: int, less_is_gain: bool = false) -> Array:
	if total == base:
		return []
	var b := word(str(base))
	b["glue"] = true
	var up := (total > base) != less_is_gain
	return [word("("), b, {"text": "%+d" % (total - base), "trend": 0, "gain": false, "bold": true, "ink": Palette.GAIN if up else Palette.LOSS, "icon": false},
		{"text": ")", "trend": 0, "gain": false, "glue": true}]


## A weapon's printed blow, one strike's: its share of its number (a split's, Skirmish.split_share),
## what its die prints outside a fight.
static func printed_blow(f: Face) -> int:
	return Skirmish.split_share(f.power, f.split)


## A number `now` read against its unit's own `own`: moved, it carries the way it moved and
## whether that is a gain for the unit whose number it is, never for the player (Ryan, 26
## October): more is, unless `less_is_gain` (heat, a hull price).
static func num(text: String, now: int, own: int, less_is_gain: bool = false) -> Dictionary:
	var p := word(text)
	_trend(p, now, own, less_is_gain)
	return p


static func _trend(p: Dictionary, now: int, own: int, less_is_gain: bool = false) -> void:
	p["trend"] = signi(now - own)
	p["gain"] = (now < own) if less_is_gain else (now > own)


## The ink of a moved number: green for its unit's gain, the red-red for its loss (Ryan, 26
## October: "If that means using green, this is the place for it"); unmoved, the text's own.
static func trend_ink(p: Dictionary, plain: Color = Palette.INK) -> Color:
	if int(p.get("trend", 0)) == 0:
		return plain
	return Palette.GAIN if bool(p.get("gain", false)) else Palette.LOSS


## The picture a title stands for, at the readout's top right, the lines beside it narrowed to
## clear it: the hex the readout is about (Ryan, 2 December: "could we put an image of the selected
## hex, small, an approximation or generic representation even, in the info panel?"; 4 December:
## "The hex preview in the info panel can be much bigger"), a Frame's model ("For Frames, instead
## of the hex with them on it, can we show the rotating model from the codex?") or a pack's
## formation ("to the right, we can show a preview of the formation, using the map sprites"). A
## line's `hex` is {"ground": the hex's ground colour, "picture": its occupant's picture or null,
## "dim": true for a wreck, "chest": a cache's tier or 0, "tile": the map's still of it or {}},
## built by the screen (BattleScreen.hex_picture): the still where there is one (_draw_tile), else
## as the map draws the hex headless: its ground, an edge in the HUD's light, the occupant over it at
## its own size, a cache's token at its feet with its tier's chest over it as the map stands them. A line's `model` is {"key", "chassis", "maker", "paint", "plan"}
## (BattleScreen._with_model), the codex's model (MechView3D) at its look and angle, held still. A
## line's `formation` is a pack's eight cells (FormationBox.cells_of), drawn as the formation box
## draws them, the back rank over the front, each foe its map token on a plate at three times its
## pixels and an empty cell dashed. A title's `pips` are the pack's threat, bare after its name as
## the map wears them, and its `elite` an elite's one chevron (Hud.threat_pips).
const HEX_SWATCH := 148.0
const MODEL_FRAME := Vector2i(186, 186)   # a Frame's model, square at the strip's height so a wide machine draws as large as a tall one
const PIC_GAP := 16.0        # between the lines and the picture beside them
const FORM_CELL := 56.0      # a formation cell: a 16-pixel token at three times, on its plate
const FORM_GAP := 6.0
const FORM_RANK_GAP := 10.0
const CACHE_K := 4.0         # a cache's token on the hex, at four times its pixels
const CACHE_FEET := 44.0     # its feet below the hex's centre
const CACHE_PLATE := 34.0    # its tier's chest over it, the plate's side
const TITLE_PIP_R := 8.0     # a chevron beside a pack's name, its half width
var _pictures: Array = []   # {"rect": Rect2, "hex": the line's hex or {}, "model": its model or {}, "formation": its cells or [], "texture": the model's render or null}
var _pics: _Pictures = null
var _model: MechView3D = null   # the Frame's model a `model` line shows, made for it and freed when none does
var _model_key := ""


## The pictures, drawn on a child pinned to nearest so a map token keeps its pixels where the
## words beside it are sampled linear (BattleScreen: the map and every sprite pin nearest on
## themselves).
class _Pictures extends Control:
	var list: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		for p in list:
			if not (p["formation"] as Array).is_empty():
				EntryReadout.draw_formation(self, p["rect"], p["formation"])
			elif p["texture"] != null:
				draw_texture_rect(p["texture"], p["rect"], false)   # the model's render, at the glass's density: one texel a device pixel
			elif not (p["hex"] as Dictionary).is_empty():
				EntryReadout.draw_hex(self, p["rect"], p["hex"])


## The size of the picture a line carries, or none.
static func picture_size(l: Dictionary) -> Vector2:
	if not (l.get("formation", []) as Array).is_empty():
		return Vector2(4.0 * FORM_CELL + 3.0 * FORM_GAP, 2.0 * FORM_CELL + FORM_RANK_GAP)
	if not (l.get("model", {}) as Dictionary).is_empty():
		return Vector2(MODEL_FRAME)
	if l.has("hex"):
		return Vector2(HEX_SWATCH, HEX_SWATCH)
	return Vector2.ZERO


## Fill the readout from `list` (lines_for) at `width`, its height the text's or its picture's.
## Each line's parts flow as one paragraph, word by word, wrapping at the width, narrower beside
## a picture: laid out here, now, so the panel opens at its size the first time.
func set_lines(list: Array, width: float = WIDTH) -> void:
	lines = list
	_pulsing = false
	_words.clear()
	_bars.clear()
	_chips.clear()
	_hits.clear()
	_blocks.clear()
	_pictures.clear()
	var pic_foot := 0.0   # the picture's foot: a line starting above it flows beside it
	var pic_room := 0.0   # what the picture takes of the width, its gap included
	# The marks' column (mark()): as wide as the most marks an effect or rule line carries, shared
	# by every one of them so their words start together; a marked line of another kind (a state,
	# a move's name) or one whose mark stands apart takes its own (_in_column).
	var column := 0
	for l in list:
		if _in_column(l):
			column = maxi(column, (l.get("marks", []) as Array).size())
	var y := 0.0
	for i in range(list.size()):
		var l: Dictionary = list[i]
		var style := str(l.get("style", "effect"))
		if i > 0:
			var before := str(list[i - 1].get("style", ""))
			if style in ["name", "caption"]:
				y += BREATH + 6.0   # a codex row or a section starts clear of the one before
			elif style == "tags" or (style in ["effect", "rule"] and before in ["title", "state", "codex"]):
				y += BREATH
			elif style in ["bar", "chip"] and before not in ["bar", "chip"]:
				y += BREATH
			else:
				y += LEADING
		var pic := picture_size(l)
		if pic != Vector2.ZERO:
			_pictures.append({"rect": Rect2(Vector2(width - pic.x, y), pic), "hex": l.get("hex", {}), "model": l.get("model", {}), "formation": l.get("formation", []), "texture": null})
			pic_foot = y + pic.y
			pic_room = pic.x + PIC_GAP
		var room := width - pic_room if y < pic_foot else width
		match style:
			"bar":
				y = _bar(l, y)
			"chip":
				# The chip at the line's head in the frame the field draws it in (_draw_frame), its
				# text wrapping beside it.
				var frame := str(l.get("frame", ""))
				_chips.append({"rect": Rect2(Vector2(0.0, y), Vector2(CHIP, CHIP)), "glyph": str(l.get("glyph", "")), "colour": l.get("colour", Palette.HUD), "box": true, "frame": frame})
				if frame in ["preview", "death"]:
					_pulsing = true
				y = maxf(_flow(_spans(l), room, y + 1.0, CHIP_INDENT), y + CHIP)
			_:
				var marks: Array = l.get("marks", [])
				var shares := _in_column(l)
				var n := column if shares else marks.size()
				if bool(l.get("block", false)):
					# A grant's line: in from the line above, its bar joined to the one before it.
					var joined := i > 0 and bool(list[i - 1].get("block", false))
					var top := (y - LEADING) if joined else (y + 2.0)
					y = _flow(_spans(l), room, y, BLOCK_INDENT)
					_blocks.append(Rect2(Vector2(BLOCK_BAR_X, top), Vector2(BLOCK_BAR_W, maxf(2.0, y - top))))
				elif n == 0:
					y = _flow(_spans(l), room, y)
				else:
					# Each mark in its box at the head, the words beside it.
					var x := 0.0
					for m in marks:
						var sz := Vector2(passive_width(m), CHIP) if m.has("passive") else Vector2(CHIP, CHIP)
						_chips.append({"rect": Rect2(Vector2(x, y), sz), "glyph": str(m.get("glyph", "")),
							"colour": m.get("ink", Palette.INK), "box": bool(m.get("box", true)), "frame": str(m.get("frame", "")), "passive": m.get("passive", [])})
						x += sz.x + MARK_GAP
					var own := x - MARK_GAP + (CHIP_INDENT - CHIP)   # past a wider mark (a passive box holding a number)
					var indent := maxf(mark_indent(n), own) if shares else own
					var bottom := _flow(_spans(l), room, y + 1.0, indent)
					y = maxf(bottom, y + CHIP) if not marks.is_empty() else bottom
	y = maxf(y, pic_foot)
	custom_minimum_size = Vector2(width, ceilf(y))
	size = custom_minimum_size
	var shown: Dictionary = {}   # the picture that is a Frame's model, if one is
	for p in _pictures:
		if not (p["model"] as Dictionary).is_empty():
			shown = p
	_show_model(shown.get("model", {}))
	if _model != null:
		shown["texture"] = _model.get_texture()
	if not _pictures.is_empty() and _pics == null:
		_pics = _Pictures.new()
		add_child(_pics)
	if _pics != null:
		_pics.list = _pictures
		_pics.size = size
		_pics.queue_redraw()
	queue_redraw()


## The Frame's model a `model` line asks for (`m`, its "key" naming it), made for it as the codex
## makes its own (MechView3D.make) but held still, kept while the same machine is shown and freed when
## none is; {} frees it.
func _show_model(m: Dictionary) -> void:
	var key := str(m.get("key", ""))
	if key == _model_key and (_model != null or key.is_empty()):
		return
	_model_key = key
	if _model != null:
		_model.queue_free()
		_model = null
	if key.is_empty():
		return
	_model = MechView3D.make(str(m["chassis"]), str(m.get("maker", "")), "clean", "", MechView3D.YAW_FRONT, MODEL_FRAME, false, m.get("paint", {}), m.get("plan", []))
	add_child(_model)


## A hidden readout renders no model: it goes as the readout leaves the glass and is made again as
## the next lines come (set_lines).
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_show_model({})
		for p in _pictures:
			p["texture"] = null


## A line's spans, each {text, font, px, ink, pad (extra space before it), arrow}: a number a
## live source has moved is bold in its trend's ink with its arrow attached, the way it moved;
## a number nothing moved is plain.
static func _spans(l: Dictionary) -> Array:
	var text := str(l.get("text", ""))
	match str(l.get("style", "effect")):
		"title":
			var head := [_span(str(l.get("place", "")), Hud.quote(), 19, Palette.MUTED), _span(text, Hud.display_bold(), 21, Palette.INK, 6.0)]
			if not str(l.get("type", "")).is_empty():
				head.append(_span(str(l["type"]), Hud.display(), 17, Palette.INK, 10.0))   # what kind of piece it is on this machine
			if int(l.get("pips", 0)) > 0:
				# A pack's threat, bare after its name as the map wears it (Ryan, 4 December: "NAME . threat_pips").
				head.append(_span("·", Hud.display(), 17, Palette.MUTED, 8.0))
				var pips := _span("", Hud.display_bold(), 21, Palette.ENEMY, 0.0)
				pips["pips"] = int(l["pips"])
				pips["elite"] = bool(l.get("elite", false))
				head.append(pips)
			return head
		"state":
			return _marked([_span(text, Hud.display_bold(), 18, Palette.INK)])
		"codex":
			return _marked([_span(text, Hud.display(), 17, Palette.INK)])
		"term":
			var id := str(l.get("term", ""))
			var head := _span(text, Hud.display_bold(), int(l.get("px", 20)), Terms.colour(id))
			head["glyph"] = Terms.glyph(id)
			head["glyph_ink"] = Terms.colour(id)
			return [head]
		"tags":
			return [_span(text, Hud.quote(), 17, hint_ink())]
		"name":
			# A codex row's head: the name, its type in ink (it matters), its tags quiet after it.
			var head := [_span(text, Hud.display_bold(), 18, Palette.INK)]
			var kind := str(l.get("type", ""))
			var tags := str(l.get("tags", ""))
			if not kind.is_empty():
				head.append(_span(kind, Hud.display(), 16, Palette.INK, 8.0))
			if not tags.is_empty():
				head.append(_span(("· " if not kind.is_empty() else "") + tags, Hud.quote(), 16, hint_ink(), 0.0 if not kind.is_empty() else 8.0))
			return head
		"caption":
			return [_span(text, Hud.mono(), 12, Color(Palette.HUD, 0.75))]
	# The codex's joined rows a size down from the hold's lines. A moved number is bold in its
	# trend's ink with its arrow; a part may ask for bold or an ink of its own (a source's); a
	# paragraph (prose_line) brings its own size and ink. A term in a part's words is marked.
	var px := int(l.get("px", 17 if str(l.get("style", "")).begins_with("row_") or str(l.get("style", "")) == "chip" else 18))
	var plain: Color = l.get("ink", Palette.INK)
	var out: Array = []
	for p in l.get("parts", [word(text)]):
		var trend := int(p.get("trend", 0))
		var bold := trend != 0 or bool(p.get("bold", false))
		var sp := _span(str(p["text"]), Hud.display_bold() if bold else Hud.display(), px, trend_ink(p, p.get("ink", plain)))
		sp["arrow"] = trend
		sp["glue"] = bool(p.get("glue", false))
		if p.has("glyph"):
			# A mark of its own (a chain's source: chain_parts), drawn as a term's icon is, a tap on it
			# opening its term where it names one.
			sp["glyph"] = str(p["glyph"])
			sp["glyph_ink"] = p.get("glyph_ink", sp["ink"])
			sp["terms"] = p.get("terms", [])
			out.append(sp)
		elif trend == 0 and not (p.get("terms", []) as Array).is_empty():
			# Words that stand for a term they do not name (a use's hits, for Strikes: hits_line), bold
			# in its colour as a term reads and a tap on them opening it, the line's mark their icon.
			var terms: Array = p["terms"]
			sp["font"] = Hud.display_bold()
			sp["ink"] = Terms.colour(str(terms[0]))
			sp["terms"] = terms
			out.append(sp)
		elif trend == 0:
			out.append_array(_marked([sp], bool(p.get("icon", true))))
		else:
			out.append(sp)   # a moved number is its trend's, never a term
	return out


static func _span(text: String, font: Font, px: int, ink: Color, pad: float = 0.0) -> Dictionary:
	return {"text": text, "font": font, "px": px, "ink": ink, "pad": pad, "arrow": 0, "glue": false}


## Spans with each term in their words cut out as its own span, bold in its colour with its
## icon before it (unless `icons` is off: a chip's own name, its box beside it), the ids it
## stands for kept for a tap (Terms.split). The runs keep their spacing: a term against a
## bracket or a comma stays against it.
static func _marked(spans: Array, icons: bool = true) -> Array:
	var out: Array = []
	for sp in spans:
		var segs := Terms.split(str(sp["text"]))
		if segs.size() == 1 and (segs[0]["terms"] as Array).is_empty():
			out.append(sp)
			continue
		var first := true
		var spaced := false   # the run before ended on a space
		for seg in segs:
			var t := str(seg["text"])
			var bare := t.strip_edges()
			if bare.is_empty():
				spaced = true
				continue
			var sub: Dictionary = sp.duplicate()
			sub["text"] = bare
			sub["pad"] = float(sp["pad"]) if first else 0.0
			sub["glue"] = bool(sp["glue"]) if first else not (spaced or t.begins_with(" "))
			var terms: Array = seg["terms"]
			if not terms.is_empty():
				var c := Terms.colour(str(terms[0]))
				sub["font"] = Hud.display_bold()
				sub["ink"] = c
				sub["terms"] = terms
				if icons:
					sub["glyph"] = Terms.glyph(str(terms[0]))
					sub["glyph_ink"] = c
			out.append(sub)
			first = false
			spaced = t.ends_with(" ")
	return out


## Where a line's words start after `n` marks at its head.
static func mark_indent(n: int) -> float:
	return 0.0 if n <= 0 else n * CHIP + (n - 1) * MARK_GAP + (CHIP_INDENT - CHIP)


## Whether a line's words start in the marks' column every effect and rule line shares (MARKED): not
## where its mark stands apart, the only one among lines with none (a Sprite's hits: move_lines), so it
## takes its own room and the others keep the edge.
static func _in_column(l: Dictionary) -> bool:
	return MARKED.has(str(l.get("style", ""))) and not bool(l.get("apart", false))


## A term's icon's width before its word at `px`, the gap after it in.
static func icon_width(px: float) -> float:
	return px * ICON + ICON_GAP


## A gauge: its label, its bar filled to what it holds, then its numbers, a maximum something
## moved coloured with its arrow; returns the bottom. A label longer than the bar's place (the
## gate's Integrity) pushes the bar along.
func _bar(l: Dictionary, y: float) -> float:
	var font := Hud.display()
	var px := 17
	var ascent := font.get_ascent(px)
	var height := ascent + font.get_descent(px)
	var label := str(l.get("label", ""))
	var label_w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_words.append({"text": label, "font": font, "px": px, "ink": Palette.INK, "at": Vector2(0.0, y + ascent), "top": y, "height": height, "w": label_w, "arrow": 0})
	var bar_x := maxf(BAR_X, label_w + 12.0)
	var top := maxi(1, int(l.get("max", 1)))
	var now := int(l.get("now", 0))
	var after := int(l.get("after", now))
	_bars.append({"rect": Rect2(Vector2(bar_x, y + (height - BAR_H) * 0.5), Vector2(BAR_W, BAR_H)), "frac": float(now) / float(top), "colour": l.get("colour", Palette.HUD),
		"now": now, "top": top, "after": after})
	if after != now:
		_pulsing = true
	var numbers := _spans({"style": "effect", "parts": l.get("parts", [])})
	return maxf(_flow(numbers, WIDTH * 4.0, y, bar_x + BAR_W + 12.0), y + height)


## A gauge's line for the unit holds: `label`, what it holds `now` of its maximum `top`, read
## against `own_top`, the maximum as built: a maximum something moved is coloured with its
## arrow (more is the unit's gain, unless `less_is_gain`).
static func bar_line(label: String, now: int, top: int, own_top: int, colour: Color, less_is_gain: bool = false) -> Dictionary:
	var high := num(str(top), top, own_top, less_is_gain)
	high["glue"] = true
	var parts: Array = [word("%d/" % now), high]
	var l := parts_line("bar", parts)
	l["label"] = label
	l["now"] = now
	l["max"] = top
	l["colour"] = colour
	l["text"] = "%s %d/%d" % [label, now, top]
	return l


## `l`, a gauge's line, with what the round will leave it at (the forecast the field's gauge pulses
## with: Ryan, 9 December, "On unit tap, incoming health/shield/heat changes should appear in the
## popup, both as pulsing overlays, and as a parentheses number to the right of the actual bar
## numbers, coloured appropriately"): its bar pulsing over the part about to change as the field's
## does (_draw), and the change after its numbers as the codex brackets a stat's ("7/10 (-3▼)"),
## green where it is good for the unit and red where it is bad, `less_is_gain` for heat. Unchanged,
## `l` as it was. Returns it.
static func coming(l: Dictionary, after: int, less_is_gain: bool = false) -> Dictionary:
	var now := int(l.get("now", 0))
	if after == now:
		return l
	l["after"] = after
	var parts: Array = l.get("parts", [])
	parts.append(word("("))
	var change := num("%+d" % (after - now), after, now, less_is_gain)
	change["glue"] = true
	parts.append(change)
	parts.append({"text": ")", "trend": 0, "gain": false, "glue": true})
	l["parts"] = parts
	l["text"] = "%s (%+d)" % [str(l.get("text", "")), after - now]
	return l


## A chip's line for the unit holds: its glyph in its colour, framed as the field frames it (`frame`:
## "" a status's box, "ability" the hexagon, "preview" a coming chip's dashed pulse, "death" the solid
## tile; UnitView.row_frame), then what it says, the name before the first colon in bold (no icon of
## its own beside it: the chip is its icon).
static func chip_line(glyph: String, colour: Color, text: String, frame: String = "") -> Dictionary:
	var cut := text.find(": ")
	var parts: Array = [_bare(word(text))] if cut < 0 else [{"text": text.substr(0, cut + 1), "trend": 0, "gain": false, "bold": true, "icon": false}, word(text.substr(cut + 2))]
	var l := parts_line("chip", parts)
	l["glyph"] = glyph
	l["colour"] = colour
	l["text"] = text
	l["frame"] = frame
	return l


## A paragraph of shown text (a passive, a module's line, a term's line in the keywords list),
## its terms highlighted, at `px` in `ink`.
static func prose_line(text: String, px: int = 17, ink: Color = Palette.INK) -> Dictionary:
	var block := text.begins_with(BLOCK_MARK)
	if block:
		text = text.strip_edges(true, false)   # a grant's line: its words without the marking spaces
	var l := parts_line("prose", [word(text)])
	l["px"] = px
	l["ink"] = ink
	l["text"] = text
	if block:
		l["block"] = true
	return l


## A titled text as the codex prints it (a passive, a step, an active effect): its title a line
## of its own in bold (Ryan, 4 December: "titles always on their own line"), then the text a line
## an effect under it, a grant's block beside its bar.
static func titled_lines(title: String, text: String, px: int = 17, ink: Color = Palette.INK) -> Array:
	var out: Array = []
	if not title.is_empty():
		var head := parts_line("prose", [{"text": title, "trend": 0, "gain": false, "bold": true}])
		head["px"] = px
		head["ink"] = ink
		out.append(head)
	for line in text.split("\n"):
		if not line.strip_edges().is_empty():
			out.append(prose_line(line, px, ink))
	return out


## A term's head (the keywords list's, a tip's): its icon and its name, bold in its colour.
static func term_line(id: String, px: int = 20) -> Dictionary:
	var name := str(Terms.entry(id).get("name", id))
	return {"style": "term", "term": id, "text": name, "parts": [], "place": "", "px": px}


## The width an arrow takes beside a number at `px`.
static func arrow_width(px: float) -> float:
	return ARROW_GAP + px * 0.66


## Lay the spans' words left to right from `y`, wrapping at `width`; returns the bottom. A moved
## number is one word with its arrow.
func _flow(spans: Array, width: float, y: float, indent: float = 0.0) -> float:
	var row: Array = []
	var x := indent
	for sp in spans:
		var font: Font = sp["font"]
		var px: int = sp["px"]
		var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if int(sp.get("pips", 0)) > 0:
			# The chevrons are one word as wide as they are, rising off the baseline as tall as they stand.
			var marks := Hud.threat_pips(null, Vector2.ZERO, int(sp["pips"]), TITLE_PIP_R, Color.BLACK, bool(sp.get("elite", false)))
			var pw := marks.size.x
			var gap := 0.0 if row.is_empty() else space + float(sp["pad"])
			if not row.is_empty() and x + gap + pw > width:
				y = _commit(row, y) + LEADING
				row = []
				x = indent
				gap = 0.0
			row.append({"text": "", "font": font, "px": px, "ink": sp["ink"], "x": x + gap, "w": pw, "arrow": 0,
				"icon": 0.0, "glyph": "", "glyph_ink": sp["ink"], "terms": [], "pips": int(sp["pips"]), "elite": bool(sp.get("elite", false)), "rise": marks.size.y})
			x += gap + pw
			continue
		var glyph := str(sp.get("glyph", ""))
		var alone := str(sp["text"]).is_empty() and not glyph.is_empty()   # a mark with no word (a chain's source)
		var words: PackedStringArray = [str(sp["text"])] if int(sp["arrow"]) != 0 or alone else str(sp["text"]).split(" ", false)
		var terms: Array = sp.get("terms", [])
		var first := true
		for w in words:
			var ww := font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if int(sp["arrow"]) != 0:
				ww += arrow_width(px)
			var icon := icon_width(px) if first and not glyph.is_empty() else 0.0   # a term's icon before its first word
			ww += icon
			var lead := 0.0 if row.is_empty() or (first and bool(sp["glue"])) else space + (float(sp["pad"]) if first else 0.0)
			# Punctuation glued to the word before it hangs a little past the edge rather than start a
			# row alone (the keywords list's Jammed, 30 November: its full stop on a line of its own).
			var hangs := first and bool(sp["glue"]) and _is_punctuation(w)
			if not row.is_empty() and x + lead + ww > width and not hangs:
				y = _commit(row, y) + LEADING
				row = []
				x = indent
				lead = 0.0
			row.append({"text": w, "font": font, "px": px, "ink": sp["ink"], "x": x + lead, "w": ww, "arrow": sp["arrow"],
				"icon": icon, "glyph": glyph if icon > 0.0 else "", "glyph_ink": sp.get("glyph_ink", sp["ink"]), "terms": terms})
			x += lead + ww
			first = false
	if not row.is_empty():
		y = _commit(row, y)
	return y


## A word that is punctuation alone: a full stop, a comma, a colon, a closing bracket.
static func _is_punctuation(w: String) -> bool:
	if w.is_empty():
		return false
	for c in w:
		if not ".,;:!?)]".contains(c):
			return false
	return true


## One laid line: every word on the row's shared baseline, the tallest face's ascent below `y`.
func _commit(row: Array, y: float) -> float:
	var ascent := 0.0
	var descent := 0.0
	for w in row:
		ascent = maxf(ascent, maxf((w["font"] as Font).get_ascent(w["px"]), float(w.get("rise", 0.0))))   # a pack's chevrons stand as tall as they rise
		descent = maxf(descent, (w["font"] as Font).get_descent(w["px"]))
	for w in row:
		w["at"] = Vector2(w["x"], y + ascent)
		w["top"] = y
		w["height"] = ascent + descent
		_words.append(w)
		if not (w.get("terms", []) as Array).is_empty():
			_hits.append({"rect": Rect2(Vector2(float(w["x"]), y), Vector2(float(w["w"]), ascent + descent)), "terms": w["terms"]})
	return y + ascent + descent


func _draw() -> void:
	for r in _blocks:
		draw_rect(r, Color(Palette.HUD, 0.85), true)   # a grant's bar, loud enough for a phone
	for b in _bars:
		var r: Rect2 = b["rect"]
		draw_rect(r, Color(Palette.BG, 0.9), true)
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(b["frac"]), 0.0, 1.0), r.size.y)), b["colour"], true)
		draw_rect(r, Color(Palette.HUD, 0.45), false, 1.0)
		if int(b.get("after", b["now"])) != int(b["now"]):
			_draw_coming(r, b)
		Hud.ticks(self, r, int(b["now"]), int(b["top"]), b["colour"])   # the gauge's scale, as the field's bars wear it, over its change so it holds
	for c in _chips:
		var r: Rect2 = c["rect"]
		if not (c.get("passive", []) as Array).is_empty():
			_draw_passive(r, c["passive"], c["colour"])   # the die's passive box, dashed
		elif bool(c.get("box", true)):
			_draw_frame(r, str(c.get("frame", "")), c["colour"], str(c["glyph"]))
		else:
			# Bare, as the die draws its big glyph; the three hexes of whom it reaches across the box.
			var aimed := str(c["glyph"]).begins_with("aim_")
			Glyphs.draw(self, str(c["glyph"]), r.get_center(), r.size.x if aimed else 17.0, c["colour"], 1.4 if aimed else 2.0)
	for w in _words:
		var at: Vector2 = w["at"]
		if int(w.get("pips", 0)) > 0:
			Hud.threat_pips(self, Vector2(at.x + float(w["w"]), at.y), int(w["pips"]), TITLE_PIP_R, BattleMapView.ENEMY_EDGE, bool(w.get("elite", false)))
			continue
		var icon := float(w.get("icon", 0.0))
		if icon > 0.0:
			# A term's icon, centred on the text's middle as the arrow is, in its colour.
			var px := float(w["px"])
			Glyphs.draw(self, str(w["glyph"]), Vector2(at.x + px * ICON * 0.5, at.y - px * 0.36), px * ICON, w["glyph_ink"], maxf(1.4, px * 0.1))
			at = Vector2(at.x + icon, at.y)
		draw_string(w["font"], at, w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, w["px"], w["ink"])
		if int(w["arrow"]) != 0:
			draw_arrow(self, Vector2(at.x + float(w["w"]) - icon - arrow_width(float(w["px"])) + ARROW_GAP, at.y), float(w["px"]), int(w["arrow"]), w["ink"])


## The hex: its ground as a hex on a dark plate, edged in the HUD's light; its occupant's picture
## inside at its own size or a whole multiple of it (dimmed for a wreck), or a cache's chest.
static func draw_hex(ci: CanvasItem, r: Rect2, hx: Dictionary) -> void:
	var c := r.get_center()
	var rad := r.size.y * 0.5
	var tile: Dictionary = hx.get("tile", {})
	if not tile.is_empty():
		_draw_tile(ci, c, rad, tile, int(hx.get("chest", 0)))
		return
	var pts := Hex.corners(c, rad - 4.0)
	ci.draw_colored_polygon(Hex.corners(c, rad), Color(Palette.BG, 0.95))
	ci.draw_colored_polygon(pts, hx.get("ground", Palette.BG))
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(Palette.HUD, 0.9), 2.5)
	var pic: Texture2D = hx.get("picture", null)
	var tier := int(hx.get("chest", 0))
	if tier > 0:
		# A cache as the map stands it: its token at its feet, its tier's chest over it
		# (BattleMapView._draw_cache).
		var foot := c.y + CACHE_FEET
		if pic != null:
			var ts := pic.get_size() * CACHE_K
			ci.draw_texture_rect(pic, Rect2(Vector2(c.x - ts.x * 0.5, foot - ts.y).floor(), ts), false)
			foot -= ts.y
		BattleMapView.draw_chest(ci, Vector2(c.x, foot - CACHE_PLATE * 0.5 - 4.0), tier, 1.0, CACHE_PLATE)
	elif pic != null:
		var sz := fit(pic.get_size(), r.size.x - 16.0)
		ci.draw_texture_rect(pic, Rect2((c - sz * 0.5).floor(), sz), false, Color(1, 1, 1, 0.45 if bool(hx.get("dim", false)) else 1.0))


## A gauge's coming change on its bar in `r` (`b`'s now and after), as the field's gauge draws it
## (UnitView._gauge): a loss, the part about to go breathing between dimmed and lit in ink; a gain,
## hatched in the bar's own colour past the fill, "coming" and not "there". Ink and hatching, never
## a hue, so it reads on any bar's colour and for any kind of colour vision.
func _draw_coming(r: Rect2, b: Dictionary) -> void:
	var top := float(maxi(1, int(b["top"])))
	var frac := clampf(float(b["now"]) / top, 0.0, 1.0)
	var pending := clampf(float(b["after"]) / top, 0.0, 1.0)
	var lo := minf(frac, pending)
	var hi := maxf(frac, pending)
	var inner := r.grow(-1.0)
	var seg := Rect2(inner.position + Vector2(inner.size.x * lo, 0.0), Vector2(maxf(3.0, inner.size.x * (hi - lo)), inner.size.y))
	var clock := Time.get_ticks_msec() / 1000.0
	var beat := 0.5 + 0.5 * sin(clock * UnitView.PENDING_RATE)
	var col: Color = b["colour"]
	if pending < frac:
		draw_rect(seg, Color(Palette.BG, 0.65 * (1.0 - beat)), true)
		draw_rect(seg, Color(Palette.INK, 0.55 * beat), true)
		draw_rect(seg, Color(Palette.INK, 0.6 + 0.4 * beat), false, 1.0)
	else:
		var pulse := 0.72 + 0.22 * sin(clock * UnitView.PENDING_RATE)
		draw_rect(seg, Color(col, pulse), false, 1.0)
		var x := seg.position.x + 3.0
		while x < seg.end.x:
			draw_line(Vector2(x, seg.end.y), Vector2(minf(x + seg.size.y, seg.end.x), seg.position.y), Color(col, pulse * 0.8), 1.0)
			x += 4.0


## A chip at a readout line's head in `r`, framed as the field frames it (UnitView._draw_tile) at the
## readout's size: a status's box, an Ability's edged hexagon, a coming chip's dashed box breathing on
## the field's clock, or Death's solid darker red inside its black border with the glyph cut out of it
## (Ryan, 9 December: no Buff, Debuff or Ability word before the name, "the colours say that", so the
## readout's chip carries the field's role by its colour and its frame alike).
const READOUT_HEX_EDGE := 2.0   # the hexagon's edge at the readout's size: the field's 2.5 over its box's 1.5, against the readout box's 1.2

func _draw_frame(r: Rect2, frame: String, col: Color, glyph: String) -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * UnitView.PENDING_RATE)
	var ink := col
	match frame:
		"ability":
			UnitView._draw_hex(self, UnitView.ability_outline(r), col, READOUT_HEX_EDGE)
		"preview":
			Hud.fill_poly(self, Hud.cut(r, 3.0), Color(Palette.BG, 0.92))
			ink = Color(col, 0.3 + 0.7 * beat)
			UnitView.dashed_rect(self, r, ink, 1.6)
		"death":
			Hud.fill_poly(self, Hud.cut(r, 3.0), Palette.BG)
			Hud.fill_poly(self, Hud.cut(r.grow(-2.0), 2.0), Color(Palette.ROLE_DEATH_SOLID, 0.6 + 0.4 * beat))
			ink = Palette.BG
		_:
			Hud.box(self, r, 3.0, Color(Palette.BG, 0.92), col, 1.2)
	Glyphs.draw(self, glyph, r.get_center(), 13, ink, 1.7)


## A hex's still from the map (BattleMapView.tile_still) inside the picture's circle of radius `rad`
## round `c`: its top outline filled with its pixels at the largest scale that fits, edged in the
## HUD's light; over it a cache's flat token where the painting has its hex and its tier's chest, as
## the map draws both over its pixels.
static func _draw_tile(ci: CanvasItem, c: Vector2, rad: float, tile: Dictionary, tier: int) -> void:
	var tex: Texture2D = tile["texture"]
	var corners: PackedVector2Array = tile["corners"]
	var box := Rect2(corners[0], Vector2.ZERO)
	for p in corners:
		box = box.expand(p)
	var k := minf((2.0 * rad - 8.0) / maxf(1.0, box.size.x), (2.0 * rad - 8.0) / maxf(1.0, box.size.y))
	var mid := box.get_center()
	var place := func(p: Vector2) -> Vector2: return c + (p - mid) * k
	var pts := PackedVector2Array()
	var rim := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p in corners:
		var q: Vector2 = place.call(p)
		pts.append(q)
		rim.append(c + (q - c) * (1.0 + 4.0 / rad))
		uvs.append(p / tex.get_size())
	ci.draw_colored_polygon(rim, Color(Palette.BG, 0.95))
	ci.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(Palette.HUD, 0.9), 2.5)
	if tile.has("token"):
		var tr: Rect2 = tile["token_rect"]
		ci.draw_texture_rect(tile["token"], Rect2((place.call(tr.position) as Vector2).floor(), tr.size * k), false, Color(1, 1, 1, float(tile["token_a"])))
	if tier > 0 and tile.has("chest_at"):
		BattleMapView.draw_chest(ci, place.call(tile["chest_at"]), tier, 1.0, CACHE_PLATE)


## A pack's formation: its eight cells, the back rank's four over the front's (Unit.layout's
## order, the front's first), each foe its map token on a plate edged in the enemy's violet, a
## massive foe's over its column's two cells, an empty cell a dashed one (FormationBox draws the
## same grid large).
static func draw_formation(ci: CanvasItem, r: Rect2, cells: Array) -> void:
	for i in range(8):
		if FormationBox.covered(cells, i):
			continue
		var cell := FormationBox.cell_span(cells, i, func(k: int) -> Rect2: return formation_cell(r, k))
		var fid := str(cells[i]) if i < cells.size() and cells[i] != null else ""
		if fid.is_empty():
			UnitView.dashed_rect(ci, cell.grow(-5.0), Color(Palette.HUD, 0.3), 1.5)
			continue
		Hud.box(ci, cell, 5.0, Color(Palette.PANEL_RAISED, 0.95), Color(Palette.ENEMY, 0.9), 2.0)
		var tex := Sprites.map_foe(fid)
		if tex == null:
			tex = Sprites.combat_foe(fid)
		if tex == null:
			continue
		var sz := fit(tex.get_size(), cell.size.x - 6.0)
		ci.draw_texture_rect(tex, Rect2((cell.get_center() - sz * 0.5).floor(), sz), false)


## A formation's cell `i` inside the picture `r`: the front rank's four (0 to 3) under the back's.
static func formation_cell(r: Rect2, i: int) -> Rect2:
	var col := float(i % 4)
	var y := r.position.y + (0.0 if i >= 4 else FORM_CELL + FORM_RANK_GAP)
	return Rect2(Vector2(r.position.x + col * (FORM_CELL + FORM_GAP), y), Vector2(FORM_CELL, FORM_CELL))


## A picture of size `ts` fitted to `room`: the largest whole multiple of its pixels that fits, so
## pixel art keeps its pixels, or scaled down to fit where it is larger than the room.
static func fit(ts: Vector2, room: float) -> Vector2:
	var side := maxf(1.0, maxf(ts.x, ts.y))
	var k := floorf(room / side)
	return ts * (k if k >= 1.0 else room / side)


## The die's passive box at a line's head: a dashed frame, its mark and its number inside.
func _draw_passive(r: Rect2, held: Array, ink: Color) -> void:
	Hud.fill_poly(self, Hud.cut(r, 3.0), Color(Palette.BG, 0.92))
	var frame := Palette.HUD
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in range(4):
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var step := 6.0 / maxf(1.0, a.distance_to(b))
		var t := 0.0
		while t < 1.0:
			draw_line(a.lerp(b, t), a.lerp(b, minf(1.0, t + step * 0.6)), frame, 1.1)
			t += step
	var mono := Hud.mono()
	var glyph := str(held[0])
	var runs := DieFaceView.passive_runs(held[1], ink)
	var tw := 0.0
	for run in runs:
		tw += DieFaceView.run_width(run, mono, PASSIVE_PX)
	var inner := (13.0 if not glyph.is_empty() else 0.0) + (2.0 if not glyph.is_empty() and tw > 0.0 else 0.0) + tw
	var x := r.get_center().x - inner * 0.5
	if not glyph.is_empty():
		Glyphs.draw(self, glyph, Vector2(x + 6.5, r.get_center().y), 12, ink, 1.6)
		x += 15.0
	for run in runs:
		DieFaceView.draw_run(self, run, Vector2(x, r.get_center().y + mono.get_ascent(PASSIVE_PX) * 0.36), mono, PASSIVE_PX, run[1])
		x += DieFaceView.run_width(run, mono, PASSIVE_PX)


## A stepping die's next chamber as a line (the Cassowary's, Ryan, 4 November: "should also
## explain its next-chamber chip in the tap popup"): where a roll or a reroll steps it, by its
## place and its name, headed by the passive box the die shows it in.
static func next_chamber_line(next: Face, place: int, db: ContentDB) -> Dictionary:
	var named := db.component_name(next.component) if next != null and not next.component.is_empty() else (next.describe() if next != null else "")
	var shown := DieFaceView.next_mark(next)
	return marked(text_line("effect", Templates.say("hold.next_chamber", {"place": Hud.roman(place), "name": named}), "rule"), [passive_mark(str(shown[0]), shown[1], shown[2])])


## The entry a one-of-each die turns to once the one showing is spent (the Swift's Quick-turn
## Avionics Relay, 11 November), as a line: its place and its name, headed by the passive box
## the die shows it in.
static func turn_line(next: Face, place: int, db: ContentDB) -> Dictionary:
	var named := db.component_name(next.component) if next != null and not next.component.is_empty() else (next.describe() if next != null else "")
	var shown := DieFaceView.next_mark(next)
	return marked(text_line("effect", Templates.say("hold.turns_to", {"place": Hud.roman(place), "name": named}), "rule"), [passive_mark(str(shown[0]), shown[1], shown[2])])


## A commander's power's cooldown as a line (the bible's section 8), the clock at its head as a
## component's cost line has it, the term bare beside it.
static func cooldown_line(n: int) -> Dictionary:
	var clock := Templates.parts("readout.cooldown", {"n": word(str(n))})
	_bare(clock[0])
	return marked(parts_line("effect", clock, "attr"), [mark("cooldown", Palette.INK, false)])


## An entry's name as its machine shows it: the form in use where its piece has named forms (the
## Giant Sloth's Neutron Flash, Tritium Slug and Gamma Burst), else the name a branch's step gives
## its piece (the line frame's Aile Blitzer), else its component's.
static func entry_name(f: Face, db: ContentDB) -> String:
	if not f.form_name.is_empty():
		return f.form_name
	return f.renamed if not f.renamed.is_empty() else db.component_name(f.component)


## What its machine's Parry returns on the weapon showing (the Beam Buckler's, Ryan, 19 November:
## "next strike"): the add on its next strike alone, headed by the mark the die's passive box shows.
static func parry_line(n: int) -> Dictionary:
	return marked(text_line("effect", Templates.say("hold.parry", {"n": n}), "rule"), [passive_mark("spin", "+%d" % n, Glyphs.colour_for("parry"))])


## What a burrower's drill lays if used now (the Mole's Inertia Drill; Ryan, 16 November): the
## form its branch lays and the turns its Momentum keeps it in, headed by the Momentum's mark. The
## form is named, never explained: its tip says what each turn does (docs/text_standard.md, rule 11).
static func drill_line(status_id: String, momentum: int, turns: int) -> Dictionary:
	var said := Templates.say("hold.drill", {"status": str(Effects.status_name(status_id)), "n": turns})
	return marked(text_line("effect", said, "rule"), [passive_mark(Terms.glyph(status_id), str(momentum), Glyphs.colour_for(status_id))])


## The armament its machine's offhand holds, riding the weapon showing (the Macaque's, Ryan, 19
## November and 2 December): its name and its line, headed by the box the die shows it in (`box`,
## SkirmishScreen._offhand_box: its slot's mark and what it gives; 9 December), an empty box where
## none is given; the name is the form's term, a tap on it its tip (Terms).
static func offhand_line(name: String, line: String, box: Array = []) -> Dictionary:
	var head := passive_mark(str(box[0]), box[1], box[2] as Color) if box.size() >= 3 else passive_mark("", "", Palette.ROLE_ABILITY)
	return marked(text_line("effect", Templates.say("hold.offhand", {"name": name, "line": line}), "rule"), [head])


## The strikes a machine's Ricochet adds to the weapon showing (the Skua's, 12 November), as a
## line headed by the passive box the die shows them in.
static func ricochet_line(stacks: int) -> Dictionary:
	var said := Templates.say("hold.ricochet", {"n": stacks})
	return marked(text_line("effect", said, "rule"), [passive_mark("ricochet", "+%d" % stacks, Glyphs.colour_for("ricochet"))])


## The shield its machine's zap pays as this weapon fires, and the add it buys (the Buzzard's, 18
## November), headed by the mark the die's passive box shows for it; the number has the add in.
static func zap_line(cost: int, add: int) -> Dictionary:
	var said := Templates.say("hold.zap", {"cost": cost, "add": add})
	return marked(text_line("effect", said, "rule"), [passive_mark("shield", "-%d" % cost, Palette.SHIELD)])


## The heat its machine's dump would pass now (the Puffin's, 19 November; Skirmish.pass_preview), by
## heat's mark as the die shows it beside the stacks: the most one Frame could take, or what the heat
## pump's even split moves in all (`every`); none where the machine carries none (`carried`) or no
## other Frame can take any.
static func pass_line(heat: int, carried: int, every := false) -> Dictionary:
	var said := Templates.say("hold.passes_none")
	if heat > 0:
		said = Templates.say("hold.passes_all" if every else "hold.passes", {"n": heat})
	elif carried > 0:
		said = Templates.say("hold.passes_full")
	return marked(text_line("effect", said, "rule"), [mark("heat", Palette.HEAT, false)])


## What its machine's pull takes off an ally this equipment is spent on (the Puffin's, 19 November):
## up to its number, or all of it (Effects.PULL_ALL: the Puffin's Heatsink, 5 December).
static func pull_line(most: int) -> Dictionary:
	var said := Templates.say("hold.pull_all") if most >= Effects.PULL_ALL else Templates.say("hold.pull", {"n": most})
	return marked(text_line("effect", said, "rule"), [mark("heat", Palette.HEAT, false)])


## The terms under `point`, in the readout's own space; none off them.
func terms_at(point: Vector2) -> Array:
	for h in _hits:
		if (h["rect"] as Rect2).grow(TAP_GROW).has_point(point):
			return h["terms"]
	return []


## The laid-out rect of the term under `point`.
func _hit_rect(point: Vector2) -> Rect2:
	for h in _hits:
		if (h["rect"] as Rect2).grow(TAP_GROW).has_point(point):
			return h["rect"]
	return Rect2(point, Vector2.ZERO)


## Only a term takes a tap here; the rest of the readout lets it through to what lies under it.
func _has_point(point: Vector2) -> bool:
	return not terms_at(point).is_empty()


## A tap on a term opens its tip beside it. In a popup the press is the term's, so the screen
## under it never reads it as a tap on nothing; in a scrolling plate (the codex, the keywords
## list) the press goes on, so a drag that starts on a term still scrolls, and a card the term is
## on lets go of it once it is a tap.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.is_pressed() and not _in_scroller():
		accept_event()   # a finger's press comes again as its touch (Hud.pressed_through): the word's too
		return
	if not (event is InputEventMouseButton) or (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var mb := event as InputEventMouseButton
	if mb.pressed:
		_press_at = mb.position
		_press_terms = terms_at(mb.position)
		if not _press_terms.is_empty() and not _in_scroller():
			accept_event()
		return
	if _press_terms.is_empty():
		return
	var ids := _press_terms
	_press_terms = []
	if mb.position.distance_to(_press_at) <= TAP_SLOP:
		if _in_scroller():
			_let_go()
		else:
			accept_event()
		open_tip(ids, _hit_rect(_press_at))


## Open the tip for `ids` beside `rect` (the readout's own space): the tap's way, and the tests'.
func open_tip(ids: Array, rect: Rect2) -> KeywordTip:
	var xf := get_global_transform_with_canvas() if is_inside_tree() else Transform2D.IDENTITY
	return KeywordTip.open(self, ids, xf * rect)


## The button these words stand on (HudCard) lets go of a press that was a word's, as it does when a
## scroll begins, so the lift that follows chooses nothing.
func _let_go() -> void:
	var n := get_parent()
	while n != null:
		if n is BaseButton:
			n.notification(Control.NOTIFICATION_SCROLL_BEGIN)
		n = n.get_parent()


func _in_scroller() -> bool:
	var n := get_parent()
	while n != null:
		if n is ScrollContainer:
			return true
		n = n.get_parent()
	return false


## A moved number's arrow, a filled triangle from `left` on the baseline `left.y`, up or down by
## `trend`, sized to the text's `px`: which way the number moved, so it reads without its hue.
static func draw_arrow(ci: CanvasItem, left: Vector2, px: float, trend: int, ink: Color) -> void:
	var s := px * 0.33
	var cx := left.x + s
	var cy := left.y - px * 0.36
	var tip := Vector2(cx, cy - s) if trend > 0 else Vector2(cx, cy + s)
	var foot := cy + s * 0.8 if trend > 0 else cy - s * 0.8
	ci.draw_colored_polygon(PackedVector2Array([tip, Vector2(cx - s, foot), Vector2(cx + s, foot)]), ink)


## A line as text: its parts, a moved number with its arrow attached ("1–2▼ ×2▲").
static func line_text(l: Dictionary) -> String:
	var parts: Array = l.get("parts", [])
	if parts.is_empty():
		return str(l.get("text", ""))
	var out := str(l.get("label", ""))   # a gauge's label before its numbers
	for p in parts:
		var t := str(p.get("label", p["text"]))   # a mark by its name, as parts_line writes it
		if int(p.get("trend", 0)) != 0:
			t += "▲" if int(p["trend"]) > 0 else "▼"
		out += ("" if out.is_empty() or bool(p.get("glue", false)) else " ") + t
	return out


## The readout's text as one string, a line each, for tests and the log.
func text() -> String:
	var out: Array[String] = []
	for l in lines:
		out.append((str(l.get("place", "")) + "  " if not str(l.get("place", "")).is_empty() else "") + line_text(l))
	return "\n".join(out)
