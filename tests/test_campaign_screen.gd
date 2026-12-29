extends TestCase

## Drives the campaign's screens through their handlers and their tiles without a window: the
## draft's three picks, the menu, mission select's fronts and their sheets, the Convergence as the
## player reads it, a battle ended as the battle screen ends it and its report, the choices a win
## owes, the briefing, the hangar and a Frame's page with its bill, the other rooms, a stand-down,
## and the run's end; and, in the tree, every page laid out on a phone's glass. The battle itself is
## the battle screen's, so a battle here is opened on the run and ended by hand. The places are built
## by one test alone: every other drives a screen with no scenery.


func _screen(seed_value: int = 7) -> CampaignScreen:
	var s := CampaignScreen.new()
	s.scenery = false
	s.setup(null, seed_value)
	return s


func _drafted(seed_value: int = 7) -> CampaignScreen:
	var s := _screen(seed_value)
	for id in Campaign.draft_choices(s._db, seed_value).slice(0, Campaign.START_MACHINES):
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


## The places of a die's entries a view shows as tiles, in order.
func _die_on(node: Node) -> Array:
	return things(node).filter(func(t) -> bool: return typeof(t.tag) == TYPE_INT and t is HudTile and not (t as HudTile).mark.is_empty()).map(func(t) -> int: return t.tag)


## The name content gives a thing put up or for sale, as the screen writes it.
func _called(s: CampaignScreen, it: Dictionary) -> String:
	match str(it["kind"]):
		"chassis":
			return s._chassis_name(str(it["id"]))
		"module":
			return s._db.module_name(str(it["id"])).to_upper()
	return s._db.component_name(str(it["id"])).to_upper()


## Every Frame of the draft is a tile on the glass at once; the one tapped is said under them, its
## die with it, and TAKE and BEGIN stand at the foot.
func test_the_draft_takes_three_and_makes_the_run() -> void:
	var s := _screen()
	assert_eq(s._phase(), "draft", "the draft first")
	assert_true(s.run == null, "no run until its Frames are taken")
	assert_true(s._primary.disabled, "nothing taken: BEGIN waits")
	var offered := Campaign.draft_choices(s._db, 7)
	for i in range(offered.size()):
		var id := str(offered[i])
		assert_true(press_it(thing(s._fixed, id)), "%s is a tile to tap" % id)
		assert_true(said_on(s._callout).begins_with(s._chassis_name(id)), "%s is said under the tiles" % id)
		assert_eq(_die_on(s._callout), range(s._db.make_mech(id).die.faces.size()), "with every entry of its die")
		if i < Campaign.START_MACHINES:
			assert_true(press(s._bar, "TAKE"), "taken from the foot")
			assert_eq((thing(s._fixed, id) as HudTile).tick, "check", "and its tile says so")
			assert_true(has_button(s._bar, "TAKEN"), "TAKEN gives it back")
		else:
			assert_false(press(s._bar, "TAKE"), "never a fourth")
	assert_eq(s._picked, offered.slice(0, Campaign.START_MACHINES), "three taken, in order")
	s._on_primary()
	assert_true(s.run != null, "the run is made")
	assert_eq(s.run.held_chassis(), offered.slice(0, Campaign.START_MACHINES), "of the Frames taken")
	assert_eq(s.run.powers, Commander.defaults(s._db), "bringing content's first powers until the hangar changes them")
	assert_eq(s._phase(), "hub", "onto the menu")
	s.free()


## An entry of a die opens as a popup saying what it does, which puts itself away.
func test_a_dies_entry_opens_what_it_says() -> void:
	var s := _screen()
	var u := s._db.make_mech(str(Campaign.draft_choices(s._db, 7)[0]))
	for i in range(u.die.faces.size()):
		assert_true(press_it(thing(s._callout, i)), "entry %d is a tile to tap" % (i + 1))
		assert_true(s._info != null, "and it opens")
		var f: Face = u.die.faces[i]
		assert_true(said_on(s._info).contains(s._db.component_name(f.component).to_upper()), "naming its component")
		assert_true(said_on(s._info).contains("ENTRY %s" % Hud.roman(i + 1)), "and its place")
		s._info.close()
		assert_true(s._info == null, "closed, it is gone")
	s.free()


func test_the_menu_has_five_rooms_and_back_leads_out_of_each() -> void:
	var s := _drafted()
	assert_eq(s._primary.text, "MISSION", "the mission is the menu's own button")
	assert_true(s._band.visible, "under the Convergence")
	assert_false(s._bar.back.visible, "the menu has no BACK of its own")
	for word in ["HANGAR", "INTEL", "ENGINEERING", "PROCUREMENT"]:
		assert_true(press(s._panel, word), "the menu offers %s" % word)
		assert_eq(s._phase(), word.to_lower(), "the room opens")
		assert_true(s._bar.back.visible, "with its BACK")
		assert_true(press(s._bar, "BACK"), "to press")
		assert_eq(s._phase(), "hub", "which is the menu")
	s._on_primary()
	assert_eq(s._phase(), "map", "MISSION is mission select")
	s._on_back()
	assert_eq(s._phase(), "hub", "and its BACK the menu")
	for view in ["inventory", "basics"]:
		s._show_view("hangar")
		assert_true(press(s._panel, view.to_upper()), "the hangar offers its %s" % view)
		assert_eq(s._phase(), view, "which opens")
		assert_false(has_button(s._panel, "BUILD") or has_button(s._panel, "FIT"), "the hangar's lists never build or fit: a Frame's hardpoint does")
		s._on_back()
		assert_eq(s._phase(), "hangar", "and BACK is the hangar")
	var went := [false]
	s.back_requested.connect(func() -> void: went[0] = true)
	s._open_menu()
	s._menu.quit_requested.emit()
	assert_true(went[0], "and the MENU's QUIT leaves the run, saved")
	s.free()


## INTEL is four tabs: the party, the run, and the codex's Frames and its Sprites, a domain at a time.
func test_intel_reads_the_party_the_run_and_the_codex() -> void:
	var s := _drafted()
	s._show_view("intel")
	for fid in s._db.factions.keys():
		assert_true(said_on(s._list).contains(s._foe_name(str(s.run.party[fid]))), "the party names %s's hero" % fid)
	assert_true(press(s._fixed, "THE RUN"), "a tab for the run")
	var said := said_on(s._list)
	assert_true(said.contains("BATTLES\n0\n") and said.contains("ANATHEMA"), "its battles and Anathema")
	assert_true(press(s._fixed, "FRAMES"), "a tab for the Frames")
	var fielded: Array = s._db.chassis.keys().filter(func(id) -> bool: return str(s._db.chassis[id].get("status", "")) != "planned")
	assert_eq(things(s._list).size(), fielded.size(), "a tile a Frame, a planned draft left out")
	assert_true(press_it(thing(s._list, str(fielded[0]))) and s._codex.is_open(), "each opening its codex")
	s._codex.close()
	assert_true(press(s._fixed, "SPRITES"), "a tab for the Sprites")
	for fid in s._db.factions.keys():
		assert_true(press(s._fixed, s._domain_name(str(fid))), "a tab for %s" % fid)
		var here: Array = s._db.foes.keys().filter(func(id) -> bool: return str(s._db.foes[id].get("faction", "")) == str(fid))
		assert_eq(things(s._list).map(func(t) -> String: return str(t.tag)), here, "its Sprites, a tile each")
	s.free()


## THE RUN counts what the battles paid whole, the performance bonus with the take, and Anathema in
## pips, as a fight's summary does.
func test_intel_counts_the_bonus_and_anathema_in_pips() -> void:
	var s := _past_the_first()
	s.run.history[0]["salvage"] = 90
	s.run.history[0]["bonus"] = 100
	s.run.anathema = {str(s._db.factions.keys()[0]): 350}
	s._show_view("intel")
	assert_true(press(s._fixed, "THE RUN"), "the run's tab")
	var said := said_on(s._list)
	assert_true(said.contains("SALVAGE EARNED\n190\n"), "both of a battle's payments")
	assert_true(said.contains("\n3.5\n"), "three and a half pips")
	s.free()


