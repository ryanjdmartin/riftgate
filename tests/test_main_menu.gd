extends TestCase

## The main menu: its setup (the squad's kits, the quick battle and the instant skirmish it
## launches, the commander's powers, kept between launches), a headless drive of its pages, and
## the loading cover its modes open under. Content-agnostic: every id comes from the content in
## file order.

const MENU := preload("res://game/main_menu.gd")
const TMP := "user://test_menu_setup.json"


func _db() -> ContentDB:
	return ContentDB.load_default()


## A chassis with at least two hardpoints, and a component its stock does not carry.
func _refit_pair(db: ContentDB) -> Array:
	for id in db.chassis.keys():
		var stock: Array = db.chassis[id].get("loadout", [])
		if int(db.chassis[id].get("hardpoints", 0)) < 2:
			continue
		for cid in db.components.keys():
			if not stock.has(cid):
				return [str(id), str(cid)]
	return []


func test_the_defaults_are_the_contents() -> void:
	var db := _db()
	var s := MenuSetup.defaults(db)
	assert_eq(s.team, db.default_team(), "the starting team")
	assert_true(s.loadouts.is_empty(), "in stock")
	var fac := db.default_faction()
	var table: Array = []
	for e in db.spawn_table(fac, 1):
		table.append([str(e[0]), int(e[1])])
	assert_eq(s.packs, table, "a fight against the first faction's spawn list")
	assert_eq(s.boss, str(db.bosses_of(fac)[0]), "and its first boss")
	assert_eq(s.battle_domain(), fac, "a battle against the first domain")
	assert_eq(s.battle_boss_id(), str(db.bosses_of(fac)[0]), "and its first boss")
	for b in s.bosses():
		assert_false(s.pack_foes().has(b), "a boss is never a pack's foe")


func test_a_refit_reaches_the_machines_die() -> void:
	var db := _db()
	var pair := _refit_pair(db)
	assert_false(pair.is_empty(), "the content has a machine to refit")
	var id: String = pair[0]
	var cid: String = pair[1]
	var s := MenuSetup.defaults(db)
	s.team = [id]
	var stock := s.stock_picks(id)
	assert_eq(stock.size(), int(db.chassis[id]["hardpoints"]), "one pick per hardpoint")
	s.set_pick(id, 0, cid)
	s.set_pick(id, 1, "")
	assert_true(s.is_refit(id), "an edit is a refit")
	var want: Array = [cid]
	for k in range(2, stock.size()):
		if not str(stock[k]).is_empty():
			want.append(stock[k])
	assert_eq(s.fitted(id), want, "the empty hardpoint drops out of the loadout")
	var u: Unit = s.make_team()[0]
	var fixed: Array = db.chassis[id].get("fixed", [])
	assert_eq(u.die.faces.size(), fixed.size() + stock.size(), "the die is still every fixed component and every hardpoint")
	assert_eq(u.die.faces[fixed.size()].component, cid, "the refit takes the first hardpoint's entry")
	var empties := 0
	for f in u.die.faces:
		if f.component.is_empty():
			empties += 1
	assert_eq(empties, stock.size() - want.size(), "and the emptied hardpoint is an empty entry")
	s.set_pick(id, 0, str(stock[0]))
	s.set_pick(id, 1, str(stock[1]))
	assert_false(s.is_refit(id), "edited back to stock, the edit is forgotten")


## A fight by hand is one unit, as the game deals one (one pack is one fight): the packs' foes as
## one pack's members, or with a boss picked, its escort; with no packs, the boss's own curated
## escort at the fight's tier, or the boss alone; what the slots cannot hold is left out.
func test_a_fight_by_hand_is_one_unit() -> void:
	var db := _db()
	var s := MenuSetup.defaults(db)
	var foes := s.pack_foes()
	s.packs = [[str(foes[0]), 1], [str(foes[foes.size() - 1]), 1]]
	s.boss = ""
	var sk := s.make_skirmish()
	assert_eq(sk.mechs.size(), s.team.size(), "the team")
	assert_eq(sk.packs.size(), 1, "one pack")
	assert_eq(sk.packs[0].member_list(), [[str(foes[0]), 1], [str(foes[foes.size() - 1]), 1]], "of the packs' foes")
	s.boss = str(s.bosses()[0])
	sk = s.make_skirmish()
	assert_eq(sk.packs.size(), 1, "with a boss, still one unit")
	assert_true(sk.packs[0].is_boss, "the boss's")
	assert_eq(sk.dealt.filter(func(f) -> bool: return f.escorts).size(), 2, "the packs' foes its escort")
	s.packs = [[str(foes[0]), MenuSetup.MAX_STRENGTH]]
	s.boss = ""
	sk = s.make_skirmish()
	sk.begin()
	assert_true(sk.dealt.is_empty(), "what the slots cannot hold was left out before the fight")
	assert_true(sk.field_foes().size() <= 8, "the fight is one the game could deal")
	s.packs = []
	s.boss = str(s.bosses()[0])
	sk = s.make_skirmish()
	var own := db.escort_composition(db.faction_of_foe(s.boss), s.fight_tier, s.boss)
	var want := 0
	if str(own.get("boss", "")) == s.boss:
		for m in own["members"]:
			want += int(m[1])
	assert_eq(sk.dealt.filter(func(f) -> bool: return f.escorts).size(), want, "no packs: its own curated escort at the tier, or none")
	s.boss = ""
	assert_true(s.make_skirmish() == null, "nothing to fight")
	s.boss = str(s.bosses()[0])
	s.team = []
	assert_true(s.make_skirmish() == null, "nobody to fight it")

