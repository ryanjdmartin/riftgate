extends TestCase

## The run between battles (bible sections 3 and 10; the rules of 6 October; the economy pass,
## docs/economy_pass.md): cities and their gates, rifts as fronts, what a battle's end does to the
## city, the roster and the purse, the turn's bleed, a fall's toll on the capital, the finale, the
## hangar's verbs, the shelf, and the run and profile saves. Battles are forced to their ends here; the bot plays one for real once.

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


## Take the first choice of every reward a won battle owes (the maker's offer).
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
	c.history.append({"turn": 0, "result": "withdrew"})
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
	var offered := Campaign.draft_choices(db, 5)
	for m in c.roster:
		assert_eq(db.chassis_tier(m.chassis), 1, "%s is a tier-one chassis" % m.chassis)
		assert_true(offered.has(m.chassis), "%s was in the draft" % m.chassis)
	assert_eq(c.salvage, Campaign.START_SALVAGE, "starting salvage: the one purse")
	assert_true(not c.buildable().is_empty(), "the basics are built from the start")
	for cid in c.buildable():
		assert_true(db.is_basic(cid), "%s is a basic" % cid)


func test_the_draft_offers_one_tier_one_machine_from_each_city_maker() -> void:
	var db := ContentDB.load_default()
	var seen := {}
	for seed_value in range(1, 41):
		var offered := Campaign.draft_choices(db, seed_value)
		var makers := {}
		for id in offered:
			var mk := str(db.chassis[id].get("maker", ""))
			assert_eq(db.chassis_tier(id), 1, "%s is tier one" % id)
			assert_true(mk != db.capital_maker(), "the capital's maker never offers")
			assert_true(not makers.has(mk), "one machine a maker")
			makers[mk] = true
			seen[id] = true
		assert_true(offered.size() >= Campaign.START_MACHINES, "enough to take a full start")
		assert_eq(Campaign.draft_choices(db, seed_value), offered, "a seed always offers the same")
	var city_tier_one := 0
	for id in db.chassis_of_tier(1):
		if str(db.chassis[id].get("maker", "")) != db.capital_maker() and db.chassis_runnable(id):
			city_tier_one += 1
	assert_eq(seen.size(), city_tier_one, "across seeds every city maker's tier-one machine the engine can field is offered")


## The mechanics audit (25 October): the draft drew on the run's own stream, so the runner's
## random pick of three reread Minerva's offer and the Polar Bear started every run it was
## offered. On a stream of its own, an offered machine sits a run out as often as any other. Read
## over 200 seeds: three picked of four makers' offers, a maker's slot sits out a quarter of the
## runs, and a maker of four tier ones (Wainwright & Sutler's since 26 November) offers each a
## quarter of them, so 60 seeds left a machine offered a dozen times and never sat out.
func test_the_runners_pick_never_rereads_the_offer() -> void:
	var db := ContentDB.load_default()
	var sat_out := {}
	for seed_value in range(1, 201):
		var offered := Campaign.draft_choices(db, seed_value)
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


func test_the_draft_never_deals_a_planned_chassis() -> void:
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
		var offered := Campaign.draft_choices(db, seed_value)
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
	var offered := Campaign.draft_choices(db, 5)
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
	assert_eq(c.start_battle(front, [m.uid, m.uid]), null, "no Frame deploys twice")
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
	b.menace_by = {faction: 350}
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_eq(r["result"], "won", "won")
	assert_eq(int(r["gate_left"]), 60, "the report keeps the gate as the battle left it")
	assert_eq(c.cities[front].gate, Campaign.CITY_GATE, "the gate is restored to full")
	assert_true(c.cities[front].rift.is_empty(), "its rift is closed")
	var kills := (350 * Campaign.SALVAGE_PER_PIP) / ContentDB.MENACE_PER_PIP
	var bonus := Campaign.bonus_for(b.tier, b.field.gate_hp, Campaign.CITY_GATE)   # by the gate still standing
	assert_eq(int(r["kill_salvage"]), kills, "the salvage banks, by the pips of menace killed")
	assert_eq(c.salvage, Campaign.START_SALVAGE + kills + bonus, "and the performance bonus with it")
	assert_eq(Campaign.salvage_for(ContentDB.worth_of(3)), 3 * Campaign.SALVAGE_PER_PIP, "a formation's fall three pips' worth")
	assert_eq(int(c.anathema.get(faction, 0)), 350, "and Anathema takes the menace")
	assert_eq(str(c.reward().get("kind", "")), "offer", "the maker's offer is owed, and no token")
	assert_eq(c.rewards.size(), 1, "the one payment")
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


