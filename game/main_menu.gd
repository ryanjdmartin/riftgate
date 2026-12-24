class_name MainMenu
extends MenuScreen

## The main menu, the game's main scene (Ryan, 19 December: "cleaning up the harness into an actual
## main menu, with Campaign, Gauntlet (renamed quick campaign), Quick Battle, and Instant Skirmish as
## the game modes, with Codex and Settings as other menu options. The harness controls for picking
## chassis, seeds, domains, all that stuff can go in the respective sub-menus, so it's still
## accessible, just laid out more like an actual game"). The title's buttons stand at the foot of the
## glass, and past it every page is laid out for a phone as the campaign's are (MenuScreen): what a
## mode is set to stands as tiles, all of it on one glass, and a tap on one opens what it may be.
##   TITLE             the four modes, a mode's saved run named under it, then CODEX and SETTINGS
##   CAMPAIGN          CONTINUE the saved run, NEW CAMPAIGN, and the seed a new run drafts on
##   GAUNTLET          the same, and the commander's powers a new run brings
##   QUICK BATTLE      a battle as a run deals it (Ryan, 7 November: "as it will be in the final
##                     game"): the squad, the powers, the domain, its boss, a guest, the map's shape,
##                     the tier and the Convergence, and the seed; CONTINUE a saved one, START
##   INSTANT SKIRMISH  one fight: the squad, the powers, and A COMPOSITION picked by domain, tier and
##                     threat rating (Ryan, 6 November), or BY HAND, packs and a boss; START
##   SQUAD             every Frame, a tile each, the one tapped said under them; DEPLOY sends it, in
##                     the order picked, and KIT opens its page
##   KIT               a Frame's page as the hangar's is: the Frame in the bay, its die and its module
##                     slots, each opening what it may take, all of it free, and its upgrades, the
##                     quick battle's and the skirmish's alike
##   CODEX             every Frame, every Sprite and the keywords
##   SETTINGS          the pause menu's settings page (PauseMenu.open_on), the knobs of play
## A mode opens under the loading cover (LoadingScreen) and the menu waits hidden behind it; the
## mode's way out comes back to the page it was opened from. The choices are a MenuSetup, kept between
## launches in user://.

const SKIRMISH_SCENE := preload("res://game/skirmish/skirmish_screen.tscn")
const BATTLE_SCENE := preload("res://game/battle/battle_screen.tscn")
const PAGES := ["title", "campaign", "gauntlet", "battle", "skirmish", "squad", "kit", "codex"]
const TITLES := {"campaign": "CAMPAIGN", "gauntlet": "GAUNTLET", "battle": "QUICK BATTLE", "skirmish": "INSTANT SKIRMISH", "squad": "SQUAD", "codex": "CODEX"}
const CODEX_TABS := ["frames", "sprites", "keywords"]
const MODE_H := 96.0        # a mode's button on the title page
const KIT_SHARE := 0.74     # the glass a kit's page takes at most, and its pickers always, so the Frame it fits stays in sight over it
const PACK_OF := 4          # how many a pack added by hand opens at
## What the Convergence is shown from: Ryan counts a run's first battle as Convergence 1 (19
## November), where the engine's count starts at nothing, so every place this menu shows one adds
## this. A label only: the setup keeps the engine's number.
const SHOWN_FROM := 1

var setup: MenuSetup
var page := "title"
var codex_tab := "frames"
var codex_domain := ""     # the domain its SPRITES stand on, "" for the first
var _squad_from := "battle"      # the page SQUAD's BACK returns to
var _squad_shown := ""           # the Frame SQUAD's callout speaks of
var _kit := ""                   # the chassis whose KIT page is open
var _kit_from := "squad"         # and the page its BACK returns to
var _stats_open := false         # that page's stats readout is unfolded
var _by_hand := true             # the instant skirmish stands on its packs and its boss, else on a composition
var _composition_kept := ""      # the composition picked before BY HAND was tapped
var _launched_from := "title"    # the page a mode's way out comes back to
var _go := Callable()            # what the page's filled button does
var _title_box: VBoxContainer    # the title page
var _ground: Mark                # the glass a short page leaves over its panel
var _start: HudButton = null     # the page's own launch, CONTINUE beside it or not
var _seed_tile: HudTile = null
var _shape_tile: HudTile = null
var _seed_said: Label = null     # the seed on its popup's keys, and
var _seed_typed := ""            # what is typed there so far,
var _seed_fresh := true          # the first key to start it again
var _settings: PauseMenu = null
var _current: Node = null        # the mode up, null on the menu


func _ready() -> void:
	get_tree().quit_on_go_back = false   # Godot shuts the app on the phone's own back otherwise; `_phone_back` takes it
	PerfLog.start(get_tree())   # a debug build's frame log, when switched on (RIFTGATE_PERF=1, or user://perf_log on the phone)
	Settings.apply()
	refit_trial()
	Settings.field_trial(true)
	Hud.oversample(get_window())   # text rasterised at the glass's density, not the design's
	add_child(FramePace.new("menu"))   # the bay at the pace the player set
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
	_db = s.db
	for c in get_children():
		if c != _settings and c != _current and not c is LoadingScreen and not c is FramePace:   # the settings and a mode outlive a rebuild the settings asked for, the menu's pace every one
			c.queue_free()
	_by_hand = setup.picked_composition().is_empty()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # text, see Hud.oversample; pixel art pins nearest on itself
	# The menu must not swallow input meant for the mode it hosts, so the root ignores the mouse.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := HudBackdrop.new()
	bg.scan = bool(Settings.display.get("scan", true))
	var col := _lay_out(bg)
	_stand_page(_current == null)
	_head = _make_titles()
	col.add_child(_head)
	_title_box = VBoxContainer.new()
	_title_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title_box.add_theme_constant_override("separation", 12)
	col.add_child(_title_box)
	_ground = Mark.new()
	_ground.faint = true
	_ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_ground)
	col.add_child(_make_panel())
	_codex = CodexBox.new()
	add_child(_codex)
	if _settings != null:
		_settings.move_to_front()   # over the menu it drew again
	show_page(page)


## Show page `p` (one of PAGES).
func show_page(p: String) -> void:
	page = p if PAGES.has(p) else "title"
	_pick = {}
	_refresh()


## The page drawn from the setup as it stands.
func _refresh() -> void:
	_clear_page()
	for c in _title_box.get_children():
		_title_box.remove_child(c)
		c.queue_free()
	_go = Callable()
	_start = null
	_seed_tile = null
	_shape_tile = null
	if page == "kit" and not _db.chassis.has(_kit):
		page = "squad"
	var on_title := page == "title"
	var in_bay := page == "kit" and scenery and is_inside_tree()   # a Frame's kit is fitted in the bay, as the campaign's is
	_stand_bay(in_bay)
	_scrim.visible = in_bay
	_ground.self_modulate.a = 0.0 if in_bay else 1.0
	_head.visible = not on_title
	_ground.visible = not on_title
	_panel.visible = not on_title
	_title_box.visible = on_title
	_title.text = str(TITLES.get(page, ""))
	_sub.text = ""
	match page:
		"title": _title_page()
		"campaign": _campaign_page()
		"gauntlet": _gauntlet_page()
		"battle": _battle_page()
		"skirmish": _skirmish_page()
		"squad": _squad_page()
		"kit": _kit_page()
		"codex": _codex_page()
	_fit_titles(_glass.x - SIDE * 2.0)
	_page_drawn()


