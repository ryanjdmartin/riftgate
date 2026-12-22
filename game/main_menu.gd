class_name MainMenu
extends Control

## The main menu, the game's main scene (Ryan, 19 December: "cleaning up the harness into an actual
## main menu, with Campaign, Gauntlet (renamed quick campaign), Quick Battle, and Instant Skirmish as
## the game modes, with Codex and Settings as other menu options. The harness controls for picking
## chassis, seeds, domains, all that stuff can go in the respective sub-menus, so it's still
## accessible, just laid out more like an actual game"). Pages over one ground, each with BACK:
##   TITLE             the four modes, a mode's saved run named under it, then CODEX and SETTINGS
##   CAMPAIGN          CONTINUE the saved run, NEW CAMPAIGN, and the seed a new run drafts on
##   GAUNTLET          CONTINUE, NEW GAUNTLET, the commander's powers it brings and its seed
##   QUICK BATTLE      a battle as a run deals it (Ryan, 7 November: "as it will be in the final
##                     game"): the squad, the powers, the domain, its boss, a guest, the tier and
##                     the Convergence, the seed and the map's shape; CONTINUE a saved one, START
##   INSTANT SKIRMISH  one fight: the squad, the powers, a composition by domain, tier and threat
##                     rating (Ryan, 6 November), or packs and a boss by hand, the seed; START
##   SQUAD             who deploys, in the order picked, and each Frame's KIT: its hardpoints,
##                     module slots and upgrade build, the quick battle's and the skirmish's alike
##   CODEX             every Frame and every Sprite, each opening its codex, and the keywords
##   SETTINGS          the pause menu's settings page (PauseMenu.open_on), the knobs of play
## A pick opens a chooser (RunCards.chooser) over the menu. A mode opens under the loading cover
## (LoadingScreen) and the menu waits hidden behind it; the mode's way out comes back to the page
## it was opened from. The choices are a MenuSetup, kept between launches in user://.

const SKIRMISH_SCENE := preload("res://game/skirmish/skirmish_screen.tscn")
const BATTLE_SCENE := preload("res://game/battle/battle_screen.tscn")
const PAGES := ["title", "campaign", "gauntlet", "battle", "skirmish", "squad", "kit", "codex"]
const TITLES := {"campaign": "CAMPAIGN", "gauntlet": "GAUNTLET", "battle": "QUICK BATTLE", "skirmish": "INSTANT SKIRMISH", "squad": "SQUAD", "codex": "CODEX"}
const CODEX_TABS := ["frames", "sprites", "keywords"]
const ROW_H := 52.0
const CAPTION_W := 132.0    # a row's caption, in the mono face
const SIDE_W := 128.0       # CHANGE and its like beside a row
const MODE_H := 76.0        # a mode's button on the title page
## What the Convergence is shown from: Ryan counts a run's first battle as Convergence 1 (19
## November), where the engine's count starts at nothing, so every place this menu shows one adds
## this. A label only: the setup keeps the engine's number.
const SHOWN_FROM := 1

var db: ContentDB
var setup: MenuSetup
var page := "title"
var codex_tab := "frames"
var _squad_from := "battle"      # the page SQUAD's BACK returns to
var _kit := ""                   # the chassis whose KIT page is open
var _launched_from := "title"    # the page a mode's way out comes back to
var _frame: MarginContainer      # the menu, hidden while a mode is up
var _head: HBoxContainer
var _title: Label
var _back_btn: HudButton
var _title_box: VBoxContainer    # the title page, centred on the glass
var _scroll: ScrollContainer
var _body: VBoxContainer
var _foot: VBoxContainer         # what a page launches, kept put under its scroll
var _summary: Label = null
var _start: HudButton = null
var _seed_edit: LineEdit = null
var _codex: CodexBox
var _chooser: Control = null
var _settings: PauseMenu = null
var _current: Node = null        # the mode up, null on the menu


func _ready() -> void:
	get_tree().quit_on_go_back = false   # Godot shuts the app on the phone's own back otherwise; `_phone_back` takes it
	PerfLog.start(get_tree())   # a debug build's frame log, when switched on (RIFTGATE_PERF=1, or user://perf_log on the phone)
	Settings.apply()
	refit_trial()
	Settings.field_trial(true)
	Hud.oversample(get_window())   # text rasterised at the glass's density, not the design's
	build(MenuSetup.load_or_default())


## The refit pass's what-ifs (git show 0031c913:docs/briefs/refit_pass.md; sim/refit.gd), laid over the content
## once, as the game starts and before anything is built from it: RIFTGATE_REFIT names a spec (its
## parts: hotter=N, top=N, foehp=N, finds=N, barrier=cooldownN|heatN|none). A debug build's dials
## for them left the trials' page on 23 November, each as built (Settings). A battle or a run
## saved before a switch keeps the numbers it was saved with, so judge it on a new one.
static var _refit_trial_done := false
static func refit_trial() -> void:
	var spec := refit_spec()
	if _refit_trial_done or spec.is_empty():
		return
	_refit_trial_done = true
	for line in Refit.apply(ContentDB.load_default(), Refit.parse(spec)):
		print("refit what-if: " + line)


## The what-if's spec, "" for the game as built: the environment's as written.
static func refit_spec() -> String:
	return OS.get_environment("RIFTGATE_REFIT")


## Build the menu over a setup (the tests call this out of the tree, with their own), on the page
## it stands on.
func build(s: MenuSetup) -> void:
	setup = s
	db = s.db
	for c in get_children():
		if c != _settings and c != _current and not c is LoadingScreen:   # the settings and a mode outlive a rebuild the settings asked for
			c.queue_free()
	_chooser = null
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # text, see Hud.oversample; pixel art pins nearest on itself
	# The menu must not swallow input meant for the mode it hosts, so the root ignores the mouse.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := HudBackdrop.new()
	bg.scan = bool(Settings.display.get("scan", true))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var ins := Hud.safe_insets(self)
	_frame = MarginContainer.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.add_theme_constant_override("margin_left", 24)
	_frame.add_theme_constant_override("margin_right", 24)
	_frame.add_theme_constant_override("margin_top", 20 + int(ins.x))
	_frame.add_theme_constant_override("margin_bottom", 20 + int(ins.y))
	_frame.visible = _current == null
	add_child(_frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_frame.add_child(col)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 12)
	col.add_child(_head)
	_title = Hud.label("", 36, Palette.INK, Hud.display_bold())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	_head.add_child(_title)
	_back_btn = HudButton.new("BACK", _go_back)
	_back_btn.ghost = true
	_back_btn.sound = "ui_back"
	_back_btn.font_size = 18
	_back_btn.custom_minimum_size = Vector2(120, 52)
	_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(_back_btn)
	_title_box = VBoxContainer.new()
	_title_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 14)
	col.add_child(_title_box)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 16   # a finger's tap on a button is not a scroll
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	_foot = VBoxContainer.new()
	_foot.add_theme_constant_override("separation", 10)
	col.add_child(_foot)
	_codex = CodexBox.new()
	add_child(_codex)
	show_page(page)


