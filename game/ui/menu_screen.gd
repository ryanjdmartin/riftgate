class_name MenuScreen
extends Control

## A screen of pages laid out for a phone, the campaign's and the main menu's alike (Ryan, 22
## December: "Taps are cheap on mobile, opening popups, highlighting selections in callouts, standard
## mobile first design elements"). Every page is one shape: what it is at the head, and a panel at the
## foot of the glass, which this makes and fits: tiles to tap (HudTile), what the chosen one says
## under them (HudCallout), and the page's foot (FootBar), BACK at its left and what to do next at its
## right, in the one place on every page. What is read once and put away opens as a popup over it
## (HudSheet), one at a time. Nothing scrolls sideways.
##
## A page may stand in a place, behind it all: the bay a Frame's page works in is here (`_stand_bay`),
## the campaign's others its own.
##
## A screen draws a page so: `_clear_page`; rows into `_fixed` (what keeps its place over the list: a
## sheet's facts, its tabs), tiles or lines into `_list`, the chosen tile's words into `_callout`, the
## foot's buttons onto `_bar`; then `_page_drawn`. Below those are the pieces both hangars are made
## of: a slot's picker (`_pick`), what a piece says, a Frame's module slots and the commander's
## powers.

const SIDE := 20.0          # the glass left either side of a page, and over and under it
const EDGE := 14.0
const PAD := 14.0           # the panel's margin
const LIST_LEAST := 208.0   # the tiles keep a row and the top of the next, however much the callout says
const SCRIM_UNDER := 44.0   # the head's shade holds to the head's foot, then fades out over this much

var _db: ContentDB
var _glass := Vector2(720.0, 1280.0)
var scenery := true               # the places in 3D; a test of the handlers alone builds none
var _under: Control               # the ground, behind everything
var _scene: Control               # the place shown, under everything
var _scrim: TextureRect           # the place darkened behind the head, so its words read over a lit wall
var _frame: MarginContainer       # the page, over both
var _head: VBoxContainer
var _title: Label                 # the head's two lines
var _sub: Label
var _panel: HudPanel
var _covered := Vector2.ZERO      # what the head covers from the glass's top, and the panel from its foot
var _fixed: VBoxContainer         # what stands over the tiles: a sheet's rows, a page's tabs
var _scroll: ScrollContainer      # the tiles, or a page's lines
var _list: VBoxContainer
var _callout: HudCallout          # what the chosen tile says
var _say: ScrollContainer         # and its scroller, for one that says more than the page has room for
var _bar: FootBar                 # the page's foot,
var _primary: HudButton           # and its filled button, the one thing to do next
var _codex: CodexBox
var _info: HudSheet = null        # the popup over the page while it is read
var _shown_tile: Control = null   # the chosen tile, kept in the list's window
var _tabs := {}                   # the tab each tabbed page is on, by the page
var _bay: MechBay = null          # the bay, its picture on the glass, and what takes a finger's drag on it
var _bay_tex: TextureRect = null
var _bay_drag: Control = null
var _bay_of := ""                 # the Frame on its pad, as it was built
var _pick: Dictionary = {}        # what a page's panel is choosing for, {} for nothing: its "kind" and the slot it is for, with "tab" its list and "take" the tile chosen in it


# ---------------------------------------------------------------- what a screen answers

## BACK, at the page's foot, and the phone's own.
func _on_back() -> void:
	pass


## The page's filled button.
func _on_primary() -> void:
	pass


## The page from what it stands on, as it is now.
func _refresh() -> void:
	pass


## The most of the glass the page's panel takes,
func _panel_most() -> float:
	return _glass.y


## and whether it takes all of it whatever it shows, so nothing over it jumps as a tab or a choice
## changes; else it is as tall as its rows.
func _panel_steady() -> bool:
	return false


## The place behind the page told what the head and the panel cover, `top` down from the glass's top
## and `foot` up from its foot, so it frames itself in what is left: the bay, where it stands.
func _cover_place(top: float, foot: float) -> void:
	_cover_bay(top, foot)


# ---------------------------------------------------------------- the glass

