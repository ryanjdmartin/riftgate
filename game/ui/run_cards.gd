class_name RunCards
extends RefCounted

## The cards a run's screens share, between its battles (the campaign's and the Gauntlet's: one
## code tree, Ryan, 7 November), and the main menu with them: a machine's card with its plate, its
## passive and its die, a list of die entries, a section's heading and a hint, the codex's lists of
## Frames and Sprites, and the chooser a hangar opens over a hardpoint, a module slot or an
## upgrade's pick (and the menu over each of its picks).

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


## The codex's Frames under `list`: every chassis but a planned draft, by name, a row each with its
## plate under its name and CODEX (the campaign's INTEL and the main menu's CODEX; nothing keeps
## what a player has met yet, so all of it shows).
static func codex_frames(db: ContentDB, codex: CodexBox, list: VBoxContainer) -> void:
	var ids: Array = db.chassis.keys().filter(func(id) -> bool: return str(db.chassis[id].get("status", "")) != "planned")
	ids.sort_custom(func(a, b) -> bool: return str(db.chassis[a]["name"]) < str(db.chassis[b]["name"]))
	for id in ids:
		var u := db.make_mech(str(id))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		for l in [Hud.label(u.display_name.to_upper(), 20, Palette.INK, Hud.display_bold()), Hud.label(plate(db, str(id)), 13, Palette.MUTED, Hud.mono())]:
			l.clip_text = true
			words.add_child(l)
		list.add_child(_codex_row(words, codex_button(db, codex, u)))


## The codex's Sprites under `list`: a heading a domain (`heading` before its name), then every foe
## of it, a row each with CODEX; a promoted form, which shares its hero's name, says so.
static func codex_sprites(db: ContentDB, codex: CodexBox, list: VBoxContainer, heading: String = "") -> void:
	for fid in db.factions.keys():
		list.add_child(section(heading + str(db.factions[fid].get("name", fid)).to_upper()))
		for foe in db.foes.keys():
			if str(db.foes[foe].get("faction", "")) != str(fid):
				continue
			var id := str(foe)
			var words := Hud.label(str(db.foes[id].get("name", id)).to_upper() + ("  ·  PROMOTED" if db.foes[id].has("promotes") else ""), 16, Palette.INK)
			words.clip_text = true
			list.add_child(_codex_row(words, opens_codex(func() -> void: codex.open(db.codex_for_foe(db.make_foe(id))))))


static func _codex_row(words: Control, button: HudButton) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.custom_minimum_size = Vector2(0, 54)
	row.add_child(words)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return row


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