## A page may have the glass from its head down, but for a kit's, which leaves its Frame in sight; a
## list of everything there is, or a picker, takes all it may whatever it shows.
func _panel_most() -> float:
	if page == "kit":
		return roundf(_tall() * KIT_SHARE)
	return _tall() - _head.get_combined_minimum_size().y - 20.0


func _panel_steady() -> bool:
	return not _pick.is_empty() or page == "squad" or page == "codex"


func _on_primary() -> void:
	if _go.is_valid():
		_go.call()


## BACK: out of a picker to its page, SQUAD and KIT to the page that opened each, and any other to
## the title. A composition's picker left with nothing taken puts back what it was opened on.
func _on_back() -> void:
	if not _pick.is_empty():
		var was: Array = _pick.get("was", [])
		if not was.is_empty():
			setup.comp_faction = str(was[0])
			setup.fight_tier = int(was[1])
			setup.rating = int(was[2])
		_pick = {}
		_refresh()
		return
	match page:
		"squad": show_page(_squad_from)
		"kit": show_page(_kit_from)
		_: show_page("title")


# ---------------------------------------------------------------- the title

func _title_page() -> void:
	var top := VBoxContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 14)
	_title_box.add_child(top)
	var mark := Mark.new()
	mark.custom_minimum_size = Vector2(0, 132)
	top.add_child(mark)
	var word := Hud.label("RIFTGATE", 84, Palette.INK, _wordmark_font())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(word)
	_mode_button("CAMPAIGN", "campaign", "A RUN IS SAVED" if SaveGame.campaign_exists() else "")
	_mode_button("GAUNTLET", "gauntlet", "A RUN IS SAVED" if SaveGame.gauntlet_exists() else "")
	_mode_button("QUICK BATTLE", "battle", "A BATTLE IS SAVED" if SaveGame.exists() else "")
	_mode_button("INSTANT SKIRMISH", "skirmish", "")
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 12)
	_title_box.add_child(more)
	for pair in [["CODEX", func() -> void: show_page("codex")], ["SETTINGS", _open_settings]]:
		var b := _button(str(pair[0]), pair[1])
		b.font_size = 24
		b.custom_minimum_size = Vector2(0, FootBar.TALL)
		more.add_child(b)


## A mode on the title page: its button, and in it what it keeps saved, if anything.
func _mode_button(text: String, to: String, saved: String) -> void:
	var b := HudButton.new(text, func() -> void: show_page(to))
	b.under = saved
	b.font_size = 32
	b.custom_minimum_size = Vector2(0, MODE_H)
	_title_box.add_child(b)


## The title's face: the display face set wide.
static func _wordmark_font() -> Font:
	var f := FontVariation.new()
	f.base_font = Hud.display_bold()
	f.spacing_glyph = 8
	return f


## The mark over the title: the icon's hex ring and its dot, in the HUD's colour, the loading
## cover's ring standing still. `faint`, it stands behind a page's empty glass, where there is
## enough of it.
class Mark extends Control:
	var faint := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if faint and size.y < LoadingScreen.RING * 4.0:
			return
		var c := size * 0.5
		var ink := Color(Palette.HUD, 0.28 if faint else 1.0)
		var ring := Hex.corners(c, LoadingScreen.RING)
		draw_polyline(ring + PackedVector2Array([ring[0]]), ink, LoadingScreen.RING_W, true)
		draw_circle(c, LoadingScreen.RING * 0.2, ink)


# ---------------------------------------------------------------- the campaign and the Gauntlet

func _campaign_page() -> void:
	var saved := SaveGame.campaign_exists()
	_sub.text = "A RUN IS SAVED" if saved else ""
	_list.add_child(RunCards.section("A NEW CAMPAIGN"))
	_list.add_child(_line("Its first Frames are drafted on the seed." + ("\nTaking the draft replaces the saved run." if saved else "")))
	_list.add_child(_seed_tiles())
	_offer_launch("NEW CAMPAIGN", _on_campaign, _on_campaign_resume if saved else Callable())


func _gauntlet_page() -> void:
	var saved := SaveGame.gauntlet_exists()
	_sub.text = "A RUN IS SAVED" if saved else ""
	_list.add_child(RunCards.section("A NEW GAUNTLET"))
	_list.add_child(_line("Its first Frames are drafted on the seed." + ("\nThe first pick replaces the saved run." if saved else "")))
	_list.add_child(_seed_tiles())
	_power_rows()
	_offer_launch("NEW GAUNTLET", _on_gauntlet, _on_gauntlet_resume if saved else Callable())


## A mode's launch at the page's foot: `start` filled, or, with one saved, CONTINUE filled and
## `start` beside it. Not `ready`, `start` is greyed, and `under` says why.
func _offer_launch(start: String, on_start: Callable, on_again: Callable, under: String = "", ready := true) -> void:
	if on_again.is_valid():
		_start = _bar.also(start, on_start, under, ready)
		_bar.offer("CONTINUE")
		_go = on_again
	else:
		_start = _bar.offer(start, under, ready)
		_go = on_start


# ---------------------------------------------------------------- what a page is set to

## One thing a page is set to, what it stands at over what it is, opening what else it may be.
func _field(value: String, caption: String, on_open: Callable) -> HudTile:
	var t := HudTile.new(value, on_open)
	t.wide = true
	t.foot = caption
	t.name_size = 21
	t.tag = caption
	return t


## What a field may be, in a popup under `why`: `tiles`, each picked by its tag, the one standing lit.
## A tap picks one, and on the one standing puts the popup away.
func _offer_tiles(title: String, why: String, tiles: Array, standing: String, on_pick: Callable) -> void:
	var s := _open_info(title)
	s.add(_line(why))
	for t in tiles:
		t.chosen = str(t.tag) == standing
		t.pressed.connect(_close_info if t.chosen else on_pick.bind(str(t.tag)))
	s.add(HudTile.grid(tiles, 4, HudTile.TALL))


## The same of words alone: `options` is [key, word, a line under it, whether it may be picked] each,
## `cols` to a row.
func _offer_words(title: String, why: String, options: Array, standing: String, cols: int, on_pick: Callable) -> void:
	var s := _open_info(title)
	s.add(_line(why))
	s.add(_word_keys(options, standing, cols, on_pick))


