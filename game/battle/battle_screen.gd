class_name BattleScreen
extends Control

## The battle: the battlefield map with the turn around it, in the overlay style (bible
## section 4, the round row). Portrait, 720x1280 logical, absolute layout.
##
##   header   the three gauges always on screen (TopBar: the gate, the rift's spawn, the
##            Fractures), MENU at the right
##   map      drag to scroll; tap a machine to select it and light where it can move and bracket
##            the packs it could be ordered onto; tap a lit hex (or draw a route from it)
##            and the move is planned, its route drawn from where the machine stands; with a
##            machine in hand, tap a pack (or drag the machine onto one) and it is planned into
##            range and ordered onto that fight; hold a unit for its numbers. Every pack's walk
##            on the enemy's turn, a hunter's lock on its prey and its ring round where its walk
##            ends, and the next fight: its target and the machines ordered onto it
##   bottom   ENGAGE (while a fight is ready), EXECUTE (while planned moves wait to play) or END
##            TURN bottom-left, pulsing when nothing is left to do; UNDO bottom-right, the last
##            move or order, in the order they were made, a move that has played included; what
##            is playing between them
##
## The planned moves play on EXECUTE and the turn goes on (Ryan, 2 November: "Movement should be
## able to be executed in sequence if the player wants, and undone"); ENGAGE and END TURN play
## them first too (Ryan, 25 October), then the fight opens or the enemy walks. END TURN asks first
## while a machine can still move or fight. A fight opens the skirmish screen over the map. Its
## Back button applies the result, and the turn goes on; End turn plays the enemy's turn.

signal back_requested
signal quit_requested   # the menu's QUIT, on this screen or in an open skirmish: out to the main menu

const SKIRMISH_SCENE := preload("res://game/skirmish/skirmish_screen.tscn")

const W := 720.0
const BASE_H := 1280.0   # the design's height; a taller phone gives the extra to the map
var H := BASE_H
const MAP_Y := 56.0
var LOG_Y := 1076.0
const INFO_H := 112.0   # the readout's own strip between the map and the log
var STRIP_Y := 954.0
var STRIP_H := 226.0
var BOTTOM_Y := 1196.0
const BOTTOM_BTN := Vector2(210, 60)
const DETAILS_PAD := 14.0   # the readout panel's margin, round its lines

var battle: Battle
## Save the battle after every change (user://battle.json, `SaveGame`), so it resumes where
## it stood. On for a battle the main menu starts or resumes; off for standalone runs and
## tests, which must never overwrite a real one.
var autosave_enabled := false
var save_path: String = SaveGame.PATH   # where the autosave goes; the tests point it elsewhere
## A host that keeps the battle inside a save of its own (the campaign's run) saves here in place
## of the battle's file, at every point the battle would have saved itself.
var autosave: Callable = Callable()
## A campaign's battle may be conceded from the menu (the campaign sets it): WITHDRAW, asked first,
## ends the battle withdrawn (Battle.withdraw) and goes back, where the run takes it.
var withdrawable := false

var _top: TopBar
var _map: BattleMapView
var _resolve_btn: HudButton
var _clear_btn: HudButton
var _details: HudPanel
var _details_entry: EntryReadout   # the held thing's lines, as the fight's holds read
var _board: OrdersBoard
var _tuner: MapTuner = null
var _scan: ScanBar = null


## The screen's scan bar: the skirmish backdrop's band, drawn last so it rides over every
## control, and told where the map is so the map can light the traces under it.
class ScanBar extends Control:
	const SPEED := 140.0
	var map: BattleMapView
	var map_y: float = 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# A sweep, then a pause (Ryan, 22 September: back to back was busy).
		if map != null and not map.sweep_on:
			map.sweep_at(-1.0e6)   # the scan is off: no band, and the lights go out
			return
		var sweep := (size.y + 120.0) / SPEED
		var t := fmod(_t, sweep + HudBackdrop.SCAN_PAUSE)
		# The band keeps travelling below the screen through the pause, so the traces'
		# tails fade out on their own; switching the sweep off snapped them to black
		# (Ryan, 22 September).
		var y := t * SPEED - 60.0
		if t > sweep:
			if map != null:
				map.sweep_at(y - map_y)
			return
		for i in range(-2, 3):
			draw_rect(Rect2(0.0, y + i * 3.0, size.x, 1.0), Color(1, 1, 1, 0.07 - 0.015 * absi(i)))
		if map != null:
			map.sweep_at(y - map_y)
var _overlay: Control
var _overlay_title: Label
var _overlay_text: Label
var _skirmish: SkirmishScreen = null


## RIFTGATE_CACHE_DEBUG=1: a new battle lies one cache of every kind beside the team, on solid
## ground, and one of every kind by the rift, under the painting, in place of the caches its seed
## dealt, so each kind's model and its flat token are judged side by side in one look (Ryan, 9
## November: "models (and art, when flattened), for loot caches on map"). A battle read back
## from a save keeps its own.
static var CACHE_DEBUG := OS.get_environment("RIFTGATE_CACHE_DEBUG") == "1"


func setup(b: Battle) -> void:
	battle = b
	if PEAK_DEBUG:
		b.field.rift_pressure_max = 1   # a peak every enemy turn; the step a peak takes off the interval is zero, so once is for good
		b.field.rift_pressure = 0       # from nothing, so the rift's gauge ticks full and empties each turn (an opening's 2 over the one box stood full for good)
	if CACHE_DEBUG and b.field.phase == 0:
		_debug_caches(b)
	if Map3D.WRECK_DEBUG and b.field.phase == 0:
		_debug_wrecks(b)
	_build()
	_refresh()


## RIFTGATE_WRECK_DEBUG=1: a new battle lays a wreck of each of the team's chassis two hexes and
## more from the team (copies: the team stays whole), each lying a different way, and the map
## drops them again every few seconds (Map3D.WRECK_DEBUG), so a wreck's look, its fall and its
## smoke are judged running without losing a fight. A battle read back from a save keeps its own.
func _debug_wrecks(b: Battle) -> void:
	var f := b.field
	if b.mechs().is_empty():
		return
	var from: Vector2i = b.mechs()[0].pos
	var open: Array = f.map.all_hexes().filter(func(h: Vector2i) -> bool: return Hex.distance(h, from) >= 2 and Hex.distance(h, from) <= 4)
	open.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return Hex.distance(x, from) < Hex.distance(y, from))
	var k := 0
	for m in b.mechs():
		var copy: Unit = b.db.make_mech(m.chassis_id)
		copy.traits = m.traits.duplicate()
		for h in open:
			if f.can_stand(copy, h) and f.cache_at(h).is_empty():
				copy.id = f._next_id
				f._next_id += 1
				copy.pos = h
				copy.facing = (k * 2 + 1) % 6
				copy.hull = 0
				f.wrecks.append(copy)
				k += 1
				break


func _debug_caches(b: Battle) -> void:
	var f := b.field
	var kinds := b.db.loot_kinds()
	if kinds.is_empty() or b.mechs().is_empty():
		return
	f.caches = []
	for from in [b.mechs()[0].pos, f.map.rift]:
		var open: Array = f.map.all_hexes().filter(func(h: Vector2i) -> bool: return Hex.distance(h, from) >= 2)
		open.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return Hex.distance(x, from) < Hex.distance(y, from))
		var k := 0
		for h in open:
			if k >= kinds.size():
				break
			if f._cache_fits(h):
				f.caches.append({"id": f.caches.size() + 1, "tier": int(b.db.loot[kinds[k]].get("tier", 1)), "pos": h})
				k += 1


func _ready() -> void:
	Settings.apply()
	add_child(FramePace.new("map"))   # this screen's 3D at the pace the player set
	Hud.oversample(get_window())   # standalone runs too: text at the glass's density
	if battle == null:
		setup(_default_battle())
	elif _top == null or H != Hud.screen_height(self):
		_build()   # built here for the screen's real height (a taller phone than the design)
		_refresh()
	# The loop from the top, and only once the map has been built and drawn (a new battle
	# is not a fight's return, which resumes where the map's music left off).
	_start_music.call_deferred()
	_resume_where_it_was()
	_autosave()


## A battle handed over mid-flight (a save read back): a fight under way opens straight
## into the skirmish, no handover; a decided battle shows its outcome. A turn needs nothing:
## the map shows its orders and any catch, and the button reads ENGAGE.
func _resume_where_it_was() -> void:
	if battle.current != null:
		_enter_skirmish(battle.current, [], false)
	elif battle.state == Battle.State.DONE:
		_after_turn()


## The battle as it stands, to the save, when saving is on; a decided battle clears it.
func _autosave() -> void:
	if autosave.is_valid():
		autosave.call()
		return
	if not autosave_enabled or battle == null:
		return
	if battle.state == Battle.State.DONE:
		SaveGame.clear(save_path)
	else:
		SaveGame.save(battle, save_path)


func _start_music() -> void:
	Sound.music("map", true)
	Sound.say("battle_open")


## Standalone default, used when the scene runs on its own (screenshots, quick checks).
## RIFTGATE_TEAM=badger,clydesdale,kite,baboon overrides the team; RIFTGATE_FACTION picks
## the enemy; RIFTGATE_MAP_KIND=gorge picks the map's shape (BattleMap.KINDS; none draws one by
## the seed) and RIFTGATE_SEED=<n> the battle's seed (7); RIFTGATE_POWERS=recalibrate,retask the
## commander's powers ("none" for none; content's first by default).
static func _default_battle() -> Battle:
	Settings.field_trial()   # RIFTGATE_FIELD_DEPTH and RIFTGATE_OPENING, for a shot or a scene run alone
	var db := ContentDB.load_default()
	var seed_env := OS.get_environment("RIFTGATE_SEED")
	var b := Battle.new(int(seed_env) if seed_env.is_valid_int() else 7)
	b.powers = Commander.picks_from(OS.get_environment("RIFTGATE_POWERS"), db)
	var team: Array = []
	var ids: Array = db.default_team()
	var env := OS.get_environment("RIFTGATE_TEAM")
	if not env.is_empty():
		ids = ContentDB.one_of_each_chassis(Array(env.split(",")))   # one of each chassis (27 November)
	for id in ids:
		if db.chassis.has(id):
			team.append(db.make_mech(id))
	var fac := OS.get_environment("RIFTGATE_FACTION")
	if fac.is_empty() or not db.factions.has(fac):
		fac = db.default_faction()
	var kind := OS.get_environment("RIFTGATE_MAP_KIND")
	if BattleMap.KINDS.has(kind):
		b.map_kind = kind
	b.setup(team, fac)
	return b


# ---------------------------------------------------------------- build

var _codex: CodexBox = null
var _formation: FormationBox = null   # a pack's grid, a hold on the pack (FormationBox)


