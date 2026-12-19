extends TestCase

## Drives the campaign's screens through their handlers without a window: the draft's three
## picks, the menu, mission select's fronts and their sheets, the Convergence as the player reads
## it, a battle ended as the battle screen ends it and its report, the choices a win owes, the
## hangar's verbs, a stand-down, and the run's end. The battle itself is the battle screen's, so
## a battle here is opened on the run and ended by hand. The places are built by one test alone:
## every other drives a screen with no scenery.


func _screen(seed_value: int = 7) -> CampaignScreen:
	var s := CampaignScreen.new()
	s.scenery = false
	s.setup(null, seed_value)
	return s


func _drafted(seed_value: int = 7) -> CampaignScreen:
	var s := _screen(seed_value)
	for id in Campaign.tender(s._db, seed_value).slice(0, Campaign.START_MACHINES):
		s._toggle_pick(str(id))
	s._on_primary()
	return s


## Fight the front chosen to `outcome`, as the battle screen's BACK hands it over.
func _fight(s: CampaignScreen, outcome: int) -> Battle:
	var b := s.run.start_battle(s._front, s._squad)
	b.outcome = outcome
	b.state = Battle.State.DONE
	s._on_battle_back()
	return b


## Take the first choice of every reward waiting.
func _take_all(s: CampaignScreen) -> void:
	while s._phase() == "reward":
		s._select_reward(0)
		s._on_primary()


## A screen past its first battle, won, its choices taken, on the menu.
func _past_the_first(seed_value: int = 7) -> CampaignScreen:
	var s := _drafted(seed_value)
	s._choose_front(str(s.run.fronts()[0]))
	_fight(s, Battle.Outcome.VICTORY)
	s._on_primary()
	_take_all(s)
	return s


## How many die entries a view lists.
func _entries(node: Node) -> int:
	var n := 0
	if node is FaceListView:
		n += (node as FaceListView).labels.size()
	for c in node.get_children():
		n += _entries(c)
	return n


