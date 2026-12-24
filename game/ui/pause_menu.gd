class_name PauseMenu
extends Control

## The pause menu (Ryan, 22 September): MENU on either screen opens it over a scrim that
## swallows input. Three pages. PAUSED: resume, settings, quit. SETTINGS: the display's
## colour and the knobs a player may want (brightness, the pace of moves, the pace of the
## enemy's turn, the glitch, the scan bar; Ryan, 22 September: saturation and bloom made no
## difference a player would want), saved through `Settings` and applied live by the host
## screen. QUIT asks first, then `quit_requested` (Ryan, 23 September): the host leaves for
## the main menu; a battle started from the menu is saved where it stands (SaveGame).
##
## The main menu's SETTINGS is this menu opened on its SETTINGS page (`open_on`), the same knobs
## as in play: its BACK, and its scrim, shut the menu where PAUSED would stand.
##
## A colour change rebuilds the host screen, which is not instant: the menu stays up, a
## mask says so, and the host must keep this node through its rebuild (it is a child).
##
## Under the PAUSED page, in the scrim's empty space, a second plate is the music: what is
## playing, by title and working label, with previous and next through the screen's set
## (Ryan, 25 September: on the page itself, not a settings item).
##
## KEYWORDS (Ryan, 26 October: "We need a keywords list in the pause menu"): every term the
## dice and the chips print, by kind, each with its codex line, in a scroller. In play a term in
## shown text takes a tap for its own line (KeywordTip), so the list lives here alone (Ryan, 30
## October: "if we have contextual help that can get repurposed or removed and just live in the
## menu"; "And yes remove keywords button").
##
## COLOURS, a debug build's page under SETTINGS (Ryan, 30 October: "put in a whole colour wheel
## or hex entry"; then "simplified to only what we need"): the colours that carry a meaning and
## the HUD presets (ColourTuner), each with its swatch, which opens a picker (wheel, sliders and
## hex), its hex and RESET; PEEK hides the menu until a tap, COPY puts the changed colours on the
## clipboard as text, RESET ALL asks twice.

signal resumed
signal display_changed(key: String, value: Variant)
signal hud_changed
signal quit_requested
signal withdraw_requested   # WITHDRAW, asked first: a campaign's battle conceded (Campaign.withdraw)

const WIDTH := 560.0
const MUSIC_GAP := 18.0   # between the menu's panel and the music plate
const TOP_LIST := 64.0     # the keywords page's panel top
const LIST_CHROME := 230.0 # its title, button, margins and a gap under it: the rest is the list
const TOOL_ROW := 66.0     # the colours page's row of tools above its BACK
const CAPTION_W := 160.0   # the captions' column, wide enough for the longest (SKIRMISH CONTROLS), so every row's controls start level

## The keywords list's kinds, in the order the page shows them: the vocabulary's category and the
## page's heading for it.
const GLOSSARY := [["damage", "DAMAGE"], ["reach", "REACH"], ["keyword", "KEYWORDS"], ["component_property", "RULES ON A COMPONENT"], ["status", "STATUSES"], ["foe", "SPRITES' MOVES"]]

var _scrim: ColorRect
var _panel: HudPanel
var _rows: VBoxContainer
var _mask: Control
var _music: HudPanel
var _music_label: Label
var _music_title: Label
var _music_prev: HudButton
var _music_next: HudButton
var _music_loop := "?"    # the loop the plate shows; "?" so the first poll draws it
var _page := "paused"
var _home := "paused"     # the page the menu was opened on: BACK from it, and a tap on the scrim, shut it
## Whether PAUSED offers WITHDRAW: a campaign's battle on the player's turn on the map
## (Battle.can_withdraw), set by its host as the menu opens.
var withdrawable := false
var _busy := false
var _list: ScrollContainer = null   # the keywords, colours or trials page's scroller, sized to the glass in _fit
var _peeking := false     # the colours page's PEEK: the menu hidden until a tap
var _peek_tag: HudPanel
var _reset_armed := false # RESET ALL asks twice


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_scrim = ColorRect.new()
	_scrim.color = Color(0, 0, 0, 0.7)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.gui_input.connect(func(e: InputEvent) -> void:
		if _peeking and e is InputEventMouseButton and e.pressed:
			_peek(false)
		elif e is InputEventMouseButton and e.pressed and _page == _home and not _busy:
			close())
	add_child(_scrim)
	_panel = HudPanel.new(24.0)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.position = Vector2(80, 240)
	_panel.size = Vector2(WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 12)
	_panel.add_child(_rows)
	_music = _music_plate()
	add_child(_music)
	_peek_tag = HudPanel.new(10.0)
	_peek_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_peek_tag.add_child(Hud.label("PEEK // TAP TO RETURN", 14, Palette.HUD, Hud.mono()))
	_peek_tag.position = Vector2(220, 8)
	_peek_tag.visible = false
	add_child(_peek_tag)
	_mask = BusyMask.new()
	_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mask.visible = false
	add_child(_mask)