func test_the_first_battle_is_a_choice_of_front_with_no_stand_down() -> void:
	var s := _drafted()
	s._show_view("map")
	assert_true(s.run.fronts().size() > 1, "more than one front open")
	assert_eq(s._front, "", "none chosen for the player")
	assert_false(s._primary.visible, "no battle until one is")
	assert_false(press(s._bar, "STAND DOWN"), "and no stand-down before the first battle")
	var front := str(s.run.fronts()[1])
	s._choose_front(front)
	assert_eq(s._front, front, "a front chosen")
	assert_true(s._primary.visible and not s._primary.disabled, "its battle is open")
	assert_eq(s._primary.text, "BRIEFING", "by its briefing")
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
	var said := said_on(s._panel)
	assert_true(said.contains(BattleMap.shape_name(str(f["ground"])).to_upper()), "its ground")
	assert_true(thing(s._panel, str(f["boss"])) != null and said.contains(s._foe_name(str(f["boss"]))), "its boss")
	assert_true(said.contains("TIER I"), "its tier")
	assert_false((f["offer"] as Array).is_empty(), "its maker puts something up")
	for it in f["offer"]:
		assert_true(thing(s._panel, str(it["id"])) != null and said.contains(s._chassis_name(str(it["id"]))), "and the sheet shows each Frame of it")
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
		for it in f["offer"]:
			assert_true(said_on(s._panel).contains(_called(s, it)), "%s names %s" % [id, _called(s, it)])
			assert_true(press_it(thing(s._panel, str(it["id"]))), "a tile to tap")
			assert_true(s._codex.is_open() if str(it["kind"]) == "chassis" else s._info != null and said_on(s._info).contains(_called(s, it)), "saying what %s is" % _called(s, it))
			s._codex.close()
			s._close_info()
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
	var words := said_on(s)
	assert_true(words.contains("%s'S BOSSES BEATEN 1/%d" % [name, Campaign.FINAL_AFTER]), "the domain's bosses beaten, of those that set its final")
	assert_false(words.contains("A WIN SETS ITS FINAL"), "not yet the win that sets it")
	s.run.bosses_beaten[lead] = Campaign.FINAL_AFTER - 1
	s._refresh()
	assert_true(said_on(s).contains("A WIN SETS ITS FINAL"), "the win that sets the final says so")
	s.run.cities[id].rift["final"] = true
	s._refresh()
	assert_true(said_on(s).contains("A WIN BEATS %s" % name), "a final's win beats the domain")
	s.free()


## The player's clock is the Convergence, counted down, and no word on any view says "turn".
func test_the_convergence_counts_down_and_no_word_says_turn() -> void:
	var s := _drafted()
	var word := RegEx.new()
	word.compile("(?i)\\bturns?\\b")
	var said := said_on(s) + s._band.status()
	assert_eq(s._band.left, Campaign.FINALE_AT, "the whole count at a run's start")
	s._show_view("map")
	s._choose_front(str(s.run.fronts()[0]))
	said += said_on(s) + s._band.status()
	_fight(s, Battle.Outcome.VICTORY)
	said += said_on(s) + s._band.status()
	assert_eq(s._band.left, Campaign.FINALE_AT - 1, "one less for the battle fought")
	assert_true(said_on(s._panel).contains("THE CONVERGENCE FALLS TO %d" % (Campaign.FINALE_AT - 1)), "and the report says so")
	s._on_primary()
	said += said_on(s)
	_take_all(s)
	s._show_view("hangar")
	said += said_on(s)
	s._show_view("map")
	s._ask_pass()
	said += said_on(s)
	s._pass_turn()
	said += said_on(s) + s._band.status()
	assert_eq(s._band.left, Campaign.FINALE_AT - 2, "and one less for a stand-down")
	s._explain_convergence()
	said += said_on(s)
	assert_true(word.search(said) == null, "no view says turn")
	s.free()


func test_the_band_opens_the_convergences_sheet() -> void:
	var s := _drafted()
	s._explain_convergence()
	assert_true(s._info != null, "the sheet opens")
	assert_true(said_on(s._info).contains("counts down to the finale"), "saying what it is")
	assert_true(said_on(s._info).contains("ITS TIERS"), "and where its tiers change")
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
	var said := said_on(s._panel)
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


## Everything a maker puts up stands on the glass at once, a tile each, and a Frame chosen shows
## its die under the tiles.
func test_an_offer_shows_every_choice_at_once() -> void:
	var s := _past_the_first()
	var maker := str(s._db.city_makers()[0])
	var choices: Array = Campaign.offer_of(s._db, maker, 2, s.run.held_chassis(), RandomNumberGenerator.new())
	assert_true(choices.size() > 1, "a maker with more than one thing to put up")
	s.run.rewards = [{"kind": "offer", "maker": maker, "choices": choices}]
	s._refresh()
	var words := said_on(s._panel)
	for it in choices:
		assert_true(words.contains(_called(s, it)), "%s is on the glass before anything is chosen" % _called(s, it))
	assert_eq(_die_on(s._callout), [], "and no die until a Frame is")
	for i in range(choices.size()):
		assert_true(press_it(thing(s._fixed, str(choices[i]["id"]))), "a tile to tap")
		assert_eq(s._choice, i, "which chooses it")
		assert_true(said_on(s._callout).begins_with(_called(s, choices[i])), "said under the tiles")
		var die := range(s._db.make_mech(str(choices[i]["id"])).die.faces.size()) if str(choices[i]["kind"]) == "chassis" else []
		assert_eq(_die_on(s._callout), die, "a Frame with its die")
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
	var said := said_on(s._panel)
	assert_eq(s._title.text, "THE CITY FALLS", "a wipe fells the city")
	assert_true(said.contains("EVERY FRAME WRECKED"), "the wipe")
	assert_true(said.contains("THE CAPITAL'S GATE -%d" % s.run.fall_toll()), "and its toll on the capital")
	assert_true(said.contains("ARRIVES FROM THE DRAFT"), "the Frame left in the draft comes unasked")
	s._on_primary()
	assert_eq(s._phase(), "hub", "no choice is owed for a battle not won")
	assert_true(said_on(s._panel).contains("%d IN THE SHOP" % s.run.roster.filter(func(m) -> bool: return m.shop > 0).size()), "the menu counts the wrecks")
	var wreck: Campaign.Machine = s.run.roster[0]
	var price := s.run.rush_price(wreck.uid)
	s._open_frame(wreck.uid)
	assert_eq(s._squad.size(), 1, "the one Frame ready deploys")
	assert_true(said_on(s._panel).contains("WRECKED: IN THE SHOP"), "the wreck's page says so")
	assert_false(has_button(s._panel, "UPGRADE"), "and nothing on it can be changed")
	assert_true(press_it(thing(s._list, 0)) and s._pick.is_empty() and s._info != null, "its die is read alone")
	assert_false(s._primary.visible, "so it has nothing to save")
	assert_true(press(s._bar, "RUSH"), "its rush is at its foot")
	assert_true(said_on(s._bar).contains("%d SALVAGE" % price) and s.run.salvage == Campaign.START_SALVAGE, "with its price, asked first")
	assert_true(press(s._info, "RUSH"), "in a popup")
	assert_eq(wreck.shop, 0, "a rush brings one out")
	assert_eq(s.run.salvage, Campaign.START_SALVAGE - price, "for its salvage")
	assert_false(s._dirty(), "spent at once, never on a bill")
	assert_true(has_button(s._panel, "UPGRADE") and s._primary.visible, "and its page opens to change")
	s.free()


## A basic the hangar builds, and the run's salvage set to `copies` of it.
func _basic_for(s: CampaignScreen, copies: int) -> String:
	for cid in s.run.buildable():
		s.run.salvage = s.run.build_price(str(cid)) * copies
		return str(cid)
	return ""


