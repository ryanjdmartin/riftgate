class_name CampaignScreen
extends Control

## The campaign's screens between its battles, a first cut (11 December; sim/campaign.gd, the
## bible's section 3): the draft (the tender, take three), the mission map (the capital centred and
## the four cities round it, each front a card of words, the party's card under them), the hangar
## (the squad, each machine's hardpoints refitted from the stores, its upgrade, a wreck rushed, the
## capital's gate repaired), a battle's report with what the turn's end did, the first battle's
## offer, and the run's end. A battle is the battle screen's. It shows the run's rules as they
## run and builds no verb of its own: what the campaign does not run yet (the offers after the
## first, a token unpacked, building from a blueprint, procurement, modules) has no place here.
## Built in code, 720 wide like the other screens; the run saves after every change and resumes
## where it stood, a battle under way included. Its words are screen furniture, as the quick
## campaign's are, until the flow settles.

signal back_requested   # LEAVE, or BACK at the run's end: the host goes back; the run stays saved
signal quit_requested   # QUIT from a battle's menu: the same

const BATTLE_SCENE := preload("res://game/battle/battle_screen.tscn")
const ROW := FaceListView.ROW
const SIDE_BTN := RunCards.SIDE_BTN
const REPAIR_STEP := 10   # the gate points the hangar's smaller repair buys

var run: Campaign = null          # null while the draft waits: the run is made by its picks
var seed_value: int = 1           # the seed a drafted run is made on
var powers: Array = []            # the commander's powers a drafted run brings (Campaign.powers)
var autosave_enabled := false     # the harness turns it on; tests and standalone runs never write
var save_path: String = SaveGame.RUN_PATH

var _db: ContentDB
var _title: Label
var _sub: Label
var _scroll: ScrollContainer
var _content: VBoxContainer
var _bar: HBoxContainer
var _map_tab: HudButton
var _hangar_tab: HudButton
var _pass: HudButton
var _primary: HudButton
var _codex: CodexBox
var _chooser: Control = null
var _battle: BattleScreen = null
var _view := "map"         # between battles: the map or the hangar
var _front := ""           # the front chosen, a city id; "" for none
var _squad: Array = []     # the machines deploying, roster uids in the order they deploy
var _benched: Array = []   # the ready machines the player took off the squad, so no refresh puts them back
var _picked: Array = []    # the draft's picks, in order
var _choice := -1          # the offered machine selected, -1 for none
var _report: Dictionary = {}   # the battle just ended (Campaign.finish_battle's), or {"passed": true}, while its report shows
var _events: Array = []        # what the turn's end did, a line each: [words, colour]


## Build out of the tree (the tests): over a run, or with none over the draft of `seed_arg`. In
## the tree `_ready` builds again at the glass's real height and safe bands.
func setup(r: Campaign, seed_arg: int = 1) -> void:
	run = r
	seed_value = seed_arg
	_build()


func _ready() -> void:
	Settings.apply()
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
		c.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_db = run.db if run != null else ContentDB.load_default()
	var bg := ColorRect.new()
	bg.color = Palette.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var ins := Hud.safe_insets(self)
	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_constant_override("margin_left", 24)
	frame.add_theme_constant_override("margin_right", 24)
	frame.add_theme_constant_override("margin_top", 20 + int(ins.x))
	frame.add_theme_constant_override("margin_bottom", 20 + int(ins.y))
	add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	frame.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	head.add_child(titles)
	_title = Hud.label("", 32, Palette.INK, Hud.display_bold())
	titles.add_child(_title)
	_sub = Hud.label("", 15, Palette.HUD, Hud.mono())
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(_sub)
	var leave := HudButton.new("LEAVE", func() -> void: back_requested.emit())
	leave.ghost = true
	leave.font_size = 18
	leave.custom_minimum_size = Vector2(120, 52)
	leave.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(leave)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 16   # a finger's tap on a card is not a scroll
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	_scroll.add_child(_content)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 10)
	col.add_child(_bar)
	_map_tab = _bar_button("MAP", _show_view.bind("map"))
	_hangar_tab = _bar_button("HANGAR", _show_view.bind("hangar"))
	_pass = _bar_button("PASS THE TURN", _ask_pass)
	_pass.ghost = true
	_primary = HudButton.new("", _on_primary)
	_primary.filled = true
	_primary.font_size = 24
	_primary.custom_minimum_size = Vector2(0, 66)
	col.add_child(_primary)
	_codex = CodexBox.new()
	add_child(_codex)
	_refresh()