## Open on PAUSED, from MENU.
func open() -> void:
	open_on("paused")


## Open on `page` (the main menu's SETTINGS opens on "settings"): BACK from it shuts the menu.
func open_on(page: String) -> void:
	_home = page
	_music_loop = "?"
	_show_page(page)
	visible = true
	Sound.play("menu_open")
	Sound.duck(true)


## BACK from `page`'s own level: up to `up`, or shut where the menu was opened on it.
func _back_from(page: String, up: String) -> void:
	if page == _home:
		close()
	else:
		_show_page(up)


## Escape and the phone's own back, while the menu is up: out of a peek, else the page's own BACK.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _peeking:
		_peek(false)
	elif not _busy:
		_back_from(_page, "settings" if ["frame_rate", "trials", "colours"].has(_page) else "paused")


func close() -> void:
	visible = false
	Sound.play("menu_close")
	Sound.duck(false)
	resumed.emit()


func is_open() -> bool:
	return visible


func _show_page(page: String) -> void:
	# A page shown again over itself (a dial pressed) keeps its scroller where the thumb left it.
	var kept := _list.scroll_vertical if page == _page and _list != null and is_instance_valid(_list) else 0
	_page = page
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	match page:
		"paused":
			_title("PAUSED")
			_button("RESUME", close, true, "")   # close() plays the menu closing
			_button("KEYWORDS", func() -> void: _show_page("keywords"))
			_button("SETTINGS", func() -> void: _show_page("settings"))
			if withdrawable:
				_button("WITHDRAW", func() -> void: _show_page("withdraw"))
			_button("QUIT", func() -> void: _show_page("quit"))
		"settings":
			_title("SETTINGS")
			_colour_row()
			_slider("BRIGHTNESS", "brightness")
			_slider("MOVE PACE", "pace")
			_slider("ENEMY PACE", "enemy_pace")
			_toggle("GLITCH", "glitch")
			_toggle("SCAN BAR", "scan")
			_choice_row("SKIRMISH CONTROLS", "skirmish_controls", Settings.SKIRMISH_CONTROLS)
			_choice_row("AA MODE", "aa_mode", Settings.AA_MODES, Settings.AA_LABELS)   # the 3D's anti-aliasing (Hud.aa_mode)
			_choice_row("MAP VIEW", "map_view", Settings.MAP_VIEWS, Settings.MAP_VIEW_LABELS)   # the battle map's orientation (MapOrient)
			_button("FRAME RATE", func() -> void: _show_page("frame_rate"))   # a page of its own, so the settings fit every glass
			_slider("MUSIC", "music")
			_slider("EFFECTS", "effects")
			_slider("VOICE", "voice")
			_credit("Voice: Jenny (Dioco)")   # her licence asks for it (CREDITS.md is the record)
			if OS.is_debug_build():
				_choice_row("MAP LOOK", "map_look", Settings.MAP_LOOKS)   # what the battlefield is made of, a trial (Settings.map_look)
				_toggle("EVERY LINE", "voice_test")   # Jenny on every hook, every time: to hear them all on the phone
				_button("TRIALS", func() -> void: _show_page("trials"))   # the trial dials, each a number still to be picked by play (the page's own note lists them), a page of their own so the settings fit every glass
				_button("COLOURS", func() -> void: _show_page("colours"))   # the colours that carry a meaning and the HUD presets, by wheel or hex (ColourTuner)
			_button("BACK", func() -> void: _back_from("settings", "paused"), false, "ui_back")
		"frame_rate":
			# The 3D's frames a second on each kind of screen (FramePace): a lower one draws less
			# and spares the battery, and the panels keep the glass's rate.
			_title("FRAME RATE")
			for kind in Settings.PACE_KINDS:
				_choice_row(str(kind).to_upper(), "fps_" + str(kind), Settings.FRAME_RATES)
			if OS.is_debug_build():
				_choice_row("YARD SCALE", "yard_scale", Settings.YARD_SCALES)   # the staging ground's picture, drawn smaller and stretched; read as the campaign's screen comes back
			_button("BACK", func() -> void: _show_page("settings"), false, "ui_back")
		"trials":
			# A debug build's dials for what is tried in person, the game's own until one is
			# picked: the packs a mouth sends, the wall strike, the pack bonus and the field's depth
			# for the tide, and when Phased lands, each read as the next battle starts, under a set
			# that lays the page back as built. A dial leaves this page with its question; one that
			# can be settled in talk is a runner's what-if and never a row here (Settings has the
			# page's cut of 24 November).
			_title("TRIALS")
			# The dials stand in a scroller, as the keywords do, so a glass of any height holds
			# them (14 November: at twelve rows the page had outgrown the 1280 glass, and the
			# basics' two came): the rows below go to its column, then the page's own take BACK.
			_list = _scroller()
			_rows.add_child(_list)
			var page_rows := _rows
			_rows = _list.get_child(0)
			_set_row("SET", [["GAME'S OWN", _trials_as_built()]])   # every dial back to the game's own in one press
			_credit("The game's own: SENDS 2, STRIKE 5, PACK BONUS +½, FIELD DEPTH 12.")
			_choice_row("SENDS", "mouth_sends", Settings.SENDS)   # the packs every mouth sends at a peak, the rift and each tear (Battlefield.sends_trial; Ryan, 24 November: "a very useful tuning dial for convergences")
			_credit("Packs the rift and every tear send at a wave. Next battle.")
			_choice_row("STRIKE", "wall_strike", Settings.STRIKES)   # what a pip of threat rating strikes the wall for, five the game's (Battlefield.strike_trial; Ryan, 23 November: "Reduce foe damage to the wall so that quantity matters")
			_credit("What a pip of threat rating strikes the wall for. Next battle.")
			_choice_row("PACK BONUS", "pack_bonus", Settings.PACK_BONUSES, Settings.PACK_BONUS_LABELS)   # what a pack pays the Rupture meter as it falls, on top of its rating (Battle.pack_bonus_trial; the same day: "a flat fracture bonus to a pack on top of the per-foe weight")
			_credit("Pips a pack pays the Rupture as it falls, over its rating. Next battle.")
			_choice_row("FIELD DEPTH", "field_depth", Settings.FIELD_DEPTHS)   # the field's depth in rows, twelve the game's (Ramp.depth_trial; Ryan, 23 November: "I think 12, 14, and 16 unit field depths all have their merit")
			_credit("Rows from the rift to the wall. Next battle.")
			_choice_row("PHASED", "phased_form", Settings.PHASED_FORMS, Settings.PHASED_FORM_LABELS)   # when a machine's Phased lands (Skirmish.phase_at_once; Ryan, 20 November: "Set the debug toggle for phased")
			_credit("A machine's Phased as the round ends, through the next; or at once, until the round ends. Next battle.")
			_rows = page_rows
			_list.set_deferred("scroll_vertical", kept)
			_button("BACK", func() -> void: _show_page("settings"), false, "ui_back")
		"colours":
			_title("COLOURS")
			_list = _colours_list()
			_rows.add_child(_list)
			_colour_tools()
			_button("BACK", func() -> void: _show_page("settings"), false, "ui_back")
		"keywords":
			_title("KEYWORDS")
			_list = _keywords_list()
			_rows.add_child(_list)
			_button("BACK", func() -> void: _back_from("keywords", "paused"), false, "ui_back")
		"withdraw":
			_title("WITHDRAW?")
			var w := Hud.label("The city falls. Surviving Frames return, and you keep the salvage and loot earned so far.", 18, Palette.MUTED)
			w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			w.autowrap_mode = TextServer.AUTOWRAP_WORD
			_rows.add_child(w)
			_button("STAY", func() -> void: _show_page("paused"), true, "ui_back")
			_button("WITHDRAW", func() -> void:
				visible = false
				Sound.duck(false)
				withdraw_requested.emit(), false, "confirm")
		"quit":
			_title("QUIT?")
			var l := Hud.label("Leave for the main menu. A battle is kept where it stands.", 18, Palette.MUTED)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			_rows.add_child(l)
			_button("STAY", func() -> void: _show_page("paused"), true, "ui_back")
			_button("QUIT", func() -> void:
				visible = false
				Sound.duck(false)
				quit_requested.emit(), false, "confirm")
	_fit()
	_fit.call_deferred()


