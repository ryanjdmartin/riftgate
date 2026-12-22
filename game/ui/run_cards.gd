class_name RunCards
extends RefCounted

## The cards a run's screens share, between its battles (the campaign's and the Gauntlet's: one
## code tree, Ryan, 7 November), and the main menu with them: a machine's card with its plate, its
## passive and its die, a list of die entries, a section's heading and a hint, the codex's lists of
## Frames and Sprites, and the chooser a hangar opens over a hardpoint, a module slot or an
## upgrade's pick (and the menu over each of its picks). The tiles are the thing tapped (a piece, a
## module, a Frame, a Sprite, a die's entry); what one says when it is chosen is `called`, `plain`,
## `said`, `entry_lines` and `frame_rows`, for a callout or a popup.

const SIDE_BTN := Vector2(112, 46)   # a hangar's FIT and SWAP beside a row: a thumb's target
const NO_PICK := "\u0001"            # a chooser's row that says something and takes nothing


static func machine_panel(db: ContentDB, u: Unit, picked: bool) -> HudPanel:
	var panel := HudPanel.new(16.0)
	if not picked:
		panel.border = Color(Palette.HUD, 0.45)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Hud.label(u.display_name.to_upper(), 26, Palette.INK, Hud.display_bold()))
	box.add_child(Hud.label(plate(db, u.chassis_id), 14, Palette.MUTED, Hud.mono()))
	if not u.passive.is_empty():
		box.add_child(passive_block(u))
	box.add_child(face_list(u.die.faces, labels(db, u.die.faces)))
	return panel


# ---------------------------------------------------------------- tiles

## A component as a tile: its die entry over its name.
static func piece_tile(db: ContentDB, component_id: String, on_pressed: Callable) -> HudTile:
	var t := HudTile.new(db.component_name(component_id).to_upper(), on_pressed)
	t.show_face(face_of(db, component_id))
	t.tag = component_id
	return t


## A module as a tile.
static func module_tile(db: ContentDB, module_id: String, on_pressed: Callable) -> HudTile:
	var t := HudTile.new(db.module_name(module_id).to_upper(), on_pressed)
	t.glyph = "module"
	t.tag = module_id
	return t


## A Frame as a tile: its portrait over its name.
static func frame_tile(db: ContentDB, chassis_id: String, on_pressed: Callable) -> HudTile:
	var t := HudTile.new(str(db.chassis.get(chassis_id, {}).get("name", chassis_id)).to_upper(), on_pressed)
	t.show_picture(Sprites.portrait(chassis_id), false)
	t.tag = chassis_id
	return t


## A Sprite as a tile.
static func foe_tile(db: ContentDB, foe_id: String, on_pressed: Callable) -> HudTile:
	var t := HudTile.new(str(db.foes.get(foe_id, {}).get("name", foe_id)).to_upper(), on_pressed)
	t.show_picture(Sprites.combat_foe(foe_id))
	t.tag = foe_id
	return t


## A die as tiles, its entries in their places: `names` puts each one's name under it, four to a
## row; without them it is pictures alone, a row or two of them. `on_entry` is called with the place
## tapped, from 0.
static func die_tiles(db: ContentDB, faces: Array, on_entry: Callable, names := false) -> GridContainer:
	var tiles: Array = []
	for i in range(faces.size()):
		var f: Face = faces[i]
		var empty := f.component.is_empty()
		var t := HudTile.new(("EMPTY" if empty else db.component_name(f.component).to_upper()) if names else "", on_entry.bind(i))
		if empty:
			t.glyph = "plus"
			t.socket = true
		else:
			t.show_face(f)
		t.locked = f.fixed
		t.mark = Hud.roman(i + 1)
		t.bare = not names
		t.tag = i
		tiles.append(t)
	if names:
		return HudTile.grid(tiles, 4, HudTile.TALL)
	var cols := faces.size() if faces.size() <= 6 else ceili(faces.size() / 2.0)
	return HudTile.grid(tiles, maxi(5, cols), 118.0)


# ---------------------------------------------------------------- what a chosen tile says

