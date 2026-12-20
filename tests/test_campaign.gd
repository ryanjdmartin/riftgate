extends TestCase

## The run between battles (bible sections 3 and 10; the rules of 6 October): cities and
## their gates, rifts as fronts, what a battle's end does to the city, the roster and the
## salvage, the turn's bleed and drain, the finale, the hangar's few verbs, and the run and
## profile saves. Battles are forced to their ends here; the bot plays one for real once.

const TMP := "user://test_campaign.json"
const TMP_PROFILE := "user://test_profile.json"


func _run(seed_value: int = 5) -> Campaign:
	return Campaign.new(seed_value)


## A chassis with built-in and hardpoint components both, from the content (ids are Ryan's).
func _mixed_chassis(db: ContentDB) -> String:
	for id in db.chassis.keys():
		var c: Dictionary = db.chassis[id]
		if not c.get("fixed", []).is_empty() and c.get("loadout", []).size() >= 2:
			return str(id)
	return ""


## Take the first choice of every reward a won battle owes (the token's, then the offer's).
func _take_all(c: Campaign) -> void:
	while not c.rewards.is_empty():
		c.take(0)


## The maker's offer among the rewards a won battle owes, {} with none.
func _offer(c: Campaign) -> Dictionary:
	for rw in c.rewards:
		if str(rw.get("kind", "")) == "offer":
			return rw
	return {}


## Start a battle at a front (the first, unless named) with every ready machine. A won battle's
## choices, where they still wait, are taken first: no battle starts before them.
func _battle(c: Campaign, city: String = "") -> Battle:
	_take_all(c)
	var uids: Array = []
	for m in c.ready_machines().slice(0, Campaign.SQUAD):
		uids.append(m.uid)
	return c.start_battle(city if not city.is_empty() else str(c.fronts()[0]), uids)


func _end(b: Battle, outcome: int) -> void:
	b.outcome = outcome
	b.state = Battle.State.DONE


## A run with its first battle behind it and nothing else moved: no turn passes before that
## battle is fought, so the tests of what a pass does start from here.
func _past_the_first(c: Campaign) -> Campaign:
	c.history.append({"turn": 0, "result": "held"})
	return c


## Wreck a machine the way a skirmish does: hull to zero, off the map, kept by the battle.
func _wreck(b: Battle, u: Unit) -> void:
	u.hull = 0
	b.field.units.erase(u)
	b.field.wrecks.append(u)


## A field the gate outlasts after a wipe: its boss and one pack, the lightest the opening stood
## (the first of them), the rest gone. The horde's six unopposed turns then wound the gate and
## leave it standing, where the whole opening takes a city's whole gate in those six turns (the
## strike follows the threat rating, and every pack walks straight to its stretch of wall).
func _thin(b: Battle) -> void:
	var keep: Unit = null
	for sq in b.field.packs():
		if not sq.is_boss and (keep == null or sq.squad < keep.squad):
			keep = sq
	for sq in b.field.packs():
		if not sq.is_boss and sq != keep:
			b.field.units.erase(sq)


func test_a_new_run_has_a_city_per_maker_around_the_capital() -> void:
	var c := _run()
	var db := ContentDB.load_default()
	assert_eq(c.cities.size(), db.makers.size(), "a city per maker")
	assert_eq(c.capital().id, db.capital_maker(), "the capital is the capital maker's")
	for city in c.cities.values():
		assert_eq(city.gate, city.gate_max, "%s starts full" % city.id)
	assert_eq(c.capital().gate_max, Campaign.CAPITAL_GATE, "the capital's gate is the life bar")
	assert_eq(c.fronts().size(), Campaign.RIFTS_BASE, "rifts open at tier 0")
	assert_true(c.capital().rift.is_empty(), "the capital is not attacked before the finale")
	assert_eq(c.roster.size(), Campaign.START_MACHINES, "three machines to start, all four squad slots open")
	var offered := Campaign.tender(db, 5)
	for m in c.roster:
		assert_eq(db.chassis_tier(m.chassis), 1, "%s is a tier-one chassis" % m.chassis)
		assert_true(offered.has(m.chassis), "%s was in the tender" % m.chassis)
	assert_eq(c.salvage, Campaign.START_SALVAGE, "starting salvage")
	assert_eq(c.favour, Campaign.START_FAVOUR, "starting Favour")
	assert_eq(c.blueprints, db.starting_blueprints(), "the basics' blueprints")
	assert_true(not c.blueprints.is_empty(), "there are some")
	for cid in c.blueprints:
		assert_true(db.is_basic(cid), "%s is a basic" % cid)


func test_the_tender_offers_one_tier_one_machine_from_each_city_maker() -> void:
	var db := ContentDB.load_default()
	var seen := {}
	for seed_value in range(1, 41):
		var offered := Campaign.tender(db, seed_value)
		var makers := {}
		for id in offered:
			var mk := str(db.chassis[id].get("maker", ""))
			assert_eq(db.chassis_tier(id), 1, "%s is tier one" % id)
			assert_true(mk != db.capital_maker(), "the capital's maker never offers")
			assert_true(not makers.has(mk), "one machine a maker")
			makers[mk] = true
			seen[id] = true
		assert_true(offered.size() >= Campaign.START_MACHINES, "enough to take a full start")
		assert_eq(Campaign.tender(db, seed_value), offered, "a seed always offers the same")
	var city_tier_one := 0
	for id in db.chassis_of_tier(1):
		if str(db.chassis[id].get("maker", "")) != db.capital_maker() and db.chassis_runnable(id):
			city_tier_one += 1
	assert_eq(seen.size(), city_tier_one, "across seeds every city maker's tier-one machine the engine can field is offered")


## The mechanics audit (25 October): the tender drew on the run's own stream, so the runner's
## random pick of three reread Minerva's offer and the Polar Bear started every run it was
## offered. On a stream of its own, an offered machine sits a run out as often as any other. Read
## over 200 seeds: three picked of four makers' offers, a maker's slot sits out a quarter of the
## runs, and a maker of four tier ones (Wainwright & Sutler's since 26 November) offers each a
## quarter of them, so 60 seeds left a machine offered a dozen times and never sat out.
func test_the_runners_pick_never_rereads_the_offer() -> void:
	var db := ContentDB.load_default()
	var sat_out := {}
	for seed_value in range(1, 201):
		var offered := Campaign.tender(db, seed_value)
		var c := Campaign.new(seed_value)
		var started := {}
		for m in c.roster:
			started[m.chassis] = true
		for id in offered:
			if not started.has(id):
				sat_out[id] = true
	for id in db.chassis_of_tier(1):
		if str(db.chassis[id].get("maker", "")) != db.capital_maker() and db.chassis_runnable(id):
			assert_true(sat_out.has(id), "%s, offered, sits a run out now and then" % id)


func test_the_tender_never_deals_a_planned_chassis() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	var mk := str(db.city_makers()[0])
	var base := ""
	for id in db.chassis_of_tier(1):
		if str(db.chassis[id].get("maker", "")) == mk:
			base = str(id)
			break
	assert_true(not base.is_empty(), "the maker has a tier one to copy")
	var draft: Dictionary = db.chassis[base].duplicate(true)
	draft["name"] = "Draft"
	draft["passive"] = {"id": "draft", "name": "Draft", "description": "Not built yet.", "status": "planned", "effects": []}
	db.chassis["draft"] = draft
	for seed_value in range(1, 41):
		var offered := Campaign.tender(db, seed_value)
		assert_false(offered.has("draft"), "a chassis whose passive is planned is never dealt")
		var from_maker := 0
		for id in offered:
			if str(db.chassis[id].get("maker", "")) == mk:
				from_maker += 1
		assert_eq(from_maker, 1, "the maker still offers one of its built tier ones")
	# The maker's only tier one planned: it offers nothing until the draft lands.
	for id in db.chassis_of_tier(1):
		if id != "draft" and str(db.chassis[id].get("maker", "")) == mk:
			db.chassis[id]["tier"] = 2
	var offered := Campaign.tender(db, 5)
	for id in offered:
		assert_true(str(db.chassis[id].get("maker", "")) != mk, "a maker whose only tier one is a draft offers nothing")


func test_the_content_names_exactly_one_capital() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	assert_true(not db.capital_maker().is_empty(), "a maker sits at the capital")
	var other := str(db.city_makers()[0])
	db.makers[other]["capital"] = true
	var found := false
	for e in db.validate():
		if e.contains("capital"):
			found = true
	assert_true(found, "two capitals fail validation")


func test_a_front_warns_how_long_its_gate_holds() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	assert_eq(c.turns_to_fall(front), int(ceil(float(Campaign.CITY_GATE) / Campaign.BLEED)), "turns until it bleeds out")
	c.cities[front].gate = Campaign.BLEED + 1
	assert_eq(c.turns_to_fall(front), 2, "a part turn counts")
	assert_eq(c.turns_to_fall(c.capital().id), -1, "the capital never bleeds on its own")


func test_a_battle_is_fought_on_the_citys_gate_with_the_rosters_loadouts() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	c.cities[front].gate = 120
	var m: Campaign.Machine = c.roster[0]
	var before := m.loadout.size()
	assert_true(c.fit(m.uid, 0, ""), "a component comes off")
	var b := _battle(c)
	assert_true(b != null, "the battle opens")
	assert_eq(b.field.gate_hp, 120, "the city's gate is the battle's")
	assert_eq(b.faction, str(c.cities[front].rift["faction"]), "the rift's faction leads")
	var u := b.field.unit_by_id(m.uid)
	assert_true(u != null and u.is_player(), "the machine fights under its roster uid")
	var fitted := 0
	for f in u.die.faces:
		if not f.fixed and not f.component.is_empty():
			fitted += 1
	assert_eq(fitted, before - 1, "it carries the roster's loadout, not the stock one")
	assert_eq(c.start_battle(front, [m.uid]), null, "one battle at a time")