func _build() -> void:
	for c in get_children():
		if c != _menu and not c is FramePace:   # the menu outlives a rebuild it asked for (a colour change), the screen's pace every one
			c.queue_free()
	H = Hud.screen_height(self)
	LOG_Y = 1076.0 + (H - BASE_H)   # the map takes the extra height; the strip and buttons keep to the bottom
	BOTTOM_Y = 1196.0 + (H - BASE_H)
	STRIP_Y = LOG_Y - 10.0 - INFO_H          # the strip under the map: the orders board, or a held readout
	STRIP_H = BOTTOM_Y - 16.0 - STRIP_Y      # down to the buttons' rule; the log's old space is in it
	custom_minimum_size = Vector2(W, H)
	Hud.inset_screen(self)   # clear of the phone's corners, cutout and gesture zone
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # text is sampled linear (Ryan, 29 September: nearest at a phone's stretch left the strokes uneven); the map and every sprite pin nearest on themselves

	var bg := HudBackdrop.new()
	bg.scan = false   # this screen's one scan bar is drawn on top of everything, below
	bg.rules = [MAP_Y - 6.0, LOG_Y - 10.0 - INFO_H, BOTTOM_Y - 16.0]
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# The top bar: the three gauges always on screen (Ryan, 9 November: "the three important pieces
	# of information that always needs to be visible is the gate/wall integrity, the rift spawn bar
	# and the fracture bar. We don't need the turn number up there, nor the ready/orders display,
	# since that shows up in the lower panel now. The music display could be moved too").
	_top = TopBar.new()
	_top.battle = battle
	_place(_top, Vector2(12, 6), Vector2(W - 12.0 - 106.0, MAP_Y - 12.0))
	var menu_btn := HudButton.new("MENU", _open_menu)
	menu_btn.sound = ""   # the menu's own breaker is the sound
	menu_btn.hit_pad = Vector2(12.0, 10.0)   # answers over the whole bar's height and out to the edge
	_place(menu_btn, Vector2(W - 96, 11), Vector2(84, 34))

	_map = BattleMapView.new()
	_place(_map, Vector2(0, MAP_Y), Vector2(W, LOG_Y - 10.0 - INFO_H - MAP_Y))
	_top.move_to_front()   # over the map's edge: a gauge's rings and the gate's falling loss reach past the bar (9 December)
	MapOrient.apply_setting()   # the wall at the left or the bottom, before anything is laid out
	_map.set_field(battle.field)
	_map.hex_tapped.connect(_on_hex_tapped)
	_map.hex_held.connect(_on_hex_held)
	_map.route_drag_started.connect(_on_route_drag_started)
	_map.route_drag_to.connect(_on_route_drag_to)
	_map.route_drag_ended.connect(_on_route_drag_ended)
	_map.peak_beat.connect(_on_peak_beat)
	_map.wall_struck.connect(_on_wall_struck)
	_map.cutscene_changed.connect(_on_cutscene)
	_map.band_seconds = WARN_BAND_S   # what the map declares it holds on until the band is over
	_map.band_clear_y = maxf(_map.size.y * 0.5, WARN_BAND_Y + WARN_BAND_H + 130.0)   # and stands clear under it, whatever the glass's height
	_apply_display()

	_resolve_btn = HudButton.new("END TURN", _on_main_button)
	_resolve_btn.sound = ""   # the lever is the sound
	_resolve_btn.filled = true
	_place(_resolve_btn, Vector2(16, BOTTOM_Y), BOTTOM_BTN)
	_clear_btn = HudButton.new("UNDO", _on_undo)
	_clear_btn.sound = ""   # the undo plays its own dismiss
	_clear_btn.state_marked = true   # on and off by structure (Ryan, 9 November: "map undo needs to be more obvious when it's active versus disabled")
	_clear_btn.badge_size = 16
	_place(_clear_btn, Vector2(W - 16 - BOTTOM_BTN.x, BOTTOM_Y), BOTTOM_BTN)
	# What is playing, between the two buttons (moved off the top bar, which holds the gauges);
	# the map's tuner takes its place there when it is on.
	var mid := Rect2(16.0 + BOTTOM_BTN.x + 12.0, BOTTOM_Y, W - 2.0 * (16.0 + BOTTOM_BTN.x + 12.0), BOTTOM_BTN.y)
	if OS.get_environment("RIFTGATE_TUNE") == "1":
		# The map's live knobs, a development tool; the player's knobs are in the menu.
		var tune_btn := HudButton.new("TUNE", _toggle_tuner)
		_place(tune_btn, Vector2(mid.get_center().x - 42.0, mid.position.y + 13.0), Vector2(84, 34))
	else:
		var ticker := MusicTicker.new()
		ticker.centred = true
		_place(ticker, Vector2(mid.position.x, mid.get_center().y - 10.0), Vector2(mid.size.x, 20))

	# The strip between the map and the log carries the orders board while no readout is
	# held (Ryan, 28 September); the readout, when held, sits over it.
	_board = OrdersBoard.new()
	_board.battle = battle
	_board.walks = func() -> Dictionary: return _map.walks
	_board.playing = _map.is_playing
	_board.covered = func() -> bool: return _details != null and _details.visible
	_place(_board, Vector2(12.0, STRIP_Y + 6.0), Vector2(W - 24.0, STRIP_H - 12.0))
	# The log is off the screen (Ryan, 29 September: only for debugging; the board took its
	# strip): the LOG button at the board's corner opens every event full screen.
	var log_btn := HudButton.new("LOG", _toggle_log_full)
	log_btn.mono = true
	log_btn.font_size = 10
	log_btn.slant_px = 6.0
	log_btn.hit_pad = Vector2(8.0, 8.0)
	_place(log_btn, Vector2(W - 12.0 - 60.0, STRIP_Y + 8.0), Vector2(52.0, 18.0))

	# The readout lives in one place, docked over the bottom of the map (thumbs, not a
	# mouse: Ryan, 21 September), and a tap on it dismisses it.
	_details = HudPanel.new(DETAILS_PAD)
	_details.mouse_filter = Control.MOUSE_FILTER_STOP
	_details.visible = false
	_details.custom_minimum_size = Vector2(W - 24.0, STRIP_H - 12.0)   # fills its strip (Ryan, 29 September: short, it looked odd)
	_details.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_dismiss_readout()
			_details.accept_event())
	add_child(_details)
	_details_entry = EntryReadout.new()
	_details_entry.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_details.add_child(_details_entry)
	_build_log_full()
	# One scan bar over the whole screen, on the top layer: it crosses the map and the
	# controls alike, and whatever geometry lies under it lights (Ryan, 21 September).
	_formation = FormationBox.new()
	_formation.foe_tapped.connect(_on_formation_foe)
	add_child(_formation)
	_codex = CodexBox.new()
	add_child(_codex)
	_scan = ScanBar.new()
	_scan.map = _map
	_scan.map_y = MAP_Y
	_place(_scan, Vector2.ZERO, Vector2(W, H))

	_build_confirm()
	_build_outcome()
	if _menu != null:
		_menu.move_to_front()


var _confirm_shade: Control
var _confirm: HudPanel
var _confirm_text: Label
var _confirm_action := Callable()


## The question END TURN asks while a machine can still act: the fight's confirm (the skirmish
## screen's, over unspent dice), a panel over a shade, NO and YES; a tap on the shade is NO.
func _build_confirm() -> void:
	_confirm_action = Callable()   # a rebuild (a colour change) drops a question left open
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	_confirm_shade = shade
	_confirm_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_shade.visible = false
	_confirm_shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_hide_confirm())
	add_child(_confirm_shade)
	_confirm = HudPanel.new(22.0)
	_confirm.custom_minimum_size = Vector2(520, 0)
	_confirm.visible = false
	_place(_confirm, Vector2(100, H * 0.5 - 90.0), Vector2(520, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	_confirm.add_child(v)
	_confirm_text = Hud.label("", 20, Palette.INK)
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_confirm_text.custom_minimum_size = Vector2(470, 0)
	v.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var no := HudButton.new("NO", _hide_confirm)
	no.sound = "ui_back"
	no.custom_minimum_size = Vector2(0, 54)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no)
	var yes := HudButton.new("YES", _confirm_yes)
	yes.sound = "confirm"
	yes.filled = true
	yes.custom_minimum_size = Vector2(0, 54)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(yes)


func _ask(text: String, on_yes: Callable) -> void:
	_confirm_text.text = text
	_confirm_action = on_yes
	_confirm_shade.visible = true
	_confirm.visible = true
	_confirm.reset_size()


func _hide_confirm() -> void:
	_confirm.visible = false
	_confirm_shade.visible = false
	_confirm_action = Callable()


func _confirm_yes() -> void:
	var action := _confirm_action
	_hide_confirm()
	if action.is_valid():
		action.call()


func _build_outcome() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.72)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)
	var oc := CenterContainer.new()
	oc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(oc)
	var op := HudPanel.new(28.0)
	oc.add_child(op)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 14)
	op.add_child(ov)
	_overlay_title = Hud.label("", 44, Palette.HUD, Hud.display_bold())
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(_overlay_title)
	_overlay_text = Hud.label("", 18, Palette.MUTED)
	_overlay_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_overlay_text.custom_minimum_size = Vector2(420, 0)
	ov.add_child(_overlay_text)
	var back := HudButton.new("BACK", func() -> void: back_requested.emit())
	back.sound = "ui_back"
	back.custom_minimum_size = Vector2(0, 54)
	ov.add_child(back)


func _place(c: Control, pos: Vector2, sz: Vector2) -> void:
	c.position = pos
	c.size = sz
	add_child(c)


func _tag(text: String, size_px: int, mono: bool) -> HudButton:
	var t := HudButton.new(text)
	t.filled = true
	t.mono = mono
	t.font_size = size_px
	t.slant_px = 8.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# ---------------------------------------------------------------- refresh

## RIFTGATE_PEAK_DEBUG=1: Rift Pressure peaks every enemy turn, so the tears' openings and the
## mouths' sends can be judged running within a few turns (the pacing session, 30 October;
## placeholders all).
static var PEAK_DEBUG := OS.get_environment("RIFTGATE_PEAK_DEBUG") == "1"
## RIFTGATE_ROUND_DEBUG=1: the enemy's turn's view plays over and over while the map is at rest,
## every few seconds, staged from what stands: the glide out to the whole field under the round's
## number, the seam growing a round's worth from where it stands (and back, as each ends), then a
## strike on the wall, each mouth's nearest packs bursting in again, the newest tear opening again,
## a hunt and a catch declared, each in its turn at ENEMY PACE, and the glide home; so its pace, the
## banner, the bands and the ring on the seam's edge are judged running without ending a turn.
## Nothing in the battle moves (the gauges fall and fill for the show and come back).
static var ROUND_DEBUG := OS.get_environment("RIFTGATE_ROUND_DEBUG") == "1"
const ROUND_DEBUG_EVERY := 2.5   # seconds at rest between two plays
var _round_debug_t := 0.0


func _process(delta: float) -> void:
	if battle == null or _map == null or _skirmish != null:
		return
	_declare_locks_waiting()
	if not ROUND_DEBUG:
		return
	if battle.state != Battle.State.PLAN or _map.is_blocking() or _band_up() or (_menu != null and _menu.visible):
		_round_debug_t = 0.0
		return
	_round_debug_t += delta
	if _round_debug_t >= ROUND_DEBUG_EVERY:
		_round_debug_t = 0.0
		_play_debug_turn()


## The debug switch's turn (ROUND_DEBUG), staged from the field as it stands.
func _play_debug_turn() -> void:
	var f := battle.field
	var packs: Array = f.packs().filter(func(u: Unit) -> bool: return not u.is_boss)
	var events: Array = []
	var wall: Array = f.map.gate_hexes + f.map.wall_hexes
	if not packs.is_empty() and not wall.is_empty():
		var near_wall: Unit = packs[0]
		var at: Vector2i = wall[0]
		for sq in packs:
			for h in wall:
				if Hex.distance(h, (sq as Unit).pos) < Hex.distance(at, near_wall.pos):
					near_wall = sq
					at = h
		events.append({"kind": "strike", "id": near_wall.id, "hit": Battlefield.strike_of(near_wall), "at": at, "from": near_wall.pos})
	var used := {}
	var mouths: Array = [f.map.rift]
	for t in f.tears:
		mouths.append(t["pos"])
	for mouth in mouths:
		var sent: Array = []
		for sq in packs:
			if sent.size() < 2 and not used.has((sq as Unit).id) and Hex.distance((sq as Unit).pos, mouth) <= 3:
				sent.append(sq)
				used[(sq as Unit).id] = true
		if not sent.is_empty():
			events.append({"kind": "spawn", "mouth": mouth, "packs": sent})
	_map.hold_peak()
	if not f.tears.is_empty():
		_map.tears_shown = f.tears.size() - 1
		events.append({"kind": "tear", "index": f.tears.size() - 1})
	var machines := battle.mechs()
	if not packs.is_empty() and not machines.is_empty():
		var hunter: Unit = packs[packs.size() - 1]
		events.append({"kind": "hunt", "hunter": hunter, "prey": machines[0]})
		events.append({"kind": "catch", "hunter": hunter, "prey": machines[0]})
	for ev in events:
		if str(ev["kind"]) == "spawn":
			for sq in ev["packs"]:
				_map.hold_spawn(sq)
	_top.hold()
	_strikes_shown = 0
	_contact_said = false
	_map.play_turn([], events, _show_round, _declare, func() -> void:
		_top.release()
		_refresh(), float(f.phase) + 1.0)
	_refresh()