## Show page `p` (one of PAGES), drawn again from the setup as it stands.
func show_page(p: String) -> void:
	page = p if PAGES.has(p) else "title"
	_close_chooser()
	for box in [_title_box, _body, _foot]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_summary = null
	_start = null
	_seed_edit = null
	var on_title := page == "title"
	_head.visible = not on_title
	_title_box.visible = on_title
	_scroll.visible = not on_title
	_title.text = str(TITLES.get(page, ""))
	match page:
		"title": _title_page()
		"campaign": _campaign_page()
		"gauntlet": _gauntlet_page()
		"battle": _battle_page()
		"skirmish": _skirmish_page()
		"squad": _squad_page()
		"kit": _kit_page()
		"codex": _codex_page()
	Hud.pass_touches(_body)   # a finger drags the page from anywhere on it, as the run screens' lists (2 November)
	_refresh_summary()


## A page's own drawing again, where its scroll stood.
func _redraw() -> void:
	var keep := _scroll.scroll_vertical if _scroll != null else 0
	show_page(page)
	_scroll.set_deferred("scroll_vertical", keep)


## BACK: up a page (SQUAD to the page that opened it, KIT to SQUAD), and the title's way is none.
func _go_back() -> void:
	match page:
		"squad": show_page(_squad_from)
		"kit": show_page("squad")
		_: show_page("title")


# ---------------------------------------------------------------- the title

func _title_page() -> void:
	var mark := Mark.new()
	mark.custom_minimum_size = Vector2(0, 132)
	_title_box.add_child(mark)
	var word := Hud.label("RIFTGATE", 84, Palette.INK, _wordmark_font())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(word)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 28)
	_title_box.add_child(gap)
	_mode_button("CAMPAIGN", "campaign", "A RUN IS SAVED" if SaveGame.campaign_exists() else "")
	_mode_button("GAUNTLET", "gauntlet", "A RUN IS SAVED" if SaveGame.gauntlet_exists() else "")
	_mode_button("QUICK BATTLE", "battle", "A BATTLE IS SAVED" if SaveGame.exists() else "")
	_mode_button("INSTANT SKIRMISH", "skirmish", "")
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 18)
	_title_box.add_child(gap2)
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 14)
	_title_box.add_child(more)
	for pair in [["CODEX", func() -> void: show_page("codex")], ["SETTINGS", _open_settings]]:
		var b := HudButton.new(str(pair[0]), pair[1])
		b.ghost = true
		b.font_size = 22
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.add_child(b)


## A mode on the title page: its button, and under it what it keeps saved, if anything.
func _mode_button(text: String, to: String, saved: String) -> void:
	var b := HudButton.new(text, func() -> void: show_page(to))
	b.font_size = 30
	b.custom_minimum_size = Vector2(0, MODE_H)
	_title_box.add_child(b)
	if not saved.is_empty():
		var l := Hud.label(saved, 14, Palette.HUD, Hud.mono())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_box.add_child(l)


## The title's face: the display face set wide.
static func _wordmark_font() -> Font:
	var f := FontVariation.new()
	f.base_font = Hud.display_bold()
	f.spacing_glyph = 8
	return f


## The mark over the title: the icon's hex ring and its dot, in the HUD's colour, the loading
## cover's ring standing still.
class Mark extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var ring := Hex.corners(c, LoadingScreen.RING)
		draw_polyline(ring + PackedVector2Array([ring[0]]), Palette.HUD, LoadingScreen.RING_W, true)
		draw_circle(c, LoadingScreen.RING * 0.2, Palette.HUD)


# ---------------------------------------------------------------- the campaign and the Gauntlet

func _campaign_page() -> void:
	_body.add_child(_section("A NEW CAMPAIGN"))
	_body.add_child(_hint("Its first Frames are drafted on the seed. Taking the draft replaces the saved run."))
	_seed_row()
	_body.add_child(_hint("Its commander's powers are chosen in its own hangar."))
	_launch_row("CONTINUE", _on_campaign_resume, SaveGame.campaign_exists(), "NEW CAMPAIGN", _on_campaign)


func _gauntlet_page() -> void:
	_body.add_child(_section("A NEW GAUNTLET"))
	_body.add_child(_hint("Its first Frames are drafted on the seed. The first pick replaces the saved run."))
	_seed_row()
	_commander_section("The powers the squad brings to every fight of a new Gauntlet.")
	_launch_row("CONTINUE", _on_gauntlet_resume, SaveGame.gauntlet_exists(), "NEW GAUNTLET", _on_gauntlet)


## CONTINUE beside a mode's start, when a run is saved; the start alone, filled, when none is.
func _launch_row(again: String, on_again: Callable, saved: bool, start: String, on_start: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_foot.add_child(row)
	if saved:
		var c := HudButton.new(again, on_again)
		c.filled = true
		c.font_size = 24
		c.custom_minimum_size = Vector2(0, 68)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
	_start = HudButton.new(start, on_start)
	_start.filled = not saved
	_start.font_size = 24
	_start.custom_minimum_size = Vector2(0, 68)
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_start)


# ---------------------------------------------------------------- the quick battle