func _word_keys(options: Array, standing: String, cols: int, on_pick: Callable) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", int(HudTile.GAP))
	g.add_theme_constant_override("v_separation", int(HudTile.GAP))
	for o in options:
		var on := str(o[0]) == standing
		var b := _button(str(o[1]), _close_info if on else on_pick.bind(str(o[0])), bool(o[3]), on)
		b.under = str(o[2])
		b.custom_minimum_size = Vector2(0, 68 if b.under.is_empty() else 76)
		g.add_child(b)
	return g


## The numbers `lo` to `hi`, a key each, six to a row; those under `from` may not be picked.
func _number_keys(lo: int, hi: int, from: int, standing: int, on_pick: Callable) -> GridContainer:
	var options: Array = []
	for n in range(lo, hi + 1):
		options.append([str(n), str(n), "", n >= from])
	return _word_keys(options, str(standing), 6, func(key: String) -> void: on_pick.call(int(key)))


## A domain as a tile: the first Sprite of its spawn list over its name.
func _domain_tile(fid: String) -> HudTile:
	var t := HudTile.new(_domain_name(fid))
	var first := _db.spawn_table(fid, 1)
	if not first.is_empty():
		t.show_picture(Sprites.combat_foe(str(first[0][0])))
	t.tag = fid
	return t


func _domain_tiles(but: String = "") -> Array:
	return _db.factions.keys().filter(func(fid) -> bool: return str(fid) != but).map(func(fid) -> HudTile: return _domain_tile(str(fid)))


## A tile for none of what the others are.
func _none_tile(word: String) -> HudTile:
	var t := HudTile.new(word)
	t.glyph = "blank"
	t.socket = true
	t.tag = "-"
	return t


## A Sprite's tile where several are listed: a promoted form shares its hero's name (Ryan, 21
## October), so it says which it is, and a back-rank Sprite that it is one.
func _sprite_tile(fid: String) -> HudTile:
	var t := RunCards.foe_tile(_db, fid, Callable())
	var f: Dictionary = _db.foes.get(fid, {})
	t.foot = "PROMOTED" if f.has("promotes") else ("BACK RANK" if str(f.get("rank", "front")) == "back" else "")
	return t


# ---------------------------------------------------------------- the seed

## The seed every mode starts from (MenuSetup.seed_value), opening its keys, and another at random;
## with them, on a page that sets more, `more`.
func _seed_tiles(more: Array = []) -> GridContainer:
	_seed_tile = _field(str(setup.seed_value), "SEED", _open_seed)
	var tiles: Array = [_seed_tile, _field("RANDOM", "A NEW SEED", func() -> void: set_seed(randi_range(1, MenuSetup.MAX_SEED)))]
	return HudTile.grid(tiles + more, 2 + more.size(), HudTile.WIDE)


## The seed typed on the popup's own keys, so no keyboard comes up over it. Each key sets it at once.
func _open_seed() -> void:
	var s := _open_info("SEED", "1 TO %d" % MenuSetup.MAX_SEED)
	s.add(_line("Every mode starts from it: a battle's map, every fight's dice, a run's draft."))
	_seed_said = Hud.label("", 56, Palette.INK, Hud.display_bold())
	_seed_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.closed.connect(func() -> void: _seed_said = null)
	s.add(_seed_said)
	var options: Array = []
	for key in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "ERASE", "0", "RANDOM"]:
		options.append([key, key, "", true])
	s.add(_word_keys(options, "", 3, type_seed))
	_restart_seed()


## A key of the seed's: a digit after what is typed (the first starts it again), ERASE the last of
## them, RANDOM another altogether. What would pass the most a seed may be is not taken.
func type_seed(key: String) -> void:
	if key == "RANDOM":
		set_seed(randi_range(1, MenuSetup.MAX_SEED))
		return
	var typed := _seed_typed.left(-1) if key == "ERASE" else ("" if _seed_fresh else _seed_typed) + key
	if int(typed) > MenuSetup.MAX_SEED:
		return
	_seed_fresh = false
	_seed_typed = typed if int(typed) > 0 else ""
	if int(typed) > 0:
		setup.seed_value = int(typed)
	_show_seed()


func set_seed(v: int) -> void:
	setup.seed_value = clampi(v, 1, MenuSetup.MAX_SEED)
	_restart_seed()


func _restart_seed() -> void:
	_seed_typed = str(setup.seed_value)
	_seed_fresh = true
	_show_seed()


func _show_seed() -> void:
	if _seed_tile != null:
		_seed_tile.title = str(setup.seed_value)
		_seed_tile.queue_redraw()
	if _shape_tile != null:
		_shape_tile.title = _shape_word()
		_shape_tile.queue_redraw()
	if _seed_said != null:
		_seed_said.text = _seed_typed if not _seed_typed.is_empty() else "—"


# ---------------------------------------------------------------- the quick battle

func _battle_page() -> void:
	var saved := SaveGame.exists()
	_sub.text = "A BATTLE IS SAVED" if saved else ""
	_squad_rows("battle")
	_power_rows()
	_list.add_child(RunCards.section("THE BATTLE"))
	var dom := setup.battle_domain()
	var bid := setup.battle_boss_id()
	var guest := setup.guest if setup.guest != dom else ""
	var domain := _field(_domain_name(dom), "DOMAIN", _choose_battle_domain)
	domain.show_picture(Sprites.combat_foe(str(_db.spawn_table(dom, 1)[0][0])) if not _db.spawn_table(dom, 1).is_empty() else null)
	var boss := _field(_foe_name(bid) if not bid.is_empty() else "NONE", "BOSS", _choose_battle_boss)
	boss.show_picture(Sprites.combat_foe(bid) if not bid.is_empty() else null)
	_shape_tile = _field(_shape_word(), "MAP SHAPE" if BattleMap.KINDS.has(setup.map_kind) else "MAP, BY THE SEED", _choose_map_shape)
	# The Convergence is shown as Ryan counts it, the first battle Convergence 1 (19 November:
	# "Shouldn't it be T1/C1 three, T1/C2 four?"); the engine's own count starts at nothing.
	_list.add_child(HudTile.grid([domain, boss,
		_field(Hud.roman(setup.battle_tier), "TIER", _choose_battle_tier), _field(str(setup.battle_ramp() + SHOWN_FROM), "CONVERGENCE", _choose_ramp),
		_field(_domain_name(guest) if not guest.is_empty() else "NONE", "GUEST DOMAIN", _choose_guest), _shape_tile], 2, HudTile.WIDE))
	_list.add_child(_seed_tiles([_field("DEFAULTS", "RESET ALL", _ask_defaults)]))
	_offer_launch("START BATTLE", _on_battle, _on_resume if saved else Callable(), _squad_word(), not setup.fielded().is_empty())


func _choose_battle_domain() -> void:
	_offer_tiles("THE BATTLE'S DOMAIN", "Its compositions, its elites and its bosses, as a run deals them.", _domain_tiles(), setup.battle_domain(), pick_battle_domain)


func pick_battle_domain(fid: String) -> void:
	if _db.factions.has(fid):
		setup.battle_faction = fid
		setup.battle_boss = ""
	_refresh_in_place()