## The hangar's floor is the roster in tiles, and a Frame opened is a mechlab: a hardpoint's pieces are
## chosen in the bay's panel, under the Frame, and the picker stays open from one fit to the next.
func test_a_frames_page_refits_in_its_panel() -> void:
	var s := _past_the_first()
	var m: Campaign.Machine = s.run.roster[0]
	var held := str(m.loadout[0])
	var spare := ""
	for cid in s.run.buildable():
		if str(cid) != held:
			spare = str(cid)
			break
	s.run.components[spare] = int(s.run.components.get(spare, 0)) + 1
	s._show_view("hangar")
	for x in s.run.roster:
		assert_true(thing(s._list, x.uid) != null, "the floor shows every Frame")
	assert_true(press_it(thing(s._list, s.run.roster[1].uid)), "one tapped")
	assert_true(s._phase() == "hangar" and said_on(s._callout).contains(s._chassis_name(s.run.roster[1].chassis)), "is said under the tiles")
	assert_true(press_it(thing(s._list, s.run.roster[1].uid)) and s._phase() == "frame", "and tapped again opens")
	s._on_back()
	assert_true(press_it(thing(s._list, m.uid)) and press(s._bar, "OPEN"), "as OPEN does")
	assert_eq(s._phase(), "frame", "a Frame's page")
	assert_eq(s._open_uid, m.uid, "its own")
	assert_true(press(s._panel, "STATS") and said_on(s._callout).contains("HULL"), "its stats unfold")
	var fixed: int = s._db.chassis[m.chassis].get("fixed", []).size()
	assert_eq(_die_on(s._list), range(s.run.make_unit(m).die.faces.size()), "its die, a tile an entry")
	if fixed > 0:
		assert_true(press_it(thing(s._list, 0)) and s._pick.is_empty() and s._info != null, "an Integrated entry is read")
	assert_true(press_it(thing(s._list, fixed)), "a hardpoint's opens")
	assert_eq(str(s._pick.get("kind", "")), "hardpoint", "in the panel")
	assert_true(s._info == null, "and nothing covers the pad")
	var card := thing(s._fixed, "fitted") as HudCard
	assert_true(card != null and card.title == s._db.component_name(held).to_upper() and card.note.contains("FITTED"), "what it holds stands over the lists")
	assert_true(has_button(s._fixed, "INVENTORY") and has_button(s._fixed, "OTHER FRAMES") and has_button(s._fixed, "BUILD") and has_button(s._fixed, "SHOP"), "a tab each for the stores, the other Frames' pieces, the basics and the shops")
	assert_eq(str(s._pick["tab"]), "inventory", "open on the first tab with anything in it")
	assert_eq(things(s._list).map(func(t) -> String: return str(t.tag)), s._stored().map(func(id) -> String: return str(id)), "one list at a time")
	assert_true(s._primary.text == "FIT" and s._primary.disabled, "FIT waits for a piece")
	assert_true(press(s._fixed, "OTHER FRAMES") and s._primary.text == "TAKE", "a tab tapped shows its own")
	assert_true(press(s._fixed, "INVENTORY"), "and back")
	var stored := int(s.run.components.get(held, 0))
	assert_true(press_it(thing(s._list, spare)), "a piece tapped")
	assert_true((thing(s._list, spare) as HudTile).chosen and said_on(s._callout).contains(s._db.component_name(spare).to_upper()), "is lit, and said under the tiles")
	assert_eq(str(m.loadout[0]), held, "and nothing is fitted by reading it")
	assert_true(press(s._bar, "FIT"), "FIT puts it on")
	assert_eq(str(m.loadout[0]), spare, "the stored piece is fitted")
	assert_eq(int(s.run.components.get(held, 0)), stored + 1, "what the hardpoint held is in the stores")
	assert_eq(str(s._pick.get("kind", "")), "hardpoint", "and the picker stays for the next")
	var fitted := m.loadout.size()
	assert_true(press(s._bar, "STRIP"), "STRIP takes it off")
	assert_eq(m.loadout.size(), fitted - 1, "stripped")
	assert_eq(int(s._pick["slot"]), m.loadout.size(), "the picker stands on the hardpoint left free")
	assert_false(has_button(s._bar, "STRIP"), "with nothing on it to strip")
	s._on_back()
	assert_true(s._pick.is_empty() and s._phase() == "frame", "BACK is the Frame's page")
	s.free()


## Nothing is spent until SAVE: the page keeps a bill, BACK asks, DISCARD puts the run back.
func test_a_frames_page_keeps_a_bill_until_it_is_saved() -> void:
	var s := _past_the_first()
	var basic := _basic_for(s, 2)
	assert_false(basic.is_empty(), "a basic the hangar builds")
	var price := s.run.build_price(basic)
	var m: Campaign.Machine = s.run.roster[0]
	var was := m.loadout.duplicate()
	var owned := s.run.components.duplicate()
	var spent := s.run.ledger.duplicate()
	s._open_frame(m.uid)
	assert_false(s._dirty(), "nothing changed on opening")
	assert_true(s._primary.text == "SAVE" and s._primary.disabled, "so nothing to save")
	s._on_back()
	assert_eq(s._phase(), "hangar", "and BACK leaves unasked")
	s._open_frame(m.uid)
	s._open_hardpoint(m.uid, 0)
	assert_true(press(s._fixed, "BUILD"), "the basics' tab")
	assert_eq(things(s._list).size(), s._basics().size(), "a tile a basic")
	assert_true(press_it(thing(s._list, basic)), "one tapped")
	assert_true(s._primary.text == "BUILD" and s._primary.under == "%d SALVAGE" % price, "BUILD says its price")
	s._on_primary()
	assert_eq(str(m.loadout[0]), basic, "built and fitted in one press")
	assert_eq(s._bill(), price, "on the bill")
	s._on_back()
	assert_true(s._dirty() and not s._primary.disabled, "to be saved")
	assert_eq(s._primary.under, "%d SALVAGE" % price, "SAVE saying what it spends")
	s._fit(m.uid, 0, str(was[0]))
	assert_eq(s._bill(), 0, "a basic built and taken off again drops off the bill")
	assert_eq(s.run.components.hash(), owned.hash(), "and out of the stores")
	assert_eq(s.run.ledger.hash(), spent.hash(), "and off the purse's ledger")
	s._build_into(m.uid, 0, basic)
	s._on_back()
	assert_eq(s._phase(), "frame", "BACK with changes stays")
	assert_true(s._info != null and has_button(s._info, "DISCARD") and has_button(s._info, "SAVE"), "and asks")
	s._info.close()
	assert_true(s._phase() == "frame" and not s._asking and s._dirty(), "put away, the page stands as it was")
	s._on_back()
	assert_true(press(s._info, "DISCARD"), "asked again")
	assert_eq(s._phase(), "hangar", "DISCARD leaves")
	assert_eq(m.loadout, was, "the Frame as it was")
	assert_eq(s.run.salvage, price * 2, "and the purse")
	assert_eq(s.run.ledger.hash(), spent.hash(), "and its ledger")
	s._open_frame(m.uid)
	s._build_into(m.uid, 0, basic)
	s._on_primary()
	assert_eq(s._phase(), "hangar", "SAVE leaves")
	assert_eq(str(m.loadout[0]), basic, "the piece kept")
	assert_eq(s.run.salvage, price, "and paid for")
	s.free()


## The inventory sells at once, never on a bill: a piece, a module and a Frame (economy_pass.md); a
## Frame asks first, since it goes for good.
func test_the_inventory_sells_from_the_stores() -> void:
	var s := _past_the_first()
	var basic := str(s.run.buildable()[0])
	s.run.components[basic] = int(s.run.components.get(basic, 0)) + 1
	var owned := int(s.run.components[basic])
	s.run.salvage = 0
	s._show_view("inventory")
	assert_true(s._primary.text == "SELL" and s._primary.disabled, "SELL waits for a piece")
	assert_eq((thing(s._list, basic) as HudTile).count, "×%d" % owned, "a tile a piece, and how many")
	var it := {"kind": "component", "id": basic}
	assert_true(press_it(thing(s._list, basic)), "one tapped")
	assert_true(said_on(s._callout).contains(_called(s, it)) and s._primary.under == "+%d SALVAGE" % s.run.sale_price(it), "is said, with what it sells for")
	s._on_primary()
	assert_eq(int(s.run.components.get(basic, 0)), owned - 1, "sold")
	assert_eq(s.run.salvage, s.run.sale_price(it), "for its quarter")
	var frames := s.run.roster.size()
	var m: Campaign.Machine = s.run.roster.back()
	var fetch := s.run.sale_price_machine(m.uid)
	assert_true(press(s._fixed, "FRAMES") and press_it(thing(s._list, str(m.uid))), "a Frame of the roster")
	s._on_primary()
	assert_eq(s.run.roster.size(), frames, "asks first")
	assert_true(press(s._info, "SELL"), "in a popup")
	assert_eq(s.run.roster.size(), frames - 1, "a Frame sold off the roster")
	assert_eq(s.run.salvage, s.run.sale_price(it) + fetch, "for its price")
	assert_false(s._squad.has(m.uid), "and out of the squad")
	while s.run.roster.size() > 1:
		s._sell_machine(s.run.roster.back().uid)
	assert_true(press_it(thing(s._list, str(s.run.roster[0].uid))) and s._primary.disabled, "the last is never sold")
	s.free()


