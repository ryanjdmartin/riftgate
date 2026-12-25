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


## A menu over a setup, out of the tree.
func _menu_over(s: MenuSetup, page: String = "title") -> MainMenu:
	var m: MainMenu = MENU.new()
	m.build(s)
	m.show_page(page)
	return m


## The title (Ryan, 19 December: "Campaign, Gauntlet (renamed quick campaign), Quick Battle, and
## Instant Skirmish as the game modes, with Codex and Settings as other menu options"): each mode
## and the codex opens its page under its name, BACK goes back up, and SETTINGS opens the pause
## menu's settings, which BACK shuts.
func test_the_title_offers_the_modes_the_codex_and_the_settings() -> void:
	var m := _menu_over(MenuSetup.defaults(_db()))
	assert_eq(m.page, "title", "the title first")
	assert_true(m._title_box.visible and not m._head.visible and not m._panel.visible, "with no head, no panel and no BACK")
	var pages := {"CAMPAIGN": "campaign", "GAUNTLET": "gauntlet", "QUICK BATTLE": "battle", "INSTANT SKIRMISH": "skirmish", "CODEX": "codex"}
	for text in pages:
		m.show_page("title")
		assert_true(press(m._title_box, text), "%s is on the title" % text)
		assert_eq([m.page, m._title.text], [pages[text], text], "%s opens its page under its name" % text)
		assert_true(m._panel.visible and m._bar.back.visible and not m._title_box.visible, "with BACK at its foot")
		assert_true(press(m._bar, "BACK"), "which a tap presses")
		assert_eq(m.page, "title", "and goes back to the title")
	for tab in MainMenu.CODEX_TABS:
		m.codex_tab = str(tab)
		m.show_page("codex")
		assert_true(things(m._list).size() > 10 or tab == "keywords", "the codex's %s are tiles, each opening its codex" % tab)
	assert_true(m._list.get_child_count() > 10, "and the keywords theirs")
	assert_true(press(m._fixed, "SPRITES") and press(m._fixed, str(_db().factions.values().back()["name"]).to_upper()), "its tabs are pressed")
	assert_eq([m.codex_tab, m.codex_domain], ["sprites", str(_db().factions.keys().back())], "and stand where they were put")
	m.show_page("title")
	press(m._title_box, "SETTINGS")
	assert_true(m._settings != null and m._settings.is_open(), "SETTINGS opens the settings")
	assert_eq(m._settings._page, "settings", "on their own page")
	m._settings._back_from("settings", "paused")
	assert_false(m._settings.is_open(), "and BACK shuts them, the pause menu's own page never shown")
	m.free()


## A mode's launch at the page's foot: one filled button to start it, or with one saved CONTINUE
## filled and a new one beside it, so the saved one is never the smaller thing to press.
func test_a_saved_mode_is_continued_first() -> void:
	var m := _menu_over(MenuSetup.defaults(_db()), "campaign")
	var did: Array = []
	var start := func() -> void: did.append("start")
	var again := func() -> void: did.append("again")
	m._bar.clear()
	m._offer_launch("NEW", start, Callable())
	assert_eq([m._primary.text, m._bar.others().size()], ["NEW", 0], "with none saved the page's filled button starts one")
	assert_true(m._start == m._primary and press(m._bar, "NEW"), "a tap on it")
	m._bar.clear()
	m._offer_launch("NEW", start, again, "3 FRAMES", false)
	assert_eq([m._primary.text, m._start.text, m._start.under, m._start.disabled], ["CONTINUE", "NEW", "3 FRAMES", true], "with one saved it continues that, and a new one beside it says why it cannot start")
	assert_true(press(m._bar, "CONTINUE"), "a tap on it")
	assert_eq(did, ["start", "again"], "each does what it says")
	m.free()


## A squad is four at most, as a run's is: DEPLOY is greyed once it is full and says so, and a kept
## setup of more keeps its first four.
func test_a_squad_is_four_at_most() -> void:
	var db := _db()
	var all: Array = db.chassis.keys().filter(func(c) -> bool: return db.chassis_runnable(str(c)))
	var four := all.slice(0, Campaign.SQUAD)
	var s := MenuSetup.defaults(db)
	s.team = four.duplicate()
	var m := _menu_over(s, "squad")
	press_it(thing(m._list, str(all[Campaign.SQUAD])))
	assert_true(m._primary.text == "DEPLOY" and m._primary.disabled and m._primary.under == "SQUAD 4/4", "a fifth has no place: %s %s" % [m._primary.text, m._primary.under])
	m.toggle_deploy(str(all[Campaign.SQUAD]))
	assert_eq(s.team, four, "whoever asks")
	press_it(thing(m._list, str(four[0])))
	assert_true(press(m._bar, "BENCH"), "one benched")
	press_it(thing(m._list, str(all[Campaign.SQUAD])))
	assert_true(press(m._bar, "DEPLOY"), "makes room")
	assert_eq(s.team, four.slice(1) + [all[Campaign.SQUAD]], "at the squad's end")
	m.free()
	var d := s.to_dict()
	d["team"] = all
	assert_eq(MenuSetup.from_dict(d, db).team, four, "and a kept setup is held to it")