func _choose_battle_boss() -> void:
	_offer_tiles("THE BATTLE'S BOSS", "At the tier, with its escort, sealed until the Rupture.",
		setup.battle_bosses().map(func(bid) -> HudTile: return RunCards.foe_tile(_db, str(bid), Callable())), setup.battle_boss_id(), pick_battle_boss)


func pick_battle_boss(bid: String) -> void:
	setup.battle_boss = bid
	_refresh_in_place()


## A guest domain: every other than the battle's own, which is no guest of its own (MenuSetup.make_battle).
func _choose_guest() -> void:
	var tiles: Array = [_none_tile("NONE")]
	tiles.append_array(_domain_tiles(setup.battle_domain()))
	_offer_tiles("A GUEST DOMAIN", "Its compositions take turns with the battle's domain's.", tiles, setup.guest if not setup.guest.is_empty() and setup.guest != setup.battle_domain() else "-", pick_guest)


func pick_guest(fid: String) -> void:
	setup.guest = fid if _db.factions.has(fid) else ""
	_refresh_in_place()


func _choose_battle_tier() -> void:
	var options: Array = []
	for t in range(1, 4):
		options.append([str(t), "TIER %s" % Hud.roman(t), "CONVERGENCE %d ON" % (ContentDB.first_ramp_of(t) + SHOWN_FROM), true])
	_offer_words("THE TIER", "Who comes, and the boss's numbers.", options, str(setup.battle_tier), 3, func(key: String) -> void: pick_battle_tier(int(key)))


func pick_battle_tier(tier: int) -> void:
	setup.battle_tier = clampi(tier, 1, 3)
	setup.ramp = setup.battle_ramp()   # a tier is never fought under its first Convergence
	_refresh_in_place()


func _choose_ramp() -> void:
	var s := _open_info("THE CONVERGENCE")
	s.add(_line("Counted from a run's first battle. The field's size, the opening's count, the beat and the compositions its gates hold go by it."))
	s.add(_number_keys(SHOWN_FROM, Ramp.TOP + SHOWN_FROM, ContentDB.first_ramp_of(setup.battle_tier) + SHOWN_FROM, setup.battle_ramp() + SHOWN_FROM, pick_ramp))


## The Convergence, as it is shown.
func pick_ramp(shown: int) -> void:
	setup.ramp = shown - SHOWN_FROM
	_refresh_in_place()


## The map's shape as it will be, picked or drawn by the seed.
func _shape_word() -> String:
	return BattleMap.shape_name(setup.map_kind if BattleMap.KINDS.has(setup.map_kind) else BattleMap.kind_for_seed(setup.seed_value)).to_upper()


func _choose_map_shape() -> void:
	var options: Array = [["-", "BY THE SEED", "", true]]   # the campaign's way: the shape the seed draws
	for kind in BattleMap.KINDS.keys():
		options.append([str(kind), BattleMap.shape_name(str(kind)).to_upper(), "", true])
	_offer_words("THE MAP'S SHAPE", "The seed draws one where none is picked.", options, setup.map_kind if BattleMap.KINDS.has(setup.map_kind) else "-", 2, pick_map_shape)


func pick_map_shape(kind: String) -> void:
	setup.map_kind = kind if BattleMap.KINDS.has(kind) else ""
	_refresh_in_place()


## DEFAULTS, asked first: the whole setup laid back, the kits with it.
func _ask_defaults() -> void:
	var s := _open_info("DEFAULTS?")
	s.add(_line("The starting squad in its stock kits, against the first domain. The quick battle and the instant skirmish share it."))
	s.act("DEFAULTS", func() -> void:
		_composition_kept = ""
		build(MenuSetup.defaults(_db)), true)


# ---------------------------------------------------------------- the instant skirmish

func _skirmish_page() -> void:
	match str(_pick.get("kind", "")):
		"foe":
			_pick_foe()
			return
		"composition":
			_pick_a_composition()
			return
	_squad_rows("skirmish")
	_power_rows()
	_list.add_child(RunCards.section("THE FIGHT"))
	_list.add_child(RunCards.tabs([["composition", "A COMPOSITION", -1], ["hand", "BY HAND", -1]], "hand" if _by_hand else "composition", _show_fight))
	var none := ""
	if _by_hand:
		_hand_rows()
		none = "NOTHING TO FIGHT" if setup.packs.is_empty() and setup.boss.is_empty() else ""
	else:
		_composition_rows()
		none = "NO COMPOSITION" if setup.picked_composition().is_empty() else ""
	_list.add_child(_seed_tiles([_field("DEFAULTS", "RESET ALL", _ask_defaults)]))
	var nobody := setup.fielded().is_empty()
	_offer_launch("START SKIRMISH", _on_fight, Callable(), _squad_word() if nobody or none.is_empty() else none, not nobody and none.is_empty())


## The fight's two ways, a tab each, the one shown the one START fights: by hand a composition is laid
## down, and kept for the way back.
func _show_fight(way: String) -> void:
	if _by_hand == (way == "hand"):
		return
	_by_hand = way == "hand"
	if _by_hand:
		_composition_kept = setup.composition
		setup.composition = ""
	elif setup.composition.is_empty():
		setup.composition = _composition_kept
		if setup.picked_composition().is_empty():
			setup.composition = ""
	_refresh_in_place()


## The composition picked, a card opening the rest.
func _composition_rows() -> void:
	var c := setup.picked_composition()
	if c.is_empty():
		var t := _add_tile("PICK A COMPOSITION", _open_compositions)
		t.wide = true
		t.name_size = 21
		t.tag = "composition"
		_list.add_child(HudTile.grid([t], 1, HudTile.WIDE))
		return
	var card := HudCard.new(_across() - Hud.SCROLL_BAR, _composition_name(c), _open_compositions)
	card.show_picture(Sprites.combat_foe(_lead_of(c)))
	card.state(_composition_kind(c))
	card.say(_composition_words(c))
	card.tag = "composition"
	_list.add_child(card)


func _composition_name(c: Dictionary) -> String:
	return str(c["id"]).replace("_", " ").to_upper()


## Its size, and how many Frames it is for.
func _composition_kind(c: Dictionary) -> String:
	return "%s  ·  FOR %d" % [str(c["size"]).to_upper(), ContentDB.squad_of(c)]


func _composition_words(c: Dictionary) -> String:
	return ", ".join((c["members"] as Array).map(func(m) -> String: return "%s ×%d" % [str(_db.foes.get(str(m[0]), {}).get("name", m[0])), int(m[1])]))


func _lead_of(c: Dictionary) -> String:
	return str((c["members"] as Array)[0][0])


func _open_compositions() -> void:
	_pick = {"kind": "composition", "take": setup.composition, "was": [setup.comp_faction, setup.fight_tier, setup.rating]}
	_refresh()