## The screen read off the battle again. `replan` false for a tap that moved nothing (a machine
## taken in hand or let go with nothing planned, a hex asked about): the packs' walks stand as they
## were planned, unless anything they are read from has changed since (_walks_from).
func _refresh(replan: bool = true) -> void:
	var f := battle.field
	var planning := battle.state == Battle.State.PLAN
	var playing := _map.is_blocking()   # a machine's own move plays under the player's hands (BattleMapView.is_blocking)
	_top.queue_redraw()   # the gate, the rift's spawn and the Fractures, read off the battle
	# Every pack's walk on the enemy's turn, from where the machines stand now. Planned again for
	# every tap, they held the frame a machine was taken in hand or let go in for about 40 ms on the
	# desk (4 December), likely most of the Pixel's 115.
	var from := _walks_from() if planning and not playing else []
	if replan or from.is_empty() or from != _walks_planned_from:
		_map.walks = f.plan_walks() if not from.is_empty() else {}
		_walks_planned_from = from
	_map.forced = battle.forced if planning else []
	_map.orders = battle.orders if planning else {}
	# The plan as it stands; while it plays the map keeps where it has each machine.
	if not playing:
		_map.plans = battle.plan_pieces() if planning else []
		_map.shown = battle.shown_positions() if planning else {}
	# The fight's marks stay through ENGAGE's own moves (Ryan, 24 November: the engage pulse
	# "shouldn't disappear during a move animation"); the enemy's turn still hides them until it
	# has played, so a catch shows once its hunter has arrived.
	_map.fights_through = _engaging
	_map.attack = _fight_preview() if planning and (not playing or _engaging) else {}
	_map.route_drawing = planning and not playing
	# The rift's shell over the seven beside it: a plate cracked for each Fracture earned, burst at
	# the Rupture (BattleMapView.set_shell).
	_map.set_shell(battle.fractures, battle.is_sealed(), battle.thresholds.size())
	_map.queue_redraw()
	_refresh_log()
	# The one button (Ryan, 22 November): EXECUTE while a machine is in hand, lit while it has
	# waypoints or an order to play and dim otherwise, and while the move it took plays; with none
	# in hand, ENGAGE while a fight is ready (a catch, or a machine ordered onto a pack), else END
	# TURN.
	var fight := battle.next_fight() if planning else {}
	var waiting: Array = battle.fights_waiting() if planning else []
	_map.queue = waiting
	var held: Unit = _map.selected if planning else null
	if held != null:
		_resolve_btn.text = "EXECUTE"
	elif not fight.is_empty():
		# One button for the queue (the long wall brief 7.4): it says how many fights wait, the
		# next first; no dialog on a split, nothing about staying grouped.
		_resolve_btn.text = "ENGAGE" if waiting.size() <= 1 else "ENGAGE 1 OF %d" % waiting.size()
	else:
		_resolve_btn.text = "END TURN"
	_resolve_btn.queue_redraw()
	_resolve_btn.set_enabled(planning and not playing and (held == null or battle.pending(held)))
	if waiting.is_empty() or not planning:
		_queue_pulse = false
	_resolve_btn.set_pulse(planning and not playing and held == null and (battle.nothing_left() or _queue_pulse))   # every machine done, or back from a fight with more waiting: the button is next
	_clear_btn.set_enabled(planning and not playing and battle.can_undo())


var _walks_planned_from: Array = []   # what the map's walks were planned from (_walks_from); empty while none are shown

## What the packs' walks are read from, as far as anything between two taps could have moved it:
## the turn, the undo, the wrecks and caches, and where every unit stands, how hurt, how it walks
## and what it hunts. A tap that moves nothing changes none of it; the rest replan regardless.
func _walks_from() -> Array:
	var f := battle.field
	var out: Array = [battle.state, f.phase, battle.history.size(), f.wrecks.size(), f.caches.size()]
	for u in f.units:
		out.append_array([u.id, u.pos, u.hull, u.behaviour, u.prey, u.goal_col, u.base.get("move", 0)])
	return out


func _refresh_log() -> void:
	if _log_full_text == null:
		return
	var lines: Array[String] = battle.field.log
	var out := ""
	if lines.is_empty():
		out = "[color=#%s]%s[/color]" % [Color(Palette.HUD, 0.45).to_html(true), Templates.say("hud.log_empty", {"turn": battle.field.phase + 1, "packs": battle.field.packs().size()})]
	for line in lines:
		out += "[color=#%s]> %s[/color]\n" % [Color(Palette.HUD, 1.0).to_html(true), line]
	_log_full_text.text = out


var _log_full: Control = null
var _log_full_text: RichTextLabel = null
var _log_full_scroll: ScrollContainer = null

## Every event of the battle, full screen, from the board's LOG button; a tap outside or
## CLOSE puts it away (the skirmish's log has the same shape).
func _build_log_full() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.visible = false
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_toggle_log_full())
	add_child(shade)
	_log_full = shade
	var panel := HudPanel.new(18.0)
	panel.position = Vector2(16, 40)
	panel.size = Vector2(W - 32, H - 80)
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := _tag(Templates.say("hud.log_every"), 12, true)
	head.custom_minimum_size = Vector2(220, 26)
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(head)
	_log_full_scroll = ScrollContainer.new()
	_log_full_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log_full_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_log_full_scroll)
	_log_full_text = RichTextLabel.new()
	_log_full_text.bbcode_enabled = true
	_log_full_text.fit_content = true
	_log_full_text.scroll_active = false
	_log_full_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_full_text.add_theme_font_override("normal_font", Hud.mono())
	_log_full_text.add_theme_font_size_override("normal_font_size", 16)
	_log_full_text.add_theme_color_override("default_color", Palette.HUD)
	_log_full_scroll.add_child(_log_full_text)
	var close := HudButton.new("CLOSE", _toggle_log_full)
	close.sound = "ui_back"
	close.custom_minimum_size = Vector2(0, 52)
	col.add_child(close)


func _toggle_log_full() -> void:
	if _log_full == null:
		return
	_log_full.visible = not _log_full.visible
	if _log_full.visible:
		_refresh_log()
		await get_tree().process_frame
		if _log_full_scroll != null:
			_log_full_scroll.scroll_vertical = int(_log_full_scroll.get_v_scroll_bar().max_value)


func _select(u: Unit) -> void:
	_queue_pulse = false   # the player is doing something else: the queue waits quietly
	_map.selected = u
	# Its reach from its latest waypoint with the move it has left (Ryan, 22 November: "If points
	# remain, re-draw reachable hexes from the waypoint"), and the packs it could be ordered onto.
	_map.destinations = battle.destinations_for(u) if u != null else {}
	_map.threat = battle.threat_for(u) if u != null else {}
	_map.may_fight = battle.can_order   # the packs lit are the ones the engine lets it be ordered onto now


# ---------------------------------------------------------------- gestures

## A select's and a deselect's sounds on the map, turned down (Ryan, 10 November: "Select and
## deselect on the map need to be quieter"): taps that only look, never the sounds of a thing
## done (a move planned, an order given, a refusal).
const MAP_TAP_DB := -10.0

## The map's taps (Ryan, 22 November). Nothing in hand: a tap on a machine takes it in hand, on a
## pack shows its fight, on the ground says what it is. A machine in hand: a lit hex lays a
## waypoint there and the reach is drawn again from it with the move left; a pack it can reach is
## pathed to and ordered onto, as one step; its latest waypoint, or the pack it is ordered onto,
## executes its move at once; an earlier waypoint takes back every step after it; another machine
## cancels the plan in hand and takes that one; anything else (the machine itself, a hex or a pack
## out of its reach) cancels the plan, its steps off the undo, and lets it go.
func _on_hex_tapped(h: Vector2i) -> void:
	if battle.state != Battle.State.PLAN or _map.is_blocking():
		return
	_details.visible = false
	var u := _map.unit_at_shown(h)
	var sel: Unit = _map.selected
	# A second tap on what is selected unselects it (Ryan, 29 September): a hex asked about, a
	# pack looked at. The gate and the rift are no selection (Ryan, 9 November: "The rift and wall
	# no longer need to show their bars, nor be selectable"): a tap there lets go of what was held,
	# as any structure's does, and their numbers are the top bar's.
	var was_inspected := _map.inspected == h
	_map.inspected = Battlefield.NO_HEX
	if sel != null:
		_tap_in_hand(sel, h, u)
		return
	if was_inspected:
		_select(null)
		Sound.play("ui_back", MAP_TAP_DB)
		_refresh(false)
		return
	if u != null and u.is_player() and not u.is_static():
		_select(u)
		_read_unit(u)   # its shield, hull, move and actions, in the readout
		Sound.play("map_select", MAP_TAP_DB)
	elif u != null and u.is_enemy():
		# Nothing in hand: the pack's fight is shown, who would join and who is ordered in
		# (_inspected_pack reads it off the inspected hex).
		_map.inspected = h
		_read_unit(u)
		Sound.play("map_select", MAP_TAP_DB)
	elif u == null and battle.field.map.has(h) and not battle.field.map.is_structure(h):
		# Nothing to move: the tap asks what the ground is (Ryan, 21 September), and what lies on
		# it (a cache: its kind and its likely contents, never the contents; the bible's loot row;
		# a wreck: whose it was and that it holds the hex, selectable as a cache is, Ryan, 2 December).
		_map.inspected = h   # the hex lit, so what was tapped is plain (Ryan, 29 September)
		var cache := battle.field.cache_at(h)
		var wreck := battle.field.wreck_at(h)
		var lines: Array = cache_lines(cache) if not cache.is_empty() else []
		if wreck != null:
			lines.append_array(wreck_lines(wreck))
		lines.append_array(ground_lines(battle.field.map.terrain[h], battle.field.map.ground_id(h)))
		_show_details(_with_hex(lines, h))
		Sound.play("map_select", MAP_TAP_DB)
	_refresh(false)   # nothing in hand, so nothing moved


## A tap with a machine in hand (_on_hex_tapped).
func _tap_in_hand(sel: Unit, h: Vector2i, u: Unit) -> void:
	var wps := battle.waypoints(sel)
	var k := wps.rfind(h)
	if k == wps.size() - 1 and k >= 0:
		_execute_unit(sel)
		return
	if k >= 0:
		battle.back_to_waypoint(sel, k + 1)
		Sound.play("ui_back", MAP_TAP_DB)
		_select(sel)
		_refresh()
		_autosave()
		return
	if u != null and u.is_enemy():
		if battle.order_of(sel) == u:
			if battle.pending(sel):
				_execute_unit(sel)
			else:
				_let_go(sel)   # its move has played onto it already: nothing more to give
			return
		_order_attack(sel, u, [])
		return
	if u == null and _map.destinations.has(h) and not battle.move_to(sel, h).is_empty():
		_planned(sel)
		return
	if u != null and u != sel and u.is_player() and not u.is_static():
		# Another machine: the plan in hand is cancelled and that one comes into hand (Ryan, 22
		# November, asked: "Cancel it, select new").
		var had := battle.cancel(sel)
		_select(u)
		_read_unit(u)
		Sound.play("map_select", MAP_TAP_DB)
		_refresh(had)
		_autosave()
		return
	_let_go(sel)