func _fit() -> void:
	# The keywords and colours pages stand tall from near the top, each scroller taking what the
	# glass has.
	var listed := _page == "keywords" or _page == "colours" or _page == "trials"
	_panel.position.y = TOP_LIST if listed else 240.0
	if listed and _list != null:
		var tall := size.y if size.y > 0.0 else 1280.0
		var chrome := LIST_CHROME + (TOOL_ROW if _page == "colours" else 0.0)
		_list.custom_minimum_size = Vector2(WIDTH - 48.0, maxf(320.0, tall - TOP_LIST - chrome))
	_panel.reset_size()
	_panel.size = Vector2(WIDTH, _panel.get_combined_minimum_size().y)
	_music.visible = _page == "paused"
	_music.reset_size()
	_music.size = Vector2(WIDTH, _music.get_combined_minimum_size().y)
	_music.position = Vector2(_panel.position.x, _panel.position.y + _panel.size.y + MUSIC_GAP)


## The plate follows the music while the menu is up: a skip changes the title at once, and
## a set that rolls over under the menu changes it too.
func _process(_delta: float) -> void:
	if not visible:
		return
	var loop := Sound.track()
	if loop == _music_loop:
		return
	_music_loop = loop
	if loop.is_empty():
		_music_label.text = "MUSIC"
		_music_title.text = "NOTHING PLAYING"
		_music_title.add_theme_color_override("font_color", Palette.MUTED)
	else:
		_music_label.text = "NOW PLAYING // %s" % Sound.label(loop).to_upper()
		_music_title.text = Sound.title(loop).to_upper()
		_music_title.add_theme_color_override("font_color", Palette.HUD)
	var can_skip := Sound.can_skip()
	_music_prev.set_enabled(can_skip)
	_music_next.set_enabled(can_skip)