## A battle as a run deals it (Ryan, 7 November: "The Battle from the harness should be a battle,
## as it will be in the final game"): the domain picked at the tier and the ramp, its boss, the
## guest's compositions taking turns, on the seed's map; the fight's packs touch it nowhere.
func test_a_battle_is_dealt_as_a_run_deals_it() -> void:
	var db := _db()
	var facs: Array = db.factions.keys()
	var s := MenuSetup.defaults(db)
	var fac := str(facs[1])
	var bosses := db.bosses_of(fac)
	s.battle_faction = fac
	s.battle_boss = str(bosses[bosses.size() - 1])
	s.guest = str(facs[2]) if facs.size() > 2 else ""
	s.battle_tier = 2
	s.ramp = 4
	s.map_kind = str(BattleMap.KINDS.keys()[1])
	s.seed_value = 11
	s.packs = [[str(s.pack_foes()[0]), 2]]   # the fight's: no part of a battle
	var b := s.make_battle()
	assert_eq(b.faction, fac, "the domain picked")
	assert_eq(str(b.boss.lineup[0]), s.battle_boss, "its boss picked")
	assert_eq([b.tier, b.ramp], [1, 4], "at the tier and the ramp")
	assert_eq(b.map.kind, s.map_kind, "on the chosen ground")
	assert_eq(b.seed_value, 11, "from the seed")
	assert_eq(b.guest, s.guest, "with the guest")
	var dealt := {}
	for who in [fac, s.guest]:
		for size in ["formation", "patrol"]:
			for c in db.compositions(str(who), 2, size) + db.compositions(str(who), 2, size, -1, ContentDB.GRADED):
				dealt[str(c["id"])] = true
	for sq in b.field.packs():
		if not sq.is_boss:
			assert_true(dealt.has(sq.composition), "%s: one of the tier's compositions, as a run deals them" % sq.composition)
	var waves := tide_lists(b.field)
	assert_false(waves.is_empty(), "the tide has its lists")
	for w in waves:
		assert_true(dealt.has(str(w["id"])), "and so is every pack the tide holds (%s)" % str(w["id"]))
	s.guest = fac
	assert_eq(s.make_battle().guest, "", "the domain itself is no guest")
	s.battle_boss = "no_such_boss"
	assert_eq(str(s.make_battle().boss.lineup[0]), str(bosses[0]), "a boss not the domain's: its first")
	s.team = []
	assert_true(s.make_battle() == null, "nobody to fight it")


func test_the_setup_is_kept_and_checked_against_the_content() -> void:
	var db := _db()
	var pair := _refit_pair(db)
	var id: String = pair[0]
	var s := MenuSetup.defaults(db)
	var other := str(db.chassis.keys()[db.chassis.size() - 1] if db.chassis.keys()[0] == id else db.chassis.keys()[0])
	s.team = [other, id]
	s.set_pick(id, 0, pair[1])
	s.packs = [[str(s.pack_foes()[0]), 5]]
	s.seed_value = 42
	SaveGame.clear(TMP)
	s.save(TMP)
	var back := MenuSetup.load_or_default(db, TMP)
	SaveGame.clear(TMP)
	assert_eq(back.to_dict(), s.to_dict(), "what was launched comes back")
	var d := s.to_dict()
	d["team"] = ["no_such_chassis", id, id]
	d["loadouts"] = {id: [pair[1], "no_such_component"], "no_such_chassis": []}
	d["packs"] = [["no_such_foe", 3], [str(s.pack_foes()[0]), 99], [str(s.bosses()[0]), 1]]
	d["boss"] = "no_such_boss"
	d["guest"] = "no_such_faction"
	d["map_kind"] = "no_such_kind"
	d["seed"] = -4
	d["battle_faction"] = "no_such_faction"
	d["battle_boss"] = "no_such_boss"
	d["battle_tier"] = 9
	d["ramp"] = -3
	d["fight_tier"] = 7
	var checked := MenuSetup.from_dict(d, db)
	assert_eq(checked.team, [id], "unknown and repeated machines drop out")
	var p := checked.picks(id)
	assert_eq(p.size(), int(db.chassis[id]["hardpoints"]), "a loadout is padded to its hardpoints")
	assert_eq([p[0], p[1]], [pair[1], ""], "an unknown component is an empty hardpoint")
	assert_eq(checked.packs, [[str(s.pack_foes()[0]), MenuSetup.MAX_STRENGTH]], "unknown foes and bosses drop out of the packs, strength is clamped")
	assert_eq([checked.boss, checked.guest, checked.map_kind, checked.seed_value], ["", "", "", 1], "and the rest falls back, the map to the shape its seed draws")
	assert_eq([checked.battle_faction, checked.battle_boss, checked.battle_tier, checked.ramp], ["", "", 3, 0], "the battle's too, its numbers clamped")
	assert_eq(checked.fight_tier, 3, "and a fight's tier clamped")
	assert_eq(MenuSetup.load_or_default(db, TMP).to_dict(), MenuSetup.defaults(db).to_dict(), "nothing kept: the defaults")


## Every HudButton under `n` reading `text`, in the tree's order.
func _buttons(n: Node, text: String) -> Array:
	var out: Array = []
	if n == null:
		return out
	for b in n.find_children("*", "", true, false):
		if b is HudButton and str((b as HudButton).text) == text:
			out.append(b)
	return out


## Press the first HudButton under `n` reading `text`, as a tap's lift does.
func _press(n: Node, text: String) -> void:
	var found := _buttons(n, text)
	assert_false(found.is_empty(), "a button reads %s" % text)
	if not found.is_empty():
		(found[0] as HudButton).pressed.emit()


## The words of every label under `n`.
func _words(n: Node) -> Array:
	var out: Array = []
	for l in n.find_children("*", "Label", true, false):
		out.append(str((l as Label).text))
	return out


## The first row under `n` (a box of a line) holding a label that starts with `prefix`.
func _row(n: Node, prefix: String) -> Control:
	if n == null:
		return null
	for box in n.find_children("*", "HBoxContainer", true, false):
		for c in box.get_children():
			if c is Label and str((c as Label).text).begins_with(prefix):
				return box
	return null


## The squad page's card for chassis `id`, by its name.
func _card(m: MainMenu, id: String) -> HudPanel:
	var want := str(m.db.chassis[id]["name"]).to_upper()
	for c in m._body.get_children():
		if c is HudPanel and _words(c).has(want):
			return c
	return null


## A Frame the squad page offers, with two hardpoints and a module slot, and a dealt component its
## stock does not carry.
func _kit_pair(db: ContentDB) -> Array:
	for id in db.chassis.keys():
		if not db.chassis_runnable(str(id)) or int(db.chassis[id].get("hardpoints", 0)) < 2 or int(db.chassis[id].get("module_slots", 0)) < 1:
			continue
		var stock: Array = db.chassis[id].get("loadout", [])
		for cid in db.components.keys():
			if db.component_dealt(str(cid)) and not db.is_fixed(str(cid)) and not stock.has(cid):
				return [str(id), str(cid)]
	return []