func _bar_button(text: String, on_pressed: Callable) -> HudButton:
	var b := HudButton.new(text, on_pressed)
	b.font_size = 18
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.add_child(b)
	return b


## Which view stands: the draft before a run is made, a report while one waits to be read, the
## first battle's offer while its choice waits, the run's end, and between battles the map or the
## hangar. A battle under way is the battle screen's, over this one.
func _phase() -> String:
	if run == null:
		return "draft"
	if not _report.is_empty():
		return "report"
	if run.state == Campaign.OVER:
		return "over"
	if not run.machine_offer.is_empty():
		return "offer"
	return _view


## Every view from the run as it stands.
func _refresh() -> void:
	_close_chooser()
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_primary.badge = ""
	_primary.set_enabled(true)
	var phase := _phase()
	_bar.visible = phase == "map" or phase == "hangar"
	match phase:
		"draft":
			_draft()
		"report":
			_show_report()
		"offer":
			_offer()
		"over":
			_over()
		"hangar":
			_hangar()
		_:
			_map()
	Hud.pass_touches(_content)   # a drag scrolls from anywhere on it, the cards and their buttons too
	_scroll.scroll_vertical = 0


## A view drawn again where the finger left it.
func _refresh_in_place() -> void:
	var keep := _scroll.scroll_vertical
	_refresh()
	_scroll.set_deferred("scroll_vertical", keep)


func _show_view(view: String) -> void:
	_view = view
	_refresh()


func _on_primary() -> void:
	match _phase():
		"draft":
			if _picked.size() == Campaign.START_MACHINES:
				run = Campaign.new(seed_value, _picked)
				run.powers = powers.duplicate()
				_picked = []
				_save()
				_refresh()
		"report":
			_report = {}
			_events = []
			_refresh()
		"offer":
			if _choice >= 0 and run.take_machine(_choice) != null:
				_choice = -1
				_save()
				_refresh()
		"over":
			if autosave_enabled:
				SaveGame.clear(save_path)
			back_requested.emit()
		_:
			_deploy()


func _save() -> void:
	if not autosave_enabled or run == null:
		return
	if run.state == Campaign.OVER:
		SaveGame.clear(save_path)
	else:
		SaveGame.save_campaign(run, save_path)


# ---------------------------------------------------------------- the draft

func _draft() -> void:
	_title.text = "THE TENDER"
	_sub.text = "TAKE THREE  %d/%d" % [_picked.size(), Campaign.START_MACHINES]
	_content.add_child(RunCards.hint("Each city's maker tenders one machine. Three are taken; the first battle brings a fourth."))
	for id in Campaign.tender(_db, seed_value):
		var picked := _picked.has(id)
		var u := _db.make_mech(str(id))
		var card := RunCards.machine_panel(_db, u, picked)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var pick := HudButton.new("TAKEN" if picked else "TAKE", _toggle_pick.bind(str(id)))
		pick.filled = picked
		pick.custom_minimum_size = Vector2(0, 52)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.set_enabled(picked or _picked.size() < Campaign.START_MACHINES)
		row.add_child(pick)
		row.add_child(RunCards.codex_button(_db, _codex, u))
		card.get_child(0).add_child(row)
		_content.add_child(card)
	_primary.text = "BEGIN"
	_primary.badge = "%d/%d" % [_picked.size(), Campaign.START_MACHINES]
	_primary.set_enabled(_picked.size() == Campaign.START_MACHINES)


func _toggle_pick(id: String) -> void:
	if _picked.has(id):
		_picked.erase(id)
	elif _picked.size() < Campaign.START_MACHINES:
		_picked.append(id)
	_refresh_in_place()


# ---------------------------------------------------------------- the mission map

func _map() -> void:
	_head()
	var fronts := run.fronts()
	if fronts.size() == 1:
		_front = str(fronts[0])   # one front is no choice: the finale's, or the last rift open
	elif not fronts.has(_front):
		_front = ""
	_tidy_squad()
	var map := FrontMap.new()
	map.run = run
	map.db = _db
	map.chosen = _front
	map.custom_minimum_size = Vector2(0, FrontMap.HEIGHT)
	map.city_tapped.connect(_choose_front)
	_content.add_child(map)
	if fronts.is_empty():
		_content.add_child(RunCards.hint("No rift stands open. The turn can only be passed."))
	var left := run.gates_after(_front)
	for id in fronts:
		_content.add_child(_front_card(str(id), left))
	_content.add_child(RunCards.section("THE PARTY"))
	_content.add_child(_party_card())
	_foot()