## The music plate: previous, the readout (label over title), next.
func _music_plate() -> HudPanel:
	var plate := HudPanel.new(14.0)
	plate.custom_minimum_size = Vector2(WIDTH, 0)
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_music_prev = HudButton.new("", func() -> void: Sound.skip(-1))
	_music_prev.glyph = "prev"
	_music_prev.custom_minimum_size = Vector2(60, 60)
	row.add_child(_music_prev)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	_music_label = Hud.label("", 16, Hud.soft_ink())
	_music_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_music_label)
	_music_title = Hud.label("", 26, Palette.HUD, Hud.display_bold())
	_music_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_music_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mid.add_child(_music_title)
	row.add_child(mid)
	_music_next = HudButton.new("", func() -> void: Sound.skip(1))
	_music_next.glyph = "next"
	_music_next.custom_minimum_size = Vector2(60, 60)
	row.add_child(_music_next)
	plate.add_child(row)
	return plate


func _title(text: String) -> void:
	var l := Hud.label(text, 30, Palette.HUD, Hud.display_bold())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(l)


## A menu button: forward is the press (the default), back is a dismiss, and an action the
## menu commits to is a confirm (the palette: the menu's forward, back and select).
func _button(text: String, on_pressed: Callable, filled: bool = false, sound: String = "ui_tap") -> void:
	var b := HudButton.new(text, on_pressed)
	b.sound = sound
	b.filled = filled
	b.custom_minimum_size = Vector2(0, 54)
	_rows.add_child(b)