## The head of what a thing says: its name, a word at its right (a price, a state) and, where
## `codex` opens one, CODEX.
static func called(title: String, note: String = "", codex: Callable = Callable(), note_ink: Color = Color(0, 0, 0, 0)) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := Hud.label(title, 28, Palette.INK, Hud.display_bold())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	if not note.is_empty():
		var n := Hud.label(note, 22, note_ink if note_ink.a > 0.0 else Palette.HUD, Hud.display_bold())
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
	if codex.is_valid():
		var b := HudButton.new("CODEX", codex)
		b.font_size = 19
		b.custom_minimum_size = Vector2(124, 56)
		row.add_child(b)
	return row


## A line under a name: a maker and a size, a kind and its tags.
static func plain(text: String, ink: Color = Color(0, 0, 0, 0), px: int = 18) -> Label:
	var l := Hud.label(text, px, ink if ink.a > 0.0 else Hud.soft_ink())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Gameplay text `room` wide, its terms lit and open to a tap.
static func said(title: String, text: String, room: float, px: int = 19) -> EntryReadout:
	var r := EntryReadout.new()
	r.set_lines(EntryReadout.titled_lines(title, text, px), room)
	return r


## What a die entry says, the codex's lines at the size a callout reads: its kind and its tags, then
## what it does and its own `rules` ([NAME, text] pairs).
static func entry_lines(db: ContentDB, f: Face, rules: Array, room: float) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var bits: Array = [EntryReadout.face_type(f).to_upper()]
	for t in f.tags:
		bits.append(str(t).to_upper())
	if not f.component.is_empty():
		bits.append("INTEGRATED" if f.fixed else "TIER %s" % Hud.roman(db.component_tier(f.component)))
	v.add_child(plain("  ·  ".join(bits.filter(func(b) -> bool: return not str(b).is_empty()))))
	var lines := EntryReadout.codex_lines(f, db, rules).slice(1)   # its name is the head's
	for l in lines:
		(l as Dictionary)["px"] = 19
	var r := EntryReadout.new()
	r.set_lines(lines, room)
	v.add_child(r)
	return v


## An entry in short, without its name or its own rules: what it does, on the lines the codex keeps for
## its numbers, its keywords and what it applies.
static func entry_said(db: ContentDB, f: Face, px: int = 18) -> Array:
	var lines := EntryReadout.codex_lines(f, db).slice(1)
	for l in lines:
		(l as Dictionary)["px"] = px
	return lines


## A component's own rules as the codex prints them, [NAME, text] pairs: read off a machine wearing
## it, since a passive says itself on the machine that carries it.
static func piece_rules(db: ContentDB, component_id: String) -> Array:
	for id in db.chassis.keys():
		var c: Dictionary = db.chassis[id]
		if str(c.get("status", "")) == "planned" or (c.get("fixed", []) as Array).has(component_id):
			continue
		return rules_on(db, db.make_mech(str(id), 0, Vector2i.ZERO, [component_id]), component_id)
	return []


## The rules of a piece on the machine that wears it, its upgrade's steps with them.
static func rules_on(db: ContentDB, u: Unit, component_id: String) -> Array:
	var entry := db.codex_for_unit(u)
	var faces: Array = entry["faces"]
	for i in range(faces.size()):
		if (faces[i] as Face).component == component_id:
			return entry["face_rules"][i]
	return []