## The squad and its kits: the quick battle's page shows the squad, each Frame opening its kit, and
## CHANGE every Frame there is, the one tapped said under them; DEPLOY sends it, in the order picked.
## A kit's hardpoints, module slots and upgrades are the setup's, each opened by its own tile; START
## is greyed while nobody deploys.
func test_the_squad_and_its_kits_are_the_setups() -> void:
	var db := _db()
	var pair := _kit_pair(db)
	assert_false(pair.is_empty(), "the content has a Frame to kit")
	var id: String = pair[0]
	var name_of := str(db.chassis[id]["name"]).to_upper()
	var s := MenuSetup.defaults(db)
	s.team = []
	var m := _menu_over(s, "battle")
	assert_true(m._start.disabled and m._start.under == "NOBODY DEPLOYS", "nobody deploys: the battle cannot launch, and says so")
	assert_true(press(m._list, "PICK A SQUAD"), "the squad is a tile to fill")
	assert_eq(m.page, "squad", "which opens the squad")
	var runs: Array = db.chassis.keys().filter(func(c) -> bool: return db.chassis_runnable(str(c)))
	assert_eq(things(m._list).size(), runs.size(), "every Frame there is, a tile each")
	assert_true(press_it(thing(m._list, id)), "a tile taps")
	assert_true(thing(m._list, id).chosen and said_on(m._callout).contains(name_of), "the one tapped is lit and said under them")
	assert_true(press(m._bar, "DEPLOY"), "DEPLOY is at the foot")
	assert_eq([s.team, str(thing(m._list, id).tick), m._primary.text], [[id], "I", "BENCH"], "it sends the Frame, whose tile wears its place, and may bench it again")
	assert_true(press(m._bar, "KIT"), "KIT beside it")
	assert_eq([m.page, m._title.text], ["kit", name_of], "opens its kit under its name")
	var hardpoints := int(db.chassis[id]["hardpoints"])
	var fixed_n: int = db.chassis[id].get("fixed", []).size()
	assert_eq(things(m._list).size(), fixed_n + hardpoints + int(db.chassis[id]["module_slots"]), "a tile an entry of its die and a tile a module slot")
	if fixed_n > 0:
		press_it(things(m._list)[0])
		assert_true(m._info != null and m._pick.is_empty(), "an Integrated entry is read, never swapped")
	# A module.
	assert_true(press_it(thing(m._list, "module:0")), "a module slot taps")
	var dealt: Array = db.modules.keys().filter(func(mid) -> bool: return db.module_dealt(str(mid)))
	assert_eq(things(m._list).size(), dealt.size(), "every module content deals, a tile each")
	assert_true(m._primary.disabled, "none chosen, nothing to fit")
	var mid := str(dealt[0])
	press_it(thing(m._list, mid))
	assert_true(said_on(m._callout).contains(db.module_name(mid).to_upper()), "the one tapped is said under them")
	assert_true(press(m._bar, "FIT"), "FIT puts it on")
	assert_eq(s.fitted_modules(id), [mid], "and it is the setup's")
	assert_true(str(m._pick.get("kind", "")) == "module" and m._kit_words(id).contains(db.module_name(mid).to_upper()), "the picker stays for the next, and the kit names it")
	assert_true(press(m._bar, "STRIP") and s.fitted_modules(id).is_empty(), "STRIP empties the slot again")
	press(m._bar, "BACK")
	assert_true(m.page == "kit" and m._pick.is_empty(), "BACK from a picker is its kit")
	# A component.
	m.open_hardpoint(0)
	var listed: Array = []
	for tab in ["TIER I", "TIER II", "TIER III", "INTEGRATED"]:
		assert_true(press(m._fixed, tab), "a tab for %s" % tab)
		listed.append_array(things(m._list).map(func(t) -> String: return str(t.tag)))
	listed.sort()
	var deals: Array = db.components.keys().filter(func(cid) -> bool: return db.component_dealt(str(cid)))
	deals.sort()
	assert_eq(listed, deals, "between them every component content deals, once each")
	press(m._bar, "BACK")
	m.open_hardpoint(0)
	assert_eq(str(m._pick["tab"]), m._shelf_of(str(s.picks(id)[0])) if not str(s.picks(id)[0]).is_empty() else str(m._tabs["piece"]), "a slot opens on the tab of what it holds")
	m._pick_tab(m._shelf_of(pair[1]))
	press_it(thing(m._list, pair[1]))
	assert_true(press(m._bar, "FIT"), "one chosen is fitted")
	assert_eq(s.picks(id)[0], pair[1], "and is the setup's")
	assert_eq(str(thing(m._list, pair[1]).tick), "check", "its tile ticked as the one held")
	press(m._bar, "BACK")
	assert_true(m._sub.text.contains("REFIT"), "the kit says it is refitted")
	assert_true(press(m._bar, "STOCK"), "STOCK is at the foot")
	assert_true(not s.is_refit(id) and m._sub.text.contains("STOCK"), "and puts the stock loadout back")
	assert_true(press(m._bar, "EMPTY ALL") and s.fitted(id).is_empty(), "EMPTY ALL bares every hardpoint")
	for slot in range(hardpoints):
		var t: BaseButton = things(m._list)[fixed_n + slot]
		press_it(t)
		assert_eq([str(m._pick.get("kind", "")), int(m._pick.get("slot", -1))], ["hardpoint", slot], "a bare hardpoint's tile opens it still (%d)" % slot)
		press(m._bar, "BACK")
	# BACK, all the way out.
	press(m._bar, "BACK")
	assert_eq(m.page, "squad", "BACK from a kit is the squad it was opened from")
	press(m._bar, "BACK")
	assert_eq(m.page, "battle", "and BACK from the squad the page that opened it")
	assert_true(str(thing(m._list, id).foot) == "REFIT" and not m._start.disabled and m._start.under == "1 FRAME", "which shows the Frame refitted, and can launch")
	press_it(thing(m._list, id))
	assert_eq(m.page, "kit", "a Frame's own tile there opens its kit")
	press(m._bar, "BACK")
	assert_eq(m.page, "battle", "and BACK returns to the battle")
	m.free()