## The title (Ryan, 19 December: "Campaign, Gauntlet (renamed quick campaign), Quick Battle, and
## Instant Skirmish as the game modes, with Codex and Settings as other menu options"): each mode
## and the codex opens its page under its name, BACK goes back up, and SETTINGS opens the pause
## menu's settings, which BACK shuts.
func test_the_title_offers_the_modes_the_codex_and_the_settings() -> void:
	var m: MainMenu = MENU.new()
	m.build(MenuSetup.defaults(_db()))
	assert_eq(m.page, "title", "the title first")
	assert_false(m._head.visible, "with no head and no BACK")
	var pages := {"CAMPAIGN": "campaign", "GAUNTLET": "gauntlet", "QUICK BATTLE": "battle", "INSTANT SKIRMISH": "skirmish", "CODEX": "codex"}
	for text in pages:
		m.show_page("title")
		_press(m._title_box, text)
		assert_eq([m.page, m._title.text], [pages[text], text], "%s opens its page under its name" % text)
		assert_true(m._head.visible, "with BACK")
		m._go_back()
		assert_eq(m.page, "title", "and BACK goes back to the title")
	for tab in MainMenu.CODEX_TABS:
		m.codex_tab = str(tab)
		m.show_page("codex")
		assert_true(_buttons(m._body, "CODEX").size() > 0 or tab == "keywords", "the codex's %s list its entries, each opening its codex" % tab)
	assert_true(m._body.get_child_count() > 10, "and the keywords theirs")
	m.show_page("title")
	_press(m._title_box, "SETTINGS")
	assert_true(m._settings != null and m._settings.is_open(), "SETTINGS opens the settings")
	assert_eq(m._settings._page, "settings", "on their own page")
	m._settings._back_from("settings", "paused")
	assert_false(m._settings.is_open(), "and BACK shuts them, the pause menu's own page never shown")
	m.free()


## The quick battle's page and the squad's: SQUAD deploys a Frame in the order picked and opens its
## kit, whose hardpoints, module slots and upgrades are the setup's; the page says what launches,
## and greys START while nobody deploys; the instant skirmish's packs are added and removed by hand.
func test_the_menu_drives_the_setup() -> void:
	var db := _db()
	var pair := _kit_pair(db)
	assert_false(pair.is_empty(), "the content has a Frame to kit")
	var id: String = pair[0]
	var m: MainMenu = MENU.new()
	var s := MenuSetup.defaults(db)
	s.team = []
	m.build(s)
	m.show_page("battle")
	assert_true(m._start.disabled, "nobody deploys: the battle cannot launch")
	_press(m._body, "SQUAD")
	assert_eq(m.page, "squad", "SQUAD opens the squad")
	_press(_card(m, id), "DEPLOY")
	assert_eq(s.team, [id], "DEPLOY sends the Frame")
	assert_eq(_buttons(_card(m, id), "SQUAD I").size(), 1, "and its card names its place in the squad")
	_press(_card(m, id), "KIT")
	assert_eq([m.page, m._title.text], ["kit", str(db.chassis[id]["name"]).to_upper()], "KIT opens its kit under its name")
	var slots := _buttons(m._body, "SWAP").size() + _buttons(m._body, "FIT").size()
	assert_eq(slots, int(db.chassis[id]["hardpoints"]) + int(db.chassis[id]["module_slots"]), "a button a hardpoint and a module slot")
	_press(_row(m._body, "MODULE I  ·"), "FIT")
	var dealt: Array = db.modules.keys().filter(func(mid) -> bool: return db.module_dealt(str(mid)))
	assert_eq(_buttons(m._chooser, "FIT").size(), dealt.size(), "a module slot's chooser lists every module content deals")
	var mid := str(dealt[0])
	_press(_row(m._chooser, db.module_name(mid).to_upper() + "  ·  T"), "FIT")
	assert_true(m._chooser == null, "a pick shuts the chooser")
	assert_eq(s.fitted_modules(id), [mid], "and is the setup's")
	assert_true(m._kit_words(id).contains("modules: "), "the kit names it")
	_press(_row(m._body, "MODULE I  ·"), "SWAP")
	_press(m._chooser, "STRIP")
	assert_true(s.fitted_modules(id).is_empty(), "LEAVE EMPTY empties the slot again")
	m._choose_component(id, 0)
	var held := str(s.picks(id)[0])
	var listed: Array = db.components.keys().filter(func(cid) -> bool: return db.component_dealt(str(cid)) or str(cid) == held)
	assert_eq(_buttons(m._chooser, "FIT").size(), listed.size(), "a hardpoint's chooser lists every component content deals")
	assert_eq(_buttons(m._chooser, "STRIP").size(), 0 if held.is_empty() else 1, "and LEAVE EMPTY while it holds one")
	m.fit_component(id, 0, pair[1])
	assert_eq(s.picks(id)[0], pair[1], "a pick is the setup's")
	assert_true(m._chooser == null, "and shuts the chooser")
	assert_true(m._kit_words(id).begins_with("REFIT"), "the kit says it is refitted")
	_press(m._body, "STOCK")
	assert_false(s.is_refit(id), "STOCK puts the stock loadout back")
	assert_true(m._kit_words(id).begins_with("STOCK"), "and the kit says so")
	_press(m._body, "EMPTY ALL")
	assert_true(s.fitted(id).is_empty(), "EMPTY ALL bares every hardpoint")
	m._go_back()
	assert_eq(m.page, "squad", "BACK from a kit is the squad")
	assert_true(m._summary.text.contains("SQUAD  %s (REFIT)" % str(db.chassis[id]["name"]).to_upper()), "which names a refitted Frame as one")
	m._go_back()
	assert_eq(m.page, "battle", "and BACK from the squad the page that opened it")
	assert_false(m._start.disabled, "a Frame deploys: the battle can launch")
	var other := str(db.factions.keys()[db.factions.size() - 1])
	_press(_row(m._body, "DOMAIN"), "CHANGE")
	assert_eq(_buttons(m._chooser, "PICK").size(), db.factions.size(), "the domain's chooser lists every domain")
	_press(_row(m._chooser, str(db.factions[other].get("name", other)).to_upper()), "PICK")
	assert_eq(s.battle_domain(), other, "a domain picked is the battle's")
	assert_eq(s.battle_boss_id(), str(db.bosses_of(other)[0]), "its first boss with it")
	_press(_row(m._body, "BOSS"), "CHANGE")
	assert_eq(_buttons(m._chooser, "PICK").size(), db.bosses_of(other).size(), "its bosses listed")
	m._close_chooser()
	assert_true(m._summary.text.contains("BATTLE  " + str(db.factions[other].get("name", other))), "the summary names the domain")
	m.set_seed(MenuSetup.MAX_SEED + 5)
	assert_eq(s.seed_value, MenuSetup.MAX_SEED, "a seed is held to its range")
	m._seed_edit.text_changed.emit("42")
	assert_eq(s.seed_value, 42, "and one typed is the setup's")
	assert_true(m._summary.text.contains("SEED 42"), "the summary names it")
	m.show_page("skirmish")
	var before := s.packs.size()
	_press(m._body, "+ ADD PACK")
	assert_eq(s.packs.size(), before + 1, "a pack added")
	assert_eq(_buttons(m._body, "✕").size(), before + 1, "with its row")
	_press(m._body, "✕")
	assert_eq(s.packs.size(), before, "and taken away")
	s.packs.clear()
	s.composition = ""
	m.show_page("skirmish")
	assert_false(m._start.disabled, "the boss alone is still a fight")
	m.show_page("battle")
	assert_false(m._start.disabled, "and a battle needs no packs: a run deals it")
	m.free()


