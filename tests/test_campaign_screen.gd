extends TestCase

## Drives the campaign's screens through their handlers without a window: the draft's three
## picks, the mission map's fronts and their cards, a battle ended as the battle screen ends it
## and its report, the first battle's offer, the hangar's verbs, a turn passed, and the run's end.
## The battle itself is the battle screen's, so a battle here is opened on the run and ended by
## hand.


func _screen(seed_value: int = 7) -> CampaignScreen:
	var s := CampaignScreen.new()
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


## A screen past its first battle, won, the fourth machine taken, on the map.
func _past_the_first(seed_value: int = 7) -> CampaignScreen:
	var s := _drafted(seed_value)
	s._choose_front(str(s.run.fronts()[0]))
	_fight(s, Battle.Outcome.VICTORY)
	s._on_primary()
	s._select_offer(0)
	s._on_primary()
	return s


func _words(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is HudButton:
		out += (node as HudButton).text + "\n"
	for c in node.get_children():
		out += _words(c)
	return out


func test_the_draft_takes_three_of_the_tender_and_makes_the_run() -> void:
	var s := _screen()
	assert_eq(s._phase(), "draft", "the draft first")
	assert_true(s.run == null, "no run until its machines are taken")
	assert_true(s._primary.disabled, "nothing taken: BEGIN waits")
	var tender := Campaign.tender(s._db, 7)
	for id in tender:
		s._toggle_pick(str(id))
	assert_eq(s._picked.size(), Campaign.START_MACHINES, "never a fourth")
	s.powers = ["a_power"]
	s._on_primary()
	assert_true(s.run != null, "the run is made")
	assert_eq(s.run.held_chassis(), tender.slice(0, Campaign.START_MACHINES), "of the machines taken")
	assert_eq(s.run.powers, ["a_power"], "bringing the commander's powers it was given")
	assert_eq(s._phase(), "map", "onto the mission map")
	assert_eq(s._title.text, "THE FIRST BATTLE", "the first battle ahead")
	s.free()


func test_the_first_battle_is_a_choice_of_front_with_no_pass() -> void:
	var s := _drafted()
	assert_true(s.run.fronts().size() > 1, "more than one front open")
	assert_eq(s._front, "", "none chosen for the player")
	assert_true(s._primary.disabled, "no battle until one is")
	assert_true(s._pass.disabled, "and no pass before the first battle")
	var front := str(s.run.fronts()[1])
	s._choose_front(front)
	assert_eq(s._front, front, "a front chosen")
	assert_false(s._primary.disabled, "its battle is open")
	assert_true(s._primary.text.contains(FrontMap.city_name(s._db, s.run, front)), "named for its city")
	assert_eq(s._squad.size(), Campaign.START_MACHINES, "every ready machine deploys")
	assert_true(_words(s._content).contains("puts up three machines"), "the card says what the win brings")
	s._choose_front(front)
	assert_eq(s._front, "", "chosen again, let go")
	s.free()


## The card names what the battle then brings: the rift deals its ground and its boss as it opens.
func test_a_fronts_card_names_the_ground_and_the_boss_its_battle_brings() -> void:
	var s := _drafted()
	var front := str(s.run.fronts()[0])
	var f := s.run.front(front)
	var said := _words(s._content)
	assert_true(said.contains(BattleMap.shape_name(str(f["ground"]))), "its ground")
	assert_true(said.contains(str(s._db.foes[str(f["boss"])]["name"]).to_upper()), "its boss")
	assert_true(said.contains("TIER I"), "its tier")
	s._choose_front(front)
	var b := s.run.start_battle(front, s._squad)
	assert_eq(b.map.kind, str(f["ground"]), "the battle is fought on the ground named")
	assert_eq(str(b.lineup[0]), str(f["boss"]), "against the boss named")
	s.free()


func test_a_won_first_battle_reports_then_offers_the_fourth_machine() -> void:
	var s := _drafted()
	var front := str(s.run.fronts()[0])
	var other := str(s.run.fronts()[1])
	s._choose_front(front)
	_fight(s, Battle.Outcome.VICTORY)
	assert_eq(s._phase(), "report", "the report first")
	assert_eq(s._title.text, "RIFT SEALED", "a win")
	var said := _words(s._content)
	assert_true(said.contains("FAVOUR +%d" % Campaign.FAVOUR_PER_WIN), "what it paid")
	assert_true(said.contains("%s  GATE -%d" % [FrontMap.city_name(s._db, s.run, other), Campaign.BLEED]), "and what the turn's end took from the front left alone")
	s._on_primary()
	assert_eq(s._phase(), "offer", "then the fourth machine's choice")
	assert_true(s._primary.disabled, "TAKE waits for a choice")
	s._select_offer(1)
	var chosen := str(s.run.machine_offer["choices"][1])
	s._on_primary()
	assert_eq(s.run.roster.size(), Campaign.SQUAD, "four machines")
	assert_true(s.run.held_chassis().has(chosen), "the one chosen")
	assert_eq(s._phase(), "map", "back on the map")
	assert_eq(s._title.text, "TURN 2", "the second turn")
	assert_false(s._pass.disabled, "a turn may be passed from here")
	s.free()


func test_a_wipe_reports_the_strike_and_sends_the_wrecks_to_the_shop() -> void:
	var s := _drafted()
	s._choose_front(str(s.run.fronts()[0]))
	var b := s.run.start_battle(s._front, s._squad)
	for u in b.field.units.duplicate():
		if u.is_player():
			u.hull = 0
	b.outcome = Battle.Outcome.WRECKED
	b.state = Battle.State.DONE
	s._on_battle_back()
	var said := _words(s._content)
	assert_eq(s._title.text, "THE CITY HOLDS", "held, wounded")
	assert_true(said.contains("THE HORDE STRIKES THE GATE"), "the strike")
	assert_true(said.contains("ARRIVES FROM THE TENDER"), "the machine left on the tender comes unasked")
	s._on_primary()
	s._show_view("hangar")
	assert_eq(s._squad.size(), 1, "the one machine ready deploys")
	assert_true(_words(s._content).contains("WRECKED: IN THE SHOP"), "the wrecks say so")
	var wreck: Campaign.Machine = s.run.roster[0]
	s._rush(wreck.uid)
	assert_eq(wreck.shop, 0, "a rush brings one out")
	assert_eq(s.run.favour, Campaign.START_FAVOUR - Campaign.RUSH_PRICE, "for its Favour")
	s.free()


func test_the_hangar_refits_from_the_stores_and_picks_the_squad() -> void:
	var s := _past_the_first()
	s.run.components["laser_carbine"] = 1
	s._show_view("hangar")
	var m: Campaign.Machine = s.run.roster[0]
	var held := str(m.loadout[0])
	s._open_hardpoint(m.uid, 0, s._db.chassis[m.chassis].get("fixed", []).size())
	assert_true(s._chooser != null, "the chooser opens")
	s._fit(m.uid, 0, "laser_carbine")
	assert_eq(str(m.loadout[0]), "laser_carbine", "the stored piece is fitted")
	assert_eq(int(s.run.components.get(held, 0)), 1, "what the hardpoint held is in the stores")
	assert_true(s._chooser == null, "and the chooser closed")
	assert_eq(s._squad.size(), Campaign.SQUAD, "four deploy")
	s._toggle_squad(m.uid)
	assert_false(s._squad.has(m.uid), "one benched")
	s._toggle_squad(m.uid)
	assert_eq(s._squad.back(), m.uid, "and back, last to deploy")
	s.free()


func test_the_hangar_buys_a_machine_up_by_its_branchs_pick() -> void:
	var s := _past_the_first()
	s.run.convergence = Campaign.TIER_EVERY
	s.run.salvage = Campaign.UPGRADE_PRICE
	var m: Campaign.Machine = null
	for x in s.run.roster:
		if not s._db.upgrade_picks(x.chassis, x.branches).is_empty():
			m = x
			break
	assert_true(m != null, "a machine with branches in the roster")
	s._show_view("hangar")
	s._open_upgrade(m.uid)
	assert_true(s._chooser != null, "its picks are shown")
	var pick := str(s._db.upgrade_picks(m.chassis, m.branches)[0])
	s._upgrade(m.uid, pick)
	assert_eq(m.branches, [pick], "the pick taken")
	assert_eq(s.run.machine_tier(m), 2, "a tier up")
	assert_eq(s.run.salvage, 0, "for its salvage")
	s.free()


func test_the_hangar_repairs_the_capitals_gate() -> void:
	var s := _past_the_first()
	s.run.capital().gate = 250
	s.run.salvage = 1000
	s._show_view("hangar")
	s._repair(CampaignScreen.REPAIR_STEP)
	assert_eq(s.run.capital().gate, 250 + CampaignScreen.REPAIR_STEP, "a step repaired")
	assert_eq(s.run.salvage, 1000 - CampaignScreen.REPAIR_STEP * Campaign.REPAIR_COST, "for its salvage")
	s.free()


func test_a_passed_turn_asks_first_and_reports_what_it_took() -> void:
	var s := _past_the_first()
	var fronts := s.run.fronts()
	assert_false(fronts.is_empty(), "a front stands open")
	var left := s.run.gates_after("")
	s._ask_pass()
	assert_true(s._chooser != null, "the question")
	var turn := s.run.turn
	s._pass_turn()
	assert_eq(s.run.turn, turn + 1, "the turn passed")
	assert_eq(s._title.text, "A TURN PASSES", "its report")
	for id in fronts:
		assert_eq(s.run.cities[id].gate, int(left[id]), "each front bled as the forecast said")
		assert_true(_words(s._content).contains(FrontMap.city_name(s._db, s.run, str(id))), "and the report names it")
	s._on_primary()
	assert_eq(s._phase(), "map", "back on the map")
	s.free()


## The forecast and the turn's end are one rule: a bleed that fells a city drains the capital for
## it the same turn.
func test_the_gates_forecast_is_the_turns_end() -> void:
	var c := Campaign.new(7)
	c.history.append({"turn": 0, "result": "held"})
	var fronts := c.fronts()
	c.cities[fronts[0]].gate = Campaign.BLEED
	var left := c.gates_after(str(fronts[1]))
	assert_eq(int(left[fronts[0]]), 0, "the front left alone falls")
	assert_false(left.has(fronts[1]), "the front fought is not bled")
	assert_eq(int(left[c.capital().id]), Campaign.CAPITAL_GATE - Campaign.DRAIN, "and its horde drains the capital at once")
	c._end_turn(str(fronts[1]))
	assert_true(c.cities[fronts[0]].fallen, "as the turn's end does")
	assert_eq(c.capital().gate, Campaign.CAPITAL_GATE - Campaign.DRAIN, "to the same gate")


func test_the_run_keeps_each_rifts_seed_and_boss_and_its_powers_through_a_save() -> void:
	var c := Campaign.new(7)
	c.powers = ["a_power"]
	var front := str(c.fronts()[0])
	var back := SaveGame.campaign_from_dict(JSON.parse_string(JSON.stringify(SaveGame.campaign_to_dict(c))))
	assert_eq(back.front(front), c.front(front), "the card reads the same")
	assert_eq(back.powers, ["a_power"], "and the powers are kept")


func test_the_runs_end_shows_and_goes_back() -> void:
	var s := _past_the_first()
	s.run.state = Campaign.OVER
	s.run.won = true
	s._refresh()
	assert_eq(s._title.text, "THE RUN IS WON", "the end")
	var went := [false]
	s.back_requested.connect(func() -> void: went[0] = true)
	s._on_primary()
	assert_true(went[0], "BACK goes back")
	s.free()