## The title, the line under it and the bar's buttons, the same over the map and the hangar.
func _head() -> void:
	if run.finale_due():
		_title.text = "THE FINALE"
	elif run.first_battle_pending():
		_title.text = "THE FIRST BATTLE"
	else:
		_title.text = "TURN %d" % (run.turn + 1)
	_sub.text = "%s  ·  SALVAGE %d  ·  FAVOUR %d" % ["THE HANGAR" if _view == "hangar" else "THE FRONTS", run.salvage, run.favour]
	_map_tab.filled = _view == "map"
	_hangar_tab.filled = _view == "hangar"
	_map_tab.queue_redraw()
	_hangar_tab.queue_redraw()
	_pass.set_enabled(_may_pass())


## The primary button under the map and the hangar: the battle at the front chosen, or what
## stands in its way.
func _foot() -> void:
	if run.ready_machines().is_empty() and run.finale_due() and run.favour < Campaign.RUSH_PRICE:
		_primary.text = "THE CAPITAL STANDS UNDEFENDED"   # nobody to field and no Favour to rush a wreck: the finale is forfeit
		return
	if _front.is_empty():
		_primary.text = "CHOOSE A FRONT"
		_primary.set_enabled(false)
		return
	_primary.text = "DEFEND %s" % _city_name(_front)
	_primary.badge = "%d/%d" % [_squad.size(), Campaign.SQUAD]
	_primary.set_enabled(not _squad.is_empty())


func _may_pass() -> bool:
	return run.state == Campaign.PICK and not run.finale_due() and not run.first_battle_pending() and run.machine_offer.is_empty()


func _choose_front(id: String) -> void:
	if not run.fronts().has(id):
		return
	_front = "" if _front == id and run.fronts().size() > 1 else id
	_refresh_in_place()


## A front's card (the bible's mission map row): its city, the rift's tier and its ground, its
## domain and guest, its boss, and how long its gate holds if it is left; under the front chosen,
## what this turn's end takes from each of the others.
func _front_card(id: String, left: Dictionary) -> HudPanel:
	var f := run.front(id)
	var chosen := id == _front
	var panel := HudPanel.new(16.0)
	if not chosen:
		panel.border = Color(Palette.HUD, 0.45)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := Hud.label(_city_name(id), 26, Palette.INK, Hud.display_bold())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	if run.fronts().size() > 1:
		var pick := HudButton.new("CHOSEN" if chosen else "CHOOSE", _choose_front.bind(id))
		pick.filled = chosen
		pick.font_size = 18
		pick.custom_minimum_size = Vector2(150, 48)
		head.add_child(pick)
	box.add_child(Hud.label("TIER %s  ·  %s" % [Hud.roman(int(f["tier"]) + 1), BattleMap.shape_name(str(f["ground"]))], 14, Palette.MUTED, Hud.mono()))
	if bool(f["capital"]):
		box.add_child(Hud.label("THE PARTY'S LINE", 20, Palette.ENEMY, Hud.display_bold()))
		box.add_child(_wrapped(", ".join(_finale_names()), 17, Palette.INK))
	else:
		var domains := _domain_name(str(f["faction"]))
		if not str(f["guest"]).is_empty():
			domains += "  ·  GUEST %s" % _domain_name(str(f["guest"]))
		box.add_child(Hud.label(domains, 20, Palette.ENEMY, Hud.display_bold()))
		var boss := str(f["boss"])
		if not boss.is_empty():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			box.add_child(row)
			var who := Hud.label("%s  %s" % ["FINAL" if bool(f["final"]) else "BOSS", _foe_name(boss)], 18, Palette.INK)
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(who)
			var cx := HudButton.new("CODEX", func() -> void: _codex.open(_db.codex_for_foe(_db.make_foe(boss))))
			cx.ghost = true
			cx.font_size = 17
			cx.custom_minimum_size = Vector2(120, 44)
			row.add_child(cx)
	# The gate: what it holds, and what leaving it costs.
	var gate := "GATE %d/%d" % [int(f["gate"]), int(f["gate_max"])]
	if bool(f["capital"]):
		box.add_child(Hud.label(gate, 17, Palette.HULL, Hud.mono()))
	else:
		var falls := int(f["falls_in"])
		box.add_child(Hud.label("%s  ·  LEFT ALONE IT FALLS IN %d TURN%s" % [gate, falls, "" if falls == 1 else "S"], 15,
			Palette.LOSS if falls <= 1 else Palette.HULL, Hud.mono()))
		if not _front.is_empty() and not chosen and left.has(id):
			var after := int(left[id])
			box.add_child(Hud.label("THIS TURN: IT FALLS" if after <= 0 else "THIS TURN: GATE %d" % after, 15, Palette.LOSS, Hud.mono()))
	if run.first_battle_pending():
		box.add_child(_wrapped("Won, %s puts up three machines and one joins the squad." % _maker_name(id), 16, Palette.MUTED))
	return panel