## The menu's pages scroll from anywhere on them, as the run screens' lists (2 November): a button
## presses on a tap's lift, never on the touch, so a drag that starts on one scrolls the page and
## presses nothing. Live: the menu in the tree over the saved setup or the defaults, a finger's
## events pushed through its viewport as the phone's arrive.
func live_test_a_drag_over_a_button_scrolls_the_page_and_a_tap_presses_it() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	vp.add_child(m)
	m.show_page("squad")
	_lay_out(vp)
	var kits := _buttons(m._body, "KIT")
	assert_true(kits.size() > 4, "the squad page holds a card a Frame")
	var kit: HudButton = kits[3]
	assert_true(kit.is_visible_in_tree(), "a KIT on the glass")
	var presses := [0]
	kit.pressed.connect(func() -> void: presses[0] += 1)
	var before := m._scroll.scroll_vertical
	_drag(vp, kit.get_global_rect().get_center(), Vector2(0, -200))
	assert_true(m._scroll.scroll_vertical >= before + 150, "a drag that starts on a button scrolls the page (%d to %d)" % [before, m._scroll.scroll_vertical])
	assert_eq(presses[0], 0, "and presses nothing")
	_lay_out(vp)
	var at := kit.get_global_rect().get_center()
	_finger(vp, at, true)
	assert_eq(presses[0], 0, "a touch alone presses nothing yet")
	_finger(vp, at, false)
	assert_eq(presses[0], 1, "a tap presses it on the lift")
	assert_eq(m.page, "kit", "and its kit opens")
	vp.free()


func test_modules_reach_the_machine_and_survive_a_save() -> void:
	var db := _db()
	var id := ""
	for cid in db.chassis.keys():
		if int(db.chassis[cid].get("module_slots", 0)) >= 2:
			id = str(cid)
			break
	assert_false(id.is_empty(), "the content has a machine with two module slots")
	assert_false(db.modules.is_empty(), "and modules to fit")
	var mid: String = db.modules.keys()[0]
	var s := MenuSetup.defaults(db)
	s.team = [id]
	assert_eq(s.module_picks(id).size(), int(db.chassis[id]["module_slots"]), "one pick per slot")
	assert_true(s.fitted_modules(id).is_empty(), "none fitted by default")
	s.set_module(id, 1, mid)
	s.set_module(id, 0, "no_such_module")
	assert_eq(s.fitted_modules(id), [mid], "a known module fits, an unknown one leaves the slot empty")
	var u: Unit = s.make_team()[0]
	assert_eq(Array(u.modules), [mid], "the machine wears it")
	var back := MenuSetup.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), db)
	assert_eq(back.fitted_modules(id), [mid], "and it survives a save")
	s.set_module(id, 1, "")
	assert_false(s.modules.has(id), "a machine with every slot empty forgets the edit")


## The commander's powers (the bible's section 8): a mode's page picks one a slot, a pick another
## slot holds swaps the two, the pick is kept and checked as the rest of the setup is, and a lone
## fight, a battle's fights and a Gauntlet's all bring it.
func test_the_commanders_powers_are_picked_on_the_menu_and_reach_every_fight() -> void:
	var db := _db()
	var all := Commander.ids(db)
	assert_true(all.size() > Commander.slots(db), "more powers than slots, so a pick is a choice")
	var s := MenuSetup.defaults(db)
	assert_eq(s.powers, Commander.defaults(db), "content's first until picked")
	var m: MainMenu = MENU.new()
	m.build(s)
	m.show_page("battle")
	assert_eq(_words(m._body).filter(func(w: String) -> bool: return w.begins_with("POWER ")).size(), Commander.slots(db), "a row a slot")
	_press(_row(m._body, "POWER I  ·"), "CHANGE")
	assert_eq(_buttons(m._chooser, "PICK").size(), all.size(), "each choosing among every power the engine runs")
	var last := str(all[all.size() - 1])
	_press(_row(m._chooser, Commander.name_of(last, db).to_upper() + "  ·"), "PICK")
	assert_eq(s.powers[0], last, "a pick is the setup's")
	assert_true(m._summary.text.contains("POWERS  " + Commander.name_of(last, db)), "and the summary names it")
	var second := str(s.powers[1])
	m.pick_power(1, last)
	assert_eq(s.powers, [second, last], "a power another slot holds trades places with the one it leaves")
	assert_true(_row(m._body, "POWER I  ·  " + Commander.name_of(second, db).to_upper()) != null, "and the first row shows the trade")
	m.show_page("gauntlet")
	assert_true(_row(m._body, "POWER II  ·  " + Commander.name_of(last, db).to_upper()) != null, "the Gauntlet's page picks the same")
	m.free()
	var back := MenuSetup.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), db)
	assert_eq(back.powers, s.powers, "the picks survive a save")
	var d := s.to_dict()
	d["powers"] = ["no_such_power", last, last]
	assert_eq(MenuSetup.from_dict(d, db).powers, Commander.legal([last], db), "an unknown or repeated power drops out and the defaults fill the slot")
	var sk := s.make_skirmish()
	assert_eq(sk.powers.map(func(p) -> String: return str(p["id"])), s.powers, "a lone fight brings them")
	var b := s.make_battle()
	assert_eq(b.powers, s.powers, "and a battle")
	var group: Array = [b.field.packs()[0]]
	group.append_array(b.mechs())
	var fight := b._build_skirmish(group)
	assert_eq(fight.powers.map(func(p) -> String: return str(p["id"])), s.powers, "to each of its fights")
	assert_eq(SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))).powers, s.powers, "and keeps them through a save")