func test_a_won_battle_lifts_the_siege_and_banks_its_salvage() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	c.cities[front].gate = 60
	var b := _battle(c)
	var faction := b.faction
	b.foes_killed = 10
	b.menace_killed = 350   # three and a half pips, in hundredths
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_eq(r["result"], "won", "won")
	assert_eq(c.cities[front].gate, Campaign.CITY_GATE, "the gate is restored to full")
	assert_true(c.cities[front].rift.is_empty(), "its rift is closed")
	assert_eq(c.salvage, Campaign.START_SALVAGE + (350 * Campaign.SALVAGE_PER_PIP) / ContentDB.MENACE_PER_PIP, "the salvage banks, by the pips of menace killed")
	assert_eq(Campaign.salvage_for(ContentDB.worth_of(3)), 3 * Campaign.SALVAGE_PER_PIP, "a formation's fall three pips' worth")
	assert_eq(int(c.anathema.get(faction, 0)), 350, "and Anathema takes the menace")
	assert_eq(str(c.reward().get("kind", "")), "token", "the boss's research token is owed first")
	assert_eq(str(c.reward().get("faction", "")), faction, "of its faction")
	for it in _offer(c).get("choices", []):
		assert_eq(str(it["kind"]), "chassis", "the first battle's offer is the fourth machine, never the catalogue's")
	assert_eq(c.turn, 1, "the turn ends")
	assert_eq(c.state, Campaign.PICK, "back between battles")
	# A battle after the first: the host maker owes the offer its rift's card showed.
	_take_all(c)
	var front2 := str(c.fronts()[0])
	var shown: Array = c.front(front2)["offer"]
	assert_true(not shown.is_empty(), "a front's card shows what its maker puts up")
	var kinds := {}
	for it in shown:
		assert_false(kinds.has(it["kind"]), "one of each kind")
		kinds[it["kind"]] = true
		assert_true(["chassis", "component", "module"].has(it["kind"]), "a chassis, a component or a module")
		var of_maker := str((c.db.chassis if it["kind"] == "chassis" else (c.db.components if it["kind"] == "component" else c.db.modules))[it["id"]].get("maker", ""))
		assert_eq(of_maker, front2, "from the host maker's catalogue")
	var b2 := _battle(c, front2)
	_end(b2, Battle.Outcome.VICTORY)
	var r2 := c.finish_battle()
	assert_eq(_offer(c).get("choices", []), shown, "the host maker owes what the card showed")
	assert_eq(str(_offer(c).get("maker", "")), front2, "the maker whose city was defended")
	assert_false(r2.has("offer") or r2.has("sent"), "and no machine comes unasked with it")


## The first battle (the bible's squad row; Ryan, 19 November: "First battle, meadow, 3 machines
## from the draft, reward is a choice of 1 of 3 machines from the maker, or the missing 4th draft
## pick on loss"). The opening domain is content's mark, never an id here.
func test_a_run_opens_on_a_forced_choice_of_city_in_the_opening_domain() -> void:
	var db := ContentDB.load_default()
	var opening := db.opening_faction()
	assert_true(db.factions.has(opening), "content marks the domain a run opens against")
	var later := {}
	for seed_value in range(1, 13):
		var c := Campaign.new(seed_value)
		assert_eq(c.roster.size(), Campaign.START_MACHINES, "three machines from the draft")
		assert_eq(c.fronts().size(), Campaign.RIFTS_BASE, "the first fronts: a choice of city")
		for f in c.fronts():
			assert_eq(str(c.cities[f].rift["faction"]), opening, "seed %d: a first rift is the opening domain's" % seed_value)
		# No turn passes before the first battle (Ryan, 19 November: "a forced city choice with no
		# option to pass"), so no other rift opens before it and the clock does not move.
		assert_false(c.pass_turn(), "no pass before the first battle")
		assert_eq(c.turn, 0, "the turn stands")
		assert_eq(c.convergence, 0, "and the Convergence")
		# Once the first battle is fought the rifts roll among every domain, and a turn may pass.
		var b := _battle(c)
		_end(b, Battle.Outcome.VICTORY)
		c.finish_battle()
		_take_all(c)
		assert_true(c.pass_turn(), "a turn passes once the first battle is behind the run")
		for i in range(12):
			later[str(c._roll_rift("")["faction"])] = true
	assert_true(later.size() > 1, "after the first battle a rift's lead is any domain")
	# With no domain marked the first rifts roll as any other: the mark is the whole rule.
	var plain := ContentDB.new()
	plain.load_dir(ContentDB.DIR)
	for fid in plain.factions.keys():
		plain.factions[fid].erase("opening")
	assert_eq(plain.opening_faction(), "", "no mark, no opening domain")
	var free := Campaign.new(3)
	free.db = plain
	var first := {}
	for i in range(40):
		first[str(free._roll_rift("")["faction"])] = true
	assert_true(first.size() > 1, "unmarked, a first rift's lead is any domain")


func test_one_domain_at_most_is_the_opening() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	assert_true(db.validate().is_empty(), "the content as written is valid")
	var other := ""
	for fid in db.factions.keys():
		if str(fid) != db.opening_faction():
			other = str(fid)
			break
	db.factions[other]["opening"] = true
	assert_true(db.validate().any(func(e: String) -> bool: return e.contains("opening")), "two opening domains fail validation")
	db.factions[other]["opening"] = "yes"
	assert_true(db.validate().any(func(e: String) -> bool: return e.contains("opening is true or false")), "the mark is a boolean")


func test_the_first_battle_won_offers_three_of_the_host_makers_machines() -> void:
	for seed_value in range(1, 13):
		var c := Campaign.new(seed_value)
		var front := str(c.fronts()[seed_value % c.fronts().size()])
		var held := c.held_chassis()
		var open: Array = Campaign.machines_open(c.db, front, 0, held)
		var b := _battle(c, front)
		_end(b, Battle.Outcome.VICTORY)
		var r := c.finish_battle()
		assert_eq(r["result"], "won", "won")
		var choices: Array = _offer(c).get("choices", []).map(func(it) -> String: return str(it["id"]))
		assert_eq(str(_offer(c).get("maker", "")), front, "the maker whose city was defended")
		assert_eq(r["offer"], choices, "the report names them")
		for it in _offer(c).get("choices", []):
			assert_eq(str(it["kind"]), "chassis", "machines alone")
		assert_eq(choices.size(), mini(Campaign.OFFER_MACHINES, open.size()), "three, or as many as the maker has that the roster lacks")
		assert_true(choices.size() >= 1, "seed %d: every city maker has a machine to put up" % seed_value)
		var once := {}
		for id in choices:
			var ch: Dictionary = c.db.chassis[id]
			assert_eq(str(ch["maker"]), front, "%s is the host maker's" % id)
			assert_eq(int(ch["tier"]), 1, "of the battle's tier")
			assert_true(c.db.chassis_runnable(id), "one the engine fields")
			assert_false(held.has(id), "one the roster lacks")
			assert_false(once.has(id), "each once")
			once[id] = true
		assert_eq(c.roster.size(), Campaign.START_MACHINES, "nothing joins until one is taken")
		# The choice comes before anything else: no battle and no pass until it is made.
		var uids: Array = c.ready_machines().map(func(m) -> int: return m.uid)
		assert_false(c.fronts().is_empty(), "a front stands open")
		assert_eq(c.start_battle(str(c.fronts()[0]), uids), null, "no battle before the machine is taken")
		assert_false(c.pass_turn(), "and no turn passed")
		if str(c.reward().get("kind", "")) == "token":
			var prints := c.blueprints.size()
			assert_true(c.take(0), "the token's blueprint first")
			assert_eq(c.blueprints.size(), prints + 1, "one blueprint more")
		assert_false(c.take(-1), "a choice outside the offer takes nothing")
		assert_false(c.take(choices.size()), "nor one past its end")
		var pick := seed_value % choices.size()
		assert_true(c.take(pick), "one taken")
		var m: Campaign.Machine = c.roster[c.roster.size() - 1]
		assert_eq(m.chassis, str(choices[pick]), "the machine chosen")
		assert_eq(m.loadout, c.db.chassis[m.chassis].get("loadout", []), "in its stock loadout")
		assert_eq(m.shop, 0, "ready")
		assert_eq(c.roster.size(), Campaign.SQUAD, "the fourth machine")
		assert_true(c.rewards.is_empty(), "the offer is spent")
		assert_false(c.take(0), "one machine, once")
		var b2 := _battle(c)
		assert_true(b2 != null, "the run goes on")
		assert_eq(b2.mechs().size(), Campaign.SQUAD, "with four on the field")
		# The same run offers the same machines.
		var again := Campaign.new(seed_value)
		var ba := _battle(again, front)
		_end(ba, Battle.Outcome.VICTORY)
		again.finish_battle()
		assert_eq(_offer(again).get("choices", []).map(func(it) -> String: return str(it["id"])), choices, "a seed's offer is its own")


func test_the_first_battle_lost_sends_the_machine_left_on_the_tender() -> void:
	for seed_value in range(1, 9):
		for outcome in [Battle.Outcome.WRECKED, Battle.Outcome.GATE_FALLEN]:
			var c := Campaign.new(seed_value)
			var left := c.tender_left()
			assert_eq(left.size(), 1, "the draft took three of the tender's four")
			assert_false(c.held_chassis().has(left[0]), "the one not picked")
			var b := _battle(c)
			if outcome == Battle.Outcome.WRECKED:
				for u in b.mechs():
					_wreck(b, u)
				_thin(b)
			else:
				b.field.gate_hp = 0
			_end(b, outcome)
			var r := c.finish_battle()
			assert_ne(r["result"], "won", "not won")
			assert_eq(str(r["sent"]), str(left[0]), "the draft's missing pick comes unasked")
			assert_true(c.rewards.is_empty(), "no choice waits")
			assert_eq(c.roster.size(), Campaign.SQUAD, "the fourth machine")
			var fourth: Campaign.Machine = c.roster[c.roster.size() - 1]
			assert_eq(fourth.chassis, str(left[0]), "the machine left on the tender")
			assert_eq(fourth.shop, 0, "ready, where the three that fought may sit in the shop")
			assert_true(c.tender_left().is_empty(), "the tender is spent")