## A Frame's numbers in cells across, each under its caption.
static func numbers(u: Unit) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for n in [["HULL", u.hull_max], ["SHIELD", u.shield_max], ["HEAT", u.heat_max], ["ARMOUR", u.armour], ["MOVE", u.movespeed]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(Hud.label(str(n[0]), 16, Hud.soft_ink()))
		cell.add_child(Hud.label(str(int(n[1])), 28, Palette.INK, Hud.display_bold()))
		row.add_child(cell)
	return row


## A Frame's passive, its name over its words, its terms lit.
static func passive_said(u: Unit, room: float) -> EntryReadout:
	return said(str(u.passive.get("name", "")).to_upper(), Templates.with_self(str(u.passive.get("description", "")), {"self": Templates.self_of(u)}), room)


## A Frame's maker and size on one line.
static func make_of(db: ContentDB, chassis_id: String) -> String:
	var c: Dictionary = db.chassis.get(chassis_id, {})
	return "%s  ·  %s" % [str(db.makers.get(str(c.get("maker", "")), {}).get("name", c.get("maker", ""))).to_upper(), str(c.get("size", "")).to_upper()]


## Everything a Frame is chosen by, rows for a callout or a list `room` wide: its name with CODEX,
## its maker, size and tier, its numbers, its passive, and its die, each entry opening what it says.
static func frame_rows(db: ContentDB, codex: CodexBox, u: Unit, room: float, on_entry: Callable, note: String = "") -> Array:
	var out: Array = [called(u.display_name.to_upper(), note, func() -> void: codex.open(db.codex_for_unit(u))),
		plain("%s  ·  TIER %s" % [make_of(db, u.chassis_id), Hud.roman(db.machine_tier(u.chassis_id, u.branches, u.tier))]), numbers(u)]
	if not u.passive.is_empty():
		out.append(passive_said(u, room))
	out.append(die_tiles(db, u.die.faces, on_entry))
	return out


## A die entry read in a popup over `host`: its picture beside what it says.
static func read_entry(host: Control, db: ContentDB, f: Face, rules: Array, note: String = "") -> HudSheet:
	var name_ := db.component_name(f.component).to_upper() if not f.component.is_empty() else "EMPTY HARDPOINT"
	var s := HudSheet.open(host, name_, note)
	if f.component.is_empty():
		s.add(plain("Nothing is fitted here, so the entry is a blank."))
		return s
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var holder := Control.new()
	holder.custom_minimum_size = DieFaceView.view_size()
	var die := HudTile.still_die()
	die.set_face(f)
	holder.add_child(die)
	row.add_child(holder)
	row.add_child(entry_lines(db, f, rules, s.room() - DieFaceView.view_size().x - 18.0))
	s.add(row)
	return s


## A page's tabs, one width each however long their words, the one `shown` filled: `tabs` is [key,
## word, count] in order, a count under its word (-1 for none). One with nothing in it is dimmed and
## stays in its place.
static func tabs(list: Array, shown: String, on_pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for t in list:
		var b := HudButton.new(str(t[1]), on_pick.bind(str(t[0])))
		var n := int(t[2])
		b.under = str(n) if n >= 0 else ""
		b.font_size = 18
		b.filled = str(t[0]) == shown
		b.custom_minimum_size = Vector2(0, 68 if n >= 0 else 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_enabled(b.filled or n != 0)
		row.add_child(b)
	return row


# ---------------------------------------------------------------- cards and lists

## A machine's passive as the codex prints it: its name a line of its own in bold, its words under
## it (Ryan, 4 December: "the passive name should be on its own line with the text under it, not beside").
static func passive_block(u: Unit) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(Hud.label(str(u.passive.get("name", "")).to_upper(), 17, Palette.INK, Hud.display_bold()))
	var said := Templates.with_self(str(u.passive.get("description", "")), {"self": Templates.self_of(u)})
	if not said.strip_edges().is_empty():
		var l := Hud.label(said, 17, Palette.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	return v


## A chassis's maker, size and numbers on one line.
static func plate(db: ContentDB, chassis_id: String) -> String:
	var c: Dictionary = db.chassis.get(chassis_id, {})
	return "%s  ·  %s  ·  TIER %d  ·  HULL %d  ·  SHIELD %d" % [str(db.makers.get(str(c.get("maker", "")), {}).get("name", c.get("maker", ""))).to_upper(),
		str(c.get("size", "")).to_upper(), int(c.get("tier", 0)), int(c.get("hull", 0)), int(c.get("shield", 0))]


static func codex_button(db: ContentDB, codex: CodexBox, u: Unit) -> HudButton:
	return opens_codex(func() -> void: codex.open(db.codex_for_unit(u)))


## CODEX beside a row, opening what `on_pressed` opens.
static func opens_codex(on_pressed: Callable) -> HudButton:
	var b := HudButton.new("CODEX", on_pressed)
	b.ghost = true
	b.font_size = 17
	b.custom_minimum_size = Vector2(120, 48)
	return b


## The codex's Frames (the campaign's INTEL and the main menu's CODEX alike): every chassis but a
## planned draft, by name, a tap on one opening its entry (nothing keeps what a player has met yet, so
## all of it shows).
static func codex_frames(db: ContentDB, codex: CodexBox) -> GridContainer:
	var tiles: Array = []
	var ids: Array = db.chassis.keys().filter(func(id) -> bool: return str(db.chassis[id].get("status", "")) != "planned")
	ids.sort_custom(func(a, b) -> bool: return str(db.chassis[a]["name"]) < str(db.chassis[b]["name"]))
	for id in ids:
		var t := frame_tile(db, str(id), func() -> void: codex.open(db.codex_for_unit(db.make_mech(str(id)))))
		t.foot = "TIER %s" % Hud.roman(int(db.chassis[id].get("tier", 1)))
		tiles.append(t)
	return HudTile.grid(tiles, 4, HudTile.TALL_FOOT)


## A tab a domain over its Sprites, the first where `shown` names none.
static func domain_tabs(db: ContentDB, shown: String, on_pick: Callable) -> HBoxContainer:
	var list: Array = []
	for fid in db.factions.keys():
		list.append([str(fid), str(db.factions[fid].get("name", fid)).to_upper(), -1])
	return tabs(list, shown_domain(db, shown), on_pick)


static func shown_domain(db: ContentDB, shown: String) -> String:
	return shown if db.factions.has(shown) else str(db.factions.keys()[0])


## One domain's Sprites, the same: a promoted form, which shares its hero's name, says so.
static func codex_sprites(db: ContentDB, codex: CodexBox, domain: String) -> GridContainer:
	var tiles: Array = []
	for foe in db.foes.keys():
		if str(db.foes[foe].get("faction", "")) != shown_domain(db, domain):
			continue
		var id := str(foe)
		var t := foe_tile(db, id, func() -> void: codex.open(db.codex_for_foe(db.make_foe(id))))
		t.foot = "PROMOTED" if db.foes[id].has("promotes") else ("BACK RANK" if str(db.foes[id].get("rank", "front")) == "back" else "")
		tiles.append(t)
	return HudTile.grid(tiles, 4, HudTile.TALL_FOOT)


## A list of die entries; `die` false for pieces that are no machine's die (no places shown).
static func face_list(faces: Array, face_labels: Array, die: bool = true) -> FaceListView:
	var fl := FaceListView.new()
	fl.labels = face_labels
	fl.numerals = die
	fl.custom_minimum_size = Vector2(0, FaceListView.ROW * faces.size())
	fl.set_faces(faces, -1)
	return fl


## A component as its entry on a die.
static func face_of(db: ContentDB, component_id: String) -> Face:
	return db.build_die([], [component_id], 1).faces[0]


static func labels(db: ContentDB, faces: Array) -> Array:
	var out: Array = []
	for f in faces:
		out.append("" if f.component.is_empty() else db.component_name(f.component).to_upper() + ("  ·  INTEGRATED" if f.fixed else ""))
	return out


static func section(text: String) -> Label:
	var l := Hud.label(text, 20, Palette.HUD, Hud.display_bold())
	l.custom_minimum_size = Vector2(0, 30)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


static func hint(text: String) -> Label:
	var l := Hud.label(text, 17, Palette.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A chooser over `host`, the whole glass shaded: `options` a row each, [its words, a Face to draw
## as a die's entry or null for words alone, the id `on_pick` is called with], an id of "" reading
## STRIP and NO_PICK a row with no button; `take` the button's word for the rest. The row whose id
## is `current` (the pick standing now, where there is one) wears its button filled. CANCEL calls
## `on_cancel`. Returns the shade, the host's to free.
static func chooser(host: Control, title: String, options: Array, on_pick: Callable, on_cancel: Callable, take: String = "FIT", current: String = NO_PICK) -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(shade)
	var ins := Hud.safe_insets(host)
	var panel := HudPanel.new(18.0)
	panel.position = Vector2(20, 80 + ins.x)
	panel.size = Vector2(680, Hud.screen_height(host) - 160 - ins.x - ins.y)
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := Hud.label(title, 22, Palette.INK, Hud.display_bold())
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 16
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for opt in options:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		if opt[1] != null:
			var fl := face_list([opt[1]], [opt[0]], false)
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(fl)
		else:
			var l := Hud.label(str(opt[0]), 17, Palette.INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size = Vector2(0, SIDE_BTN.y)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(l)
		if str(opt[2]) == NO_PICK:
			continue
		var b := HudButton.new(take if not str(opt[2]).is_empty() else "STRIP", on_pick.bind(str(opt[2])))
		b.font_size = 17
		b.filled = str(opt[2]) == current
		b.custom_minimum_size = SIDE_BTN
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	Hud.pass_touches(list)
	var cancel := HudButton.new("CANCEL", on_cancel)
	cancel.ghost = true
	cancel.custom_minimum_size = Vector2(0, 56)
	col.add_child(cancel)
	return shade