## The compositions as a battle deals them, by domain, tier and rating, a tile each; the one chosen
## says who is in it.
func _pick_a_composition() -> void:
	_title.text = "A COMPOSITION"
	_fixed.add_child(RunCards.domain_tabs(_db, setup.comp_faction if _db.factions.has(setup.comp_faction) else _db.default_faction(), pick_comp_domain))
	_fixed.add_child(RunCards.tabs([["1", "TIER I", -1], ["2", "TIER II", -1], ["3", "TIER III", -1]], str(setup.fight_tier), func(key: String) -> void: pick_fight_tier(int(key))))
	_fixed.add_child(RunCards.tabs([["0", "ANY", -1], ["1", "FOR 1", -1], ["2", "FOR 2", -1], ["3", "FOR 3", -1], ["4", "FOR 4", -1]], str(setup.rating), func(key: String) -> void: pick_rating(int(key))))
	var tiles: Array = []
	var shown: Dictionary = {}
	for c in setup.compositions_listed():
		var id := str(c["id"])
		var t := RunCards.foe_tile(_db, _lead_of(c), Callable())
		t.title = _composition_name(c)
		t.foot = "FOR %d" % ContentDB.squad_of(c)
		tiles.append(_pick_from(t, id, id))
		if t.chosen:
			shown = c
	_show_tiles(tiles, "None at this tier and rating.", HudTile.TALL_FOOT)
	if not shown.is_empty():
		_callout.say(RunCards.called(_composition_name(shown), _composition_kind(shown)))
		_callout.say(_line(_composition_words(shown)))
		var gate = shown.get("ramp", null)
		if gate is Array and (gate as Array).size() == 2:
			_callout.say(RunCards.plain("CONVERGENCE %d TO %d" % [int(gate[0]) + SHOWN_FROM, int(gate[1]) + SHOWN_FROM]))
	_bar.offer("PICK", "", not shown.is_empty())
	_go = func() -> void: pick_composition(str(_pick.get("take", "")))


func pick_comp_domain(fid: String) -> void:
	if _db.factions.has(fid):
		setup.comp_faction = fid
	_refresh()


func pick_fight_tier(tier: int) -> void:
	setup.fight_tier = clampi(tier, 1, 3)
	_refresh()


func pick_rating(rating: int) -> void:
	setup.rating = clampi(rating, 0, 4)
	_refresh()


func pick_composition(id: String) -> void:
	setup.composition = id
	if setup.picked_composition().is_empty():
		setup.composition = ""
	_by_hand = false
	_pick = {}
	_refresh()


## The fight by hand: its boss, its packs and one more, a tile each; then the boss's tier, and a
## domain's own spawn list and boss to start from.
func _hand_rows() -> void:
	var tiles: Array = []
	var boss := _add_tile("ADD A BOSS", _choose_fight_boss)
	if not setup.boss.is_empty():
		boss = RunCards.foe_tile(_db, setup.boss, _choose_fight_boss)
		boss.foot = "BOSS"
		boss.foot_ink = Palette.ENEMY
	boss.tag = "boss"
	tiles.append(boss)
	for i in range(setup.packs.size()):
		var t := _sprite_tile(str(setup.packs[i][0]))
		t.pressed.connect(_open_pack.bind(i))
		t.count = "×%d" % int(setup.packs[i][1])
		t.tag = "pack:%d" % i
		tiles.append(t)
	var add := _add_tile("ADD A PACK", _open_pack_foe.bind(setup.packs.size()))
	add.tag = "add"
	tiles.append(add)
	_list.add_child(HudTile.grid(tiles, 4, HudTile.TALL_FOOT))
	_list.add_child(HudTile.grid([_field(Hud.roman(setup.fight_tier), "THE BOSS'S TIER", _choose_fight_tier), _field("FROM A DOMAIN", "ITS PACKS AND A BOSS", _choose_hand_domain)], 2, HudTile.WIDE))


## An empty place in the fight, a tap filling it.
func _add_tile(word: String, on_pressed: Callable) -> HudTile:
	var t := HudTile.new(word, on_pressed)
	t.glyph = "plus"
	t.socket = true
	return t


func _choose_fight_tier() -> void:
	var options: Array = []
	for t in range(1, 4):
		options.append([str(t), "TIER %s" % Hud.roman(t), "", true])
	_offer_words("THE BOSS'S TIER", "The boss's numbers, and its own escort where no pack is listed.", options, str(setup.fight_tier), 3, func(key: String) -> void: pick_fight_tier(int(key)))


## A domain's spawn list and its boss, to edit from there.
func _choose_hand_domain() -> void:
	_offer_tiles("A DOMAIN'S PACKS", "Its spawn list and its first boss take the place of what is here.", _domain_tiles(), "", func(fid: String) -> void:
		setup.use_faction(fid)
		_refresh_in_place())


func _choose_fight_boss() -> void:
	var tiles: Array = [_none_tile("NONE")]
	for bid in setup.bosses():
		tiles.append(RunCards.foe_tile(_db, str(bid), Callable()))
	_offer_tiles("THE FIGHT'S BOSS", "The packs are its escort. With none listed it brings its own.", tiles, setup.boss if not setup.boss.is_empty() else "-", pick_fight_boss)


func pick_fight_boss(bid: String) -> void:
	setup.boss = bid if setup.bosses().has(bid) else ""
	_refresh_in_place()


## A pack by hand in a popup: its Sprite, opening the rest, how many stand in it, and REMOVE.
func _open_pack(i: int) -> void:
	var fid := str(setup.packs[i][0])
	var s := _open_info("PACK %s" % Hud.roman(i + 1))
	var card := HudCard.new(s.room(), _foe_name(fid), _open_pack_foe.bind(i))
	card.show_picture(Sprites.combat_foe(fid))
	card.state("CHANGE")
	card.say(str(_db.factions.get(_db.faction_of_foe(fid), {}).get("name", "")))
	card.tag = "sprite"
	s.add(card)
	s.add(RunCards.section("HOW MANY"))
	s.add(_number_keys(1, MenuSetup.MAX_STRENGTH, 1, int(setup.packs[i][1]), func(n: int) -> void: set_pack(i, n)))
	s.add(RunCards.plain("What the eight slots cannot hold is left out."))
	s.act("REMOVE", remove_pack.bind(i)).sound = "ui_back"


func set_pack(i: int, n: int) -> void:
	if i >= 0 and i < setup.packs.size():
		setup.packs[i][1] = clampi(n, 1, MenuSetup.MAX_STRENGTH)
	_refresh_in_place()


func remove_pack(i: int) -> void:
	if i >= 0 and i < setup.packs.size():
		setup.packs.remove_at(i)
	_refresh_in_place()


## The Sprites a pack may be of, a tab a domain: pack `i`'s own chosen, or for one past the last a
## pack more.
func _open_pack_foe(i: int) -> void:
	var fid := str(setup.packs[i][0]) if i < setup.packs.size() else ""
	_pick = {"kind": "foe", "pack": i, "take": fid, "tab": _db.faction_of_foe(fid) if not fid.is_empty() else str(_tabs.get("foe", ""))}
	_refresh()