## Procurement: the showroom, and every standing city's shelf under it in tiles, with BUY (economy_pass.md).
func test_procurement_buys_off_the_shelf() -> void:
	var s := _past_the_first()
	s.run.salvage = 100000
	s._show_view("procurement")
	var first := s._item
	assert_false(first.is_empty(), "the first item is chosen as the shop opens")
	assert_true((thing(s._list, first) as HudTile).chosen, "its tile lit")
	var kind := first.get_slice("|", 1)
	assert_true(said_on(s._callout).contains(_called(s, {"kind": kind, "id": first.get_slice("|", 2)})), "and said under the tiles")
	assert_eq(things(s._list).size(), s._items_now().filter(func(w) -> bool: return str(w["kind"]) == kind).size(), "with the rest of its kind to look at")
	var at := s._item_at(first)
	var city_id := str(at[0])
	var n := (s.run.shelf[city_id] as Array).size()
	assert_eq(s._primary.text, "BUY", "BUY takes the one chosen")
	assert_eq(s._primary.under, "%d SALVAGE" % s.run.shelf_price(s.run.shelf[city_id][int(at[1])]), "at its price")
	s._on_primary()
	assert_eq((s.run.shelf[city_id] as Array).size(), n - 1, "one bought off it")
	assert_true(s.run.salvage < 100000, "for salvage")
	assert_true(s._item_at(first).is_empty(), "the item bought is gone from the shelf")
	assert_true(s._item != first, "and another is chosen")
	assert_true(s._shelf_items.any(func(w) -> bool: return str(w["key"]) == first), "the room's layout keeps its place, sold")
	s.free()


func test_procurement_views_a_item_and_refuses_what_the_purse_cannot_take() -> void:
	var s := _past_the_first()
	s.run.salvage = 100000
	s._show_view("procurement")
	var items := s._items_now()
	assert_true(items.size() >= 2, "a shelf with something to choose between")
	var last: Dictionary = items[items.size() - 1]
	var other := str(last["key"])
	assert_true(press(s._fixed, str({"chassis": "FRAMES", "component": "COMPONENTS", "module": "MODULES"}[str(last["kind"])])), "its kind's tab")
	assert_true(press_it(thing(s._list, other)), "a tile to tap")
	assert_eq(s._item, other, "which chooses it")
	assert_false(s._primary.disabled, "and the purse takes it")
	s.run.salvage = 0
	s._refresh()
	assert_eq(s._item, other, "still chosen")
	assert_true((thing(s._list, other) as HudTile).dim and s._primary.disabled, "but BUY is refused with the salvage short")
	var before := (s.run.shelf[str(s._item_at(other)[0])] as Array).size()
	s._on_primary()
	assert_eq((s.run.shelf[str(s._item_at(other)[0])] as Array).size(), before, "and nothing is taken")
	s._show_item(str(items[0]["key"]))
	assert_true(s._item == str(items[0]["key"]) and (thing(s._list, s._item) as HudTile).chosen, "an item tapped in the room lights its tile, on its own tab")
	s.free()


func test_a_piece_is_taken_off_another_frame() -> void:
	var s := _past_the_first()
	var m: Campaign.Machine = s.run.roster[0]
	var other: Campaign.Machine = s.run.roster[1]
	var cid := str(other.loadout[0])
	var worn := other.loadout.size()
	s._open_frame(m.uid)
	s._open_hardpoint(m.uid, m.loadout.size())
	assert_true((thing(s._fixed, "fitted") as HudTile).socket, "a free hardpoint, an empty socket")
	assert_true(press(s._fixed, "OTHER FRAMES"), "the other Frames' pieces are offered")
	assert_eq((thing(s._list, "%d:0" % other.uid) as HudTile).foot, s._chassis_name(other.chassis), "each saying whose it is")
	s._pick["slot"] = 0
	assert_true(press_it(thing(s._list, "%d:0" % other.uid)) and press(s._bar, "TAKE"), "one taken")
	assert_eq(other.loadout.size(), worn - 1, "off the other Frame")
	assert_eq(str(m.loadout[0]), cid, "onto this one")
	assert_true(s._dirty(), "and both wait on SAVE")
	s._discard_frame()
	assert_eq(other.loadout.size(), worn, "DISCARD gives it back")
	s.free()


func test_a_frames_page_fits_a_module_in_a_slot() -> void:
	var s := _past_the_first()
	var mid := str(s._db.modules.keys()[0])
	s.run.modules[mid] = 1
	var m: Campaign.Machine = null
	for x in s.run.roster:
		if s.run.module_slots(x) > 0:
			m = x
			break
	assert_true(m != null, "a Frame with a module slot in the roster")
	s._open_frame(m.uid)
	assert_true((thing(s._list, "module:0") as HudTile).socket, "an empty slot, a socket under its die")
	assert_true(press_it(thing(s._list, "module:0")), "to tap")
	assert_eq(str(s._pick.get("kind", "")), "module", "the slot opens in the panel")
	assert_true(press_it(thing(s._list, mid)), "the stores' modules, a tile each")
	assert_true(said_on(s._callout).contains(s._db.module_name(mid).to_upper()), "said under them")
	assert_true(press(s._bar, "FIT"), "and fitted")
	assert_eq(m.modules, [mid], "the module fitted")
	assert_false(s.run.modules.has(mid), "out of the stores")
	s._on_back()
	assert_eq((thing(s._list, "module:0") as HudTile).title, s._db.module_name(mid).to_upper(), "and its slot names it")
	s.free()


func test_a_frames_page_buys_it_up_by_its_branchs_pick_and_undoes_it() -> void:
	var s := _past_the_first()
	s.run.convergence = Campaign.TIER_EVERY
	var m: Campaign.Machine = null
	for x in s.run.roster:
		if not s._db.upgrade_picks(x.chassis, x.branches).is_empty():
			m = x
			break
	assert_true(m != null, "a Frame with branches in the roster")
	s.run.salvage = s.run.upgrade_price(m.uid)
	var price := s.run.upgrade_price(m.uid)
	var spent := s.run.ledger.duplicate()
	s._open_frame(m.uid)
	assert_true(press(s._panel, "UPGRADE") and s._info != null, "its upgrade opens in a popup")
	var picks: Array = s._db.upgrade_picks(m.chassis, m.branches)
	assert_eq(things(s._info).map(func(c) -> String: return str(c.tag)), picks.map(func(p) -> String: return str(p)), "a card a pick")
	var pick := str(picks[0])
	assert_true(picks.size() == 1 or not press(s._info, "UPGRADE"), "UPGRADE waits for one")
	assert_true(press_it(thing(s._info, pick)) and (thing(s._info, pick) as HudCard).chosen, "one chosen")
	assert_true(said_on(s._info.acts).contains("%d SALVAGE" % price), "at its price")
	assert_true(press(s._info, "UPGRADE"), "and bought")
	assert_eq(m.branches, [pick], "the pick taken")
	assert_eq(s.run.machine_tier(m), 2, "a tier up")
	assert_eq(s._bill(), price, "on the bill")
	assert_true(s._info == null, "and the popup gone")
	assert_true(press(s._panel, "UPGRADE") and press(s._info, "UNDO"), "opened again, it can be undone before the save")
	assert_eq(s.run.machine_tier(m), 1, "the tier given back")
	assert_eq(m.branches, [], "with its pick")
	assert_false(s._dirty(), "and the bill clear")
	assert_eq(s.run.salvage, price, "the salvage back")
	assert_eq(s.run.ledger.hash(), spent.hash(), "and off the purse's ledger")
	s.free()