## Anathema is by the domain whose Sprites fell: a guest's packs pay to the guest's, whichever
## domain leads the rift, in the battle and once the run has banked it, and through a save.
func test_anathema_is_the_fallen_packs_own_domains() -> void:
	var c := _past_the_first(_run())
	c.convergence = Campaign.TIER_EVERY * Campaign.GUEST_TIER
	var id := str(c.fronts()[0])
	c.cities[id].rift = c._rift("marsh", "peak", false)
	var b := _battle(c, id)
	assert_eq([b.faction, b.guest], ["marsh", "peak"], "a rift with a guest")
	var paid := {}
	for domain in ["peak", "marsh"]:
		var sq: Unit = b.field.packs().filter(func(u: Unit) -> bool: return u.faction == domain and not u.is_boss)[0]
		var m: Unit = b.mechs()[paid.size()]
		m.pos = b.field.nearest_standable(m, sq.pos)
		var sk := b.attack(sq, [m])
		assert_true(sk != null, "a fight with a pack of the %s's" % domain)
		sk.begin()
		while not sk.field_foes().is_empty():   # what a fall leaves behind falls too
			for f in sk.field_foes():
				f.hp = 0
			sk._clear_dead()
		sk.outcome = Skirmish.Outcome.VICTORY
		sk.state = Skirmish.State.DONE
		b.finish_skirmish()
		paid[domain] = ContentDB.worth_of(sq.squad)
	assert_eq(b.menace_by, paid, "each to its own domain")
	assert_eq(b.menace_killed, int(paid["peak"]) + int(paid["marsh"]), "and the battle's tally the whole")
	b = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	assert_eq(b.menace_by, paid, "kept with the battle")
	c.battle = b
	_end(b, Battle.Outcome.WITHDRAWN)
	c.finish_battle()
	assert_eq([int(c.anathema.get("peak", 0)), int(c.anathema.get("marsh", 0))], [int(paid["peak"]), int(paid["marsh"])], "and added to the run's")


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


func test_the_first_battle_lost_sends_the_machine_left_in_the_draft() -> void:
	for seed_value in range(1, 9):
		for outcome in [Battle.Outcome.WRECKED, Battle.Outcome.GATE_FALLEN]:
			var c := Campaign.new(seed_value)
			var left := c.draft_left()
			assert_eq(left.size(), 1, "three taken of the draft's four")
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
			assert_eq(fourth.chassis, str(left[0]), "the machine left in the draft")
			assert_eq(fourth.shop, 0, "ready, where the three that fought may sit in the shop")
			assert_true(c.draft_left().is_empty(), "the draft is spent")


## A maker with no machine the roster lacks sends the draft's leftover on a win too, and the
## offer deals what a maker has when it has fewer than three.
func test_a_maker_with_nothing_to_put_up_sends_the_drafts_leftover() -> void:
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
	var left := c.draft_left()
	assert_true(not left.is_empty(), "the draft still holds machines the roster lacks")
	for city in c.cities.values():
		city.rift = {}
	c.cities[maker].rift = c._roll_rift(maker)
	var b := _battle(c, maker)
	_end(b, Battle.Outcome.VICTORY)
	var rep := c.finish_battle()
	assert_eq(rep["result"], "won", "won")
	assert_true(_offer(c).is_empty(), "the maker has nothing to put up")
	assert_eq(str(rep["sent"]), str(left[0]), "so the machine left in the draft comes")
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
	b.menace_killed = 300
	b.loot.append({"kind": "derelict", "tier": 1, "salvage": 15, "components": [], "module": "", "by": 1})
	b.field.gate_hp = 0
	_end(b, Battle.Outcome.GATE_FALLEN)
	var r := c.finish_battle()
	assert_eq(r["result"], "fell", "fell")
	assert_true(c.cities[front].fallen, "the city falls")
	assert_eq(c.salvage, Campaign.START_SALVAGE, "the battle's take is lost: kills and loot alike")
	assert_eq(int(r["bonus"]), 0, "and a battle not won earns no bonus")
	assert_true(not c.fronts().has(front), "a fallen city is no front")
	assert_eq(c.capital().gate, Campaign.CAPITAL_GATE - Campaign.CAPITAL_GATE / Campaign.FALL_SHARE, "it takes a quarter of the capital's gate")


## A squad wiped fells the city (economy_pass.md: "A squad wiped or a gate at nothing fells the
## city and banks nothing"): no strike on the gate, no city held wounded, nothing banked.
func test_a_wipe_fells_the_city_and_banks_nothing() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	var b := _battle(c)
	for u in b.mechs():
		_wreck(b, u)
	b.foes_killed = 4
	b.menace_killed = 200
	var gate := b.field.gate_hp
	_end(b, Battle.Outcome.WRECKED)
	var r := c.finish_battle()
	assert_true(r["wiped"], "a wipe")
	assert_eq(b.field.gate_hp, gate, "no strike on the gate")
	assert_eq(r["result"], "fell", "lost")
	assert_true(c.cities[front].fallen, "the city falls")
	assert_eq(c.salvage, Campaign.START_SALVAGE, "nothing banked")
	assert_true(c.rewards.is_empty(), "no offer")
	assert_eq(c.roster.filter(func(m) -> bool: return m.shop > 0).size(), Campaign.START_MACHINES, "every machine that fought is in the shop")
	assert_eq(c.ready_machines().size(), 1, "the machine the draft sends after a first battle lost is the one ready")


## The withdrawal (the battle's menu; economy_pass.md: it "concedes the city, keeps the machines
## standing and banks the take so far"): only on the player's turn on the map, never in a fight.
func test_a_withdrawal_concedes_the_city_and_banks_the_take_so_far() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	var b := _battle(c)
	var gone: Unit = b.mechs()[0]
	var gone_uid := gone.id
	_wreck(b, gone)
	b.menace_killed = 200
	b.loot.append({"kind": "derelict", "tier": 1, "salvage": 15, "components": c.db.loot_pool(1).slice(0, 1), "module": "", "by": 2})
	b.state = Battle.State.SKIRMISH
	assert_false(b.can_withdraw(), "never inside a fight")
	assert_true(c.withdraw().is_empty(), "the run refuses it too")
	b.state = Battle.State.PLAN
	assert_true(b.can_withdraw(), "on the player's turn on the map")
	var r := c.withdraw()
	assert_eq(r["result"], "withdrew", "withdrawn")
	assert_eq(b.outcome, Battle.Outcome.WITHDRAWN, "the battle ends conceded")
	assert_true(c.cities[front].fallen, "the city falls")
	assert_eq(c.capital().gate, Campaign.CAPITAL_GATE - c.fall_toll(), "and takes its quarter of the capital's gate")
	assert_eq(c.salvage, Campaign.START_SALVAGE + Campaign.salvage_for(200) + 15, "the take so far is banked")
	assert_eq(int(r["bonus"]), 0, "no bonus")
	assert_true(c.rewards.is_empty(), "no offer")
	assert_eq(r["wrecked"], [gone_uid], "the wreck stays a wreck")
	assert_eq(c.machine(gone_uid).shop, Campaign.SHOP_BATTLES, "in the shop")
	for m in c.roster:
		if m.uid != gone_uid:
			assert_eq(m.shop, 0, "a machine standing comes home whole")
	assert_true(c.withdraw().is_empty(), "nothing to withdraw from between battles")