## The machine in hand let go: its plan in hand cancelled, every step of it off the undo (Ryan,
## 22 November: "If at any point the order is cancelled ... anything queued to undo by that order
## is removed"). A move that has played is UNDO's alone to take back.
func _let_go(sel: Unit) -> void:
	var had := battle.cancel(sel)
	_select(null)
	Sound.play("ui_back", MAP_TAP_DB)
	_refresh(had)   # with nothing planned, nothing moved
	if had:
		_autosave()


var _draft_unit: Unit = null   # the machine whose route is being drawn by hand
var _drag_target: Unit = null  # the pack under the finger as the route is drawn: an attack on release


## A route drawn by hand (Ryan, 25 September): drag from a machine through the hexes it
## should walk. The tap takes the cheapest route; the drag says which way round. Each hex
## the finger reaches extends the draft along the cheapest continuation that fits the move
## left, a hex already on it cuts back to there, and letting go walks it. Letting go over a
## pack orders the machine onto it from the draft's end (bible section 5; Abalon's drag onto
## an enemy), or from the farthest hex in range when nothing was drawn.
func _on_route_drag_started(u: Unit) -> void:
	if battle.state != Battle.State.PLAN or _map.is_blocking() or battle.actions_left(u) <= 0:
		return
	if battle.pending(u):
		return   # a route is drawn for a first leg alone: a machine with waypoints lays its next by a tap
	var sel: Unit = _map.selected
	if sel != null and sel != u:
		battle.cancel(sel)   # another machine taken: the plan in hand goes, as a tap on it does
	_details.visible = false
	_select(u)   # its destinations light while the finger draws
	_draft_unit = u
	_drag_target = null
	_map.draft = []
	Sound.play("map_select", MAP_TAP_DB)


func _on_route_drag_to(h: Vector2i) -> void:
	if _draft_unit == null:
		return
	var over := battle.field.unit_at(h)
	var target: Unit = over if over != null and over.is_enemy() else null
	if target != _drag_target:
		_drag_target = target
		if target != null:
			Sound.play("ui_tap", -6.0)
		_refresh()
	if target != null:
		return   # the finger is on a pack: the draft stands, the fight it would join shows
	if not battle.can_move(_draft_unit):
		return
	_map.draft = battle.draft_step(_draft_unit, _map.draft, h)
	_map.draft_land = battle.draft_landing(_draft_unit, _map.draft)   # a carrier's block at the end, marked where it does not fit
	_map.queue_redraw()   # silent while it grows (the console's rule: no clicky ticks with no story)


func _on_route_drag_ended(commit: bool) -> void:
	var u := _draft_unit
	var draft: Array = _map.draft
	var target := _drag_target
	_draft_unit = null
	_drag_target = null
	_map.draft = []
	_map.draft_land = {}
	if u == null:
		_refresh()
		return
	if commit and target != null:
		_order_attack(u, target, draft)
		return
	if commit and not draft.is_empty():
		if battle.move_along(u, draft):
			_planned(u)
			return
		_refuse()
	_select(u)
	_refresh()


## A move refused: the refusal, and Jenny now and then.
func _refuse() -> void:
	Sound.play("refuse")
	Sound.say("refuse")


## A unit tapped: its readout (a machine's with its model, a pack's with its formation).
func _read_unit(u: Unit) -> void:
	_show_details(_with_model(mech_lines(u), u) if u.is_player() else pack_lines(u))   # a pack's picture is its formation


## The hex the readout is about, drawn at the readout's right (Ryan, 2 December: "could we put an
## image of the selected hex, small, an approximation or generic representation even, in the info
## panel?"; 4 December: "can be much bigger"): the hex as the map shows it, a still of its pixels
## (BattleMapView.tile_still; 5 December: "show that tile exactly as it is"); headless, its ground
## in the map's colour for it, and what stands on it: a wreck's machine dimmed, or a cache's token with its tier's chest over it, as the
## map stands them ("For caches, can we show either the exact model/sprite on the hex as it looks on
## the map?"; EntryReadout, `hex`). A machine's picture is its model (_with_model) and a pack's its
## formation (pack_lines); either on a hex stands where the machines draw flat.
func hex_picture(h: Vector2i) -> Dictionary:
	var f := battle.field
	var t := int(f.map.terrain.get(h, BattleMap.Terrain.PLAIN))
	var out := {"ground": BattleMapView.TERRAIN.get(t, Palette.BG), "picture": null, "dim": false, "chest": 0,
		"tile": _map.tile_still(h)}
	var u := f.unit_at(h)
	var wreck := f.wreck_at(h)
	var cache := f.cache_at(h)
	if u != null:
		out["picture"] = _map.portrait_of(u) if u.is_player() else BattleMapView.foe_picture(u)
	elif wreck != null:
		out["picture"] = _map.portrait_of(wreck)
		out["dim"] = true
	elif not cache.is_empty():
		out["picture"] = Sprites.map_cache(Battlefield.cache_kind(cache))
		out["chest"] = int(cache.get("tier", 1))
	return out


## The readout's lines with the hex's picture on their title.
func _with_hex(lines: Array, h: Vector2i) -> Array:
	for l in lines:
		if str(l.get("style", "")) == "title":
			l["hex"] = hex_picture(h)
			break
	return lines


## A machine's readout lines with its model on their title, the codex's model (Ryan, 4 December:
## "For Frames, instead of the hex with them on it, can we show the rotating model from the
## codex?"; EntryReadout, `model`), held still facing out (5 December: "Never turn models on the
## map, the codex is the only place it needs to"); its hex where the machines draw flat
## (MechView3D.look_setting).
func _with_model(lines: Array, u: Unit) -> Array:
	if MechView3D.look_setting().is_empty() or not MechView3D.has_model(u.chassis_id):
		return _with_hex(lines, u.pos)
	var db := ContentDB.load_default()
	for l in lines:
		if str(l.get("style", "")) == "title":
			l["model"] = {"key": "%d|%s" % [u.id, u.chassis_id], "chassis": u.chassis_id, "maker": db.maker_of(u.chassis_id),
				"paint": u.paint, "plan": MechView3D.plan_for(u, db)}
			break
	return lines


## A machine's readout on the map (Ryan, 26 October: the map's readouts looked like blocks of
## text; they read as the fight's holds do): its name, its hull as a gauge with its numbers (no
## shield: the shield is the fight's, full as every fight opens, the long wall brief 7.5), a
## maximum anything moved coloured with its arrow, its move as the codex has it (the base, the
## change beside it) and its actions left.
func mech_lines(u: Unit) -> Array:
	var out: Array = [_title(u.display_name)]
	out.append(EntryReadout.bar_line(Templates.say("map.hull"), u.hull, u.hull_max, int(u.base["hull"]), Palette.HULL))
	var n := Battlefield.actions_for(u)
	out.append(EntryReadout.parts_line("effect", [EntryReadout.word(Templates.say("map.move_word"))] + ContentDB.stat_parts(int(u.base["move"]), u.movespeed)
		+ [EntryReadout.word("·"), EntryReadout.word(Templates.say("map.actions", {"left": battle.actions_left(u), "n": n}))]))
	return out


## A pack's readout (Ryan, 4 December: "NAME . threat_pips / move: 2 / Wall damage: 15 / Target:
## Wall / Estimated time to target: 3 turns. And then to the right, we can show a preview of the
## formation, using the map sprites"): its name with its threat's pips beside it, its move, what it
## strikes the wall for while the wall is its target, its target, and when it gets there; its
## formation at the right in the map's tokens, so no line names its members (23 November: no count
## either) and none its size ("Omit Massive from the boss, its redundant - as is Massive on a
## formation"). The boss's: its name as the boss with its pips, its holding the rift, and its
## formation.
func pack_lines(u: Unit) -> Array:
	var title := _title(u.display_name, Templates.say("map.boss") if u.is_boss else "")
	title["pips"] = u.squad   # clamped once, as content loads it
	title["elite"] = u.is_elite()   # an elite's one chevron of its own (Hud.threat_pips)
	title["formation"] = FormationBox.cells_of(u, battle.columns)
	var lines: Array = [title]
	if u.is_boss:
		lines.append(_behaviour_line(u))
		return lines
	# A winged pack crosses water and crags as a flyer does: its move says so.
	lines.append(_readout(Templates.say("map.move_winged" if u.traits.has("winged") else "map.move", {"n": u.movespeed})))
	var w: Battlefield.Walk = _map.walks.get(u.id, null) if _map != null else null
	if bound_for_wall(u, w):
		# What leaving it alone costs: its strike at the wall, by its threat rating and what a fight
		# has left of it (Battlefield.strike_of; Ryan, 10 November).
		lines.append(_readout(Templates.say("map.wall_damage", {"n": Battlefield.strike_of(u)})))
		lines.append(_readout(Templates.say("map.target_wall")))
	else:
		lines.append(_behaviour_line(u))
	var when := _way_line(u, w)
	if not when.is_empty():
		lines.append(when)
	return lines


## Whether a pack's target is the wall: a pusher's always, and a hunter's while it has no machine
## to come for and walks for the wall as a pusher does (docs/rules.md, Hunters); its walk `w`.
static func bound_for_wall(u: Unit, w: Battlefield.Walk) -> bool:
	if u.is_boss:
		return false
	if u.behaviour != "hunt":
		return true
	return u.prey == 0 and w != null and w.prey == 0 and (w.strikes or not w.route.is_empty())


## What a hunter is doing (the two behaviours, bible section 5): its prey, the label in bold as a
## chip's name is, its aim beside it; the boss's seal. A pack bound for the wall says so in
## pack_lines.
func _behaviour_line(u: Unit) -> Dictionary:
	if u.is_boss:
		if u.sealed:
			return _readout(Templates.say("map.sealed"))
		return _readout(Templates.say("map.holds"))
	var prey := battle.field.unit_by_id(u.prey)
	# Its aim beside its prey, the skirmish aim's measure (Ryan, 28 November: "Strongest and
	# weakest don't really convey healthiness"): the sturdiest and the flimsiest by Shield and Hull.
	var caveat := Templates.say("hunt." + u.hunts) if Templates.has("hunt." + u.hunts) else u.hunts
	return _readout(Templates.say("map.target_prey", {"prey": prey.display_name, "aim": caveat}) if prey != null else Templates.say("map.target_none", {"aim": caveat}))


## When a pack gets where its whole way goes, as the field stands (the map draws the way, its
## turns numbered, while it is tapped): a pusher at the wall, a hunter catching what it comes for;
## {} for a pack going nowhere, or already there.
func _way_line(u: Unit, w: Battlefield.Walk) -> Dictionary:
	if w == null or w.route.is_empty():
		return {}
	var turns := battle.field.turns_of(u, w)
	if w.prey != 0:
		var prey := battle.field.unit_by_id(w.prey)
		if not battle.field.catches_at(u, w.route[w.route.size() - 1], prey):
			# past any walk: as near as it gets
			return _readout(Templates.say("map.closest_now") if turns == 1 else Templates.say("map.closest", {"n": turns}))
	return _readout(Templates.say("map.contact") if turns == 1 else Templates.say("map.eta", {"n": turns}))


## A readout's first line: the name, and beside it what kind of thing it is where that says
## something (the boss, the gate, the ground).
static func _title(name: String, kind: String = "") -> Dictionary:
	return {"style": "title", "text": name.to_upper(), "type": kind, "parts": [], "place": ""}


## A line of plain words.
static func _words(list: Array) -> Dictionary:
	var parts: Array = []
	for t in list:
		parts.append(EntryReadout.word(str(t)))
	return EntryReadout.parts_line("effect", parts)


## A readout's line from its template: the label before its first colon bold, as a chip's name
## is, then its value; a line with no label is plain words.
static func _readout(text: String) -> Dictionary:
	var cut := text.find(": ")
	if cut < 0:
		return _words([text])
	return _said(text.substr(0, cut + 1), text.substr(cut + 2))