## A row's name, in the ink at a size a phone reads (Ryan, 22 December: "The ink text in the
## settings menu is impossible to read"), as the COLOURS page names each colour.
func _caption(text: String) -> Label:
	var l := Hud.label(text, 18, Palette.INK, Hud.display_bold())
	l.custom_minimum_size = Vector2(CAPTION_W, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## A settings page's plain words under a control: smaller than a caption and a step softer, never
## the muted grey. It wraps to the page, so a long one never widens it past the glass.
func _note(text: String) -> Label:
	var l := Hud.label(text, 16, Hud.soft_ink())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return l


## The display's colour: one swatch per chrome, the current one filled. Changing it
## rebuilds the host screen behind the mask; the menu stays on this page.
func _colour_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption("DISPLAY"))
	for id in Settings.HUD_OPTIONS.keys():
		var b := HudButton.new(str(id).to_upper())
		b.font_size = 14
		b.color_override = Settings.HUD_OPTIONS[id]
		b.filled = Settings.hud == id
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			if Settings.hud != id and not _busy:
				_change_hud(str(id)))
		row.add_child(b)
	_rows.add_child(row)


## The mask gets two frames on screen before the rebuild blocks the thread, then the host
## rebuilds, then the page is drawn again in the new colour.
func _change_hud(id: String) -> void:
	_busy = true
	_mask.visible = true
	_mask.move_to_front()
	if is_inside_tree():
		await get_tree().process_frame
		await get_tree().process_frame
	Settings.set_hud(id)
	hud_changed.emit()
	if not is_instance_valid(self):
		return
	_show_page(_page)
	_mask.visible = false
	_busy = false


func _slider(caption: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption(caption))
	var s := HSlider.new()
	var range_v: Vector2 = Settings.DISPLAY_RANGES[key]
	s.min_value = range_v.x
	s.max_value = range_v.y
	s.step = (range_v.y - range_v.x) / 40.0
	s.value = float(Settings.display[key])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 28)
	s.value_changed.connect(func(v: float) -> void:
		Settings.set_display(key, v)
		if key in ["music", "effects", "voice"]:
			Sound.apply_settings()
		display_changed.emit(key, v))
	row.add_child(s)
	_rows.add_child(row)


## A line under the knob it belongs to: a credit, or what a trial's dial sets.
func _credit(text: String) -> void:
	var l := _note(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rows.add_child(l)


func _toggle(caption: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption(caption))
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.display[key])
	c.toggled.connect(func(on: bool) -> void:
		Settings.set_display(key, on)
		if key == "voice_test":
			Sound.apply_settings()
		display_changed.emit(key, on))
	row.add_child(c)
	_rows.add_child(row)


## A setting with a few named options (where the skirmish's controls sit, the AA mode): one
## button an option, labelled from `labels` or the option upper-cased, the current one filled,
## as the display's colours are. A screen on show rebuilds behind the menu.
func _choice_row(caption: String, key: String, options: Array, labels: Dictionary = {}) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption(caption))
	for id in options:
		var b := HudButton.new(str(labels.get(id, str(id).to_upper())))
		b.font_size = 14
		b.filled = str(Settings.display.get(key, Settings.DISPLAY_DEFAULTS[key])) == id
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _list != null and _list.is_ancestor_of(_rows):
			b.mouse_filter = Control.MOUSE_FILTER_PASS   # in a scroller a finger's drag that starts on a dial scrolls the page (the trials')
		b.pressed.connect(func() -> void:
			if str(Settings.display.get(key, Settings.DISPLAY_DEFAULTS[key])) == id:
				return
			Settings.set_display(key, id)
			display_changed.emit(key, id)
			_show_page(_page))
		row.add_child(b)
	_rows.add_child(row)


## A row of sets on the trials' page: each button lays several dials at once (its dictionary of
## settings) and draws the page again, filled while every dial of its set stands as it lays it.
func _set_row(caption: String, sets: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption(caption))
	for entry in sets:
		var values: Dictionary = entry[1]
		var b := HudButton.new(str(entry[0]))
		b.font_size = 14
		b.filled = values.keys().all(func(k) -> bool: return str(Settings.display.get(k, Settings.DISPLAY_DEFAULTS[k])) == str(values[k]))
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _list != null and _list.is_ancestor_of(_rows):
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(func() -> void:
			Settings.set_displays(values)
			for k in values.keys():
				display_changed.emit(str(k), values[k])
			_show_page(_page))
		row.add_child(b)
	_rows.add_child(row)


## Every trial dial at the game's own (the trials' page's GAME'S OWN).
func _trials_as_built() -> Dictionary:
	var out := {}
	for key in Settings.TRIAL_KEYS:
		out[key] = Settings.DISPLAY_DEFAULTS[key]
	return out