## A composition by its domain, tier and threat rating (Ryan, 6 November: the harness, the menu
## since 19 December, "should load a formation from a selected tier and threat level (the machine
## count, 1-4 that includes elites)"): the list follows the knobs; picked, the instant skirmish
## fights it alone, its members as content writes them (the ramp scales no pack, 7 November); a
## battle never takes it; the pick is kept and checked as the rest of the setup is; the page drives it.
func test_a_composition_is_picked_by_tier_and_rating() -> void:
	var db := _db()
	var s := MenuSetup.defaults(db)
	var fac := str(db.factions.keys()[0])
	s.comp_faction = fac
	s.fight_tier = 1
	s.rating = 0
	var all := s.compositions_listed()
	assert_true(not all.is_empty(), "the domain's tier-one compositions are listed")
	for r in [1, 3, 4]:
		s.rating = r
		for c in s.compositions_listed():
			assert_eq(ContentDB.squad_of(c), r, "rated %d: %s" % [r, str(c["id"])])
	s.rating = 3
	var forms := s.compositions_listed()
	assert_true(not forms.is_empty(), "a formation is listed at its rating")
	var c: Dictionary = forms[0]
	s.composition = str(c["id"])
	var sk := s.make_skirmish()
	assert_true(sk != null, "the skirmish fights it")
	var want := 0
	var ids: Array = []
	for m in c["members"]:
		want += int(m[1])
		ids.append(str(m[0]))
	var got := 0
	for f in sk.dealt:
		got += 1 if ids.has((f as Foe).content_id) else 0
	assert_eq(got, want, "its members as content writes them (any parts beside them)")
	assert_eq(sk.packs.size(), 1, "and it alone")
	s.battle_tier = 2
	var b := s.make_battle()
	assert_eq(b.tier, 1, "a battle takes its own tier, never the fight's")
	var only_it := true
	for w in tide_lists(b.field):
		only_it = only_it and str(w["id"]) == str(c["id"])
	assert_false(only_it, "nor the composition picked: a run's waves")
	s.save(TMP)
	var back := MenuSetup.load_or_default(db, TMP)
	assert_eq(back.composition, s.composition, "the pick is kept")
	assert_eq([back.fight_tier, back.rating, back.comp_faction], [1, 3, fac], "with its knobs")
	back.rating = 1
	assert_true(back.picked_composition().is_empty(), "a pick no longer listed is no pick")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	var menu: MainMenu = MENU.new()
	var ms := MenuSetup.defaults(db)
	ms.comp_faction = fac
	ms.rating = 3
	menu.build(ms)
	menu.show_page("skirmish")
	_press(_row(menu._body, "PICKED"), "CHANGE")
	var row := _row(menu._chooser, str(c["id"]) + "  ·")
	assert_true(row != null, "the page lists it")
	_press(row, "PICK")
	assert_eq(ms.composition, str(c["id"]), "a pick on the page is the setup's")
	assert_true(menu._summary.text.contains("FIGHT  " + str(c["id"])), "and the summary names it")
	assert_false(menu._start.disabled, "the skirmish launches")
	menu.show_page("battle")
	assert_false(menu._start.disabled, "and so does the battle")
	menu.free()