## The squad and the commander's powers are the briefing's to choose, and DEPLOY is there.
func test_the_briefing_picks_the_squad_and_the_powers_and_deploys() -> void:
	var s := _past_the_first()
	s._show_view("map")
	var front := str(s.run.fronts()[0])
	s._choose_front(front)
	s._on_primary()
	assert_eq(s._phase(), "brief", "a front's briefing")
	assert_eq(s._primary.text, "DEPLOY", "with DEPLOY")
	var said := said_on(s._list)
	assert_true(said.contains("THE SQUAD") and said.contains("THE COMMANDER'S POWERS"), "the squad and the powers")
	assert_true(press(s._panel, "INTEL ON THE RIFT") and said_on(s._info).contains(s._foe_name(str(s.run.front(front)["boss"]))), "the front's sheet is read in a popup")
	s._info.close()
	var m: Campaign.Machine = s.run.roster[0]
	assert_eq(s._squad.size(), Campaign.SQUAD, "four deploy")
	for uid in s._squad:
		assert_eq((thing(s._list, uid) as HudTile).tick, Hud.roman(s._squad.find(uid) + 1), "each tile saying where it stands in the squad")
	assert_true(press_it(thing(s._list, m.uid)), "a Frame tapped")
	assert_false(s._squad.has(m.uid), "is benched")
	assert_eq((thing(s._list, m.uid) as HudTile).foot, "BENCHED", "and says so")
	assert_true(press_it(thing(s._list, m.uid)), "tapped again")
	assert_eq(s._squad.back(), m.uid, "it is back, last to deploy")
	var brought: Array = Commander.legal(s.run.powers, s._db)
	assert_true(said.contains(Commander.name_of(str(brought[0]), s._db).to_upper()), "the powers brought are named")
	var other := ""
	for id in Commander.ids(s._db):
		if not brought.has(id):
			other = str(id)
			break
	assert_false(other.is_empty(), "a power not brought")
	assert_true(press_it(thing(s._list, "power:0")) and s._info != null, "a slot opens in a popup")
	assert_eq(things(s._info).size(), Commander.ids(s._db).size(), "a card a power")
	assert_true((thing(s._info, str(brought[0])) as HudCard).chosen, "the one brought lit")
	assert_true(press_it(thing(s._info, other)), "another tapped")
	assert_eq(str(s.run.powers[0]), other, "is brought in that slot")
	assert_true(s._info == null, "and the popup gone")
	m.shop = 1
	s._refresh()
	assert_true(press_it(thing(s._list, m.uid)) and s._info != null and has_button(s._info, "RUSH"), "a wreck's tile asks to rush it")
	assert_false(s._squad.has(m.uid), "and never deploys it")
	s._info.close()
	m.shop = 0
	s._on_back()
	assert_eq(s._phase(), "map", "BACK is mission select")
	s.free()


func test_the_capitals_sheet_shows_the_party_and_what_a_fall_takes() -> void:
	var s := _past_the_first()
	s._show_view("map")
	s._choose_front(s.run.capital().id)
	var said := said_on(s._panel)
	assert_true(said.contains("THE CAPITAL"), "the capital's sheet")
	assert_true(said.contains("THE PARTY"), "names the party")
	assert_true(said.contains("EACH CITY THAT FALLS: -%d" % s.run.fall_toll()), "what each fall takes")
	assert_false(said.contains("REPAIR"), "and no repair")
	for fid in s._db.factions.keys():
		assert_true(said.contains(str(s._db.foes[str(s.run.party[fid])]["name"]).to_upper()), "each domain's hero")
	s.free()


## A damaged city with no rift open offers REPAIR with its price on its sheet, and the tap mends it.
func test_a_city_with_no_rift_offers_its_repair() -> void:
	var s := _past_the_first()
	s._show_view("map")
	var quiet := ""
	for id in s.run.cities:
		var c: Campaign.City = s.run.cities[id]
		if not c.capital and not c.fallen and c.rift.is_empty():
			quiet = str(id)
			break
	if quiet.is_empty():
		quiet = str(s.run.fronts()[0])
		s.run.cities[quiet].rift = {}
	s._choose_front(quiet)
	assert_false(has_button(s._bar, "REPAIR"), "a whole gate offers none")
	s.run.cities[quiet].gate = Campaign.CITY_GATE - 80
	s.run.salvage = 500
	s._refresh()
	assert_true(said_on(s._panel).contains("GATE %d/%d" % [Campaign.CITY_GATE - 80, Campaign.CITY_GATE]), "with the gate as it stands")
	assert_true(s._primary.text == "REPAIR" and s._primary.under == "%d SALVAGE" % s.run.repair_price(quiet), "a damaged one offers it, its price on the button")
	s._on_primary()
	assert_eq(s.run.cities[quiet].gate, Campaign.CITY_GATE, "the tap mends it")
	assert_eq(s.run.salvage, 500 - 80 * Campaign.REPAIR_PER_POINT, "for its price")
	assert_false(has_button(s._bar, "REPAIR"), "and the offer is gone")
	s.free()


## The forfeit is the capital's alone: with the finale due, every Frame in the shop and no rush to
## be paid, REPAIR on a quiet city still mends that city, and only the capital's sheet gives the run up.
func test_a_repair_never_gives_the_capital_up() -> void:
	var s := _past_the_first()
	s.run.convergence = Campaign.FINALE_AT
	s.run._open_rifts()
	var quiet := ""
	for id in s.run.cities:
		var c: Campaign.City = s.run.cities[id]
		if not c.capital and not c.fallen:
			quiet = str(id)
			c.rift = {}
			c.gate = c.gate_max - 50
			break
	for m in s.run.roster:
		m.shop = 1
	s.run.salvage = 100
	assert_true(s.run.finale_due() and not s.run.can_rush_any(), "nobody to field the finale with")
	s._show_view("map")
	s._choose_front(quiet)
	assert_eq(s._primary.text, "REPAIR", "a quiet city's sheet offers its repair")
	s._on_primary()
	assert_eq([s.run.state, s.run.cities[quiet].gate], [Campaign.PICK, Campaign.CITY_GATE], "the city is mended, and the run stands")
	s._choose_front(s.run.capital().id)
	assert_eq(s._primary.text, "FORFEIT", "the capital's offers the forfeit")
	s._on_primary()
	assert_true(s.run.state == Campaign.OVER and s.run.capital().fallen, "and gives it up")
	assert_true(s._phase() == "report" and not s._band.visible, "the run's last report shows no count: there is nothing left to count to")
	s.free()


## The finale is fought for the capital: lost or conceded, its report says the capital falls, never a
## city's fall and its toll on a gate that has gone.
func test_a_finale_lost_reports_the_capital_fallen_and_no_toll() -> void:
	for outcome in [Battle.Outcome.GATE_FALLEN, Battle.Outcome.WITHDRAWN]:
		var s := _past_the_first()
		s.run.convergence = Campaign.FINALE_AT - 1
		s.run.pass_turn()
		assert_eq(s.run.fronts(), [s.run.capital().id], "the finale is due")
		s._choose_front(s.run.capital().id)
		_fight(s, outcome)
		var said := said_on(s._panel)
		var conceded: bool = outcome == Battle.Outcome.WITHDRAWN
		assert_eq(s._title.text, "WITHDRAWN. THE CAPITAL FALLS" if conceded else "THE CAPITAL FALLS", "the title")
		assert_false(said.contains("THE CITY") or said.contains("GATE -"), "no city's fall, and no toll: %s" % said)
		assert_false(said.contains("THE BATTLE"), "nor a heading with nothing under it")
		s._on_primary()
		assert_eq(s._title.text, "THE RUN IS LOST", "and the run is over")
		s.free()


