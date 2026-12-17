class_name CampaignScreen
extends Control

## The campaign between its battles (sim/campaign.gd, the bible's section 3), in the places CARE
## works in (Ryan, 12 December: "immersion means matching the style of the battles and skirmish,
## with the same fidelity and flair"). The run is read and changed through four places:
##   the staging ground  the menu between battles, MISSION SELECT and HANGAR over the ground where
##                       the run's own Frames stand between operations (StagingGround): another
##                       setting, hour, bustle and view at each step of the Convergence
##   the briefing room   mission select: the country on the table (MissionMap, HoloTable), the
##                       Convergence over it (ConvergenceBand), and the sheet of the front chosen:
##                       its rift, its boss, its gate, what its maker puts up for a win, DEPLOY
##   the bay             the hangar, a mechlab: one Frame on the pad at a time (MechBay), its
##                       loadout, modules, upgrade and place in the squad, the stores and what the
##                       blueprints build, the commander's powers; the draft is taken there too
##   a battle            the battle screen's, over this one
## and between them a battle's report and the run's end, each a page over the yard, and the
## choices a win owes (the boss's token, then the maker's offer), taken in the bay with a Frame put
## up standing on the pad. Nothing chosen in the bay hides the pad: a hardpoint's pieces, a slot's
## modules and an upgrade's picks are listed in its panel, and the Frame is rebuilt as each is
## fitted. The run saves after every change and resumes where it stood, a battle under way
## included. Its words are screen furniture, drafts until the flow settles, and no word of them
## says "turn": the player's clock is the Convergence.

signal back_requested   # LEAVE, or BACK at the run's end: the host goes back; the run stays saved
signal quit_requested   # QUIT from a battle's menu: the same

const BATTLE_SCENE := preload("res://game/battle/battle_screen.tscn")
const ROW := FaceListView.ROW
const SIDE_BTN := RunCards.SIDE_BTN
const REPAIR_STEP := 10     # the gate points the smaller repair buys
const BAY_SHARE := 0.4      # the share of the glass's height the bay's panel scrolls in
const HUG_SHARE := 0.5      # and the most of it a page's lines take before they scroll
const SCRIM_UNDER := 44.0   # the head's shade fades out this far under the head

var run: Campaign = null          # null while the draft waits: the run is made by its picks
var seed_value: int = 1           # the seed a drafted run is made on
var autosave_enabled := false     # the harness turns it on; tests and standalone runs never write
var save_path: String = SaveGame.RUN_PATH
var scenery := true               # the places in 3D; a test of the handlers alone builds none

var _db: ContentDB
var _glass := Vector2(720.0, 1280.0)
var _scene: Control               # the place shown, under everything
var _scrim: TextureRect           # the place darkened behind the head, so its words read over a lit wall
var _yard: StagingGround = null
var _yard_tex: TextureRect = null
var _yard_of := ""                # the roster the yard was built for
var _yard_scene := ""             # and the scene it is: its setting, hour and bustle
var _map: MissionMap = null
var _bay: MechBay = null
var _bay_tex: TextureRect = null
var _bay_drag: Control = null
var _bay_of := ""                 # the Frame on the pad, as it was built
var _placed := ""                 # the place shown: "yard", "table", "bay"
var _head: VBoxContainer
var _title: Label
var _sub: Label
var _corner: HudButton            # LEAVE on the menu, BACK from a place
var _band: ConvergenceBand
var _panel: HudPanel
var _fixed: VBoxContainer         # a sheet's own rows, and what stands over a list
var _scroll: ScrollContainer
var _list: VBoxContainer
var _primary: HudButton
var _codex: CodexBox
var _info: Control = null          # the Convergence's sheet, over the glass while it is read
var _battle: BattleScreen = null
var _view := "hub"         # between battles: the menu ("hub"), mission select ("map") or the hangar
var _front := ""           # the city chosen on the map, "" for none
var _standing := false     # STAND DOWN is asked: the sheet asks it and the table shows what it would cost
var _squad: Array = []     # the Frames deploying, roster uids in the order they deploy
var _benched: Array = []   # the ready Frames the player took off the squad, so no refresh puts them back
var _picked: Array = []    # the draft's picks, in order
var _shown := 0            # the Frame on the pad: its place in the tender, or in the roster
var _tab := "frame"        # the hangar's tab: "frame", "stores" or "command"
var _pick: Dictionary = {} # what the bay's panel is choosing for, {} for nothing: {"kind": "hardpoint", "uid", "slot"}, {"kind": "module", "uid", "slot"}, {"kind": "upgrade", "uid"} or {"kind": "power", "slot"}
var _hug := false          # the panel's list is a page's, as tall as its lines
var _choice := -1          # the choice selected of a reward, -1 for none
var _report: Dictionary = {}   # the battle just ended (Campaign.finish_battle's), or {"passed": true}, while its report shows
var _events: Array = []        # what the Convergence's fall did, a line each: [words, colour]


## Build out of the tree (the tests): over a run, or with none over the draft of `seed_arg`. In
## the tree `_ready` builds again at the glass's real height and safe bands.
func setup(r: Campaign, seed_arg: int = 1) -> void:
	run = r
	seed_value = seed_arg
	_build()


func _ready() -> void:
	Settings.apply()
	add_child(FramePace.new("menu"))   # this screen's 3D at the pace the player set
	Hud.oversample(get_window())
	if run == null and seed_value == 1 and OS.get_environment("RIFTGATE_SEED").is_valid_int():
		seed_value = int(OS.get_environment("RIFTGATE_SEED"))
	_build()
	if run != null and run.state == Campaign.BATTLE and run.battle != null:
		_enter_battle(run.battle)   # a battle resumed from the save
	else:
		Sound.music("map", true)


# ---------------------------------------------------------------- the frame