## The performance bonus (economy_pass.md): the city's maker pays a won battle by the rift's tier,
## in the share of the gate standing at the battle's end; damage only ever lowers it, to nothing.
func test_a_won_battle_pays_the_performance_bonus_by_tier_and_the_gate_standing() -> void:
	for t in range(3):
		assert_eq(Campaign.bonus_for(t, 150, 150), int(Campaign.WIN_BONUS[t]), "tier %d's bonus whole at a whole gate" % (t + 1))
		assert_eq(Campaign.bonus_for(t, 75, 150), int(Campaign.WIN_BONUS[t]) / 2, "half at half a gate")
		assert_eq(Campaign.bonus_for(t, 0, 150), 0, "and nothing at no gate")
	assert_true(Campaign.bonus_for(2, 100, 150) >= Campaign.bonus_for(0, 100, 150), "a higher tier pays no less")
	assert_eq(Campaign.bonus_for(0, -20, 150), 0, "never below nothing")
	var c := _run()
	var b := _battle(c)
	b.field.gate_hp = Campaign.CITY_GATE - 40
	b.menace_killed = 100
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_eq(int(r["bonus_full"]), int(Campaign.WIN_BONUS[b.tier]), "the report keeps the whole bonus")
	assert_eq(int(r["bonus"]), Campaign.bonus_for(b.tier, Campaign.CITY_GATE - 40, Campaign.CITY_GATE), "paid less the forty points' share")
	assert_true(int(r["bonus"]) < int(r["bonus_full"]), "damage costs some of it")
	assert_eq(c.salvage, Campaign.START_SALVAGE + Campaign.salvage_for(100) + int(r["bonus"]), "into the purse")
	assert_eq(int(c.ledger.get("bonus", 0)), int(r["bonus"]), "the ledger keeps it")
	# Damage from before the battle counts too: the bonus reads the gate as the battle leaves it.
	var c3 := _run()
	var front3 := str(c3.fronts()[0])
	c3.cities[front3].gate = Campaign.CITY_GATE - 50   # as a front left alone a point would stand
	var b3 := c3.start_battle(front3, c3.ready_machines().map(func(m) -> int: return m.uid))
	b3.field.gate_hp -= 10
	_end(b3, Battle.Outcome.VICTORY)
	var r3 := c3.finish_battle()
	assert_eq(int(r3["bonus"]), Campaign.bonus_for(b3.tier, Campaign.CITY_GATE - 60, Campaign.CITY_GATE), "the fifty lost before the battle and the ten lost in it")
	assert_eq(c3.cities[front3].gate, Campaign.CITY_GATE, "and the win still restores the gate")
	# A win at a gate of one pays next to nothing and takes nothing.
	var c2 := _run()
	c2.salvage = 10
	var b2 := _battle(c2)
	b2.field.gate_hp = 1
	_end(b2, Battle.Outcome.VICTORY)
	var r2 := c2.finish_battle()
	assert_true(int(r2["bonus"]) <= 1, "all but nothing")
	assert_true(c2.salvage >= 10, "and a win never costs salvage")


## Paid repair (economy_pass.md): a damaged city with no rift open is repaired to whole for
## REPAIR_PER_POINT a point, between battles; never the capital, a fallen city or a city under a rift.
func test_a_city_with_no_rift_is_repaired_for_salvage() -> void:
	var c := _run()
	var quiet := ""
	for id in c.cities:
		if not c.cities[id].capital and c.cities[id].rift.is_empty():
			quiet = str(id)
			break
	if quiet == "":   # every city a front: close one as a won final does
		quiet = str(c.fronts()[0])
		c.cities[quiet].rift = {}
	assert_eq(c.repair_price(quiet), 0, "a whole gate has nothing to repair")
	assert_true(not c.repair(quiet), "so it is refused")
	c.cities[quiet].gate = Campaign.CITY_GATE - 60
	assert_eq(c.repair_price(quiet), 60 * Campaign.REPAIR_PER_POINT, "priced by the point")
	c.salvage = c.repair_price(quiet) - 1
	assert_true(not c.repair(quiet), "refused a salvage short")
	assert_eq(c.cities[quiet].gate, Campaign.CITY_GATE - 60, "and nothing changes")
	c.salvage = 500
	assert_true(c.repair(quiet), "paid")
	assert_eq(c.cities[quiet].gate, Campaign.CITY_GATE, "the gate is whole")
	assert_eq(c.salvage, 500 - 60 * Campaign.REPAIR_PER_POINT, "for its price")
	assert_eq(int(c.ledger.get("repair", 0)), 60 * Campaign.REPAIR_PER_POINT, "on the ledger")
	var front := ""
	for id in c.fronts():
		if str(id) != quiet:
			front = str(id)
	c.cities[front].gate -= 30
	assert_eq(c.repair_price(front), 0, "a city under an open rift is not repaired: the win restores it")
	c.capital().gate -= 30
	assert_eq(c.repair_price(c.capital().id), 0, "nor the capital")
	c.cities[quiet].gate = 0
	c.cities[quiet].fallen = true
	assert_eq(c.repair_price(quiet), 0, "nor a fallen city")