## What the quick battle is set to, a tile each, a tap opening what it may be and a second picking
## it: the domain and its boss with it, a guest never the battle's own domain, the tier and a
## Convergence never under the tier's first, the map's shape.
func test_the_quick_battle_is_set_by_its_tiles() -> void:
	var db := _db()
	var s := MenuSetup.defaults(db)
	var m := _menu_over(s, "battle")
	var other := str(db.factions.keys().back())
	press_it(thing(m._list, "DOMAIN"))
	assert_eq(things(m._info).size(), db.factions.size(), "every domain, a tile each")
	assert_true(thing(m._info, s.battle_domain()).chosen, "the one standing lit")
	press_it(thing(m._info, other))
	assert_eq([s.battle_domain(), s.battle_boss_id()], [other, str(db.bosses_of(other)[0])], "a domain picked is the battle's, its first boss with it")
	assert_true(m._info == null and str(thing(m._list, "DOMAIN").title) == str(db.factions[other]["name"]).to_upper(), "the popup is put away, and the tile says it")
	press_it(thing(m._list, "BOSS"))
	assert_eq(things(m._info).size(), db.bosses_of(other).size(), "its bosses listed")
	press_it(things(m._info).back())
	assert_eq(s.battle_boss_id(), str(db.bosses_of(other).back()), "one picked")
	press_it(thing(m._list, "GUEST DOMAIN"))
	assert_true(thing(m._info, other) == null and things(m._info).size() == db.factions.size(), "a guest: none, or any domain but the battle's own")
	press_it(thing(m._info, str(db.factions.keys()[0])))
	assert_eq(s.guest, str(db.factions.keys()[0]), "one picked")
	m.pick_battle_domain(s.guest)
	assert_eq(str(thing(m._list, "GUEST DOMAIN").title), "NONE", "and none once it is the battle's own")
	press_it(thing(m._list, "TIER"))
	assert_true(press(m._info, "TIER III"), "a tier picked")
	assert_eq([s.battle_tier, s.ramp], [3, ContentDB.first_ramp_of(3)], "never under its first Convergence")
	press_it(thing(m._list, "CONVERGENCE"))
	var first := ContentDB.first_ramp_of(3) + MainMenu.SHOWN_FROM
	assert_false(press(m._info, str(first - 1)), "the Convergences under it are greyed")
	assert_true(press(m._info, str(first + 1)), "the rest are picked by their number")
	assert_eq(s.ramp, ContentDB.first_ramp_of(3) + 1, "as it is shown, counted from a run's first battle")
	press_it(thing(m._list, "MAP, BY THE SEED"))
	var kind := str(BattleMap.KINDS.keys()[1])
	assert_true(press(m._info, BattleMap.shape_name(kind).to_upper()), "a shape picked")
	assert_eq(s.map_kind, kind, "is the battle's")
	press_it(thing(m._list, "MAP SHAPE"))
	assert_true(press(m._info, "BY THE SEED") and s.map_kind.is_empty(), "or left to the seed again")
	assert_true(press(m._list, "DEFAULTS"), "DEFAULTS is with the seed")
	assert_eq(s.battle_tier, 3, "and asks first")
	assert_true(press(m._info, "DEFAULTS"), "and a second tap lays them")
	assert_eq(m.setup.to_dict(), MenuSetup.defaults(db).to_dict(), "the whole setup back")
	m.free()


## The seed on the menu's own keys (22 December: the phone's keyboard would stand over the popup):
## the first digit starts it again, ERASE takes the last off, what would pass the most a seed may be
## is not taken, and one erased whole leaves the seed as it stood.
func test_the_seed_is_typed_on_its_own_keys() -> void:
	var s := MenuSetup.defaults(_db())
	var m := _menu_over(s, "battle")
	press_it(thing(m._list, "SEED"))
	for key in ["4", "2"]:
		assert_true(press(m._info, key), "a key %s" % key)
	assert_eq([s.seed_value, str(thing(m._list, "SEED").title), m._seed_said.text], [42, "42", "42"], "typed, it is the setup's, on its tile and over the keys")
	for key in ["9", "9", "9"]:
		press(m._info, key)
	assert_eq(s.seed_value, 4299, "a digit past the most a seed may be is not taken")
	for i in range(5):
		press(m._info, "ERASE")
	assert_eq([s.seed_value, m._seed_said.text], [4, "—"], "erased whole, the last seed stands until another is typed")
	press(m._info, "0")
	assert_eq(s.seed_value, 4, "and nothing is no seed")
	press(m._info, "7")
	assert_eq(s.seed_value, 7, "then the next is taken")
	m.set_seed(MenuSetup.MAX_SEED + 5)
	assert_eq(s.seed_value, MenuSetup.MAX_SEED, "one set is held to its range")
	m._close_info()
	assert_true(m._seed_said == null, "and the popup put away takes its keys with it")
	assert_eq(str(thing(m._list, "MAP, BY THE SEED").title), BattleMap.shape_name(BattleMap.kind_for_seed(s.seed_value)).to_upper(), "the map's tile says the shape it draws")
	m.free()