## A maker with no machine the roster lacks sends the tender's leftover on a win too, and the
## offer deals what a maker has when it has fewer than three.
func test_a_maker_with_nothing_to_put_up_sends_the_tenders_leftover() -> void:
	var db := ContentDB.load_default()
	var maker := ""
	var theirs: Array = []
	for mk in db.city_makers():
		var open: Array = Campaign.machines_open(db, str(mk), 0, [])
		if maker.is_empty() or open.size() < theirs.size():
			maker = str(mk)
			theirs = open
	assert_true(not theirs.is_empty(), "a city maker with tier ones")
	var r := RandomNumberGenerator.new()
	r.seed = 4
	assert_eq(Campaign.machines_of(db, maker, 0, theirs, Campaign.OFFER_MACHINES, r).size(), 0, "every one held: nothing to put up")
	assert_eq(Campaign.machines_of(db, maker, 0, theirs.slice(1), Campaign.OFFER_MACHINES, r), [theirs[0]], "one left: the offer is that one")
	assert_true(Campaign.machines_open(db, maker, 0, []).all(func(id) -> bool: return db.chassis_tier(str(id)) == 1), "at tier one, tier-one machines alone")
	# A maker with more than three: three of them, drawn by the seed, each one coming up in turn.
	var wide := ContentDB.new()
	wide.load_dir(ContentDB.DIR)
	var many: Array = Campaign.machines_open(wide, maker, 0, [])
	var n := 0
	while many.size() <= Campaign.OFFER_MACHINES:
		n += 1
		var copy: Dictionary = wide.chassis[theirs[0]].duplicate(true)
		copy["name"] = "Copy %d" % n
		wide.chassis["copy_%d" % n] = copy
		many = Campaign.machines_open(wide, maker, 0, [])
	var drawn := {}
	for seed_value in range(1, 41):
		r.seed = seed_value
		var put_up: Array = Campaign.machines_of(wide, maker, 0, [], Campaign.OFFER_MACHINES, r)
		assert_eq(put_up.size(), Campaign.OFFER_MACHINES, "a choice of three")
		for id in put_up:
			assert_true(many.has(id), "the maker's own")
			assert_eq(put_up.count(id), 1, "each once")
			drawn[id] = true
	assert_eq(drawn.size(), many.size(), "across seeds every machine the maker could put up is")
	# A run whose roster holds every tier one of the maker it defends.
	var c := Campaign.new(6, theirs)
	var left := c.tender_left()
	assert_true(not left.is_empty(), "the tender still holds machines the roster lacks")
	for city in c.cities.values():
		city.rift = {}
	c.cities[maker].rift = c._roll_rift(maker)
	var b := _battle(c, maker)
	_end(b, Battle.Outcome.VICTORY)
	var rep := c.finish_battle()
	assert_eq(rep["result"], "won", "won")
	assert_true(_offer(c).is_empty(), "the maker has nothing to put up")
	assert_eq(str(rep["sent"]), str(left[0]), "so the machine left on the tender comes")
	assert_eq(c.roster.size(), theirs.size() + 1, "one machine more")


func test_a_closed_rift_leaves_its_city_quiet_for_a_turn() -> void:
	var c := _run()
	# Every other city is taken, so the only free one is the city just won.
	var front := str(c.fronts()[0])
	for city in c.cities.values():
		if not city.capital and city.id != front:
			city.rift = {"faction": "x", "guest": "", "final": false}
	var b := _battle(c, front)
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_true(c.cities[front].rift.is_empty(), "no rift reopens on the turn it was closed")


func test_a_fallen_gate_loses_the_city_and_the_battles_salvage() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	var b := _battle(c)
	b.foes_killed = 10
	b.field.gate_hp = 0
	_end(b, Battle.Outcome.GATE_FALLEN)
	var r := c.finish_battle()
	assert_eq(r["result"], "fell", "fell")
	assert_true(c.cities[front].fallen, "the city falls")
	assert_eq(c.salvage, Campaign.START_SALVAGE, "the battle's salvage is lost")
	assert_true(not c.fronts().has(front), "a fallen city is no front")
	assert_eq(c.capital().gate, Campaign.CAPITAL_GATE - Campaign.DRAIN * c.fallen_count(), "its horde drains the capital")


## A team wipe is one unopposed strike on the gate, a share of its integrity and more a point of
## Convergence (Ryan, 2 December: "animate the health reducing by some amount that slightly scales
## with convergence"; Campaign.wipe_toll), and the city holds wounded above zero. Until 2 December
## the horde walked six more phases against the empty field.
func test_a_wipe_lets_the_horde_strike_and_the_city_holds_wounded() -> void:
	assert_eq(Campaign.wipe_toll(100, 0), 100 / Campaign.WIPE_SHARE, "a share of the gate at Convergence 0")
	assert_eq(Campaign.wipe_toll(100, 4), 100 / Campaign.WIPE_SHARE + 4 * Campaign.WIPE_PER_CONVERGENCE, "and more a point of Convergence")
	var c := _run()
	var front := str(c.fronts()[0])
	var b := _battle(c)
	quiet_start(b)
	_thin(b)
	for u in b.mechs():
		_wreck(b, u)
	b.foes_killed = 4
	b.menace_killed = 200
	var gate := b.field.gate_hp
	var phase := b.field.phase
	_end(b, Battle.Outcome.WRECKED)
	var r := c.finish_battle()
	assert_true(r["wiped"], "a wipe")
	assert_eq(int(r["wipe_toll"]), Campaign.wipe_toll(b.field.gate_hp_max, b.ramp), "the toll reported, the battle's Convergence its ramp")
	assert_eq(b.field.gate_hp, gate - int(r["wipe_toll"]), "the horde struck the gate once, unopposed, for the toll")
	assert_true(b.field.gate_hp > 0, "and it stands: %d of %d" % [b.field.gate_hp, gate])
	assert_eq(b.field.phase, phase, "no phase played against the empty field")
	assert_eq(r["result"], "held", "the gate held the strikes")
	assert_true(not c.cities[front].fallen, "the city stands")
	assert_true(not c.cities[front].rift.is_empty(), "its rift stays open")
	assert_eq(c.salvage, Campaign.START_SALVAGE + Campaign.salvage_for(200), "the salvage was in the city and is kept")
	assert_true(c.rewards.is_empty(), "no token and no offer")
	assert_eq(c.roster.filter(func(m) -> bool: return m.shop > 0).size(), Campaign.START_MACHINES, "every machine that fought is in the shop")
	assert_eq(c.ready_machines().size(), 1, "the machine the tender sends after a first battle lost is the one ready")


func test_a_wipe_on_a_weak_gate_loses_the_city() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	c.cities[front].gate = 10
	var b := _battle(c)
	# A pack standing in front of the gate strikes it in the first phase.
	var gate_o := Hex.axial_to_offset(b.map.gate)
	var at := Hex.offset_to_axial(gate_o.x, gate_o.y - BattleMap.GATE_ROWS)
	for u in b.mechs():
		_wreck(b, u)
	var sq := Unit.pack(0, "strikers", at, b.faction, Unit.PACK_MOVE, 6, "")
	b.field.add_unit(sq)
	_end(b, Battle.Outcome.WRECKED)
	var r := c.finish_battle()
	assert_eq(r["result"], "fell", "the strikes took the gate")
	assert_true(c.cities[front].fallen, "the city falls")


func test_a_wreck_keeps_its_kit_and_sits_out_a_battle() -> void:
	var db := ContentDB.load_default()
	var cid := _mixed_chassis(db)
	var c := Campaign.new(5, [cid, cid])
	var m: Campaign.Machine = c.roster[0]
	var stock: Array = m.loadout.duplicate()
	var b := _battle(c)
	var u := b.field.unit_by_id(m.uid)
	_wreck(b, u)
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_eq(r["wrecked"], [m.uid], "reported wrecked")
	assert_eq(m.loadout, stock, "its kit kept whole")
	assert_eq(m.shop, Campaign.SHOP_BATTLES, "in the shop")
	assert_true(not c.ready_machines().has(m), "not ready")
	_take_all(c)   # the first battle's choices: no turn passes before they are taken
	assert_true(c.pass_turn(), "a turn passed")
	assert_eq(m.shop, 0, "back after a battle's time")


## The finale is fought the turn it is due (Ryan, 8 November: "you can't pass a turn when the
## finale is due ... the Council demands it"): a pass is refused, so the Convergence never runs
## past the finale's; with nobody to field and no rush, the runner forfeits it and the capital falls.
func test_the_finale_cannot_be_passed() -> void:
	var c := _past_the_first(_run())
	assert_true(c.pass_turn(), "a turn may be passed before it")
	c.convergence = Campaign.FINALE_AT
	c._open_rifts()
	assert_true(c.finale_due(), "due")
	assert_false(c.pass_turn(), "and no turn passes now")
	assert_eq(c.convergence, Campaign.FINALE_AT, "the Convergence stands at the finale's")
	assert_eq(c.fronts(), [c.capital().id], "the capital the only front")
	assert_true(c.forfeit_finale(), "forfeited with nobody to field it")
	assert_true(c.capital().fallen and c.state == Campaign.OVER and not c.won, "the capital falls, the run over")


func test_a_wreck_can_be_rushed_for_salvage() -> void:
	var c := _run()
	var m: Campaign.Machine = c.roster[0]
	m.shop = 1
	c.favour = Campaign.RUSH_PRICE - 1
	assert_false(c.rush(m.uid), "not without the Favour")
	c.favour = Campaign.RUSH_PRICE
	assert_true(c.rush(m.uid), "rushed")
	assert_eq(m.shop, 0, "ready now")
	assert_eq(c.favour, 0, "paid in Favour")
	assert_false(c.rush(m.uid), "a ready machine needs no rush")


func test_the_capitals_gate_is_the_one_priced_repair() -> void:
	var c := _run()
	c.capital().gate = 100
	c.salvage = 30 * Campaign.REPAIR_COST
	assert_eq(c.repair_capital(10 * Campaign.REPAIR_COST), 10 * Campaign.REPAIR_COST, "spends what it is given")
	assert_eq(c.capital().gate, 110, "a point for every REPAIR_COST")
	c.salvage = 1000
	c.repair_capital(1000)
	assert_eq(c.capital().gate, Campaign.CAPITAL_GATE, "never past full")
	assert_true(c.salvage > 0, "and spends no more than full needs")


func test_an_undefended_gate_bleeds_and_falls_unfought() -> void:
	var c := _past_the_first(_run())
	var front := str(c.fronts()[0])
	var turns := c.turns_to_fall(front)
	for i in range(turns - 1):
		c.pass_turn()
	assert_true(not c.cities[front].fallen, "standing on its last turn")
	assert_eq(c.turns_to_fall(front), 1, "the warning says so")
	c.pass_turn()
	assert_true(c.cities[front].fallen, "fallen, with no battle")


func test_rifts_open_with_the_tier_and_a_guest_joins_from_its_tier() -> void:
	var c := _past_the_first(_run())
	c.convergence = Campaign.TIER_EVERY * Campaign.GUEST_TIER - 1
	for city in c.cities.values():
		city.rift = {}
		city.quiet = 0
	c.pass_turn()
	assert_eq(c.tier(), Campaign.GUEST_TIER, "a tier up")
	assert_eq(c.fronts().size(), Campaign.RIFTS_BASE + c.tier(), "one more rift")
	for f in c.fronts():
		var rift: Dictionary = c.cities[f].rift
		assert_true(c.db.factions.has(rift["faction"]), "a lead faction")
		assert_true(c.db.factions.has(rift["guest"]) and rift["guest"] != rift["faction"], "a guest, another faction")