## The trials' page holds what is tried in person and nothing else (Ryan, 24 November: "clean up
## the trials tab. Remove anything no longer relevant ... just what is actually needed to try in
## person versus just chatting it out"): the sends, the strike, the pack bonus, the field's depth
## and when Phased lands, each the game's own until a debug build's setting or the environment
## asks, read only where the game starts a battle; one set lays the page back at the game's own;
## and the dials that left have no row, the tide's among them (the graded tide is the game's,
## Ryan, 25 November: "Go ahead with the switch-over").
func test_the_trials_page_holds_what_is_tried_in_person() -> void:
	for env in ["RIFTGATE_SENDS", "RIFTGATE_STRIKE", "RIFTGATE_PACK_BONUS", "RIFTGATE_FIELD_DEPTH", "RIFTGATE_OPENING", "RIFTGATE_BEATS", "RIFTGATE_LEADERS"]:
		if not OS.get_environment(env).is_empty():
			return
	# Each dial asked off the game's own, on an option of its row.
	var asked := {"mouth_sends": "3", "wall_strike": "10", "pack_bonus": "100", "field_depth": "16"}
	var was := {}
	for key in Settings.TRIAL_KEYS:
		was[key] = Settings.display.get(key, Settings.DISPLAY_DEFAULTS[key])
	for key in asked:
		assert_ne(str(asked[key]), str(Settings.DISPLAY_DEFAULTS[key]), "%s is asked off the game's own" % key)
		Settings.display[key] = asked[key]
	var read := func() -> Array: return [Battlefield.sends_trial, Battlefield.strike_trial, Battle.pack_bonus_trial, Ramp.depth_trial]
	var answers := func() -> Array: return [Battlefield.sends_a_peak(), Battlefield.strike_per_pip(), Battle.pack_bonus(), Ramp.depth_at(0)]
	var own := [0, 0, -1, 0]   # every dial at the value that reads as the game's own
	Settings.field_trial()
	assert_eq(read.call(), own, "run alone, the saved settings move nothing")
	var games: Array = answers.call()
	assert_eq(games.slice(0, 3), [Battlefield.SENDS_A_PEAK, Battlefield.STRIKE_PER_PIP, Battle.PACK_BONUS], "and the field answers with the game's own sends, strike and pack bonus")
	Settings.field_trial(true)
	assert_eq(read.call(), [3, 10, 100, 16] if OS.is_debug_build() else own, "where the game starts a battle, a debug build's settings are the trial")
	assert_eq(answers.call(), [3, 10, 100, 16] if OS.is_debug_build() else games, "and the field answers with the sends, the strike and the pack bonus, the ramp with the depth")
	for key in asked:
		Settings.display[key] = "a lot"
	Settings.field_trial(true)
	assert_eq(read.call(), own, "a value that is no option asks for nothing")
	# The game's own number on a dial is the game's, by whichever road: the strike reads as no
	# trial, and the sends and the pack bonus answer as the game's do.
	for key in Settings.TRIAL_KEYS:
		Settings.display[key] = Settings.DISPLAY_DEFAULTS[key]
	Settings.field_trial(true)
	assert_eq(Battlefield.strike_trial, 0, "the game's own strike is no trial")
	assert_eq(answers.call(), games, "and the page as it ships is the game's own field")
	# A pack bonus of none is a trial of its own, never the game's: the dial's NONE.
	Settings.display["pack_bonus"] = "0"
	Settings.field_trial(true)
	assert_eq([Battle.pack_bonus_trial, Battle.pack_bonus()], [0, 0] if OS.is_debug_build() else [-1, Battle.PACK_BONUS], "NONE asks for no bonus where the game's own is one")
	Settings.display["pack_bonus"] = Settings.DISPLAY_DEFAULTS["pack_bonus"]
	Settings.field_trial(true)
	# The dials that left the page: a build's saved setting for one moves nothing, and none is a
	# setting. Three stay the runners' what-ifs by the environment alone, and the tide's left with
	# its question: the graded tide is the game's only one.
	var gone := {"tide_form": "built", "field_opening": "2", "fodder_worth": "50", "rupture_beats": "3", "tide_density": "200", "pack_pace": "2", "rift_sends": "3", "flank_tears": "4", "leader_step": "20", "formation_form": "fodder", "overheat_burn": "2"}
	for key in gone:
		assert_false(Settings.DISPLAY_DEFAULTS.has(key), "%s is no setting" % key)
		Settings.display[key] = gone[key]
	Settings.field_trial(true)
	assert_eq([Battle.opening_trial, Ramp.beats_trial, ContentDB.leader_step_trial, Skirmish.overheat_scale], [0, 0, 0, 1], "a dial an older build saved moves nothing")
	assert_eq(answers.call(), games, "and the field is the game's own still")
	for key in gone:
		Settings.display.erase(key)
	assert_false(Settings.DISPLAY_DEFAULTS.has("reboot") or Settings.DISPLAY_DEFAULTS.has("shield_regen") or Settings.DISPLAY_DEFAULTS.has("shield_break"), "the reboot is the rule and no dial (folded in 15 November), the regen's dial went with the regen, and the block's with the rule that a blow past the shield reaches the hull")
	# The page's keys and its set.
	assert_eq(Settings.TRIAL_KEYS, ["mouth_sends", "wall_strike", "pack_bonus", "field_depth", "phased_form"], "five dials")
	for key in Settings.TRIAL_KEYS:
		assert_true(Settings.DISPLAY_DEFAULTS.has(key), "%s is a setting" % key)
	assert_eq([str(Settings.DISPLAY_DEFAULTS["mouth_sends"]), str(Settings.DISPLAY_DEFAULTS["wall_strike"]), str(Settings.DISPLAY_DEFAULTS["pack_bonus"]), str(Settings.DISPLAY_DEFAULTS["field_depth"])], [str(Battlefield.SENDS_A_PEAK), str(Battlefield.STRIKE_PER_PIP), str(Battle.PACK_BONUS), str(games[3])], "each ships on the game's own")
	var options := {"mouth_sends": Settings.SENDS, "wall_strike": Settings.STRIKES, "pack_bonus": Settings.PACK_BONUSES, "field_depth": Settings.FIELD_DEPTHS, "phased_form": Settings.PHASED_FORMS}
	for key in Settings.TRIAL_KEYS:
		assert_true(options.has(key) and (options[key] as Array).has(str(Settings.DISPLAY_DEFAULTS[key])), "the game's own %s is an option of its dial, so GAME'S OWN lays it on a button" % key)
	if OS.is_debug_build():
		var menu := PauseMenu.new()
		menu._show_page("settings")
		assert_true(_menu_labels(menu).has("TRIALS"), "a debug build's settings page opens the trials' page")
		for d in Settings.FIELD_DEPTHS:
			assert_false(_menu_labels(menu).has(str(d)), "and carries none of their rows itself (%s)" % d)
		Settings.display["mouth_sends"] = asked["mouth_sends"]   # one dial off the game's own
		menu._show_page("trials")
		var labels := _menu_labels(menu)
		for want in ["GAME'S OWN", "+½", "+1", "NONE", "BACK"] + Settings.FIELD_DEPTHS + Settings.SENDS + Settings.STRIKES:
			assert_true(labels.has(str(want)), "the trials' page offers %s" % str(want))
		for left in ["GRADED", "BUILT", "AS BUILT"]:
			assert_false(labels.has(left), "and no %s: the tide's row and its sets left the page" % left)
		var captions: Array = []
		for l in menu._rows.find_children("*", "Label", true, false):
			captions.append(str((l as Label).text))
		assert_eq(captions.filter(func(c: String) -> bool: return c == c.to_upper() and c.length() <= 12), ["TRIALS", "SET", "SENDS", "STRIKE", "PACK BONUS", "FIELD DEPTH", "PHASED"], "its title and its rows, and no other")
		assert_eq(_set_buttons(menu, "GAME'S OWN"), [false], "one set, unfilled while a dial stands off the game's own")
		Settings.display["mouth_sends"] = Settings.DISPLAY_DEFAULTS["mouth_sends"]
		menu._show_page("trials")
		assert_eq(_set_buttons(menu, "GAME'S OWN"), [true], "and filled while every dial stands as it lays it")
		assert_eq(menu._trials_as_built().keys().size(), Settings.TRIAL_KEYS.size(), "GAME'S OWN names every trial dial")
		for key in Settings.TRIAL_KEYS:
			assert_eq(str(menu._trials_as_built()[key]), str(Settings.DISPLAY_DEFAULTS[key]), "at the game's own (%s)" % key)
		menu.free()
	for key in was:
		Settings.display[key] = was[key]
	Settings.field_trial()


## Whether each button reading `text` on the menu's page is filled, in the page's order.
func _set_buttons(menu: PauseMenu, text: String) -> Array:
	var out: Array = []
	for btn in menu._rows.find_children("*", "", true, false):
		if btn is HudButton and str((btn as HudButton).text) == text:
			out.append((btn as HudButton).filled)
	return out


## A lone fight from the menu reads the fight's trials as a battle does (when Phased lands is a
## fight's): a dial set inside one fight is the next one's, with no relaunch. The launch here has
## nobody to fight, so it stops before it saves or shows.
func test_a_lone_fight_from_the_menu_reads_the_trials() -> void:
	if not OS.get_environment("RIFTGATE_PHASED").is_empty():
		return
	var phased_was = Settings.display.get("phased_form", "round_end")
	var m: MainMenu = MENU.new()
	var ms := MenuSetup.defaults(_db())
	ms.team = []
	m.setup = ms
	Settings.display["phased_form"] = "at_once"
	Skirmish.phase_at_once = false
	m._on_fight()
	assert_eq(Skirmish.phase_at_once, OS.is_debug_build(), "a debug build's PHASED is the next lone fight's")
	Settings.display["phased_form"] = "round_end"
	m._on_fight()
	assert_false(Skirmish.phase_at_once, "and the game's own again with the dial")
	Settings.display["phased_form"] = phased_was
	Settings.field_trial()
	m.free()