## A line whose first words are bold, as a chip's name is: what it is, then what it says.
static func _said(head: String, rest: String) -> Dictionary:
	return EntryReadout.parts_line("effect", [{"text": head, "trend": 0, "gain": false, "bold": true}, EntryReadout.word(rest)])


## The ground's readout (Ryan, 21 September: a tap asks what the ground is): its name (a wall
## by what it is, Ryan, 29 October: crags, mesas, towers or cliffs; `word`, the map's ground_id),
## then a line for each crossing the table gives it, read from the table so it never disagrees
## with the rule (Ryan, 28 October: a step a hex, water waded at two, walls the flyer's), said by
## what a hex costs in plain words (4 December: "The whole cross/wade/wall in the info panel is
## silly. That can be cleaned up and simplified with more standard words"), the ways under each
## by their shown names and the packs beside them, a winged pack named apart where its crossing
## differs.
static func ground_lines(t: int, word: String = "") -> Array:
	var db := ContentDB.load_default()
	var id := word
	if id.is_empty():
		id = str(BattleMap.WALL_LOOKS[0]) if t == BattleMap.Terrain.MOUNTAIN else str(BattleMap.TERRAIN_NAMES.get(t, "plain"))
	var out: Array = [_title(db.term_name(id), Templates.say("map.ground"))]
	# One line a crossing, the Frames' ways and the packs' together (Ryan, 1 December: "Just unify
	# into one for both packs and frames"), the cheapest first: a step, a wade, a wall.
	var by_word := {"wade": [], "cross": [], "wall": []}
	for pair in BattleMap.ground_ways(t):
		var names: Array = by_word[str(pair[0])]
		if str(pair[0]) == "cross" and (pair[1] as Array).size() == BattleMap.WAYS.size():
			names.append(Templates.say("map.every_frame"))
			continue
		for way in pair[1]:
			names.append(str(db.vocabulary.get(way, {}).get("name", EntryReadout.capital(way))))
	var packs := BattleMap.crossing_of(t, [])
	var winged := BattleMap.crossing_of(t, ["winged"])
	(by_word[packs] as Array).append(Templates.say("map.packs"))
	if winged != packs:
		(by_word[winged] as Array).append(Templates.say("map.winged_packs"))
	var cost := {"cross": BattleMap.STEP, "wade": BattleMap.WADE}   # what a hex of it takes of a move
	for crossing in ["cross", "wade", "wall"]:
		if not (by_word[crossing] as Array).is_empty():
			var ways := ", ".join(PackedStringArray(by_word[crossing]))
			out.append(_readout(Templates.say("map.ground_wall", {"ways": ways}) if crossing == "wall" else Templates.say("map.ground_cost", {"n": cost[crossing], "ways": ways})))
	return out


## A cache's readout (the bible's loot row: "A tap shows its kind and likely contents, never the
## contents"): its kind and what such a kind holds, by its numbers.
static func cache_lines(c: Dictionary) -> Array:
	var db := ContentDB.load_default()
	var kind := Battlefield.cache_kind(c)
	var e: Dictionary = db.loot.get(kind, {})
	var out: Array = [_title(str(e.get("name", kind)), Templates.say("map.cache"))]
	var sv: Array = e.get("salvage", [0, 0])
	out.append(_readout(Templates.say("map.salvage", {"low": int(sv[0]), "high": int(sv[1])})))
	var n := int(e.get("components", 0))
	if n > 0:
		out.append(_readout(Templates.say("map.components", {"n": n})))
	var mod := float(e.get("module", 0.0))
	if mod > 0.0:
		out.append(_readout(Templates.say("map.module", {"n": roundi(mod * 100.0)})))
	if not str(e.get("codex", "")).is_empty():
		out.append(EntryReadout.text_line("effect", Templates.with_self(str(e["codex"]), {"self": Templates.say("self.none")})))
	return out   # how it is claimed goes unsaid (Ryan, 1 December: "remove")


## A tap on the readout dismisses it, and drops the selection and the hex looked at with it (Ryan,
## 29 September: the tap read as cancelling the unit, and the highlights staying read as a bug), so
## the fight marks of a pack looked at go too (_inspected_pack).
func _dismiss_readout() -> void:
	_details.visible = false
	_select(null)
	_map.inspected = Battlefield.NO_HEX
	_refresh()


## A wreck's readout (Ryan, 2 December: selectable "like how a cache is, where it still describes
## the hex"): the machine it was, and that it holds the hex (`docs/rules.md`, The battlefield: no
## unit ends a move or a walk on it, no tear opens on it).
static func wreck_lines(u: Unit) -> Array:
	return [_title(u.display_name, Templates.say("map.wreck")), _readout(Templates.say("map.wreck_holds"))]


# ---------------------------------------------------------------- the menu

var _menu: PauseMenu = null
var _built_hud := ""   # the HUD colour this screen was built with; a change rebuilds it
var _built_map := ""   # the switches the map was built with (_map_switches); a change in the skirmish's menu remakes it on the way back

func _open_menu() -> void:
	if _menu == null:
		_menu = PauseMenu.new()
		_menu.display_changed.connect(func(key: String, _value: Variant) -> void:
			if key == "aa_mode" or key == "map_view" or key == "map_look":
				MapOrient.apply_setting()
				_map.set_field(battle.field)   # the anti-aliasing, the map turned, or its look
				_refresh()
			_apply_display())
		_menu.hud_changed.connect(_rebuild)
		_menu.quit_requested.connect(func() -> void: quit_requested.emit())
		_menu.withdraw_requested.connect(_withdraw)
		add_child(_menu)
	_menu.withdrawable = withdrawable and battle.can_withdraw()
	_menu.move_to_front()
	_menu.open()


## Escape and the phone's own back: what is open to read shuts, else the menu opens (Ryan, 22
## December: "should open the menu, not quit"). A fight takes its own, and the handover into one none.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _skirmish != null:
		return
	if _codex.is_open():
		_codex._go_back()
	elif _log_full != null and _log_full.visible:
		_toggle_log_full()
	else:
		_open_menu()


## WITHDRAW, from the menu: the battle conceded, and back to the run, which takes it.
func _withdraw() -> void:
	if battle.withdraw():
		_autosave()
		back_requested.emit()


## The player's display knobs onto the map: the compositor's uniforms, the scene's glow,
## the scan bar, and the pace of moves.
func _apply_display() -> void:
	var d := Settings.display
	_map.tune("brightness", float(d["brightness"]))
	_map.tune("flicker", 1.0 if bool(d["glitch"]) else 0.0)
	_map.sweep_on = bool(d["scan"])   # off: the bar stays hidden and the traces rest as ink
	BattleMapView.pace = float(d["pace"])
	BattleMapView.enemy_pace = float(d["enemy_pace"])
	_built_hud = Settings.hud
	_built_map = _map_switches()


## What the map is built with that a settings switch changes: the AA mode, the map's view and its look.
func _map_switches() -> String:
	return str([Hud.aa_mode(), Settings.display.get("map_view", "wall_left"), Settings.map_look()])


## A colour change rebuilds the screen from the battle (the skirmish, if one is open,
## rebuilds itself and this screen catches up when it returns).
func _rebuild() -> void:
	if _skirmish != null:
		return
	_build()
	_refresh()


func _toggle_tuner() -> void:
	if _tuner == null:
		_tuner = MapTuner.new(_map)
		add_child(_tuner)
		_tuner.position = Vector2(W - 380.0, MAP_Y + 12.0)
	else:
		_tuner.visible = not _tuner.visible


## Hold a unit for what it is (Ryan, 22 September: the player needs that on the map as much as in
## the fight; a hold in place of a double-tap since 5 December): a machine's codex, its own; a pack's formation or the boss's, the grid its
## fight deals, a foe in it its own codex (23 November); a cache's codex.
func _on_hex_held(h: Vector2i) -> void:
	if battle.state == Battle.State.DONE:
		return
	var u := _map.unit_at_shown(h)
	if u == null:
		# A cache has its codex (Ryan, 23 November: "Should be able to double-tap a cache on the map
		# and open a codex entry for it", a hold since 5 December); the gate and the rift carry none
		# (9 November: not selectable).
		var cache := battle.field.cache_at(h)
		if not cache.is_empty():
			_codex.move_to_front()
			_codex.open(cache_codex(cache))
		return
	if u.is_enemy():
		# A pack shows its formation (the same day: "When double tapping a pack, it should show the
		# formation. Double tapping a unit in the formation opens it's codex entry"), and the boss
		# its fight's in place of a line naming its escort (Ryan, 1 December: "I don't think the boss
		# needs an escort line - can't we just open its formation like any pack?").
		var entry := codex_entry_for(u)
		_formation.move_to_front()
		_formation.open(str(entry.get("title", u.display_name)), str(entry.get("subtitle", "")), FormationBox.cells_of(u, battle.columns))
		return
	_codex.move_to_front()
	_codex.open(codex_entry_for(u))


## A foe in an open formation tapped: its codex in the formation's place, one shade on the
## screen (Ryan, 23 November: the two plates' shades doubled), BACK returning to the formation.
func _on_formation_foe(fid: String) -> void:
	var db := ContentDB.load_default()
	if not db.foes.has(fid):
		return
	_formation.visible = false   # set aside as it stands, not closed: BACK shows it again
	var entry := db.codex_for_foe(db.make_foe(fid))
	entry["back"] = func() -> void:
		_formation.move_to_front()
		_formation.visible = true
	_codex.move_to_front()
	_codex.open(entry)


## A cache's codex: its kind's name, its tier, what such a kind holds by its numbers, its codex
## text (Ryan's to write; empty until he does), as the cache's readout says them (cache_lines).
static func cache_codex(c: Dictionary) -> Dictionary:
	var db := ContentDB.load_default()
	var t := int(c.get("tier", 1))
	var kind := Battlefield.cache_kind(c)
	var e: Dictionary = db.loot.get(kind, {})
	var sv: Array = e.get("salvage", [0, 0])
	var items: Array = [["salvage", "%d-%d" % [int(sv[0]), int(sv[1])]]]
	if int(e.get("components", 0)) > 0:
		items.append(["components", str(int(e["components"]))])
	if float(e.get("module", 0.0)) > 0.0:
		items.append(["module", "%d%%" % roundi(float(e["module"]) * 100.0)])
	return {"title": str(e.get("name", kind)), "subtitle": "CACHE // TIER %d" % t, "body": str(e.get("codex", "")), "stat_items": items, "faces": [], "current": -1}


static func codex_entry_for(u: Unit) -> Dictionary:
	var db := ContentDB.load_default()
	if u.is_player():
		var entry := db.codex_for_unit(u)
		entry["paint"] = u.paint
		return entry
	var fid := BattleMapView.foe_sprite_id(u)
	if not db.foes.has(fid):
		return {"title": u.display_name, "subtitle": str(u.faction).to_upper(), "body": ""}
	var entry := db.codex_for_foe(db.make_foe(fid))
	entry["title"] = u.display_name
	var kind_word := Templates.say("hud.codex_boss_sealed" if u.sealed else "hud.codex_boss") if u.is_boss else Templates.say("hud.codex_move", {"n": u.movespeed})
	entry["subtitle"] = Templates.say("hud.codex_subtitle", {"a": entry["subtitle"], "b": kind_word})
	if u.traits.has("winged"):
		entry["subtitle"] = Templates.say("hud.codex_subtitle", {"a": entry["subtitle"], "b": Templates.say("hud.codex_winged")})   # it crosses water and crags as a flyer does
	return entry


## The readout, docked over the strip under the map (thumbs, not a mouse): the held thing's
## lines at the panel's width. Lines taller than the strip grow it up over the map.
func _show_details(lines: Array) -> void:
	_details_entry.set_lines(lines, W - 24.0 - 2.0 * DETAILS_PAD)
	_details.visible = true
	var h := maxf(STRIP_H - 12.0, _details_entry.custom_minimum_size.y + 2.0 * DETAILS_PAD)
	_details.size = Vector2(W - 24.0, h)
	_details.position = Vector2(12.0, STRIP_Y + 6.0 + (STRIP_H - 12.0) - h)