func _pick_foe() -> void:
	var i := int(_pick["pack"])
	_title.text = "PACK %s" % Hud.roman(i + 1)
	_sub.text = "A PACK MORE" if i >= setup.packs.size() else ""
	var tab := _pick_tabs(_db.factions.keys().map(func(fid) -> Array: return [str(fid), _domain_name(str(fid)), -1]))
	_tabs["foe"] = tab
	var tiles: Array = []
	for fid in setup.pack_foes():
		if _db.faction_of_foe(str(fid)) == tab:
			tiles.append(_pick_from(_sprite_tile(str(fid)), str(fid), str(fid)))
	_show_tiles(tiles, "None.", HudTile.TALL_FOOT)
	if _shown_tile != null:
		var id := str(_pick["id"])
		_callout.say(RunCards.called(_foe_name(id), "", func() -> void: _read_codex(_db.codex_for_foe(_db.make_foe(id)))))
		_callout.say(RunCards.plain("%s  ·  %s" % [_domain_name(tab), "BACK RANK" if str(_db.foes[id].get("rank", "front")) == "back" else "FRONT RANK"]))
	_bar.offer("PICK", "", _shown_tile != null)
	_go = func() -> void: pick_pack_foe(i, str(_pick.get("take", "")))


## Pack `i` made of `fid`, or, past the last, a pack more.
func pick_pack_foe(i: int, fid: String) -> void:
	if setup.pack_foes().has(fid):
		if i >= 0 and i < setup.packs.size():
			setup.packs[i][0] = fid
		elif i == setup.packs.size():
			setup.packs.append([fid, PACK_OF])
	_pick = {}
	_refresh()


# ---------------------------------------------------------------- the squad

## The squad a page fields, a tile a Frame in the order they deploy, each opening its kit, and CHANGE.
func _squad_rows(from: String) -> void:
	var ids := setup.fielded()
	_list.add_child(RunCards.section("THE SQUAD"))
	var tiles: Array = []
	for i in range(ids.size()):
		var t := RunCards.frame_tile(_db, str(ids[i]), open_kit.bind(str(ids[i]), from))
		t.tick = Hud.roman(i + 1)
		t.foot = _kit_word(str(ids[i]))
		tiles.append(t)
	var more := HudTile.new("CHANGE" if not ids.is_empty() else "PICK A SQUAD", func() -> void:
		_squad_from = from
		show_page("squad"))
	more.glyph = "swap" if not ids.is_empty() else "hangar"
	more.socket = true
	more.wide = ids.is_empty()
	more.tag = "squad"
	tiles.append(more)
	_list.add_child(HudTile.grid(tiles, 5 if not ids.is_empty() else 1, HudTile.TALL_FOOT if not ids.is_empty() else HudTile.WIDE))


## How many deploy, for the button that sends them.
func _squad_word() -> String:
	var n := setup.fielded().size()
	return "NOBODY DEPLOYS" if n == 0 else "%d FRAME%s" % [n, "" if n == 1 else "S"]


func _refitted(id: String) -> bool:
	return setup.is_refit(id) or not setup.fitted_modules(id).is_empty() or not setup.branch_picks(id).is_empty()


func _kit_word(id: String) -> String:
	return "REFIT" if _refitted(id) else "STOCK"


## Every Frame the game can field, a tile each, its place in the squad on its corner; the one tapped
## said under them as its kit stands, with KIT and DEPLOY.
func _squad_page() -> void:
	var ids: Array = _db.chassis.keys()
	ids.sort_custom(func(a, b) -> bool: return str(_db.chassis[a]["name"]) < str(_db.chassis[b]["name"]))
	var out: Array[String] = []
	var tiles: Array = []
	var fielded := setup.fielded()
	if _squad_shown.is_empty() or not _db.chassis_runnable(_squad_shown):
		_squad_shown = str(fielded[0]) if not fielded.is_empty() else ""
	for id in ids:
		if not _db.chassis_runnable(str(id)):   # back in design or a planned draft: no tile to deploy
			out.append(str(_db.chassis[id]["name"]))
			continue
		if _squad_shown.is_empty():
			_squad_shown = str(id)
		var t := RunCards.frame_tile(_db, str(id), show_in_squad.bind(str(id)))
		t.tick = Hud.roman(fielded.find(str(id)) + 1) if fielded.has(str(id)) else ""
		t.foot = "TIER %s" % Hud.roman(_db.machine_tier(str(id), setup.branch_picks(str(id))))
		t.chosen = str(id) == _squad_shown
		if t.chosen:
			_shown_tile = t
		tiles.append(t)
	_sub.text = _squad_word() if fielded.is_empty() else "%s DEPLOY%s" % [_squad_word(), "S" if fielded.size() == 1 else ""]
	_list.add_child(HudTile.grid(tiles, 4, HudTile.TALL_FOOT))
	if not out.is_empty():
		_list.add_child(RunCards.plain("Back in design, so not fielded: %s." % ", ".join(out)))
	if _squad_shown.is_empty():
		return
	var shown := _squad_shown
	var place := fielded.find(shown)
	_say_frame(_unit_of(shown), "SQUAD %s" % Hud.roman(place + 1) if place >= 0 else "")
	_callout.say(RunCards.plain(_kit_words(shown)))
	_bar.also("KIT", open_kit.bind(shown, "squad"))
	if place < 0:
		_bar.offer("DEPLOY", "SQUAD %d/%d" % [fielded.size(), Campaign.SQUAD], setup.can_deploy(shown))
	else:
		_bar.offer("BENCH")
	_go = toggle_deploy.bind(shown)


## The Frame the squad's callout speaks of.
func show_in_squad(id: String) -> void:
	_squad_shown = id
	_refresh_in_place()


## A Frame's kit past its die, in a line: STOCK or REFIT, its modules and its upgrades.
func _kit_words(id: String) -> String:
	var bits: Array = [_kit_word(id)]
	for mid in setup.fitted_modules(id):
		bits.append(_db.module_name(str(mid)).to_upper())
	for step in _db.branch_steps(id, setup.branch_picks(id)):
		bits.append(str(step["name"]).to_upper())
	return "  ·  ".join(bits)


## DEPLOY: a Frame joins the squad at its end; BENCH, it leaves it.
func toggle_deploy(id: String) -> void:
	if setup.team.has(id):
		setup.team.erase(id)
	elif setup.can_deploy(id):
		setup.team.append(id)
	_refresh_in_place()


# ---------------------------------------------------------------- a Frame's kit

func open_kit(id: String, from: String = "squad") -> void:
	_kit = id
	_kit_from = from
	_stats_open = false
	show_page("kit")