## The screen from the ground up: `ground` behind everything, the place over it, the head's shade, and
## the column a page stands in, for the screen to add its head, the glass it leaves and its panel to.
func _lay_out(ground: Control) -> VBoxContainer:
	_info = null
	_bay = null
	_bay_of = ""
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glass = get_viewport_rect().size if is_inside_tree() else Vector2(720.0, 1280.0)
	_under = ground
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	_scene = Control.new()
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scene)
	_scrim = TextureRect.new()
	_scrim.texture = _fade()
	_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.size = Vector2(_glass.x, 240.0)
	add_child(_scrim)
	var ins := Hud.safe_insets(self)
	_frame = MarginContainer.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE   # a touch between the head and the panel is the place's
	_frame.add_theme_constant_override("margin_left", int(SIDE))
	_frame.add_theme_constant_override("margin_right", int(SIDE))
	_frame.add_theme_constant_override("margin_top", int(EDGE + ins.x))
	_frame.add_theme_constant_override("margin_bottom", int(EDGE + ins.y))
	add_child(_frame)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	_frame.add_child(col)
	return col


## The page on the glass, or off it while a mode or a battle covers all of it: nothing under one is
## drawn.
func _stand_page(on: bool) -> void:
	for part in [_under, _scene, _scrim, _frame]:
		(part as Control).visible = on


## The glass a page has, clear of the phone's safe bands and its own edges.
func _tall() -> float:
	var ins := Hud.safe_insets(self)
	return _glass.y - ins.x - ins.y - EDGE * 2.0