## Once the finale is due no turn is left to bleed a city, so no plate says when one falls.
func test_no_city_is_said_to_fall_once_the_finale_is_due() -> void:
	var c := Campaign.new(7)
	c.history.append({"turn": 0, "result": "withdrew"})
	var open := c.fronts()
	var map := MissionMap.new()
	map.setup(ContentDB.load_default(), Vector2(720, 1280))
	map.show_run(c, str(open[0]))
	assert_true(_plate(map, str(open[1])).contains("FALLS IN") and _plate(map, str(open[1])).contains("THEN"), "a front left alone says both: %s" % _plate(map, str(open[1])))
	c.convergence = Campaign.FINALE_AT - 1
	c.pass_turn()
	assert_eq(c.fronts(), [c.capital().id], "the finale is due")
	map.show_run(c, c.capital().id)
	for id in open:
		assert_false(_plate(map, str(id)).contains("FALLS") or _plate(map, str(id)).contains("THEN"), "neither with the finale due: %s" % _plate(map, str(id)))
	map.free()


func _plate(map: MissionMap, id: String) -> String:
	return " | ".join((map._plates[id]["lines"] as Array).map(func(l) -> String: return str(l[0])))


func test_a_stand_down_asks_first_and_reports_what_it_took() -> void:
	var s := _past_the_first()
	s._show_view("map")
	var fronts := s.run.fronts()
	assert_false(fronts.is_empty(), "a front stands open")
	var left := s.run.gates_after("")
	assert_true(press(s._bar, "STAND DOWN") and s._standing, "the question")
	assert_true(said_on(s._panel).contains("STAND DOWN?"), "on the sheet")
	s._on_back()
	assert_true(not s._standing and s._phase() == "map", "BACK lets it go")
	assert_true(press(s._bar, "STAND DOWN"), "asked again")
	var fallen := s.run.convergence
	s._on_primary()
	assert_eq(s.run.convergence, fallen + 1, "the Convergence falls")
	assert_eq(s._title.text, "STOOD DOWN", "its report")
	for id in fronts:
		assert_eq(s.run.cities[id].gate, int(left[id]), "each front bled as the sheet said")
		assert_true(said_on(s._panel).contains(MissionMap.city_name(s._db, s.run.cities[id])), "and the report names it")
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
	for id in Campaign.draft_choices(s._db, 7).slice(0, Campaign.START_MACHINES):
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
	# Where the table's eye stands is the glass's and the pages' to say, never the city's: a city
	# chosen, or the run shown anew, searches no framing again (the campaign code audit, 25 December).
	var table := s._map.table
	var eye: Vector3 = table._eye_goal
	table._eye_goal = eye + Vector3.ONE
	table.choose(str(s.run.fronts()[1]))
	table.sync(HoloTable.sites_of(s.run), HoloTable.dial_of(s.run), front)
	assert_eq(table._eye_goal, eye + Vector3.ONE, "the table framed no second time")
	table._eye_goal = eye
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
	s._open_frame(s.run.roster[1].uid)
	assert_eq(s._bay_of, s._fit_key(s.run.roster[1]), "and each of the others as it is opened")
	s._show_view("procurement")
	assert_eq(s._placed, "room", "Procurement is the showroom")
	assert_true(s._room != null and s._room.render_target_update_mode != SubViewport.UPDATE_DISABLED, "drawn")
	assert_eq(s._room.featured(), s._item, "the item chosen over its turntable")
	var other := str(s._items_now()[s._items_now().size() - 1]["key"])
	s._show_item(other)
	assert_eq(s._room.featured(), other, "and another as it is chosen")
	# A siege is on its city's prices: they come down on the cards as its gate is mended, the room
	# standing as it was.
	var city: Campaign.City = s.run.cities[other.get_slice("|", 0)]
	for gate in [city.gate_max / 2, city.gate_max]:
		city.gate = gate
		s._refresh()
		var card: Label3D = s._room._displays[other]["price"]
		assert_eq(card.text, str(int(s._items_now().filter(func(w) -> bool: return str(w["key"]) == other)[0]["price"])), "its card says what it costs now, the gate at %d" % gate)
	s.free()


## The glass as a finger meets it: a tap on a city on the table chooses its front, a tap on the
## band opens the Convergence's sheet and a tap outside it puts it away, and in the hangar a tap on
## a Frame's tile and then on OPEN opens it, where a drag over the bay turns the pad.
func live_test_a_finger_chooses_a_city_reads_the_band_and_turns_the_pad() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s := CampaignScreen.new()
	s.run = Campaign.new(7)
	vp.add_child(s)
	s._show_view("map")
	_settle(vp, s)
	for i in range(60):   # the eye settles on its framing
		s._map.table.tick(1.0 / 30.0)
	var front := str(s.run.fronts()[1])
	var at := s._map.table.screen_of(front)
	var free := Rect2(0.0, s._head.get_global_rect().end.y, 720.0, s._panel.get_global_rect().position.y - s._head.get_global_rect().end.y)
	assert_true(free.has_point(at), "the front stands in the glass's free window (%s in %s)" % [at, free])
	_tap(vp, at)
	assert_eq(s._front, front, "a tap on a city chooses its front")
	_settle(vp, s)
	_tap(vp, s._band.get_global_rect().get_center())
	assert_true(s._info != null, "a tap on the band opens the Convergence's sheet")
	_settle(vp, s)
	_tap(vp, Vector2(360.0, 60.0))
	assert_true(s._info == null, "and a tap over it puts it away")
	s._show_view("hangar")
	_settle(vp, s)
	var second := thing(s._list, s.run.roster[1].uid)
	_tap(vp, second.get_global_rect().get_center())
	assert_eq(s._shown, 1, "a tap on a Frame's tile stands it on the pad")
	assert_eq(s._bay_of, s._fit_key(s.run.roster[1]), "in the bay")
	_settle(vp, s)
	_tap(vp, s._primary.get_global_rect().get_center())
	assert_eq(s._phase(), "frame", "a tap on OPEN opens it")
	_settle(vp, s)
	var turned := s._bay._yaw
	var top := s._head.get_global_rect().end.y
	var mid := Vector2(360.0, (top + s._panel.get_global_rect().position.y) * 0.5)
	_drag(vp, mid, Vector2(140.0, 0.0))
	assert_true(absf(angle_difference(turned, s._bay._yaw)) > 0.5, "a drag over the bay turns the pad")
	vp.queue_free()


## Every page of a run as a phone shows it, on the shortest glass the game plays on and on a tall one
## (`_thumbs` says what it is held to).
func live_test_every_page_is_laid_out_for_a_thumb() -> void:
	var seen := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for tall in [1280, 1616]:
		var vp := SubViewport.new()
		vp.size = Vector2i(720, tall)
		(Engine.get_main_loop() as SceneTree).root.add_child(vp)
		var s := CampaignScreen.new()
		s.scenery = false
		s.seed_value = 7
		vp.add_child(s)
		_thumbs(vp, s, "the draft", seen)
		var past := _past_the_first()
		var run := past.run
		past.free()
		run.salvage = 450
		for cid in run.buildable().slice(0, 9):
			run.components[cid] = 2
		run.modules[str(s._db.modules.keys()[0])] = 1
		run.rewards = [{"kind": "offer", "maker": str(s._db.city_makers()[0]), "choices": Campaign.offer_of(s._db, str(s._db.city_makers()[0]), 2, run.held_chassis(), rng)}]
		s.run = run
		s._refresh()
		_thumbs(vp, s, "the offer", seen)
		s._select_reward(0)
		_thumbs(vp, s, "the offer, one chosen", seen)
		run.rewards = []
		s._front = str(run.fronts()[0])
		for view in CampaignScreen.VIEWS:
			if view == "frame":
				continue
			s._show_view(view)
			_thumbs(vp, s, view, seen)
		s._show_view("map")
		s._ask_pass()
		_thumbs(vp, s, "the stand-down", seen)
		for tab in ["run", "frames", "sprites"]:
			s._view = "intel"
			s._show_tab(tab, "intel")
			_thumbs(vp, s, "intel's %s" % tab, seen)
		for m in run.roster:
			s._open_frame(m.uid)
			_thumbs(vp, s, "%s's page" % m.chassis, seen)
			s._toggle_stats()
			_thumbs(vp, s, "%s's stats" % m.chassis, seen)
			s._open_hardpoint(m.uid, 0)
			for tab in ["inventory", "frames", "build", "shop"]:
				s._pick_tab(tab)
				if not things(s._list).is_empty():
					press_it(things(s._list)[0])
				_thumbs(vp, s, "%s's hardpoint, %s" % [m.chassis, tab], seen)
			s._on_back()
		vp.free()