## The text of every button a menu page shows.
func _menu_labels(menu: PauseMenu) -> Array:
	var labels: Array = []
	for b in menu._rows.find_children("*", "", true, false):
		if b is HudButton:
			labels.append(str((b as HudButton).text))
	return labels


## The settings pages' words read on a phone (Ryan, 22 December: "The ink text in the settings menu
## is impossible to read"), and the music plate's under PAUSED (his "do the now playing line too"):
## none wears the muted grey or stands small, no caption outgrows its column, so every row's
## controls start level, and each page still ends on the shortest glass. Live: out of the tree a
## label measures wider than it draws.
func live_test_the_settings_pages_words_read_on_a_phone() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var menu := PauseMenu.new()
	vp.add_child(menu)
	menu.visible = true
	assert_ne(menu._music_label.get_theme_color("font_color"), Palette.MUTED, "NOW PLAYING is out of the muted grey")
	assert_true(menu._music_label.get_theme_font_size("font_size") >= 15, "and no small print")
	for page in ["settings", "frame_rate", "trials", "colours"]:
		menu._show_page(page)
		_lay_out(vp)
		menu._fit()
		assert_true(menu._panel.get_rect().end.y <= 1280.0, "%s ends on the glass, at %.0f of 1280" % [page, menu._panel.get_rect().end.y])
		for l: Label in menu._rows.find_children("*", "Label", true, false):
			if not l.has_theme_font_size_override("font_size"):
				continue   # the engine's own, in the colour picker
			assert_ne(l.get_theme_color("font_color"), Palette.MUTED, "%s: '%s' is out of the muted grey" % [page, l.text])
			assert_true(l.get_theme_font_size("font_size") >= 15, "%s: '%s' is no small print" % [page, l.text])
			if l.get_parent() is HBoxContainer and l.get_index() == 0 and not l.clip_text:   # a colour's name clips to the room its swatch leaves
				assert_eq(l.get_combined_minimum_size().x, PauseMenu.CAPTION_W, "%s: '%s' keeps to the captions' column" % [page, l.text])
	vp.free()


## The machines back in design (the refit pass's four since its model landed, 10 November; a
## chassis whose entry says so) are left out of the squad: no card to deploy, the page naming them,
## none deployed, the launch greyed when nobody else is picked, and the team as it was picked kept
## for when one is handed back (never saved over).
func test_a_machine_back_in_design_has_no_card_and_the_team_as_picked_is_kept() -> void:
	var db := ContentDB.new()   # its own copy: the test sends one back and hands it back
	db.load_dir(ContentDB.DIR)
	var ids: Array = []
	for id in db.chassis.keys():
		if db.chassis_runnable(str(id)):
			ids.append(str(id))
	var out: String = str(ids[0])
	var kept: String = str(ids[1])
	db.chassis[out]["status"] = "planned"
	var m: MainMenu = MENU.new()
	var s := MenuSetup.defaults(db)
	s.team = [out, kept]
	m.build(s)
	m.show_page("squad")
	assert_true(_card(m, out) == null, "the machine back in design has no card to deploy")
	assert_true(_card(m, kept) != null, "the others keep theirs")
	assert_true(_words(m._body).any(func(w: String) -> bool: return w.begins_with("Back in design") and w.contains(str(db.chassis[out]["name"]))), "the page names it as back in design")
	assert_eq(s.fielded(), [kept], "the team that deploys leaves it out")
	var mechs := s.make_team()
	assert_eq(mechs.size(), 1, "one machine is made")
	assert_eq(str(mechs[0].chassis_id), kept, "the one still fielded")
	assert_eq(s.team, [out, kept], "and the team as picked is kept")
	assert_false(m._summary.text.contains(str(db.chassis[out]["name"]).to_upper()), "the summary names only who deploys: %s" % m._summary.text)
	assert_eq(Array(s.to_dict()["team"]), [out, kept], "a save keeps the picks")
	s.team = [out]
	for p in ["battle", "skirmish"]:
		m.show_page(p)
		assert_true(m._start.disabled, "only a machine back in design picked: the %s cannot launch" % p)
	m.free()
	db.chassis[out].erase("status")
	var plain: MainMenu = MENU.new()
	var s2 := MenuSetup.defaults(db)
	s2.team = [out, kept]
	plain.build(s2)
	plain.show_page("squad")
	assert_true(_card(plain, out) != null and s2.fielded() == [out, kept], "handed back, it has its card and deploys")
	plain.free()
	var real := _db()
	var benched := 0
	var live: MainMenu = MENU.new()
	live.build(MenuSetup.defaults(real))
	live.show_page("squad")
	for id in real.chassis.keys():
		if not real.chassis_runnable(str(id)):
			benched += 1
			assert_true(_card(live, str(id)) == null, "%s is back in design in content: no card" % id)
	assert_true(benched > 0, "content has machines back in design")
	live.free()


## A mode opens over the menu, which waits hidden behind it, and the mode's way out comes back to the
## page it was opened from, drawn afresh.
func test_a_mode_opens_over_the_menu_and_comes_back_to_its_page() -> void:
	var m: MainMenu = MENU.new()
	m.build(MenuSetup.defaults(_db()))
	m.show_page("gauntlet")
	var screen := Control.new()
	m._launch("GAUNTLET", func() -> Node: return screen)   # out of the tree the build runs at once
	assert_true(m._current == screen and screen.get_parent() == m, "the mode is up, over the menu")
	assert_false(m._frame.visible, "the menu hidden behind it")
	m.show_page("battle")
	m._back()
	assert_true(screen.is_queued_for_deletion() and m._current == null, "its way out frees it")
	assert_true(m._frame.visible, "the menu again")
	assert_eq(m.page, "gauntlet", "on the page it was opened from")
	m.free()