func _battle_page() -> void:
	_squad_section("battle")
	_commander_section("The powers the squad brings to every fight of the battle.")
	_body.add_child(_section("THE BATTLE"))
	_body.add_child(_pick_row("DOMAIN", _domain_name(setup.battle_domain()), _choose_battle_domain))
	_body.add_child(_hint("Its compositions at the tier, the formations and patrols the Convergence puts on the field, the rift's tide, the Fractures and the elites, as a run deals them."))
	var bid := setup.battle_boss_id()
	_body.add_child(_pick_row("BOSS", _foe_name(bid) if not bid.is_empty() else "NONE", _choose_battle_boss))
	_body.add_child(_hint("At the tier, with its escort, sealed until the Rupture."))
	_body.add_child(_pick_row("GUEST", _domain_name(setup.guest) if not setup.guest.is_empty() else "NONE", _choose_guest))
	_body.add_child(_hint("Its compositions take turns with the domain's; the domain itself is no guest."))
	# The Convergence is shown as Ryan counts it, the first battle Convergence 1 (19 November:
	# "Shouldn't it be T1/C1 three, T1/C2 four?"); the engine's own count starts at nothing.
	_body.add_child(_stepper_row("TIER", setup.battle_tier, 1, 3, func(v: int) -> void:
		setup.battle_tier = v
		setup.ramp = setup.battle_ramp()   # a tier is never fought under its first Convergence
		_redraw()))
	_body.add_child(_stepper_row("CONVERGENCE", setup.battle_ramp() + SHOWN_FROM, ContentDB.first_ramp_of(setup.battle_tier) + SHOWN_FROM, Ramp.TOP + SHOWN_FROM, func(v: int) -> void:
		setup.ramp = v - SHOWN_FROM
		_refresh_summary()))
	_body.add_child(_hint("The tier: who comes and the boss's numbers. The Convergence, counted from a run's first battle (1 the first, fought by three Frames; 2 the second, by four): the field's size, the opening's count, the beat and the compositions its gates hold. A tier is never fought under its first (5 for tier 2, 9 for tier 3), so it rises to it."))
	_body.add_child(_section("THE FIELD"))
	_seed_row()
	var shape := "BY THE SEED" if not BattleMap.KINDS.has(setup.map_kind) else BattleMap.shape_name(setup.map_kind).to_upper()
	_body.add_child(_pick_row("MAP SHAPE", shape, _choose_map_shape))
	_defaults_button()
	_foot_summary()
	_launch_row("CONTINUE", _on_resume, SaveGame.exists(), "START BATTLE", _on_battle)


func _choose_battle_domain() -> void:
	var options: Array = []
	for fid in db.factions.keys():
		options.append([_domain_name(str(fid)), null, str(fid)])
	_show_chooser("THE BATTLE'S DOMAIN", options, pick_battle_domain, setup.battle_domain())


func pick_battle_domain(fid: String) -> void:
	if db.factions.has(fid):
		setup.battle_faction = fid
		setup.battle_boss = ""
	_redraw()


func _choose_battle_boss() -> void:
	var options: Array = []
	for bid in setup.battle_bosses():
		options.append([_foe_name(str(bid)), null, str(bid)])
	_show_chooser("THE BATTLE'S BOSS", options, pick_battle_boss, setup.battle_boss_id())


func pick_battle_boss(bid: String) -> void:
	setup.battle_boss = bid
	_redraw()


func _choose_guest() -> void:
	var options: Array = [["NONE", null, "-"]]
	for fid in db.factions.keys():
		options.append([_domain_name(str(fid)), null, str(fid)])
	_show_chooser("A GUEST DOMAIN", options, pick_guest, setup.guest if not setup.guest.is_empty() else "-")


func pick_guest(fid: String) -> void:
	setup.guest = fid if db.factions.has(fid) else ""
	_redraw()


func _choose_map_shape() -> void:
	var options: Array = [["BY THE SEED", null, "-"]]   # the campaign's way: the shape the seed draws
	for k in BattleMap.KINDS.keys():
		options.append([BattleMap.shape_name(str(k)).to_upper(), null, str(k)])
	_show_chooser("THE MAP'S SHAPE", options, pick_map_shape, setup.map_kind if BattleMap.KINDS.has(setup.map_kind) else "-")


func pick_map_shape(k: String) -> void:
	setup.map_kind = k if BattleMap.KINDS.has(k) else ""
	_redraw()


# ---------------------------------------------------------------- the instant skirmish

func _skirmish_page() -> void:
	_squad_section("skirmish")
	_commander_section("The powers the squad brings to the fight.")
	_body.add_child(_section("A COMPOSITION"))
	_body.add_child(_hint("Fought alone, as a battle at the tier deals it: its members as content writes them, its elites at the tier, its layout dealt. None: the packs and the boss below."))
	_body.add_child(_pick_row("DOMAIN", _domain_name(setup.comp_faction if db.factions.has(setup.comp_faction) else db.default_faction()), _choose_comp_domain))
	_body.add_child(_stepper_row("TIER", setup.fight_tier, 1, 3, func(v: int) -> void:
		setup.fight_tier = v
		_drop_unlisted_composition()
		_redraw()))
	_body.add_child(_stepper_row("FOR", setup.rating, 0, 4, func(v: int) -> void:
		setup.rating = v
		_drop_unlisted_composition()
		_redraw()))
	_body.add_child(_hint("The tier, the boss's below too; FOR the Frames it is intended for (0: every rating)."))
	var picked := setup.picked_composition()
	_body.add_child(_pick_row("PICKED", str(picked["id"]) if not picked.is_empty() else "NONE", _choose_composition))
	_body.add_child(_section("OR BY HAND"))
	_body.add_child(_hint("A domain's spawn list and its boss, to edit from there."))
	var facs := HBoxContainer.new()
	facs.add_theme_constant_override("separation", 10)
	_body.add_child(facs)
	for fid in db.factions.keys():
		var id := str(fid)
		var b := HudButton.new(_domain_name(id), func() -> void:
			setup.use_faction(id)
			_redraw())
		b.font_size = 16
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		facs.add_child(b)
	_body.add_child(_hint("The packs: one pack of all their foes, or the boss's escort when a boss is picked; what the eight slots cannot hold is left out."))
	for i in range(setup.packs.size()):
		_body.add_child(_pack_row(i))
	if setup.packs.is_empty():
		_body.add_child(_hint("No packs: the fight takes the boss alone."))
	var add := HudButton.new("+ ADD PACK", add_pack)
	add.ghost = true
	add.font_size = 18
	add.custom_minimum_size = Vector2(0, 52)
	_body.add_child(add)
	_body.add_child(_pick_row("BOSS", ("%s  (%s)" % [_foe_name(setup.boss), _domain_name(db.faction_of_foe(setup.boss))]) if not setup.boss.is_empty() else "NONE", _choose_fight_boss))
	_body.add_child(_hint("At the tier above; with no packs, its own curated escort at that tier, or alone."))
	_body.add_child(_section("THE DICE"))
	_seed_row()
	_defaults_button()
	_foot_summary()
	_launch_row("", Callable(), false, "START SKIRMISH", _on_fight)


## The composition picked, kept only while the knobs still list it.
func _drop_unlisted_composition() -> void:
	if setup.picked_composition().is_empty():
		setup.composition = ""


func _choose_comp_domain() -> void:
	var options: Array = []
	for fid in db.factions.keys():
		options.append([_domain_name(str(fid)), null, str(fid)])
	_show_chooser("THE COMPOSITION'S DOMAIN", options, pick_comp_domain, setup.comp_faction if db.factions.has(setup.comp_faction) else db.default_faction())


func pick_comp_domain(fid: String) -> void:
	if db.factions.has(fid):
		setup.comp_faction = fid
	_drop_unlisted_composition()
	_redraw()