## The mask over the menu while the host rebuilds: a dark shade, a line of mono text and a
## hex ring, in the colour being switched to. It swallows every tap.
class BusyMask extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.75))
		var c := size * 0.5
		var hud := Palette.HUD
		draw_polyline(Hex.corners(c + Vector2(0, -30), 26.0) + PackedVector2Array([Hex.corners(c + Vector2(0, -30), 26.0)[0]]), hud, 2.0, true)
		draw_polyline(Hex.corners(c + Vector2(0, -30), 14.0) + PackedVector2Array([Hex.corners(c + Vector2(0, -30), 14.0)[0]]), Color(hud, 0.5), 1.5, true)
		draw_string(Hud.mono(), Vector2(0, c.y + 30.0), "RECONFIGURING DISPLAY", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, hud)


## The keywords list as data: each kind's heading and its terms, [name, codex, id] sorted by
## name; only what the engine runs (a planned term is never shown). The statuses are filed by what each is to its unit (Ryan, 9 November: buffs and
## debuffs "clearly labeled as such, so that it's clear what gets purged"): the words about them
## first, then the buffs, the debuffs and the abilities, each under its own heading.
const STATUS_GROUPS := [["", "STATUSES"], ["buff", "BUFFS // A PURGE TAKES THEM"], ["debuff", "DEBUFFS"], ["ability", "ABILITIES // NOTHING STRIPS THEM"]]

## The list holds the game's shared words (Ryan, 30 November: "The glossary should be the place
## for holistic learning, its a help tool for humans, not a comprehensive list of every game
## mechanic. It also spoils hidden or undiscovered content"): a term whose vocabulary entry sets
## `glossary` false stays out, its tip still opened by its chip and its name, and a keyword that
## names the status it lays is merged into that status's entry, one name for both (his "merge the
## 'one thing listed twice'"; "rename them all. Then the entries can be fully merged"): the
## keyword's lines on top, then the status's own. Each entry is [name, its lines, id, the keywords
## merged into it].
static func glossary(db: ContentDB) -> Array:
	var out: Array = []
	var listed_with: Dictionary = {}   # a status's id -> the keywords that lay it
	for id in db.vocabulary.keys():
		var g = db.vocabulary[id].get("glossary", null)
		if g is String and str(db.vocabulary[id].get("status", "")) == "implemented":
			var held: Array = listed_with.get(g, [])
			held.append(str(id))
			listed_with[g] = held
	for kind in GLOSSARY:
		var entries: Array = []
		for id in db.vocabulary.keys():
			var e: Dictionary = db.vocabulary[id]
			if str(e.get("category", "")) == str(kind[0]) and str(e.get("status", "")) == "implemented":
				if e.has("glossary"):
					continue   # out of the list, or listed with the status it lays
				var folded: Array = listed_with.get(str(id), [])
				folded.sort_custom(func(a: String, b: String) -> bool: return db.term_name(a).naturalnocasecmp_to(db.term_name(b)) < 0)
				var said: Array[String] = []
				for kw in folded:
					said.append(str(db.vocabulary[kw].get("codex", "")))   # the keyword's lines: what a use carrying it does
				said.append(str(e.get("codex", "")))
				entries.append([str(e.get("name", id)), Templates.with_self("\n".join(said), {"self": Templates.say("self.none")}), str(id), folded])   # the glossary reads {self} as "this Frame": no unit is open
		entries.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]).naturalnocasecmp_to(str(b[0])) < 0)
		if entries.is_empty():
			continue
		if str(kind[0]) != "status":
			out.append({"title": kind[1], "entries": entries})
			continue
		for g in STATUS_GROUPS:
			var held: Array = []
			for en in entries:
				var what := Effects.status_kind(Terms.engine_status(str(en[2])))
				if what == str(g[0]) or (str(g[0]).is_empty() and not ["buff", "debuff", "ability"].has(what)):
					held.append(en)
			if not held.is_empty():
				out.append({"title": g[1], "entries": held})
	return out


## The keywords page's scroller (keyword_rows inside the panel's margins, clear of the bar).
func _keywords_list() -> ScrollContainer:
	var sc := _scroller()
	keyword_rows(sc.get_child(0), WIDTH - 48.0 - 20.0)
	return sc