func _build() -> void:
	for c in get_children():
		if c != _menu and not c is FramePace:   # the menu outlives a rebuild it asked for, the screen's pace every one
			c.queue_free()
	_yard = null
	_map = null
	_bay = null
	_yard_of = ""
	_yard_scene = ""
	_bay_of = ""
	_placed = ""
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_db = run.db if run != null else ContentDB.load_default()
	_glass = get_viewport_rect().size if is_inside_tree() else Vector2(720.0, 1280.0)
	var bg := ColorRect.new()
	bg.color = Palette.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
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
	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE   # a touch between the head and the panel is the place's
	frame.add_theme_constant_override("margin_left", 20)
	frame.add_theme_constant_override("margin_right", 20)
	frame.add_theme_constant_override("margin_top", 14 + int(ins.x))
	frame.add_theme_constant_override("margin_bottom", 14 + int(ins.y))
	add_child(frame)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)
	_head = VBoxContainer.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 8)
	col.add_child(_head)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	_head.add_child(row)
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	row.add_child(titles)
	_title = Hud.label("", 30, Palette.INK, Hud.display_bold())
	_title.clip_text = true
	titles.add_child(_title)
	_sub = Hud.label("", 15, Palette.HUD, Hud.mono())
	_sub.clip_text = true
	titles.add_child(_sub)
	var menu := HudButton.new("MENU", _open_menu)
	menu.ghost = true
	menu.font_size = 18
	menu.custom_minimum_size = Vector2(96, 52)
	menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(menu)
	_corner = HudButton.new("LEAVE", _on_corner)
	_corner.ghost = true
	_corner.font_size = 18
	_corner.custom_minimum_size = Vector2(120, 52)
	_corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_corner)
	_band = ConvergenceBand.new()
	_band.pressed.connect(_explain_convergence)
	_head.add_child(_band)
	var gap := Control.new()   # the place's own: a touch here is the table's, or the bay's drag
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	_panel = HudPanel.new(14.0)
	_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_panel.resized.connect(_cover.call_deferred)
	col.add_child(_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_panel.add_child(body)
	_fixed = VBoxContainer.new()
	_fixed.add_theme_constant_override("separation", 8)
	body.add_child(_fixed)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 16   # a finger's tap on a card is not a scroll
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	_list.minimum_size_changed.connect(_fit_scroll)
	_scroll.add_child(_list)
	_primary = HudButton.new("", _on_primary)
	_primary.filled = true
	_primary.font_size = 24
	_primary.custom_minimum_size = Vector2(0, 64)
	body.add_child(_primary)
	_codex = CodexBox.new()
	add_child(_codex)
	_refresh()


## Which view stands: the draft before a run is made, a report while one waits to be read, the
## run's end, a won battle's choice while one waits, and between battles the menu, mission select
## or the hangar. A battle under way is the battle screen's, over this one.
func _phase() -> String:
	if run == null:
		return "draft"
	if not _report.is_empty():
		return "report"
	if run.state == Campaign.OVER:
		return "over"
	if not run.rewards.is_empty():
		return "reward"
	return _view


## Every view from the run as it stands.
func _refresh() -> void:
	_close_info()
	for host in [_fixed, _list]:
		for c in (host as Node).get_children():
			host.remove_child(c)
			c.queue_free()
	_primary.badge = ""
	_primary.visible = true
	_primary.set_enabled(true)
	var phase := _phase()
	var bay := phase == "draft" or phase == "hangar" or phase == "reward"   # the bay's panel: a list under the pad
	_hug = phase == "report" or phase == "over"                             # a page over the yard
	_band.visible = run != null and (phase == "hub" or phase == "map" or phase == "report")
	if run != null:
		_band.show_run(run)
	_scroll.visible = bay or _hug
	_scroll.custom_minimum_size = Vector2(0.0, roundf(_glass.y * BAY_SHARE) if bay else 0.0)
	_corner.text = "LEAVE" if phase == "hub" or phase == "draft" else "BACK"
	_corner.visible = phase == "hub" or phase == "draft" or phase == "map" or phase == "hangar"
	_corner.queue_redraw()
	_show_place("bay" if bay else ("table" if phase == "map" else "yard"))
	match phase:
		"draft":
			_draft()
		"report":
			_show_report()
		"reward":
			_reward()
		"over":
			_over()
		"hangar":
			_hangar()
		"map":
			_mission_select()
		_:
			_hub()
	Hud.pass_touches(_list)   # a drag scrolls from anywhere on it, the cards and their buttons too
	_scroll.scroll_vertical = 0
	_fit_scroll.call_deferred()
	_cover.call_deferred()


## A page's list as tall as its lines, up to a share of the glass, so the yard stands over it.
func _fit_scroll() -> void:
	if _hug:
		_scroll.custom_minimum_size = Vector2(0.0, minf(_list.get_combined_minimum_size().y, roundf(_glass.y * HUG_SHARE)))


## A view drawn again where the finger left it.
func _refresh_in_place() -> void:
	var keep := _scroll.scroll_vertical
	_refresh()
	_scroll.set_deferred("scroll_vertical", keep)


func _show_view(view: String) -> void:
	_view = view
	_pick = {}
	_standing = false
	_refresh()


## The head's corner button: LEAVE from the menu and the draft, BACK to the menu from a place.
var _menu: PauseMenu = null

## The menu, from the head's MENU: the keywords, the settings, and QUIT as LEAVE is.
func _open_menu() -> void:
	if _menu == null:
		_menu = PauseMenu.new()
		_menu.display_changed.connect(func(_key: String, _value: Variant) -> void: _refresh())   # the yard's scale builds the place again
		_menu.hud_changed.connect(func() -> void:
			_build()
			_refresh())
		_menu.quit_requested.connect(func() -> void: back_requested.emit())
		add_child(_menu)
	_menu.move_to_front()
	_menu.open()


func _on_corner() -> void:
	if _phase() == "map" or _phase() == "hangar":
		_show_view("hub")
	else:
		back_requested.emit()


func _on_primary() -> void:
	match _phase():
		"draft":
			if _picked.size() == Campaign.START_MACHINES:
				run = Campaign.new(seed_value, _picked)
				run.powers = Commander.defaults(_db)   # content's first, a slot each; the hangar's COMMAND changes them
				_picked = []
				_shown = 0
				_view = "hub"
				_save()
				_refresh()
		"report":
			_report = {}
			_events = []
			_view = "hub"
			_refresh()
		"reward":
			if _choice >= 0 and run.take(_choice):
				_choice = -1
				_save()
				_refresh()
		"over":
			if autosave_enabled:
				SaveGame.clear(save_path)
			back_requested.emit()
		"map":
			_deploy()


func _save() -> void:
	if not autosave_enabled or run == null:
		return
	if run.state == Campaign.OVER:
		SaveGame.clear(save_path)
	else:
		SaveGame.save_campaign(run, save_path)


# ---------------------------------------------------------------- the places

## Stand `place` on the glass ("yard", "table" or "bay"), built the first time it is wanted, and
## stop the others rendering.
func _show_place(place: String) -> void:
	if not scenery:
		return
	if place == "yard" and run == null:
		place = "bay"
	_placed = place
	match place:
		"yard":
			_stand_yard()
		"table":
			if _map == null:
				_map = MissionMap.new()
				_scene.add_child(_map)
				_map.setup(_db, _glass, Hud.density(self))
				_map.city_tapped.connect(_choose_front)
		"bay":
			if _bay == null:
				_bay = MechBay.new()
				_scene.add_child(_bay)
				_bay.setup(_db, _glass, Hud.density(self))
				_bay_tex = _picture(_bay)
				_bay_drag = Control.new()
				_bay_drag.gui_input.connect(_on_bay_drag)
				_scene.add_child(_bay_drag)
	_run_place(_yard, _yard_tex, place == "yard")
	_run_place(_bay, _bay_tex, place == "bay")
	if _bay_drag != null:
		_bay_drag.visible = place == "bay"
	if _map != null:
		_map.visible = place == "table"
		_map.set_process(place == "table")
		_run_place(_map.table, null, place == "table")


## The staging ground as the run stands: its scene is the step's own (StagingGround.scene_of),
## so it is built again when the Convergence has moved on, and the roster's Frames are stood in it
## again when one has joined, been refitted, or gone into or come out of the shop.
func _stand_yard() -> void:
	var frames: Array = []
	var key := ""
	for m in run.roster:
		if frames.size() >= StagingGround.MAX_FRAMES:
			break
		var u := _unit(m)
		frames.append({"chassis": m.chassis, "plan": MechView3D.plan_for(u, _db), "paint": u.paint, "uid": m.uid, "shop": m.shop > 0})
		key += "%s:%s|" % [_fit_key(m), m.shop > 0]
	var scene := StagingGround.scene_of(run.seed_value, run.turn)
	var scene_key := "%s,%s,%s,%s,%s" % [scene["setting"], scene["hour"], scene["bustle"], scene["view"], Settings.yard_scale()]   # the picture's scale with it: a new pick builds the place again
	if _yard != null and scene_key != _yard_scene:
		_yard_tex.queue_free()
		_yard.queue_free()
		_yard = null
	if _yard == null:
		_yard = StagingGround.new()
		_scene.add_child(_yard)
		_yard.setup(_db, frames, _glass, Hud.density(self), run.seed_value, scene)
		_yard_tex = _picture(_yard)
		_yard_scene = scene_key
	elif key != _yard_of:
		_yard.show_frames(frames)
	_yard_of = key


## A roster's Frame as it is built: what tells one fit of it from another.
func _fit_key(m: Campaign.Machine) -> String:
	return "%d:%s:%s:%d:%s" % [m.uid, m.chassis, ",".join(m.loadout), m.tier, ",".join(m.branches)]


## The head's shade: the ground colour, near solid from the top and fading out at its foot.
func _fade() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	g.colors = PackedColorArray([Color(Palette.BG, 0.97), Color(Palette.BG, 0.9), Color(Palette.BG, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 4
	tex.height = 96
	return tex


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


## Tell the place shown what of the glass the head and the panel cover, so it frames itself in the
## rest; the bay's drag takes what is left, and the head's shade reaches just under the head.
func _cover() -> void:
	if not is_inside_tree():
		return
	var top := _head.get_global_rect().end.y
	var foot := _glass.y - _panel.get_global_rect().position.y
	_scrim.size = Vector2(_glass.x, top + SCRIM_UNDER)
	if not scenery:
		return
	match _placed:
		"table":
			if _map != null:
				_map.table.cover(top, foot)
		"bay":
			if _bay != null:
				_bay.cover(top, foot)
				_bay_drag.position = Vector2(0.0, top)
				_bay_drag.size = Vector2(_glass.x, maxf(0.0, _glass.y - foot - top))


func _on_bay_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_bay.turn((event as InputEventMouseMotion).relative.x * 0.012)


## A roster's Frame as the battle would field it.
func _unit(m: Campaign.Machine) -> Unit:
	return _db.make_mech(m.chassis, m.uid, Vector2i.ZERO, m.loadout.duplicate(), m.modules.duplicate(), m.branches.duplicate(), m.tier)


## Stand a Frame on the bay's pad, unless it stands there already as it is.
func _to_pad(u: Unit, key: String) -> void:
	if not scenery or _bay == null or key == _bay_of:
		return
	_bay_of = key
	_bay.show_frame(u.chassis_id, MechView3D.plan_for(u, _db), u.paint, u.id)


## A roster's Frame on the pad.
func _roster_to_pad(m: Campaign.Machine) -> void:
	_to_pad(_unit(m), _fit_key(m))


# ---------------------------------------------------------------- the draft

## The tender, taken in the bay: each city's maker's Frame on the pad in its turn, three taken.
func _draft() -> void:
	var tender := Campaign.tender(_db, seed_value)
	_shown = clampi(_shown, 0, maxi(0, tender.size() - 1))
	_title.text = "THE TENDER"
	_sub.text = "TAKE %d  ·  %d/%d" % [Campaign.START_MACHINES, _picked.size(), Campaign.START_MACHINES]
	var names: Array = []
	var marks: Array = []
	for id in tender:
		names.append(_chassis_name(str(id)))
		marks.append("TAKEN" if _picked.has(id) else "")
	_fixed.add_child(_chips(names, marks, _shown, _show_frame))
	if not tender.is_empty():
		var id := str(tender[_shown])
		var u := _db.make_mech(id)
		_to_pad(u, "tender:" + id)
		var picked := _picked.has(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)
		var title := Hud.label(u.display_name.to_upper(), 26, Palette.INK, Hud.display_bold())
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		row.add_child(title)
		var pick := HudButton.new("TAKEN" if picked else "TAKE", _toggle_pick.bind(id))
		pick.filled = picked
		pick.font_size = 18
		pick.custom_minimum_size = Vector2(150, 48)
		pick.set_enabled(picked or _picked.size() < Campaign.START_MACHINES)
		row.add_child(pick)
		row.add_child(RunCards.codex_button(_db, _codex, u))
		_list.add_child(Hud.label(RunCards.plate(_db, id), 14, Palette.MUTED, Hud.mono()))
		if not u.passive.is_empty():
			_list.add_child(RunCards.passive_block(u))
		_list.add_child(RunCards.face_list(u.die.faces, RunCards.labels(_db, u.die.faces)))
	_primary.text = "BEGIN"
	_primary.badge = "%d/%d" % [_picked.size(), Campaign.START_MACHINES]
	_primary.set_enabled(_picked.size() == Campaign.START_MACHINES)


func _toggle_pick(id: String) -> void:
	if _picked.has(id):
		_picked.erase(id)
	elif _picked.size() < Campaign.START_MACHINES:
		_picked.append(id)
	_refresh_in_place()


## The Frame on the pad: the tender's in the draft, the roster's in the hangar.
func _show_frame(index: int) -> void:
	_shown = index
	_pick = {}
	_refresh()


## A row of chips, one a Frame, the one on the pad filled; `marks` a word under each ("" for none).
func _chips(names: Array, marks: Array, shown: int, on_pick: Callable) -> Control:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size = Vector2(0, 58)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	scroll.add_child(row)
	for i in range(names.size()):
		var b := HudButton.new(str(names[i]), on_pick.bind(i))
		b.filled = i == shown
		b.font_size = 17
		b.badge = str(marks[i])
		var mark := 0.0 if b.badge.is_empty() else Hud.mono().get_string_size(b.badge, HORIZONTAL_ALIGNMENT_LEFT, -1, b.badge_size).x + 14.0
		b.custom_minimum_size = Vector2(maxf(132.0, Hud.display_bold().get_string_size(str(names[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 48.0 + mark * 2.0), 54)
		row.add_child(b)
	Hud.pass_touches(row)
	return scroll


# ---------------------------------------------------------------- the menu

## Between battles, over the staging ground: where to go, and how the run stands.
func _hub() -> void:
	_title.text = "CARE"
	_sub.text = _purse()
	_tidy_squad()
	var fronts := run.fronts()
	var word := "THE COUNCIL DEMANDS THE CAPITAL FOUGHT" if run.finale_due() else ("THE FIRST BATTLE: A CITY TO DEFEND" if run.first_battle_pending() else
		("NO RIFT STANDS OPEN" if fronts.is_empty() else "%d FRONT%s OPEN" % [fronts.size(), "" if fronts.size() == 1 else "S"]))
	_fixed.add_child(Hud.label(word, 18, Palette.ENEMY if run.finale_due() else Palette.INK, Hud.display_bold()))
	var wrecks := run.roster.size() - run.ready_machines().size()
	if wrecks > 0:
		_fixed.add_child(Hud.label("%d FRAME%s IN THE SHOP" % [wrecks, "" if wrecks == 1 else "S"], 14, Palette.LOSS, Hud.mono()))
	var go := HudButton.new("MISSION SELECT", _show_view.bind("map"))
	go.filled = true
	go.font_size = 26
	go.badge = "%d FRONT%s" % [fronts.size(), "" if fronts.size() == 1 else "S"]
	go.custom_minimum_size = Vector2(0, 72)
	_fixed.add_child(go)
	var hangar := HudButton.new("HANGAR", _show_view.bind("hangar"))
	hangar.font_size = 26
	hangar.badge = "SQUAD %d/%d" % [_squad.size(), Campaign.SQUAD]
	hangar.custom_minimum_size = Vector2(0, 72)
	_fixed.add_child(hangar)
	_primary.visible = false


func _purse() -> String:
	return "SALVAGE %d  ·  FAVOUR %d" % [run.salvage, run.favour]


## What the Convergence is, from the band: the count, how it falls, and what its tiers bring.
func _explain_convergence() -> void:
	if run == null or _info != null:
		return
	var rows: Array = []
	var band := ConvergenceBand.new()
	band.show_run(run)
	band.disabled = true
	rows.append(band)
	var struck := run.fallen_count()
	rows.append(_wrapped("The Convergence counts down to the finale. It falls by 1 with every battle fought and with every stand-down.", 18, Palette.INK))
	rows.append(_wrapped("At 0 the finale is fought at the capital, against the party.", 18, Palette.INK))
	rows.append(_wrapped("A city that falls takes 1 more off it, for good.%s" % (" %d taken so far." % struck if struck > 0 else ""), 18, Palette.LOSS if struck > 0 else Palette.INK))
	rows.append(RunCards.section("ITS TIERS"))
	rows.append(_wrapped("A rift opens at the tier the Convergence stands in, and keeps it.", 18, Palette.INK))
	rows.append(_wrapped("%d rifts stand open at a time in tier %s. Each tier up, 1 more." % [Campaign.RIFTS_BASE + run.tier(), Hud.roman(run.tier() + 1)], 18, Palette.INK))
	rows.append(_wrapped("From tier %s a rift brings a guest domain." % Hud.roman(Campaign.GUEST_TIER + 1), 18, Palette.INK))
	rows.append(_wrapped("A Frame can be bought up to the tier it stands in: tier %s now." % Hud.roman(run.open_tier()), 18, Palette.INK))
	rows.append(_wrapped("Inside a tier, every rift fights harder as it falls.", 18, Palette.INK))
	_info = _sheet("THE CONVERGENCE  ·  %d" % run.convergence_left(), rows)


## A sheet over the whole glass, shaded: a title, `rows` under it, and CLOSE.
func _sheet(title: String, rows: Array) -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var ins := Hud.safe_insets(self)
	var panel := HudPanel.new(18.0)
	panel.position = Vector2(20, 70 + ins.x)
	panel.size = Vector2(_glass.x - 40.0, _glass.y - 140.0 - ins.x - ins.y)
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	col.add_child(Hud.label(title, 24, Palette.INK, Hud.display_bold()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 16
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for r in rows:
		list.add_child(r)
	Hud.pass_touches(list)
	var close := HudButton.new("CLOSE", _close_info)
	close.ghost = true
	close.custom_minimum_size = Vector2(0, 56)
	col.add_child(close)
	return shade


# ---------------------------------------------------------------- mission select

## The table, and under it the sheet of the city chosen: a front's rift and what a win there
## brings, the capital's gate and the party, or the word to choose one.
func _mission_select() -> void:
	_title.text = "MISSION SELECT"
	_sub.text = _purse()
	var fronts := run.fronts()
	if fronts.size() == 1 and _front.is_empty():
		_front = str(fronts[0])   # one front is no choice: the finale's, or the last rift open
	elif not run.cities.has(_front):
		_front = ""
	_tidy_squad()
	_standing = _standing and _may_pass()
	if _map != null:
		_map.show_run(run, "" if _standing else _front, _standing)
	_primary.visible = false
	if _standing:
		_stand_down_sheet()
		return
	if _front.is_empty():
		_fixed.add_child(Hud.label("CHOOSE A FRONT" if not fronts.is_empty() else "NO RIFT STANDS OPEN", 20, Palette.INK, Hud.display_bold()))
		_fixed.add_child(RunCards.hint("Tap a city on the table."))
		_fixed.add_child(_stand_down_button())
		return
	var c: Campaign.City = run.cities[_front]
	if fronts.has(_front):
		_front_sheet(run.front(_front))
		_foot()
	elif c.capital:
		_capital_sheet(c)
	else:
		_fixed.add_child(Hud.label(MissionMap.city_name(_db, c), 24, Palette.INK if not c.fallen else Palette.MUTED, Hud.display_bold()))
		_fixed.add_child(RunCards.hint("Fallen. Its horde marches on the capital." if c.fallen else ("Besieged, and the Council's demand comes first." if not c.rift.is_empty() else "No rift stands open here.")))
		_fixed.add_child(_stand_down_button())


func _stand_down_button() -> HudButton:
	var b := HudButton.new("STAND DOWN", _ask_pass)
	b.ghost = true
	b.font_size = 18
	b.custom_minimum_size = Vector2(0, 52)
	b.set_enabled(_may_pass())
	return b


## The primary button under a front's sheet: the battle there, or what stands in its way.
func _foot() -> void:
	_primary.visible = true
	if run.ready_machines().is_empty() and run.finale_due() and run.favour < Campaign.RUSH_PRICE:
		_primary.text = "THE CAPITAL STANDS UNDEFENDED"   # nobody to field and no Favour to rush a wreck: the finale is forfeit
		return
	_primary.text = "DEPLOY"
	_primary.badge = "SQUAD %d/%d" % [_squad.size(), Campaign.SQUAD]
	_primary.set_enabled(not _squad.is_empty())


func _may_pass() -> bool:
	return run.state == Campaign.PICK and not run.finale_due() and not run.first_battle_pending() and run.rewards.is_empty()


func _choose_front(id: String) -> void:
	if not run.cities.has(id):
		return
	_front = "" if _front == id and run.fronts().size() != 1 else id
	_standing = false
	_refresh()


## A front's sheet (the bible's mission map row): its city, the rift's domain and guest, its tier
## and ground, its boss and what its fall does to the domain's road to its final, how long its
## gate holds if it is left, and what a win there brings: the boss's token and what the city's
## maker puts up, one of them taken.
func _front_sheet(f: Dictionary) -> void:
	var id := str(f["city"])
	var c: Campaign.City = run.cities[id]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_fixed.add_child(head)
	var title := Hud.label(MissionMap.city_name(_db, c), 26, Palette.INK, Hud.display_bold())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	head.add_child(Hud.label("TIER %s" % Hud.roman(int(f["tier"]) + 1), 22, Palette.ENEMY, Hud.display_bold()))
	if bool(f["capital"]):
		_fixed.add_child(Hud.label("THE FINALE  ·  THE PARTY'S LINE", 19, Palette.ENEMY, Hud.display_bold()))
		_fixed.add_child(_wrapped(", ".join(_finale_names()), 17, Palette.INK))
		_fixed.add_child(Hud.label("%s  ·  GATE %d/%d" % [BattleMap.shape_name(str(f["ground"])), int(f["gate"]), int(f["gate_max"])], 14, Palette.HULL, Hud.mono()))
		return
	var domains := _domain_name(str(f["faction"]))
	if not str(f["guest"]).is_empty():
		domains += "  ·  GUEST %s" % _domain_name(str(f["guest"]))
	_fixed.add_child(Hud.label(domains, 19, Palette.ENEMY, Hud.display_bold()))
	var boss := str(f["boss"])
	if not boss.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_fixed.add_child(row)
		var who := Hud.label("%s  %s" % ["FINAL" if bool(f["final"]) else "BOSS", _foe_name(boss)], 18, Palette.INK)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		row.add_child(who)
		row.add_child(_codex_button(func() -> void: _codex.open(_db.codex_for_foe(_db.make_foe(boss)))))
	var road := _final_word(f)
	if not road.is_empty():
		_fixed.add_child(Hud.label(road, 14, Palette.ENEMY, Hud.mono()))
	var falls := int(f["falls_in"])
	_fixed.add_child(Hud.label("%s  ·  GATE %d/%d  ·  LEFT ALONE IT FALLS IN %d" % [BattleMap.shape_name(str(f["ground"])), int(f["gate"]), int(f["gate_max"]), falls], 14,
		Palette.LOSS if falls <= 1 else Palette.HULL, Hud.mono()))
	var offer: Array = f["offer"]
	var token := bool(f["token"])
	if token or not offer.is_empty():
		var one := "ONE OF" if offer.size() > 1 else ""
		_fixed.add_child(Hud.label("A WIN BRINGS %s" % ("THE BOSS'S TOKEN%s" % ("" if offer.is_empty() else ", AND %s" % one).rstrip(" ") if token else one), 15, Palette.HUD, Hud.mono()))
	for it in offer:
		_fixed.add_child(_offer_row(it))


## What a win at a front does to its lead domain's road to its final: the bosses of the domain
## beaten of those that set the final (Campaign.FINAL_AFTER), the win that sets it, and a final's
## win, which beats the domain. "" for a domain already beaten.
func _final_word(f: Dictionary) -> String:
	var lead := str(f["faction"])
	if run.finals_won.has(lead):
		return ""
	if bool(f["final"]):
		return "A WIN BEATS %s. ITS RIFTS CLOSE" % _domain_name(lead)
	var beaten := int(run.bosses_beaten.get(lead, 0))
	var word := "%s'S BOSSES BEATEN %d/%d" % [_domain_name(lead), beaten, Campaign.FINAL_AFTER]
	return word + "  ·  A WIN SETS ITS FINAL" if beaten + 1 >= Campaign.FINAL_AFTER else word


## One thing a maker puts up, a row: a Frame with its codex, a component as its die's entry, a
## module with its words.
func _offer_row(it: Dictionary) -> Control:
	var id := str(it.get("id", ""))
	match str(it.get("kind", "")):
		"chassis":
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var u := _db.make_mech(id)
			var l := Hud.label("FRAME  ·  %s  ·  %s" % [u.display_name.to_upper(), str(_db.chassis[id].get("size", "")).to_upper()], 17, Palette.INK)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
			row.add_child(l)
			row.add_child(_codex_button(func() -> void: _codex.open(_db.codex_for_unit(u))))
			return row
		"module":
			return _wrapped("MODULE  ·  %s: %s" % [_db.module_name(id).to_upper(), _db.module_description(id)], 16, Palette.INK)
		_:
			return RunCards.face_list([RunCards.face_of(_db, id)], [_db.component_name(id).to_upper()], false)


func _codex_button(on_pressed: Callable) -> HudButton:
	var b := HudButton.new("CODEX", on_pressed)
	b.ghost = true
	b.font_size = 16
	b.custom_minimum_size = Vector2(108, 42)
	return b


## The capital's sheet: its gate, the life of the run, and the one priced repair; what the fallen
## cities' hordes take from it; and the party, whose line the finale is fought against.
func _capital_sheet(c: Campaign.City) -> void:
	var head := HBoxContainer.new()
	_fixed.add_child(head)
	var title := Hud.label("THE CAPITAL", 26, Palette.INK, Hud.display_bold())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Hud.label("GATE %d/%d" % [c.gate, c.gate_max], 22, Palette.HULL, Hud.display_bold()))
	var hordes := run.fallen_count()
	if hordes > 0:
		_fixed.add_child(Hud.label("%d HORDE%s ON THE ROAD: -%d EACH TIME THE CONVERGENCE FALLS" % [hordes, "" if hordes == 1 else "S", hordes * Campaign.DRAIN], 14, Palette.LOSS, Hud.mono()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_fixed.add_child(row)
	var missing := c.gate_max - c.gate
	var some := mini(REPAIR_STEP, missing)
	var all := mini(missing, run.salvage / Campaign.REPAIR_COST)
	for points in [some, all]:
		var b := HudButton.new("REPAIR %d  ·  %d SALVAGE" % [points, points * Campaign.REPAIR_COST], _repair.bind(points))
		b.font_size = 17
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_enabled(points > 0 and run.salvage >= points * Campaign.REPAIR_COST)
		row.add_child(b)
	_fixed.add_child(Hud.label("THE PARTY", 15, Palette.HUD, Hud.mono()))
	for fid in _db.factions.keys():
		var hero := str(run.party.get(fid, ""))
		if hero.is_empty():
			continue
		var beaten := run.finals_won.has(fid)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		_fixed.add_child(line)
		var ink := Palette.MUTED if beaten else Palette.INK
		var dom := Hud.label(_domain_name(str(fid)), 17, Palette.MUTED if beaten else Palette.ENEMY, Hud.display_bold())
		dom.custom_minimum_size = Vector2(150, 0)
		line.add_child(dom)
		var who := Hud.label("%s  ·  %s" % [_foe_name(hero), "BACK" if str(_db.foes[hero].get("rank", "front")) == "back" else "FRONT"], 16, ink)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		line.add_child(who)
		var n := int(run.bosses_beaten.get(fid, 0))
		line.add_child(Hud.label("BEATEN" if beaten else ("FINAL SET" if n >= Campaign.FINAL_AFTER else "BOSSES %d/%d" % [n, Campaign.FINAL_AFTER]), 14, ink, Hud.mono()))
	_fixed.add_child(_stand_down_button())


func _repair(points: int) -> void:
	if run.repair_capital(points * Campaign.REPAIR_COST) > 0:
		_save()
	_refresh()


## The finale's line as its sheet names it, a column a domain: a standing domain's dealt hero
## promoted; a beaten domain's column goes to a standing domain's boss, drawn as the battle opens.
func _finale_names() -> Array:
	var out: Array = []
	for fid in _db.factions.keys():
		var promoted := _db.promoted_form(str(run.party.get(fid, "")))
		if not run.finals_won.has(fid) and not promoted.is_empty():
			out.append(_foe_name(promoted))
		else:
			out.append("A STANDING DOMAIN'S BOSS")
	return out


## STAND DOWN asks first: the sheet says what it costs, and the table shows it on every front.
func _ask_pass() -> void:
	if not _may_pass():
		return
	_standing = true
	_refresh()


func _cancel_pass() -> void:
	_standing = false
	_refresh()


func _stand_down_sheet() -> void:
	_fixed.add_child(Hud.label("STAND DOWN?", 24, Palette.INK, Hud.display_bold()))
	_fixed.add_child(_wrapped("No battle is fought. The Convergence falls by 1, and every Frame in the shop comes a battle nearer.", 17, Palette.INK))
	var left := run.gates_after("")
	for id in left.keys():
		var c: Campaign.City = run.cities[id]
		if int(left[id]) < c.gate:
			_fixed.add_child(Hud.label("%s: %s" % [MissionMap.city_name(_db, c), "FALLS" if int(left[id]) <= 0 else "GATE %d, %d LEFT" % [int(left[id]) - c.gate, int(left[id])]], 15, Palette.LOSS, Hud.mono()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_fixed.add_child(row)
	var cancel := HudButton.new("CANCEL", _cancel_pass)
	cancel.ghost = true
	cancel.font_size = 20
	cancel.custom_minimum_size = Vector2(0, 60)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	var go := HudButton.new("STAND DOWN", _pass_turn)
	go.filled = true
	go.font_size = 20
	go.custom_minimum_size = Vector2(0, 60)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)


func _pass_turn() -> void:
	var before := _snapshot()
	if not run.pass_turn():
		_standing = false
		_refresh()
		return
	_standing = false
	_report = {"passed": true}
	_events = _fall_events(before, "")
	_front = ""
	_save()
	_refresh()


# ---------------------------------------------------------------- the hangar

## The bay: the roster's Frames in a row over the panel, the one on the pad filled, and the panel's
## tabs: that FRAME's fit, the STORES and what the blueprints build, the commander's powers.
func _hangar() -> void:
	_title.text = "THE HANGAR"
	_sub.text = _purse()
	_tidy_squad()
	_shown = clampi(_shown, 0, maxi(0, run.roster.size() - 1))
	var names: Array = []
	var marks: Array = []
	for m in run.roster:
		names.append(_chassis_name(m.chassis))
		marks.append("SHOP" if m.shop > 0 else (Hud.roman(_squad.find(m.uid) + 1) if _squad.has(m.uid) else "BENCH"))
	_fixed.add_child(_chips(names, marks, _shown, _show_frame))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_fixed.add_child(tabs)
	for t in [["frame", "FRAME"], ["stores", "STORES"], ["command", "COMMAND"]]:
		var b := HudButton.new(str(t[1]), _show_tab.bind(str(t[0])))
		b.filled = _tab == str(t[0])
		b.font_size = 18
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	var m: Campaign.Machine = run.roster[_shown]
	_roster_to_pad(m)
	match _tab:
		"stores":
			_stores_tab()
		"command":
			_command_tab()
		_:
			_frame_tab(m)
	_primary.visible = false


func _show_tab(tab: String) -> void:
	_tab = tab
	_pick = {}
	_refresh()


## The Frames deploying, in order: a Frame gone to the shop leaves the squad, and every ready
## Frame the player has not benched joins it while it has room (one just arrived, or out of the
## shop, deploys unasked). With nobody left in it, the bench is forgotten.
func _tidy_squad() -> void:
	var ready: Array = []
	for m in run.ready_machines():
		ready.append(m.uid)
	_squad = _squad.filter(func(uid) -> bool: return ready.has(uid))
	_benched = _benched.filter(func(uid) -> bool: return ready.has(uid))
	if _squad.is_empty():
		_benched = []
	for uid in ready:
		if _squad.size() < Campaign.SQUAD and not _squad.has(uid) and not _benched.has(uid):
			_squad.append(uid)


func _toggle_squad(uid: int) -> void:
	if _squad.has(uid):
		if _squad.size() > 1:
			_squad.erase(uid)
			_benched.append(uid)
	elif _squad.size() < Campaign.SQUAD:
		_benched.erase(uid)
		_squad.append(uid)
	_refresh_in_place()


## The Frame on the pad: its place in the squad or its rush, its plate and tier, its die an entry
## a row with FIT or SWAP on each hardpoint, its module slots the same, and its upgrade; or, one
## of those opened, what it may take (the panel's picker), the Frame still on the pad over it.
func _frame_tab(m: Campaign.Machine) -> void:
	if int(_pick.get("uid", -1)) == m.uid:
		match str(_pick.get("kind", "")):
			"hardpoint":
				_pick_hardpoint(m)
				return
			"module":
				_pick_module(m)
				return
			"upgrade":
				_pick_upgrade(m)
				return
	var u := _unit(m)
	var in_shop := m.shop > 0
	var in_squad := _squad.has(m.uid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_list.add_child(head)
	var title := Hud.label(u.display_name.to_upper(), 26, Palette.INK, Hud.display_bold())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	if in_shop:
		var rush := HudButton.new("RUSH  ·  %d FAVOUR" % Campaign.RUSH_PRICE, _rush.bind(m.uid))
		rush.font_size = 17
		rush.custom_minimum_size = Vector2(224, 48)
		rush.set_enabled(run.favour >= Campaign.RUSH_PRICE)
		head.add_child(rush)
	else:
		var toggle := HudButton.new(("SQUAD %s" % Hud.roman(_squad.find(m.uid) + 1)) if in_squad else "BENCH", _toggle_squad.bind(m.uid))
		toggle.filled = in_squad
		toggle.font_size = 18
		toggle.custom_minimum_size = Vector2(150, 48)
		toggle.set_enabled((in_squad and _squad.size() > 1) or (not in_squad and _squad.size() < Campaign.SQUAD))
		head.add_child(toggle)
	head.add_child(RunCards.codex_button(_db, _codex, u))
	var tier := run.machine_tier(m)
	_list.add_child(Hud.label(RunCards.plate(_db, m.chassis), 14, Palette.MUTED, Hud.mono()))
	var steps: Array = ["FRAME TIER %s" % Hud.roman(tier)]
	for s in _db.branch_steps(m.chassis, m.branches):
		steps.append(str(s["name"]).to_upper())
	_list.add_child(Hud.label("  ·  ".join(steps), 14, Palette.INK, Hud.mono()))
	if in_shop:
		_list.add_child(Hud.label("WRECKED: IN THE SHOP FOR %d BATTLE%s" % [m.shop, "" if m.shop == 1 else "S"], 15, Palette.LOSS, Hud.mono()))
	# The die, an entry a row; a hardpoint's row carries FIT or SWAP.
	var fixed_n: int = _db.chassis[m.chassis].get("fixed", []).size()
	var faces: Array = u.die.faces
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	_list.add_child(rows)
	var list := RunCards.face_list(faces, RunCards.labels(_db, faces))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(list)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 0)
	rows.add_child(side)
	for i in range(faces.size()):
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(SIDE_BTN.x, ROW)
		side.add_child(cell)
		if i < fixed_n:
			continue
		var empty: bool = faces[i].component.is_empty()
		var b := HudButton.new("FIT" if empty else "SWAP", _open_hardpoint.bind(m.uid, mini(i - fixed_n, m.loadout.size())))
		b.font_size = 17
		b.ghost = not empty
		b.position = Vector2(0, (ROW - SIDE_BTN.y) * 0.5)
		b.size = SIDE_BTN
		cell.add_child(b)
	var slots := run.module_slots(m)
	if slots > 0:
		_list.add_child(RunCards.section("MODULES  %d/%d" % [m.modules.size(), slots]))
		for i in range(slots):
			var held := i < m.modules.size()
			_list.add_child(_word_row("%s: %s" % [_db.module_name(str(m.modules[i])).to_upper(), _db.module_description(str(m.modules[i]))] if held else "EMPTY SLOT",
				Palette.INK if held else Palette.MUTED, "SWAP" if held else "FIT", _open_module.bind(m.uid, mini(i, m.modules.size())), true, held))
	if tier < 3:
		_list.add_child(_upgrade_row(m, tier))


## A row of words with a button at its end: a module's, a power's, an upgrade's pick.
func _word_row(words: String, colour: Color, button: String, on_pressed: Callable, enabled := true, ghost := false, badge := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := _wrapped(words, 16, colour)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(_side_button(button, on_pressed, enabled, ghost, badge))
	return row


## A component as its die's entry, with a button at its end.
func _piece_row(cid: String, label: String, button: String, on_pressed: Callable, enabled := true, ghost := false, badge := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var fl := RunCards.face_list([RunCards.face_of(_db, cid)], [label], false)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fl)
	row.add_child(_side_button(button, on_pressed, enabled, ghost, badge))
	return row


func _side_button(word: String, on_pressed: Callable, enabled := true, ghost := false, badge := "") -> HudButton:
	var b := HudButton.new(word, on_pressed)
	b.font_size = 17
	b.ghost = ghost
	b.badge = badge
	b.custom_minimum_size = SIDE_BTN
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_enabled(enabled)
	return b


## The picker's head: what is being chosen for, and DONE back to the Frame.
func _pick_head(title: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Hud.label(title, 22, Palette.INK, Hud.display_bold())
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	row.add_child(l)
	var done := HudButton.new("DONE", _close_pick)
	done.filled = true
	done.font_size = 18
	done.custom_minimum_size = Vector2(150, 48)
	row.add_child(done)
	return row


func _close_pick() -> void:
	_pick = {}
	_refresh()


## A hardpoint opened: what it holds, the stores' pieces to fit there, and what the blueprints
## would build for it. Each fit rebuilds the Frame on the pad, and the picker stays for the next.
func _open_hardpoint(uid: int, slot: int) -> void:
	_pick = {"kind": "hardpoint", "uid": uid, "slot": slot}
	_refresh()


func _pick_hardpoint(m: Campaign.Machine) -> void:
	var slot := mini(int(_pick["slot"]), m.loadout.size())
	var fixed_n: int = _db.chassis[m.chassis].get("fixed", []).size()
	_list.add_child(_pick_head("%s  ·  ENTRY %s" % [_chassis_name(m.chassis), Hud.roman(fixed_n + slot + 1)]))
	if slot < m.loadout.size():
		var held := str(m.loadout[slot])
		_list.add_child(_piece_row(held, "%s  ·  FITTED" % _db.component_name(held).to_upper(), "STRIP", _fit.bind(m.uid, slot, ""), true, true))
	else:
		_list.add_child(RunCards.hint("An empty hardpoint."))
	_list.add_child(RunCards.section("IN THE STORES"))
	var ids := _stored()
	if ids.is_empty():
		_list.add_child(RunCards.hint("Nothing. A blueprint builds a piece below."))
	for cid in ids:
		_list.add_child(_piece_row(str(cid), _stored_label(str(cid)), "FIT", _fit.bind(m.uid, slot, str(cid))))
	_blueprint_rows()


func _fit(uid: int, slot: int, component_id: String) -> void:
	if run.fit(uid, slot, component_id):
		_save()
		if component_id.is_empty() and str(_pick.get("kind", "")) == "hardpoint":
			_pick["slot"] = run.machine(uid).loadout.size()   # stripped, the die closes up: the picker stands on the free hardpoint
	_refresh_in_place()


## A module slot opened: what it holds, and the stores' modules to fit there.
func _open_module(uid: int, slot: int) -> void:
	_pick = {"kind": "module", "uid": uid, "slot": slot}
	_refresh()


func _pick_module(m: Campaign.Machine) -> void:
	var slot := mini(int(_pick["slot"]), m.modules.size())
	_list.add_child(_pick_head("%s  ·  MODULE SLOT %s" % [_chassis_name(m.chassis), Hud.roman(slot + 1)]))
	if slot < m.modules.size():
		var held := str(m.modules[slot])
		_list.add_child(_word_row("%s  ·  FITTED: %s" % [_db.module_name(held).to_upper(), _db.module_description(held)], Palette.INK, "STRIP", _fit_module.bind(m.uid, slot, ""), true, true))
	else:
		_list.add_child(RunCards.hint("An empty slot."))
	_list.add_child(RunCards.section("IN THE STORES"))
	var mods := _stored_modules()
	if mods.is_empty():
		_list.add_child(RunCards.hint("No module. A maker's offer brings one."))
	for mid in mods:
		_list.add_child(_word_row("%s  ·  ×%d: %s" % [_db.module_name(str(mid)).to_upper(), int(run.modules[mid]), _db.module_description(str(mid))], Palette.INK, "FIT", _fit_module.bind(m.uid, slot, str(mid))))


func _fit_module(uid: int, slot: int, module_id: String) -> void:
	if run.fit_module(uid, slot, module_id):
		_save()
		if module_id.is_empty() and str(_pick.get("kind", "")) == "module":
			_pick["slot"] = run.machine(uid).modules.size()
	_refresh_in_place()


## The upgrade's button under a Frame: the tier it buys and its price, and why it may not be
## bought now (Campaign.upgrade_error, read with the Frame's first open pick).
func _upgrade_row(m: Campaign.Machine, tier: int) -> Control:
	var picks: Array = _db.upgrade_picks(m.chassis, m.branches)
	var err := run.upgrade_error(m.uid, str(picks[0]) if not picks.is_empty() else "")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var why := Hud.label(err.to_upper() if not err.is_empty() else "%d SALVAGE" % Campaign.UPGRADE_PRICE, 14, Palette.MUTED if not err.is_empty() else Palette.INK, Hud.mono())
	why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(why)
	var b := HudButton.new("TO TIER %s" % Hud.roman(tier + 1), _open_upgrade.bind(m.uid))
	b.font_size = 18
	b.custom_minimum_size = Vector2(190, 48)
	b.set_enabled(err.is_empty())
	row.add_child(b)
	return row


## An upgrade taken: at once on a chassis with no branches, by its pick on one with them.
func _open_upgrade(uid: int) -> void:
	var m := run.machine(uid)
	if _db.upgrade_picks(m.chassis, m.branches).is_empty():
		_upgrade(uid, "")
		return
	_pick = {"kind": "upgrade", "uid": uid}
	_refresh()


func _pick_upgrade(m: Campaign.Machine) -> void:
	_list.add_child(_pick_head("%s  ·  TO TIER %s" % [_chassis_name(m.chassis), Hud.roman(run.machine_tier(m) + 1)]))
	for p in _db.upgrade_picks(m.chassis, m.branches):
		var step: Dictionary = _db.branch_steps(m.chassis, m.branches + [str(p)]).back()
		_list.add_child(Hud.label(str(step["name"]).to_upper(), 20, Palette.INK, Hud.display_bold()))
		_list.add_child(_word_row(Templates.with_self(str(step["description"]), {"self": str(_db.chassis[m.chassis].get("name", m.chassis))}), Palette.INK,
			"TAKE", _upgrade.bind(m.uid, str(p)), run.upgrade_error(m.uid, str(p)).is_empty(), false, "%d" % Campaign.UPGRADE_PRICE))


func _upgrade(uid: int, pick: String) -> void:
	if run.upgrade(uid, pick):
		_pick = {}
		_save()
	_refresh_in_place()


func _rush(uid: int) -> void:
	if run.rush(uid):
		_save()
	_refresh_in_place()


## The stores: the pieces and modules owned and not fitted, and under them every blueprint the run
## holds with what one more copy costs to build.
func _stores_tab() -> void:
	var ids := _stored()
	var mods := _stored_modules()
	_list.add_child(RunCards.section("IN THE STORES"))
	if ids.is_empty() and mods.is_empty():
		_list.add_child(RunCards.hint("Nothing yet. A cache claimed in a battle, a maker's offer and a blueprint built bring pieces here."))
	if not ids.is_empty():
		var faces: Array = []
		var labels: Array = []
		for cid in ids:
			faces.append(RunCards.face_of(_db, str(cid)))
			labels.append(_stored_label(str(cid)))
		_list.add_child(RunCards.face_list(faces, labels, false))
	for mid in mods:
		_list.add_child(_wrapped("MODULE  ·  %s  ·  ×%d: %s" % [_db.module_name(str(mid)).to_upper(), int(run.modules[mid]), _db.module_description(str(mid))], 16, Palette.INK))
	_blueprint_rows()


## Every blueprint the run holds, a row each, with what one more copy costs and BUILD.
func _blueprint_rows() -> void:
	_list.add_child(RunCards.section("BLUEPRINTS  ·  SALVAGE %d" % run.salvage))
	var prints: Array = run.blueprints.filter(func(cid) -> bool: return run.build_price(str(cid)) > 0)
	prints.sort_custom(func(a, b) -> bool: return _db.component_tier(a) > _db.component_tier(b) or (_db.component_tier(a) == _db.component_tier(b) and _db.component_name(a) < _db.component_name(b)))
	for cid in prints:
		var price := run.build_price(str(cid))
		_list.add_child(_piece_row(str(cid), "%s  ·  T%d" % [_db.component_name(str(cid)).to_upper(), _db.component_tier(str(cid))], "BUILD", _build_piece.bind(str(cid)), run.salvage >= price, false, "%d" % price))


func _build_piece(component_id: String) -> void:
	if run.build(component_id):
		_save()
	_refresh_in_place()


## The stores' pieces, the highest tier first, then by name.
func _stored() -> Array:
	var ids: Array = run.components.keys()
	ids.sort_custom(func(a, b) -> bool: return _db.component_tier(a) > _db.component_tier(b) or (_db.component_tier(a) == _db.component_tier(b) and _db.component_name(a) < _db.component_name(b)))
	return ids


func _stored_modules() -> Array:
	var ids: Array = run.modules.keys()
	ids.sort_custom(func(a, b) -> bool: return _db.module_name(a) < _db.module_name(b))
	return ids


func _stored_label(cid: String) -> String:
	return "%s  ·  T%d  ·  ×%d" % [_db.component_name(cid).to_upper(), _db.component_tier(cid), int(run.components[cid])]


## The commander's powers: a row a slot, the power it brings to every fight and CHANGE; or, a slot
## opened, every power to bring in it.
func _command_tab() -> void:
	var picks: Array = Commander.legal(run.powers, _db)
	if str(_pick.get("kind", "")) == "power":
		var slot := int(_pick["slot"])
		_list.add_child(_pick_head("POWER %s" % Hud.roman(slot + 1)))
		for id in Commander.ids(_db):
			var at := picks.find(id)
			_list.add_child(Hud.label(Commander.name_of(str(id), _db).to_upper(), 20, Palette.INK, Hud.display_bold()))
			_list.add_child(_word_row(Commander.description(str(id), _db), Palette.INK, "BROUGHT" if at == slot else ("TRADE" if at >= 0 else "BRING"),
				_set_power.bind(slot, str(id)), at != slot, at >= 0))
		return
	_list.add_child(RunCards.section("THE COMMANDER'S POWERS"))
	for slot in range(Commander.slots(_db)):
		var id := str(picks[slot]) if slot < picks.size() else ""
		_list.add_child(Hud.label("%s  ·  %s" % [Hud.roman(slot + 1), Commander.name_of(id, _db).to_upper()], 20, Palette.INK, Hud.display_bold()))
		_list.add_child(_word_row(Commander.description(id, _db), Palette.INK, "CHANGE", _open_power.bind(slot), true, true))


func _open_power(slot: int) -> void:
	_pick = {"kind": "power", "slot": slot}
	_refresh()


func _set_power(slot: int, power_id: String) -> void:
	if run.set_power(slot, power_id):
		_pick = {}
		_save()
	_refresh_in_place()


func _close_info() -> void:
	if _info != null:
		_info.visible = false   # off the glass now: it takes no touch while it waits to be freed
		_info.queue_free()
		_info = null


# ---------------------------------------------------------------- a battle

## DEPLOY: into the battle at the front chosen, the squad as it stands; or, the finale due with
## nobody to field and no rush to buy, its forfeit.
func _deploy() -> void:
	if run.ready_machines().is_empty() and run.finale_due() and run.favour < Campaign.RUSH_PRICE:
		var before := _snapshot()
		if run.forfeit_finale():
			_report = {"passed": true, "forfeit": true}
			_events = _fall_events(before, "")
			_save()
			_refresh()
		return
	if _front.is_empty() or _squad.is_empty():
		return
	Settings.field_trial(true)   # the field's trial as the settings stand now (a debug build's)
	var b := run.start_battle(_front, _squad)
	if b == null:
		return
	_save()
	_enter_battle(b)


func _enter_battle(b: Battle) -> void:
	var screen: BattleScreen = BATTLE_SCENE.instantiate()
	screen.battle = b   # built in its _ready, once, at the screen's real height
	screen.autosave = _save   # the battle is kept inside the run's save, never in a file of its own
	screen.back_requested.connect(_on_battle_back)
	screen.quit_requested.connect(func() -> void: quit_requested.emit())
	_battle = screen
	_show_place("")   # nothing behind the battle renders
	add_child(screen)


## The battle's BACK, from its outcome: the run takes the result and the Convergence falls, then
## the report. A battle left undecided stays in the save and the host goes back.
func _on_battle_back() -> void:
	if _battle != null:
		_battle.queue_free()
		_battle = null
	if run.battle == null or run.battle.state != Battle.State.DONE:
		_save()
		back_requested.emit()
		return
	var before := _snapshot()
	var fought := run.battle_city
	_report = run.finish_battle()
	_events = _fall_events(before, fought)
	_front = ""
	_view = "hub"
	_save()
	Sound.music("map")
	_refresh()


# ---------------------------------------------------------------- the report

## Every city as it stands, to read the Convergence's fall against (the run tells a battle's
## result in its report and nothing of what its end then did).
func _snapshot() -> Dictionary:
	var out := {"due": run.finale_due(), "tier": run.tier(), "left": run.convergence_left(), "cities": {}}
	for c in run.cities.values():
		out["cities"][c.id] = {"gate": c.gate, "fallen": c.fallen, "rift": not c.rift.is_empty()}
	return out


## What the Convergence's fall did since `before`, a line each, [words, colour]: the count itself,
## the fronts left alone bled or fallen, the capital drained, the rifts opened, a tier's rifts
## opening and the finale coming due. The city fought at is the report's own.
func _fall_events(before: Dictionary, fought: String) -> Array:
	var out: Array = []
	if run.state != Campaign.OVER and run.convergence_left() < int(before["left"]):
		out.append(["THE CONVERGENCE FALLS TO %d" % run.convergence_left(), Palette.HUD])
	for c in run.cities.values():
		var was: Dictionary = before["cities"][c.id]
		var name := MissionMap.city_name(_db, c)
		if c.id != fought:
			if c.fallen and not bool(was["fallen"]):
				out.append(["%s FALLS%s" % [name, "" if c.capital else ", LEFT ALONE. THE CONVERGENCE LOSES 1 MORE"], Palette.LOSS])
			elif c.gate < int(was["gate"]):
				out.append(["%s  GATE %d, %d LEFT" % [name, c.gate - int(was["gate"]), c.gate], Palette.LOSS])
		if not c.rift.is_empty() and not bool(was["rift"]):
			if c.capital:
				out.append(["A RIFT OPENS AT THE CAPITAL", Palette.ENEMY])
			else:
				out.append(["A RIFT OPENS AT %s: %s, TIER %s" % [name, _domain_name(str(c.rift.get("faction", ""))), Hud.roman(int(c.rift.get("tier", 0)) + 1)], Palette.ENEMY])
	if run.tier() > int(before["tier"]):
		out.append(["TIER %s RIFTS OPEN FROM HERE" % Hud.roman(run.tier() + 1), Palette.ENEMY])
	if run.finale_due() and not bool(before["due"]):
		out.append(["THE FINALE IS DUE: THE COUNCIL DEMANDS THE CAPITAL FOUGHT", Palette.ENEMY])
	return out


func _show_report() -> void:
	var r := _report
	if bool(r.get("passed", false)):
		_title.text = "THE CAPITAL IS FORFEIT" if bool(r.get("forfeit", false)) else "STOOD DOWN"
		_sub.text = "NO BATTLE FOUGHT"
	else:
		var result := str(r.get("result", ""))
		_title.text = "RIFT SEALED" if result == "won" else ("THE CITY HOLDS" if result == "held" else "THE CITY FALLS")
		_sub.text = "%s  ·  %s" % [MissionMap.city_name(_db, run.cities[str(r.get("city", ""))]), _domain_name(str(r.get("faction", "")))]
		_list.add_child(RunCards.section("THE BATTLE"))
		for line in _battle_lines(r):
			_list.add_child(_wrapped(str(line[0]), 18, line[1]))
	if not _events.is_empty():
		_list.add_child(RunCards.section("THE CONVERGENCE"))
		for e in _events:
			_list.add_child(_wrapped(str(e[0]), 18, e[1]))
	_primary.text = "CONTINUE"


## A finished battle's report in lines, [words, colour]: the gate, what it paid, the caches
## claimed, the Frames wrecked, the Frame that came, and what it did to its domain.
func _battle_lines(r: Dictionary) -> Array:
	var out: Array = []
	var city: Campaign.City = run.cities[str(r["city"])]
	var result := str(r.get("result", ""))
	if bool(r.get("wiped", false)):
		out.append(["EVERY FRAME WRECKED. THE HORDE STRIKES THE GATE: -%d" % int(r.get("wipe_toll", 0)), Palette.LOSS])
	if result == "won":
		out.append(["GATE RESTORED: %d/%d" % [city.gate, city.gate_max], Palette.HULL])
	elif result == "held":
		out.append(["GATE %d/%d. THE RIFT STAYS OPEN" % [city.gate, city.gate_max], Palette.HULL])
	else:
		out.append(["THE GATE IS DOWN. ITS HORDE MARCHES ON THE CAPITAL, AND THE BATTLE'S SALVAGE IS LOST", Palette.LOSS])
	if int(r.get("salvage", 0)) > 0:
		out.append(["SALVAGE +%d" % int(r["salvage"]), Palette.INK])
	if result == "won":
		var docked := Campaign.FAVOUR_PER_WIN - int(r.get("favour", 0))
		out.append(["FAVOUR +%d%s" % [int(r.get("favour", 0)), "  (%d DOCKED FOR THE GATE)" % docked if docked > 0 else ""], Palette.INK])
	for l in r.get("loot", []):
		var got: Array = []
		for cid in l.get("components", []):
			got.append(_db.component_name(str(cid)).to_upper())
		if not str(l.get("blueprint", "")).is_empty():
			got.append("BLUEPRINT: %s" % _db.component_name(str(l["blueprint"])).to_upper())
		if not got.is_empty():
			out.append(["%s: %s" % [str(_db.loot.get(str(l.get("kind", "")), {}).get("name", l.get("kind", ""))).to_upper(), ", ".join(got)], Palette.INK])
	for uid in r.get("wrecked", []):
		var m := run.machine(int(uid))
		if m != null:
			out.append(["%s WRECKED: IN THE SHOP FOR THE NEXT BATTLE" % _chassis_name(m.chassis), Palette.LOSS])
	if r.has("sent"):
		out.append(["%s ARRIVES FROM THE TENDER" % _chassis_name(str(r["sent"])), Palette.INK])
	var lead := _domain_name(str(r.get("faction", "")))
	if not (r.get("finals", []) as Array).is_empty() or (result == "won" and not bool(r.get("final", false)) and not bool(r.get("finale", false))
			and int(run.bosses_beaten.get(str(r["faction"]), 0)) == Campaign.FINAL_AFTER):
		out.append(["%s'S FINAL IS SET: %s COMMANDS ITS RIFTS" % [lead, _foe_name(str(run.party.get(str(r["faction"]), "")))], Palette.ENEMY])
	if result == "won" and bool(r.get("final", false)):
		var closed: Array = []
		for id in r.get("closed", []):
			closed.append(MissionMap.city_name(_db, run.cities[str(id)]))
		out.append(["%s IS BEATEN%s" % [lead, "" if closed.is_empty() else ". ITS RIFTS CLOSE: " + ", ".join(closed)], Palette.GAIN])
	return out


# ---------------------------------------------------------------- what a win owes

## A won battle's choice, the one owed first (Campaign.reward), taken in the bay: the boss's token,
## a blueprint of those it unpacks into, then what the city's maker put up, one taken. Every choice
## is a row, all of them on the glass at once; a Frame of them stands on the pad, and the one
## chosen shows its passive and its die under the rows.
func _reward() -> void:
	var r := run.reward()
	var choices: Array = r.get("choices", [])
	var maker := _maker_name(str(r.get("maker", ""))).to_upper()
	if str(r.get("kind", "")) == "token":
		_title.text = "THE BOSS'S TOKEN"
		_sub.text = "%s  ·  ONE BLUEPRINT TAKEN" % _domain_name(str(r.get("faction", "")))
	elif run.history.size() == 1 and choices.all(func(it) -> bool: return str(it.get("kind", "")) == "chassis"):
		_title.text = "A FOURTH FRAME"
		_sub.text = "%s PUTS UP %d  ·  ONE TAKEN, FREE" % [maker, choices.size()]
	else:
		_title.text = "THE MAKER'S OFFER"
		_sub.text = "%s PUTS UP %d  ·  ONE TAKEN, FREE" % [maker, choices.size()]
	if choices.size() == 1:
		_choice = 0   # one thing put up is no choice
	# The pad: the Frame chosen, else the first one put up, else the roster's as the hangar left it.
	var on_pad := ""
	for i in range(choices.size()):
		if str(choices[i]["kind"]) == "chassis" and (on_pad.is_empty() or i == _choice):
			on_pad = str(choices[i]["id"])
	if not on_pad.is_empty():
		_to_pad(_db.make_mech(on_pad), "offer:" + on_pad)
	elif not run.roster.is_empty():
		_roster_to_pad(run.roster[clampi(_shown, 0, run.roster.size() - 1)])
	for i in range(choices.size()):
		_list.add_child(_reward_row(choices[i], i))
	if _choice >= 0 and _choice < choices.size() and str(choices[_choice]["kind"]) == "chassis":
		var u := _db.make_mech(str(choices[_choice]["id"]))
		_list.add_child(RunCards.section(u.display_name.to_upper()))
		if not u.passive.is_empty():
			_list.add_child(RunCards.passive_block(u))
		_list.add_child(RunCards.face_list(u.die.faces, RunCards.labels(_db, u.die.faces)))
	_primary.text = "TAKE"
	_primary.set_enabled(_choice >= 0 and _choice < choices.size())


## One of a win's choices, a row with CHOOSE at its end: a Frame by its name and plate with its
## codex, a component or a blueprint as its die's entry (a blueprint with what a copy costs), a
## module with its words.
func _reward_row(item: Dictionary, index: int) -> Control:
	var chosen := index == _choice
	var id := str(item["id"])
	var kind := str(item["kind"])
	var word := "CHOSEN" if chosen else "CHOOSE"
	var row: Control
	match kind:
		"chassis":
			var u := _db.make_mech(id)
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			var words := VBoxContainer.new()
			words.add_theme_constant_override("separation", 2)
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var called := Hud.label(u.display_name.to_upper(), 22, Palette.INK, Hud.display_bold())
			called.clip_text = true
			words.add_child(called)
			var c: Dictionary = _db.chassis[id]   # its maker is the head's, so the plate here is its numbers alone
			var plate := Hud.label("FRAME  ·  %s  ·  TIER %d  ·  HULL %d  ·  SHIELD %d" % [str(c.get("size", "")).to_upper(), int(c.get("tier", 0)), int(c.get("hull", 0)), int(c.get("shield", 0))], 13, Palette.MUTED, Hud.mono())
			plate.clip_text = true
			words.add_child(plate)
			line.add_child(words)
			line.add_child(_codex_button(func() -> void: _codex.open(_db.codex_for_unit(u))))
			line.add_child(_side_button(word, _select_reward.bind(index)))
			row = line
		"module":
			row = _word_row("MODULE  ·  %s: %s" % [_db.module_name(id).to_upper(), _db.module_description(id)], Palette.INK, word, _select_reward.bind(index))
		"blueprint":
			row = _piece_row(id, "BLUEPRINT  ·  %s  ·  T%d  ·  %d SALVAGE A COPY" % [_db.component_name(id).to_upper(), _db.component_tier(id), run.build_price(id)], word, _select_reward.bind(index))
		_:
			row = _piece_row(id, "COMPONENT  ·  %s  ·  T%d" % [_db.component_name(id).to_upper(), _db.component_tier(id)], word, _select_reward.bind(index))
	(row.get_child(row.get_child_count() - 1) as HudButton).filled = chosen
	return row


func _select_reward(index: int) -> void:
	_choice = index
	_refresh_in_place()


# ---------------------------------------------------------------- the end

func _over() -> void:
	_title.text = "THE RUN IS WON" if run.won else "THE RUN IS LOST"
	var won := run.history.filter(func(h) -> bool: return str(h.get("result", "")) == "won").size()
	_sub.text = "%d OF %d BATTLES WON" % [won, run.history.size()]
	var standing := 0
	for c in run.cities.values():
		if not c.capital and not c.fallen:
			standing += 1
	_list.add_child(RunCards.hint(("The party's line is broken at the capital. " if run.won else "The capital's gate is down. ") + "%d of %d cities stand." % [standing, run.cities.size() - 1]))
	_primary.text = "BACK"


# ---------------------------------------------------------------- pieces

func _wrapped(text: String, size_px: int, colour: Color) -> Label:
	var l := Hud.label(text, size_px, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _maker_name(id: String) -> String:
	return str(_db.makers.get(id, {}).get("name", id))


func _chassis_name(id: String) -> String:
	return str(_db.chassis.get(id, {}).get("name", id)).to_upper()


func _domain_name(fid: String) -> String:
	return str(_db.factions.get(fid, {}).get("name", fid)).to_upper()


func _foe_name(fid: String) -> String:
	return str(_db.foes.get(fid, {}).get("name", fid)).to_upper()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _codex.is_open():
			_codex.close()
		elif _info != null:
			_close_info()
		else:
			return
		get_viewport().set_input_as_handled()