## The capital (economy_pass.md): each city that falls takes a quarter of its full gate at once,
## the fourth loses the run, and nothing drains or mends it between.
func test_each_fall_takes_a_quarter_of_the_capital_and_the_fourth_loses_the_run() -> void:
	var c := _past_the_first(_run())
	var cap := c.capital()
	var quarter := Campaign.CAPITAL_GATE / Campaign.FALL_SHARE
	assert_eq(c.fall_toll(), quarter, "a quarter")
	var cities: Array = c.cities.values().filter(func(x) -> bool: return not x.capital)
	c._fall(cities[0])
	assert_eq(cap.gate, Campaign.CAPITAL_GATE - quarter, "the first fall takes its quarter")
	c.pass_turn()
	assert_eq(cap.gate, Campaign.CAPITAL_GATE - quarter * c.fallen_count(), "and nothing drains it between falls")
	assert_false(c.has_method("repair_capital"), "nor mends it")
	for x in cities:
		if not x.fallen and not cap.fallen:
			c._fall(x)
	assert_eq(c.fallen_count(), 4, "four fallen")
	assert_true(cap.fallen, "the fourth takes the last of the capital's gate")
	# A run's end reads it as any turn's end does.
	var c2 := _past_the_first(_run())
	for x in c2.cities.values():
		if not x.capital:
			x.rift = {"faction": str(c2.db.factions.keys()[0]), "guest": "", "final": false, "tier": 0, "seed": 1, "boss": "", "offer": []}
			x.gate = Campaign.BLEED
	c2.pass_turn()
	assert_eq(c2.state, Campaign.OVER, "four cities bled out at once lose the run")
	assert_false(c2.won, "lost")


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
	c.components["_test"] = 1
	c.modules["_test"] = 1
	assert_false(c.fit(m.uid, 0, "") or c.fit(m.uid, 0, "_test"), "nothing comes off it and nothing goes on while it is there")
	assert_false(c.fit_module(m.uid, 0, "_test"), "a module neither")
	assert_eq([m.loadout, m.modules], [stock, []], "so its kit is as the battle left it")
	c.components.erase("_test")
	c.modules.erase("_test")
	assert_true(c.pass_turn(), "a turn passed")
	assert_eq(m.shop, 0, "back after a battle's time")
	assert_true(c.fit(m.uid, 0, ""), "and refitted once it is out")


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
	var price := c.rush_price(m.uid)
	assert_eq(price, 200, "a third of a tier-one chassis's price, to the ten")
	c.salvage = price - 1
	assert_false(c.rush(m.uid), "not without the salvage")
	c.salvage = price
	assert_true(c.rush(m.uid), "rushed")
	assert_eq(m.shop, 0, "ready now")
	assert_eq(c.salvage, 0, "paid in salvage")
	assert_false(c.rush(m.uid), "a ready machine needs no rush")
	m.tier = 2
	assert_eq(c.rush_price(m.uid), 270, "at the tier the machine stands at")
	m.tier = 3
	assert_eq(c.rush_price(m.uid), 330, "and at tier three")


## One of each chassis, a shelf and an offer alike: what an offer brings leaves its maker's shelf,
## which stocks only a chassis the roster lacks, and nothing is bought while the offer still waits.
func test_a_chassis_an_offer_brings_leaves_the_shelf() -> void:
	var met := 0
	for seed_value in range(1, 13):
		var c := _run(seed_value)
		var front := str(c.fronts()[0])
		_end(_battle(c, front), Battle.Outcome.VICTORY)
		c.finish_battle()
		c.salvage = 5000
		var at := -1
		for i in range((c.shelf[front] as Array).size()):
			if str(c.shelf[front][i]["kind"]) == "chassis":
				at = i
		if at < 0:
			continue
		var id := str(c.shelf[front][at]["id"])
		var choice := (c.reward()["choices"] as Array).map(func(it) -> String: return str(it["id"])).find(id)
		if choice < 0:
			continue
		met += 1
		assert_false(c.buy(front, at), "seed %d: the offer is taken before anything is bought" % seed_value)
		assert_true(c.take(choice), "taken")
		assert_true((c.shelf[front] as Array).all(func(it) -> bool: return str(it["id"]) != id), "seed %d: and off the shelf" % seed_value)
		assert_eq(c.held_chassis().count(id), 1, "one of each")
	assert_true(met > 0, "a maker offers what its shelf holds in some of these runs")