## A slot buys off the shelf without leaving the hangar (Ryan's flow, 14 December): the item goes
## straight into the slot on the page's bill; taken off again before SAVE it goes back onto its
## shelf with its price returned; DISCARD puts the shelf back; SAVE keeps it bought.
func test_a_slot_buys_off_the_shelf_on_the_bill() -> void:
	var s := _past_the_first()
	s.run.salvage = 100000
	var m: Campaign.Machine = s.run.ready_machines()[0]
	var items: Array = s._items_now().filter(func(w) -> bool: return str(w["kind"]) == "component")
	assert_false(items.is_empty(), "a shelf with a component on it")
	var key := str(items[0]["key"])
	var id := str(items[0]["id"])
	var price := int(items[0]["price"])
	var held := str(m.loadout[0])
	s._open_frame(m.uid)
	s._open_hardpoint(m.uid, 0)
	assert_true(press(s._fixed, "SHOP") and press_it(thing(s._list, key)), "the hardpoint offers the shelf's components")
	assert_eq(s._primary.under, "%d SALVAGE" % price, "each at its price")
	assert_true(press(s._bar, "BUY"), "to buy")
	assert_eq(str(m.loadout[0]), id, "bought straight into the hardpoint")
	assert_eq(s.run.salvage, 100000 - price, "on the bill")
	assert_true(s._item_at(key).is_empty(), "off the shelf")
	assert_true(s._dirty(), "waiting on SAVE")
	s._fit(m.uid, 0, held)
	assert_eq(s.run.salvage, 100000, "taken off again, its price back")
	assert_false(s._item_at(key).is_empty(), "and back on its shelf")
	assert_eq(int(s.run.components.get(id, 0)), int((s._ledger["components"] as Dictionary).get(id, 0)), "never bought into the stores")
	s._buy_into(m.uid, 0, key)
	s._discard_frame()
	assert_eq(s.run.salvage, 100000, "DISCARD pays nothing")
	assert_false(s._item_at(key).is_empty(), "and puts it back on the shelf")
	assert_eq(str(m.loadout[0]), held, "the Frame as it was")
	s._open_frame(m.uid)
	s._open_hardpoint(m.uid, 0)
	s._buy_into(m.uid, 0, key)
	s._save_frame()
	assert_eq(s.run.salvage, 100000 - price, "SAVE pays it")
	assert_true(s._item_at(key).is_empty(), "and it is bought")
	assert_eq(str(m.loadout[0]), id, "worn")
	var mods: Array = s._items_now().filter(func(w) -> bool: return str(w["kind"]) == "module")
	if not mods.is_empty() and s.run.module_slots(m) > 0:
		s._open_frame(m.uid)
		s._open_module(m.uid, 0)
		assert_true(press(s._fixed, "SHOP") and press_it(thing(s._list, str(mods[0]["key"]))) and press(s._bar, "BUY"), "a module slot offers the shelf's modules")
		assert_eq(str(m.modules[0]), str(mods[0]["id"]), "bought straight into the slot")
		s._discard_frame()
	s.free()


## A page whose every change is taken back is a page unchanged: nothing to save and nothing asked,
## whatever order the pieces came back to the stores and the shelf in.
func test_a_frames_page_put_back_as_it_was_has_nothing_to_save() -> void:
	var s := _past_the_first()
	s.run.salvage = 100000
	var m: Campaign.Machine = s.run.ready_machines()[0]
	var worn := str(m.loadout[0])
	var stored: Array = s.run.buildable().filter(func(id) -> bool: return str(id) != worn).slice(0, 2)
	for id in stored:
		s.run.components[id] = 1
	s._open_frame(m.uid)
	s._fit(m.uid, 0, str(stored[0]))
	assert_true(s._dirty(), "a piece swapped is a change")
	s._fit(m.uid, 0, worn)
	assert_false(s._dirty(), "and swapped back, none")
	# Two of one shop's, the first dropping off the bill as the second goes on over it.
	var city := ""
	var keys: Array = []
	for id in s.run.shelf.keys():
		keys = s._items_now().filter(func(w) -> bool: return str(w["kind"]) == "component" and str(w["key"]).begins_with(str(id) + "|")).map(func(w) -> String: return str(w["key"]))
		if keys.size() >= 2:
			city = str(id)
			break
	assert_false(city.is_empty(), "a shop with two components")
	var shelf: Array = s.run.shelf[city].duplicate(true)
	s._buy_into(m.uid, 0, str(keys[0]))
	s._buy_into(m.uid, 0, str(keys[1]))
	s._fit(m.uid, 0, worn)
	assert_eq(s.run.shelf[city], shelf, "bought and put back, the shelf stands in its order")
	assert_eq([s._bill(), s._dirty()], [0, false], "and nothing is owed or changed")
	s._on_back()
	assert_true(s._phase() == "hangar" and s._info == null, "BACK leaves unasked")
	s.free()


## An upgrade undone takes its slot away, and a module bought into that slot on the page goes back to
## its shelf with its price, as any item taken off again does.
func test_an_upgrade_undone_gives_back_the_module_bought_into_its_slot() -> void:
	var db := ContentDB.load_default()
	var chassis := ""
	var pick := ""
	for id in db.chassis.keys():
		if not db.chassis_runnable(str(id)):
			continue
		for p in db.upgrade_picks(str(id), []):
			if db.module_slots(str(id), [str(p)], 2) > db.module_slots(str(id), [], 1):
				chassis = str(id)
				pick = str(p)
	assert_false(chassis.is_empty(), "a Frame whose first upgrade adds a slot")
	var s := CampaignScreen.new()
	s.scenery = false
	s.setup(Campaign.new(7, [chassis, "kite" if chassis != "kite" else "puffin"]), 7)
	s.run.history.append({"result": "won"})   # past the first battle, so the shelf stands
	s.run.convergence = Campaign.TIER_EVERY
	s.run.restock()
	s.run.salvage = 100000
	var m: Campaign.Machine = s.run.roster[0]
	s._open_frame(m.uid)
	s._upgrade(m.uid, pick)
	var slot := s.run.module_slots(m) - 1
	while m.modules.size() < slot:   # the slots it had are full
		var filler := str(s._db.modules.keys()[m.modules.size()])
		s.run.modules[filler] = 1
		s._ledger["modules"][filler] = 1
		s.run.fit_module(m.uid, m.modules.size(), filler)
	var items: Array = s._items_now().filter(func(w) -> bool: return str(w["kind"]) == "module")
	assert_false(items.is_empty(), "a shop with a module")
	s._buy_into(m.uid, slot, str(items[0]["key"]))
	assert_eq(str(m.modules[slot]), str(items[0]["id"]), "bought into the slot the upgrade added")
	s._undo_upgrade(m.uid)
	assert_eq([m.modules.size(), s._bill()], [slot, 0], "undone, the slot is gone and nothing is owed")
	assert_false(s._item_at(str(items[0]["key"])).is_empty(), "the module back on its shelf")
	assert_eq(int(s.run.modules.get(str(items[0]["id"]), 0)), int((s._ledger["modules"] as Dictionary).get(str(items[0]["id"]), 0)), "and not in the stores")
	s.free()