func _words(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is HudButton:
		out += (node as HudButton).text + "\n"
	elif node is FaceListView:
		for l in (node as FaceListView).labels:
			out += str(l) + "\n"
	for c in node.get_children():
		out += _words(c)
	return out


func test_the_draft_takes_three_of_the_tender_and_makes_the_run() -> void:
	var s := _screen()
	assert_eq(s._phase(), "draft", "the draft first")
	assert_true(s.run == null, "no run until its Frames are taken")
	assert_true(s._primary.disabled, "nothing taken: BEGIN waits")
	var tender := Campaign.tender(s._db, 7)
	assert_true(_words(s).contains(str(s._db.chassis[tender[0]]["name"]).to_upper()), "the first Frame of the tender is shown")
	s._show_frame(1)
	assert_true(_words(s._list).contains(str(s._db.chassis[tender[1]]["name"]).to_upper()), "and each of the others in its turn")
	for id in tender:
		s._toggle_pick(str(id))
	assert_eq(s._picked.size(), Campaign.START_MACHINES, "never a fourth")
	s._on_primary()
	assert_true(s.run != null, "the run is made")
	assert_eq(s.run.held_chassis(), tender.slice(0, Campaign.START_MACHINES), "of the Frames taken")
	assert_eq(s.run.powers, Commander.defaults(s._db), "bringing content's first powers until the hangar changes them")
	assert_eq(s._phase(), "hub", "onto the menu")
	s.free()


func test_the_menu_leads_to_mission_select_and_the_hangar() -> void:
	var s := _drafted()
	assert_true(has_button(s, "MISSION SELECT"), "mission select")
	assert_true(has_button(s, "HANGAR"), "and the hangar")
	assert_true(s._band.visible, "under the Convergence")
	s._show_view("map")
	assert_eq(s._phase(), "map", "mission select")
	s._on_corner()
	assert_eq(s._phase(), "hub", "BACK is the menu")
	s._show_view("hangar")
	assert_eq(s._phase(), "hangar", "the hangar")
	s._on_corner()
	var went := [false]
	s.back_requested.connect(func() -> void: went[0] = true)
	s._on_corner()
	assert_true(went[0], "and LEAVE from the menu leaves the run, saved")
	s.free()


func test_the_first_battle_is_a_choice_of_front_with_no_stand_down() -> void:
	var s := _drafted()
	s._show_view("map")
	assert_true(s.run.fronts().size() > 1, "more than one front open")
	assert_eq(s._front, "", "none chosen for the player")
	assert_false(s._primary.visible, "no battle until one is")
	assert_false(s._may_pass(), "and no stand-down before the first battle")
	var front := str(s.run.fronts()[1])
	s._choose_front(front)
	assert_eq(s._front, front, "a front chosen")
	assert_true(s._primary.visible and not s._primary.disabled, "its battle is open")
	assert_eq(s._primary.text, "DEPLOY", "by DEPLOY")
	assert_eq(s._squad.size(), Campaign.START_MACHINES, "every ready Frame deploys")
	s._choose_front(front)
	assert_eq(s._front, "", "chosen again, let go")
	s.free()


## The sheet names what the battle then brings: the rift deals its ground, its boss and its
## maker's offer as it opens.
func test_a_fronts_sheet_names_the_ground_the_boss_and_what_a_win_brings() -> void:
	var s := _drafted()
	var front := str(s.run.fronts()[0])
	var f := s.run.front(front)
	s._show_view("map")
	s._choose_front(front)
	var said := _words(s._panel)
	assert_true(said.contains(BattleMap.shape_name(str(f["ground"]))), "its ground")
	assert_true(said.contains(str(s._db.foes[str(f["boss"])]["name"]).to_upper()), "its boss")
	assert_true(said.contains("TIER I"), "its tier")
	assert_false((f["offer"] as Array).is_empty(), "its maker puts something up")
	for it in f["offer"]:
		assert_true(said.contains(str(s._db.chassis[str(it["id"])]["name"]).to_upper()), "and the sheet shows each Frame of it")
	assert_false(said.contains("TOKEN"), "and no token")
	var b := s.run.start_battle(front, s._squad)
	assert_eq(b.map.kind, str(f["ground"]), "the battle is fought on the ground named")
	assert_eq(str(b.lineup[0]), str(f["boss"]), "against the boss named")
	s.free()


## The maker's offer stands on every front's sheet, the first battle's and every one after.
func test_every_front_shows_its_makers_offer() -> void:
	var s := _past_the_first()
	s._show_view("map")
	for id in s.run.fronts():
		var f := s.run.front(str(id))
		if (f["offer"] as Array).is_empty():
			continue
		s._front = ""
		s._choose_front(str(id))
		var said := _words(s._panel)
		for it in f["offer"]:
			var called := ""
			match str(it["kind"]):
				"chassis":
					called = str(s._db.chassis[str(it["id"])]["name"])
				"module":
					called = s._db.module_name(str(it["id"]))
				_:
					called = s._db.component_name(str(it["id"]))
			assert_true(said.to_upper().contains(called.to_upper()), "%s names %s" % [id, called])
	s.free()


## A front's sheet says how far its lead domain stands from its final, and which win sets it.
func test_a_fronts_sheet_says_how_far_its_domain_stands_from_its_final() -> void:
	var s := _past_the_first()
	s._show_view("map")
	var id := str(s.run.fronts()[0])
	var lead := str(s.run.front(id)["faction"])
	var name := str(s._db.factions[lead].get("name", lead)).to_upper()
	s.run.bosses_beaten[lead] = 1
	s._choose_front(id)
	var words := _words(s)
	assert_true(words.contains("%s'S BOSSES BEATEN 1/%d" % [name, Campaign.FINAL_AFTER]), "the domain's bosses beaten, of those that set its final")
	assert_false(words.contains("A WIN SETS ITS FINAL"), "not yet the win that sets it")
	s.run.bosses_beaten[lead] = Campaign.FINAL_AFTER - 1
	s._refresh()
	assert_true(_words(s).contains("A WIN SETS ITS FINAL"), "the win that sets the final says so")
	s.run.cities[id].rift["final"] = true
	s._refresh()
	assert_true(_words(s).contains("A WIN BEATS %s" % name), "a final's win beats the domain")
	s.free()


## The player's clock is the Convergence, counted down, and no word on any view says "turn".
func test_the_convergence_counts_down_and_no_word_says_turn() -> void:
	var s := _drafted()
	var word := RegEx.new()
	word.compile("(?i)\\bturns?\\b")
	var said := _words(s) + s._band.status()
	assert_eq(s._band.left, Campaign.FINALE_AT, "the whole count at a run's start")
	s._show_view("map")
	s._choose_front(str(s.run.fronts()[0]))
	said += _words(s) + s._band.status()
	_fight(s, Battle.Outcome.VICTORY)
	said += _words(s) + s._band.status()
	assert_eq(s._band.left, Campaign.FINALE_AT - 1, "one less for the battle fought")
	assert_true(_words(s._panel).contains("THE CONVERGENCE FALLS TO %d" % (Campaign.FINALE_AT - 1)), "and the report says so")
	s._on_primary()
	said += _words(s)
	_take_all(s)
	s._show_view("hangar")
	said += _words(s)
	s._show_view("map")
	s._ask_pass()
	said += _words(s)
	s._pass_turn()
	said += _words(s) + s._band.status()
	assert_eq(s._band.left, Campaign.FINALE_AT - 2, "and one less for a stand-down")
	s._explain_convergence()
	said += _words(s)
	assert_true(word.search(said) == null, "no view says turn")
	s.free()


func test_the_band_opens_the_convergences_sheet() -> void:
	var s := _drafted()
	s._explain_convergence()
	assert_true(s._info != null, "the sheet opens")
	assert_true(_words(s._info).contains("counts down to the finale"), "saying what it is")
	assert_true(_words(s._info).contains("ITS TIERS"), "and where its tiers change")
	s._close_info()
	assert_true(s._info == null, "and closes")
	s.free()


func test_a_won_first_battle_reports_then_owes_its_choices() -> void:
	var s := _drafted()
	var front := str(s.run.fronts()[0])
	var other := str(s.run.fronts()[1])
	s._choose_front(front)
	_fight(s, Battle.Outcome.VICTORY)
	assert_eq(s._phase(), "report", "the report first")
	assert_eq(s._title.text, "RIFT SEALED", "a win")
	var said := _words(s._panel)
	assert_false(said.contains("FAVOUR"), "the Council pays nothing")
	assert_true(said.contains("%s  GATE -%d" % [MissionMap.city_name(s._db, s.run.cities[other]), Campaign.BLEED]), "and what the front left alone lost")
	s._on_primary()
	assert_eq(s._phase(), "reward", "then what the win owes")
	assert_eq(s._title.text, "A FOURTH FRAME", "the fourth Frame's choice")
	var choices: Array = s.run.reward()["choices"]
	var chosen := str(choices[choices.size() - 1]["id"])
	s._select_reward(choices.size() - 1)
	s._on_primary()
	assert_eq(s.run.roster.size(), Campaign.SQUAD, "four Frames")
	assert_true(s.run.held_chassis().has(chosen), "the one chosen")
	assert_eq(s._phase(), "hub", "back on the menu")
	assert_true(s._may_pass(), "a stand-down is open from here")
	s.free()


func test_a_choice_waits_to_be_made_and_a_lone_one_is_made() -> void:
	var s := _past_the_first()
	s.run.rewards = [{"kind": "offer", "maker": str(s._db.city_makers()[0]), "choices": [{"kind": "component", "id": "laser_carbine"}, {"kind": "component", "id": "rivet_gun"}]}]
	s._refresh()
	assert_eq(s._phase(), "reward", "the choice stands before anything else")
	assert_true(s._primary.disabled, "TAKE waits for it")
	s._select_reward(1)
	assert_false(s._primary.disabled, "one chosen")
	s._on_primary()
	assert_eq(int(s.run.components.get("rivet_gun", 0)), 1, "and taken into the stores")
	s.run.rewards = [{"kind": "offer", "maker": str(s._db.city_makers()[0]), "choices": [{"kind": "component", "id": "laser_carbine"}]}]
	s._refresh()
	assert_eq(s._choice, 0, "one thing put up is chosen already")
	assert_false(s._primary.disabled, "and only taken")
	s.free()


## Everything a maker puts up stands on the glass at once, a row each, and a Frame chosen shows
## its die under the rows.
func test_an_offer_shows_every_choice_at_once() -> void:
	var s := _past_the_first()
	var maker := str(s._db.city_makers()[0])
	var choices: Array = Campaign.offer_of(s._db, maker, 2, s.run.held_chassis(), RandomNumberGenerator.new())
	assert_true(choices.size() > 1, "a maker with more than one thing to put up")
	s.run.rewards = [{"kind": "offer", "maker": maker, "choices": choices}]
	s._refresh()
	var words := _words(s._panel)
	for it in choices:
		var id := str(it["id"])
		var called := ""
		match str(it["kind"]):
			"chassis":
				called = str(s._db.chassis[id].get("name", id))
			"module":
				called = s._db.module_name(id)
			_:
				called = s._db.component_name(id)
		assert_true(words.contains(called.to_upper()), "%s is on the glass before anything is chosen" % called)
	for i in range(choices.size()):
		if str(choices[i]["kind"]) != "chassis":
			continue
		var u := s._db.make_mech(str(choices[i]["id"]))
		var folded := _entries(s._panel)
		s._select_reward(i)
		assert_eq(_entries(s._panel), folded + u.die.faces.size(), "the Frame chosen shows its die under the rows")
	s.free()


func test_a_wipe_reports_the_city_fallen_and_sends_the_wrecks_to_the_shop() -> void:
	var s := _drafted()
	s._choose_front(str(s.run.fronts()[0]))
	var b := s.run.start_battle(s._front, s._squad)
	for u in b.field.units.duplicate():
		if u.is_player():
			u.hull = 0
	b.outcome = Battle.Outcome.WRECKED
	b.state = Battle.State.DONE
	s._on_battle_back()
	var said := _words(s._panel)
	assert_eq(s._title.text, "THE CITY FALLS", "a wipe fells the city")
	assert_true(said.contains("EVERY FRAME WRECKED"), "the wipe")
	assert_true(said.contains("THE CAPITAL'S GATE -%d" % s.run.fall_toll()), "and its toll on the capital")
	assert_true(said.contains("ARRIVES FROM THE TENDER"), "the Frame left on the tender comes unasked")
	s._on_primary()
	assert_eq(s._phase(), "hub", "no choice is owed for a battle not won")
	assert_true(_words(s._panel).contains("IN THE SHOP"), "the menu counts the wrecks")
	s._show_view("hangar")
	assert_eq(s._squad.size(), 1, "the one Frame ready deploys")
	assert_true(_words(s._panel).contains("WRECKED: IN THE SHOP"), "the wreck on the pad says so")
	var wreck: Campaign.Machine = s.run.roster[0]
	var price := s.run.rush_price(wreck.uid)
	assert_true(_words(s._panel).contains("RUSH  ·  %d SALVAGE" % price), "the rush shows its price")
	s._rush(wreck.uid)
	assert_eq(wreck.shop, 0, "a rush brings one out")
	assert_eq(s.run.salvage, Campaign.START_SALVAGE - price, "for its salvage")
	s.free()


## The hangar is a mechlab: a hardpoint's pieces are chosen in the bay's panel, under the Frame,
## and the picker stays open from one fit to the next.
func test_the_hangar_refits_in_its_panel_and_picks_the_squad() -> void:
	var s := _past_the_first()
	s.run.components["laser_carbine"] = 1
	s._show_view("hangar")
	var m: Campaign.Machine = s.run.roster[0]
	var held := str(m.loadout[0])
	s._open_hardpoint(m.uid, 0)
	assert_eq(str(s._pick.get("kind", "")), "hardpoint", "the hardpoint opens in the panel")
	assert_true(s._info == null, "and nothing covers the pad")
	assert_true(_words(s._list).contains("FITTED"), "what it holds is shown")
	s._fit(m.uid, 0, "laser_carbine")
	assert_eq(str(m.loadout[0]), "laser_carbine", "the stored piece is fitted")
	assert_eq(int(s.run.components.get(held, 0)), 1, "what the hardpoint held is in the stores")
	assert_eq(str(s._pick.get("kind", "")), "hardpoint", "and the picker stays for the next")
	var fitted := m.loadout.size()
	s._fit(m.uid, 0, "")
	assert_eq(m.loadout.size(), fitted - 1, "stripped")
	assert_eq(int(s._pick["slot"]), m.loadout.size(), "the picker stands on the hardpoint left free")
	s._close_pick()
	assert_true(s._pick.is_empty(), "DONE closes it")
	assert_eq(s._squad.size(), Campaign.SQUAD, "four deploy")
	s._toggle_squad(m.uid)
	assert_false(s._squad.has(m.uid), "one benched")
	s._toggle_squad(m.uid)
	assert_eq(s._squad.back(), m.uid, "and back, last to deploy")
	s.free()


func test_the_hangar_builds_a_basic_and_sells_from_the_stores() -> void:
	var s := _past_the_first()
	var basic := str(s.run.buildable()[0])
	var price := s.run.build_price(basic)
	var owned := int(s.run.components.get(basic, 0))
	s.run.salvage = price
	s._tab = "stores"
	s._show_view("hangar")
	assert_true(has_button(s._list, "BUILD"), "the stores list the basics to build")
	s._build_piece(basic)
	assert_eq(int(s.run.components.get(basic, 0)), owned + 1, "a copy built into the stores")
	assert_eq(s.run.salvage, 0, "for its salvage")
	s._build_piece(basic)
	assert_eq(int(s.run.components.get(basic, 0)), owned + 1, "and none without it")
	assert_true(has_button(s._list, "SELL"), "a piece owned sells from the stores")
	var it := {"kind": "component", "id": basic}
	s._sell(it)
	assert_eq(int(s.run.components.get(basic, 0)), owned, "sold")
	assert_eq(s.run.salvage, s.run.sale_price(it), "for its quarter")
	s.free()


## The shelf in the stores: each standing city's pieces with BUY (economy_pass.md).
func test_the_hangar_buys_off_the_shelf() -> void:
	var s := _past_the_first()
	s.run.salvage = 100000
	s._tab = "stores"
	s._show_view("hangar")
	assert_true(has_button(s._list, "BUY"), "the shelf lists its pieces")
	var city_id := ""
	for id in s.run.shelf.keys():
		if not (s.run.shelf[id] as Array).is_empty():
			city_id = str(id)
			break
	var n := (s.run.shelf[city_id] as Array).size()
	s._buy(city_id, 0)
	assert_eq((s.run.shelf[city_id] as Array).size(), n - 1, "one bought off it")
	assert_true(s.run.salvage < 100000, "for salvage")
	s.free()


func test_the_hangar_fits_a_module_in_a_slot() -> void:
	var s := _past_the_first()
	var mid := str(s._db.modules.keys()[0])
	s.run.modules[mid] = 1
	var m: Campaign.Machine = null
	for i in range(s.run.roster.size()):
		if s.run.module_slots(s.run.roster[i]) > 0:
			m = s.run.roster[i]
			s._shown = i
			break
	assert_true(m != null, "a Frame with a module slot in the roster")
	s._show_view("hangar")
	s._open_module(m.uid, 0)
	assert_eq(str(s._pick.get("kind", "")), "module", "the slot opens in the panel")
	assert_true(_words(s._list).contains(s._db.module_name(mid).to_upper()), "listing the stores' modules")
	s._fit_module(m.uid, 0, mid)
	assert_eq(m.modules, [mid], "the module fitted")
	assert_false(s.run.modules.has(mid), "out of the stores")
	s.free()


func test_the_hangar_buys_a_frame_up_by_its_branchs_pick() -> void:
	var s := _past_the_first()
	s.run.convergence = Campaign.TIER_EVERY
	var m: Campaign.Machine = null
	for i in range(s.run.roster.size()):
		var x: Campaign.Machine = s.run.roster[i]
		if not s._db.upgrade_picks(x.chassis, x.branches).is_empty():
			m = x
			s._shown = i
			break
	assert_true(m != null, "a Frame with branches in the roster")
	s.run.salvage = s.run.upgrade_price(m.uid)
	s._show_view("hangar")
	s._open_upgrade(m.uid)
	assert_eq(str(s._pick.get("kind", "")), "upgrade", "its picks are shown in the panel")
	var pick := str(s._db.upgrade_picks(m.chassis, m.branches)[0])
	s._upgrade(m.uid, pick)
	assert_eq(m.branches, [pick], "the pick taken")
	assert_eq(s.run.machine_tier(m), 2, "a tier up")
	assert_eq(s.run.salvage, 0, "for its salvage")
	assert_true(s._pick.is_empty(), "and the picker closed")
	s.free()


## The commander's powers are the hangar's to choose: every power the engine runs, in two slots.
func test_the_hangar_changes_the_commanders_powers() -> void:
	var s := _past_the_first()
	s._tab = "command"
	s._show_view("hangar")
	var brought: Array = Commander.legal(s.run.powers, s._db)
	assert_true(_words(s._list).contains(Commander.name_of(str(brought[0]), s._db).to_upper()), "the powers brought are named")
	var other := ""
	for id in Commander.ids(s._db):
		if not brought.has(id):
			other = str(id)
			break
	assert_false(other.is_empty(), "a power not brought")
	s._open_power(0)
	assert_eq(str(s._pick.get("kind", "")), "power", "a slot opens in the panel")
	assert_true(_words(s._list).contains(Commander.name_of(other, s._db).to_upper()), "listing every power")
	s._set_power(0, other)
	assert_eq(str(s.run.powers[0]), other, "the power brought in that slot")
	assert_true(s._pick.is_empty(), "and the picker closed")
	s.free()


func test_the_capitals_sheet_shows_the_party_and_what_a_fall_takes() -> void:
	var s := _past_the_first()
	s._show_view("map")
	s._choose_front(s.run.capital().id)
	var said := _words(s._panel)
	assert_true(said.contains("THE CAPITAL"), "the capital's sheet")
	assert_true(said.contains("THE PARTY"), "names the party")
	assert_true(said.contains("EACH CITY THAT FALLS: -%d" % s.run.fall_toll()), "what each fall takes")
	assert_false(said.contains("REPAIR"), "and no repair")
	for fid in s._db.factions.keys():
		assert_true(said.contains(str(s._db.foes[str(s.run.party[fid])]["name"]).to_upper()), "each domain's hero")
	s.free()


func test_a_stand_down_asks_first_and_reports_what_it_took() -> void:
	var s := _past_the_first()
	s._show_view("map")
	var fronts := s.run.fronts()
	assert_false(fronts.is_empty(), "a front stands open")
	var left := s.run.gates_after("")
	s._ask_pass()
	assert_true(s._standing, "the question")
	assert_true(_words(s._panel).contains("STAND DOWN?"), "on the sheet")
	s._cancel_pass()
	assert_false(s._standing, "CANCEL lets it go")
	s._ask_pass()
	var fallen := s.run.convergence
	s._pass_turn()
	assert_eq(s.run.convergence, fallen + 1, "the Convergence falls")
	assert_eq(s._title.text, "STOOD DOWN", "its report")
	for id in fronts:
		assert_eq(s.run.cities[id].gate, int(left[id]), "each front bled as the sheet said")
		assert_true(_words(s._panel).contains(MissionMap.city_name(s._db, s.run.cities[id])), "and the report names it")
	s._on_primary()
	assert_eq(s._phase(), "hub", "back on the menu")
	s.free()


## What a sheet warns of and what the Convergence's fall does are one rule: a bleed that fells a
## city takes its quarter of the capital at the same fall.
func test_the_gates_forecast_is_what_the_fall_does() -> void:
	var c := Campaign.new(7)
	c.history.append({"turn": 0, "result": "withdrew"})
	var fronts := c.fronts()
	c.cities[fronts[0]].gate = Campaign.BLEED
	var left := c.gates_after(str(fronts[1]))
	assert_eq(int(left[fronts[0]]), 0, "the front left alone falls")
	assert_false(left.has(fronts[1]), "the front fought is not bled")
	assert_eq(int(left[c.capital().id]), Campaign.CAPITAL_GATE - c.fall_toll(), "and its fall takes the capital's quarter at once")
	c._end_turn(str(fronts[1]))
	assert_true(c.cities[fronts[0]].fallen, "as the fall does")
	assert_eq(c.capital().gate, Campaign.CAPITAL_GATE - c.fall_toll(), "to the same gate")


func test_the_run_keeps_each_rifts_seed_and_boss_and_its_powers_through_a_save() -> void:
	var c := Campaign.new(7)
	c.powers = ["a_power"]
	var front := str(c.fronts()[0])
	var back := SaveGame.campaign_from_dict(JSON.parse_string(JSON.stringify(SaveGame.campaign_to_dict(c))))
	assert_eq(back.front(front), c.front(front), "the sheet reads the same")
	assert_eq(back.powers, ["a_power"], "and the powers are kept")


func test_the_runs_end_shows_and_goes_back() -> void:
	var s := _past_the_first()
	s.run.state = Campaign.OVER
	s.run.won = true
	s._refresh()
	assert_eq(s._phase(), "over", "the end")
	assert_eq(s._title.text, "THE RUN IS WON", "won")
	var went := [false]
	s.back_requested.connect(func() -> void: went[0] = true)
	s._on_primary()
	assert_true(went[0], "BACK goes back")
	s.free()


## What the table and the band read off a run: a site a city, its gate as a share, the fronts
## marked, and the count as the player reads it.
func test_the_table_and_the_band_read_the_run() -> void:
	var c := Campaign.new(7)
	var sites := HoloTable.sites_of(c)
	assert_eq(sites.size(), c.cities.size(), "a site a city")
	var fronts := c.fronts()
	for site in sites:
		assert_eq(bool(site["front"]), fronts.has(str(site["id"])), "%s: a front where a battle can be fought" % site["id"])
		assert_eq(float(site["gate"]), 1.0, "every gate whole at the start")
		assert_eq((site["rift"] as Dictionary).is_empty(), c.cities[site["id"]].rift.is_empty(), "its rift where one stands open")
	var dial := HoloTable.dial_of(c)
	assert_eq(int(dial["left"]), Campaign.FINALE_AT, "the whole count")
	assert_eq(int(dial["struck"]), 0, "none struck off")
	c.history.append({"turn": 0, "result": "withdrew"})
	c._fall(c.cities[fronts[0]])
	c._end_turn("")
	dial = HoloTable.dial_of(c)
	assert_eq(int(dial["left"]), Campaign.FINALE_AT - 2, "one less for the fall of the Convergence and one for the city fallen")
	assert_eq(int(dial["struck"]), 1, "the city's struck off its end")
	var band := ConvergenceBand.new()
	band.show_run(c)
	assert_eq(band.left, c.convergence_left(), "the band counts the same")
	assert_true(band.status().contains("TIER II RIFTS OPEN IN %d" % c.next_tier_in()), "and says when the tier changes")
	band.free()


## The places themselves, built without a window: the bay for the draft, the yard behind the menu
## and the table for mission select, only the one shown drawn, the cities' plates where the table
## stands them, and a touch on a city choosing it.
func test_the_places_build_and_show_the_run() -> void:
	var s := CampaignScreen.new()
	s.setup(null, 7)
	assert_true(s._bay != null, "the draft is taken in the bay")
	assert_eq(s._placed, "bay", "shown")
	for id in Campaign.tender(s._db, 7).slice(0, Campaign.START_MACHINES):
		s._toggle_pick(str(id))
	s._on_primary()
	assert_true(s._yard != null, "the yard stands behind the menu")
	assert_eq(s._yard._frames.size(), Campaign.START_MACHINES, "the run's own Frames in it")
	var first := StagingGround.scene_of(s.run.seed_value, 0)
	assert_eq([s._yard.setting, s._yard.hour, s._yard.bustle, s._yard.view], [first["setting"], first["hour"], first["bustle"], first["view"]], "in the scene of the run's first step")
	assert_eq(s._bay.render_target_update_mode, SubViewport.UPDATE_DISABLED, "and the bay is no longer drawn")
	s._show_view("map")
	assert_true(s._map != null, "the table for mission select")
	assert_eq(s._yard.render_target_update_mode, SubViewport.UPDATE_DISABLED, "the yard at rest behind it")
	var front := str(s.run.fronts()[0])
	var at := s._map.table.screen_of(front)
	assert_true(Rect2(Vector2.ZERO, Vector2(720, 1280)).has_point(at), "a front stands on the glass")
	assert_eq(s._map.city_at(at), front, "and a touch on it is that city")
	var lines := ""
	for l in s._map._plates[front]["lines"]:
		lines += str(l[0]) + "\n"
	assert_true(lines.contains(MissionMap.city_name(s._db, s.run.cities[front])), "its plate names it")
	assert_true(lines.contains("FALLS IN"), "and says how long it holds")
	s._choose_front(front)
	_fight(s, Battle.Outcome.VICTORY)
	s._on_primary()
	_take_all(s)
	assert_eq(s._yard._frames.size(), Campaign.SQUAD, "the fourth Frame joins the yard")
	var next := StagingGround.scene_of(s.run.seed_value, s.run.turn)
	assert_true(s.run.turn > 0 and s._yard.setting == str(next["setting"]) and s._yard.hour == str(next["hour"]) and s._yard.view == str(next["view"]), "and the ground is another setting at another hour from another view, the Convergence having moved on")
	assert_ne(s._yard.setting, str(first["setting"]), "never the one before")
	s._show_view("hangar")
	assert_eq(s._placed, "bay", "the hangar is the bay")
	var m: Campaign.Machine = s.run.roster[0]
	assert_eq(s._bay_of, s._fit_key(m), "the roster's first Frame on the pad")
	s._show_frame(1)
	assert_eq(s._bay_of, s._fit_key(s.run.roster[1]), "and each of the others as it is shown")
	s.free()


## The glass as a finger meets it: a tap on a city on the table chooses its front, a tap on the
## band opens the Convergence's sheet, and in the hangar a drag over the bay turns the pad while
## a tap on a Frame's chip puts that Frame on it.
func live_test_a_finger_chooses_a_city_reads_the_band_and_turns_the_pad() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s := CampaignScreen.new()
	s.run = Campaign.new(7)
	vp.add_child(s)
	s._show_view("map")
	_lay_out(vp)
	s._cover()
	for i in range(60):   # the eye settles on its framing
		s._map.table.tick(1.0 / 30.0)
	var front := str(s.run.fronts()[1])
	var at := s._map.table.screen_of(front)
	var free := Rect2(0.0, s._head.get_global_rect().end.y, 720.0, s._panel.get_global_rect().position.y - s._head.get_global_rect().end.y)
	assert_true(free.has_point(at), "the front stands in the glass's free window (%s in %s)" % [at, free])
	_finger(vp, at, true)
	_finger(vp, at, false)
	assert_eq(s._front, front, "a tap on a city chooses its front")
	_lay_out(vp)
	var band := s._band.get_global_rect().get_center()
	_finger(vp, band, true)
	_finger(vp, band, false)
	assert_true(s._info != null, "a tap on the band opens the Convergence's sheet")
	s._close_info()
	s._show_view("hangar")
	_lay_out(vp)
	s._cover()
	var turned := s._bay._yaw
	var top := s._head.get_global_rect().end.y
	var mid := Vector2(360.0, (top + s._panel.get_global_rect().position.y) * 0.5)
	_drag(vp, mid, Vector2(140.0, 0.0))
	assert_true(absf(angle_difference(turned, s._bay._yaw)) > 0.5, "a drag over the bay turns the pad")
	_lay_out(vp)
	var chip: HudButton = null
	for b in s._fixed.find_children("*", "HudButton", true, false):
		if (b as HudButton).text == str(s._db.chassis[s.run.roster[1].chassis]["name"]).to_upper():
			chip = b
			break
	assert_true(chip != null and chip.is_visible_in_tree(), "the second Frame's chip on the glass")
	var on_chip := chip.get_global_rect().get_center()
	_finger(vp, on_chip, true)
	_finger(vp, on_chip, false)
	assert_eq(s._shown, 1, "a tap on a chip shows that Frame")
	assert_eq(s._bay_of, s._fit_key(s.run.roster[1]), "on the pad")
	vp.queue_free()