## The finale's line as its card names it, a column a domain: a standing domain's dealt hero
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


## The party (Campaign.party): each domain's dealt hero, its place in the line, and how near its
## final stands: its bosses beaten of the three that set it, the final set, the domain beaten.
func _party_card() -> HudPanel:
	var panel := HudPanel.new(16.0)
	panel.border = Color(Palette.ENEMY, 0.6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	for fid in _db.factions.keys():
		var hero := str(run.party.get(fid, ""))
		if hero.is_empty():
			continue
		var beaten := run.finals_won.has(fid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var ink := Palette.MUTED if beaten else Palette.INK
		var dom := Hud.label(_domain_name(str(fid)), 18, Palette.MUTED if beaten else Palette.ENEMY, Hud.display_bold())
		dom.custom_minimum_size = Vector2(170, 0)
		row.add_child(dom)
		var who := Hud.label("%s  ·  %s" % [_foe_name(hero), "BACK" if str(_db.foes[hero].get("rank", "front")) == "back" else "FRONT"], 17, ink)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		row.add_child(who)
		var n := int(run.bosses_beaten.get(fid, 0))
		var state := "BEATEN" if beaten else ("FINAL SET" if n >= Campaign.FINAL_AFTER else "BOSSES %d/%d" % [n, Campaign.FINAL_AFTER])
		var tag := Hud.label(state, 14, ink, Hud.mono())
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(tag)
	return panel


## PASS THE TURN asks first, with what the turn's end takes.
func _ask_pass() -> void:
	if not _may_pass():
		return
	var options: Array = []
	var left := run.gates_after("")
	for id in left.keys():
		var c: Campaign.City = run.cities[id]
		if int(left[id]) == c.gate:
			continue
		options.append(["%s: %s" % [_city_name(str(id)), "FALLS" if int(left[id]) <= 0 else "GATE %d, %d LEFT" % [int(left[id]) - c.gate, int(left[id])]], null, RunCards.NO_PICK])
	options.append(["No battle is fought. Every machine in the shop comes a battle nearer.", null, "pass"])
	_close_chooser()
	_chooser = RunCards.chooser(self, "PASS THE TURN?", options, func(_id: String) -> void: _pass_turn(), _close_chooser, "PASS")


func _pass_turn() -> void:
	var before := _snapshot()
	if not run.pass_turn():
		_close_chooser()
		return
	_report = {"passed": true}
	_events = _turn_events(before, "")
	_front = ""
	_save()
	_refresh()


# ---------------------------------------------------------------- the hangar

func _hangar() -> void:
	_head()
	_tidy_squad()
	_content.add_child(RunCards.section("THE SQUAD  %d/%d" % [_squad.size(), Campaign.SQUAD]))
	_content.add_child(RunCards.hint("Up to four ready machines deploy, in this order. Tap SWAP beside an entry to fit a piece from the stores."))
	for m in run.roster:
		_content.add_child(_hangar_card(m))
	_content.add_child(RunCards.section("THE STORES"))
	_content.add_child(_stores())
	_content.add_child(RunCards.section("THE CAPITAL'S GATE"))
	_content.add_child(_gate_card())
	_foot()


## The machines deploying, in order: a machine gone to the shop leaves the squad, and every ready
## machine the player has not benched joins it while it has room (a machine just arrived, or out
## of the shop, deploys unasked). With nobody left in it, the bench is forgotten.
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


func _hangar_card(m: Campaign.Machine) -> HudPanel:
	var u := _db.make_mech(m.chassis, m.uid, Vector2i.ZERO, m.loadout.duplicate(), [], m.branches.duplicate(), m.tier)
	var in_shop := m.shop > 0
	var in_squad := _squad.has(m.uid)
	var panel := HudPanel.new(16.0)
	if not in_squad:
		panel.border = Color(Palette.MUTED, 1.0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := Hud.label(u.display_name.to_upper(), 26, Palette.INK if in_squad else Palette.MUTED, Hud.display_bold())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	if in_shop:
		var rush := HudButton.new("RUSH", _rush.bind(m.uid))
		rush.font_size = 18
		rush.custom_minimum_size = Vector2(150, 48)
		rush.set_enabled(run.favour >= Campaign.RUSH_PRICE)
		head.add_child(rush)
	else:
		var place := _squad.find(m.uid)
		var toggle := HudButton.new(("SQUAD %s" % Hud.roman(place + 1)) if in_squad else "BENCH", _toggle_squad.bind(m.uid))
		toggle.filled = in_squad
		toggle.font_size = 18
		toggle.custom_minimum_size = Vector2(150, 48)
		toggle.set_enabled((in_squad and _squad.size() > 1) or (not in_squad and _squad.size() < Campaign.SQUAD))
		head.add_child(toggle)
	head.add_child(RunCards.codex_button(_db, _codex, u))
	var tier := run.machine_tier(m)
	box.add_child(Hud.label(RunCards.plate(_db, m.chassis), 14, Palette.MUTED, Hud.mono()))
	var steps: Array = ["MACHINE TIER %s" % Hud.roman(tier)]
	for s in _db.branch_steps(m.chassis, m.branches):
		steps.append(str(s["name"]).to_upper())
	box.add_child(Hud.label("  ·  ".join(steps), 14, Palette.INK, Hud.mono()))
	if in_shop:
		box.add_child(Hud.label("WRECKED: IN THE SHOP FOR %d BATTLE%s  ·  A RUSH IS %d FAVOUR" % [m.shop, "" if m.shop == 1 else "S", Campaign.RUSH_PRICE], 15, Palette.LOSS, Hud.mono()))
	# The die, an entry a row; a hardpoint row carries FIT or SWAP.
	var fixed_n: int = _db.chassis[m.chassis].get("fixed", []).size()
	var faces: Array = u.die.faces
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	box.add_child(rows)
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
		var slot := mini(i - fixed_n, m.loadout.size())
		var empty: bool = faces[i].component.is_empty()
		var b := HudButton.new("FIT" if empty else "SWAP", _open_hardpoint.bind(m.uid, slot, i))
		b.font_size = 17
		b.ghost = not empty
		b.position = Vector2(0, (ROW - SIDE_BTN.y) * 0.5)
		b.size = SIDE_BTN
		cell.add_child(b)
	if tier < 3:
		box.add_child(_upgrade_row(m, tier))
	return panel


## The upgrade's button on a machine's card: the tier it buys and its price, and under it why it
## may not be bought now (Campaign.upgrade_error, read with the machine's first open pick).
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
	var picks: Array = _db.upgrade_picks(m.chassis, m.branches)
	if picks.is_empty():
		_upgrade(uid, "")
		return
	var options: Array = []
	for p in picks:
		var step: Dictionary = _db.branch_steps(m.chassis, m.branches + [str(p)]).back()
		options.append(["%s\n%s" % [str(step["name"]).to_upper(), Templates.with_self(str(step["description"]), {"self": str(_db.chassis[m.chassis].get("name", m.chassis))})], null, str(p)])
	_close_chooser()
	_chooser = RunCards.chooser(self, "%s  ·  TO TIER %s" % [str(_db.chassis[m.chassis].get("name", m.chassis)).to_upper(), Hud.roman(run.machine_tier(m) + 1)],
		options, func(pick: String) -> void: _upgrade(uid, pick), _close_chooser, "TAKE")


func _upgrade(uid: int, pick: String) -> void:
	if run.upgrade(uid, pick):
		_save()
	_refresh_in_place()


func _rush(uid: int) -> void:
	if run.rush(uid):
		_save()
	_refresh_in_place()


func _stores() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var ids := _stored()
	if ids.is_empty():
		box.add_child(RunCards.hint("Nothing yet: a cache claimed in a battle brings its pieces here."))
		return box
	var faces: Array = []
	var labels: Array = []
	for cid in ids:
		faces.append(RunCards.face_of(_db, str(cid)))
		labels.append(_stored_label(str(cid)))
	box.add_child(RunCards.face_list(faces, labels, false))
	return box


## The stores' pieces, the highest tier first, then by name.
func _stored() -> Array:
	var ids: Array = run.components.keys()
	ids.sort_custom(func(a, b) -> bool: return _db.component_tier(a) > _db.component_tier(b) or (_db.component_tier(a) == _db.component_tier(b) and _db.component_name(a) < _db.component_name(b)))
	return ids


func _stored_label(cid: String) -> String:
	return "%s  ·  T%d  ·  ×%d" % [_db.component_name(cid).to_upper(), _db.component_tier(cid), int(run.components[cid])]


## The pieces a hardpoint may take: the stores', best first; STRIP when it holds one.
func _open_hardpoint(uid: int, slot: int, entry: int) -> void:
	var m := run.machine(uid)
	var options: Array = []
	if slot < m.loadout.size():
		options.append(["LEAVE EMPTY", null, ""])
	for cid in _stored():
		options.append([_stored_label(str(cid)), RunCards.face_of(_db, str(cid)), str(cid)])
	if options.is_empty():
		options.append(["NOTHING IN THE STORES", null, RunCards.NO_PICK])
	_close_chooser()
	_chooser = RunCards.chooser(self, "%s  ·  ENTRY %s" % [str(_db.chassis[m.chassis].get("name", m.chassis)).to_upper(), Hud.roman(entry + 1)], options,
		func(id: String) -> void: _fit(uid, slot, id), _close_chooser)


func _fit(uid: int, slot: int, component_id: String) -> void:
	if run.fit(uid, slot, component_id):
		_save()
	_refresh_in_place()


## The capital's gate, the one priced repair: REPAIR_STEP points, or all the salvage buys.
func _gate_card() -> Control:
	var cap := run.capital()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(Hud.label("GATE %d/%d  ·  %d SALVAGE A POINT" % [cap.gate, cap.gate_max, Campaign.REPAIR_COST], 15, Palette.HULL, Hud.mono()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var missing := cap.gate_max - cap.gate
	var some := mini(REPAIR_STEP, missing)
	var all := mini(missing, run.salvage / Campaign.REPAIR_COST)
	for points in [some, all]:
		var b := HudButton.new("REPAIR %d  ·  %d SALVAGE" % [points, points * Campaign.REPAIR_COST], _repair.bind(points))
		b.font_size = 18
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_enabled(points > 0 and run.salvage >= points * Campaign.REPAIR_COST)
		row.add_child(b)
	return box


func _repair(points: int) -> void:
	if run.repair_capital(points * Campaign.REPAIR_COST) > 0:
		_save()
	_refresh_in_place()


func _close_chooser() -> void:
	if _chooser != null:
		_chooser.queue_free()
		_chooser = null


# ---------------------------------------------------------------- a battle

## The primary button under the map and the hangar: into the battle at the front chosen, the
## squad as it stands; or, the finale due with nobody to field and no rush to buy, its forfeit.
func _deploy() -> void:
	if run.ready_machines().is_empty() and run.finale_due() and run.favour < Campaign.RUSH_PRICE:
		var before := _snapshot()
		if run.forfeit_finale():
			_report = {"passed": true, "forfeit": true}
			_events = _turn_events(before, "")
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
	add_child(screen)


## The battle's BACK, from its outcome: the run takes the result and ends the turn, then the
## report. A battle left undecided stays in the save and the host goes back.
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
	_events = _turn_events(before, fought)
	_front = ""
	_view = "map"
	_save()
	Sound.music("map")
	_refresh()


# ---------------------------------------------------------------- the report

## Every city as it stands, to read the turn's end against (the run tells a battle's result in
## its report and nothing of what the turn then did).
func _snapshot() -> Dictionary:
	var out := {"due": run.finale_due(), "tier": run.tier(), "cities": {}}
	for c in run.cities.values():
		out["cities"][c.id] = {"gate": c.gate, "fallen": c.fallen, "rift": not c.rift.is_empty()}
	return out


## What the turn's end did since `before`, a line each, [words, colour]: the fronts left alone
## bled or fallen, the capital drained, the rifts opened, a tier's rifts opening and the finale
## coming due. The city fought at is the report's own.
func _turn_events(before: Dictionary, fought: String) -> Array:
	var out: Array = []
	for c in run.cities.values():
		var was: Dictionary = before["cities"][c.id]
		var name := _city_name(c.id)
		if c.id != fought:
			if c.fallen and not bool(was["fallen"]):
				out.append(["%s FALLS%s" % [name, "" if c.capital else ", LEFT ALONE"], Palette.LOSS])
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
		_title.text = "THE CAPITAL IS FORFEIT" if bool(r.get("forfeit", false)) else "A TURN PASSES"
		_sub.text = "NO BATTLE FOUGHT"
	else:
		var result := str(r.get("result", ""))
		_title.text = "RIFT SEALED" if result == "won" else ("THE CITY HOLDS" if result == "held" else "THE CITY FALLS")
		_sub.text = "%s  ·  %s" % [_city_name(str(r.get("city", ""))), _domain_name(str(r.get("faction", "")))]
		_content.add_child(RunCards.section("THE BATTLE"))
		for line in _battle_lines(r):
			_content.add_child(_wrapped(str(line[0]), 18, line[1]))
	if not _events.is_empty():
		_content.add_child(RunCards.section("THE TURN"))
		for e in _events:
			_content.add_child(_wrapped(str(e[0]), 18, e[1]))
	_primary.text = "CONTINUE"


## A finished battle's report in lines, [words, colour]: the gate, what it paid, the caches
## claimed, the machines wrecked, the machine that came, and what it did to its domain.
func _battle_lines(r: Dictionary) -> Array:
	var out: Array = []
	var city: Campaign.City = run.cities[str(r["city"])]
	var result := str(r.get("result", ""))
	if bool(r.get("wiped", false)):
		out.append(["EVERY MACHINE WRECKED. THE HORDE STRIKES THE GATE: -%d" % int(r.get("wipe_toll", 0)), Palette.LOSS])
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
			closed.append(_city_name(str(id)))
		out.append(["%s IS BEATEN%s" % [lead, "" if closed.is_empty() else ". ITS RIFTS CLOSE: " + ", ".join(closed)], Palette.GAIN])
	return out


# ---------------------------------------------------------------- the first battle's offer

func _offer() -> void:
	var choices: Array = run.machine_offer.get("choices", [])
	_title.text = "A FOURTH MACHINE"
	_sub.text = "%s PUTS UP %d  ·  ONE TAKEN, FREE" % [_maker_name(str(run.machine_offer.get("maker", ""))).to_upper(), choices.size()]
	for i in range(choices.size()):
		var chosen := i == _choice
		var u := _db.make_mech(str(choices[i]))
		var card := RunCards.machine_panel(_db, u, chosen)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var pick := HudButton.new("CHOSEN" if chosen else "CHOOSE", _select_offer.bind(i))
		pick.filled = chosen
		pick.custom_minimum_size = Vector2(0, 52)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pick)
		row.add_child(RunCards.codex_button(_db, _codex, u))
		card.get_child(0).add_child(row)
		_content.add_child(card)
	_primary.text = "TAKE"
	_primary.set_enabled(_choice >= 0 and _choice < choices.size())


func _select_offer(index: int) -> void:
	_choice = index
	_refresh_in_place()


# ---------------------------------------------------------------- the end

func _over() -> void:
	_title.text = "THE RUN IS WON" if run.won else "THE RUN IS LOST"
	var won := run.history.filter(func(h) -> bool: return str(h.get("result", "")) == "won").size()
	_sub.text = "%d TURNS  ·  %d OF %d BATTLES WON" % [run.turn, won, run.history.size()]
	var standing := 0
	for c in run.cities.values():
		if not c.capital and not c.fallen:
			standing += 1
	_content.add_child(RunCards.hint(("The party's line is broken at the capital. " if run.won else "The capital's gate is down. ") + "%d of %d cities stand." % [standing, run.cities.size() - 1]))
	_primary.text = "BACK"


# ---------------------------------------------------------------- pieces

func _wrapped(text: String, size_px: int, colour: Color) -> Label:
	var l := Hud.label(text, size_px, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A city is its maker's, and has no name of its own yet: the maker's stands for it, and the
## capital is the capital.
func _city_name(id: String) -> String:
	return FrontMap.city_name(_db, run, id)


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
		elif _chooser != null:
			_close_chooser()
		else:
			return
		get_viewport().set_input_as_handled()
