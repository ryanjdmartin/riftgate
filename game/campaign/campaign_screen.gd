class_name CampaignScreen
extends MenuScreen

## The campaign between its battles (sim/campaign.gd, the bible's section 3), in the places CARE
## works in (Ryan, 12 December: "immersion means matching the style of the battles and skirmish,
## with the same fidelity and flair"), in the flow he drew on 14 December
## (docs/campaign_flow_proposal.md) and laid out for a phone as every page is (MenuScreen): what it
## is at the head, with the salvage and MENU; the place it stands in; and the panel at the foot of the
## glass. The menu over the staging ground has five rooms:
##   MISSION      mission select on the briefing room's table (MissionMap, HoloTable) under the
##                Convergence (ConvergenceBand): a front's sheet, then its BRIEFING, where that
##                battle's intel is read, the squad and the commander's powers are chosen and a
##                wreck may be rushed, and DEPLOY
##   HANGAR       the roster, a tile a Frame, with the INVENTORY (the stores, each piece and Frame
##                to sell) and the BASICS the hangar builds; a Frame opened stands in its bay
##                (MechBay), turned by a drag alone: its stats, its codex, its upgrade, and its die
##                and module slots as tiles, each opening what the stores hold, what another Frame
##                wears, the basics built straight into it and the shelf's items bought straight into
##                it. Nothing is spent until SAVE: the page keeps a bill against the purse, BACK asks
##                to save or discard, and a basic built or an item bought and then taken off again
##                drops off the bill, an item back onto its shelf. A wreck is read and never changed;
##                its rush alone spends at once
##   INTEL        the party and each domain's road to its final, the run's numbers and Anathema, and
##                the codex
##   ENGINEERING  a room not built
##   PROCUREMENT  the showroom (Showroom), the shop: everything on every standing city's shelf
##                on display (a Frame on a plinth, a component in a wall case, a module in the
##                counter) and in tiles underneath, a tab a kind; the item chosen, by its tile or by
##                tapping its display, is projected over the turntable and BUY takes it
##                (Campaign.buy). A sale or a purchase spends at once
## and a battle is the battle screen's, over this one. Between them stand a battle's report and
## the run's end, each a page over the yard, and the choice a win owes (the maker's offer), taken
## in the bay with a Frame put up standing on the pad, as the draft is. The run saves after every
## change but a Frame's unsaved page, and resumes where it stood, a battle under way included. Its
## words are screen furniture, drafts until the flow settles, and no word of them says "turn": the
## player's clock is the Convergence.

signal back_requested   # the MENU's QUIT, BACK at the draft, or the run's end: the host goes back; the run stays saved
signal quit_requested   # QUIT from a battle's menu: the same

const BATTLE_SCENE := preload("res://game/battle/battle_screen.tscn")
const VIEWS := ["hub", "map", "brief", "hangar", "frame", "inventory", "basics", "intel", "engineering", "procurement"]
const BACK_TO := {"map": "hub", "brief": "map", "hangar": "hub", "frame": "hangar", "inventory": "hangar", "basics": "hangar", "intel": "hub", "engineering": "hub", "procurement": "hub"}   # where BACK leads from each
const IN_BAY := ["hangar", "frame", "inventory", "basics"]   # the views that stand in the bay
## The share of the glass a page's panel takes at most; the place it stands in keeps the rest. A
## page of STEADY takes all of it whatever it shows, so the place never jumps as a tab or a choice
## changes; any other is as tall as its rows.
const SHARE := {"draft": 0.6, "reward": 0.6, "pick": 0.62, "frame": 0.66, "inventory": 0.6, "basics": 0.6, "procurement": 0.56, "intel": 0.74, "brief": 0.62, "map": 0.6}
const SHARE_ELSE := 0.62
const STEADY := ["draft", "reward", "pick", "inventory", "basics", "procurement", "intel"]

var run: Campaign = null          # null while the draft waits: the run is made by its picks
var seed_value: int = 1           # the seed a drafted run is made on
var autosave_enabled := false     # the main menu turns it on; tests and standalone runs never write
var save_path: String = SaveGame.RUN_PATH

var _yard: StagingGround = null
var _yard_tex: TextureRect = null
var _yard_of := ""                # the roster the yard was built for
var _yard_scene := ""             # and the scene it is: its setting, hour and bustle
var _time: Label = null            # the menu's readout of the yard's clock
var _map: MissionMap = null
var _placed := ""                 # the place shown: "yard", "table", "bay", "room"
var _money: VBoxContainer         # the salvage, in the head beside MENU
var _money_n: Label
var _band: ConvergenceBand
var _battle: BattleScreen = null
var _view := "hub"         # between battles, one of VIEWS: the menu ("hub") or a room of it
var _room: Showroom = null
var _room_tex: TextureRect = null
var _room_tap: Control = null     # a tap on the room's glass picks the item it lands on
var _room_press := Vector2(-1.0, -1.0)   # where a press on it began
var _item := ""            # the item chosen in procurement, by its key ("city|kind|id"), "" for none
var _shelf_items: Array = []   # the shelf as this visit found it, the room's layout: an item bought since stands sold
var _shelf_at := -1        # the run's turn that shelf was drawn at
var _held := ""            # the tile chosen in the inventory or the basics, by its id; "" for none
var _open_uid := -1        # the Frame whose page is open in the hangar
var _ledger: Dictionary = {}   # the run as that page found it (`_take_ledger`), {} with no page open
var _built: Dictionary = {}    # component id -> copies of a basic built on that page and not yet saved
var _bought: Dictionary = {}   # item key -> {"city", "item", "price"}: a shelf's item bought into a slot on that page and not yet saved
var _stats_open := false   # the page's stats readout is unfolded
var _asking := false       # the page asks to save or discard
var _front := ""           # the city chosen on the map, "" for none
var _standing := false     # STAND DOWN is asked: the sheet asks it and the table shows what it would cost
var _squad: Array = []     # the Frames deploying, roster uids in the order they deploy
var _benched: Array = []   # the ready Frames the player took off the squad, so no refresh puts them back
var _picked: Array = []    # the draft's picks, in order
var _shown := 0            # the Frame on the pad: its place in the draft, or in the roster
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
		_enter_battle()   # resumed from the save
	else:
		Sound.music("map", true)


# ---------------------------------------------------------------- the frame

func _build() -> void:
	for c in get_children():
		if c != _menu and not c is FramePace:   # the menu outlives a rebuild it asked for, the screen's pace every one
			c.queue_free()
	_yard = null
	_yard_tex = null
	_map = null
	_room = null
	_room_tex = null
	_room_tap = null
	_yard_of = ""
	_yard_scene = ""
	_placed = ""
	_db = run.db if run != null else ContentDB.load_default()
	var bg := ColorRect.new()
	bg.color = Palette.BG
	var col := _lay_out(bg)
	_head = VBoxContainer.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 8)
	col.add_child(_head)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	_head.add_child(row)
	row.add_child(_make_titles())
	_money = VBoxContainer.new()
	_money.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_money.add_theme_constant_override("separation", -4)
	row.add_child(_money)
	var word := Hud.label("SALVAGE", 16, Hud.soft_ink(), Hud.display_bold())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money.add_child(word)
	_money_n = Hud.label("", 32, Palette.INK, Hud.display_bold())
	_money_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money.add_child(_money_n)
	var menu := HudButton.new("MENU", _open_menu)
	menu.font_size = 20
	menu.custom_minimum_size = Vector2(112, 68)
	menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	menu.hit_pad = Vector2(10, 14)
	row.add_child(menu)
	_band = ConvergenceBand.new()
	_band.pressed.connect(_explain_convergence)
	_head.add_child(_band)
	var gap := Control.new()   # the place's own: a touch here is the table's, or the bay's drag
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	col.add_child(_make_panel())
	_codex = CodexBox.new()
	add_child(_codex)
	if _menu != null:
		_menu.move_to_front()   # over the page its settings drew again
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


## The page the panel is laid out as: the view, or the picker standing on a Frame's page.
func _page() -> String:
	return "pick" if _phase() == "frame" and not _pick.is_empty() else _phase()


## A page's share of the glass (SHARE), and whether it takes all of it whatever it shows (STEADY).
func _panel_most() -> float:
	return roundf(_tall() * float(SHARE.get(_page(), SHARE_ELSE)))


func _panel_steady() -> bool:
	return STEADY.has(_page()) and not (_page() == "reward" and _fixed.get_child_count() == 0)   # one thing put up is a page as tall as what it says