## The instant skirmish by hand: its boss, its packs and one more, a tile each; a pack's Sprite and
## how many in it changed in a popup, and the pack removed; START greyed with nothing to fight.
func test_the_instant_skirmish_is_built_by_hand() -> void:
	var db := _db()
	var s := MenuSetup.defaults(db)
	var m := _menu_over(s, "skirmish")
	var before := s.packs.size()
	assert_true(m._by_hand, "with no composition picked, by hand")
	assert_true(press(m._list, "ADD A PACK"), "a pack is added")
	assert_eq(s.packs.size(), before, "once its Sprite is picked")
	assert_true(m._primary.disabled, "which PICK waits for")
	var tab := str(m._pick["tab"])
	var foes: Array = s.pack_foes().filter(func(f) -> bool: return db.faction_of_foe(str(f)) == tab)
	assert_eq(things(m._list).map(func(t) -> String: return str(t.tag)), foes, "a domain's Sprites, a tile each")
	var fid := str(foes.back())
	press_it(thing(m._list, fid))
	assert_true(press(m._bar, "PICK"), "one picked")
	assert_eq(s.packs.back(), [fid, MainMenu.PACK_OF], "is a pack more")
	assert_eq(str(thing(m._list, "pack:%d" % before).count), "×%d" % MainMenu.PACK_OF, "its tile says how many")
	press_it(thing(m._list, "pack:%d" % before))
	assert_true(press(m._info, "7"), "how many is a key")
	assert_eq(s.packs.back(), [fid, 7], "and is the setup's")
	press_it(thing(m._list, "pack:%d" % before))
	press_it(thing(m._info, "sprite"))
	assert_eq([str(m._pick["take"]), m._primary.disabled], [fid, false], "its Sprite opens the rest, its own chosen")
	press_it(thing(m._list, str(foes[0])))
	press(m._bar, "PICK")
	assert_eq(s.packs.back(), [str(foes[0]), 7], "one picked takes its place, as many")
	press_it(thing(m._list, "pack:%d" % before))
	assert_true(press(m._info, "REMOVE"), "REMOVE is in the popup")
	assert_eq(s.packs.size(), before, "and takes it away")
	s.packs.clear()
	m.show_page("skirmish")
	assert_false(m._start.disabled, "the boss alone is still a fight")
	press_it(thing(m._list, "boss"))
	press_it(thing(m._info, "-"))
	assert_true(s.boss.is_empty() and m._start.disabled and m._start.under == "NOTHING TO FIGHT", "with no boss either there is nothing to fight, and START says so")
	assert_true(press(m._list, "FROM A DOMAIN"), "a domain's own to start from")
	press_it(thing(m._info, str(db.factions.keys().back())))
	assert_true(not s.packs.is_empty() and str(s.boss) == str(db.bosses_of(str(db.factions.keys().back()))[0]), "a domain's own list and boss are laid in one tap")
	m.show_page("battle")
	assert_false(m._start.disabled, "and a battle needs no packs: a run deals it")
	m.free()


## The menu's pages scroll from anywhere on them, as the run screens' lists (2 November): a tile
## presses on a tap's lift, never on the touch, so a drag that starts on one scrolls the page and
## presses nothing. Live: the menu in the tree over the saved setup or the defaults, a finger's
## events pushed through its viewport as the phone's arrive.
func live_test_a_drag_over_a_tile_scrolls_the_page_and_a_tap_presses_it() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	vp.add_child(m)
	m.scenery = false
	m.show_page("squad")
	m.show_in_squad(str(things(m._list)[0].tag))
	_settle(vp, m)
	var tile: HudTile = things(m._list)[5]
	assert_true(tile.is_visible_in_tree(), "a Frame's tile on the glass")
	var presses := [0]
	tile.pressed.connect(func() -> void: presses[0] += 1)
	var before := m._scroll.scroll_vertical
	_drag(vp, tile.get_global_rect().get_center(), Vector2(0, -200))
	assert_true(m._scroll.scroll_vertical >= before + 150, "a drag that starts on a tile scrolls the page (%d to %d)" % [before, m._scroll.scroll_vertical])
	assert_eq(presses[0], 0, "and presses nothing")
	_lay_out(vp)
	var at := (things(m._list)[13] as Control).get_global_rect().get_center()
	var id := str(things(m._list)[13].tag)
	_finger(vp, at, true)
	assert_ne(m._squad_shown, id, "a touch alone presses nothing yet")
	_finger(vp, at, false)
	assert_eq(m._squad_shown, id, "a tap presses it on the lift")
	_settle(vp, m)
	_lay_out(vp)
	var tile_at: Rect2 = (thing(m._list, id) as Control).get_global_rect()
	assert_true(m._scroll.get_global_rect().grow(1.0).encloses(tile_at), "and the one chosen stays in the list's window as what it says opens under it (%s in %s)" % [tile_at, m._scroll.get_global_rect()])
	vp.free()