# ---------------------------------------------------------------- the turn

## UNDO: the last move or order, whoever made it (Ryan, 25 October: "the undo stack is stored
## in order, and undos in order, always"), its machine back in hand while it can still move.
func _on_undo() -> void:
	if _map.is_blocking() or not battle.can_undo():
		return
	var u := battle.undo()
	if u != null:
		_map.stop_unit(u.id)   # a move still playing stops where the battle now has it (it plays under the player's hands)
	Sound.play("ui_back")
	_details.visible = false
	# The machine the step was about comes into hand while it has a plan left to take back, and is
	# let go once it has none (Ryan, 22 November: "Undo automatically selects the unit it is
	# currently undoing").
	_select(u if u != null and battle.pending(u) else null)
	_refresh()
	_autosave()


## A waypoint laid (the battle already has the machine at its route's end): the route shows from
## where it stands, and the machine stays in hand, its reach drawn again from the waypoint, until
## its move is executed or cancelled.
func _planned(u: Unit) -> void:
	Sound.play("plot")
	_select(u)
	_details.visible = false
	_refresh()
	_autosave()


## The plan played on the map, then `then`: the pieces in their phases, and after them the
## packs' walks when there are any. Headless, nothing plays and `then` runs at once.
func _play_plan(plan: Array, then: Callable, blocking: bool = true) -> void:
	var phases := BattleMapView.plan_phases(plan)
	if DisplayServer.get_name() == "headless" or phases.is_empty():
		_map.shown = {}
		then.call()
		return
	if not plan.is_empty():
		Sound.play("plot")
	_map.plans = []
	_map.play_phases(phases, then, blocking)
	_refresh()   # the buttons grey until a blocking plan has played


## End the turn: the enemy's turn plays (bible section 4), the packs walking where the map
## showed, then the next turn opens, with any fight a hunter forced.
func _on_end_turn() -> void:
	if battle.state != Battle.State.PLAN or _map.is_blocking() or not battle.forced.is_empty():
		return   # a second press while the walk plays would end the next turn over it
	_select(null)
	_details.visible = false
	Sound.play("resolve")
	# Jenny on the turn's orders: every machine committed (moved or fought), or some.
	var committed := 0
	var free := 0
	for m in battle.mechs():
		if m.is_static() or not m.alive():
			continue
		free += 1
		if battle.moved.has(m.id) or int(battle.spent.get(m.id, 0)) > 0 or battle.orders.has(m.id):
			committed += 1
	if committed > 0:
		Sound.say("resolve_all" if committed == free else "resolve_move")
	var plan := battle.take_plan()   # the machines' planned moves play first, then the packs walk
	# The field takes the whole turn at once; what the player sees of it waits until the map shows
	# it: the seam and the tears (hold_peak), a cache a machine will claim (hold_caches), the gate's
	# and the rift's gauges (TopBar.hold) and the board's rows (OrdersBoard.hold).
	_map.hold_peak()
	_map.hold_caches()
	_top.hold()
	_board.hold()
	var pressure_from := battle.field.rift_pressure
	var beat := battle.field.rift_pressure_max
	var walks := battle.end_turn()
	# The rift's tick for the round's overlay (RoundRift): where it began and where it went, the
	# beat's boxes when it peaked (the pressure starting over past them).
	_round_rift = {"from": pressure_from, "to": battle.field.rift_pressure + (beat if battle.last_spawned else 0), "boxes": beat}
	_strikes_shown = 0
	_contact_said = false
	_spawned = battle.last_spawned
	# The packs' walks, each from where it stood (what the turn did is the engine's word,
	# Battle.last_turn, not the screen's diff of the field), and what the turn did after them.
	var starts: Dictionary = battle.last_turn.get("starts", {})
	var pack_moves: Array = []
	for sid in walks.keys():
		var w: Battlefield.Walk = walks[sid]
		if starts.has(sid) and not w.path.is_empty():
			pack_moves.append([sid, [starts[sid]] + Array(w.path)])
	var events := _turn_events()
	# Everything that will walk stands where it stood, and what the tide sent is unseen, from this
	# frame until the map shows them.
	_map.hold_walks(pack_moves)
	for sent in battle.last_turn.get("sends", []):
		for sq in sent["packs"]:
			_map.hold_spawn(sq)
	_play_plan(plan, func() -> void: _play_turn(pack_moves, events))


## What the enemy's turn did after its walks, in the order the map shows it (Ryan, 20 December:
## "Tears, attacks, hunts, spawns, all highlighted in order"; BattleMapView.play_events): each
## strike on the wall, each mouth's sends (the rift's first, then each tear's), each tear opened,
## each hunter that turned on a machine, each catch. A turn that fells the gate shows its strikes
## and no more: the battle is over as the last lands.
func _turn_events() -> Array:
	var out: Array = []
	for st in battle.last_turn.get("strikes", []):
		var ev: Dictionary = (st as Dictionary).duplicate()
		ev["kind"] = "strike"
		out.append(ev)
	var locks := battle.take_locks()
	if battle.state == Battle.State.DONE:
		return out
	for sent in battle.last_turn.get("sends", []):
		out.append({"kind": "spawn", "mouth": sent["mouth"], "packs": sent["packs"]})
	for i in battle.last_turn.get("tears", []):
		out.append({"kind": "tear", "index": int(i)})
	for pair in locks:
		out.append({"kind": "hunt", "hunter": pair[0], "prey": pair[1]})
	for f in battle.forced:
		out.append({"kind": "catch", "hunter": (f["hunters"] as Array)[0], "prey": f["prey"]})
	return out


## A strike shown on the map: its sound, the gate's gauge falling by it, flashing, and Jenny's word
## on the gate as the first lands.
var _strikes_shown := 0

func _on_wall_struck(n: int) -> void:
	_strikes_shown += 1
	Sound.play("gate_hit")
	if _strikes_shown == 1:
		Sound.say("gate")
	_top.strike(n)


var _spawned := false       # the enemy's turn peaked: the tide's wave is heard under the round
var _contact_said := false  # Jenny has said "contact" for a catch this turn


## The enemy's turn on the map (BattleMapView.play_turn), once the machines' moves have played: the
## caches they reached are claimed, the whole field in view under the round's number while the packs
## walk and the seam grows, then each thing the turn did (_turn_events), then what follows it
## (_after_turn).
func _play_turn(pack_moves: Array, events: Array) -> void:
	_map.let_caches_go()
	if _spawned and DisplayServer.get_name() != "headless":
		Sound.play("peak_sweep", -4.0)   # the tide's wave, under the round: the seam's sweep was its cue until 23 November
	_map.play_turn(pack_moves, events, _show_round, _declare, _after_turn)
	_refresh()   # the buttons grey while it plays


## The round's number, mid-map, for `seconds`, the walks' and the seam's growth (Ryan: "show 'Round
## {N}' on the middle of the screen while the enemies move"; gone as they end, so it covers nothing
## the turn shows after): big in the display's light on a dark plate its own width, a rule above and
## under it, the map left undimmed so the walks and the seam read under it. Under the number the
## rift's gauge, centred, its turn's box filling as the seam grows and its ring rides out (RoundRift;
## Ryan, 9 December: "Rift should appear as a centered meter on the map round overlay, growing as
## the ring grows"), the top bar's rift filling with it. It takes no touch. A first cut, judged
## running (RIFTGATE_ROUND_DEBUG=1 plays it over and over, the meter a tick from where the pressure
## stands).
const ROUND_SIZE := 72
const ROUND_RIFT_W := 360.0
var _round_rift: Dictionary = {}   # the turn's tick, for the round's overlay: "from", "to", "boxes" (_on_end_turn)
var _round_plate: Control = null   # the overlay last shown