## The room MENU and the salvage leave the head's two lines.
func _head_room() -> float:
	var room := _glass.x - SIDE * 2.0 - 112.0 - 16.0
	if _money.visible:
		room -= maxf(84.0, Hud.display_bold().get_string_size(_money_n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 6.0) + 16.0
	return room


## Every view from the run as it stands.
func _refresh() -> void:
	_clear_page()
	var phase := _phase()
	var bay := phase == "draft" or phase == "reward" or IN_BAY.has(phase)   # the panel under the pad
	_band.visible = run != null and run.state != Campaign.OVER and (phase == "hub" or phase == "map" or phase == "brief" or phase == "report")
	_money.visible = run != null
	if run != null:
		_band.show_run(run)
		_money_n.text = "%d" % run.salvage
	_bar.back.visible = phase == "draft" or BACK_TO.has(phase)   # out of the run is the MENU's QUIT
	_show_place("bay" if bay else ("table" if phase == "map" or phase == "brief" else ("room" if phase == "procurement" else "yard")))
	if _bay != null:
		_bay.idles = phase != "frame"   # the hangar's Frame is turned by the player alone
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
		"frame":
			_frame_page()
		"inventory":
			_inventory()
		"basics":
			_basics_view()
		"map":
			_mission_select()
		"brief":
			_briefing()
		"intel":
			_intel()
		"engineering":
			_engineering()
		"procurement":
			_procurement()
		_:
			_hub()
	_fit_titles(_head_room())
	_page_drawn()


func _show_view(view: String) -> void:
	_view = view
	_pick = {}
	_held = ""
	_standing = false
	_asking = false
	_refresh()


var _menu: PauseMenu = null

## The menu, from the head's MENU: the keywords, the settings, and QUIT, the way out of the run.
func _open_menu() -> void:
	if _menu == null:
		_menu = PauseMenu.new()
		_menu.display_changed.connect(func(_key: String, _value: Variant) -> void: _refresh())   # the yard's scale builds the place again
		_menu.hud_changed.connect(_build)
		_menu.quit_requested.connect(func() -> void:
			_discard()   # a Frame's unsaved page is never carried out of the run
			back_requested.emit())
		add_child(_menu)
	_menu.move_to_front()
	_menu.open()


## BACK, at the page's foot, and the phone's own: what is being chosen for first, then the question
## asked, then the room, whose way out is the menu. The draft's is the way out of a run not yet made.
func _on_back() -> void:
	var phase := _phase()
	if phase == "draft":
		back_requested.emit()
	elif phase == "frame" and not _pick.is_empty():
		_close_pick()
	elif phase == "frame":
		_leave_frame()
	elif phase == "map" and _standing:
		_cancel_pass()
	elif BACK_TO.has(phase):
		_show_view(str(BACK_TO[phase]))


## The page's filled button.
func _on_primary() -> void:
	match _phase():
		"draft":
			if _picked.size() == Campaign.START_MACHINES:
				run = Campaign.new(seed_value, _picked)
				run.powers = Commander.defaults(_db)   # content's first, a slot each; a battle's briefing changes them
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
		"hub":
			_show_view("map")
		"map":
			if _standing:
				_pass_turn()
			elif run.fronts().has(_front):
				if _forfeits():
					_deploy()   # nobody to brief
				else:
					_show_view("brief")
			elif run.repair_price(_front) > 0:
				_repair(_front)
		"brief":
			_deploy()
		"hangar":
			if _shown < run.roster.size():
				_open_frame(run.roster[_shown].uid)
		"frame":
			if _pick.is_empty():
				_save_frame()
			else:
				_take_pick()
		"inventory":
			_sell_held()
		"procurement":
			_buy_item()


func _save() -> void:
	if not autosave_enabled or run == null:
		return
	if run.state == Campaign.OVER:
		SaveGame.clear(save_path)
	else:
		SaveGame.save_campaign(run, save_path)


## A tab tapped on the page `page`.
func _show_tab(key: String, page: String) -> void:
	_tabs[page] = key
	_held = ""
	_refresh()


# ---------------------------------------------------------------- the places

## Stand `place` on the glass ("yard", "table", "bay" or "room"), built the first time it is wanted, and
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
		"room":
			if _room == null:
				_room = Showroom.new()
				_scene.add_child(_room)
				_room.setup(_db, _glass, Hud.density(self))
				_room_tex = _picture(_room)
				_room_tap = Control.new()
				_room_tap.gui_input.connect(_on_room_tap)
				_scene.add_child(_room_tap)
	_run_place(_yard, _yard_tex, place == "yard")
	_stand_bay(place == "bay")
	_run_place(_room, _room_tex, place == "room")
	if _room_tap != null:
		_room_tap.visible = place == "room"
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
		var u := run.make_unit(m)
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


## The place shown frames itself in what the head and the panel leave of the glass.
func _cover_place(top: float, foot: float) -> void:
	match _placed:
		"table":
			if _map != null:
				_map.table.cover(top, foot)
		"bay":
			_cover_bay(top, foot)
		"room":
			if _room != null:
				_room.cover(top, foot)
				_room_tap.position = Vector2(0.0, top)
				_room_tap.size = Vector2(_glass.x, maxf(0.0, _glass.y - foot - top))


## A tap on the showroom: the item whose display it lands on is the one chosen. A press that
## moves before it lifts is no tap.
func _on_room_tap(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var e := event as InputEventMouseButton
	var at := e.position + _room_tap.position
	if e.pressed:
		_room_press = at
		return
	if _room_press.x < 0.0 or at.distance_to(_room_press) > 18.0:
		return
	_room_press = Vector2(-1.0, -1.0)
	var key := _room.pick(at)
	if not key.is_empty():
		_show_item(key)


## A roster's Frame on the pad.
func _roster_to_pad(m: Campaign.Machine) -> void:
	_to_pad(run.make_unit(m), _fit_key(m))


# ---------------------------------------------------------------- the draft

## The draft, taken in the bay: a tile a Frame, the one chosen on the pad with everything it is
## chosen by under the tiles, and TAKE; BEGIN waits for the third.
func _draft() -> void:
	var offered := Campaign.draft_choices(_db, seed_value)
	_shown = clampi(_shown, 0, maxi(0, offered.size() - 1))
	_title.text = "THE DRAFT"
	_sub.text = "TAKE %d OF %d" % [Campaign.START_MACHINES, offered.size()]
	var tiles: Array = []
	for i in range(offered.size()):
		var id := str(offered[i])
		var t := RunCards.frame_tile(_db, id, _show_frame.bind(i))
		t.chosen = i == _shown
		t.tick = "check" if _picked.has(id) else ""
		tiles.append(t)
	_fixed.add_child(HudTile.grid(tiles, maxi(3, offered.size()), HudTile.TALL))
	if not offered.is_empty():
		var id := str(offered[_shown])
		var u := _db.make_mech(id)
		_to_pad(u, "draft:" + id)
		_say_frame(u)
		var taken := _picked.has(id)
		var b := _bar.also("TAKEN" if taken else "TAKE", _toggle_pick.bind(id), "", taken or _picked.size() < Campaign.START_MACHINES)
		b.glyph = "check" if taken else ""
		b.state_marked = taken
	_bar.offer("BEGIN", "%d/%d" % [_picked.size(), Campaign.START_MACHINES], _picked.size() == Campaign.START_MACHINES)


func _toggle_pick(id: String) -> void:
	if _picked.has(id):
		_picked.erase(id)
	elif _picked.size() < Campaign.START_MACHINES:
		_picked.append(id)
	_refresh_in_place()


## The Frame on the pad: the draft's as it is taken, the roster's in the hangar, where a tap on the
## one already there opens it.
func _show_frame(index: int) -> void:
	if _phase() == "hangar" and index == _shown and index < run.roster.size():
		_open_frame(run.roster[index].uid)
		return
	_shown = index
	_pick = {}
	_refresh()


# ---------------------------------------------------------------- the menu

## Between battles, over the staging ground: how the run stands, a tile a room, and MISSION.
func _hub() -> void:
	_title.text = "CARE"
	_tidy_squad()
	var fronts := run.fronts()
	_sub.text = "THE COUNCIL DEMANDS THE CAPITAL FOUGHT" if run.finale_due() else ("THE FIRST BATTLE: A CITY TO DEFEND" if run.first_battle_pending() else
		("NO RIFT STANDS OPEN" if fronts.is_empty() else "%d FRONT%s OPEN" % [fronts.size(), "" if fronts.size() == 1 else "S"]))
	var wrecks := run.roster.size() - run.ready_machines().size()
	var stock := 0
	for city_id in run.shelf.keys():
		stock += (run.shelf[city_id] as Array).size()
	var rooms := [
		["hangar", "HANGAR", "hangar", "%d FRAME%s" % [run.roster.size(), "" if run.roster.size() == 1 else "S"] if wrecks == 0 else "%d IN THE SHOP" % wrecks, Palette.LOSS if wrecks > 0 else Color(0, 0, 0, 0)],
		["procurement", "PROCUREMENT", "tag", "%d FOR SALE" % stock if stock > 0 else "SOLD OUT", Color(0, 0, 0, 0)],
		["intel", "INTEL", "eye", "THE PARTY, THE CODEX", Color(0, 0, 0, 0)],
		["engineering", "ENGINEERING", "works", "NOT BUILT", Color(0, 0, 0, 0)]]
	if _yard != null:   # the staging ground's own time of day, over the tiles
		_time = Hud.label(_yard.clock_text(), 16, Palette.HUD, Hud.mono())
		_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_fixed.add_child(_time)
	var tiles: Array = []
	for r in rooms:
		var t := HudTile.new(str(r[1]), _show_view.bind(str(r[0])))
		t.wide = true
		t.glyph = str(r[2])
		t.foot = str(r[3])
		t.foot_ink = r[4]
		t.name_size = 24
		t.tag = str(r[0])
		tiles.append(t)
	_fixed.add_child(HudTile.grid(tiles, 2, 100.0))
	_bar.offer("MISSION", "%d FRONT%s" % [fronts.size(), "" if fronts.size() == 1 else "S"])


func _process(_delta: float) -> void:
	if _yard != null and is_instance_valid(_time):
		_time.text = _yard.clock_text()


## What the Convergence is, from the band: the count, how it falls, and what its tiers bring.
func _explain_convergence() -> void:
	if run == null or _info != null:
		return
	var s := _open_info("THE CONVERGENCE  ·  %d" % run.convergence_left())
	var struck := run.fallen_count()
	s.add(_line("The Convergence counts down to the finale. It falls by 1 with every battle fought and with every stand-down."))
	s.add(_line("At 0 the finale is fought at the capital, against the party."))
	s.add(_line("A city that falls takes 1 more off it, for good.%s" % (" %d taken so far." % struck if struck > 0 else ""), Palette.LOSS if struck > 0 else Palette.INK))
	s.add(RunCards.section("ITS TIERS"))
	s.add(_line("A rift opens at the tier the Convergence stands in, and keeps it."))
	s.add(_line("%d rifts stand open at a time in tier %s. Each tier up, 1 more." % [Campaign.RIFTS_BASE + run.tier(), Hud.roman(run.tier() + 1)]))
	s.add(_line("From tier %s a rift brings a guest domain." % Hud.roman(Campaign.GUEST_TIER + 1)))
	s.add(_line("A Frame can be bought up to the tier it stands in: tier %s now." % Hud.roman(run.open_tier())))
	s.add(_line("Inside a tier, every rift fights harder as it falls."))


# ---------------------------------------------------------------- mission select

## The table, and under it the sheet of the city chosen: a front's rift and what a win there
## brings, the capital's gate and the party, or the word to choose one.
func _mission_select() -> void:
	_title.text = "MISSION SELECT"
	_sub.text = "TAP A CITY ON THE TABLE"
	var fronts := run.fronts()
	if fronts.size() == 1 and _front.is_empty():
		_front = str(fronts[0])   # one front is no choice: the finale's, or the last rift open
	elif not run.cities.has(_front):
		_front = ""
	_tidy_squad()
	_standing = _standing and _may_pass()
	if _map != null:
		_map.show_run(run, "" if _standing else _front, _standing)
	if _standing:
		_stand_down_sheet()
		return
	if _front.is_empty():
		_fixed.add_child(RunCards.called("CHOOSE A FRONT" if not fronts.is_empty() else "NO RIFT STANDS OPEN"))
		_offer_stand_down()
		return
	var c: Campaign.City = run.cities[_front]
	if fronts.has(_front):
		var f := run.front(_front)
		_fixed.add_child(RunCards.called(MissionMap.city_name(_db, c), "TIER %s" % Hud.roman(int(f["tier"]) + 1), Callable(), Palette.ENEMY))
		_front_rows(f, _fixed, _across())
		if _forfeits():
			_bar.offer("FORFEIT", "THE CAPITAL STANDS UNDEFENDED")
		else:
			_bar.offer("BRIEFING")   # the squad and the powers are chosen there, before DEPLOY
	elif c.capital:
		_capital_sheet(c)
	else:
		_fixed.add_child(RunCards.called(MissionMap.city_name(_db, c), "GATE %d/%d" % [c.gate, c.gate_max], Callable(), Palette.HULL if c.gate >= c.gate_max else Palette.LOSS))
		_fixed.add_child(_line("Fallen. Its horde marches on the capital." if c.fallen else ("Besieged, and the Council's demand comes first." if not c.rift.is_empty() else "No rift stands open here.")))
		var siege := _siege_word(_front)
		if not siege.is_empty():
			_fixed.add_child(RunCards.plain(siege, Palette.LOSS))
		_offer_stand_down()
		var fix := run.repair_price(_front)
		if fix > 0:
			_bar.offer("REPAIR", "%d SALVAGE" % fix, run.salvage >= fix)


## Whether the finale can only be given up: due, with nobody to field and no salvage to rush a wreck.
## Its front, the only one there is, then offers FORFEIT where a briefing would stand.
func _forfeits() -> bool:
	return run.finale_due() and run.ready_machines().is_empty() and not run.can_rush_any()


## REPAIR on a damaged city with no rift open: its gate whole again for salvage, at once.
func _repair(city_id: String) -> void:
	if run.repair(city_id):
		_save()
	_refresh()


## STAND DOWN at the page's foot, wherever no front is chosen.
func _offer_stand_down() -> void:
	_bar.also("STAND DOWN", _ask_pass, "", _may_pass())


func _may_pass() -> bool:
	return run.state == Campaign.PICK and not run.finale_due() and not run.first_battle_pending() and run.rewards.is_empty()


func _choose_front(id: String) -> void:
	if not run.cities.has(id):
		return
	_front = "" if _front == id and run.fronts().size() != 1 else id
	_standing = false
	_refresh()


## What a front's battle is (the bible's mission map row), its rows in `host`, `room` wide: the
## rift's domain and guest; its ground, how long its gate holds if it is left, and what a win's bonus
## stands at; what its fall does to the domain's road to its final; then its boss and what a win there
## brings, a tile each, a tap on one saying what it is.
func _front_rows(f: Dictionary, host: Node, room: float) -> void:
	var id := str(f["city"])
	var tiles: Array = []
	var gate := "%d/%d" % [int(f["gate"]), int(f["gate_max"])]
	if bool(f["capital"]):
		host.add_child(RunCards.plain("THE FINALE  ·  THE PARTY'S LINE", Palette.ENEMY, 20))
		host.add_child(_facts([["GROUND", BattleMap.shape_name(str(f["ground"]))], ["GATE", gate]]))
		var line := _finale_line()
		for who in line:
			if str(who).is_empty():
				var t := HudTile.new("A STANDING DOMAIN'S BOSS")
				t.glyph = "skull"
				t.glyph_ink = Palette.ENEMY
				t.disabled = true
				tiles.append(t)
			else:
				tiles.append(_foe_tile(str(who), ""))
		host.add_child(HudTile.grid(tiles, 4, HudTile.TALL))
		return
	var domains := _domain_name(str(f["faction"]))
	if not str(f["guest"]).is_empty():
		domains += "  ·  GUEST %s" % _domain_name(str(f["guest"]))
	host.add_child(RunCards.plain(domains, Palette.ENEMY, 20))
	var falls := int(f["falls_in"])
	var full := Campaign.bonus_for(int(f["tier"]), int(f["gate_max"]), int(f["gate_max"]))
	host.add_child(_facts([["GROUND", BattleMap.shape_name(str(f["ground"]))], ["GATE", gate, Palette.HULL], ["FALLS IN", str(falls), Palette.LOSS if falls <= 1 else Palette.INK],
		["WIN BONUS", "%d/%d" % [Campaign.bonus_for(int(f["tier"]), int(f["gate"]), int(f["gate_max"])), full]]]))
	for word in [_final_word(f), _siege_word(id)]:
		if not str(word).is_empty():
			host.add_child(RunCards.plain(str(word), Palette.LOSS if str(word).begins_with("UNDER SIEGE") else Palette.ENEMY, 17))
	var boss := str(f["boss"])
	var offer: Array = f["offer"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(HudTile.GAP))
	if not boss.is_empty():
		row.add_child(_captioned("FINAL" if bool(f["final"]) else "BOSS", Palette.ENEMY, [_foe_tile(boss, "")], room))
	if not offer.is_empty():
		row.add_child(_captioned("A WIN BRINGS" if offer.size() == 1 else "A WIN BRINGS ONE OF", Palette.HUD,
			offer.map(func(it) -> HudTile: return _offer_tile(it, _read_offer.bind(it))), room))
	if row.get_child_count() > 0:
		host.add_child(row)


## Tiles under a caption of their own, each a quarter of `room`, so two such stand beside each other
## as one row of four.
func _captioned(words: String, ink: Color, tiles: Array, room: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size.x = floorf((room - HudTile.GAP * 3.0) / 4.0) * tiles.size() + HudTile.GAP * (tiles.size() - 1)
	v.add_child(Hud.label(words, 17, ink, Hud.display_bold()))
	v.add_child(HudTile.grid(tiles, tiles.size(), HudTile.TALL))
	return v


## A Sprite's tile, a tap opening its codex.
func _foe_tile(id: String, foot: String) -> HudTile:
	var t := RunCards.foe_tile(_db, id, func() -> void: _read_codex(_db.codex_for_foe(_db.make_foe(id))))
	t.foot = foot
	t.foot_ink = Palette.ENEMY
	return t


## Facts in cells across, [caption, value, ink] each.
func _facts(list: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for it in list:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -3)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(Hud.label(str(it[0]), 16, Hud.soft_ink()))
		cell.add_child(Hud.label(str(it[1]).to_upper(), 23, it[2] if it.size() > 2 else Palette.INK, Hud.display_bold()))
		row.add_child(cell)
	return row


## What a city's gate damage does to its maker's shop (Campaign.siege_markup, siege_stock): higher
## prices, and less stock once half the gate is gone; "" for an undamaged city or the capital.
func _siege_word(city_id: String) -> String:
	var k := run.siege_markup(city_id)
	if k <= 1.0:
		return ""
	var word := "UNDER SIEGE  ·  SHOP PRICES +%d%%" % roundi((k - 1.0) * 100.0)
	return word + "  ·  LESS STOCK" if run.siege_stock(city_id) < 1.0 else word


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


## One thing a maker puts up, as a tile: a Frame's portrait, a component's die entry, a module.
func _offer_tile(it: Dictionary, on_pressed: Callable) -> HudTile:
	var id := str(it.get("id", ""))
	match str(it.get("kind", "")):
		"chassis":
			return RunCards.frame_tile(_db, id, on_pressed)
		"module":
			return RunCards.module_tile(_db, id, on_pressed)
		_:
			return RunCards.piece_tile(_db, id, on_pressed)


## What a tile put up on a sheet says: a Frame's codex, or a popup for a piece or a module.
func _read_offer(it: Dictionary) -> void:
	var id := str(it.get("id", ""))
	match str(it.get("kind", "")):
		"chassis":
			_read_codex(_db.codex_for_unit(_db.make_mech(id)))
		"module":
			_read_module(id)
		_:
			_close_info()
			_keep_info(RunCards.read_entry(self, _db, RunCards.face_of(_db, id), RunCards.piece_rules(_db, id)))


## The capital's sheet: its gate, the life of the run, and what each city's fall takes from it;
## and the party, whose line the finale is fought against.
func _capital_sheet(c: Campaign.City) -> void:
	_fixed.add_child(RunCards.called("THE CAPITAL", "GATE %d/%d" % [c.gate, c.gate_max], Callable(), Palette.HULL))
	_fixed.add_child(RunCards.plain("EACH CITY THAT FALLS: -%d" % run.fall_toll(), Palette.LOSS))
	_fixed.add_child(RunCards.section("THE PARTY"))
	_fixed.add_child(_party_tiles())
	_offer_stand_down()


## The party, a tile a domain: its dealt hero, and the domain's road to its final under it.
func _party_tiles() -> GridContainer:
	var tiles: Array = []
	for fid in _db.factions.keys():
		var hero := str(run.party.get(fid, ""))
		if hero.is_empty():
			continue
		var beaten := run.finals_won.has(fid)
		var t := _foe_tile(hero, _road_word(str(fid)))
		t.dim = beaten
		t.tick = "check" if beaten else ""
		tiles.append(t)
	return HudTile.grid(tiles, maxi(4, tiles.size()), HudTile.TALL_FOOT)


## How far a domain's road to its final has come.
func _road_word(fid: String) -> String:
	var n := int(run.bosses_beaten.get(fid, 0))
	return "BEATEN" if run.finals_won.has(fid) else ("FINAL SET" if n >= Campaign.FINAL_AFTER else "BOSSES %d/%d" % [n, Campaign.FINAL_AFTER])


## The finale's line as its sheet shows it, a column a domain: a standing domain's dealt hero
## promoted; "" for a beaten domain's, which goes to a standing domain's boss, drawn as the battle
## opens.
func _finale_line() -> Array:
	var out: Array = []
	for fid in _db.factions.keys():
		var promoted := _db.promoted_form(str(run.party.get(fid, "")))
		out.append(promoted if not run.finals_won.has(fid) else "")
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
	_fixed.add_child(RunCards.called("STAND DOWN?"))
	_fixed.add_child(_line("No battle is fought. The Convergence falls by 1, and every Frame in the shop comes a battle nearer."))
	var left := run.gates_after("")
	for id in left.keys():
		var c: Campaign.City = run.cities[id]
		if int(left[id]) < c.gate:
			_fixed.add_child(RunCards.plain("%s: %s" % [MissionMap.city_name(_db, c), "FALLS" if int(left[id]) <= 0 else "GATE %d, %d LEFT" % [int(left[id]) - c.gate, int(left[id])]], Palette.LOSS))
	_bar.offer("STAND DOWN")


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

## The hangar's floor: the roster, a tile a Frame, the one chosen on the pad and said under the
## tiles, OPEN to its bay; and the stores and the basics, a room each.
func _hangar() -> void:
	_title.text = "THE HANGAR"
	_sub.text = "%d FRAME%s" % [run.roster.size(), "" if run.roster.size() == 1 else "S"]
	_shown = clampi(_shown, 0, maxi(0, run.roster.size() - 1))
	var rooms := HBoxContainer.new()
	rooms.add_theme_constant_override("separation", 10)
	for t in [["inventory", "INVENTORY"], ["basics", "BASICS"]]:
		rooms.add_child(_button(str(t[1]), _show_view.bind(str(t[0]))))
	_fixed.add_child(rooms)
	var tiles: Array = []
	for i in run.roster.size():
		var t := _roster_tile(run.roster[i], _show_frame.bind(i))
		t.chosen = i == _shown
		if t.chosen:
			_shown_tile = t
		tiles.append(t)
	_list.add_child(HudTile.grid(tiles, 4, HudTile.TALL_FOOT))
	if run.roster.is_empty():
		return
	var m: Campaign.Machine = run.roster[_shown]
	var u := run.make_unit(m)
	_roster_to_pad(m)
	_callout.say(RunCards.called(_chassis_name(m.chassis), "TIER %s" % Hud.roman(run.machine_tier(m)), func() -> void: _read_codex(_db.codex_for_unit(u))))
	_callout.say(RunCards.plain(RunCards.make_of(_db, m.chassis) if m.shop <= 0 else _shop_word(m), Palette.LOSS if m.shop > 0 else Color(0, 0, 0, 0)))
	_callout.say(RunCards.numbers(u))
	_bar.offer("OPEN")


## A roster's Frame as a tile: its tier under its name, or how long the shop keeps it.
func _roster_tile(m: Campaign.Machine, on_pressed: Callable) -> HudTile:
	var t := RunCards.frame_tile(_db, m.chassis, on_pressed)
	t.foot = "IN SHOP %d" % m.shop if m.shop > 0 else "TIER %s" % Hud.roman(run.machine_tier(m))
	t.foot_ink = Palette.LOSS if m.shop > 0 else Color(0, 0, 0, 0)
	t.dim = m.shop > 0
	t.tag = m.uid
	return t


func _shop_word(m: Campaign.Machine) -> String:
	return "WRECKED: IN THE SHOP FOR %d BATTLE%s" % [m.shop, "" if m.shop == 1 else "S"]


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


# ---------------------------------------------------------------- a Frame's page

## Open a Frame in its bay. The run as it stands is kept (`_take_ledger`), so the page can be
## discarded: every change on it is made on the run at once and written to the save at SAVE alone.
func _open_frame(uid: int) -> void:
	var m := run.machine(uid)
	if m == null:
		return
	_open_uid = uid
	_shown = run.roster.find(m)
	_stats_open = false
	_take_ledger()
	_show_view("frame")


## What a page may change, as it found it: the purse's salvage, the stores, and every Frame's fit
## and tier (a piece taken off another Frame changes that one too).
func _take_ledger() -> void:
	_built = {}
	_bought = {}
	_ledger = _ledger_now()


func _ledger_now() -> Dictionary:
	var frames := {}
	for m in run.roster:
		frames[m.uid] = {"loadout": m.loadout.duplicate(), "modules": m.modules.duplicate(), "tier": m.tier, "branches": m.branches.duplicate()}
	return {"salvage": run.salvage, "purse": run.ledger.duplicate(), "components": run.components.duplicate(), "modules": run.modules.duplicate(), "shelf": run.shelf.duplicate(true), "frames": frames}


## Whether the page open has changed anything.
func _dirty() -> bool:
	return not _ledger.is_empty() and _ledger_now() != _ledger   # by value: a hash follows the order the keys went in


## The salvage the page's changes come to.
func _bill() -> int:
	return int(_ledger.get("salvage", run.salvage)) - run.salvage


## A basic built or an item bought on this page that no Frame wears is never bought (the flow's
## hole 1): each copy built and lying in the stores over what they held is unmade, its salvage
## back, and each item bought and lying there goes back onto its shelf, in the order the page found
## it in, its price back.
func _settle() -> void:
	if _ledger.is_empty():
		return
	for key in _bought.keys():
		var b: Dictionary = _bought[key]
		var item: Dictionary = b["item"]
		var id := str(item["id"])
		var store: Dictionary = run.components if str(item["kind"]) == "component" else run.modules
		var held := int(((_ledger["components"] if str(item["kind"]) == "component" else _ledger["modules"]) as Dictionary).get(id, 0))
		if int(store.get(id, 0)) <= held:
			continue   # worn: it stays bought
		run.refund(int(b["price"]), str(item["kind"]))
		store[id] = int(store[id]) - 1
		if int(store[id]) == 0:
			store.erase(id)
		var stock: Array = run.shelf.get(str(b["city"]), []) + [item]
		run.shelf[str(b["city"])] = (_ledger["shelf"][str(b["city"])] as Array).duplicate(true).filter(func(it) -> bool: return stock.has(it))
		_bought.erase(key)
	for cid in _built.keys():
		var over := int(run.components.get(cid, 0)) - int((_ledger["components"] as Dictionary).get(cid, 0))
		while int(_built[cid]) > 0 and over > 0:
			run.refund(run.build_price(str(cid)), "build")
			run.components[cid] = int(run.components[cid]) - 1
			if int(run.components[cid]) == 0:
				run.components.erase(cid)
			_built[cid] = int(_built[cid]) - 1
			over -= 1
		if int(_built[cid]) == 0:
			_built.erase(cid)


## The run put back as the page found it.
func _discard() -> void:
	if _ledger.is_empty() or run == null:
		return
	run.salvage = int(_ledger["salvage"])
	run.ledger = (_ledger["purse"] as Dictionary).duplicate()
	run.components = (_ledger["components"] as Dictionary).duplicate()
	run.modules = (_ledger["modules"] as Dictionary).duplicate()
	run.shelf = (_ledger["shelf"] as Dictionary).duplicate(true)
	for m in run.roster:
		var was: Dictionary = (_ledger["frames"] as Dictionary).get(m.uid, {})
		if was.is_empty():
			continue
		m.loadout = (was["loadout"] as Array).duplicate()
		m.modules = (was["modules"] as Array).duplicate()
		m.tier = int(was["tier"])
		m.branches = (was["branches"] as Array).duplicate()
	_ledger = {}
	_built = {}
	_bought = {}


## SAVE: the page's changes are the run's, and the bill is paid.
func _save_frame() -> void:
	_ledger = {}
	_built = {}
	_bought = {}
	_save()
	_show_view("hangar")


func _discard_frame() -> void:
	_discard()
	_bay_of = ""
	_show_view("hangar")


## BACK from a page, and the phone's own back: straight out with nothing changed, else it asks, in a
## popup a tap outside puts away.
func _leave_frame() -> void:
	if not _dirty():
		_ledger = {}
		_show_view("hangar")
		return
	_pick = {}
	_refresh()
	_asking = true
	var s := _open_info("SAVE THE CHANGES?", _bill_word())
	s.closed.connect(func() -> void: _asking = false)
	s.act("DISCARD", _discard_frame)
	s.act("SAVE", _save_frame, true)


## A Frame's page: STATS, its codex and its upgrade; its die, a tile an entry, a hardpoint's opening
## what it may take; its module slots the same; and SAVE with the bill. One of those opened, its
## picker takes the panel, the Frame still on the pad over it. A wreck's page reads the same and
## changes nothing but by its rush.
func _frame_page() -> void:
	var m := run.machine(_open_uid)
	var in_shop := m.shop > 0
	var tier := run.machine_tier(m)
	_title.text = _chassis_name(m.chassis)
	var steps: Array = ["TIER %s" % Hud.roman(tier)]
	for st in _db.branch_steps(m.chassis, m.branches):
		steps.append(str(st["name"]).to_upper())
	_sub.text = "  ·  ".join(steps)
	_roster_to_pad(m)
	if not in_shop:
		match str(_pick.get("kind", "")):
			"hardpoint":
				_pick_hardpoint(m)
				return
			"module":
				_pick_module(m)
				return
	var u := run.make_unit(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_fixed.add_child(row)
	row.add_child(_button("STATS", _toggle_stats, true, _stats_open))
	row.add_child(_button("CODEX", func() -> void: _read_codex(_db.codex_for_unit(u))))
	if not in_shop:
		var up := _button("UPGRADE", _open_upgrade.bind(m.uid), tier < 3 or _bought_up(m) > 0)
		up.under = "TO TIER %s" % Hud.roman(tier + 1) if tier < 3 else "TOP TIER"
		row.add_child(up)
	var fixed_n: int = _db.chassis[m.chassis].get("fixed", []).size()
	_list.add_child(RunCards.die_tiles(_db, u.die.faces, func(i: int) -> void:
		if i < fixed_n or in_shop:
			_read_entry(u, i)
		else:
			_open_hardpoint(m.uid, mini(i - fixed_n, m.loadout.size())), true))
	var held: Array = []
	for i in range(run.module_slots(m)):
		held.append(str(m.modules[i]) if i < m.modules.size() else "")
	if not held.is_empty():
		_list.add_child(_slot_tiles(held, func(i: int) -> void:
			if in_shop:
				_read_module(str(held[i]))
			else:
				_open_module(m.uid, mini(i, m.modules.size())), in_shop))
	if _stats_open:
		_callout.say(RunCards.numbers(u))
		if not u.passive.is_empty():
			_callout.say(RunCards.passive_said(u, _say_across()))
	if in_shop:
		var price := run.rush_price(m.uid)
		_fixed.add_child(RunCards.plain(_shop_word(m) + ". NOTHING ON IT CAN BE CHANGED", Palette.LOSS))
		_bar.also("RUSH", _ask_rush.bind(m.uid), "%d SALVAGE" % price, run.salvage >= price)
	else:
		_bar.offer("SAVE", ("%d SALVAGE" % _bill()) if _bill() > 0 else "", _dirty())


func _bill_word() -> String:
	return "THE BILL  %d SALVAGE OF %d" % [_bill(), int(_ledger.get("salvage", run.salvage))] if _dirty() else "NOTHING CHANGED"


func _toggle_stats() -> void:
	_stats_open = not _stats_open
	_refresh_in_place()


func _close_pick() -> void:
	_pick = {}
	_refresh()


## A hardpoint opened: what it holds, and a tab each for the stores' pieces to fit there, what the
## other Frames wear to take, the basics the hangar would build into it and the shops' pieces, in
## tiles; the one chosen says what it is, and the foot's button puts it on. Each rebuilds the Frame
## on the pad, and the picker stays for the next.
func _open_hardpoint(uid: int, slot: int) -> void:
	_pick = {"kind": "hardpoint", "uid": uid, "slot": slot}
	_refresh()


func _pick_hardpoint(m: Campaign.Machine) -> void:
	var slot := mini(int(_pick["slot"]), m.loadout.size())
	var fixed_n: int = _db.chassis[m.chassis].get("fixed", []).size()
	var held := str(m.loadout[slot]) if slot < m.loadout.size() else ""
	_slot_head("ENTRY %s" % Hud.roman(fixed_n + slot + 1), held, "EMPTY HARDPOINT",
		RunCards.face_of(_db, held) if not held.is_empty() else null, func() -> void: _read_entry(run.make_unit(m), fixed_n + slot))
	var worn: Array = []   # [other, index] of every piece a standing Frame wears
	for other in run.roster:
		if other.uid == m.uid or other.shop > 0:
			continue   # a wreck's kit sits the battle out with it
		for k in other.loadout.size():
			worn.append([other, k])
	var tiles: Array = []
	var none := ""
	match _pick_tabs([["inventory", "INVENTORY", _stored().size()], ["frames", "OTHER FRAMES", worn.size()], ["build", "BUILD", _basics().size()], ["shop", "SHOP", _slot_items("component").size()]]):
		"inventory":
			none = "Nothing in inventory."
			for cid in _stored():
				tiles.append(_pick_tile(str(cid), str(cid), "", "×%d" % int(run.components[cid])))
		"frames":
			none = "No other Frame has a piece fitted."
			for w in worn:
				var other: Campaign.Machine = w[0]
				tiles.append(_pick_tile("%d:%d" % [other.uid, int(w[1])], str(other.loadout[int(w[1])]), _chassis_name(other.chassis)))
		"build":
			for cid in _basics():
				tiles.append(_pick_tile(str(cid), str(cid), "%d" % run.build_price(str(cid)), "", run.salvage >= run.build_price(str(cid))))
		"shop":
			none = "Nothing for sale fits this slot."
			for w in _slot_items("component"):
				tiles.append(_pick_tile(str(w["key"]), str(w["id"]), "%d" % int(w["price"]), "", run.salvage >= int(w["price"])))
	_show_tiles(tiles, none, HudTile.TALL if str(_pick["tab"]) == "inventory" else HudTile.TALL_FOOT)
	if not held.is_empty():
		_bar.also("STRIP", _fit.bind(m.uid, slot, ""))
	_offer_pick(m)


## The callout for the tile chosen in a picker, and the button that puts it on: FIT from the stores,
## TAKE off another Frame, BUILD or BUY at its price.
func _offer_pick(m: Campaign.Machine) -> void:
	var tab := str(_pick.get("tab", ""))
	var word: String = {"inventory": "FIT", "frames": "TAKE", "build": "BUILD", "shop": "BUY"}[tab]
	if _shown_tile == null:
		_pick["take"] = ""
		_bar.offer(word, "", false)
		return
	var id := str(_pick["id"])
	var price := 0
	match tab:
		"build":
			price = run.build_price(id)
		"shop":
			for w in _slot_items(str({"hardpoint": "component", "module": "module"}[str(_pick["kind"])])):
				if str(w["key"]) == str(_pick["take"]):
					price = int(w["price"])
	_say_piece(id, null if _db.modules.has(id) else _db.make_mech(m.chassis, m.uid, Vector2i.ZERO, [id], m.modules.duplicate(), m.branches.duplicate(), m.tier))
	_bar.offer(word, "%d SALVAGE" % price if price > 0 else "", run.salvage >= price)


## The picker's button: the tile chosen, put on.
func _take_pick() -> void:
	var take := str(_pick.get("take", ""))
	if take.is_empty():
		return
	var uid := int(_pick["uid"])
	var slot := int(_pick["slot"])
	var module := str(_pick["kind"]) == "module"
	_pick["take"] = ""
	match str(_pick.get("tab", "")):
		"inventory":
			if module:
				_fit_module(uid, slot, take)
			else:
				_fit(uid, slot, take)
		"frames":
			_take_piece(uid, slot, int(take.get_slice(":", 0)), int(take.get_slice(":", 1)))
		"build":
			_build_into(uid, slot, take)
		"shop":
			_buy_into(uid, slot, take)


func _fit(uid: int, slot: int, component_id: String) -> void:
	if run.fit(uid, slot, component_id):
		if component_id.is_empty() and str(_pick.get("kind", "")) == "hardpoint":
			_pick["slot"] = run.machine(uid).loadout.size()   # stripped, the die closes up: the picker stands on the free hardpoint
	_settle()
	_refresh_in_place()


## A piece taken off another Frame and fitted here: both change, and this page's SAVE keeps both.
func _take_piece(uid: int, slot: int, from_uid: int, from_slot: int) -> void:
	var other := run.machine(from_uid)
	if other == null or from_slot >= other.loadout.size():
		return
	var cid := str(other.loadout[from_slot])
	if run.fit(from_uid, from_slot, ""):
		run.fit(uid, slot, cid)
	_settle()
	_refresh_in_place()


## A basic built straight into the hardpoint: on the bill while it is worn.
func _build_into(uid: int, slot: int, component_id: String) -> void:
	if run.build(component_id):
		_built[component_id] = int(_built.get(component_id, 0)) + 1
		run.fit(uid, slot, component_id)
	_settle()
	_refresh_in_place()


## A module slot opened: what it holds, and the stores' modules and the shops' to fit there.
func _open_module(uid: int, slot: int) -> void:
	_pick = {"kind": "module", "uid": uid, "slot": slot}
	_refresh()


func _pick_module(m: Campaign.Machine) -> void:
	var slot := mini(int(_pick["slot"]), m.modules.size())
	var held := str(m.modules[slot]) if slot < m.modules.size() else ""
	_slot_head("SLOT %s" % Hud.roman(slot + 1), held, "EMPTY MODULE SLOT", null, _read_module.bind(held))
	var tiles: Array = []
	var none := ""
	match _pick_tabs([["inventory", "INVENTORY", _stored_modules().size()], ["shop", "SHOP", _slot_items("module").size()]]):
		"inventory":
			none = "No modules in inventory."
			for mid in _stored_modules():
				tiles.append(_pick_tile(str(mid), str(mid), "", "×%d" % int(run.modules[mid])))
		"shop":
			none = "Nothing for sale fits this slot."
			for w in _slot_items("module"):
				tiles.append(_pick_tile(str(w["key"]), str(w["id"]), "%d" % int(w["price"]), "", run.salvage >= int(w["price"])))
	_show_tiles(tiles, none, HudTile.TALL if str(_pick["tab"]) == "inventory" else HudTile.TALL_FOOT)
	if not held.is_empty():
		_bar.also("STRIP", _fit_module.bind(m.uid, slot, ""))
	_offer_pick(m)


func _fit_module(uid: int, slot: int, module_id: String) -> void:
	if run.fit_module(uid, slot, module_id):
		if module_id.is_empty() and str(_pick.get("kind", "")) == "module":
			_pick["slot"] = run.machine(uid).modules.size()
	_settle()
	_refresh_in_place()


## Every shop's items of a slot's `kind` ("component" or "module").
func _slot_items(kind: String) -> Array:
	return _items_now().filter(func(w) -> bool: return str(w["kind"]) == kind)


## An item bought off its shelf straight into a slot: on the bill while it is worn.
func _buy_into(uid: int, slot: int, key: String) -> void:
	var at := _item_at(key)
	if at.is_empty():
		return
	var city := str(at[0])
	var index := int(at[1])
	var item: Dictionary = (run.shelf[city][index] as Dictionary).duplicate()
	var price := run.shelf_price(item, city)
	if not run.buy(city, index):
		return
	_bought[key] = {"city": city, "item": item, "price": price}
	if str(item["kind"]) == "component":
		run.fit(uid, slot, str(item["id"]))
	else:
		run.fit_module(uid, slot, str(item["id"]))
	_settle()
	_refresh_in_place()


## The tiers a Frame has been bought up on this page.
func _bought_up(m: Campaign.Machine) -> int:
	var was: Dictionary = (_ledger.get("frames", {}) as Dictionary).get(m.uid, {})
	return 0 if was.is_empty() else run.machine_tier(m) - _db.machine_tier(m.chassis, was["branches"], int(was["tier"]))


## The upgrade, in a popup: what the next tier brings, a card a pick to choose between, and its
## price; why it may not be bought now (Campaign.upgrade_error, read with the Frame's first open
## pick); and, for a tier bought on this page, UNDO.
func _open_upgrade(uid: int) -> void:
	var m := run.machine(uid)
	if m == null:
		return
	var tier := run.machine_tier(m)
	var picks: Array = _db.upgrade_picks(m.chassis, m.branches)
	var err := "top tier" if tier >= 3 else run.upgrade_error(uid, str(picks[0]) if not picks.is_empty() else "")
	var s := _open_info("TO TIER %s" % Hud.roman(tier + 1) if tier < 3 else "TIER %s" % Hud.roman(tier), err.to_upper() if tier < 3 else "TOP TIER")
	if _bought_up(m) > 0:
		s.act("UNDO", _undo_upgrade.bind(uid))
	if tier >= 3:
		return
	var price := run.upgrade_price(uid)
	var go: HudButton = s.act("UPGRADE", func() -> void: pass, true, err.is_empty() and picks.size() <= 1)
	go.under = "%d SALVAGE" % price
	var chosen := [str(picks[0]) if picks.size() == 1 else ""]
	go.pressed.connect(func() -> void: _upgrade(uid, chosen[0]))
	if picks.is_empty():
		s.add(_line("The Frame goes up a tier."))
		return
	var cards: Array = []
	for p in picks:
		var step: Dictionary = _db.branch_steps(m.chassis, m.branches + [str(p)]).back()
		var card := HudCard.new(s.room(), str(step["name"]).to_upper())
		card.say(Templates.with_self(str(step["description"]), {"self": str(_db.chassis[m.chassis].get("name", m.chassis))}))
		card.chosen = picks.size() == 1
		card.tag = str(p)
		card.pressed.connect(func() -> void:
			chosen[0] = str(p)
			for c in cards:
				(c as HudCard).chosen = c == card
				(c as HudCard).queue_redraw()
			go.set_enabled(run.upgrade_error(uid, str(p)).is_empty()))
		cards.append(card)
		s.add(card)


func _upgrade(uid: int, pick: String) -> void:
	run.upgrade(uid, pick)
	_refresh_in_place()


## The tiers bought on this page given back: the Frame as the page found it, its salvage back, and
## a module in a slot the upgrade had added back in the stores, or on its shelf if it was bought here.
func _undo_upgrade(uid: int) -> void:
	var m := run.machine(uid)
	var n := _bought_up(m) if m != null else 0
	if n <= 0:
		return
	var was: Dictionary = (_ledger["frames"] as Dictionary)[uid]
	var paid := Campaign.chassis_price_at(run.machine_tier(m)) - Campaign.chassis_price_at(run.machine_tier(m) - n)   # each tier up the difference of its two (Campaign.upgrade_price)
	m.tier = int(was["tier"])
	m.branches = (was["branches"] as Array).duplicate()
	run.refund(paid, "upgrade")
	while m.modules.size() > run.module_slots(m):
		var mid := str(m.modules.pop_back())
		run.modules[mid] = int(run.modules.get(mid, 0)) + 1
	_settle()
	_refresh_in_place()


## A wreck out of the shop now. It spends at once, and a wreck's page has changed nothing else, so
## the run is saved and the page starts again from it (never put back: the rush is paid).
func _rush(uid: int) -> void:
	if run.rush(uid):
		_save()
		if _phase() == "frame":
			_take_ledger()
	_refresh_in_place()


# ---------------------------------------------------------------- the hangar's lists

## The stores: the pieces and modules owned and not fitted, and the Frames, a tab each; the tile
## chosen says what it is, and SELL sells it at once, never on a bill. A piece is built and fitted
## from a Frame's hardpoint.
func _inventory() -> void:
	_title.text = "INVENTORY"
	_sub.text = "OWNED AND NOT FITTED"
	var tabs := _inventory_tabs()
	var tab := _tab_of("inventory", tabs)
	_fixed.add_child(RunCards.tabs(tabs, tab, _show_tab.bind("inventory")))
	var tiles: Array = []
	var none := "Nothing yet. Loot from battles, a maker's offer and purchases land here."
	match tab:
		"component":
			for cid in _stored():
				var t := RunCards.piece_tile(_db, str(cid), _hold.bind(str(cid)))
				t.count = "×%d" % int(run.components[cid])
				tiles.append(t)
		"module":
			for mid in _stored_modules():
				var t := RunCards.module_tile(_db, str(mid), _hold.bind(str(mid)))
				t.count = "×%d" % int(run.modules[mid])
				tiles.append(t)
		"frame":
			_sub.text = "THE ROSTER"
			for m in run.roster:
				var t := _roster_tile(m, _hold.bind(str(m.uid)))
				t.tag = str(m.uid)
				tiles.append(t)
	for t in tiles:
		if str((t as HudTile).tag) == _held:
			(t as HudTile).chosen = true
			_shown_tile = t
	_show_tiles(tiles, none, HudTile.TALL if tab != "frame" else HudTile.TALL_FOOT)
	if _shown_tile == null:
		_held = ""
		_bar.offer("SELL", "", false)
		return
	if tab == "frame":
		var m := run.machine(int(_held))
		var alone := run.roster.size() <= 1
		_callout.say(RunCards.called(_chassis_name(m.chassis), "TIER %s" % Hud.roman(run.machine_tier(m)), func() -> void: _read_codex(_db.codex_for_unit(run.make_unit(m)))))
		_callout.say(RunCards.plain("THE LAST FRAME IS NEVER SOLD" if alone else ("WRECKED: SOLD WITH EVERYTHING FITTED" if m.shop > 0 else RunCards.make_of(_db, m.chassis)), Palette.LOSS if m.shop > 0 and not alone else Color(0, 0, 0, 0)))
		_roster_to_pad(m)
		_bar.offer("SELL", "+%d SALVAGE" % run.sale_price_machine(m.uid) if not alone else "", not alone)
		return
	_say_piece(_held)
	_bar.offer("SELL", "+%d SALVAGE" % run.sale_price({"kind": tab, "id": _held}))


func _inventory_tabs() -> Array:
	return [["component", "COMPONENTS", _stored().size()], ["module", "MODULES", _stored_modules().size()], ["frame", "FRAMES", run.roster.size()]]


## A tile of a list tapped: it says what it is; tapped again, let go.
func _hold(id: String) -> void:
	_held = "" if _held == id else id
	_refresh_in_place()


## SELL: a piece or a module at once; a Frame asks first, since it goes for good.
func _sell_held() -> void:
	if _held.is_empty():
		return
	match _tab_of("inventory", _inventory_tabs()):
		"frame":
			var uid := int(_held)
			var m := run.machine(uid)
			var s := _open_info("SELL THE %s?" % _chassis_name(m.chassis), "+%d SALVAGE" % run.sale_price_machine(uid))
			s.add(_line("It is wrecked, and goes with everything fitted to it." if m.shop > 0 else "What is fitted to it goes back into the inventory."))
			s.act("SELL", _sell_machine.bind(uid), true)
		"module":
			_sell({"kind": "module", "id": _held})
		_:
			_sell({"kind": "component", "id": _held})


## The basics the hangar builds, to read, each with what a copy costs to build at a hardpoint.
func _basics_view() -> void:
	_title.text = "BASICS"
	_sub.text = "BUILT AT A FRAME'S HARDPOINT"
	var tiles: Array = []
	for cid in _basics():
		var t := RunCards.piece_tile(_db, str(cid), _hold.bind(str(cid)))
		t.foot = "%d" % run.build_price(str(cid))
		if str(cid) == _held:
			t.chosen = true
			_shown_tile = t
		tiles.append(t)
	_show_tiles(tiles, "None.", HudTile.TALL_FOOT)
	if _shown_tile != null:
		_callout.say(RunCards.called(_db.component_name(_held).to_upper(), "%d SALVAGE" % run.build_price(_held)))
		_callout.say(RunCards.entry_lines(_db, RunCards.face_of(_db, _held), RunCards.piece_rules(_db, _held), _say_across()))


## Every basic the hangar builds (Campaign.buildable), the highest tier first, then by name.
func _basics() -> Array:
	var basics: Array = run.buildable()
	basics.sort_custom(func(a, b) -> bool: return _db.component_tier(a) > _db.component_tier(b) or (_db.component_tier(a) == _db.component_tier(b) and _db.component_name(a) < _db.component_name(b)))
	return basics


## The shelf as items (Showroom.item), every standing city's in turn, each keyed by its city, kind
## and id: one maker makes a piece, so a key names one thing on the whole shelf.
func _items_now() -> Array:
	var out: Array = []
	for city_id in run.shelf.keys():
		for it in (run.shelf[city_id] as Array):
			var kind := str(it.get("kind", ""))
			var id := str(it.get("id", ""))
			out.append(Showroom.item(_db, "%s|%s|%s" % [city_id, kind, id], kind, id, run.shelf_price(it, str(city_id))))
	return out


## Where an item stands on the shelf now: [city id, index], or [] once it is gone.
func _item_at(key: String) -> Array:
	var parts := key.split("|")
	if parts.size() != 3:
		return []
	var stock: Array = run.shelf.get(parts[0], [])
	for i in range(stock.size()):
		if str(stock[i].get("kind", "")) == parts[1] and str(stock[i].get("id", "")) == parts[2]:
			return [parts[0], i]
	return []


## Can the purse take this item off the shelf: the salvage for it, and a chassis the roster lacks.
func _can_buy(w: Dictionary) -> bool:
	return run.salvage >= int(w["price"]) and (str(w["kind"]) != "chassis" or not run.held_chassis().has(str(w["id"])))


func _sell(it: Dictionary) -> void:
	var sold := run.sell_component(str(it["id"])) if str(it["kind"]) == "component" else run.sell_module(str(it["id"]))
	if sold:
		_save()
	_refresh_in_place()


func _sell_machine(uid: int) -> void:
	if run.sell_machine(uid):
		_squad.erase(uid)
		_save()
	_refresh()


## The stores' pieces, the highest tier first, then by name.
func _stored() -> Array:
	var ids: Array = run.components.keys()
	ids.sort_custom(func(a, b) -> bool: return _db.component_tier(a) > _db.component_tier(b) or (_db.component_tier(a) == _db.component_tier(b) and _db.component_name(a) < _db.component_name(b)))
	return ids


func _stored_modules() -> Array:
	var ids: Array = run.modules.keys()
	ids.sort_custom(func(a, b) -> bool: return _db.module_name(a) < _db.module_name(b))
	return ids


# ---------------------------------------------------------------- the briefing

## A front's briefing, the table still under it: that battle's intel in a popup, the squad, a tile a
## Frame, the commander's powers, and DEPLOY.
func _briefing() -> void:
	if not run.fronts().has(_front):
		_view = "map"
		_refresh()
		return
	_tidy_squad()
	var c: Campaign.City = run.cities[_front]
	var f := run.front(_front)
	_title.text = "BRIEFING"
	_sub.text = "%s  ·  TIER %s" % [MissionMap.city_name(_db, c), Hud.roman(int(f["tier"]) + 1)]
	if _map != null:
		_map.show_run(run, _front, false)
	_fixed.add_child(_button("INTEL ON THE RIFT", _read_front))
	_list.add_child(RunCards.section("THE SQUAD  %d/%d" % [_squad.size(), Campaign.SQUAD]))
	var tiles: Array = []
	for m in run.roster:
		var in_squad := _squad.has(m.uid)
		var t := _roster_tile(m, _toggle_squad.bind(m.uid) if m.shop <= 0 else _ask_rush.bind(m.uid))
		t.tick = Hud.roman(_squad.find(m.uid) + 1) if in_squad else ""
		t.chosen = in_squad
		if not in_squad and m.shop <= 0:
			t.foot = "BENCHED"
			t.foot_ink = Hud.soft_ink()
		tiles.append(t)
	_list.add_child(HudTile.grid(tiles, 4, HudTile.TALL_FOOT))
	_list.add_child(RunCards.section("THE COMMANDER'S POWERS"))
	_list.add_child(_power_tiles(Commander.legal(run.powers, _db), _open_power))
	_bar.offer("DEPLOY", "SQUAD %d/%d" % [_squad.size(), Campaign.SQUAD], not _squad.is_empty())


## The front's sheet over its briefing.
func _read_front() -> void:
	var s := _open_info(MissionMap.city_name(_db, run.cities[_front]), "TIER %s" % Hud.roman(int(run.front(_front)["tier"]) + 1))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	_front_rows(run.front(_front), rows, s.room())
	s.add(rows)


## A wreck's rush, asked first, since it spends at once: at its page's foot and on its tile at a
## briefing.
func _ask_rush(uid: int) -> void:
	var m := run.machine(uid)
	var price := run.rush_price(uid)
	var s := _open_info(_chassis_name(m.chassis), _shop_word(m))
	s.add(_line("A rush brings it out of the shop now."))
	var b := s.act("RUSH", _rush.bind(uid), true, run.salvage >= price)
	b.under = "%d SALVAGE" % price


func _open_power(slot: int) -> void:
	_choose_power(slot, Commander.legal(run.powers, _db), _set_power)


func _set_power(slot: int, power_id: String) -> void:
	if run.set_power(slot, power_id):
		_save()
	_refresh_in_place()


# ---------------------------------------------------------------- the other rooms

## Intel, a tab each: the party and each domain's road to its final, the run's numbers with
## Anathema by domain, and the codex, every Frame and every Sprite (the main menu's CODEX alike).
func _intel() -> void:
	_title.text = "INTEL"
	_sub.text = ""
	var tabs := [["party", "PARTY", -1], ["run", "THE RUN", -1], ["frames", "FRAMES", -1], ["sprites", "SPRITES", -1]]
	var tab := _tab_of("intel", tabs)
	_fixed.add_child(RunCards.tabs(tabs, tab, _show_tab.bind("intel")))
	match tab:
		"party":
			_sub.text = "THE PARTY"
			for fid in _db.factions.keys():
				var hero := str(run.party.get(fid, ""))
				if hero.is_empty():
					continue
				var card := HudCard.new(_across() - Hud.SCROLL_BAR, _foe_name(hero), func() -> void: _read_codex(_db.codex_for_foe(_db.make_foe(hero))))
				card.show_picture(Sprites.combat_foe(hero))
				card.state(_road_word(str(fid)), Palette.ENEMY)
				card.dim = run.finals_won.has(fid)
				card.say("%s  ·  %s" % [_domain_name(str(fid)), "BACK RANK" if str(_db.foes[hero].get("rank", "front")) == "back" else "FRONT RANK"])
				card.tag = hero
				_list.add_child(card)
		"run":
			_sub.text = "THE RUN SO FAR"
			var won := 0
			var kills := 0
			var salvage := 0
			var wrecked := 0
			for r in run.history:
				won += 1 if str(r.get("result", "")) == "won" else 0
				kills += int(r.get("kills", 0))
				salvage += int(r.get("salvage", 0)) + int(r.get("bonus", 0))
				wrecked += (r.get("wrecked", []) as Array).size()
			_list.add_child(_facts([["BATTLES", str(run.history.size())], ["WON", str(won)], ["KILLS", str(kills)]]))
			_list.add_child(_facts([["SALVAGE EARNED", str(salvage)], ["FRAMES WRECKED", str(wrecked)]]))
			_list.add_child(RunCards.section("ANATHEMA"))
			var cells: Array = []
			for fid in _db.factions.keys():
				cells.append([_domain_name(str(fid)), FightSummary.pips(int(run.anathema.get(fid, 0))), Hud.soft_ink() if run.finals_won.has(fid) else Palette.INK])
			_list.add_child(_facts(cells))
		"frames":
			_sub.text = "THE CODEX"
			_list.add_child(RunCards.codex_frames(_db, _codex))
		_:
			_sub.text = "THE CODEX"
			var domain := str(_tabs.get("domain", ""))
			_fixed.add_child(RunCards.domain_tabs(_db, domain, _show_tab.bind("domain")))
			_list.add_child(RunCards.codex_sprites(_db, _codex, domain))


## Engineering: a room of the menu that is not built.
func _engineering() -> void:
	_title.text = "ENGINEERING"
	_sub.text = "NOT BUILT"
	_fixed.add_child(_line("The cities' defences will be raised here."))


## Procurement, the shop: the showroom stood with the shelf as this visit found it (an item bought
## since stands sold), a tab a kind under it, a tile an item with its price, the one chosen thrown
## over the turntable and said under the tiles; BUY takes it. The first item is chosen as the room
## opens, and the next once one is bought.
func _procurement() -> void:
	_title.text = "PROCUREMENT"
	var now := _items_now()
	if _shelf_at != run.turn:
		_shelf_at = run.turn
		_shelf_items = now
	var kinds := {}
	for w in now:
		kinds[str(w["kind"])] = int(kinds.get(str(w["kind"]), 0)) + 1
	var tabs := [["chassis", "FRAMES", int(kinds.get("chassis", 0))], ["component", "COMPONENTS", int(kinds.get("component", 0))], ["module", "MODULES", int(kinds.get("module", 0))]]
	var tab := _tab_of("procurement", tabs)
	if int(kinds.get(tab, 0)) == 0:
		_tabs.erase("procurement")   # the last of a kind bought: on to what is left
		tab = _tab_of("procurement", tabs)
	var here := now.filter(func(w) -> bool: return str(w["kind"]) == tab)
	if not here.any(func(w) -> bool: return str(w["key"]) == _item):
		_item = str(here[0]["key"]) if not here.is_empty() else ""
	if _room != null:
		_room.stock(_shelf_items)
		_room.mark_sold(now)
		_room.feature(_item)
	if now.is_empty():
		_sub.text = "SOLD OUT"
		_fixed.add_child(_line("New stock arrives after the next battle or stand-down."))
		return
	_sub.text = "%d FOR SALE" % now.size()
	_fixed.add_child(RunCards.tabs(tabs, tab, _show_tab.bind("procurement")))
	var tiles: Array = []
	var chosen: Dictionary = {}
	for w in here:
		var t := _offer_tile({"kind": w["kind"], "id": w["id"]}, _show_item.bind(str(w["key"])))
		var ok := _can_buy(w)
		t.foot = "%d" % int(w["price"])
		t.foot_ink = Color(0, 0, 0, 0) if ok else Palette.LOSS
		t.dim = not ok
		t.tag = str(w["key"])
		if str(w["key"]) == _item:
			t.chosen = true
			_shown_tile = t
			chosen = w
		tiles.append(t)
	_list.add_child(HudTile.grid(tiles, 4, HudTile.TALL_FOOT))
	if chosen.is_empty():
		_bar.offer("BUY", "", false)
		return
	var id := str(chosen["id"])
	var city_id := _item.get_slice("|", 0)
	var siege := _siege_word(city_id)
	if str(chosen["kind"]) == "chassis":
		_say_frame(_db.make_mech(id))
	else:
		_say_piece(id)
		_callout.say(RunCards.plain("FROM %s" % MissionMap.city_name(_db, run.cities[city_id])))
	if not siege.is_empty():
		_callout.say(RunCards.plain(siege, Palette.LOSS))
	var owned := str(chosen["kind"]) == "chassis" and run.held_chassis().has(id)
	_bar.offer("BUY", "ON THE ROSTER" if owned else "%d SALVAGE" % int(chosen["price"]), _can_buy(chosen))


## Choose an item: the room throws it over the turntable and its tile, on its own tab, is lit.
func _show_item(key: String) -> void:
	_item = key
	if key.count("|") == 2:
		_tabs["procurement"] = key.get_slice("|", 1)
	_refresh_in_place()


## BUY: the item chosen off its shelf for its price, at once; the next on the shelf is chosen.
func _buy_item() -> void:
	var at := _item_at(_item)
	if not at.is_empty() and run.buy(str(at[0]), int(at[1])):
		_save()
	_refresh_in_place()


# ---------------------------------------------------------------- a battle

## DEPLOY: into the battle at the front chosen, the squad as it stands; or, the finale due with
## nobody to field and no rush to buy, its forfeit.
func _deploy() -> void:
	if _forfeits():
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
	_enter_battle()


## The battle under way, or with none the one the squad opens at the front chosen, made and first
## drawn under the loading cover (LoadingScreen).
func _enter_battle() -> void:
	LoadingScreen.cover(self, "BATTLE", func() -> void:
		if _battle != null:
			return   # entered already: one battle on the glass
		if run.battle == null:
			if run.start_battle(_front, _squad) == null:
				return
			_save()
		var screen: BattleScreen = BATTLE_SCENE.instantiate()
		screen.battle = run.battle   # built in its _ready, once, at the screen's real height
		screen.autosave = _save   # the battle is kept inside the run's save, never in a file of its own
		screen.withdrawable = true   # the battle's menu offers WITHDRAW (Campaign.withdraw)
		screen.back_requested.connect(_on_battle_back)
		screen.quit_requested.connect(func() -> void: quit_requested.emit())
		_battle = screen
		_show_place("")   # nothing behind the battle renders
		_stand_page(false)
		add_child(screen))


## The battle's BACK, from its outcome: under the loading cover, the run takes the result and the
## Convergence falls, then the report over the places drawn again. A battle left undecided stays in
## the save and the host goes back.
func _on_battle_back() -> void:
	if run.battle == null or run.battle.state != Battle.State.DONE:
		_drop_battle()
		_save()
		back_requested.emit()
		return
	LoadingScreen.cover(self, "CAMPAIGN", func() -> void:
		_drop_battle()
		var before := _snapshot()
		var fought := run.battle_city
		_report = run.finish_battle()
		_events = _fall_events(before, fought)
		_front = ""
		_view = "hub"
		_save()
		Sound.music("map")
		_refresh())


func _drop_battle() -> void:
	if _battle != null:
		_battle.queue_free()
		_battle = null
		_stand_page(true)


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
		var falls := "THE CAPITAL FALLS" if bool(r.get("finale", false)) else "THE CITY FALLS"
		_title.text = "RIFT SEALED" if result == "won" else ("WITHDRAWN. %s" % falls if result == "withdrew" else falls)
		_sub.text = "%s  ·  %s" % [MissionMap.city_name(_db, run.cities[str(r.get("city", ""))]), _domain_name(str(r.get("faction", "")))]
		var lines := _battle_lines(r)
		if not lines.is_empty():
			_list.add_child(RunCards.section("THE BATTLE"))
		for line in lines:
			_list.add_child(_line(str(line[0]), line[1]))
	if not _events.is_empty():
		_list.add_child(RunCards.section("THE CONVERGENCE"))
		for e in _events:
			_list.add_child(_line(str(e[0]), e[1]))
	_bar.offer("CONTINUE")


## A finished battle's report in lines, [words, colour]: the gate, what it paid, the caches
## claimed, the Frames wrecked, the Frame that came, and what it did to its domain.
func _battle_lines(r: Dictionary) -> Array:
	var out: Array = []
	var city: Campaign.City = run.cities[str(r["city"])]
	var result := str(r.get("result", ""))
	if bool(r.get("wiped", false)):
		out.append(["EVERY FRAME WRECKED", Palette.LOSS])
	if result == "won":
		out.append(["GATE RESTORED: %d/%d" % [city.gate, city.gate_max], Palette.HULL])
	elif bool(r.get("finale", false)):
		pass   # the capital's own fall is the title's, and takes no toll
	elif result == "withdrew":
		out.append(["THE CITY IS CONCEDED. THE CAPITAL'S GATE -%d" % run.fall_toll(), Palette.LOSS])
	else:
		out.append(["THE CITY FALLS, AND THE BATTLE'S TAKE IS LOST. THE CAPITAL'S GATE -%d" % run.fall_toll(), Palette.LOSS])
	if int(r.get("salvage", 0)) > 0:
		out.append(["SALVAGE +%d" % int(r["salvage"]), Palette.INK])
	if int(r.get("bonus_full", 0)) > 0:
		out.append(["PERFORMANCE BONUS +%d OF %d" % [int(r.get("bonus", 0)), int(r.get("bonus_full", 0))], Palette.GAIN])
	for l in r.get("loot", []):
		var got: Array = []
		for cid in l.get("components", []):
			got.append(_db.component_name(str(cid)).to_upper())
		if not str(l.get("module", "")).is_empty():
			got.append("MODULE: %s" % _db.module_name(str(l["module"])).to_upper())
		if not got.is_empty():
			out.append(["%s: %s" % [str(_db.loot.get(str(l.get("kind", "")), {}).get("name", l.get("kind", ""))).to_upper(), ", ".join(got)], Palette.INK])
	for uid in r.get("wrecked", []):
		var m := run.machine(int(uid))
		if m != null:
			out.append(["%s WRECKED: IN THE SHOP FOR THE NEXT BATTLE" % _chassis_name(m.chassis), Palette.LOSS])
	if r.has("sent"):
		out.append(["%s ARRIVES FROM THE DRAFT" % _chassis_name(str(r["sent"])), Palette.INK])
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

## A won battle's choice, the one owed (Campaign.reward), taken in the bay: what the city's maker
## put up, a tile each, one taken. The one chosen says what it is under the tiles, and a Frame of
## them stands on the pad.
func _reward() -> void:
	var r := run.reward()
	var choices: Array = r.get("choices", [])
	var maker := _maker_name(str(r.get("maker", ""))).to_upper()
	_title.text = "A FOURTH FRAME" if run.history.size() == 1 and choices.all(func(it) -> bool: return str(it.get("kind", "")) == "chassis") else "THE MAKER'S OFFER"
	_sub.text = "%s PUTS UP %d  ·  TAKE ONE, FREE" % [maker, choices.size()] if choices.size() > 1 else "%s  ·  FREE" % maker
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
	var tiles: Array = []
	for i in range(choices.size()):
		var t := _offer_tile(choices[i], _select_reward.bind(i))
		t.foot = str({"chassis": "FRAME", "module": "MODULE"}.get(str(choices[i]["kind"]), "COMPONENT"))
		t.chosen = i == _choice
		tiles.append(t)
	if tiles.size() > 1:
		_fixed.add_child(HudTile.grid(tiles, maxi(3, tiles.size()), HudTile.TALL_FOOT))
	var made := _choice >= 0 and _choice < choices.size()
	if not made:
		_callout.say(_line("Tap one to read it."))
	elif str(choices[_choice]["kind"]) == "chassis":
		_say_frame(_db.make_mech(str(choices[_choice]["id"])))
	else:
		_say_piece(str(choices[_choice]["id"]))
	_bar.offer("TAKE", "", made)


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
	_list.add_child(_line(("The party's line is broken at the capital. " if run.won else "The capital's gate is down. ") + "%d of %d cities stand." % [standing, run.cities.size() - 1]))
	_bar.offer("MAIN MENU")


## The phone's own back does what BACK does: a popup first, then the page. With no BACK on the page
## (the hub, a report, a choice owed) it opens the menu, whose QUIT is the way out of the run, saved.
func _unhandled_input(event: InputEvent) -> void:
	if _battle != null or not event.is_action_pressed("ui_cancel"):
		return
	if _codex.is_open():
		_codex.close()
	elif _info != null:
		_close_info()
	elif _bar.back.visible:
		_on_back()
	else:
		_open_menu()   # with nothing to go back from (Ryan, 22 December: "should open the menu, not quit")
	if is_inside_tree():
		get_viewport().set_input_as_handled()