## Every page of the menu, and every popup and picker on them, as a phone shows it, on the shortest
## glass the game plays on and on a tall one (`_thumbs` says what it is held to).
func live_test_every_page_is_laid_out_for_a_thumb() -> void:
	var seen := {}
	for tall in [1280, 1616]:
		var vp := SubViewport.new()
		vp.size = Vector2i(720, tall)
		(Engine.get_main_loop() as SceneTree).root.add_child(vp)
		var m: MainMenu = MENU.new()
		m.scenery = false
		vp.add_child(m)
		var db := m._db
		var s := MenuSetup.defaults(db)
		m.build(s)
		for page in MainMenu.PAGES:
			if page != "kit":
				m.show_page(page)
				_thumbs(vp, m, page, seen)
		for tab in MainMenu.CODEX_TABS:
			m.codex_tab = str(tab)
			m.show_page("codex")
			_thumbs(vp, m, "the codex's %s" % tab, seen)
		for id in db.chassis.keys():
			if db.chassis_runnable(str(id)):
				m.open_kit(str(id))
				_thumbs(vp, m, "%s's kit" % id, seen)
		m._stats_open = true
		m._refresh()
		_thumbs(vp, m, "a kit's stats", seen)
		m.open_kit(str(s.team[0]))
		m._choose_build()
		_thumbs(vp, m, "the upgrades", seen)
		m.open_hardpoint(0)
		for tab in ["1", "2", "3", "0"]:
			m._pick_tab(tab)
			_thumbs(vp, m, "a hardpoint's tab %s" % tab, seen)
			press_it(things(m._list).back())
			_thumbs(vp, m, "a hardpoint's tab %s, one chosen" % tab, seen)
		m.open_module(0)
		press_it(things(m._list)[0])
		_thumbs(vp, m, "a module slot, one chosen", seen)
		m.show_page("battle")
		for open in [m._choose_battle_domain, m._choose_battle_boss, m._choose_guest, m._choose_battle_tier, m._choose_ramp, m._choose_map_shape, m._open_seed, m._ask_defaults, m._open_power.bind(0)]:
			(open as Callable).call()
			_thumbs(vp, m, "the battle's %s" % (open as Callable).get_method(), seen)
		m.show_page("skirmish")
		for open in [m._choose_fight_boss, m._choose_fight_tier, m._choose_hand_domain, m._open_pack.bind(0)]:
			(open as Callable).call()
			_thumbs(vp, m, "the skirmish's %s" % (open as Callable).get_method(), seen)
		m._open_pack_foe(0)
		_thumbs(vp, m, "a pack's Sprites", seen)
		m._on_back()
		m._show_fight("composition")
		_thumbs(vp, m, "a composition to pick", seen)
		m._open_compositions()
		press_it(things(m._list)[0])
		_thumbs(vp, m, "the compositions, one chosen", seen)
		m._on_primary()
		_thumbs(vp, m, "a composition picked", seen)
		vp.free()


## A word of a card tapped is the word's tap: its tip opens over the popup, and the card it is on, a
## button whole, is not chosen by it nor left held, by a finger or a mouse; a tap beside its words
## chooses it. (The campaign code audit, 25 December: a finger on a keyword of an upgrade took the upgrade.)
func live_test_a_word_of_a_card_opens_its_tip_and_chooses_nothing() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	m.scenery = false
	vp.add_child(m)
	var db := m._db
	m.build(MenuSetup.defaults(db))
	var tried := 0
	for id in db.chassis.keys():
		if tried >= 3 or not db.chassis_runnable(str(id)) or db.branch_builds(str(id)).size() < 2:
			continue
		m.open_kit(str(id))
		var stood := m.setup.branch_picks(str(id))
		m._choose_build()
		_settle(vp, m)
		var worded: Array = m._info.rows.get_children().filter(func(c) -> bool: return c is HudCard and not (c as HudCard).chosen and (c as HudCard)._said != null and not (c as HudCard)._said._hits.is_empty())
		if worded.is_empty():
			continue
		tried += 1
		var card: HudCard = worded[0]
		var word: Vector2 = card._said.get_global_transform() * (card._said._hits[0]["rect"] as Rect2).get_center()
		_tap(vp, word)
		assert_true(KeywordTip.current() != null, "%s: a finger on a word of a card opens its tip" % id)
		assert_true(m._info != null and m.setup.branch_picks(str(id)) == stood, "%s: and takes no upgrade" % id)
		KeywordTip.close_open()
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = word
			click.global_position = word
			vp.push_input(click)
		assert_true(KeywordTip.current() != null and m._info != null, "%s: a mouse the same" % id)
		assert_false(card.is_pressed(), "%s: the card let go" % id)
		KeywordTip.close_open()
		_drag(vp, word, Vector2(0.0, -60.0))
		assert_true(KeywordTip.current() == null and m._info != null, "%s: a drag from the word is neither" % id)
		_settle(vp, m)
		var picks := str(card.tag)
		_tap(vp, card.get_global_rect().position + Vector2(HudCard.PAD, HudCard.PAD))
		assert_eq(",".join(m.setup.branch_picks(str(id))), picks, "%s: a tap beside its words takes it" % id)
		m.setup.set_branches(str(id), stood)
	assert_eq(tried, 3, "three Frames with an upgrade to read")
	vp.free()