## The loading cover (Ryan, 19 December: "We need loading screens"): drawn before the build runs, a
## build asked for while it stands joining it under its words, standing while the screen under it
## draws its first frames and lifting once one comes quick, at SETTLE_MAX past the first however
## slow they stay, and never inside MIN_SHOWN; out of the tree the build runs at once and nothing is
## shown.
func test_the_loading_cover_stands_from_before_the_build_until_the_screen_has_drawn() -> void:
	var debug_was := LoadingScreen.LOADING_DEBUG
	LoadingScreen.LOADING_DEBUG = false
	var built: Array = []
	var orphan := Node.new()
	assert_true(LoadingScreen.cover(orphan, "OUT OF THE TREE", func() -> void: built.append("orphan")) == null, "out of the tree, no cover")
	assert_eq(built, ["orphan"], "and the build runs at once")
	orphan.free()
	built.clear()
	var ls := LoadingScreen.new()
	ls.words = "A SCREEN"
	ls._builds.append(func() -> void: built.append("first"))
	LoadingScreen._up = ls   # as cover() leaves it once it has put one on the glass
	var lifted := [0]
	ls.lifted.connect(func() -> void: lifted[0] += 1)
	ls.step(LoadingScreen.FADE_IN * 0.5)
	assert_true(ls._plate.modulate.a > 0.0 and ls._plate.modulate.a < 1.0, "it fades up")
	ls.step(LoadingScreen.FADE_IN)
	assert_eq(ls._plate.modulate.a, 1.0, "and stands")
	for i in range(LoadingScreen.DRAWN_FRAMES - 1):
		ls.step(0.016)
	assert_true(built.is_empty(), "the build waits for the cover to be drawn")
	var other := Node.new()
	assert_true(LoadingScreen.cover(other, "ANOTHER", func() -> void: built.append("joined")) == ls, "a build asked for while it stands joins it")
	other.free()
	assert_eq(ls.words, "A SCREEN", "under its words")
	ls.step(0.016)
	assert_eq(built, ["first", "joined"], "drawn, it runs the builds in the order asked")
	ls.step(3.0)   # the frame the builds ran in, and the new screen's first draw
	ls.step(0.016)
	assert_true(LoadingScreen.is_up(), "it stands while the screen draws its first frames")
	ls.step(0.016)
	assert_false(LoadingScreen.is_up(), "a few frames on, one quick, it lifts")
	assert_eq(ls._plate.mouse_filter, Control.MOUSE_FILTER_IGNORE, "and the screen takes a touch as it does")
	assert_eq(lifted[0], 0, "fading")
	ls.step(LoadingScreen.FADE_OUT)
	assert_eq(lifted[0], 1, "then gone")
	var slow := LoadingScreen.new()
	slow._builds.append(func() -> void: pass)
	slow.step(LoadingScreen.FADE_IN)
	for i in range(LoadingScreen.DRAWN_FRAMES):
		slow.step(0.016)
	slow.step(5.0)
	var held := 0.0
	while slow._phase != LoadingScreen.OUT and held < 10.0:
		slow.step(0.2)
		held += 0.2
	assert_true(held >= LoadingScreen.SETTLE_MAX and held <= LoadingScreen.SETTLE_MAX + 0.45, "slow frames: it lifts SETTLE_MAX past the first (%.1f s)" % held)
	slow.free()
	var quick := LoadingScreen.new()
	quick._builds.append(func() -> void: pass)
	var shown := 0.0
	while quick._phase != LoadingScreen.OUT and shown < 5.0:
		quick.step(0.016)
		shown += 0.016
	assert_true(shown >= LoadingScreen.MIN_SHOWN and shown < LoadingScreen.MIN_SHOWN + 0.1, "a quick build never flashes it: up %.2f s, MIN_SHOWN at least" % shown)
	quick.free()
	LoadingScreen._up = null
	LoadingScreen.LOADING_DEBUG = debug_was


## Headless (the tests and the runners run so), a host in the tree is shown no cover either: the
## build runs at once, as out of the tree.
func live_test_headless_a_cover_runs_its_build_at_once() -> void:
	assert_eq(DisplayServer.get_name(), "headless", "the tests run headless")
	var host := Node.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	var built := [0]
	assert_true(LoadingScreen.cover(host, "HEADLESS", func() -> void: built[0] += 1) == null, "no cover")
	assert_eq([built[0], host.get_child_count()], [1, 0], "the build run at once, nothing put on the glass")
	host.free()


## The refit pass's what-ifs are off until the environment asks (git show 0031c913:docs/briefs/refit_pass.md; the
## model itself is content): RIFTGATE_REFIT names a spec and nothing else does. The dials that
## named its parts left the trials' page with their questions (Ryan, 23 November: "We can lock in
## the rank and file setting as 4, heat as built, top basic as built, and overheat at x1"; "barrier
## basic yes, for now at least"), so what a build saved for one asks for nothing.
func test_the_refit_what_if_is_off_until_the_environment_asks() -> void:
	if not OS.get_environment("RIFTGATE_REFIT").is_empty():
		assert_eq(MENU.refit_spec(), OS.get_environment("RIFTGATE_REFIT"), "the environment's spec is the what-if's")
		return
	assert_eq(MENU.refit_spec(), "", "as built by default: the game plays the content as written")
	var old := {"heat_trial": "-1", "top_basic_heat": "2", "rank_hp": "1", "barrier_basic": "none", "overheat_burn": "2", "basic_guns": "1", "foe_breach": "cut", "shield_regen": "2"}
	for key in old:
		assert_false(Settings.DISPLAY_DEFAULTS.has(key), "%s is no setting: its question is answered" % key)
		Settings.display[key] = old[key]
	assert_eq(MENU.refit_spec(), "", "a dial an older build saved is no part of the spec")
	for key in old:
		Settings.display.erase(key)
	if OS.is_debug_build():
		var menu := PauseMenu.new()
		menu._show_page("trials")
		var captions: Array = []
		for l in menu._rows.find_children("*", "Label", true, false):
			captions.append(str((l as Label).text))
		for gone in ["HEAT", "TOP BASIC", "RANK AND FILE", "OVERHEAT", "BARRIER BASIC", "FOE BREACH", "BASIC GUNS", "REBOOT", "SHIELD REGEN", "SHIELD BREAK", "SPAWNS"]:
			assert_false(captions.has(gone), "no row for %s: %s" % [gone, str(captions)])
		assert_true(captions.has("STRIKE") and captions.has("PHASED"), "the page keeps the dials whose questions are open: %s" % str(captions))
		assert_true(menu._list != null and menu._list.is_ancestor_of(menu._rows.find_children("*", "BaseButton", true, false)[0]), "the dials stand in a scroller, so a short glass holds them")
		menu.free()