## A rift keeps the tier it opened at (Ryan's form, the curve proposal; 30 October): the card's
## jump never moves under the player, and the battle reads the live Convergence as its ramp,
## the same for every open front.
func test_a_rift_keeps_the_tier_it_opened_at_and_the_battle_reads_the_ramp() -> void:
	var c := _run(7)
	for f in c.fronts():
		assert_eq(int(c.cities[f].rift.get("tier", -1)), 0, "a rift opened at the start carries tier one")
	var front := str(c.fronts()[0])
	c.convergence = 5   # the clock moved on: tier two now
	assert_eq(c.tier(), 1, "the Convergence's tier is two")
	var b := _battle(c, front)
	assert_eq(b.tier, 0, "the battle is fought at the rift's own tier")
	assert_eq(b.ramp, 5, "and at the live Convergence as its ramp")
	assert_eq(b.field.rift_pressure_max, Ramp.timer_at(5), "the timer is the ramp's")
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	var late := ""
	for f in c.fronts():
		if int(c.cities[f].rift.get("tier", -1)) == 1:
			late = f
	assert_ne(late, "", "a rift opened now carries tier two")
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.campaign_to_dict(c)))
	var back := SaveGame.campaign_from_dict(d)
	assert_eq(int(back.cities[late].rift.get("tier", -1)), 1, "the rift's tier rides in the save")


## A guest's packs join the tide's lists (bible section 3: one lead and at most one guest a
## battle): every pushing pack of the guest's that the ramp's gate holds stands in the list of its
## rating in turn with the lead's, the lead's first, and its hunting patrols among the hunting
## packs, as the two domains' patrols come in turn; the opening stands what the lists deal in
## turn, never more packs for the guest; and a guest's pack the tide sends wears the guest's
## faction.
func test_a_guests_packs_join_the_tides_lists() -> void:
	var db := ContentDB.load_default()
	var facs: Array = db.factions.keys()
	var lead := str(facs[0])
	var guest := str(facs[1])
	var team := func() -> Array: return [db.make_mech(str(db.default_team()[0]))]
	var b := Battle.new(3)
	b.guest = guest
	b.setup(team.call(), lead)
	var f := b.field
	var mine := tide_packs(db, lead, 1, b.ramp)
	var theirs := tide_packs(db, guest, 1, b.ramp)
	assert_false(theirs.is_empty(), "the guest has packs that push at the first tier")
	var ratings: Array = f.graded.keys()
	ratings.sort()
	var both: Array = (mine.keys() + theirs.keys().filter(func(r) -> bool: return not mine.has(r)))
	both.sort()
	assert_eq(ratings, both, "a list for every rating either domain has a pack for")
	var by_id := {}   # composition id -> its faction, for the packs below
	for r in ratings:
		var ids: Array = (f.graded[r] as Array).map(func(c) -> String: return str(c["id"]))
		assert_eq(ids, in_turn(mine.get(r, []), theirs.get(r, [])), "rating %d: every pack of both the ramp's gate holds, the lead's and the guest's in turn, the lead's first" % int(r))
		for c in f.graded[r]:
			assert_eq(str(c["faction"]), guest if (theirs.get(r, []) as Array).has(str(c["id"])) else lead, "%s under its own domain" % str(c["id"]))
			by_id[str(c["id"])] = str(c["faction"])
	# The hunting packs apart: both domains' patrols in turn, those of them that hunt.
	var hunting: Array = in_turn(db.compositions(lead, 1, "patrol", b.ramp), db.compositions(guest, 1, "patrol", b.ramp)).filter(func(c) -> bool: return not str(c.get("hunts", "")).is_empty())
	assert_eq(f.hunters.map(func(c) -> String: return str(c["id"])), hunting.map(func(c) -> String: return str(c["id"])), "the hunting patrols of both, as their patrols come in turn")
	for c in f.hunters:
		assert_eq(str(c["faction"]), guest if db.compositions(guest, 1, "patrol", b.ramp).any(func(g) -> bool: return str(g["id"]) == str(c["id"])) else lead, "%s under its own domain" % str(c["id"]))
		by_id[str(c["id"])] = str(c["faction"])
	# On the field: the opening's count whoever the guest is, each pack the next of its list.
	var alone := Battle.new(3)
	alone.setup(team.call(), lead)
	var opened: Array = f.packs().filter(func(u: Unit) -> bool: return not u.is_boss)
	assert_eq(opened.size(), alone.field.packs().filter(func(u: Unit) -> bool: return not u.is_boss).size(), "the opening's count: a guest never doubles the field")
	assert_eq(opened.size(), Battle.graded_opening(b.ramp, b.map.width).size(), "a pack for every place the opening stands one")
	assert_eq(opening_off_lists(b), "", "each pack the opening stands is its list's next, the lead's or the guest's as it comes")
	assert_true(opened.any(func(u: Unit) -> bool: return u.faction == guest) and opened.any(func(u: Unit) -> bool: return u.faction == lead), "so both domains stand before the wall")
	# The tide sends from the same lists: every pack wears its composition's faction, and the
	# guest's pushers come among them.
	var guests_sent := 0
	for peak in range(6):
		var before := f.packs().size()
		assert_true(f.tick_pressure(f.rift_pressure_max), "a peak")
		for u in f.packs().slice(before):
			assert_true(by_id.has((u as Unit).composition), "%s is one of the tide's" % (u as Unit).composition)
			assert_eq((u as Unit).faction, str(by_id.get((u as Unit).composition, "")), "%s wears its own domain's faction" % (u as Unit).composition)
			if (u as Unit).faction == guest and (u as Unit).behaviour == "push":
				guests_sent += 1
	assert_true(guests_sent > 0, "the guest's packs come with the tide (%d of its pushers in six peaks)" % guests_sent)


func test_the_finale_is_due_at_the_threshold_and_fought_at_the_capital() -> void:
	var c := _past_the_first(_run())
	c.convergence = Campaign.FINALE_AT - 1
	c.pass_turn()
	assert_true(c.finale_due(), "due")
	assert_eq(c.fronts(), [c.capital().id], "the capital is the only front")
	var b := _battle(c)
	assert_eq(b.field.gate_hp, c.capital().gate, "fought on what the capital has left")
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_eq(c.state, Campaign.OVER, "the run is over")
	assert_true(c.won, "won")


func test_a_fallen_city_brings_the_finale_sooner() -> void:
	var c := _run()
	c.convergence = Campaign.FINALE_AT - 1
	assert_false(c.finale_due(), "not yet")
	c.cities[str(c.fronts()[0])].fallen = true
	assert_true(c.finale_due(), "one sooner")


func test_the_capital_at_zero_loses_the_run() -> void:
	var c := _past_the_first(_run())
	c.cities[str(c.fronts()[0])].fallen = true
	c.capital().gate = Campaign.DRAIN
	c.pass_turn()
	assert_eq(c.state, Campaign.OVER, "over")
	assert_false(c.won, "lost")


func test_fit_and_strip_move_components_through_the_stock() -> void:
	var c := _run()
	var m: Campaign.Machine = c.roster[0]
	var first := str(m.loadout[0])
	assert_true(c.fit(m.uid, 0, ""), "stripped")
	assert_eq(int(c.components.get(first, 0)), 1, "into the stock")
	var slots := int(c.db.chassis[m.chassis].get("hardpoints", 0))
	assert_true(c.fit(m.uid, slots - 1, first), "fitted back, on the next free hardpoint")
	assert_eq(int(c.components.get(first, 0)), 0, "out of the stock")
	assert_false(c.fit(m.uid, 0, first), "nothing left to fit")
	assert_false(c.fit(m.uid, slots, ""), "no hardpoint past the chassis's")
	# A fitted hardpoint swaps: what it held goes back to the stock.
	var held := str(m.loadout[0])
	c.components["rivet_gun"] = 1
	assert_true(c.fit(m.uid, 0, "rivet_gun"), "a stored piece takes a fitted hardpoint")
	assert_eq(str(m.loadout[0]), "rivet_gun", "in its place on the die")
	assert_eq(int(c.components.get(held, 0)), 1, "and what it held is back in the stock")


## Three bosses a domain before its hero (the bible's section 9, decided 15 October; built 22
## October): a faction's `boss` may be a list, each battle drawing one its domain has not ended on
## this run, any of them once every one has been; a domain with one boss draws nothing from the
## seed; a won battle records its boss, and the save keeps what each domain has ended.
## The Convergence as the player reads it: a count down to the finale (Ryan, 12 December).
func test_the_convergence_counts_down_to_the_finale() -> void:
	var c := _run()
	assert_eq(c.convergence_left(), Campaign.FINALE_AT, "a run opens on the whole count")
	assert_eq(c.next_tier_in(), Campaign.TIER_EVERY, "the rifts open a tier up after a tier's worth")
	var b := _battle(c)
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_eq(c.convergence_left(), Campaign.FINALE_AT - 1, "a battle fought brings it down one")
	_take_all(c)
	c.pass_turn()
	assert_eq(c.convergence_left(), Campaign.FINALE_AT - 2, "and so does a stand-down")
	assert_eq(c.next_tier_in(), Campaign.TIER_EVERY - 2, "the tier's step two nearer")
	for city in c.cities.values():
		if not city.capital:
			c._fall(city)
			break
	assert_eq(c.convergence_left(), Campaign.FINALE_AT - 3, "a city fallen brings it down one more")
	c.convergence = Campaign.FINALE_AT
	assert_eq(c.convergence_left(), 0, "never under nothing: the finale is due")
	assert_true(c.finale_due(), "due")
	assert_eq(c.next_tier_in(), -1, "and no tier comes after")


## The boss's research token (the bible's offers row): a choice of blueprints the run lacks.
func test_a_token_unpacks_into_blueprints_the_run_lacks() -> void:
	var c := _run(4)
	var b := _battle(c)
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	var token := c.reward()
	assert_eq(str(token.get("kind", "")), "token", "the token first")
	var choices: Array = token.get("choices", [])
	assert_eq(choices.size(), Campaign.TOKEN_CHOICES, "a choice of three")
	var once := {}
	for it in choices:
		assert_eq(str(it["kind"]), "blueprint", "blueprints")
		assert_false(c.blueprints.has(it["id"]), "%s is one the run lacks" % it["id"])
		assert_eq(c.db.component_tier(it["id"]), 1, "of the rift's tier")
		assert_false(c.db.is_basic(it["id"]), "never a basic")
		assert_false(once.has(it["id"]), "each once")
		once[it["id"]] = true
	var pick := str(choices[1]["id"])
	assert_true(c.take(1), "one taken")
	assert_true(c.blueprints.has(pick), "it is the run's")
	assert_eq(str(c.reward().get("kind", "")), "offer", "the maker's offer next")
	# A run that holds every blueprint is owed no token.
	var r := RandomNumberGenerator.new()
	var all: Array = c.db.components.keys()
	assert_true(Campaign.blueprints_open(c.db, 3, all, 3, r).is_empty(), "nothing left to find")