## What the quick battle and a composition are set to stands on one glass, unscrolled, however short
## the phone (Ryan, 22 December, of the menus: "trying to cram lots of information into scrollable
## rows").
func live_test_a_mode_is_set_on_one_glass() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	m.scenery = false
	vp.add_child(m)
	m.build(MenuSetup.defaults(m._db))
	for page in ["campaign", "gauntlet", "battle", "skirmish"]:
		m.show_page(page)
		_settle(vp, m)
		assert_true(m._list.get_combined_minimum_size().y <= m._scroll.size.y + 0.5, "%s stands on the shortest glass whole (%.0f in %.0f)" % [page, m._list.get_combined_minimum_size().y, m._scroll.size.y])
	vp.free()


## A picker is taller than the kit it opens from: the bay behind them is told where it will stand as
## it opens, before anything is laid out, so the Frame is framed over it and not cut off by it.
func live_test_the_bay_is_framed_for_a_picker_as_it_opens() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1616)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	m.scenery = false
	vp.add_child(m)
	m.build(MenuSetup.defaults(m._db))
	m.open_kit(str(m.setup.fielded()[0]))
	_settle(vp, m)
	var kit := m._covered
	m.open_hardpoint(0)
	var told := m._covered
	assert_true(told.y > kit.y + 100.0, "the picker covers more of the glass than the kit (%.0f, %.0f)" % [told.y, kit.y])
	_settle(vp, m)
	assert_true(absf(told.y - (vp.size.y - m._panel.get_global_rect().position.y)) <= 1.0, "and the place knows it at once (told %.0f, stands at %.0f)" % [told.y, vp.size.y - m._panel.get_global_rect().position.y])
	vp.free()


## The phone's own back undoes one thing at a time: a popup, then a picker, then a page, then the
## page that opened it, and on the title it is the phone's again.
func live_test_the_phones_back_undoes_one_thing_at_a_time() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	m.scenery = false
	vp.add_child(m)
	m.build(MenuSetup.defaults(m._db))
	var id := str(m.setup.fielded()[0])
	m.show_page("battle")
	m.open_kit(id, "battle")
	m.open_hardpoint(0)
	m._open_info("A POPUP")
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	var stood := func() -> Array: return [m._info != null, not m._pick.is_empty(), m.page]
	var stages: Array = [stood.call()]
	for i in range(4):
		m._unhandled_input(back)
		stages.append(stood.call())
	assert_eq(stages, [[true, true, "kit"], [false, true, "kit"], [false, false, "kit"], [false, false, "battle"], [false, false, "title"]], "a popup, a picker, a page, and the page before it, one a press")
	vp.free()


## A finger's tap on the shade beside SETTINGS shuts it and is the shade's alone: Godot gives a tap
## twice, as the mouse and then as a touch, and a mode under a shade gone at the first took the second.
func live_test_a_tap_that_shuts_the_settings_opens_no_mode_under_them() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var m: MainMenu = MENU.new()
	m.scenery = false
	vp.add_child(m)
	m.build(MenuSetup.defaults(m._db))
	_settle(vp, m)
	m._open_settings()
	_settle(vp, m)
	var mode: Rect2 = m._title_box.find_children("*", "BaseButton", true, false).filter(func(b) -> bool: return b is HudButton and (b as HudButton).text == "CAMPAIGN")[0].get_global_rect()
	var at := Vector2(mode.position.x + 8.0, mode.get_center().y)
	assert_true(m._settings.is_open() and not m._settings._panel.get_global_rect().has_point(at), "SETTINGS is up, its shade over CAMPAIGN's edge")
	_tap(vp, at)
	assert_false(m._settings.is_open(), "a tap on the shade shuts it")
	assert_eq(m.page, "title", "and opens no mode under it")
	_tap(vp, at)
	assert_eq(m.page, "campaign", "which a tap of its own opens")
	vp.free()


## Every Frame the menus show has its portrait (tools/portraits.gd), no older than the game's list of
## them: a tile with none is a name alone.
func test_every_frame_fielded_has_its_portrait() -> void:
	var db := _db()
	for id in db.chassis.keys():
		if db.chassis_runnable(str(id)):
			assert_true(Sprites.portrait(str(id)) != null, "%s has a portrait: run tools/portraits.gd -- %s, then --import" % [id, id])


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