## A Frame's kit, laid out as its page in the campaign's hangar is: STATS, its codex and its upgrades;
## its die as it deploys, a hardpoint's entry opening what it may take and an Integrated one what it
## says; its module slots the same; and STOCK and EMPTY ALL at the foot.
func _kit_page() -> void:
	var id := _kit
	var u := _unit_of(id)
	_to_pad(u, "%s:%s:%s" % [id, ",".join(setup.picks(id)), ",".join(setup.branch_picks(id))])
	_title.text = _chassis_name(id)
	var bits: Array = ["TIER %s" % Hud.roman(_db.machine_tier(id, setup.branch_picks(id)))]
	for step in _db.branch_steps(id, setup.branch_picks(id)):
		bits.append(str(step["name"]).to_upper())
	bits.append(_kit_word(id))
	_sub.text = "  ·  ".join(bits)
	match str(_pick.get("kind", "")):
		"hardpoint":
			_pick_hardpoint(u)
			return
		"module":
			_pick_module()
			return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_button("STATS", func() -> void:
		_stats_open = not _stats_open
		_refresh_in_place(), true, _stats_open))
	row.add_child(_button("CODEX", func() -> void: _read_codex(_db.codex_for_unit(u))))
	if _db.branch_builds(id).size() > 1:
		row.add_child(_button("UPGRADES", _choose_build))
	_fixed.add_child(row)
	# The die as it deploys: its Integrated pieces, then its hardpoints' pieces in order, then an
	# empty entry for each hardpoint left bare (MenuSetup.fitted): each entry opens the hardpoint it
	# stands for.
	var fixed_n: int = _db.chassis[id].get("fixed", []).size()
	var slots := _slots_by_entry(id, u.die.faces.size() - fixed_n)
	_list.add_child(RunCards.die_tiles(_db, u.die.faces, func(i: int) -> void:
		if i < fixed_n or i - fixed_n >= slots.size():
			_read_entry(u, i)
		else:
			open_hardpoint(int(slots[i - fixed_n])), true))
	var held := setup.module_picks(id)
	if not held.is_empty():
		_list.add_child(_slot_tiles(held, open_module))
	if _stats_open:
		_callout.say(RunCards.plain(RunCards.make_of(_db, id)))
		_callout.say(RunCards.numbers(u))
		if not u.passive.is_empty():
			_callout.say(RunCards.passive_said(u, _say_across()))
	_bar.also("STOCK", stock_kit.bind(id), "", _refitted(id))
	_bar.also("EMPTY ALL", empty_kit.bind(id), "", not setup.fitted(id).is_empty())


## The Frame the setup would field from chassis `id`.
func _unit_of(id: String) -> Unit:
	return _db.make_mech(id, 1, Vector2i.ZERO, setup.fitted(id), setup.fitted_modules(id), setup.branch_picks(id))


## The hardpoint each entry past the Integrated ones stands for: the filled hardpoints in order,
## then the bare ones (the die deals its empty entries last).
func _slots_by_entry(id: String, n: int) -> Array:
	var filled: Array = []
	var bare: Array = []
	var p := setup.picks(id)
	for k in range(p.size()):
		(bare if str(p[k]).is_empty() else filled).append(k)
	return (filled + bare).slice(0, n)


## A hardpoint opened: what it holds, and every component content deals to fit there, a tab a tier and
## one for the Integrated; the one chosen says what it is on this Frame, and FIT puts it on. The
## picker stays for the next.
func open_hardpoint(slot: int) -> void:
	var held := str(setup.picks(_kit)[slot])
	_pick = {"kind": "hardpoint", "slot": slot, "tab": _shelf_of(held) if not held.is_empty() else str(_tabs.get("piece", ""))}
	_refresh()


## The tab a component stands under: its tier, or the Integrated.
func _shelf_of(cid: String) -> String:
	return "0" if _db.is_fixed(cid) else str(clampi(_db.component_tier(cid), 1, 3))


func _pick_hardpoint(u: Unit) -> void:
	var id := _kit
	var slot := int(_pick["slot"])
	var held := str(setup.picks(id)[slot])
	var fixed_n: int = _db.chassis[id].get("fixed", []).size()
	var place := fixed_n + _slots_by_entry(id, setup.picks(id).size()).find(slot)
	_slot_head("ENTRY %s" % Hud.roman(place + 1), held, "EMPTY HARDPOINT", RunCards.face_of(_db, held) if not held.is_empty() else null, func() -> void: _read_entry(u, place))
	var by := {"1": [], "2": [], "3": [], "0": []}   # by tier, the Integrated at none
	for cid in _db.components.keys():
		if _db.component_dealt(str(cid)):   # a draft nothing deals is no pick
			(by[_shelf_of(str(cid))] as Array).append(str(cid))
	var tab := _pick_tabs([["1", "TIER I", by["1"].size()], ["2", "TIER II", by["2"].size()], ["3", "TIER III", by["3"].size()], ["0", "INTEGRATED", by["0"].size()]])
	_tabs["piece"] = tab
	var ids: Array = by[tab]
	ids.sort_custom(func(a, b) -> bool: return _db.component_name(a) < _db.component_name(b))
	_show_pieces(ids, held)
	var take := str(_pick.get("take", ""))
	_offer_fit(held, _db.make_mech(id, 1, Vector2i.ZERO, [take], setup.fitted_modules(id), setup.branch_picks(id)) if not take.is_empty() else null, func(cid: String) -> void: fit_component(id, slot, cid))


## A picker's pieces, the one the slot holds ticked.
func _show_pieces(ids: Array, held: String) -> void:
	var tiles: Array = []
	for pid in ids:
		var t := _pick_tile(str(pid), str(pid), "TIER %s" % Hud.roman(int(_db.modules[pid].get("tier", 1))) if _db.modules.has(pid) else "")
		t.tick = "check" if str(pid) == held else ""
		tiles.append(t)
	_show_tiles(tiles, "None.", HudTile.TALL_FOOT if not ids.is_empty() and _db.modules.has(ids[0]) else HudTile.TALL)


## The piece chosen in a picker said as the Frame `wearing` it has it, with FIT, and STRIP for the one
## held; `fit` is called with a piece's id, "" for none.
func _offer_fit(held: String, wearing: Unit, fit: Callable) -> void:
	if not held.is_empty():
		_bar.also("STRIP", fit.bind(""))
	if _shown_tile == null:
		_pick["take"] = ""
	else:
		_say_piece(str(_pick["id"]), wearing)
	_bar.offer("FIT", "", _shown_tile != null)
	_go = fit.bind(str(_pick.get("take", "")))


func fit_component(id: String, slot: int, cid: String) -> void:
	setup.set_pick(id, slot, cid)
	_pick["take"] = ""
	_refresh_in_place()


## A module slot opened: what it holds, and every module content deals, the lowest tier first.
func open_module(slot: int) -> void:
	_pick = {"kind": "module", "slot": slot}
	_refresh()