func _show_round(seconds: float) -> void:
	var text := Templates.say("hud.round", {"n": battle.field.phase + 1})
	var font := Hud.display_bold()
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ROUND_SIZE)
	var f := battle.field
	var tick: Dictionary = _round_rift if not _round_rift.is_empty() else {"from": f.rift_pressure, "to": f.rift_pressure + 1, "boxes": f.rift_pressure_max}
	_round_rift = {}
	_top.tick_rift(float(tick["to"]))
	var plate := ColorRect.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.color = Color(0, 0, 0, 0.72)
	var head := ts.y + 10.0
	plate.size = Vector2(maxf(ts.x, ROUND_RIFT_W) + 72.0, head + RoundRift.HEIGHT + 22.0)
	plate.position = Vector2((W - plate.size.x) * 0.5, MAP_Y + (_map.size.y - plate.size.y) * 0.5)
	for y in [0.0, plate.size.y - 3.0]:
		var rule := ColorRect.new()
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule.color = Palette.HUD
		rule.position = Vector2(0.0, y)
		rule.size = Vector2(plate.size.x, 3.0)
		plate.add_child(rule)
	var label := Hud.label(text, ROUND_SIZE, Palette.HUD, font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(plate.size.x, head)
	label.position = Vector2(0.0, 6.0)
	plate.add_child(label)
	var rift := RoundRift.new()
	rift.from = float(tick["from"])
	rift.to = float(tick["to"])
	rift.boxes = int(tick["boxes"])
	rift.grow = seconds
	rift.size = Vector2(ROUND_RIFT_W, RoundRift.HEIGHT)
	rift.position = Vector2((plate.size.x - ROUND_RIFT_W) * 0.5, head + 6.0)
	plate.add_child(rift)
	_round_plate = plate
	plate.modulate = Color(1, 1, 1, 0)
	add_child(plate)
	var tw := create_tween()
	tw.tween_property(plate, "modulate", Color(1, 1, 1, 1), 0.18)
	tw.tween_interval(maxf(0.3, seconds - 0.18 - 0.3))
	tw.tween_property(plate, "modulate", Color(1, 1, 1, 0), 0.3)
	tw.tween_callback(plate.queue_free)


## The enemy's turn shown: the gauges and the board read the battle again, and the next turn opens
## with its catches standing (the button reads ENGAGE), or the battle's outcome.
func _after_turn() -> void:
	_top.release()
	_board.release()
	_spawned = false
	_refresh()
	if battle.state == Battle.State.DONE:
		_show_outcome()
	_autosave()


## While the map plays a cutscene nothing on the screen takes a touch (Ryan, 10 November: "I feel
## like I glitched one out by tapping, we should remove interactions while they run"): a clear
## sheet over everything swallows them, the menu too, for the few seconds it runs.
var _cut_block: Control = null

func _on_cutscene(playing: bool) -> void:
	if _cut_block == null:
		_cut_block = Control.new()
		_cut_block.mouse_filter = Control.MOUSE_FILTER_STOP
		_cut_block.position = Vector2.ZERO
		_cut_block.size = Vector2(W, H)
		add_child(_cut_block)
	_cut_block.visible = playing
	if playing:
		_cut_block.move_to_front()


## A beat of the enemy's turn, heard: each of the tide's packs bursting in, the rift's gauge emptying
## as the first does (the rift has sent), and a tear opening.
func _on_peak_beat(what: String) -> void:
	Sound.play("tear_open" if what == "tear" else Sound.family("spawn", battle.faction))
	if what == "spawn":
		_top.release_rift()
	_top.flash("rift")


## A hunter that turned on a machine while the player planned (its prey freed by a fight, it waiting
## for one: Battlefield.pick_prey) is declared once the screen is at rest, the map arriving on it,
## before it walks; the enemy's turn declares its own (_turn_events).
func _declare_locks_waiting() -> void:
	if battle.state != Battle.State.PLAN or battle.field.locks.is_empty() or _map.is_blocking():
		return
	if _band_up() or _reveal != null or _overlay.visible or _confirm_shade.visible or (_menu != null and _menu.visible) or (_log_full != null and _log_full.visible):
		return
	var events: Array = []
	for pair in battle.take_locks():
		events.append({"kind": "hunt", "hunter": pair[0], "prey": pair[1]})
	_map.play_events(events, _declare, _refresh)
	_refresh()   # the buttons grey while it plays


## A hunter's lock or catch declared as the map arrives on it (BattleMapView.play_events): the band
## over the map says who turns on whom (Ryan, 8 November: "Declare when a hunter selects a target.
## Maybe zoom on it and declare the target on screen"), or who caught whom, each in the log too, at
## ENEMY PACE. The hunter roars as its band comes up, its family's roar (Ryan, 8 November: "a good
## place for a sound effect from the enemy, a roar or whatever"; built 16 November), over the band's
## alarm a little down; a catch's band beats twice, the turn's first with Jenny's "contact".
const ROAR_AFTER := 0.18   # seconds into the band's alarm the roar comes in, at ENEMY PACE 1

func _declare(ev: Dictionary) -> void:
	var hunter: Unit = ev["hunter"]
	var prey: Unit = ev["prey"]
	var names := {"hunter": hunter.display_name.to_upper(), "prey": prey.display_name.to_upper()}
	var speed := BattleMapView.turn_speed()
	if str(ev["kind"]) == "catch":
		_warn_band(Templates.say("hud.caught_title"), Templates.say("hud.caught", names), true, "contact", speed)
		if not _contact_said:
			_contact_said = true
			Sound.say("contact")
		return
	_warn_band(Templates.say("hud.hunted_title"), Templates.say("hud.hunted", names), false, "", speed)
	Sound.play("contact", -5.0)
	Sound.play_after(ROAR_AFTER / speed, Sound.family("roar", hunter.faction if not hunter.faction.is_empty() else battle.faction))


## The warning band over the map: a black band with violet rules across it, the map dimmed under
## it, the title big in the enemy's violet and a line under it; two beats, drawn out (Ryan, 22
## September: one flash looked accidental), a catch's second contact beat with the second. It plays
## at `speed` (the enemy's turn's, ENEMY PACE), WARN_BAND_S long at 1; the map holds on what it
## declares until it is over (BattleMapView.band_seconds).
const WARN_BAND_Y := 260.0   # the band's top in the map's rect
const WARN_BAND_H := 150.0
const BAND_IN := 0.3
const BAND_HOLD := 0.6
const BAND_DIP := 0.15       # down to a tenth, and back up
const BAND_LOW := 0.12
const BAND_SECOND := 0.55
const BAND_OUT := 0.4
const WARN_BAND_S := BAND_IN + BAND_HOLD + BAND_DIP + BAND_LOW + BAND_DIP + BAND_SECOND + BAND_OUT
const CATCH_BEAT := 1.02     # a catch's second contact beat, seconds in, with the blink
var _band: Control = null    # the band last shown, freed as it ends


## Whether a band is showing.
func _band_up() -> bool:
	return _band != null and is_instance_valid(_band) and not _band.is_queued_for_deletion()


func _warn_band(title: String, sub_text: String, catch: bool, sound: String = "contact", speed: float = 1.0) -> void:
	var warn := Control.new()
	warn.position = Vector2(0, MAP_Y)
	warn.size = Vector2(W, LOG_Y - 10.0 - INFO_H - MAP_Y)
	warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.size = warn.size
	warn.add_child(dim)
	var band := ColorRect.new()
	band.color = Color(0, 0, 0, 0.92)
	band.position = Vector2(0, WARN_BAND_Y)
	band.size = Vector2(W, WARN_BAND_H)
	warn.add_child(band)
	for y in [band.position.y, band.position.y + band.size.y - 4.0]:
		var rule := ColorRect.new()
		rule.color = Palette.ENEMY
		rule.position = Vector2(0, y)
		rule.size = Vector2(W, 4.0)
		warn.add_child(rule)
	var text := Hud.label(title, 84, Palette.ENEMY, Hud.display_bold())
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.position = band.position
	text.size = band.size
	warn.add_child(text)
	var sub := Hud.label(sub_text, 16, Palette.INK, Hud.mono())
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, band.position.y + band.size.y - 34.0)
	sub.size = Vector2(W, 20)
	warn.add_child(sub)
	warn.modulate = Color(1, 1, 1, 0)
	add_child(warn)
	_band = warn
	if not sound.is_empty():
		Sound.play(sound)
	if catch:
		Sound.play_after(CATCH_BEAT / speed, "contact", -2.0)   # the second beat, with the blink
	var tw := create_tween()
	tw.set_speed_scale(speed)
	tw.tween_property(warn, "modulate", Color(1, 1, 1, 1), BAND_IN)
	tw.tween_interval(BAND_HOLD)
	tw.tween_property(warn, "modulate", Color(1, 1, 1, 0.1), BAND_DIP)
	tw.tween_interval(BAND_LOW)
	tw.tween_property(warn, "modulate", Color(1, 1, 1, 1), BAND_DIP)
	tw.tween_interval(BAND_SECOND)
	tw.tween_property(warn, "modulate", Color(1, 1, 1, 0), BAND_OUT)
	tw.tween_callback(warn.queue_free)
	if DisplayServer.get_name() == "headless":
		tw.kill()
		warn.queue_free()


# ---------------------------------------------------------------- orders and the fight

## The pack looked at with nothing in hand, whose fight the map shows: the enemy on the inspected
## hex, so dismissing the readout or the hex clears both at once (the battle screen audit, Bug 4:
## a variable of its own was cleared apart from the hex, and the fight marks stayed). Null for none.
func _inspected_pack() -> Unit:
	var u := battle.field.unit_at(_map.inspected) if battle.field.map.has(_map.inspected) else null
	return u if u != null and u.is_enemy() else null


## Order a machine onto a pack (bible section 5; Battle.order_onto): along a drawn route first,
## if one was drawn, then the fight from the route's end if the pack is in range there; with no
## route, from the farthest hex in range its move left reaches from its latest waypoint, or where
## it stands. The move into range and the order are one step on the undo, and the machine stays in
## hand: a second tap on the pack, or on its latest waypoint, executes it. A pack out of its reach
## cancels the plan in hand and lets it go (Ryan, 22 November, asked). Every result but an order
## says what stopped it as a flash over the pack tapped (BattleMapView.flash; Ryan, 2 December:
## "Red text, with a red box around it but no background, so it's fairly subtle, that flashes
## briefly above the invalid selection"; "It's not the panels job to give error feedback, it shows
## information"), the words templates (map.refuse_*). Until 2 December two of them wrote a notice
## into the readout and three said nothing but a sound.
func _order_attack(m: Unit, target: Unit, draft: Array) -> void:
	match battle.order_onto(m, target, draft):
		"ordered":
			Sound.play("plot")
			_select(m)
		"moved":
			Sound.play("ui_back")   # the drawn route ended out of range: it moved, and no order
			_map.flash(target.pos, Templates.say("map.refuse_moved", {"n": m.attack_range}))
			_select(m)
		"refused":
			Sound.play("ui_back")
			_map.flash(target.pos, Templates.say("map.refuse_catch" if battle.is_pinned(m) else "map.refuse_order"))   # a caught machine's catch comes first
			_refresh()
			return
		"out_of_reach":
			Sound.play("ui_back")
			battle.cancel(m)
			_select(null)
			_map.flash(target.pos, Templates.say("map.refuse_reach", {"n": m.attack_range}))
		"no_room":
			_refuse()
			_map.flash(target.pos, Templates.say("map.refuse_room"))
			_select(m)
		_:
			_refuse()   # blocked: the drawn route cannot be walked
			_map.flash(target.pos, Templates.say("map.refuse_blocked"))
			_select(m)
	_refresh()
	_autosave()


## The fight the map shows: the pack the finger is on while a route is drawn, with the machine
## drawing it; else the next fight ENGAGE opens; else a pack looked at. The roster (Battle.roster)
## and "committed", the machines in it.
func _fight_preview() -> Dictionary:
	if _draft_unit != null and _drag_target != null and battle.can_order(_draft_unit, _drag_target):
		var r := battle.roster(_drag_target)
		if not r.is_empty():
			var team: Array = _ordered_onto(r["targets"])
			if not team.has(_draft_unit):
				team.append(_draft_unit)
			r["committed"] = battle.committed_in(r, team)   # the boss's fight takes every machine
			return r
	var f := battle.next_fight()
	if not f.is_empty():
		var r := battle.roster(f["target"])
		if not r.is_empty():
			var team: Array = f["machines"].duplicate()
			if r["pinned"] != null and not team.has(r["pinned"]):
				team.push_front(r["pinned"])
			r["committed"] = team
			return r
	var looked := _inspected_pack()
	if looked != null:
		var r := battle.roster(looked)
		if not r.is_empty():
			r["committed"] = battle.committed_in(r, _ordered_onto(r["targets"]))
			r["looked"] = true   # only looked at: no engage pulse (BattleMapView.contact_hexes)
			return r
	return {}


func _ordered_onto(targets: Array) -> Array:
	var out: Array = []
	for uid in battle.orders.keys():
		if targets.has(battle.orders[uid]):
			out.append(battle.field.unit_by_id(int(uid)))
	return out


## The one button: EXECUTE for the machine in hand, else ENGAGE while a fight is ready, else END
## TURN.
func _on_main_button() -> void:
	if battle.state != Battle.State.PLAN or _map.is_blocking():
		return
	var held: Unit = _map.selected
	if held != null:
		if battle.pending(held):
			_execute_unit(held)
	elif not battle.next_fight().is_empty():
		_engage()
	else:
		_ask_end_turn()


var _queue_pulse := false  # back from a fight with orders still waiting: the button pulses until the player does something else (the long wall brief 7.4)


## EXECUTE: the machine in hand's move plays on the map at once and the turn goes on (Ryan, 22
## November: "executes that move immediately, with the unit moving to that position"), one step on
## the undo (Battle.execute). A move that plays ends its machine's action unless its attack was
## ordered before it (Ryan, 16 November: "Once execute is run, the action is forfeit (barring
## undo, of course)"), and the machine is let go, its reach dark at once.
func _execute_unit(u: Unit) -> void:
	var plan := battle.execute(u)
	_details.visible = false
	_select(null)
	_map.queue_redraw()
	if plan.is_empty():
		Sound.play("plot")   # an order where it stands: nothing walks, the order stands as given
		_refresh()
		_autosave()
		return
	Sound.say("resolve_move")   # "in transit", "moving to intercept"
	_autosave()   # the battle has the machine where its move ends already
	# It walks under the player's hands (Ryan, 24 November: "I should not have to wait for a
	# movement animation on the map to complete before being able to interact with anything"):
	# the battle has it where it ends, and the map plays it beside whatever else moves.
	_play_plan(plan, func() -> void: _refresh(), false)


## END TURN: at once with nothing left to do; while a machine can still move or fight it asks
## first, as the fight's END TURN does over unspent dice (Ryan, 2 November: "If end turn is hit
## and there are movements/actions remaining, it should alert the player").
func _ask_end_turn() -> void:
	var n := battle.still_to_act().size()
	if n == 0:
		_on_end_turn()
		return
	Sound.play("ui_tap")
	_ask(Templates.say("hud.end_turn_ask", {"n": n}), _on_end_turn)


## ENGAGE: the next fight opens with the machines ordered onto it; the boss's fight plays its
## reveal.
var _engaging := false   # ENGAGE's planned moves are playing: the fight's marks stay up (BattleMapView.fights_through)