## A module in a slot an upgrade added is kept too: the picks are read back before the modules are,
## so every slot stands to be filled.
func test_a_module_in_a_slot_an_upgrade_added_survives_a_save() -> void:
	var db := _db()
	var id := ""
	var picks: Array = []
	for cid in db.chassis.keys():
		for build in db.branch_builds(str(cid)):
			if id.is_empty() and db.chassis_runnable(str(cid)) and db.module_slots(str(cid), build) > db.module_slots(str(cid)):
				id = str(cid)
				picks = build
	assert_false(id.is_empty(), "the content has an upgrade that adds a module slot")
	var s := MenuSetup.defaults(db)
	s.team = [id]
	s.set_branches(id, picks)
	var slots := s.module_picks(id).size()
	var fits: Array = db.modules.keys().filter(func(m) -> bool: return db.module_dealt(str(m)))
	for k in range(slots):
		s.set_module(id, k, str(fits[k % fits.size()]))
	assert_eq(s.fitted_modules(id).size(), slots, "a module in every slot")
	var back := MenuSetup.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), db)
	assert_eq(back.fitted_modules(id), s.fitted_modules(id), "every one of them back")


## The commander's powers (the bible's section 8): a mode's page picks one a slot, a pick another
## slot holds swaps the two, the pick is kept and checked as the rest of the setup is, and a lone
## fight, a battle's fights and a Gauntlet's all bring it.
func test_the_commanders_powers_are_picked_on_the_menu_and_reach_every_fight() -> void:
	var db := _db()
	var all := Commander.ids(db)
	assert_true(all.size() > Commander.slots(db), "more powers than slots, so a pick is a choice")
	var s := MenuSetup.defaults(db)
	assert_eq(s.powers, Commander.defaults(db), "content's first until picked")
	var m := _menu_over(s, "battle")
	assert_eq(things(m._list).filter(func(t) -> bool: return str(t.tag).begins_with("power:")).size(), Commander.slots(db), "a tile a slot")
	press_it(thing(m._list, "power:0"))
	assert_eq(things(m._info).size(), all.size(), "each choosing among every power the engine runs, a card each")
	var last := str(all[all.size() - 1])
	press_it(thing(m._info, last))
	assert_eq(s.powers[0], last, "a pick is the setup's")
	assert_eq(str(thing(m._list, "power:0").title), Commander.name_of(last, db).to_upper(), "and its tile says it")
	var second := str(s.powers[1])
	press_it(thing(m._list, "power:1"))
	press_it(thing(m._info, last))
	assert_eq(s.powers, [second, last], "a power another slot holds trades places with the one it leaves")
	assert_eq(str(thing(m._list, "power:0").title), Commander.name_of(second, db).to_upper(), "and the first tile shows the trade")
	m.show_page("gauntlet")
	assert_eq(str(thing(m._list, "power:1").title), Commander.name_of(last, db).to_upper(), "the Gauntlet's page picks the same")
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
	var ms := MenuSetup.defaults(db)
	ms.comp_faction = fac
	var menu := _menu_over(ms, "skirmish")
	assert_true(press(menu._list, "A COMPOSITION"), "the fight's other way is a tab")
	assert_true(menu._start.disabled and menu._start.under == "NO COMPOSITION", "with none picked there is nothing to start, and START says so")
	press_it(thing(menu._list, "composition"))
	assert_true(press(menu._fixed, "FOR 3"), "the compositions are listed by rating,")
	assert_eq(things(menu._list).map(func(t) -> String: return str(t.tag)), forms.map(func(f) -> String: return str(f["id"])), "a tile each,")
	assert_true(press(menu._fixed, "TIER II") and ms.fight_tier == 2, "by tier")
	assert_true(press(menu._fixed, str(db.factions.values().back()["name"]).to_upper()) and ms.comp_faction == str(db.factions.keys().back()), "and by domain")
	press(menu._bar, "BACK")
	assert_eq([ms.comp_faction, ms.fight_tier, ms.rating], [fac, 1, 0], "BACK with none picked leaves the setup as it was")
	press_it(thing(menu._list, "composition"))
	press_it(thing(menu._list, str(c["id"])))
	assert_true(press(menu._bar, "PICK"), "the one chosen is picked")
	assert_eq(ms.composition, str(c["id"]), "a pick on the page is the setup's")
	assert_true(str(thing(menu._list, "composition").title) == str(c["id"]).replace("_", " ").to_upper() and not menu._start.disabled, "its card says it, and the skirmish launches")
	press(menu._list, "BY HAND")
	assert_true(ms.composition.is_empty() and ms.make_skirmish().packs[0].is_boss, "by hand the packs and the boss are what START fights")
	press(menu._list, "BY HAND")
	press(menu._list, "A COMPOSITION")
	assert_eq(ms.composition, str(c["id"]), "and the composition is there to come back to")
	press(menu._list, "BY HAND")
	press(menu._list, "DEFAULTS")
	press(menu._info, "DEFAULTS")
	press(menu._list, "A COMPOSITION")
	assert_true(menu.setup.composition.is_empty() and menu._start.under == "NO COMPOSITION", "until DEFAULTS lays the whole setup back")
	menu.show_page("battle")
	assert_false(menu._start.disabled, "and a battle launches whichever")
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
		assert_eq(captions.filter(func(c: String) -> bool: return c == c.to_upper() and c.length() <= 12), ["TRIALS", "SET", "SENDS", "STRIKE", "PACK BONUS", "FIELD DEPTH", "PHASED", "SMOOTH", "BARRIER", "", "BARRIER DEMO"], "its title and its rows (the barrier's six looks on two), and no other")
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
	for page in ["settings", "frame_rate", "trials"]:
		menu._show_page(page)
		_lay_out(vp)
		menu._fit()
		assert_true(menu._panel.get_rect().end.y <= 1280.0, "%s ends on the glass, at %.0f of 1280" % [page, menu._panel.get_rect().end.y])
		for l: Label in menu._rows.find_children("*", "Label", true, false):
			assert_ne(l.get_theme_color("font_color"), Palette.MUTED, "%s: '%s' is out of the muted grey" % [page, l.text])
			assert_true(l.get_theme_font_size("font_size") >= 15, "%s: '%s' is no small print" % [page, l.text])
			if l.get_parent() is HBoxContainer and l.get_index() == 0:
				assert_eq(l.get_combined_minimum_size().x, PauseMenu.CAPTION_W, "%s: '%s' keeps to the captions' column" % [page, l.text])
	vp.free()