## The keywords list under `col`, its lines `width` wide (this menu's KEYWORDS and the main menu's
## CODEX): a heading a kind, then each term's icon and name in its colour over its codex line
## (Terms; Ryan, 30 October), the terms a line names highlighted and opening their own entries where
## they stand (KeywordTip), as everywhere.
static func keyword_rows(col: VBoxContainer, width: float) -> void:
	for kind in glossary(ContentDB.load_default()):
		var head := Hud.label(str(kind["title"]), 15, Palette.HUD, Hud.mono())
		col.add_child(head)
		for e in kind["entries"]:
			var term := EntryReadout.new()   # a name over its line, close together
			var said: Array = [EntryReadout.term_line(str(e[2]))]
			for line in KeywordTip.filled(str(e[2]), str(e[1]), {}).split("\n"):
				said.append(EntryReadout.prose_line(line, 17, Hud.soft_ink()))
			term.set_lines(said, width)
			col.add_child(term)



## A page's scroller in the HUD's colours, holding one column.
func _scroller() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var bar := sc.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(Palette.HUD, 0.12)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(Palette.HUD, 0.7)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab)
	bar.add_theme_stylebox_override("grabber_pressed", grab)
	bar.custom_minimum_size = Vector2(8, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	return sc


## The colours page's scroller: a heading a group, then a row a colour: its name, its swatch
## (a tap opens the picker), its hex, RESET once it is set, and what it paints.
func _colours_list() -> ScrollContainer:
	var sc := _scroller()
	var col: VBoxContainer = sc.get_child(0)
	var width := WIDTH - 48.0 - 20.0
	var heading := ""
	for s in ColourTuner.SLOTS:
		var key: String = s[0]
		if s[1] != heading:
			heading = s[1]
			col.add_child(Hud.label(heading, 15, Palette.HUD, Hud.mono()))
			if heading == "CHIP ROLES":
				_chip_role_rows(col, width)
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var name_l := Hud.label(key.replace("_", " ").to_upper(), 18, Palette.INK, Hud.display_bold())
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		line.add_child(name_l)
		var swatch := ColorPickerButton.new()
		swatch.color = ColourTuner.value(key)
		swatch.edit_alpha = false
		swatch.custom_minimum_size = Vector2(96, 40)
		var picker := swatch.get_picker()
		picker.picker_shape = ColorPicker.SHAPE_HSV_WHEEL
		picker.sampler_visible = false
		if "edit_intensity" in picker:
			picker.set("edit_intensity", false)   # no HDR here
		_picker_popup(swatch.get_popup())
		swatch.popup_closed.connect(func() -> void: _pick(key, swatch.color))
		line.add_child(swatch)
		var hex := Hud.label("#" + ColourTuner.value(key).to_html(false).to_upper(), 16,
				Palette.HUD if ColourTuner.is_set(key) else Hud.soft_ink(), Hud.mono())
		hex.custom_minimum_size = Vector2(118, 0)
		hex.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(hex)
		var reset := HudButton.new("RESET", func() -> void: _recolour(func() -> void: ColourTuner.reset(key)))
		reset.font_size = 12
		reset.custom_minimum_size = Vector2(76, 40)
		reset.modulate.a = 1.0 if ColourTuner.is_set(key) else 0.0
		reset.mouse_filter = Control.MOUSE_FILTER_STOP if ColourTuner.is_set(key) else Control.MOUSE_FILTER_IGNORE
		line.add_child(reset)
		row.add_child(line)
		var note := _note(str(s[4]))
		note.custom_minimum_size = Vector2(width, 0)
		row.add_child(note)
		col.add_child(row)
	return sc


## The chip roles' trials and sets, over their colours (Ryan, 2 December: a standard colour for
## Buff, Debuff, Ability, Intent and Danger in place of the wedges; "Let's mock up a few options. I
## will be the judge of colour"; the colours the game's since 4 December): the 2D's smoothing
## (Settings.SMOOTH_2D; 5 December, "I think I'd need to see it") and the presets that lay
## the buff's, the debuff's and the Ability's colours at once (ColourTuner.ROLE_PRESETS), each
## rebuilding the screen behind the mask as a pick does.
func _chip_role_rows(col: VBoxContainer, width: float) -> void:
	var smooth := _chip_line("SMOOTH")
	for id in Settings.SMOOTH_2D:
		var b := _chip_button(str(Settings.SMOOTH_2D_LABELS[id]), Hud.smooth_2d() == str(id))
		b.pressed.connect(func() -> void:
			if Hud.smooth_2d() != str(id):
				_recolour(func() -> void: Settings.set_display("smooth_2d", str(id))))
		smooth.add_child(b)
	col.add_child(smooth)
	var presets := _chip_line("PRESET")
	for id in ColourTuner.ROLE_PRESETS.keys():
		var picks: Dictionary = ColourTuner.ROLE_PRESETS[id]
		var b := _chip_button(str(id).to_upper(), ColourTuner.laid(picks))
		b.pressed.connect(func() -> void: _recolour(func() -> void: ColourTuner.lay(picks)))
		presets.add_child(b)
	col.add_child(presets)
	var note := _note("SMOOTH: the screens' lines and edges hard, or smoothed by MSAA 4X. A preset lays the buff's, the debuff's and the Ability's colours below: E the game's, D as picked on 4 December.")
	note.custom_minimum_size = Vector2(width, 0)
	col.add_child(note)


## A row of the chip looks' buttons under its caption.
func _chip_line(caption: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.add_child(_caption(caption))
	return line


## One of the chip looks' buttons, filled while it is the one drawn.
func _chip_button(label: String, on: bool) -> HudButton:
	var b := HudButton.new(label)
	b.font_size = 14
	b.filled = on
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # a drag that starts on it scrolls the page
	return b


## The picker's window: opaque on the HUD's panel, and half again as big, for a thumb.
func _picker_popup(pop: PopupPanel) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.PANEL_RAISED
	box.border_color = Palette.HUD
	box.set_border_width_all(2)
	box.set_content_margin_all(12)
	pop.add_theme_stylebox_override("panel", box)
	pop.content_scale_factor = 1.5


## PEEK, COPY and RESET ALL in a row over BACK.
func _colour_tools() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var peek := HudButton.new("PEEK", func() -> void: _peek(true))
	# Each button is made before its press is connected, so the press sees the button: a lambda
	# keeps the value a local had when it was made.
	var copy := HudButton.new("COPY")
	copy.pressed.connect(func() -> void:
		var text := ColourTuner.export_text()
		DisplayServer.clipboard_set(text)
		print("COLOURS\n", text)
		copy.text = "COPIED"
		copy.queue_redraw()
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if is_instance_valid(copy):
				copy.text = "COPY"
				copy.queue_redraw()))
	var reset_all := HudButton.new("RESET ALL")
	reset_all.pressed.connect(func() -> void:
		if not _reset_armed:
			_reset_armed = true
			reset_all.text = "SURE? AGAIN"
			reset_all.queue_redraw()
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				_reset_armed = false
				if is_instance_valid(reset_all):
					reset_all.text = "RESET ALL"
					reset_all.queue_redraw())
			return
		_reset_armed = false
		_recolour(func() -> void: ColourTuner.reset_all()))
	for b in [peek, copy, reset_all]:
		b.font_size = 14
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_rows.add_child(row)