## The compositions listed for the domain, tier and rating, each by its id, its size, its rating and
## its lead, "none" first.
func _choose_composition() -> void:
	var options: Array = [["NONE  ·  THE PACKS AND THE BOSS BY HAND", null, "-"]]
	for c in setup.compositions_listed():
		var lead: Dictionary = db.foes.get(str((c["members"] as Array)[0][0]), {})
		var gate = c.get("ramp", null)
		var at := (",  C%d to %d" % [int(gate[0]) + SHOWN_FROM, int(gate[1]) + SHOWN_FROM]) if gate is Array and (gate as Array).size() == 2 else ""
		options.append(["%s  ·  %s, FOR %d, %s%s" % [str(c["id"]), str(c["size"]).to_upper(), ContentDB.squad_of(c), str(lead.get("name", "")).to_upper(), at], null, str(c["id"])])
	_show_chooser("A COMPOSITION AT TIER %d%s" % [setup.fight_tier, (", FOR %d" % setup.rating) if setup.rating > 0 else ""], options, pick_composition,
		setup.composition if not setup.picked_composition().is_empty() else "-")


func pick_composition(id: String) -> void:
	setup.composition = id if id != "-" else ""
	_drop_unlisted_composition()
	_redraw()


## One pack by hand: its foe, its strength, and its removal.
func _pack_row(i: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var f: Dictionary = db.foes.get(str(setup.packs[i][0]), {})
	var b := HudButton.new(str(f.get("name", setup.packs[i][0])).to_upper(), func() -> void: _choose_pack_foe(i))
	b.font_size = 18
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	row.add_child(_stepper(int(setup.packs[i][1]), 1, MenuSetup.MAX_STRENGTH, func(v: int) -> void:
		setup.packs[i][1] = v
		_refresh_summary(), "×"))
	var rm := HudButton.new("✕", func() -> void:
		setup.packs.remove_at(i)
		_redraw())
	rm.ghost = true
	rm.sound = "ui_back"
	rm.custom_minimum_size = Vector2(ROW_H, ROW_H)
	row.add_child(rm)
	return row


## Every foe a pack can hold: a promoted form shares its hero's name (Ryan, 21 October), so the
## chooser says which.
func _choose_pack_foe(i: int) -> void:
	var options: Array = []
	for fid in setup.pack_foes():
		var f: Dictionary = db.foes[fid]
		options.append(["%s  ·  %s, %s" % [str(f["name"]).to_upper(), _domain_name(str(f.get("faction", ""))), "PROMOTED" if f.has("promotes") else str(f.get("rank", "front")).to_upper()], null, str(fid)])
	_show_chooser("PACK %s" % Hud.roman(i + 1), options, func(fid: String) -> void: pick_pack_foe(i, fid), str(setup.packs[i][0]))


func pick_pack_foe(i: int, fid: String) -> void:
	if i >= 0 and i < setup.packs.size() and db.foes.has(fid):
		setup.packs[i][0] = fid
	_redraw()


func add_pack() -> void:
	var foes := setup.pack_foes()
	if foes.is_empty():
		return
	var fid := str(setup.packs[setup.packs.size() - 1][0]) if not setup.packs.is_empty() else str(foes[0])
	setup.packs.append([fid, 4])
	_redraw()


func _choose_fight_boss() -> void:
	var options: Array = [["NONE", null, "-"]]
	for bid in setup.bosses():
		options.append(["%s  ·  %s" % [_foe_name(str(bid)), _domain_name(db.faction_of_foe(str(bid)))], null, str(bid)])
	_show_chooser("THE FIGHT'S BOSS", options, pick_fight_boss, setup.boss if not setup.boss.is_empty() else "-")


func pick_fight_boss(bid: String) -> void:
	setup.boss = bid if setup.bosses().has(bid) else ""
	_redraw()


# ---------------------------------------------------------------- the squad and a Frame's kit

## The squad a page fields, in a line, and SQUAD to change it.
func _squad_section(from: String) -> void:
	_body.add_child(_section("THE SQUAD"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Hud.label(_squad_words(), 18, Palette.INK if not setup.fielded().is_empty() else Palette.LOSS)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(0, ROW_H)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var b := HudButton.new("SQUAD", func() -> void:
		_squad_from = from
		show_page("squad"))
	b.font_size = 18
	b.custom_minimum_size = Vector2(SIDE_W, ROW_H)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	_body.add_child(row)


## Who deploys, by name in order, a refitted Frame marked; or that nobody does.
func _squad_words() -> String:
	var names: Array = []
	for id in setup.fielded():
		names.append(str(db.chassis[id]["name"]).to_upper() + (" (REFIT)" if _refitted(str(id)) else ""))
	return ", ".join(names) if not names.is_empty() else "NOBODY DEPLOYS"


func _refitted(id: String) -> bool:
	return setup.is_refit(id) or not setup.fitted_modules(id).is_empty() or not setup.branch_picks(id).is_empty()


func _squad_page() -> void:
	_body.add_child(_hint("DEPLOY sends a Frame; the squad deploys in the order picked. KIT opens its hardpoints, its module slots and its upgrades. The quick battle and the instant skirmish field the same squad."))
	var ids: Array = db.chassis.keys()
	ids.sort_custom(func(a, b) -> bool: return str(db.chassis[a]["name"]) < str(db.chassis[b]["name"]))
	var out: Array[String] = []
	for id in ids:
		if not db.chassis_runnable(str(id)):   # back in design or a planned draft: no card to deploy
			out.append(str(db.chassis[id]["name"]))
			continue
		_body.add_child(_squad_card(str(id)))
	if not out.is_empty():
		_body.add_child(_hint("Back in design, so not fielded: %s." % ", ".join(out)))
	_foot_summary()


## A Frame's card: its name, DEPLOY (its place in the squad once picked), KIT, its plate and its kit.
func _squad_card(id: String) -> HudPanel:
	var deployed := setup.fielded().has(id)
	var panel := HudPanel.new(14.0)
	if not deployed:
		panel.border = Color(Palette.MUTED, 1.0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := Hud.label(str(db.chassis[id]["name"]).to_upper(), 24, Palette.INK if deployed else Palette.MUTED, Hud.display_bold())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	var place := setup.fielded().find(id)
	var deploy := HudButton.new(("SQUAD %s" % Hud.roman(place + 1)) if deployed else "DEPLOY", func() -> void: toggle_deploy(id))
	deploy.filled = deployed
	deploy.font_size = 17
	deploy.custom_minimum_size = Vector2(SIDE_W, 46)
	head.add_child(deploy)
	var kit := HudButton.new("KIT", func() -> void: open_kit(id))
	kit.ghost = true
	kit.font_size = 17
	kit.custom_minimum_size = Vector2(96, 46)
	head.add_child(kit)
	box.add_child(Hud.label(RunCards.plate(db, id), 13, Palette.MUTED, Hud.mono()))
	var words := Hud.label(_kit_words(id), 15, Palette.HUD if _refitted(id) else Palette.MUTED)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(words)
	return panel


## A Frame's kit in a line: STOCK or REFIT (in words and in the HUD's colour, never the colour
## alone), its hardpoints in order, its modules and its upgrades.
func _kit_words(id: String) -> String:
	var names: Array = []
	for cid in setup.picks(id):
		names.append("—" if str(cid).is_empty() else db.component_name(str(cid)))
	var mods: Array = []
	for mid in setup.fitted_modules(id):
		mods.append(db.module_name(str(mid)))
	var ups := setup.branch_picks(id)
	return ("REFIT  " if _refitted(id) else "STOCK  ") + (", ".join(names) if not names.is_empty() else "no hardpoints") \
		+ ("  ·  modules: " + ", ".join(mods) if not mods.is_empty() else "") + ("  ·  upgrades: " + _build_name(id, ups) if not ups.is_empty() else "")


## DEPLOY: a Frame joins the squad at its end, or leaves it.
func toggle_deploy(id: String) -> void:
	if setup.team.has(id):
		setup.team.erase(id)
	elif db.chassis_runnable(id):
		setup.team.append(id)
	_redraw()


func open_kit(id: String) -> void:
	_kit = id
	show_page("kit")


## A Frame's kit: its die as it deploys, an entry a row, a hardpoint's with FIT or SWAP (the
## Integrated pieces fixed); its module slots; its upgrade build; then STOCK and EMPTY ALL, and its
## codex as built.
func _kit_page() -> void:
	if not db.chassis.has(_kit):
		show_page("squad")
		return
	var id := _kit
	var c: Dictionary = db.chassis[id]
	_title.text = str(c["name"]).to_upper()
	var u := _unit_of(id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var plate := Hud.label(RunCards.plate(db, id), 14, Palette.MUTED, Hud.mono())
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(plate)
	top.add_child(RunCards.codex_button(db, _codex, u))
	_body.add_child(top)
	var fixed_n: int = c.get("fixed", []).size()
	_body.add_child(Hud.label("MOVE %d  ·  %d HARDPOINTS%s" % [int(c["movespeed"]), int(c["hardpoints"]), ("  ·  %d INTEGRATED" % fixed_n) if fixed_n > 0 else ""], 14, Palette.MUTED, Hud.mono()))
	if not u.passive.is_empty():
		_body.add_child(RunCards.passive_block(u))
	_body.add_child(_section("THE DIE"))
	# The die as it deploys: its Integrated pieces, then its hardpoints' pieces in order, then an
	# empty entry for each hardpoint left bare (MenuSetup.fitted): each entry's button edits the
	# hardpoint it stands for.
	var faces: Array = u.die.faces
	var slots := _slots_by_entry(id, faces.size() - fixed_n)
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	_body.add_child(rows)
	var list := RunCards.face_list(faces, RunCards.labels(db, faces))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(list)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 0)
	rows.add_child(side)
	for i in range(faces.size()):
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(RunCards.SIDE_BTN.x, FaceListView.ROW)
		side.add_child(cell)
		if i < fixed_n or i - fixed_n >= slots.size():
			continue
		var slot: int = slots[i - fixed_n]
		var empty: bool = faces[i].component.is_empty()
		var b := HudButton.new("FIT" if empty else "SWAP", func() -> void: _choose_component(id, slot))
		b.font_size = 17
		b.ghost = not empty
		b.position = Vector2(0, (FaceListView.ROW - RunCards.SIDE_BTN.y) * 0.5)
		b.size = RunCards.SIDE_BTN
		cell.add_child(b)
	var mp := setup.module_picks(id)
	if not mp.is_empty():
		_body.add_child(_section("MODULES"))
	for slot in range(mp.size()):
		var mid := str(mp[slot])
		var words := "MODULE %s  ·  %s" % [Hud.roman(slot + 1), ("%s: %s" % [db.module_name(mid), db.module_description(mid)]) if not mid.is_empty() else "EMPTY"]
		_body.add_child(_side_row(words, Palette.INK if not mid.is_empty() else Palette.MUTED, "SWAP" if not mid.is_empty() else "FIT", func() -> void: _choose_module(id, slot)))
	var builds := db.branch_builds(id)
	if builds.size() > 1:
		_body.add_child(_section("UPGRADES"))
		var ups := setup.branch_picks(id)
		_body.add_child(_side_row(_build_name(id, ups) if not ups.is_empty() else "AT ITS TIER, NO UPGRADE", Palette.INK if not ups.is_empty() else Palette.MUTED, "CHANGE", func() -> void: _choose_build(id)))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 12)
	_body.add_child(tools)
	for pair in [["STOCK", func() -> void: stock_kit(id)], ["EMPTY ALL", func() -> void: empty_kit(id)]]:
		var b := HudButton.new(str(pair[0]), pair[1])
		b.ghost = true
		b.font_size = 18
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tools.add_child(b)


## The Frame the setup would field from chassis `id`.
func _unit_of(id: String) -> Unit:
	return db.make_mech(id, 1, Vector2i.ZERO, setup.fitted(id), setup.fitted_modules(id), setup.branch_picks(id))


## The hardpoint each entry past the Integrated ones stands for: the filled hardpoints in order,
## then the bare ones (the die deals its empty entries last).
func _slots_by_entry(id: String, n: int) -> Array:
	var filled: Array = []
	var bare: Array = []
	var p := setup.picks(id)
	for k in range(p.size()):
		(bare if str(p[k]).is_empty() else filled).append(k)
	return (filled + bare).slice(0, n)


## Every component content deals, by maker, as its entry on a die; LEAVE EMPTY first when the
## hardpoint holds one. A built-in one (Integrated on its chassis) says so.
func _choose_component(id: String, slot: int) -> void:
	var held := str(setup.picks(id)[slot])
	var options: Array = [["LEAVE EMPTY", null, ""]] if not held.is_empty() else []
	var ids: Array = db.components.keys().filter(func(cid) -> bool: return db.component_dealt(str(cid)) or str(cid) == held)   # a draft nothing deals is no pick; one a saved kit holds stays listed
	for group in _by_maker(ids, db.components, db.component_name):
		options.append([group[0], null, RunCards.NO_PICK])
		for cid in group[1]:
			options.append(["%s  ·  %s" % [db.component_name(cid).to_upper(), "BUILT-IN" if db.is_fixed(cid) else "T%d" % db.component_tier(cid)], RunCards.face_of(db, cid), cid])
	_show_chooser("%s  ·  HARDPOINT %s" % [str(db.chassis[id]["name"]).to_upper(), Hud.roman(slot + 1)], options, func(cid: String) -> void: fit_component(id, slot, cid), held, "FIT")


func fit_component(id: String, slot: int, cid: String) -> void:
	setup.set_pick(id, slot, cid)
	_redraw()


## Every module content deals, by maker, with its tier and what it does; LEAVE EMPTY first when
## the slot holds one.
func _choose_module(id: String, slot: int) -> void:
	var held := str(setup.module_picks(id)[slot])
	var options: Array = [["LEAVE EMPTY", null, ""]] if not held.is_empty() else []
	var ids: Array = db.modules.keys().filter(func(mid) -> bool: return db.module_dealt(str(mid)))
	for group in _by_maker(ids, db.modules, db.module_name):
		options.append([group[0], null, RunCards.NO_PICK])
		for mid in group[1]:
			options.append(["%s  ·  T%d  —  %s" % [db.module_name(mid).to_upper(), int(db.modules[mid].get("tier", 0)), db.module_description(mid).replace("\n", " ")], null, mid])
	_show_chooser("%s  ·  MODULE %s" % [str(db.chassis[id]["name"]).to_upper(), Hud.roman(slot + 1)], options, func(mid: String) -> void: fit_module(id, slot, mid), held, "FIT")


## `ids` (of `table`'s entries) by their maker, each [the maker's name, its ids by name]: the
## makers in content's order, then any other.
func _by_maker(ids: Array, table: Dictionary, name_of: Callable) -> Array:
	var groups := {}
	for id in ids:
		var m := str(table[id].get("maker", ""))
		if not groups.has(m):
			groups[m] = []
		groups[m].append(str(id))
	var order: Array = db.makers.keys().filter(func(m) -> bool: return groups.has(str(m)))
	for m in groups.keys():
		if not order.has(m):
			order.append(m)
	var out: Array = []
	for m in order:
		var list: Array = groups[str(m)]
		list.sort_custom(func(a, b) -> bool: return str(name_of.call(a)) < str(name_of.call(b)))
		out.append([str(db.makers.get(m, {}).get("name", m if not str(m).is_empty() else "other")).to_upper(), list])
	return out


func fit_module(id: String, slot: int, mid: String) -> void:
	setup.set_module(id, slot, mid)
	_redraw()


## Every build the chassis allows (the Storm Petrel's first, 17 November), as a run's upgrades
## will buy them: none first, then each by its steps' names in the order taken.
func _choose_build(id: String) -> void:
	var options: Array = []
	var builds := db.branch_builds(id)
	for k in range(builds.size()):
		var b: Array = builds[k]
		options.append([_build_name(id, b).to_upper() if not b.is_empty() else "AT ITS TIER, NO UPGRADE", null, str(k)])
	var at := builds.find(setup.branch_picks(id))
	_show_chooser("%s  ·  UPGRADES" % str(db.chassis[id]["name"]).to_upper(), options, func(k: String) -> void: pick_build(id, builds[int(k)]), str(maxi(0, at)), "PICK")


func pick_build(id: String, picks: Array) -> void:
	setup.set_branches(id, picks)
	_redraw()


## A build's steps by name, in the order taken: "Defence I, Defence II".
func _build_name(id: String, picks: Array) -> String:
	var names: Array = []
	for s in db.branch_steps(id, picks):
		names.append(str(s["name"]))
	return ", ".join(names)


## STOCK: the chassis's own loadout back, its modules and upgrades off.
func stock_kit(id: String) -> void:
	setup.reset_loadout(id)
	setup.modules.erase(id)
	setup.branches.erase(id)
	_redraw()


## EMPTY ALL: every hardpoint bare.
func empty_kit(id: String) -> void:
	for k in range(setup.picks(id).size()):
		setup.set_pick(id, k, "")
	_redraw()


# ---------------------------------------------------------------- the commander's powers

## The commander's powers the squad brings (the bible's section 8): one row a slot, CHANGE opening
## every power the engine runs; picking one another slot holds swaps the two.
func _commander_section(why: String) -> void:
	_body.add_child(_section("THE COMMANDER"))
	_body.add_child(_hint(why + " Each is up as a fight opens and goes dark for its cooldown once used."))
	for slot in range(setup.powers.size()):
		var id := str(setup.powers[slot])
		_body.add_child(_side_row("POWER %s  ·  %s  ·  COOLDOWN %d" % [Hud.roman(slot + 1), Commander.name_of(id, db).to_upper(), int(db.powers.get(id, {}).get("cooldown", 0))], Palette.INK, "CHANGE", func() -> void: _choose_power(slot)))


func _choose_power(slot: int) -> void:
	var options: Array = []
	for id in Commander.ids(db):
		options.append(["%s  ·  COOLDOWN %d  —  %s" % [Commander.name_of(id, db).to_upper(), int(db.powers[id].get("cooldown", 0)), Commander.description(id, db).replace("\n", " ")], null, str(id)])
	_show_chooser("POWER %s" % Hud.roman(slot + 1), options, func(id: String) -> void: pick_power(slot, id), str(setup.powers[slot]), "PICK")


func pick_power(slot: int, id: String) -> void:
	setup.set_power(slot, id)
	_redraw()


# ---------------------------------------------------------------- the codex

## The codex (Ryan, 19 December: the menu's CODEX): every Frame, every Sprite by its domain, each
## opening its codex, and the keywords list the pause menu holds. Nothing keeps what a player has
## met yet, so all of it shows, as on the campaign's INTEL.
func _codex_page() -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	_body.add_child(tabs)
	for t in CODEX_TABS:
		var tab := str(t)
		var b := HudButton.new({"frames": "FRAMES", "sprites": "SPRITES", "keywords": "KEYWORDS"}[tab], func() -> void:
			codex_tab = tab
			show_page("codex"))
		b.filled = codex_tab == tab
		b.font_size = 18
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	match codex_tab:
		"frames": RunCards.codex_frames(db, _codex, _body)
		"sprites": RunCards.codex_sprites(db, _codex, _body)
		"keywords": PauseMenu.keyword_rows(_body, 720.0 - 48.0 - 20.0)


# ---------------------------------------------------------------- the settings

## SETTINGS: the pause menu on its settings page, the same knobs as in play; a colour picked there
## draws the menu again behind it.
func _open_settings() -> void:
	if _settings == null:
		_settings = PauseMenu.new()
		_settings.hud_changed.connect(func() -> void: build(setup))
		_settings.display_changed.connect(func(key: String, _v: Variant) -> void:
			if key == "scan":
				build(setup))
		add_child(_settings)
	_settings.move_to_front()
	_settings.open_on("settings")


# ---------------------------------------------------------------- rows

func _section(text: String) -> Label:
	return RunCards.section(text)


func _hint(text: String) -> Label:
	var l := Hud.label(text, 15, Palette.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A row's caption in the mono face, at the row's height.
func _caption(text: String) -> Label:
	var l := Hud.label(text, 14, Palette.MUTED, Hud.mono())
	l.custom_minimum_size = Vector2(CAPTION_W, ROW_H)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## A pick: its caption, the value standing, and CHANGE, which opens its chooser.
func _pick_row(caption: String, value: String, on_open: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption(caption))
	var v := Hud.label(value, 20, Palette.INK, Hud.display_bold())
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.custom_minimum_size = Vector2(0, ROW_H)
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(v)
	var b := HudButton.new("CHANGE", on_open)
	b.font_size = 17
	b.custom_minimum_size = Vector2(SIDE_W, 46)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return row


## Words that wrap beside a button (a module slot, a power, an upgrade build).
func _side_row(words: String, color: Color, button: String, on_pressed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Hud.label(words, 17, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(0, ROW_H)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var b := HudButton.new(button, on_pressed)
	b.font_size = 17
	b.custom_minimum_size = Vector2(SIDE_W, 46)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return row


## A number with buttons a thumb can hit, under its caption: − value +.
func _stepper_row(caption: String, value: int, lo: int, hi: int, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_caption(caption))
	row.add_child(_stepper(value, lo, hi, on_change))
	return row


func _stepper(value: int, lo: int, hi: int, on_change: Callable, prefix: String = "") -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var shown := Hud.label("%s%d" % [prefix, value], 24, Palette.INK, Hud.mono())
	shown.custom_minimum_size = Vector2(64, ROW_H)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var v := [value]
	box.set_meta("shown", shown)
	for step in [-1, 1]:
		var b := HudButton.new("−" if step < 0 else "+", func() -> void:
			var nv := clampi(int(v[0]) + step, lo, hi)
			if nv == int(v[0]):
				return
			v[0] = nv
			shown.text = "%s%d" % [prefix, nv]
			on_change.call(nv))
		b.font_size = 26
		b.custom_minimum_size = Vector2(ROW_H, ROW_H)
		box.add_child(b)
		if step < 0:
			box.add_child(shown)
	return box


## The seed every mode starts from (MenuSetup.seed_value): typed, stepped or drawn at random.
func _seed_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_caption("SEED"))
	_seed_edit = LineEdit.new()
	_seed_edit.text = str(setup.seed_value)
	_seed_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_seed_edit.add_theme_font_override("font", Hud.mono())
	_seed_edit.add_theme_font_size_override("font_size", 24)
	_seed_edit.add_theme_color_override("font_color", Palette.INK)
	_seed_edit.add_theme_color_override("caret_color", Palette.HUD)
	for state in ["normal", "focus", "read_only"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.PANEL
		sb.border_color = Palette.HUD if state == "focus" else Color(Palette.HUD, 0.5)
		sb.set_border_width_all(2 if state == "focus" else 1)
		sb.set_content_margin_all(10)
		_seed_edit.add_theme_stylebox_override(state, sb)
	_seed_edit.custom_minimum_size = Vector2(0, ROW_H)
	_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_edit.text_changed.connect(func(t: String) -> void:
		if t.is_valid_int():
			setup.seed_value = clampi(int(t), 1, MenuSetup.MAX_SEED)
			_refresh_summary())
	_seed_edit.text_submitted.connect(func(_t: String) -> void: _show_seed())
	_seed_edit.focus_exited.connect(_show_seed)
	row.add_child(_seed_edit)
	for step in [-1, 1]:
		var b := HudButton.new("−" if step < 0 else "+", func() -> void: set_seed(setup.seed_value + step))
		b.font_size = 26
		b.custom_minimum_size = Vector2(ROW_H, ROW_H)
		row.add_child(b)
	var rnd := HudButton.new("RANDOM", func() -> void: set_seed(randi_range(1, MenuSetup.MAX_SEED)))
	rnd.font_size = 16
	rnd.custom_minimum_size = Vector2(112, ROW_H)
	row.add_child(rnd)
	_body.add_child(row)
	_body.add_child(_hint("Every mode starts from it: a battle's map, every fight's dice, a run's draft."))


func set_seed(v: int) -> void:
	setup.seed_value = clampi(v, 1, MenuSetup.MAX_SEED)
	_show_seed()
	_refresh_summary()


func _show_seed() -> void:
	if _seed_edit != null:
		_seed_edit.text = str(setup.seed_value)


## DEFAULTS: the content's starting squad in stock against its first domain, the whole setup laid
## back (the quick battle's and the skirmish's share it).
func _defaults_button() -> void:
	var b := HudButton.new("DEFAULTS", func() -> void:
		build(MenuSetup.defaults(db)))
	b.ghost = true
	b.font_size = 16
	b.custom_minimum_size = Vector2(0, 48)
	_body.add_child(b)
	_body.add_child(_hint("The content's starting squad in stock against its first domain, the quick battle's and the instant skirmish's setup alike."))


## What a page launches, in a few lines over its buttons.
func _foot_summary() -> void:
	_summary = Hud.label("", 14, Palette.MUTED, Hud.mono())
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.add_child(_summary)


# ---------------------------------------------------------------- the summary

## What the page's START will launch, and why it is greyed.
func _refresh_summary() -> void:
	var lines: Array = []
	match page:
		"battle", "skirmish", "squad":
			lines.append("SQUAD  " + _squad_words())
	match page:
		"battle", "skirmish":
			if not setup.powers.is_empty():
				lines.append("POWERS  " + ", ".join(setup.powers.map(func(id) -> String: return Commander.name_of(str(id), db))))
	match page:
		"battle":
			var dom := setup.battle_domain()
			var battle := "%s T%d C%d" % [str(db.factions[dom].get("name", dom)), setup.battle_tier, setup.battle_ramp() + SHOWN_FROM]
			var bid := setup.battle_boss_id()
			if not bid.is_empty():
				battle += " · " + str(db.foes[bid]["name"])
			if not setup.guest.is_empty() and setup.guest != dom:
				battle += " · guest " + str(db.factions[setup.guest].get("name", setup.guest))
			lines.append("BATTLE  " + battle)
			var shape := setup.map_kind if BattleMap.KINDS.has(setup.map_kind) else BattleMap.kind_for_seed(setup.seed_value)
			lines.append("SEED %d · %s%s" % [setup.seed_value, BattleMap.shape_name(str(shape)).capitalize(), "" if BattleMap.KINDS.has(setup.map_kind) else " (by the seed)"])
		"skirmish":
			lines.append(("FIGHT  " + ", ".join(_fight_words())) if not _fight_words().is_empty() else "FIGHT  none")
			lines.append("SEED %d" % setup.seed_value)
	if _summary != null:
		_summary.text = "\n".join(lines)
	if _start != null:
		match page:
			"battle": _start.set_enabled(not setup.fielded().is_empty())
			"skirmish": _start.set_enabled(not setup.fielded().is_empty() and not (setup.packs.is_empty() and setup.boss.is_empty() and setup.picked_composition().is_empty()))


## The fight the skirmish deals, in words: the composition picked, or the packs and the boss.
func _fight_words() -> Array:
	var picked := setup.picked_composition()
	if not picked.is_empty():
		return ["%s (T%d, for %d)" % [str(picked["id"]), setup.fight_tier, ContentDB.squad_of(picked)]]
	var foes: Array = []
	for p in setup.packs:
		foes.append("%s ×%d" % [db.foes[p[0]]["name"], int(p[1])])
	if not setup.boss.is_empty():
		foes.append(str(db.foes[setup.boss]["name"]))
	return foes


# ---------------------------------------------------------------- the chooser

func _show_chooser(title: String, options: Array, on_pick: Callable, current: String = RunCards.NO_PICK, take: String = "PICK") -> void:
	_close_chooser()
	_chooser = RunCards.chooser(self, title, options, func(id: String) -> void:
		_close_chooser()
		on_pick.call(id), _close_chooser, take, current)


func _close_chooser() -> void:
	if _chooser != null and is_instance_valid(_chooser):
		_chooser.queue_free()
	_chooser = null


# ---------------------------------------------------------------- launching

## INSTANT SKIRMISH's START: the squad against the fight set up, the fight's trials read as a battle
## reads them (when Phased lands is a fight's).
func _on_fight() -> void:
	Settings.field_trial(true)
	var sk := setup.make_skirmish()
	if sk == null:
		return
	setup.save()
	_launch("INSTANT SKIRMISH", func() -> Node:
		var screen: SkirmishScreen = SKIRMISH_SCENE.instantiate()
		screen.sk = sk
		screen.setup(sk)
		screen.back_requested.connect(_back)
		screen.quit_requested.connect(_back)
		return screen)


## QUICK BATTLE's START: a whole battle, the squad in its kits against the domain as a run deals
## it, on a map from the seed; the field's trials read as it starts, so a change needs no relaunch.
func _on_battle() -> void:
	Settings.field_trial(true)
	var b := setup.make_battle()
	if b == null:
		return
	setup.save()
	_launch("QUICK BATTLE", func() -> Node: return _battle_screen(b))


## QUICK BATTLE's CONTINUE: the saved battle, where it stood (the button shows while one exists).
func _on_resume() -> void:
	var b := SaveGame.load()
	if b == null:
		return
	_launch("QUICK BATTLE", func() -> Node: return _battle_screen(b))


func _battle_screen(b: Battle) -> BattleScreen:
	var screen: BattleScreen = BATTLE_SCENE.instantiate()
	screen.battle = b   # built in its _ready, once, at the screen's real height
	screen.autosave_enabled = true   # a battle from the menu is kept where it stands; standalone runs and tests never write it
	screen.back_requested.connect(_back)
	screen.quit_requested.connect(_back)
	return screen


## NEW GAUNTLET on the seed, bringing the powers picked (the saved run, if any, is replaced at its
## first pick).
func _on_gauntlet() -> void:
	setup.save()
	var r := Gauntlet.new(setup.seed_value)
	r.powers = setup.powers.duplicate()
	_launch("GAUNTLET", func() -> Node: return _gauntlet_screen(r))


func _on_gauntlet_resume() -> void:
	var r := SaveGame.load_gauntlet()
	if r != null:
		_launch("GAUNTLET", func() -> Node: return _gauntlet_screen(r))


func _gauntlet_screen(r: Gauntlet) -> GauntletScreen:
	var screen := GauntletScreen.new()
	screen.run = r
	screen.autosave_enabled = true
	screen.back_requested.connect(_back)
	screen.quit_requested.connect(_back)
	return screen


## NEW CAMPAIGN on the seed, from its draft (the saved run, if any, is replaced as the draft is
## taken). Its powers are chosen in its own hangar.
func _on_campaign() -> void:
	setup.save()
	var seed_value := setup.seed_value
	_launch("CAMPAIGN", func() -> Node:
		var screen := CampaignScreen.new()
		screen.seed_value = seed_value
		return _campaign_screen(screen))


func _on_campaign_resume() -> void:
	var c := SaveGame.load_campaign()
	if c != null:
		_launch("CAMPAIGN", func() -> Node:
			var screen := CampaignScreen.new()
			screen.run = c
			return _campaign_screen(screen))


func _campaign_screen(screen: CampaignScreen) -> CampaignScreen:
	screen.autosave_enabled = true
	screen.back_requested.connect(_back)
	screen.quit_requested.connect(_back)
	return screen


## A mode up under the loading cover: the cover is drawn first, the mode built under it, and the
## menu hidden behind it.
func _launch(words: String, make: Callable) -> void:
	_close_chooser()
	_launched_from = page
	LoadingScreen.cover(self, words, func() -> void: _show(make.call()))


func _show(node: Node) -> void:
	if node == null:
		return
	if OS.has_feature("web"):
		# On a phone's browser (tools/phone.sh) the button press is the gesture that lets the page
		# go full screen, so the address bar leaves and the height is real.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_frame.visible = false
	_codex.close()
	_current = node
	add_child(node)


## A mode's way out: the menu again on the page it was opened from, drawn afresh (its saves, and
## the colours if the mode's settings changed them).
func _back() -> void:
	Sound.music("")
	if _current != null:
		_current.queue_free()
		_current = null
	page = _launched_from
	build(setup)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _phone_back():
		get_tree().quit()


## The phone's own back is Escape: whatever stands on top takes it as `ui_cancel`, a mode's screen
## before this menu. True where nothing took it, the title bare, and the app shuts as any does there.
func _phone_back() -> bool:
	var press := InputEventAction.new()
	press.action = "ui_cancel"
	press.pressed = true
	get_viewport().push_input(press)
	return not get_viewport().is_input_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _current != null:
		pass   # the mode's screen takes its own: a BACK, or its menu, whose QUIT is the way out
	elif _codex.is_open():
		_codex.close()
	elif _chooser != null:
		_close_chooser()
	elif _settings != null and _settings.is_open():
		_settings.close()
	elif page != "title":
		_go_back()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- names

func _domain_name(fid: String) -> String:
	return str(db.factions.get(fid, {}).get("name", fid)).to_upper()


func _foe_name(fid: String) -> String:
	return str(db.foes.get(fid, {}).get("name", fid)).to_upper()