## A setup kept from before a piece went back in design fields nothing of it: its hardpoint and its
## slot stand empty, as the pickers would leave them.
func test_a_kept_setup_fields_no_piece_back_in_design() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	var s := MenuSetup.defaults(db)
	var id := str(s.fielded()[0])
	var stock: Array = s.picks(id)
	var piece := str(stock[0])
	var other := str(db.basics().filter(func(cid: String) -> bool: return cid != piece)[0])
	var module := str(db.modules.keys().filter(func(m) -> bool: return db.module_dealt(str(m)))[0])
	s.set_pick(id, 0, other)
	s.set_module(id, 0, module)
	var kept := s.to_dict()
	db.components[other]["status"] = "planned"
	db.modules[module]["status"] = "planned"
	var back := MenuSetup.from_dict(kept, db)
	assert_eq(str(back.picks(id)[0]), "", "the component's hardpoint stands empty")
	assert_eq(str(back.module_picks(id)[0]), "", "and the module's slot")


## The machines back in design (the refit pass's four since its model landed, 10 November; a
## chassis whose entry says so) are left out of the squad: no tile to deploy, the page naming them,
## none deployed, the launch greyed when nobody else is picked, and the team as it was picked kept
## for when one is handed back (never saved over).
func test_a_machine_back_in_design_has_no_tile_and_the_team_as_picked_is_kept() -> void:
	var db := ContentDB.new()   # its own copy: the test sends one back and hands it back
	db.load_dir(ContentDB.DIR)
	var ids: Array = []
	for id in db.chassis.keys():
		if db.chassis_runnable(str(id)):
			ids.append(str(id))
	var out: String = str(ids[0])
	var kept: String = str(ids[1])
	db.chassis[out]["status"] = "planned"
	var s := MenuSetup.defaults(db)
	s.team = [out, kept]
	var m := _menu_over(s, "squad")
	assert_true(thing(m._list, out) == null, "the machine back in design has no tile to deploy")
	assert_true(thing(m._list, kept) != null, "the others keep theirs")
	assert_true(Array(said_on(m._list).split("\n")).any(func(w: String) -> bool: return w.begins_with("Back in design") and w.contains(str(db.chassis[out]["name"]))), "the page names it as back in design")
	assert_eq(m._squad_shown, kept, "and it opens on one that deploys")
	assert_eq(s.fielded(), [kept], "the team that deploys leaves it out")
	var mechs := s.make_team()
	assert_eq(mechs.size(), 1, "one machine is made")
	assert_eq(str(mechs[0].chassis_id), kept, "the one still fielded")
	assert_eq(s.team, [out, kept], "and the team as picked is kept")
	assert_eq(Array(s.to_dict()["team"]), [out, kept], "a save keeps the picks")
	m.show_page("battle")
	assert_true(thing(m._list, out) == null and thing(m._list, kept) != null and m._start.under == "1 FRAME", "the battle's page shows and counts only who deploys")
	s.team = [out]
	for p in ["battle", "skirmish"]:
		m.show_page(p)
		assert_true(m._start.disabled, "only a machine back in design picked: the %s cannot launch" % p)
	m.free()
	db.chassis[out].erase("status")
	var s2 := MenuSetup.defaults(db)
	s2.team = [out, kept]
	var plain := _menu_over(s2, "squad")
	assert_true(thing(plain._list, out) != null and s2.fielded() == [out, kept], "handed back, it has its tile and deploys")
	plain.free()
	var real := _db()
	var benched := 0
	var live := _menu_over(MenuSetup.defaults(real), "squad")
	for id in real.chassis.keys():
		if not real.chassis_runnable(str(id)):
			benched += 1
			assert_true(thing(live._list, str(id)) == null, "%s is back in design in content: no tile" % id)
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
	assert_false(m._frame.visible or m._under.visible or m._scene.visible, "the menu hidden behind it, its ground too")
	m.show_page("battle")
	m._back()
	assert_true(screen.is_queued_for_deletion() and m._current == null, "its way out frees it")
	assert_true(m._frame.visible and m._under.visible, "the menu again")
	assert_eq(m.page, "gauntlet", "on the page it was opened from")
	m._launch("GAUNTLET", func() -> Node: return null)
	assert_true(m._current == null and m._frame.visible, "and where there is nothing to open it stays")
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