## A colour picked: set it if it changed, and rebuild behind the mask.
func _pick(key: String, c: Color) -> void:
	if Color(c, 1.0).to_html(false) == ColourTuner.value(key).to_html(false):
		return
	_recolour(func() -> void: ColourTuner.set_colour(key, c))


## A change to the colours, then the host rebuilt behind the mask as a display colour change
## is, and the page drawn again where it was scrolled.
func _recolour(change: Callable) -> void:
	if _busy:
		return
	_busy = true
	var at := _list.scroll_vertical if _list != null else 0
	_mask.visible = true
	_mask.move_to_front()
	if is_inside_tree():
		await get_tree().process_frame
		await get_tree().process_frame
	change.call()
	hud_changed.emit()
	if not is_instance_valid(self):
		return
	_show_page(_page)
	if is_inside_tree():
		await get_tree().process_frame
	if _list != null:
		_list.scroll_vertical = at
	_mask.visible = false
	_busy = false


## PEEK: the menu out of the way until a tap on the scrim, which goes clear meanwhile.
func _peek(on: bool) -> void:
	_peeking = on
	_panel.visible = not on
	_scrim.color = Color(0, 0, 0, 0.0 if on else 0.7)
	_peek_tag.visible = on
	if on:
		_peek_tag.move_to_front()