## Only a blueprint builds, for salvage, without limit (the bible's blueprint row).
func test_a_blueprint_builds_copies_for_salvage() -> void:
	var c := _run()
	var basic := str(c.blueprints[0])
	var price := c.build_price(basic)
	assert_eq(price, int(Campaign.BUILD_PRICE[0]), "a basic at tier one's price")
	assert_false(c.build(basic), "nothing to build with at the start")
	c.salvage = price * 2 + 1
	assert_true(c.build(basic), "built")
	assert_true(c.build(basic), "and again: without limit")
	assert_eq(int(c.components.get(basic, 0)), 2, "two copies in the stores")
	assert_eq(c.salvage, 1, "paid for")
	assert_false(c.build(basic), "no salvage, no build")
	var other := ""
	for cid in c.db.components.keys():
		if c.db.component_tier(str(cid)) == 2 and c.db.component_dealt(str(cid)):
			other = str(cid)
			break
	c.salvage = 1000
	assert_false(c.build(other), "no blueprint, no build")
	assert_eq(c.build_price(other), int(Campaign.BUILD_PRICE[1]), "a tier two at its tier's price")
	for cid in c.db.components.keys():
		if c.db.is_fixed(str(cid)):
			assert_eq(c.build_price(str(cid)), 0, "an Integrated piece is never built")
			break


func test_modules_fit_from_the_stores_into_a_machines_slots() -> void:
	var c := _run()
	var m: Campaign.Machine = c.roster[0]
	var slots := c.module_slots(m)
	assert_true(slots >= 1, "a machine has module slots")
	var mods: Array = []
	for mid in c.db.modules.keys():
		if c.db.module_dealt(str(mid)):
			mods.append(str(mid))
	assert_false(c.fit_module(m.uid, 0, mods[0]), "none in the stores")
	c.modules[mods[0]] = 1
	c.modules[mods[1]] = 1
	assert_true(c.fit_module(m.uid, 0, mods[0]), "fitted")
	assert_eq(m.modules, [mods[0]], "in its slot")
	assert_false(c.modules.has(mods[0]), "out of the stores")
	assert_true(c.fit_module(m.uid, 0, mods[1]), "swapped")
	assert_eq(m.modules, [mods[1]], "the new one in")
	assert_eq(int(c.modules.get(mods[0], 0)), 1, "the old one back in the stores")
	assert_false(c.fit_module(m.uid, slots, mods[0]), "no slot past its chassis's")
	var b := c.start_battle(str(c.fronts()[0]), [m.uid])
	assert_eq(b.mechs()[0].modules, [mods[1]], "the battle's machine carries it")
	assert_false(c.fit_module(m.uid, 0, ""), "never mid-battle")


## The commander's powers are chosen in the hangar (the bible's section 8), two a squad.
func test_the_hangar_sets_the_commanders_powers() -> void:
	var c := _run()
	var all := Commander.ids(c.db)
	assert_true(c.powers.is_empty(), "a bare run brings none")
	assert_true(c.set_power(1, str(all[3])), "a power set in the second slot")
	assert_eq(c.powers.size(), Commander.slots(c.db), "every slot filled")
	assert_eq(str(c.powers[1]), str(all[3]), "where it was put")
	var other := str(c.powers[0])
	assert_true(c.set_power(1, other), "the power the other slot holds")
	assert_eq(str(c.powers[1]), other, "moves here")
	assert_eq(str(c.powers[0]), str(all[3]), "and the two trade places")
	assert_false(c.set_power(Commander.slots(c.db), str(all[0])), "no slot past the squad's")
	assert_false(c.set_power(0, "no_such_power"), "nor a power the game lacks")
	var b := _battle(c)
	assert_eq(b.powers, c.powers, "the battle brings them")
	assert_false(c.set_power(0, str(all[0])), "never mid-battle")


func test_each_battle_draws_a_boss_its_domain_has_not_ended_on_this_run() -> void:
	var c := _run(9)
	var front := str(c.fronts()[0])
	var fid := str(c.cities[front].rift["faction"])
	# A domain with one boss (a copy of the content naming one): drawn as itself, the seed untouched.
	var single := ContentDB.new()
	single.load_dir(ContentDB.DIR)
	single.factions[fid]["boss"] = [str(single.bosses_of(fid)[0])]
	var own := c.db
	c.db = single
	var state := c.rng.state
	assert_eq(c.draw_boss(fid), single.bosses_of(fid)[0], "one boss: drawn as itself")
	assert_eq(c.rng.state, state, "and the seed untouched, so a run plays as it did")
	c.db = own
	# The slate (30 October): the domain's bosses as content lists them, a stand-in last while
	# the domain has fewer than three of its own.
	var db := c.db
	var three: Array = Array(db.bosses_of(fid))
	assert_true(three.size() >= 2, "each domain fields two bosses or more since the slate landed")
	for city in c.cities.values():
		city.rift = {}   # no open rift showing one, so the run's ended bosses alone narrow the draw
	var drawn: Array = []
	for k in range(three.size()):
		var id := c.draw_boss(fid)
		assert_false(drawn.has(id), "never one the domain has ended: %s" % id)
		drawn.append(id)
		c.bosses_ended[fid] = drawn.duplicate()
	assert_true(three.has(c.draw_boss(fid)), "every one ended: any of them")
	c.bosses_ended.clear()
	c.cities[front].rift = c._rift(fid, "", false)
	var shown := str(c.front(front)["boss"])
	var second := str(c.cities.keys()[1]) if str(c.cities.keys()[0]) == front else str(c.cities.keys()[0])
	c.cities[second].rift = c._rift(fid, "", false)
	assert_true(str(c.front(second)["boss"]) != shown, "two open rifts of a domain show two bosses")
	c.cities[second].rift = {}
	var b := _battle(c, front)
	assert_eq(str(b.lineup[0]), shown, "the boss its card named")
	assert_eq(b.map.kind, BattleMap.kind_for_seed(int(b.seed_value)), "on the ground its seed draws")
	assert_eq(b.lineup.size(), 1, "the battle brings one boss")
	assert_true(three.has(str(b.lineup[0])), "one of the domain's")
	var boss := str(b.lineup[0])
	assert_eq(b.boss.display_name, str(db.foes[boss]["name"]), "named after it, with its capitals")
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_eq(c.bosses_ended.get(fid, []), [boss], "its domain has ended it")
	assert_true(SaveGame.save_campaign(c, TMP), "saved")
	var c2 := SaveGame.load_campaign(TMP)
	assert_eq(c2.bosses_ended.get(fid, []), [boss], "and the save keeps it")
	SaveGame.clear(TMP)


func test_the_run_saves_and_resumes_between_battles_and_mid_battle() -> void:
	var c := _run(9)
	var b := _battle(c)
	b.foes_killed = 3
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	c.roster[0].shop = 1
	assert_false(_offer(c).is_empty(), "the first battle's machines wait on a choice")
	assert_true(SaveGame.save_campaign(c, TMP), "saved between battles")
	var c2 := SaveGame.load_campaign(TMP)
	assert_true(c2 != null, "loaded")
	assert_eq(JSON.stringify(SaveGame.campaign_to_dict(c2)), JSON.stringify(SaveGame.campaign_to_dict(c)), "the same run")
	assert_eq(c2.rewards, c.rewards, "the waiting choices ride in the save")
	# Both go on alike: the random stream came back too.
	_take_all(c)
	_take_all(c2)
	assert_eq(c2.held_chassis(), c.held_chassis(), "the same machine taken")
	assert_eq(c2.blueprints, c.blueprints, "and the same blueprint")
	assert_true(c.pass_turn(), "the turn passes once they are")
	c2.pass_turn()
	assert_eq(JSON.stringify(SaveGame.campaign_to_dict(c2)), JSON.stringify(SaveGame.campaign_to_dict(c)), "and plays on the same")
	# Mid-battle, with a wreck on the battle's books.
	var b3 := _battle(c)
	b3.forced = []
	b3.end_turn()
	var wreck: Unit = b3.mechs()[0]
	_wreck(b3, wreck)
	assert_true(SaveGame.save_campaign(c, TMP), "saved mid-battle")
	var c3 := SaveGame.load_campaign(TMP)
	assert_eq(c3.state, Campaign.BATTLE, "still in battle")
	assert_eq(c3.battle.field.phase, b3.field.phase, "at the same phase")
	assert_eq(c3.battle.field.wrecks.size(), 1, "the wreck kept")
	assert_eq(c3.squad, c.squad, "the same squad")
	_end(c3.battle, Battle.Outcome.VICTORY)
	var r := c3.finish_battle()
	assert_eq(r["wrecked"], [wreck.id], "the resumed battle still knows its wreck")
	SaveGame.clear(TMP)


func test_the_profile_keeps_what_outlives_a_run() -> void:
	var c := _run()
	c.blueprints = ["bp_a"]
	c.won = true
	var p := Profile.new()
	p.absorb(c)
	p.absorb(c)
	assert_eq(p.pool, ["bp_a"], "a find joins the pool once")
	assert_eq(p.tier, 2, "a won run clears a tier")
	assert_eq(p.runs, 2, "runs counted")
	assert_true(p.codex.has(c.roster[0].chassis), "the roster is in the codex")
	assert_true(SaveGame.save_profile(p, TMP_PROFILE), "saved")
	var p2 := SaveGame.load_profile(TMP_PROFILE)
	assert_eq(JSON.stringify(p2.to_dict()), JSON.stringify(p.to_dict()), "loaded alike")
	SaveGame.clear(TMP_PROFILE)


func test_the_bot_plays_a_battle_of_the_run_to_its_end() -> void:
	var c := _run(2)
	var b := _battle(c)
	var bot := BattleBot.make(Policy.GREEDY, 2)
	bot.play(b)
	assert_false(bot.stalled, "the battle ends")
	assert_eq(b.state, Battle.State.DONE, "done")
	assert_true(bot.fights > 0, "it fought")
	var r := c.finish_battle()
	assert_true(["won", "held", "fell"].has(r["result"]), "and the run reads it")


## A machine the bot fields that no volley wrecks (a hull bump the way the runner grants one),
## standing hurt, so a persona's line is already crossed.
func _hurt_tank(db: ContentDB) -> Unit:
	var u := db.make_mech(str(db.default_team(1)[0]))
	u.grant_passive({"id": "test_hull", "name": "Hull", "description": "The test's hull.",
		"effects": [{"trigger": "static", "effect": "add_stat", "stat": "hull", "value": 500}]}, "test")
	u.hull = u.hull_max / 4
	return u


## Park a pack beside a machine so the next fight is at hand: rooted, and pushing unless the
## test wants a hunter.
func _park(b: Battle, sq: Unit, m: Unit, hunting: bool) -> void:
	for n in Hex.neighbors(m.pos):
		if b.field.can_stand(sq, n):
			sq.pos = n
			break
	sq.movespeed = 0
	sq.behaviour = "hunt" if hunting else "push"