## The head's shade: the ground colour, near solid from the top and fading out at its foot.
func _fade() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.8, 1.0])   # the second is the head's foot (`_cover`)
	g.colors = PackedColorArray([Color(Palette.BG, 0.97), Color(Palette.BG, 0.94), Color(Palette.BG, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 4
	tex.height = 96
	return tex


# ---------------------------------------------------------------- the bay

## A place's picture on the glass.
func _picture(place: SubViewport) -> TextureRect:
	var tex := TextureRect.new()
	tex.texture = place.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # a picture drawn smaller than the glass is smoothed as it is stretched (Settings.yard_scale)
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(tex)
	return tex


func _run_place(place: SubViewport, picture: TextureRect, on: bool) -> void:
	if place == null:
		return
	FramePace.pace(place, "menu", on)
	place.set_process(on)
	if picture != null:
		picture.visible = on


## The bay on the glass, built the first time it is wanted; `on` false, still and out of sight.
func _stand_bay(on: bool) -> void:
	if on and _bay == null:
		_bay = MechBay.new()
		_scene.add_child(_bay)
		_bay.setup(_db, _glass, Hud.density(self))
		_bay_tex = _picture(_bay)
		_bay_drag = Control.new()
		_bay_drag.gui_input.connect(_on_bay_drag)
		_scene.add_child(_bay_drag)
	if _bay != null:
		_run_place(_bay, _bay_tex, on)
		_bay_drag.visible = on


## The bay taken down: nothing of it is held behind a fight.
func _drop_bay() -> void:
	if _bay != null:
		for node in [_bay, _bay_tex, _bay_drag]:
			node.queue_free()
		_bay = null
		_bay_of = ""


## The bay told what of the glass the head and the panel cover, so it frames its Frame in what is
## left, which takes the drag.
func _cover_bay(top: float, foot: float) -> void:
	if _bay != null:
		_bay.cover(top, foot)
		_bay_drag.position = Vector2(0.0, top)
		_bay_drag.size = Vector2(_glass.x, maxf(0.0, _glass.y - foot - top))


func _on_bay_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_bay.turn((event as InputEventMouseMotion).relative.x * 0.012)


## Stand a Frame on the bay's pad, unless it stands there already as it is: `key` tells one fit of it
## from another.
func _to_pad(u: Unit, key: String) -> void:
	if not scenery or _bay == null or key == _bay_of:
		return
	_bay_of = key
	_bay.show_frame(u.chassis_id, MechView3D.plan_for(u, _db), u.paint, u.id)


# ---------------------------------------------------------------- the head and the panel

## The head's two lines: the page's name, and what stands there now.
func _make_titles() -> VBoxContainer:
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -2)
	_title = Hud.label("", 34, Palette.INK, Hud.display_bold())
	_title.clip_text = true
	titles.add_child(_title)
	_sub = Hud.label("", 18, Palette.HUD, Hud.display_bold())
	_sub.clip_text = true
	titles.add_child(_sub)
	return titles


## The head's two lines stepped down until each fits in `room`.
func _fit_titles(room: float) -> void:
	for pair in [[_title, 34, 22], [_sub, 18, 14]]:
		var l: Label = pair[0]
		var px := int(pair[1])
		while px > int(pair[2]) and Hud.display_bold().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 8.0 > room:
			px -= 1
		l.add_theme_font_size_override("font_size", px)
	_sub.visible = not _sub.text.is_empty()


func _make_panel() -> HudPanel:
	_panel = HudPanel.new(PAD)
	_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	_panel.add_child(body)
	_fixed = VBoxContainer.new()
	_fixed.add_theme_constant_override("separation", 10)
	_fixed.minimum_size_changed.connect(_fit_panel)
	body.add_child(_fixed)
	_scroll = Hud.scroller()
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	_list.minimum_size_changed.connect(_fit_panel)
	_scroll.add_child(_list)
	_say = Hud.scroller()
	body.add_child(_say)
	_callout = HudCallout.new()
	_callout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_callout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_callout.minimum_size_changed.connect(_fit_panel)
	_say.add_child(_callout)
	_bar = FootBar.new(_on_back, _on_primary)
	body.add_child(_bar)
	_primary = _bar.primary
	return _panel


## The page before it taken off the panel, its popup with it.
func _clear_page() -> void:
	_close_info()
	for host in [_fixed, _list]:
		for c in (host as Node).get_children():
			host.remove_child(c)
			c.queue_free()
	_callout.clear()
	_bar.clear()
	_shown_tile = null


## The page put together: laid out from its top, a finger free to drag it from anywhere on it.
func _page_drawn() -> void:
	_fixed.visible = _fixed.get_child_count() > 0
	Hud.pass_touches(_list)   # a drag scrolls from anywhere on it, the tiles and their buttons too
	Hud.pass_touches(_callout)
	_scroll.scroll_vertical = 0
	_say.scroll_vertical = 0
	_fit_panel()
	_fit_panel.call_deferred()   # again once laid out: a wrapped line knows its height only then


## The width a row of the panel has,
func _across() -> float:
	return _glass.x - (SIDE + PAD) * 2.0


## and a line of its callout, clear of its scroller's bar.
func _say_across() -> float:
	return HudCallout.room(_across()) - Hud.SCROLL_BAR


## The panel's height, and how the tiles and the callout share it. The callout is as tall as what it
## says, the tiles giving way to it down to LIST_LEAST, and past that it scrolls; a steady page keeps
## all it may take of the glass, the tiles taking what is left.
func _fit_panel() -> void:
	if _bar == null:
		return
	var list := _list.get_combined_minimum_size().y if _list.get_child_count() > 0 else 0.0
	var say := _callout.get_combined_minimum_size().y if _callout.visible else 0.0
	_scroll.visible = list > 0.0
	_say.visible = say > 0.0
	var rest := _panel.get_combined_minimum_size().y - (_scroll.custom_minimum_size.y if _scroll.visible else 0.0) - (_say.custom_minimum_size.y if _say.visible else 0.0)
	var room := maxf(LIST_LEAST, _panel_most() - rest)
	var steady := _panel_steady()
	if list <= 0.0:
		say = room if steady else minf(say, room)   # the tiles stand over it, unscrolled
	else:
		say = minf(say, room - minf(list, LIST_LEAST))
		list = room - say if steady else minf(list, room - say)
	_scroll.custom_minimum_size = Vector2(0.0, maxf(0.0, list))
	_say.custom_minimum_size = Vector2(0.0, maxf(0.0, say))
	_cover()
	if _shown_tile != null and is_inside_tree():
		_keep_shown.call_deferred()


## The head's shade brought just under the head, and the place told what of the glass is left it:
## from the sizes the two are about to be laid out at, since the panel is still where it stood when a
## page has just been drawn.
func _cover() -> void:
	var ins := Hud.safe_insets(self)
	_covered = Vector2(EDGE + ins.x + _head.get_combined_minimum_size().y, EDGE + ins.y + _panel.get_combined_minimum_size().y)
	_scrim.size = Vector2(_glass.x, _covered.x + SCRIM_UNDER)
	(_scrim.texture as GradientTexture2D).gradient.set_offset(1, _covered.x / _scrim.size.y)
	_cover_place(_covered.x, _covered.y)


## The chosen tile scrolled into the list's window.
func _keep_shown() -> void:
	if is_instance_valid(_shown_tile) and _scroll.is_ancestor_of(_shown_tile):
		_scroll.ensure_control_visible(_shown_tile)


## A page drawn again where the finger left it.
func _refresh_in_place() -> void:
	var keep := _scroll.scroll_vertical
	_refresh()
	_scroll.set_deferred("scroll_vertical", keep)


# ---------------------------------------------------------------- its popup and its tabs

## A popup over the page, the one before it shut: a tap outside it or the phone's back shuts it.
func _open_info(title: String, note: String = "") -> HudSheet:
	_close_info()
	var s := HudSheet.open(self, title, note)
	_keep_info(s)
	return s


func _keep_info(s: HudSheet) -> void:
	_info = s
	s.closed.connect(func() -> void:
		if _info == s:
			_info = null)


func _close_info() -> void:
	if _info != null:
		_info.close()
		_info = null


## The tab the page `page` stands on, of `list` ([key, word, count] each): the one the player chose,
## or the first with anything in it.
func _tab_of(page: String, list: Array) -> String:
	return _tab_shown(list, str(_tabs.get(page, "")))


## The one of `tabs` asked for, or the first with anything in it, or the first.
static func _tab_shown(tabs: Array, asked: String) -> String:
	if tabs.any(func(t) -> bool: return str(t[0]) == asked):
		return asked
	for t in tabs:
		if int(t[2]) != 0:
			return str(t[0])
	return str(tabs[0][0])


# ---------------------------------------------------------------- rows

## A line of a page's own words, wrapped to the panel.
func _line(text: String, colour: Color = Palette.INK) -> Label:
	var l := Hud.label(text, 20, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A button in a row of a page's own, a share of its width each.
func _button(word: String, on_pressed: Callable, enabled := true, filled := false) -> HudButton:
	var b := HudButton.new(word, on_pressed)
	b.font_size = 21
	b.filled = filled
	b.custom_minimum_size = Vector2(0, 68)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_enabled(enabled)
	return b


## Tiles in the list, or the line that says there are none.
func _show_tiles(tiles: Array, none: String, height: float) -> void:
	if tiles.is_empty():
		_list.add_child(_line(none, Hud.soft_ink()))
	else:
		_list.add_child(HudTile.grid(tiles, 4, height))


# ---------------------------------------------------------------- a picker

## A picker's head: the slot and what it holds, with what that says in short, so the piece chosen
## under it is read against it; a tap on it says the rest.
func _slot_head(place: String, held: String, empty: String, face: Face, on_read: Callable) -> void:
	if held.is_empty():
		var t := HudTile.new(empty)
		t.wide = true
		t.foot = place
		t.name_size = 21
		t.glyph = "plus"
		t.socket = true
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.tag = "fitted"
		_fixed.add_child(HudTile.grid([t], 1, HudTile.WIDE))
		return
	var card := HudCard.new(_across(), (_db.component_name(held) if face != null else _db.module_name(held)).to_upper(), on_read)
	card.state("%s  ·  FITTED" % place)
	if face != null:
		card.show_face(face)
		card.say_lines(RunCards.entry_said(_db, face))
	else:
		card.marked("module")
		card.say(_db.module_description(held))
	card.tag = "fitted"
	_fixed.add_child(card)


## The picker's tabs over its list: `tabs` is [key, word, count] in order. The tab shown is the one
## the player chose, or the first with anything in it as the picker opens (Ryan, 21 December, of a
## list whose shop sat a long scroll down: "Can't it be tabs?"). Returns the key shown.
func _pick_tabs(tabs: Array) -> String:
	var shown := _tab_shown(tabs, str(_pick.get("tab", "")))
	_pick["tab"] = shown
	_fixed.add_child(RunCards.tabs(tabs, shown, _pick_tab))
	return shown


func _pick_tab(key: String) -> void:
	_pick["tab"] = key
	_pick["take"] = ""
	_refresh()


## A tile of the picker's list, `take` its name in it and `id` what it stands for: lit while it is
## the one chosen.
func _pick_from(t: HudTile, take: String, id: String) -> HudTile:
	t.pressed.connect(_choose_pick.bind(take))
	t.tag = take
	t.chosen = take == str(_pick.get("take", ""))
	if t.chosen:
		_shown_tile = t
		_pick["id"] = id
	return t


## A component or a module to choose, `foot` a line under it and `count` how many are held; one past
## what can be spent is dimmed.
func _pick_tile(take: String, id: String, foot: String = "", count: String = "", afford := true) -> HudTile:
	var t := RunCards.module_tile(_db, id, Callable()) if _db.modules.has(id) else RunCards.piece_tile(_db, id, Callable())
	t.foot = foot
	t.foot_ink = Color(0, 0, 0, 0) if afford else Palette.LOSS
	t.dim = not afford
	t.count = count
	return _pick_from(t, take, id)


## A tile of a picker tapped: it says what it is; tapped again, let go.
func _choose_pick(take: String) -> void:
	_pick["take"] = "" if str(_pick.get("take", "")) == take else take
	_refresh_in_place()


## What a component or a module is, in the callout; on a Frame `wearing` it, as it is there.
func _say_piece(id: String, wearing: Unit = null) -> void:
	if _db.modules.has(id):
		_callout.say(RunCards.called(_db.module_name(id).to_upper()))
		_callout.say(RunCards.said("", _db.module_description(id), _say_across()))
		return
	_callout.say(RunCards.called(_db.component_name(id).to_upper()))
	_callout.say(RunCards.entry_lines(_db, RunCards.face_of(_db, id), RunCards.piece_rules(_db, id) if wearing == null else RunCards.rules_on(_db, wearing, id), _say_across()))


## A codex opened over the page and any popup on it.
func _read_codex(entry: Dictionary) -> void:
	_codex.move_to_front()
	_codex.open(entry)


# ---------------------------------------------------------------- a Frame

## A Frame in the callout: everything it is chosen by, each entry of its die opening what it says.
func _say_frame(u: Unit, note: String = "") -> void:
	for row in RunCards.frame_rows(_db, _codex, u, _say_across(), func(i: int) -> void: _read_entry(u, i), note):
		_callout.say(row)


## A die's entry read in a popup.
func _read_entry(u: Unit, place: int) -> void:
	var f: Face = Effects.upgraded_face(u, u.die.faces[place])
	_close_info()
	_keep_info(RunCards.read_entry(self, _db, f, RunCards.rules_on(_db, u, f.component), "ENTRY %s" % Hud.roman(place + 1)))


## A module read in a popup.
func _read_module(id: String) -> void:
	var s := _open_info(_db.module_name(id).to_upper(), "MODULE")
	s.add(RunCards.said("", _db.module_description(id), s.room()))


## A Frame's module slots, a tile each: `held` is what each holds in order, "" for none. `on_open` is
## called with the slot tapped; `shut`, an empty one takes no tap.
func _slot_tiles(held: Array, on_open: Callable, shut := false) -> GridContainer:
	var tiles: Array = []
	for i in range(held.size()):
		var id := str(held[i])
		var t := HudTile.new(_db.module_name(id).to_upper() if not id.is_empty() else "EMPTY MODULE SLOT", on_open.bind(i))
		t.wide = true
		t.glyph = "module" if not id.is_empty() else "plus"
		t.socket = id.is_empty()
		t.disabled = shut and id.is_empty()
		t.tag = "module:%d" % i
		tiles.append(t)
	return HudTile.grid(tiles, 2, HudTile.WIDE)


# ---------------------------------------------------------------- the commander's powers

## The powers brought, a tile a slot; `on_open` is called with the slot tapped.
func _power_tiles(picks: Array, on_open: Callable) -> GridContainer:
	var tiles: Array = []
	for slot in range(picks.size()):
		var id := str(picks[slot])
		var t := HudTile.new(Commander.name_of(id, _db).to_upper(), on_open.bind(slot))
		t.wide = true
		t.glyph = _power_glyph(id)
		t.foot = "POWER %s" % Hud.roman(slot + 1)
		t.tag = "power:%d" % slot
		tiles.append(t)
	return HudTile.grid(tiles, 2, HudTile.WIDE)


func _power_glyph(id: String) -> String:
	return PowerSlotView.glyph_for(str(_db.powers.get(id, {}).get("effect", "")))


## A power's slot opened: every power to bring, a card each, in a popup. A tap brings one, `on_pick`
## called with the slot and its id, one another slot holds trading places with it; on the one brought
## already it puts the popup away.
func _choose_power(slot: int, picks: Array, on_pick: Callable) -> void:
	var s := _open_info("POWER %s" % Hud.roman(slot + 1), "BRING ONE")
	for id in Commander.ids(_db):
		var at := picks.find(id)
		var card := HudCard.new(s.room(), Commander.name_of(str(id), _db).to_upper(), on_pick.bind(slot, str(id)) if at != slot else _close_info)
		card.marked(_power_glyph(str(id)))
		card.state("BROUGHT" if at == slot else ("IN SLOT %s" % Hud.roman(at + 1) if at >= 0 else ""))
		card.chosen = at == slot
		card.say(Commander.description(str(id), _db))
		card.tag = str(id)
		s.add(card)


# ---------------------------------------------------------------- names

func _maker_name(id: String) -> String:
	return str(_db.makers.get(id, {}).get("name", id))


func _chassis_name(id: String) -> String:
	return str(_db.chassis.get(id, {}).get("name", id)).to_upper()


func _domain_name(fid: String) -> String:
	return str(_db.factions.get(fid, {}).get("name", fid)).to_upper()


func _foe_name(fid: String) -> String:
	return str(_db.foes.get(fid, {}).get("name", fid)).to_upper()