## A machine up a tier costs the difference between the two tiers' chassis (economy_pass.md).
func test_an_upgrade_costs_the_difference_between_the_chassis() -> void:
	var c := _run()
	var m: Campaign.Machine = c.roster[0]
	assert_eq(c.upgrade_price(m.uid), int(Campaign.CHASSIS_PRICE[1]) - int(Campaign.CHASSIS_PRICE[0]), "tier one to two")
	c.convergence = Campaign.TIER_EVERY   # the Convergence opens tier two
	var picks: Array = c.db.upgrade_picks(m.chassis, m.branches)
	var pick := str(picks[0]) if not picks.is_empty() else ""
	c.salvage = c.upgrade_price(m.uid) - 1
	assert_false(c.upgrade(m.uid, pick), "not without the salvage")
	c.salvage = c.upgrade_price(m.uid)
	assert_true(c.upgrade(m.uid, pick), "bought up")
	assert_eq(c.salvage, 0, "for the difference")
	assert_eq(c.upgrade_price(m.uid), int(Campaign.CHASSIS_PRICE[2]) - int(Campaign.CHASSIS_PRICE[1]), "and two to three the next")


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
	var next := str(c.fronts()[0])
	c.convergence = Campaign.FINALE_AT
	assert_eq(c.turns_to_fall(next), -1, "and once the finale is due nothing more falls: no turn is left")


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
	assert_eq([c.convergence, c.tier()], [Campaign.FINALE_AT, 2], "at the last tier, the third: the count's end opens no fourth")
	assert_eq(int(c.front(c.capital().id)["tier"]), 2, "on its sheet as in the fight")
	assert_true(c.fronts().size() + c.cities.values().filter(func(x) -> bool: return not x.capital and not x.rift.is_empty()).size() <= Campaign.RIFTS_BASE + 2 + 1, "and no more rifts stand open with it")
	var b := _battle(c)
	assert_eq(b.tier, 2, "fought at it")
	assert_false(c.db.loot_pool(b.tier + 1).is_empty(), "where its caches and drops hold something")
	assert_eq(b.field.gate_hp, c.capital().gate, "fought on what the capital has left")
	_end(b, Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_eq(c.state, Campaign.OVER, "the run is over")
	assert_true(c.won, "won")


## The finale beats no domain's boss (the first mechanics audit's finding 36, fixed 24 December):
## the capital's rift takes a domain for its ground and its packs, and the party commands it, so
## its win counts nothing toward that domain's final and turns no rift of it final as the run ends.
func test_the_finale_counts_no_boss_beaten_for_the_capitals_domain() -> void:
	var c := _past_the_first(_run())
	c.convergence = Campaign.FINALE_AT - 1
	c.pass_turn()
	assert_true(c.finale_due(), "due")
	var lead := str(c.capital().rift["faction"])
	c.bosses_beaten[lead] = Campaign.FINAL_AFTER - 1
	var other: Campaign.City = null
	for city in c.cities.values():
		if not city.capital and not city.fallen:
			other = city
			break
	other.rift = c._rift(lead, "", false)
	var b := _battle(c)
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_true(c.won, "won")
	assert_eq(int(c.bosses_beaten[lead]), Campaign.FINAL_AFTER - 1, "the count stands where it stood")
	assert_eq(r["finals"], [], "the report names no rift turned final")
	assert_false(bool(other.rift.get("final", false)), "and the domain's open rift stays its boss's")


func test_a_fallen_city_brings_the_finale_sooner() -> void:
	var c := _run()
	c.convergence = Campaign.FINALE_AT - 1
	assert_false(c.finale_due(), "not yet")
	c.cities[str(c.fronts()[0])].fallen = true
	assert_true(c.finale_due(), "one sooner")


func test_the_capital_at_zero_loses_the_run() -> void:
	var c := _past_the_first(_run())
	var front := str(c.fronts()[0])
	c.cities[front].gate = Campaign.BLEED   # left alone, it bleeds out at the turn's end
	c.capital().gate = c.fall_toll()         # and its fall takes the capital's last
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


## Basics are built for salvage, one copy into the stores, without limit (economy_pass.md): 50 at
## tier one, 100 at tier two, none at tier three; nothing but a basic is built.
func test_a_basic_builds_copies_for_salvage() -> void:
	var c := _run()
	var basic := str(c.buildable()[0])
	var price := c.build_price(basic)
	assert_eq(price, int(Campaign.BASIC_PRICE[0]), "a tier-one basic at its price")
	c.salvage = price * 2 + 1
	assert_true(c.build(basic), "built")
	assert_true(c.build(basic), "and again: without limit")
	assert_eq(int(c.components.get(basic, 0)), 2, "two copies in the stores")
	assert_eq(c.salvage, 1, "paid for")
	assert_false(c.build(basic), "no salvage, no build")
	c.salvage = 1000
	for cid in c.db.components.keys():
		if c.db.component_dealt(str(cid)) and not c.db.is_basic(str(cid)):
			assert_false(c.build(str(cid)), "%s is no basic: never built" % cid)
			assert_eq(c.build_price(str(cid)), 0, "and has no build price")
			break
	# A basic's price by its tier, on a copy of the content with a synthetic basic at each tier.
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	c.db = db
	for t in [2, 3]:
		for cid in db.components.keys():
			if db.component_tier(str(cid)) == t and db.component_dealt(str(cid)):
				db.components[cid]["basic"] = true
				assert_eq(c.build_price(str(cid)), int(Campaign.BASIC_PRICE[1]) if t == 2 else 0, "a tier %d basic: %s" % [t, "100" if t == 2 else "found only"])
				break


## Selling (economy_pass.md): anything unfitted in the stores, and any chassis but the roster's
## last, for a quarter of its price at the shelf; a machine's kit goes back to the stores first.
func test_the_stores_and_the_roster_sell_for_a_quarter() -> void:
	var c := _run()
	c.salvage = 0
	var piece := str(c.db.loot_pool(1)[0])
	c.components[piece] = 1
	var it := {"kind": "component", "id": piece}
	assert_eq(c.sale_price(it), int(Campaign.COMPONENT_PRICE[0]) / Campaign.SELL_SHARE, "a quarter of a tier-one component")
	assert_true(c.sell_component(piece), "sold")
	assert_eq(c.salvage, c.sale_price(it), "for its quarter")
	assert_false(c.components.has(piece), "out of the stores")
	assert_false(c.sell_component(piece), "none left to sell")
	var basic := str(c.buildable()[0])
	assert_eq(c.sale_price({"kind": "component", "id": basic}), c.build_price(basic) / Campaign.SELL_SHARE, "a basic a quarter of its build price")
	var mid := ""
	for m in c.db.modules.keys():
		if c.db.module_dealt(str(m)):
			mid = str(m)
			break
	c.modules[mid] = 1
	var before := c.salvage
	assert_true(c.sell_module(mid), "a module sold")
	assert_eq(c.salvage - before, Campaign.MODULE_PRICE / Campaign.SELL_SHARE, "for a quarter of its price")
	# A machine: its kit to the stores first, then the chassis.
	var m: Campaign.Machine = c.roster[0]
	var kit: Array = m.loadout.duplicate()
	before = c.salvage
	var count := c.roster.size()
	assert_true(c.sell_machine(m.uid), "a machine sold")
	assert_eq(c.salvage - before, Campaign.chassis_price_at(1) / Campaign.SELL_SHARE, "a quarter of its tier's chassis")
	assert_eq(c.roster.size(), count - 1, "off the roster")
	for cid in kit:
		assert_true(int(c.components.get(cid, 0)) >= 1, "%s back in the stores" % cid)
	# A wreck goes with what it wears, the lot at a reduced price, and nothing returns to the stores.
	var w: Campaign.Machine = c.roster[0]
	var sound := c.sale_price_machine(w.uid)
	w.shop = Campaign.SHOP_BATTLES
	var worn := 0
	for cid in w.loadout:
		if c.db.components.has(str(cid)) and not c.db.is_fixed(str(cid)):
			worn += c.sale_price({"kind": "component", "id": str(cid)})
	for mid2 in w.modules:
		worn += c.sale_price({"kind": "module", "id": str(mid2)})
	assert_eq(c.sale_price_machine(w.uid), (sound + worn) / Campaign.WRECK_SELL_SHARE, "a wreck and its kit, the lot reduced")
	var stores := c.components.duplicate()
	before = c.salvage
	assert_true(c.sell_machine(w.uid), "a wreck sold")
	assert_eq(c.salvage - before, (sound + worn) / Campaign.WRECK_SELL_SHARE, "for the lot's reduced price")
	assert_eq(c.components, stores, "its kit sold with it")
	while c.roster.size() > 1:
		assert_true(c.sell_machine(c.roster[0].uid), "sold down")
	assert_false(c.sell_machine(c.roster[0].uid), "never the last")
	assert_eq(c.roster.size(), 1, "one stands")


## The shelf (economy_pass.md): each standing city's maker stocks three components, two modules and
## a chassis the roster lacks from its own catalogue, drawn again at every point of the Convergence;
## a fallen city has none; the Arsenal's pieces reach the capital's shelf by a rising chance.
func test_the_shelf_stocks_each_standing_maker_and_sells_for_salvage() -> void:
	var c := _past_the_first(_run())
	var held := c.held_chassis()
	for city in c.cities.values():
		if city.capital:
			assert_true((c.shelf.get(city.id, []) as Array).is_empty(), "the Arsenal stocks nothing at Convergence 0")
			continue
		var stock: Array = c.shelf.get(city.id, [])
		assert_true(not stock.is_empty(), "%s's maker stocks its shelf" % city.id)
		var counts := {"component": 0, "module": 0, "chassis": 0}
		for it in stock:
			counts[it["kind"]] += 1
			var table: Dictionary = c.db.chassis if it["kind"] == "chassis" else (c.db.components if it["kind"] == "component" else c.db.modules)
			assert_eq(str(table[it["id"]].get("maker", "")), city.id, "from its own catalogue")
			if it["kind"] == "chassis":
				assert_false(held.has(it["id"]), "a chassis the roster lacks")
			if it["kind"] == "component":
				assert_false(c.db.is_basic(it["id"]), "never a basic")
		assert_true(counts["component"] <= Campaign.SHELF_COMPONENTS and counts["module"] <= Campaign.SHELF_MODULES and counts["chassis"] <= Campaign.SHELF_CHASSIS, "three, two and one at most")
	# Buying: the piece leaves the shelf for the stores, paid in salvage.
	var city_id := ""
	var index := -1
	for id in c.shelf.keys():
		var stock: Array = c.shelf[id]
		for i in range(stock.size()):
			if str(stock[i]["kind"]) == "component":
				city_id = str(id)
				index = i
		if index >= 0:
			break
	var it: Dictionary = c.shelf[city_id][index]
	assert_eq(c.shelf_price(it), int(Campaign.COMPONENT_PRICE[c.db.component_tier(str(it["id"])) - 1]), "a component at its tier's price")
	var price := c.shelf_price(it, city_id)   # and its city's siege on it
	c.salvage = price - 1
	assert_false(c.buy(city_id, index), "not without the salvage")
	c.salvage = price
	var size := (c.shelf[city_id] as Array).size()
	assert_true(c.buy(city_id, index), "bought")
	assert_eq(c.salvage, 0, "paid")
	assert_eq(int(c.components.get(str(it["id"]), 0)), 1, "into the stores")
	assert_eq((c.shelf[city_id] as Array).size(), size - 1, "and off the shelf")
	# A chassis joins the roster, one of each kept.
	for id in c.shelf.keys():
		var stock: Array = c.shelf[id]
		for i in range(stock.size()):
			if str(stock[i]["kind"]) == "chassis":
				var ch := str(stock[i]["id"])
				assert_eq(c.shelf_price(stock[i]), Campaign.chassis_price_at(c.db.chassis_tier(ch)), "a chassis at its tier's price")
				c.salvage = c.shelf_price(stock[i], str(id))
				assert_true(c.buy(str(id), i), "a chassis bought")
				assert_true(c.held_chassis().has(ch), "on the roster")
				break
		break
	# The shelf is drawn again as the Convergence passes, and the same seed draws the same.
	var again := _past_the_first(_run())
	assert_eq(again.shelf, _past_the_first(_run()).shelf, "a seed's shelf is its own")
	again.pass_turn()
	assert_eq(again.convergence, 1, "a point passed")
	var fallen: Campaign.City = again.cities[str(again.db.city_makers()[0])]
	again._fall(fallen)
	again.restock()
	assert_false(again.shelf.has(fallen.id), "a fallen city's maker has no shelf")
	# The capital's slots by a chance that rises with the Convergence.
	again.convergence = Campaign.FINALE_AT
	again.restock()
	assert_true(not (again.shelf.get(again.capital().id, []) as Array).is_empty(), "late in the run the Arsenal's pieces reach the capital")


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


## A run never repeats a boss: two rifts may show one while a domain is short of others, and beaten at
## the one it leaves the other's card for a boss still standing.
func test_a_boss_beaten_at_one_rift_leaves_the_other_that_shows_it() -> void:
	var c := _run(9)
	var fid := str(c.db.factions.keys()[0])
	var two: Array = c.cities.keys().filter(func(id) -> bool: return not c.cities[id].capital).slice(0, 2)
	var all: Array = Array(c.db.bosses_of(fid))
	for id in two:
		c.cities[id].rift = c._rift(fid, "", false)
		c.cities[id].rift["boss"] = all[0]
	_end(_battle(c, str(two[0])), Battle.Outcome.VICTORY)
	c.finish_battle()
	assert_eq(c.bosses_ended[fid], [all[0]], "beaten at the one")
	var now := str(c.front(str(two[1]))["boss"])
	assert_true(all.has(now) and now != str(all[0]), "the other shows one still standing (%s)" % now)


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
	# Every boss beaten or on the map: a rift shows one still standing over one the run has beaten.
	var beaten: Array = three.filter(func(id) -> bool: return str(id) != shown)
	c.bosses_ended[fid] = beaten
	c.cities[second].rift = {}
	for k in range(8):
		assert_eq(c.draw_boss(fid), shown, "the one the run has not beaten")
	c.bosses_ended.clear()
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
	assert_eq(c2.shelf, c.shelf, "and the same shelf")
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
	var find := str(c.db.loot_pool(1)[0])
	c.components = {find: 1}
	for m in c.roster:
		m.loadout = []
	c.won = true
	var p := Profile.new()
	p.absorb(c)
	p.absorb(c)
	assert_eq(p.pool, [find], "a find joins the pool once, the basics aside")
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
	assert_true(["won", "fell"].has(r["result"]), "and the run reads it")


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
	var kinds := b.db.loot_kinds()   # the lowest tier first
	b.field.caches = [{"id": 1, "kind": kinds[-1], "tier": 3, "pos": far}, {"id": 2, "kind": kinds[0], "tier": 1, "pos": near_a}]
	assert_eq(BattleBot.cache_in_reach(b, m), near_a, "the nearest cache its move reaches, whatever the farther one's kind")
	b.field.caches.append({"id": 3, "kind": kinds[1], "tier": 2, "pos": near_b})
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


## The Council pays nothing (economy_pass.md: one currency, salvage): a win banks its take and
## its maker's performance bonus, and a battle not won is a city fallen with nothing banked.
func test_the_council_pays_nothing_for_a_win() -> void:
	var c := _run()
	var front := str(c.fronts()[0])
	var b := _battle(c)
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_eq(int(r["salvage"]), 0, "nothing killed, nothing banked")
	assert_eq(c.salvage, Campaign.START_SALVAGE + int(r["bonus"]), "and nothing paid for the win but its maker's bonus")
	assert_eq(int(r["bonus"]), int(Campaign.WIN_BONUS[b.tier]), "whole at a whole gate")
	assert_eq(c.cities[front].gate, Campaign.CITY_GATE, "the siege is lifted all the same")


## Elites and bosses drop loot as their packs fall (economy_pass.md), the kind content names for
## each (loot.json's drops), into the battle's take: banked with it on a win, lost with a fall.
func test_elites_and_bosses_drop_loot_into_the_battles_take() -> void:
	var c := _run()
	var b := _battle(c)
	var elites_kind := str(c.db.drop_rules("elite").get("kind", ""))
	var bosses_kind := str(c.db.drop_rules("boss").get("kind", ""))
	assert_false(elites_kind.is_empty(), "content names an elite's drop")
	assert_false(bosses_kind.is_empty(), "and a boss's")
	var boss := b.boss
	assert_true(boss != null, "the battle's boss")
	b._drop(boss)
	var dropped: Dictionary = b.loot.back()
	assert_eq(str(dropped["kind"]), bosses_kind, "the boss drops content's kind")
	assert_eq(str(dropped["from"]), "boss", "marked a drop")
	assert_eq(dropped, b.open_kind(bosses_kind, int(c.db.loot[bosses_kind]["tier"]), [b.seed_value, "drop", boss.id], c.db.drop_rules("boss")).merged({"by": 0, "from": "boss"}), "drawn on its own stream")
	var elite := Unit.pack(9001, "elite", Vector2i.ZERO, b.faction, Unit.PACK_MOVE, 4, "")
	elite.composition_size = "elite"
	b._drop(elite)
	assert_eq(str(b.loot.back()["kind"]), elites_kind, "an elite drops content's kind")
	var plain := Unit.pack(9002, "patrol", Vector2i.ZERO, b.faction, Unit.PACK_MOVE, 1, "")
	var n := b.loot.size()
	b._drop(plain)
	assert_eq(b.loot.size(), n, "a plain pack drops nothing")
	var salvage := 0
	var copies := 0
	for l in b.loot:
		salvage += int(l["salvage"])
		copies += (l["components"] as Array).size()
	var stored := 0
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_eq(int(r["loot_salvage"]), salvage, "banked with the win")
	for k in c.components.keys():
		stored += int(c.components[k])
	assert_eq(stored, copies, "its copies into the stores")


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
	var b := _battle(c, won_at)
	_end(b, Battle.Outcome.VICTORY)
	var r := c.finish_battle()
	assert_true(c.finals_won.has(fid), "the domain is beaten")
	assert_eq(r["closed"], [led], "its other rift closes with its final")
	assert_true(c.cities[led].rift.is_empty(), "no rift reopens there on the turn it closed")
	assert_eq(c.cities[led].gate, 100, "its gate as it stood: neither restored nor bled")
	assert_eq(c.salvage - salvage, int(r["salvage"]) + int(r["bonus"]), "nothing paid for the closure but the battle's own take and bonus")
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


## A drop holds as many components as content's range for it says, and a module on its chance:
## its own slots, apart from the kind it is named for (Ryan, 20 December: "in an ideal world I'd
## have elites drop 1-2 and bosses 2-3"; "they need to drop modules too").
func test_a_drop_holds_its_range_of_components_and_a_module_on_its_chance() -> void:
	var c := _run()
	var b := _battle(c)
	for who in ["elite", "boss"]:
		var rules := c.db.drop_rules(who)
		var lo := int(rules["components"][0])
		var hi := int(rules["components"][1])
		var counts := {}
		var modules := 0
		for i in range(200):
			var got := b.open_kind(str(rules["kind"]), 1, [b.seed_value, "drop", 7000 + i], rules)
			var n := (got["components"] as Array).size()
			assert_true(n >= lo and n <= hi, "%s's drop holds %d to %d components, not %d" % [who, lo, hi, n])
			counts[n] = true
			modules += 0 if str(got["module"]).is_empty() else 1
		assert_eq(counts.size(), hi - lo + 1, "%s's drop holds every count of its range" % who)
		if float(rules["module"]) >= 1.0:
			assert_eq(modules, 200, "%s's drop always holds a module" % who)
		elif float(rules["module"]) > 0.0:
			assert_true(modules > 0 and modules < 200, "%s's drop holds a module some of the time (%d of 200)" % [who, modules])
	var cache_kind := str(c.db.loot_kinds()[0])
	var plain := b.open_kind(cache_kind, 1, [b.seed_value, "cache", 1, 1])
	assert_eq((plain["components"] as Array).size(), int(c.db.loot[cache_kind]["components"]), "a field cache keeps its kind's own count")


## A damaged city's maker raises its shop prices, stocks less once half the gate is gone, and has no
## shop once the city falls (the bible's row on rifts that never close: "a discrete reason to go fix
## it"); a sale stays a share of the base price.
func test_a_damaged_citys_shop_costs_more_then_stocks_less() -> void:
	var c := _past_the_first(_run())
	var city_id := ""
	for id in c.shelf.keys():
		if not (c.cities[id] as Campaign.City).capital and not (c.shelf[id] as Array).is_empty():
			city_id = str(id)
			break
	var city: Campaign.City = c.cities[city_id]
	var it: Dictionary = c.shelf[city_id][0]
	city.gate = city.gate_max
	var whole := c.shelf_price(it, city_id)
	assert_eq(whole, c.shelf_price(it), "an undamaged city sells at the base price")
	city.gate = city.gate_max / 2
	var hurt := c.shelf_price(it, city_id)
	assert_true(hurt > whole, "prices rise as its gate falls (%d over %d)" % [hurt, whole])
	city.gate = 1
	assert_true(c.shelf_price(it, city_id) > hurt, "and rise further near nothing")
	assert_eq(c.sale_price(it), c.shelf_price(it) / Campaign.SELL_SHARE, "a sale is a share of the base price")
	assert_eq(c.siege_stock(city_id), clampf((1.0 - c.siege_of(city_id)) / (1.0 - Campaign.SIEGE_THIN), 0.0, 1.0), "and it stocks less past half its gate")
	city.gate = city.gate_max / 2
	assert_eq(c.siege_stock(city_id), 1.0, "but not before")
	var counts := []
	for gate in [city.gate_max, maxi(1, city.gate_max / 10)]:
		var n := 0
		for k in range(40):
			city.gate = gate
			c.convergence = k % 4
			c.restock()
			n += (c.shelf.get(city_id, []) as Array).size()
		counts.append(n)
	assert_true(counts[1] < counts[0], "less is stocked at a badly damaged city (%d against %d)" % [counts[1], counts[0]])
	assert_eq(c.siege_markup(str(c.capital().id)), 1.0, "the capital's shop is never marked up")
	c.salvage = 100000
	var at := 0
	var price := c.shelf_price(c.shelf[city_id][at], city_id) if not (c.shelf.get(city_id, []) as Array).is_empty() else 0
	if price > 0:
		var before := c.salvage
		assert_true(c.buy(city_id, at), "bought at the marked-up price")
		assert_eq(before - c.salvage, price, "paying the markup")