## The defence rule (the long wall brief, section 5): a machine is sent at the pack it can stand
## beside this turn that reaches the wall soonest (one on the apron first, then the turns its
## planned walk needs), ties by the larger threat rating, then the nearer, never the sealed boss;
## with none in reach, at the soonest of all.
func test_the_defence_rule_sends_a_machine_at_the_pack_nearest_the_wall() -> void:
	var b := Battle.new(3)
	var m := Unit.mech(1, "M", Vector2i.ZERO, 5)
	b.setup([m], "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
	quiet_start(b)
	var row := b.field.apron_row()
	var col := Hex.axial_to_offset(m.pos).x
	for sq in b.field.packs():
		if not sq.is_boss:
			b.field.units.erase(sq)
	var mk := func(c: int, r: int, squad: int, name: String) -> Unit:
		var p := b.field.add_unit(Unit.pack(0, name, Hex.offset_to_axial(c, r), "marsh", 2, 3, "revenant"))
		p.behaviour = "push"
		p.squad = squad
		return p
	var at_wall: Unit = mk.call(col - 2, row, 1, "at the wall")
	var next_turn: Unit = mk.call(col + 2, row - 2, 3, "a move out")
	var walks := b.field.plan_walks()
	assert_eq(BattleBot.turns_to_wall(b, at_wall, walks[at_wall.id]), 0, "on the apron: none")
	assert_eq(BattleBot.turns_to_wall(b, next_turn, walks[next_turn.id]), 1, "its walk ends there: one")
	assert_eq(BattleBot.soonest(b, walks, m, true), at_wall, "the pack at the wall first, whatever its rating")
	b.field.units.erase(at_wall)
	var far: Unit = mk.call(col - 3, row - 2, 1, "a patrol a move out")
	walks = b.field.plan_walks()
	assert_eq(BattleBot.soonest(b, walks, m, true), next_turn, "a tie on the turns goes to the larger rating")
	far.squad = 3
	next_turn.pos = Hex.offset_to_axial(col + 4, row - 2)
	walks = b.field.plan_walks()
	assert_eq(BattleBot.soonest(b, walks, m, true), far if Battlefield.unit_distance(m, far) < Battlefield.unit_distance(m, next_turn) else next_turn, "and a tie on both to the nearer")
	assert_false(BattleBot.soonest(b, walks, m, true) == b.boss, "never the sealed boss")
	var deep: Unit = mk.call(col, 3, 4, "deep")
	b.field.units.erase(far)
	b.field.units.erase(next_turn)
	walks = b.field.plan_walks()
	assert_eq(BattleBot.soonest(b, walks, m, true), null, "nothing in reach this turn")
	assert_eq(BattleBot.soonest(b, walks, m, false), deep, "so it walks toward the soonest of all")
	assert_eq(BattleBot.turns_to_wall(b, deep, walks[deep.id]), 1 + int(ceil(float(row - Hex.axial_to_offset(walks[deep.id].end).y) / 2.0)), "the rows past its walk at its own pace")


## The plain player takes the field's loot when it has nothing to fight (7 November): a machine with
## no pack in reach this turn ends its move on a cache its move reaches, the nearest, the higher kind
## on a tie, and claims it as the turn ends.
func test_the_defence_rule_takes_a_cache_when_no_pack_is_in_reach() -> void:
	var b := Battle.new(3)
	var m := Unit.mech(1, "M", Vector2i.ZERO, 5)
	b.setup([m], "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
	quiet_start(b)
	for sq in b.field.packs():
		if not sq.is_boss:
			b.field.units.erase(sq)
	b.forced = []
	b.field.caches.clear()
	var by_d := {}
	for h in b.destinations_for(m).keys():
		var d := Hex.distance(m.pos, h)
		if d >= 1:
			if not by_d.has(d):
				by_d[d] = []
			(by_d[d] as Array).append(h)
	var ds: Array = by_d.keys()
	ds.sort()
	assert_true(ds.size() >= 2 and (by_d[ds[0]] as Array).size() >= 2, "hexes at two distances in its reach")
	var near_a: Vector2i = by_d[ds[0]][0]
	var near_b: Vector2i = by_d[ds[0]][1]
	var far: Vector2i = by_d[ds[ds.size() - 1]][0]
	b.field.caches = [{"id": 1, "tier": 3, "pos": far, "flattened": false}, {"id": 2, "tier": 1, "pos": near_a, "flattened": false}]
	assert_eq(BattleBot.cache_in_reach(b, m), near_a, "the nearest cache its move reaches, whatever the farther one's kind")
	b.field.caches.append({"id": 3, "tier": 2, "pos": near_b, "flattened": false})
	assert_eq(BattleBot.cache_in_reach(b, m), near_b, "between two as near, the higher kind")
	var bot := BattleBot.make(Policy.GREEDY, 2)
	bot.take_turn(b)
	assert_eq(m.pos, near_b, "it ends its move there")
	b.forced = []
	b.end_turn()
	assert_eq(b.loot.size(), 1, "and claims it as the turn ends")
	assert_eq(int(b.loot[0]["tier"]), 2, "that one")


## The pressure ratio (the long wall brief, section 5): the threat ratings of the packs at the wall
## or reaching it this coming enemy turn, over the machines standing; a formation and a patrol
## against four machines read 1.0, two formations 1.5, a pack far out nothing.
func test_the_pressure_ratio_reads_what_reaches_the_wall_this_turn() -> void:
	var b := Battle.new(3)
	var team: Array = []
	for n in range(4):
		team.append(Unit.mech(n + 1, "M%d" % n, Vector2i.ZERO, 3))
	b.setup(team, "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
	quiet_start(b)
	for sq in b.field.packs():
		if not sq.is_boss:
			b.field.units.erase(sq)
	var row := b.field.apron_row()
	var formation := b.field.add_unit(Unit.pack(0, "formation", Hex.offset_to_axial(0, row), "marsh", 2, 6, "revenant"))
	formation.squad = 3
	var patrol := b.field.add_unit(Unit.pack(0, "patrol", Hex.offset_to_axial(8, row - 2), "marsh", 2, 3, "revenant"))
	patrol.squad = 1
	var far := b.field.add_unit(Unit.pack(0, "far", Hex.offset_to_axial(4, 4), "marsh", 2, 3, "revenant"))
	far.squad = 3
	for p in [formation, patrol, far]:
		p.behaviour = "push"
	assert_eq(BattleBot.pressure(b), 1.0, "a formation at the wall and a patrol arriving, against four: the three and one")
	patrol.squad = 3
	assert_eq(BattleBot.pressure(b), 1.5, "two formations: a split short")
	b.field.units.erase(b.mechs()[3])
	assert_eq(BattleBot.pressure(b), 2.0, "over three machines")


## The campaign bot fights every fight out (the long wall brief 3.5: there is no withdrawal, so
## the withdrawing persona went with it): a fight it is losing ends in the machine's wreck or the
## pack's fall, never withdrawn from.
func test_the_bot_fights_every_fight_out() -> void:
	var db := ContentDB.load_default()
	var fac := db.default_faction()
	var foe := str(db.spawn_table(fac, 1)[0][0])
	var b := Battle.new(4)
	b.with_boss = false
	b.formation = [[foe, 8]]
	var u := _hurt_tank(db)
	b.setup([u], fac)
	var sq: Unit = b.field.packs()[0]
	_park(b, sq, u, false)
	var bot := BattleBot.make(Policy.GREEDY, 4)
	bot.take_turn(b)
	assert_eq(bot.fights, 1, "one fight")
	var wrecked := u.hull <= 0 or not b.field.units.has(u)
	var felled := not b.field.units.has(sq)
	assert_true(wrecked != felled, "fought to its end: the machine wrecked or the pack fallen, one of them")
	assert_eq(bot.fights_won == 1, felled, "won exactly when the pack fell")


## A hunter's catch is fought first, and to its end, as every fight is.
func test_the_bot_fights_out_a_hunters_catch() -> void:
	var db := ContentDB.load_default()
	var fac := db.default_faction()
	var hunter := ""   # the lead of a composition that hunts (the composition says so, 8 November)
	for fid in db.factions.keys():
		for c in db.compositions(str(fid), 1, "patrol"):
			if hunter.is_empty() and c.has("hunts"):
				hunter = str(c["members"][0][0])
	assert_false(hunter.is_empty(), "a hunting patrol in content")
	var b := Battle.new(4)
	b.with_boss = false
	b.formation = [[hunter, 3]]
	var u := _hurt_tank(db)
	b.setup([u], fac)
	var sq: Unit = b.field.packs()[0]
	_park(b, sq, u, true)
	b.forced = b.field.forced_fights()
	assert_eq(b.forced.size(), 1, "the hunter has caught the machine")
	var bot := BattleBot.make(Policy.GREEDY, 4)
	bot.take_turn(b)
	assert_true(bot.fights >= 1, "the catch was fought")
	assert_true(b.forced.is_empty() or b.outcome != Battle.Outcome.NONE, "the catch is answered")


## A catch with two free machines: [the battle, the prey, the hunter, one that must walk to stand
## beside the hunter and can, one that cannot reach it this turn].
func _a_catch_with_helpers() -> Array:
	var db := ContentDB.load_default()
	var team: Array = []
	for id in ["badger", "clydesdale", "kite"]:
		team.append(db.make_mech(id))
	var b := Battle.new(3)
	b.setup(team, "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
	quiet_start(b)
	var prey: Unit = b.mechs()[0]
	var near: Unit = b.mechs()[1]
	var far: Unit = b.mechs()[2]
	var hunter: Unit = b.field.packs().filter(func(sq: Unit) -> bool: return not sq.is_boss)[0]
	_park(b, hunter, prey, true)
	hunter.hunts = "nearest"
	hunter.prey = prey.id
	for sq in b.field.packs():
		if sq != hunter and not sq.is_boss:
			sq.behaviour = "push"   # the one catch
	var placed := {}
	for h in b.map.all_hexes():
		var d := Hex.distance(h, hunter.pos)
		if not placed.has("near") and d == 3 and Hex.distance(h, prey.pos) > 1 and b.field.can_stand(near, h):
			near.pos = h
			placed["near"] = true
		elif not placed.has("far") and d >= 12 and b.field.can_stand(far, h):
			far.pos = h
			placed["far"] = true
	b._new_turn()
	return [b, prey, hunter, near, far]


## Each catch is joined by the free machines that can reach it (Ryan, 20 December: "fix the bot so
## free Frames join each catch"): one that must walk to the hunter is ordered onto it, walking there
## as a tap on the hunter orders it, and fights the catch; one that cannot reach it this turn keeps
## its place and its action for after the catches.
func test_the_bots_free_machines_join_each_catch() -> void:
	var laid := _a_catch_with_helpers()
	var b: Battle = laid[0]
	var prey: Unit = laid[1]
	var hunter: Unit = laid[2]
	var near: Unit = laid[3]
	var far: Unit = laid[4]
	assert_eq(b.catchers_of(prey), [hunter], "caught")
	var walk := b.attack_hex(near, hunter)
	assert_true(walk != Battlefield.NO_HEX and walk != near.pos, "one helper must walk to stand beside the hunter, and can")
	assert_eq(b.attack_hex(far, hunter), Battlefield.NO_HEX, "the other cannot reach it this turn")
	var start := far.pos
	BattleBot.catch_orders(b)
	assert_eq(b.order_of(near), hunter, "the one that can is ordered onto the hunter")
	assert_eq(Battlefield.unit_distance(near, hunter), 1, "beside it")
	assert_eq(b.order_of(far), null, "the one that cannot is not")
	assert_eq(far.pos, start, "and stays where it stood")
	var sk := b.engage()
	assert_true(sk != null and sk.packs.has(hunter), "ENGAGE opens the catch")
	assert_true(sk.mechs.any(func(ms) -> bool: return ms.unit == near), "the helper in it")
	assert_false(sk.mechs.any(func(ms) -> bool: return ms.unit == far), "the far one not")
	assert_eq(b.actions_left(far), 1, "its action kept for after the catch")
	# The bot's turn plays the same: the catch fought by its prey and the helper.
	var again := _a_catch_with_helpers()
	var bot := BattleBot.make(Policy.GREEDY, 4)
	bot.take_turn(again[0])
	assert_eq(int(bot.fight_sizes[0][0]), 2, "the bot's turn fights the catch with both")


func test_the_council_pays_favour_for_a_win_docked_for_gate_damage() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	var b := _battle(c)
	b.field.gate_hp = c.cities[front].gate - 30   # the gate took 30 in the battle
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	var fee := maxi(0, Campaign.FAVOUR_PER_WIN - 30 * Campaign.FAVOUR_DOCK)
	assert_eq(r["favour"], fee, "the fee, docked for the damage")
	assert_eq(c.favour, Campaign.START_FAVOUR + fee, "paid")
	assert_eq(c.cities[front].gate, Campaign.CITY_GATE, "and the siege is lifted all the same")


func test_a_battle_not_won_pays_no_favour() -> void:
	var c := _run()
	var b := _battle(c)
	quiet_start(b)
	_thin(b)   # one pack left to walk on the wall, so the wipe's strikes leave the city standing
	for u in b.mechs():
		_wreck(b, u)
	b.foes_killed = 3
	b.menace_killed = 100
	_end(b, Battle.Outcome.WRECKED)
	var r := c.finish_battle()
	assert_eq(r["result"], "held", "the city held")
	assert_eq(r["favour"], 0, "no Favour for a battle not won")
	assert_eq(c.favour, Campaign.START_FAVOUR, "nothing paid")
	assert_true(c.salvage > Campaign.START_SALVAGE, "though its kills keep their salvage")


## The run's Sponsorship tallies (the bible's row): each battle's measures added at its end,
## kept through a save, and read for each maker through the measure its content names.
func test_the_run_tallies_each_makers_sponsorship_measure() -> void:
	var c := _run(9)
	var b := _battle(c)
	b.sponsorship = {"hexes_moved": 12, "guarded": 40, "damaging_spends": 5, "quiet_spends": 2}
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_eq(int(c.sponsorship["hexes_moved"]), 12, "a battle's hexes")
	var by_maker := c.sponsorship_by_maker()
	for id in c.db.makers.keys():
		var measure := str(c.db.makers[id].get("sponsorship", ""))
		if measure.is_empty():
			assert_false(by_maker.has(id), "a maker that names no measure has none")
		else:
			assert_eq(int(by_maker[id]), int(b.sponsorship[measure]), "%s reads its own measure, %s" % [id, measure])
	assert_true(SaveGame.save_campaign(c, TMP), "saved")
	var c2 := SaveGame.load_campaign(TMP)
	assert_eq(c2.sponsorship, c.sponsorship, "kept through a save")
	SaveGame.clear(TMP)


## The party (the bible's section 9): dealt as the run starts, one hero to each domain from its
## bench, the front jobs and the back as even as the benches allow, the same for the same
## seed, and kept through a save.
func test_the_party_is_dealt_from_the_benches_front_and_back_evenly() -> void:
	var db := ContentDB.load_default()
	var domains: Array = []
	for fid in db.factions.keys():
		if not db.bench_of(str(fid)).is_empty():
			domains.append(str(fid))
	var seen := {}
	for s in range(1, 13):
		var c := _run(s)
		assert_eq(c.party.keys().size(), domains.size(), "a hero for every domain with a bench")
		var back := 0
		for fid in c.party.keys():
			var h := str(c.party[fid])
			assert_true(db.bench_of(str(fid)).has(h), "%s is from its domain's bench" % h)
			back += 1 if str(db.foes[h].get("rank", "front")) == "back" else 0
			seen[h] = true
		assert_true(absi(c.party.size() - 2 * back) <= _evenest_gap(db, domains), "front and back as even as the benches allow")
		assert_eq(c.party, _run(s).party, "the same seed deals the same party")
	assert_true(seen.size() > domains.size(), "the deal varies with the seed")
	var c := _run(9)
	assert_true(SaveGame.save_campaign(c, TMP), "saved")
	assert_eq(SaveGame.load_campaign(TMP).party, c.party, "the deal kept through a save")
	SaveGame.clear(TMP)


## The least front-back gap any deal of one hero a domain allows.
func _evenest_gap(db: ContentDB, domains: Array) -> int:
	var gaps := [0]
	for fid in domains:
		var grown := []
		for g in gaps:
			for h in db.bench_of(fid):
				grown.append(int(g) + (-1 if str(db.foes[h].get("rank", "front")) == "back" else 1))
		gaps = grown
	var best := 1 << 30
	for g in gaps:
		best = mini(best, absi(int(g)))
	return best


## A domain's final (the bible's section 9): fought against its dealt hero with its wildlife in
## the other columns, won when the hero falls, and then the domain is thinned.
func test_a_final_is_fought_against_the_dealt_hero_with_its_wildlife() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	var fid := str(c.party.keys()[0])
	c.cities[front].rift = c._rift(fid, "", true)
	var b := _battle(c, front)
	assert_eq(b.boss.lineup, [str(c.party[fid])], "the dealt hero commands the rift")
	assert_eq(b.boss.foe_id, "", "its wildlife unnamed: the tier's own units (26 October)")
	assert_eq(b.boss.strength, b.columns - 1, "in the other columns, none grown by the tier (7 November)")
	var wild := c.db.foes_for(b.boss).filter(func(f) -> bool: return f.escorts)
	assert_eq(wild.size(), b.boss.strength, "unpacked beside the hero")
	for f in wild:
		assert_eq(c.db.faction_of_foe(f.content_id), fid, "its domain's units")
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_true(r["final"], "the report says it was the final")
	assert_true(c.finals_won.has(fid), "won: the domain is thinned")


## A domain's final is set by its third boss beaten (Ryan, 26 October: "If the final is set,
## then all open rifts should change to show the final as the boss in the mission select"):
## every standing city's rift it leads turns final at once, its dealt hero the boss; a rift it
## guests and a fallen city's stay as they are, and a rift it leads after is dealt final.
func test_a_third_boss_beaten_turns_every_open_rift_its_domain_leads_final() -> void:
	var c := _run()
	var fid := str(c.party.keys()[0])
	var other := ""
	for f in c.db.factions.keys():
		if str(f) != fid:
			other = str(f)
			break
	var ids: Array = []
	for city in c.cities.values():
		if not city.capital:
			ids.append(city.id)
	assert_true(ids.size() >= 4, "four cities around the capital")
	var won_at: String = ids[0]
	var led: String = ids[1]
	var guested: String = ids[2]
	var fallen: String = ids[3]
	c.bosses_beaten[fid] = Campaign.FINAL_AFTER - 1
	c.cities[won_at].rift = c._rift(fid, "", false)
	c.cities[led].rift = c._rift(fid, other, false)   # opened before the third boss fell
	c.cities[guested].rift = c._rift(other, fid, false)
	c.cities[fallen].rift = c._rift(fid, "", false)
	c.cities[fallen].fallen = true
	c.cities[fallen].gate = 0
	var b := _battle(c, won_at)
	assert_ne(b.boss.lineup, [str(c.party[fid])], "the third is a boss, not the final")
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_false(r["final"], "the report says it was no final")
	assert_eq(int(c.bosses_beaten[fid]), Campaign.FINAL_AFTER, "the third boss beaten")
	assert_eq(r["finals"], [led], "the report names the rift turned final")
	assert_true(bool(c.cities[led].rift.get("final", false)), "the rift it leads turns final at once")
	assert_eq(str(c.cities[led].rift.get("guest", "")), other, "its guest kept")
	assert_false(bool(c.cities[guested].rift.get("final", false)), "a rift it only guests keeps its own lead's boss")
	assert_false(bool(c.cities[fallen].rift.get("final", false)), "a fallen city's rift stays as it was")
	assert_false(c.finals_won.has(fid), "the domain stands until its final is won")
	var b2 := _battle(c, led)
	assert_eq(b2.boss.lineup, [str(c.party[fid])], "the battle there is its final: the dealt hero commands it")
	var turned := false
	for i in range(80):
		var rift := c._roll_rift("")
		if str(rift["faction"]) == fid:
			turned = true
			assert_true(bool(rift["final"]), "a rift it leads after is dealt final")
	assert_true(turned, "and some rift it leads was rolled")


## A beaten domain's other rifts close (Ryan, 26 October: "if a domain gets beat, other rifts
## for that domain should close"): its final won, every standing city whose rift it leads is
## free of it at once, quiet for a turn as a won city is, its gate as it stood (only a win
## restores one) and nothing paid; a rift it only guests keeps it, a fallen city's rift stays as
## it is, and the domain guests no new rift.
func test_a_won_final_closes_its_domains_other_rifts() -> void:
	var c := _run()
	var fid := str(c.party.keys()[0])
	var other := ""
	for f in c.db.factions.keys():
		if str(f) != fid:
			other = str(f)
			break
	var ids: Array = []
	for city in c.cities.values():
		if not city.capital:
			ids.append(city.id)
	assert_true(ids.size() >= 4, "four cities around the capital")
	var won_at: String = ids[0]
	var led: String = ids[1]
	var guested: String = ids[2]
	var fallen: String = ids[3]
	c.cities[won_at].rift = c._rift(fid, "", true)
	c.cities[led].rift = c._rift(fid, other, true)   # a second final, opened before the first was won
	c.cities[led].gate = 100
	c.cities[guested].rift = c._rift(other, fid, false)
	c.cities[fallen].rift = c._rift(fid, "", false)
	c.cities[fallen].fallen = true
	c.cities[fallen].gate = 0
	var salvage := c.salvage
	var favour := c.favour
	var b := _battle(c, won_at)
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_true(c.finals_won.has(fid), "the domain is beaten")
	assert_eq(r["closed"], [led], "its other rift closes with its final")
	assert_true(c.cities[led].rift.is_empty(), "no rift reopens there on the turn it closed")
	assert_eq(c.cities[led].gate, 100, "its gate as it stood: neither restored nor bled")
	assert_eq(c.salvage - salvage, int(r["salvage"]), "nothing paid for the closure but the battle's own salvage")
	assert_eq(c.favour - favour, int(r["favour"]), "and its Favour")
	assert_eq(str(c.cities[guested].rift.get("guest", "")), fid, "a rift it only guests keeps it")
	assert_eq(str(c.cities[fallen].rift.get("faction", "")), fid, "a fallen city's rift stays as it was")
	assert_false(c.fronts().has(fallen), "and is no front")
	c.convergence = Campaign.TIER_EVERY * Campaign.GUEST_TIER
	for i in range(60):
		var rift := c._roll_rift("")
		assert_true(str(rift["faction"]) != fid and str(rift["guest"]) != fid, "a beaten domain leads and guests no new rift")


## The finale (the bible's section 9): the dealt party promoted, a column a domain, and a domain
## whose final was won leaves its column to a standing domain's boss.
func test_the_finale_is_the_party_promoted_a_beaten_heros_column_to_a_standing_boss() -> void:
	var c := _past_the_first(_run())
	var line := c.finale_line()
	var want: Array = []
	for fid in c.db.factions.keys():
		want.append(c.db.promoted_form(str(c.party.get(fid, ""))))
	assert_eq(line, want, "every domain standing: the party, promoted")
	var beaten := str(c.db.factions.keys()[0])
	c.finals_won = [beaten]
	line = c.finale_line()
	var bosses: Array = []
	for fid in c.db.factions.keys():
		if str(fid) != beaten:
			bosses.append_array(c.db.bosses_of(str(fid)))
	assert_true(bosses.has(str(line[0])), "the beaten hero's column goes to a standing domain's boss")
	assert_eq(line.slice(1), want.slice(1), "the rest of the party stands in line")
	c.convergence = Campaign.FINALE_AT - 1
	c.pass_turn()
	var b := _battle(c)
	assert_eq(b.boss.lineup.size(), c.db.factions.size(), "the line at the capital: a column a domain")
	assert_eq(b.boss.display_name, Templates.say("unit.party"), "and it goes by the party")
	assert_false(bool(c.capital().rift.get("final", true)), "the capital's is the finale, never a final")


## Bosses scale to the battle's tier (Ryan, 25 and 26 October: "scaling stats and upgrading the
## escort"; ContentDB.BOSS_TIERS): a boss unit's commanders take the tier's HP and attack, and its
## escort is the tier's curated composition, never grown by count (Ryan, 7 November: "packs don't
## auto scale, so why would a bosses? Should be treated the same way"): with none written for the
## tier it stands alone, and a named escort is kept as named.
func test_a_boss_unit_stands_at_its_battles_tier() -> void:
	var shared := ContentDB.load_default()
	var faction := ""
	var boss_id := ""
	for fid in shared.factions.keys():
		for bid in shared.bosses_of(str(fid)):
			if not shared.escort_composition(str(fid), 3, str(bid)).is_empty() and boss_id.is_empty():
				faction = str(fid)
				boss_id = str(bid)
	assert_false(boss_id.is_empty(), "a boss with a curated escort at tier three")
	var hp: Array = []
	for t in range(ContentDB.BOSS_TIERS.size()):
		var b := Battle.new(3)
		b.tier = t
		b.lineup = [boss_id]
		b.setup([], faction)
		assert_true(b.boss != null, "the boss takes the field")
		assert_eq(b.boss.boss_tier, t, "the unit stands at the battle's tier")
		var foes := shared.foes_for(b.boss)
		var cmd: Foe = foes.filter(func(f) -> bool: return f.commands)[0]
		var s := ContentDB.boss_tier(t)
		assert_eq(cmd.hp_max, roundi(int(shared.foes[boss_id]["hp"]) * float(s["hp"])), "its HP at the tier")
		assert_eq(cmd.hp, cmd.hp_max, "whole")
		assert_eq(cmd.attack, int(shared.foes[boss_id]["attack"]) + int(s["attack"]), "its attack at the tier")
		hp.append(cmd.hp_max)
		var escorts := foes.filter(func(f) -> bool: return f.escorts)
		var curated := shared.escort_composition(faction, t + 1, boss_id)
		var want := 0
		for m in curated.get("members", []):
			want += int(m[1])
		assert_eq(escorts.size(), want, "tier %d's escort: its curated composition's members, no more" % (t + 1))
		for f in escorts:
			assert_eq(f.hp_max, int(shared.foes[f.content_id]["hp"]), "the rank and file never inflated")
	assert_true(hp[0] < hp[1] and hp[1] < hp[2], "a harder boss each tier")
	# With no curated escort for its tier, a boss stands alone: nothing grows one (a copy of the
	# content with the escorts taken out; the shared content is never written to).
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	db.factions[faction]["compositions"] = Array(db.factions[faction].get("compositions", [])).filter(func(c) -> bool: return str(c.get("size", "")) != "escort")
	var bare := Battle.new(3)
	bare.db = db
	bare.tier = 2
	bare.lineup = [boss_id]
	bare.setup([], faction)
	assert_eq(bare.boss.strength, 0, "no escort at tier three when none is written")
	assert_true(db.foes_for(bare.boss).all(func(f) -> bool: return not f.escorts), "the boss alone")
	# A named escort is a hand-tailored one, kept as named.
	var spawn_foe := ""
	for e in db.spawn_table(faction, 3):
		if int(db.foes[str(e[0])].get("size", 1)) == 1 and spawn_foe.is_empty():
			spawn_foe = str(e[0])
	var named := Battle.new(3)
	named.db = db
	named.tier = 2
	named.escort = [spawn_foe, 1]
	named.setup([], faction)
	var kept := db.foes_for(named.boss).filter(func(f) -> bool: return f.escorts)
	assert_eq(kept.size(), 1, "its own count, never grown by the tier")
	assert_eq(kept[0].content_id, spawn_foe, "of the foe it names")
	var c := Campaign.new(5)
	c.convergence = Campaign.TIER_EVERY * 2
	assert_eq(c.tier(), 2, "the Convergence at tier three")
	var front := str(c.fronts()[0])
	c.cities[front].rift["tier"] = c.tier()   # a rift opened now: it carries the tier (locked, 30 October)
	var uids: Array = c.ready_machines().slice(0, 1).map(func(m) -> int: return m.uid)
	var b2 := c.start_battle(front, uids)
	assert_eq(b2.tier, 2, "the campaign hands its tier to the battle")
	assert_eq(b2.boss.boss_tier, 2, "and its boss stands at it")


## A battle fields its domain's packs at its tier (the ladder's brief, D3; 28 October): the tide's
## lists hold the lead's and the guest's packs of that tier which the ramp's gate holds, each by
## its rating, their hunting patrols apart, and nothing of another tier; and every pack on the map
## at the start is one of them.
func test_a_battle_fields_the_compositions_of_its_tier() -> void:
	var db := ContentDB.load_default()
	var facs: Array = db.factions.keys()
	for t in range(3):
		var b := Battle.new(3)
		b.tier = t
		b.guest = str(facs[1])
		b.setup([db.make_mech(str(db.default_team()[0]))], str(facs[0]))
		var hunters: Array = b.field.hunters.map(func(c) -> String: return str(c["id"]))
		var listed := 0
		for fid in [facs[0], facs[1]]:
			var packs := tide_packs(db, str(fid), t + 1, b.ramp)
			for r in packs.keys():
				var list: Array = (b.field.graded.get(r, []) as Array).map(func(c) -> String: return str(c["id"]))
				for id in packs[r]:
					listed += 1
					assert_true(list.has(str(id)), "tier %d's %s, which the ramp's gate holds, in the tide's list for %d" % [t + 1, str(id), int(r)])
			for c in db.compositions(str(fid), t + 1, "patrol", b.ramp):
				if not str(c.get("hunts", "")).is_empty():
					listed += 1
					assert_true(hunters.has(str(c["id"])), "tier %d's %s, which hunts, among the tide's hunting packs" % [t + 1, str(c["id"])])
		assert_eq(tide_lists(b.field).size(), listed, "tier %d: and the tide holds nothing else" % (t + 1))
		var ids: Array = []
		for fid in [facs[0], facs[1]]:
			for size in ["formation", "patrol"]:
				ids.append_array((db.compositions(str(fid), t + 1, size) + db.compositions(str(fid), t + 1, size, -1, ContentDB.GRADED)).map(func(c) -> String: return str(c["id"])))
		var stood := 0
		for u in b.field.packs():
			if not u.is_boss:
				stood += 1
				assert_true(ids.has(u.composition), "%s on the field is one of tier %d's compositions, the lead's or the guest's" % [u.composition, t + 1])
		assert_true(stood > 0, "tier %d: the opening stands its packs" % (t + 1))


## An escort's units are the foes of its domain's spawn list at the battle's tier (the ladder's
## brief, D3, 28 October), else of the highest tier's list under it; a unit's own `tier` decides
## nothing.
func test_an_escort_is_drawn_from_its_tiers_list() -> void:
	var db := ContentDB.new()   # its own copy: a tier's list is dropped below
	db.load_dir(ContentDB.DIR)
	var faction := str(db.factions.keys()[0])
	for t in range(3):
		var units: Array = []
		for e in db.spawn_table(faction, t + 1):
			if not units.has(str(e[0])) and int(db.foes[str(e[0])].get("size", 1)) == 1:
				units.append(str(e[0]))
		var drawn: Array = db.escort_units(faction, t, units.size()).map(func(f) -> String: return f.content_id)
		assert_eq(drawn, units, "tier %d draws its own list, in spawn order" % (t + 1))
	var tier_two: Array = db.spawn_table(faction, 2)
	var comps: Array = db.factions[faction]["compositions"]
	for c in comps:   # tier three's compositions dropped: the tier has no list and nothing stands in (8 November)
		c["tiers"] = (c.get("tiers", [1]) as Array).filter(func(t) -> bool: return int(t) != 3)
	db.factions[faction]["compositions"] = comps.filter(func(c) -> bool: return not (c["tiers"] as Array).is_empty())
	assert_true(db.spawn_table(faction, 3).is_empty(), "a tier with no list has none: nothing stands in from the tier below")
	assert_true(db.escort_units(faction, 2, 1).is_empty(), "and no escort is drawn from another tier's")
	var first: Dictionary = db.foes[str(tier_two[0][0])]
	first["tier"] = 3
	assert_eq(db.escort_units(faction, 1, 1)[0].content_id, str(tier_two[0][0]), "a unit's own tier decides nothing")