func _engage() -> void:
	var f := battle.next_fight()
	if f.is_empty():
		return
	var r := battle.roster(f["target"])
	if r.is_empty():
		return
	var group := battle.fight_group(r, f["machines"])   # the fight's units as the engine seats them (attack)
	_select(null)
	_details.visible = false
	_map.inspected = Battlefield.NO_HEX
	# The planned moves play first, and the fight opens once they have (Ryan, 25 October); the
	# boss's fight takes every machine wherever it stands and ends the battle, so nothing moves
	# first and the reveal plays at once ("just go right into the boss animation").
	var plan := battle.take_plan()
	if battle.next_fight_is_boss():
		plan = []
		_map.shown = {}
	_engaging = true
	_play_plan(plan, func() -> void:
		_engaging = false
		var sk := battle.engage()
		if sk == null:
			Sound.play("ui_back")
			_refresh()
			return
		_map.attack = {}
		if battle.boss_fight:
			_play_boss_reveal(sk, group)
		else:
			_enter_skirmish(sk, group, true))


## The boss's fight (Ryan, 25 September): the family's theme starts from its top, the map
## looks at the boss, the reveal plays over it (BossReveal), and the handover runs on its own
## into the fight. Headless, the fight opens at once.
var _reveal: BossReveal = null

func _play_boss_reveal(sk: Skirmish, group: Array) -> void:
	_refresh()
	var bs := Sound.boss_set(battle.faction)
	if not bs.is_empty():
		Sound.music(bs, true)
	if DisplayServer.get_name() == "headless":
		_enter_skirmish(sk, group, true)
		return
	var boss := battle.boss
	_map.focus_on(_map.center(boss.pos) + Vector2(0, 60.0), 1.6)
	var reveal := BossReveal.new()
	reveal.position = Vector2(0, MAP_Y)
	reveal.size = Vector2(W, LOG_Y - 10.0 - INFO_H - MAP_Y)
	reveal.boss_name = str(boss.display_name)
	# The order says who is in: the machines ordered onto the boss, every one when all are.
	var committed := 0
	for u in group:
		if (u as Unit).is_player():
			committed += 1
	var free := 0
	for m in battle.mechs():
		if not m.is_static():
			free += 1
	reveal.order_text = Templates.say("hud.committed_all") if committed >= free else Templates.say("hud.committed", {"n": committed})
	reveal.family = str(battle.db.factions.get(battle.faction, {}).get("name", battle.faction))
	var fid := BattleMapView.foe_sprite_id(boss)
	reveal.tex = Sprites.combat_foe(fid)
	var map_tex := BattleMapView.foe_picture(boss)
	if reveal.tex == null:
		reveal.tex = map_tex
	reveal.from = _map.position + _map.to_screen(_map.center(boss.pos)) - reveal.position
	reveal.from_size = BattleMapView.sprite_size(boss, map_tex) * _map.zoom
	reveal.finished.connect(func() -> void:
		if _reveal != null:
			_reveal.queue_free()
			_reveal = null
		_enter_skirmish(sk, group, true))
	_reveal = reveal
	add_child(reveal)
	Sound.play("reveal")
	Sound.say("boss")


## Open the skirmish screen on a fight: with the handover for a contact just made, or
## straight in for a fight resumed from a save.
func _enter_skirmish(sk: Skirmish, group: Array, handover: bool) -> void:
	var screen: SkirmishScreen = SKIRMISH_SCENE.instantiate()
	screen.sk = sk
	screen.back_label = Templates.say("hud.back_to_field")
	screen.outcome_extra = func() -> Control:
		var summary := FightSummary.new()   # the fight's summary over its outcome (Ryan, 9 December)
		summary.setup(battle)
		return summary
	if battle.boss_fight and not Sound.boss_set(battle.faction).is_empty():
		screen.music_set = Sound.boss_set(battle.faction)   # the theme already playing since contact carries on
	screen.setup(sk)
	screen.back_requested.connect(_on_skirmish_back)
	screen.quit_requested.connect(func() -> void: quit_requested.emit())   # QUIT in the fight leaves the battle too, straight out to the main menu
	screen.autosave = _autosave
	_skirmish = screen
	_autosave()
	if not handover or DisplayServer.get_name() == "headless":
		add_child(screen)
		_refresh()
		_map.cover(true)   # the fight covers the map, which waits unseen and unrendered until it closes
		return
	_play_handover(group, screen)


## The handover into the skirmish (decided 22 September): the reconstruction dives onto
## the contact, the other world's bleed grows out of the pack until the ground there has
## gone flat and bright, the display cuts to black, and the skirmish's feed fades up.
const HANDOVER_DIVE := 1.0
const HANDOVER_FLAT := 1.6      # the spread runs on past the dive before the cut (Ryan, 22 September)
const HANDOVER_FLAT_HEX := 7.5

func _play_handover(group: Array, screen: SkirmishScreen) -> void:
	var mid := Vector2.ZERO
	if battle.boss_fight and battle.boss != null:
		# The dive aims at the boss's hex alone, wherever the machines on it stand (Ryan, 29
		# September: the spread came out of the centre of the map, not the boss's tile).
		mid = _map.center(battle.boss.pos)
	else:
		for u in group:
			mid += _map.center(u.pos)
		mid /= maxf(1.0, float(group.size()))
	_map.fight_group = group      # the map stays frozen on this fight until the cut
	# The spread grows out of the ground the fight is on, the same hex the skirmish
	# takes its terrain from (Ryan, 22 September: it came out of the wrong tile).
	_map.flatten_at = _map._origin + MapOrient.to_pixel(Battle.ground_hex(group), BattleMapView.HEX_SIZE)
	_map.flatten_r = 0.0
	var z0 := _map.zoom
	var scroll0 := Vector2(_map.scroll_x, _map.scroll_y)
	var scrim := ColorRect.new()
	scrim.color = Color.BLACK
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.modulate = Color(1, 1, 1, 0)
	add_child(scrim)
	Sound.play("engage")
	Sound.music(screen.music_set)   # the pair flips to the fight's half from ENGAGE, in place (a boss theme already playing carries on)
	if not battle.boss_fight:   # the boss has its reveal and its own line
		Sound.say("engage")
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float) -> void:
		_map.focus_on(mid, lerpf(z0, BattleMapView.ZOOM_MAX, t)), 0.0, 1.0, HANDOVER_DIVE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_map, "flatten_r", HANDOVER_FLAT_HEX, HANDOVER_FLAT).set_delay(0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_property(scrim, "modulate", Color(1, 1, 1, 1), 0.3)
	tw.chain().tween_callback(func() -> void:
		Sound.play("cut")
		add_child(screen)
		scrim.move_to_front()
		_map.flatten_r = 0.0
		_map.fight_group = []
		_map.zoom = z0
		_map.scroll_x = scroll0.x
		_map.scroll_y = scroll0.y
		_map._clamp_scroll()
		_refresh()
		_map.cover(true))   # the fight covers the map, which waits unseen and unrendered until it closes
	tw.chain().tween_property(scrim, "modulate", Color(1, 1, 1, 0), 0.4)
	tw.chain().tween_callback(scrim.queue_free)


## Freed mid-handover (the screenshot tool's engage pose quits then), the skirmish screen
## is still waiting in `_skirmish` for the tween to add it to the tree: an orphan with
## three 3D worlds in it, which the renderer reported leaked at exit. Free it with us.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _skirmish != null and is_instance_valid(_skirmish) and _skirmish.get_parent() == null:
		_skirmish.free()
		_skirmish = null


## The skirmish's Back button: apply the result, then back to the turn (or the next fight a
## hunter forced, straight to its panel).
func _on_skirmish_back() -> void:
	_map.cover(false)   # shown again in this frame, before the fight leaves the tree
	if _skirmish != null:
		_skirmish.queue_free()
		_skirmish = null
	var fractures_before := battle.fractures
	var sealed_before := battle.is_sealed()
	var elites_before := battle.elites_spawned.size()
	battle.finish_skirmish()
	Sound.music("map")
	_queue_pulse = not battle.fights_waiting().is_empty()   # the remaining orders stand, and the button says the next is waiting
	if _built_hud != Settings.hud:
		_build()   # the colour changed in the skirmish's menu: this screen catches up
	elif _built_map != _map_switches():
		MapOrient.apply_setting()
		_map.set_field(battle.field)   # a switch changed in the skirmish's menu (the AA mode, the weld, the traces, the map's view): the map remade
		_apply_display()
	_refresh()
	if battle.state == Battle.State.DONE:
		_show_outcome()
	elif battle.fractures > fractures_before or (sealed_before and not battle.is_sealed()):
		_show_fracture(battle.elites_spawned.size() > elites_before)
	_autosave()


## A Fracture earned, announced (Ryan, 9 November: "Fractures need to be announced"): the warning
## band over the map, FRACTURE with its count and what it brings, an elite out of the rift (the
## map glides in on it as it arrives and the band names it) or nothing more; the last, THE RUPTURE, the seal broken and the boss open to
## a fight; and the top bar's gauge flashes. Several earned by one fight are one band, its count the
## last.
func _show_fracture(elite: bool) -> void:
	_top.flash("fractures")
	var n := battle.thresholds.size()
	if not battle.is_sealed():
		if battle.boss != null:
			_map.scroll_to_unit(battle.boss)
		_warn_band(Templates.say("hud.rupture_title"), Templates.say("hud.rupture"), false, "reveal")
		return
	var said := Templates.say("hud.fracture_of", {"n": battle.fractures, "total": n})
	if elite:
		# The elite is introduced as it arrives (Ryan, 10 November: "After fracture, we should zoom
		# and introduce the elite as it spawns"): unseen until the map has glided in on its hex,
		# zoomed, then it bursts out of the ground under the band, which names it.
		var sq := _newest_elite()
		var line := Templates.say("hud.fracture_elite_named", {"said": said, "name": sq.display_name.to_upper()}) if sq != null else Templates.say("hud.fracture_elite", {"said": said})
		_map.hold_spawn(sq)
		_map.play_spawn(sq, func() -> void:
			_warn_band(Templates.say("hud.fracture_title"), line, false)
			Sound.play_after(0.35, Sound.family("spawn", battle.faction)), _refresh, _map.band_clear_y)
		if _map.cutscene_playing():
			_refresh()   # the buttons grey while it plays
	else:
		_warn_band(Templates.say("hud.fracture_title"), Templates.say("hud.fracture_more", {"said": said, "n": n - battle.fractures}), false)


## The elite the last Fracture sent out of the rift: the last pack on the field of the last elite
## composition spawned, null when none stands.
func _newest_elite() -> Unit:
	if battle.elites_spawned.is_empty():
		return null
	var id := str(battle.elites_spawned[battle.elites_spawned.size() - 1])
	var found: Unit = null
	for sq in battle.field.packs():
		if sq.composition == id:
			found = sq
	return found


func _show_outcome() -> void:
	var f := battle.field
	Sound.play("victory" if battle.outcome == Battle.Outcome.VICTORY else "defeat")
	if battle.outcome == Battle.Outcome.VICTORY:
		Sound.say("victory")
	elif battle.outcome == Battle.Outcome.GATE_FALLEN:
		Sound.say("loss_gate")
	match battle.outcome:
		Battle.Outcome.VICTORY:
			_overlay_title.text = Templates.say("hud.outcome_victory_title")
			_overlay_text.text = Templates.say("hud.outcome_victory", {"boss": battle.boss.display_name if battle.boss != null else Templates.say("map.boss").to_lower(), "gate": f.gate_hp, "turns": f.phase, "fights": battle.skirmishes_fought})
		Battle.Outcome.GATE_FALLEN:
			_overlay_title.text = Templates.say("hud.outcome_fallen_title")
			_overlay_text.text = Templates.say("hud.outcome_fallen", {"n": f.phase + 1})
		_:
			# A wipe fells the city (economy_pass.md: "A squad wiped or a gate at nothing fells the
			# city and banks nothing").
			_overlay_title.text = Templates.say("hud.outcome_wrecked_title")
			_overlay_text.text = Templates.say("hud.outcome_wrecked")
	_overlay.visible = true