func _pick_module() -> void:
	var id := _kit
	var slot := int(_pick["slot"])
	var held := str(setup.module_picks(id)[slot])
	_slot_head("SLOT %s" % Hud.roman(slot + 1), held, "EMPTY MODULE SLOT", null, _read_module.bind(held))
	var ids: Array = _db.modules.keys().filter(func(mid) -> bool: return _db.module_dealt(str(mid)))
	ids.sort_custom(func(a, b) -> bool: return [int(_db.modules[a].get("tier", 1)), _db.module_name(a)] < [int(_db.modules[b].get("tier", 1)), _db.module_name(b)])
	_show_pieces(ids, held)
	_offer_fit(held, null, func(mid: String) -> void: fit_module(id, slot, mid))


func fit_module(id: String, slot: int, mid: String) -> void:
	setup.set_module(id, slot, mid)
	_pick["take"] = ""
	_refresh_in_place()


## Every build the chassis allows (the Storm Petrel's first, 17 November), as a run's upgrades will
## buy them, a card each in a popup: none first, then each by its steps in the order taken, with what
## its last step brings.
func _choose_build() -> void:
	var id := _kit
	var s := _open_info("UPGRADES", _chassis_name(id))
	var standing := setup.branch_picks(id)
	for b in _db.branch_builds(id):
		var picks: Array = b
		var steps := _db.branch_steps(id, picks)
		var on := picks == standing
		var card := HudCard.new(s.room(), ", ".join(steps.map(func(st) -> String: return str(st["name"]).to_upper())) if not steps.is_empty() else "NO UPGRADE", _close_info if on else pick_build.bind(id, picks))
		card.state("TIER %s" % Hud.roman(_db.machine_tier(id, picks)))
		card.chosen = on
		if not steps.is_empty():
			card.say(Templates.with_self(str(steps.back()["description"]), {"self": str(_db.chassis[id].get("name", id))}))
		card.tag = ",".join(picks)
		s.add(card)


func pick_build(id: String, picks: Array) -> void:
	setup.set_branches(id, picks)
	_refresh_in_place()


## STOCK: the chassis's own loadout back, its modules and upgrades off.
func stock_kit(id: String) -> void:
	setup.reset_loadout(id)
	setup.modules.erase(id)
	setup.branches.erase(id)
	_refresh_in_place()


## EMPTY ALL: every hardpoint bare.
func empty_kit(id: String) -> void:
	for slot in range(setup.picks(id).size()):
		setup.set_pick(id, slot, "")
	_refresh_in_place()


# ---------------------------------------------------------------- the commander's powers

## The commander's powers the squad brings (the bible's section 8), a tile a slot.
func _power_rows() -> void:
	_list.add_child(RunCards.section("THE COMMANDER'S POWERS"))
	_list.add_child(_power_tiles(setup.powers, _open_power))


func _open_power(slot: int) -> void:
	_choose_power(slot, setup.powers, pick_power)


func pick_power(slot: int, id: String) -> void:
	setup.set_power(slot, id)
	_refresh_in_place()


# ---------------------------------------------------------------- the codex and the settings

## The codex (Ryan, 19 December: the menu's CODEX): every Frame, every Sprite by its domain, each
## opening its codex, and the keywords list the pause menu holds. Nothing keeps what a player has
## met yet, so all of it shows, as on the campaign's INTEL.
func _codex_page() -> void:
	_fixed.add_child(RunCards.tabs(CODEX_TABS.map(func(t) -> Array: return [t, str(t).to_upper(), -1]), codex_tab, func(key: String) -> void:
		codex_tab = key
		_refresh()))
	match codex_tab:
		"frames": _list.add_child(RunCards.codex_frames(_db, _codex))
		"sprites":
			_fixed.add_child(RunCards.domain_tabs(_db, codex_domain, func(key: String) -> void:
				codex_domain = key
				_refresh()))
			_list.add_child(RunCards.codex_sprites(_db, _codex, codex_domain))
		"keywords": PauseMenu.keyword_rows(_list, _across() - Hud.SCROLL_BAR)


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


# ---------------------------------------------------------------- launching

## INSTANT SKIRMISH's START: the squad against the fight set up, the fight's trials read as a battle
## reads them (when Phased lands is a fight's).
func _on_fight() -> void:
	Settings.field_trial(true)
	setup.save()
	_launch("INSTANT SKIRMISH", func() -> Node:
		var sk := setup.make_skirmish()
		if sk == null:
			return null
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
	setup.save()
	_launch("QUICK BATTLE", func() -> Node: return _battle_screen(setup.make_battle()))


## QUICK BATTLE's CONTINUE: the saved battle, where it stood (the button shows while one exists).
func _on_resume() -> void:
	_launch("QUICK BATTLE", func() -> Node: return _battle_screen(SaveGame.load()))


func _battle_screen(b: Battle) -> BattleScreen:
	if b == null:
		return null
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
	_launch("GAUNTLET", func() -> Node: return _gauntlet_screen(SaveGame.load_gauntlet()))


func _gauntlet_screen(r: Gauntlet) -> GauntletScreen:
	if r == null:
		return null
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
	_launch("CAMPAIGN", func() -> Node:
		var c := SaveGame.load_campaign()
		if c == null:
			return null
		var screen := CampaignScreen.new()
		screen.run = c
		return _campaign_screen(screen))


func _campaign_screen(screen: CampaignScreen) -> CampaignScreen:
	screen.autosave_enabled = true
	screen.back_requested.connect(_back)
	screen.quit_requested.connect(_back)
	return screen


## A mode up under the loading cover: the cover is drawn first, the mode built under it, its battle
## or its save's reading included, and the menu hidden behind it. `make` gives null where there is
## nothing to open, and the menu stays.
func _launch(words: String, make: Callable) -> void:
	_close_info()
	_launched_from = page
	LoadingScreen.cover(self, words, func() -> void: _show(make.call()))


func _show(node: Node) -> void:
	if node == null:
		return
	if OS.has_feature("web"):
		# On a phone's browser (tools/phone.sh) the button press is the gesture that lets the page
		# go full screen, so the address bar leaves and the height is real.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_stand_page(false)
	_drop_bay()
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


## Escape and the phone's own back do what BACK does: a popup's, then the page's; a mode's screen takes
## its own. On the desk a seed is typed on the keyboard too.
func _unhandled_input(event: InputEvent) -> void:
	if _seed_said != null and event is InputEventKey and event.is_pressed():
		var key := event as InputEventKey
		var typed := "ERASE" if key.keycode == KEY_BACKSPACE else char(key.unicode) if key.unicode >= 48 and key.unicode <= 57 else ""
		if not typed.is_empty():
			type_seed(typed)
			get_viewport().set_input_as_handled()
			return
	if not event.is_action_pressed("ui_cancel"):
		return
	if _current != null:
		pass   # the mode's screen takes its own: a BACK, or its menu, whose QUIT is the way out
	elif _codex.is_open():
		_codex.close()
	elif _info != null:
		_close_info()
	elif _settings != null and _settings.is_open():
		_settings.close()
	elif page != "title":
		_on_back()
	else:
		return
	get_viewport().set_input_as_handled()