## The settings draw the page again behind them, and stay in front of what they drew, the phone's
## back still theirs.
func test_the_menu_stays_over_a_page_it_draws_again() -> void:
	var s := _drafted()
	s._open_menu()
	s._menu.hud_changed.emit()
	assert_eq(s.get_child(s.get_child_count() - 1), s._menu, "over the campaign's page")
	s.free()
	# What the page dropped it holds no longer: a place's picture and its tap kept past the rebuild
	# would be handed on freed, and the place left running under the next.
	var held := _drafted()
	held.scenery = true
	held._build()
	held._show_place("room")
	assert_true(held._room_tex != null and held._room_tap != null, "the showroom stands")
	held.scenery = false
	held._build()
	assert_eq([held._room, held._room_tex, held._room_tap, held._yard_tex], [null, null, null, null], "no place's parts kept past a rebuild")
	held.free()
	var g := GauntletScreen.new()
	g.run = Gauntlet.new(5)
	g._build()
	g._open_menu()
	g._menu.hud_changed.emit()
	assert_eq(g.get_child(g.get_child_count() - 1), g._menu, "over the Gauntlet's")
	g.free()
	var m: MainMenu = load("res://game/main_menu.gd").new()
	m.scenery = false
	m.build(MenuSetup.defaults(ContentDB.load_default()))
	m._open_settings()
	m._settings.hud_changed.emit()
	assert_eq(m.get_child(m.get_child_count() - 1), m._settings, "and over the main menu's")
	m.free()


## A codex opened from a popup stands over it: the briefing's intel, its boss's tile tapped.
func test_a_codex_opened_from_a_popup_stands_over_it() -> void:
	var s := _drafted()
	s._show_view("map")
	s._choose_front(str(s.run.fronts()[0]))
	s._on_primary()
	assert_true(press(s._list, "INTEL ON THE RIFT") or press(s._fixed, "INTEL ON THE RIFT"), "the briefing's intel")
	assert_true(press_it(thing(s._info, str(s.run.front(s._front)["boss"]))), "its boss's tile")
	assert_true(s._codex.is_open(), "opens its codex")
	assert_true(s._codex.get_index() > s._info.get_index(), "over the popup it was opened from")
	s.free()


## A finger's tap that shuts a popup is the popup's alone: Godot gives it twice, as the mouse and
## then as a touch, and a button under a popup gone at the first would take the second.
func live_test_a_tap_that_shuts_a_popup_presses_nothing_under_it() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s := CampaignScreen.new()
	s.scenery = false
	s.run = Campaign.new(7)
	vp.add_child(s)
	_settle(vp, s)
	var menu: Control = s._head.find_children("*", "BaseButton", true, false).filter(func(b) -> bool: return b is HudButton and (b as HudButton).text == "MENU")[0]
	var at := menu.get_global_rect().get_center()
	s._explain_convergence()
	_settle(vp, s)
	_tap(vp, at)
	assert_true(s._info == null, "a tap outside a popup shuts it")
	assert_true(s._menu == null or not s._menu.is_open(), "and never presses MENU under it")
	s._read_codex(s._db.codex_for_unit(s.run.make_unit(s.run.roster[0])))
	_settle(vp, s)
	_tap(vp, at)
	assert_false(s._codex.is_open(), "a codex the same")
	assert_true(s._menu == null or not s._menu.is_open(), "nor MENU under that")
	_tap(vp, at)
	assert_true(s._menu != null and s._menu.is_open(), "which a tap of its own opens")
	vp.queue_free()


## The phone's own back (22 December: it shut the app from the hangar, Godot's default) is BACK in
## a run's places, shuts the menu a page at a time, opens it where there is no BACK (Ryan: "should
## open the menu, not quit"), in a battle, a fight and the Gauntlet too, and never leaves a mode.
func live_test_the_phones_back_is_back_and_never_shuts_the_app_in_a_run() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var quits := tree.quit_on_go_back
	var menu: MainMenu = preload("res://game/main_menu.gd").new()
	tree.root.add_child(menu)
	assert_false(tree.quit_on_go_back, "the engine no longer shuts the app on it")
	var s := _drafted()
	menu._show(s)
	for step in [["hangar", "hub"], ["frame", "hangar"], ["inventory", "hangar"], ["brief", "map"], ["procurement", "hub"]]:
		if step[0] == "frame":
			s._open_frame(s.run.roster[0].uid)
		else:
			s._front = str(s.run.fronts()[0])   # a briefing is a chosen city's
			s._show_view(str(step[0]))
		assert_false(menu._phone_back(), "taken from %s" % step[0])
		assert_eq(s._phase(), step[1], "and it is BACK there")
	s._show_view("hangar")
	s._open_menu()
	s._menu._show_page("trials")
	for page in ["settings", "paused"]:
		assert_false(menu._phone_back(), "the menu takes it")
		assert_eq(s._menu._page, page, "a page up")
	menu._phone_back()
	assert_false(s._menu.is_open(), "then shut")
	assert_eq(s._phase(), "hangar", "the place under it unmoved")
	menu._phone_back()
	assert_eq(s._phase(), "hub", "then BACK again")
	_back_opens_the_menu(menu, s, "the hub")
	s._front = str(s.run.fronts()[0])
	s._deploy()
	_back_opens_the_menu(menu, s._battle, "a campaign's battle")
	assert_false(s._menu.is_open(), "the run's own menu under it left shut")
	s._battle._on_hex_held(s._battle.battle.field.packs()[0].pos)
	var formation: FormationBox = s._battle._formation
	assert_true(formation.is_open(), "a pack held opens its formation")
	for cell in formation._grid.cells:
		if not str(cell).is_empty():
			formation.foe_tapped.emit(str(cell))
			break
	assert_true(s._battle._codex.is_open(), "a Sprite of it its codex")
	menu._phone_back()
	assert_true(formation.is_open() and not s._battle._codex.is_open(), "which goes back to the formation")
	menu._phone_back()
	assert_false(formation.is_open() or s._battle._menu.is_open(), "and the formation shuts before any menu")
	s._battle._log.toggle()
	menu._phone_back()
	assert_false(s._battle._log.visible or s._battle._menu.is_open(), "the battle's log the same")
	s._battle._ask_end_turn()
	menu._phone_back()
	assert_false(s._battle._question.visible or s._battle._menu.is_open(), "and END TURN's question")
	assert_eq(s._battle.battle.field.phase, 0, "answered NO")
	_leave_mode(menu)
	menu._show(_fight_screen())
	var fight: SkirmishScreen = menu._current
	_back_opens_the_menu(menu, fight, "a fight")
	fight._open_codex(ContentDB.load_default().codex_for_unit(fight.sk.mechs[0].unit))
	menu._phone_back()
	assert_false(fight._codex.is_open() or fight._menu.is_open(), "the fight's codex shuts first")
	fight._log.toggle()
	menu._phone_back()
	assert_false(fight._log.visible or fight._menu.is_open(), "and its log")
	fight._on_end_turn()
	assert_true(fight._question.visible, "asked over unspent dice")
	menu._phone_back()
	assert_false(fight._question.visible or fight._menu.is_open(), "and END TURN's question")
	assert_eq(fight.sk.round, 1, "answered NO")
	_leave_mode(menu)
	var g := GauntletScreen.new()
	g.run = Gauntlet.new(5)
	menu._show(g)
	_back_opens_the_menu(menu, g, "the Gauntlet")
	_leave_mode(menu)
	menu.show_page("title")
	assert_true(menu._phone_back(), "the bare title alone lets the app shut")
	menu.free()
	tree.quit_on_go_back = quits


## The phone's back over `screen` opens its menu and stays in the mode; again, and the menu shuts.
func _back_opens_the_menu(menu: MainMenu, screen: Control, where: String) -> void:
	var mode := menu._current
	assert_false(menu._phone_back(), "taken in %s" % where)
	assert_true(screen._menu != null and screen._menu.is_open(), "%s opens its menu" % where)
	menu._phone_back()
	assert_false(screen._menu.is_open(), "and it shuts again")
	assert_true(menu._current == mode and not mode.is_queued_for_deletion(), "the mode still up")


func _fight_screen() -> SkirmishScreen:
	var screen := SkirmishScreen.new()
	screen.sk = MenuSetup.defaults(ContentDB.load_default()).make_skirmish()
	screen.setup(screen.sk)
	return screen


## The mode's way out, its screen gone at once: the test runs in one frame, and a screen only queued
## to be freed would still take the next back.
func _leave_mode(menu: MainMenu) -> void:
	var mode := menu._current
	menu._back()
	mode.free()
