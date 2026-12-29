extends TestCase

## The Gauntlet (Ryan, 25 October; the bible's Gauntlet row): the draft, a battle's
## fights by tier with the elites folded into the Fractures and the guest from tier two, a fight's
## damage carried, the next opening on a full shield, no withdrawal, the boss's fall (the after-battle rule,
## the loot, the token, the offer), the hangar's verbs and the save. Fights are forced to their
## ends here; the bot plays a battle for real once. Content ids come from the content.

const TMP := "user://test_gauntlet.json"


## A run past its draft: the first three chassis the draft offers.
func _run(seed_value: int = 5) -> Gauntlet:
	var r := Gauntlet.new(seed_value)
	r.choose(Gauntlet.draft_choices(r.db).slice(0, Gauntlet.START_MACHINES))
	return r


## End the open fight the way a skirmish does.
func _end(r: Gauntlet, outcome: int) -> Dictionary:
	var sk := r.open_fight()
	sk.outcome = outcome
	sk.state = Skirmish.State.DONE
	return r.finish_fight()


## Move a run to a battle of the given number (1 is the first) at the hangar.
func _at_battle(r: Gauntlet, n: int) -> void:
	r.battle = n - 1
	r._roll_battle()
	r.state = Gauntlet.HANGAR


## The commander's powers the menu picked (the bible's section 8) come to every fight of the
## run, each fight opening with every one up, and the run keeps them through a save; a run built
## bare (the runner's) brings none.
func test_the_commanders_powers_come_to_every_fight_and_survive_a_save() -> void:
	var bare := _run()
	assert_true(bare.start_battle(), "into the battle")
	assert_true(bare.open_fight().powers.is_empty(), "a run built bare brings none")
	var r := _run()
	var picks := Commander.defaults(r.db)
	r.powers = picks.duplicate()
	assert_true(r.start_battle(), "into the battle")
	var sk := r.open_fight()
	assert_eq(sk.powers.map(func(p) -> String: return str(p["id"])), picks, "the fight brings the run's")
	assert_true(sk.powers.all(func(p) -> bool: return int(p["ready"]) == 0), "every one up")
	var back := SaveGame.gauntlet_from_dict(JSON.parse_string(JSON.stringify(SaveGame.gauntlet_to_dict(r))))
	assert_eq(back.powers, picks, "and the run keeps them through a save")


func test_the_draft_is_every_runnable_tier_one_and_takes_three_different() -> void:
	var db := ContentDB.load_default()
	var offered := Gauntlet.draft_choices(db)
	assert_true(offered.size() >= Gauntlet.START_MACHINES, "enough to pick from")
	for id in offered:
		assert_eq(db.chassis_tier(str(id)), 1, "%s is a tier one" % id)
		assert_true(db.chassis_runnable(str(id)), "%s can be fielded" % id)
	for id in db.chassis_of_tier(1):
		if db.chassis_runnable(str(id)):
			assert_true(offered.has(str(id)), "every runnable tier one is offered: %s" % id)
	var r := Gauntlet.new(3)
	assert_eq(r.state, Gauntlet.DRAFT, "a run opens on the draft")
	assert_false(r.choose(offered.slice(0, 2)), "two are not enough")
	assert_false(r.choose([offered[0], offered[0], offered[1]]), "three different ones")
	var upper := ""
	for id in db.chassis.keys():
		if db.chassis_tier(str(id)) > 1:
			upper = str(id)
	if not upper.is_empty():
		assert_false(r.choose([offered[0], offered[1], upper]), "a tier two is not in the draft")
	assert_eq(r.state, Gauntlet.DRAFT, "a refused pick starts nothing")
	assert_true(r.choose(offered.slice(0, 3)), "three different tier ones start it")
	assert_eq(r.state, Gauntlet.HANGAR, "into the hangar, the first battle shown")
	assert_eq(r.roster.size(), 3, "three machines")
	assert_eq(r.squad.size(), 3, "all three in the squad")
	for m in r.roster:
		assert_eq(m.loadout, db.chassis[m.chassis].get("loadout", []), "%s in its stock" % m.chassis)
		assert_true(m.modules.is_empty(), "and no module")
	assert_eq(r.battle, 1, "the first battle")
	assert_eq(r.party, Campaign.deal_party(db, 3), "the party dealt as the campaign deals it")


func test_a_battle_holds_its_fractures_with_the_elites_folded_in() -> void:
	var r := _run()
	for t in range(Gauntlet.TOP_TIER + 1):
		_at_battle(r, 1 + t * Gauntlet.TIER_EVERY)
		assert_eq(r.tier(), t, "battle %d is tier %d" % [r.battle, t])
		var enc: Array = r.encounters
		assert_eq(enc.size(), Gauntlet.FRACTURES[t] + 1, "the Fractures' fights, then the boss")
		var elites := enc.filter(func(e) -> bool: return e["kind"] == "elite").size()
		assert_eq(elites, Gauntlet.ELITES[t], "elites folded into the count")
		assert_eq(enc[0]["kind"], "formation", "a formation opens the battle")
		var last: Dictionary = enc[enc.size() - 1]
		if str(last["kind"]) == "final":
			assert_true(t >= Gauntlet.FINAL_TIER, "a final closes a battle from tier two")
			assert_eq(str(last["foe"]), str(r.party.get(r.lead, "")), "the lead's dealt hero")
		else:
			assert_eq(last["kind"], "boss", "the boss closes it")
			assert_true(r.db.bosses_of(r.lead).has(str(last["foe"])), "the lead's boss")
		var own: Array = r.db.elite_compositions(r.lead, t + 1).map(func(c) -> String: return str(c["id"]))
		var wanderers: Array = r.db.wandering_compositions(t + 1).map(func(c) -> String: return str(c["id"]))
		var dealt: Array = []
		for e in enc:
			if e["kind"] == "elite":
				assert_eq(e["domain"], r.lead, "an elite is the lead's")
				var id := str(e.get("foe", ""))
				if dealt.size() < own.size() + wanderers.size():
					# The slot takes the lead's next own elite, or a wanderer on the run's roll
					# (2 November), each once a battle.
					var next_own: Array = own.filter(func(x) -> bool: return not dealt.has(x))
					var ok := (not next_own.is_empty() and id == str(next_own[0])) or (wanderers.has(id) and not dealt.has(id))
					assert_true(ok, "the lead's next own elite or a wanderer (got %s)" % id)
					var comp: Dictionary = r.db.elite_composition(r.lead, t + 1, id)
					var want := 0
					for m in comp.get("members", []):
						want += int(m[1])
					assert_eq(r.encounter_foes(e).size(), want, "its members as content writes them (the ramp scales no pack since 7 November)")
					dealt.append(id)
				else:
					assert_eq(id, "", "with no elite left, nothing stands in (Ryan, 27 October)")
					assert_eq(r.encounter_foes(e).size(), r.db.foes_for(r.formation_unit(r.lead)).size(), "the lead's formation holds the slot")


func test_the_guest_joins_from_tier_two_and_takes_every_other_formation() -> void:
	for seed_value in range(1, 9):
		var r := _run(seed_value)
		_at_battle(r, 1)
		assert_eq(r.guest, "", "no guest at tier one")
		_at_battle(r, 1 + Gauntlet.GUEST_TIER * Gauntlet.TIER_EVERY)
		assert_ne(r.guest, "", "a guest from tier two")
		assert_ne(r.guest, r.lead, "another domain")
		var formations: Array = r.encounters.filter(func(e) -> bool: return e["kind"] == "formation")
		for i in range(formations.size()):
			assert_eq(formations[i]["domain"], r.lead if i % 2 == 0 else r.guest, "the lead's and the guest's in turn")
		for e in r.encounters:
			if e["kind"] != "formation":
				assert_eq(e["domain"], r.lead, "the elites and the boss are the lead's")


func test_twelve_battles_then_the_finale_on_the_partys_line() -> void:
	var r := _run()
	for n in range(1, Gauntlet.BATTLES + 2):
		_at_battle(r, n)
		assert_eq(r.tier(), mini(Gauntlet.TOP_TIER, (n - 1) / Gauntlet.TIER_EVERY), "battle %d's tier" % n)
		assert_eq(r.is_finale(), n > Gauntlet.BATTLES, "battle %d is the finale or not" % n)
	var last: Dictionary = r.encounters[r.encounters.size() - 1]
	assert_eq(last["kind"], "finale", "the finale's last fight")
	var line: Array = last["line"]
	assert_eq(line.size(), r.party.size(), "a column a domain, drawn as the finale is rolled")
	var foes: Array = r.encounter_foes(last)
	assert_eq(foes.size(), line.size(), "the line alone: no escort grown by the tier (7 November)")
	for i in range(line.size()):
		assert_eq(foes[i].size, 2, "every one promoted, massive")


## An elite and a boss stand at their battle's step inside its tier, as the campaign's do: the
## second battle of a tier deals both a step up from the first's.
func test_an_elite_and_a_boss_stand_at_the_battles_step() -> void:
	var r := _run()
	_at_battle(r, 2)
	var step := ContentDB.step_in_tier(r.tier(), r.ramp())
	assert_true(step > 0, "a battle past its tier's first")
	var seen := {}
	for enc in r.encounters:
		var kind := str(enc["kind"])
		if kind == "elite" or kind == "boss":
			seen[kind] = true
			assert_eq(r.encounter_unit(enc).boss_step, step, "the %s at the battle's step" % kind)
	assert_eq(seen.size(), 2, "an elite and a boss dealt")


func test_a_final_may_close_a_battle_from_tier_two_and_leaves_the_finales_line() -> void:
	# Ryan, 25 October: "finale bosses can just appear as a random boss in tier 2 or 3".
	var finals := 0
	for seed_value in range(1, 13):
		var r := _run(seed_value)
		_at_battle(r, 1)
		assert_ne(r.encounters[r.encounters.size() - 1]["kind"], "final", "never at tier one")
		_at_battle(r, 1 + Gauntlet.FINAL_TIER * Gauntlet.TIER_EVERY)
		if r.encounters[r.encounters.size() - 1]["kind"] == "final":
			finals += 1
	assert_true(finals > 0, "a final turns up as a boss from tier two (%d of 12)" % finals)
	# Its bosses beaten, a domain's next boss fight is its final while its hero stands.
	var r := _run(4)
	_at_battle(r, 1 + Gauntlet.FINAL_TIER * Gauntlet.TIER_EVERY)
	r.bosses_ended[r.lead] = Array(r.db.bosses_of(r.lead))
	var enc := r._boss_encounter(r.tier())
	assert_eq(enc["kind"], "final", "the final, the bosses all beaten")
	assert_eq(str(enc["foe"]), str(r.party[r.lead]), "the lead's dealt hero")
	var foes: Array = r.encounter_foes(enc)
	assert_true(foes[0].hero and foes[0].size == 1, "the hero leads, human-sized")
	var wild: Array = foes.filter(func(f) -> bool: return f.escorts)
	assert_eq(wild.size(), Skirmish.DEFAULT_COLUMNS - 1, "the campaign's final: the hero with its domain's wildlife in the other columns, no formation beside it (one pack is one fight, 7 November)")
	for f in wild:
		assert_eq(r.db.faction_of_foe(f.content_id), r.lead, "its domain's units")
	# Won, the hero leaves the finale's line for boss-tier wildlife of a standing domain.
	r.encounters[r.encounters.size() - 1] = enc
	r.start_battle()
	for i in range(r.encounters.size()):
		_end(r, Skirmish.Outcome.VICTORY)
	assert_true(r.finals_won.has(r.history[0]["lead"]), "the final counts as won")
	var won_domain := str(r.history[0]["lead"])
	var line := r.finale_line()
	assert_eq(line.size(), r.party.size(), "still a column a domain")
	assert_false(line.has(r.db.promoted_form(str(r.party[won_domain]))), "the beaten hero is gone from the line")
	var promoted := 0
	for fid in line:
		if r.db.foes[str(fid)].has("promotes"):
			promoted += 1
	assert_eq(promoted, r.party.size() - 1, "the others still promoted")
	var r2 := _run(4)
	_at_battle(r2, 1 + Gauntlet.FINAL_TIER * Gauntlet.TIER_EVERY)
	r2.bosses_ended[r2.lead] = Array(r2.db.bosses_of(r2.lead))
	r2.finals_won.append(r2.lead)
	assert_eq(r2._boss_encounter(r2.tier())["kind"], "boss", "a won final never comes back: a boss again")
	# Four finals won would leave the finale nobody to field, so the last hero standing keeps to it.
	var r3 := _run()
	r3.finals_won = r3.party.keys().slice(1)
	r3.lead = str(r3.party.keys()[0])
	r3.bosses_ended[r3.lead] = r3.db.bosses_of(r3.lead)
	assert_eq(r3._boss_encounter(Gauntlet.FINAL_TIER)["kind"], "boss", "three finals won: the last domain brings none")
	assert_eq(r3.finale_line().size(), r3.party.size(), "and the finale has its whole line")


func test_a_boss_brings_its_curated_escort() -> void:
	var r := _run(6)
	var counts: Array = []
	for t in range(Gauntlet.TOP_TIER + 1):
		_at_battle(r, 1 + t * Gauntlet.TIER_EVERY)
		var boss := {"kind": "boss", "domain": r.lead, "foe": r.draw_boss(r.lead)}
		var foes: Array = r.encounter_foes(boss)
		var n: int = foes.filter(func(f) -> bool: return f.escorts).size()
		assert_true(foes.all(func(f) -> bool: return f.commands or f.escorts or f.joined), "the boss, its parts and its escort alone: no formation beside it (one pack is one fight, 7 November)")
		# Its own escort composition when one is written (2 November), else none: nothing grows one
		# by the tier (7 November).
		var tailored: Dictionary = r.db.escort_composition(r.lead, t + 1, str(boss["foe"]))
		var expected := 0
		for m in tailored.get("members", []):
			expected += int(m[1])
		assert_eq(n, expected, "tier %d's escort beside the formation" % (t + 1))
		counts.append(n)
		var content: Dictionary = r.db.foes[str(boss["foe"])]
		assert_eq(foes[0].hp_max, roundi(int(content["hp"]) * float(ContentDB.boss_tier(t)["hp"])), "the boss's HP at the tier")
		assert_eq(foes[0].attack, int(content["attack"]) + int(ContentDB.boss_tier(t)["attack"]), "its attack at the tier")
	assert_true(counts[0] < counts[2], "more at tier three than at tier one")
	for e in r.encounters:
		if e["kind"] == "formation":
			var plain: int = r.encounter_foes(e).size()
			assert_eq(plain, r.db.foes_for(r.formation_unit(str(e["domain"]), int(e.get("index", 0)))).size(), "no escort outside a boss fight: a formation is its composition")
		elif e["kind"] == "elite":
			assert_true(r.encounter_foes(e).all(func(f) -> bool: return not f.escorts), "no escort in an elite's slot")


func test_a_fight_carries_its_damage_and_opens_the_next_on_a_full_shield() -> void:
	var r := _run()
	assert_true(r.start_battle(), "into the battle")
	assert_eq(r.state, Gauntlet.BATTLE, "a battle under way")
	var sk := r.open_fight()
	sk.begin()
	assert_eq(sk.mechs.size(), r.squad.size(), "the whole squad fights")
	var u: Unit = r.units[0]
	u.hull = u.hull_max - 5
	u.shield = 0
	sk.outcome = Skirmish.Outcome.VICTORY
	sk.state = Skirmish.State.DONE
	var rep := r.finish_fight()
	assert_true(rep["won"], "won")
	assert_eq(r.fight, 1, "on to the next encounter")
	assert_eq(r.units[0], u, "the same machine fights on")
	assert_eq(u.hull, u.hull_max - 5, "its hull not mended")
	assert_eq(u.shield, u.shield_max, "the shield full for the next fight (the long wall brief 3.6)")
	# A wreck sits the rest of the battle out.
	u.hull = 0
	var next := r.open_fight()
	assert_eq(next.mechs.size(), r.squad.size() - 1, "the wreck stays out of the next fight")


func test_a_wipe_ends_the_run_where_it_fell() -> void:
	var r := _run()
	r.start_battle()
	_end(r, Skirmish.Outcome.VICTORY)
	var rep := _end(r, Skirmish.Outcome.DEFEAT)
	assert_false(rep["won"], "lost")
	assert_eq(r.state, Gauntlet.OVER, "the run is over")
	assert_false(r.won, "lost")
	assert_eq(r.lost_at["battle"], 1, "in the first battle")
	assert_eq(r.lost_at["fight"], 1, "at its second fight")
	assert_eq(r.history.size(), 1, "the battle reported")


func test_the_boss_falling_mends_the_squad_and_owes_the_rewards() -> void:
	var r := _run()
	r.start_battle()
	var a: Unit = r.units[0]
	var b: Unit = r.units[1]
	var ma: Gauntlet.Machine = r.machine(a.id)
	var mb: Gauntlet.Machine = r.machine(b.id)
	assert_true(ma.loadout.size() >= 1 and mb.loadout.size() >= 1, "both carry a hardpoint piece")
	b.hull = 0
	var fights := r.encounters.size()
	for i in range(fights):
		_end(r, Skirmish.Outcome.VICTORY)
	assert_eq(r.state, Gauntlet.REWARDS, "the boss is down: the rewards")
	assert_true(r.units.is_empty(), "the battle's machines are let go: the next is made whole")
	var stock_a: Array = r.db.chassis[ma.chassis].get("loadout", [])
	var stock_b: Array = r.db.chassis[mb.chassis].get("loadout", [])
	assert_eq(ma.loadout, stock_a, "a standing machine keeps its kit")
	assert_eq(mb.loadout, stock_b, "and so does a wreck")
	assert_eq(r.squad.size(), 3, "the wreck stays in the squad, mended (no shop)")
	var kinds: Array = r.rewards.map(func(x) -> String: return x["kind"])
	assert_eq(kinds.count("loot"), fights - 1, "a loot pick for every fight before the boss")
	assert_eq(kinds[kinds.size() - 2], "token", "then the token")
	assert_eq(kinds[kinds.size() - 1], "offer", "then the offer")
	for reward in r.rewards:
		assert_true(reward["choices"].size() >= 1 and reward["choices"].size() <= Gauntlet.CHOICES, "one of up to three")
	assert_eq(r.history[0]["won"], true, "the battle won")
	assert_true(r.bosses_ended.has(str(r.history[0]["lead"])), "its boss marked beaten")


func test_the_loot_and_the_token_follow_the_tier() -> void:
	var r := _run(7)
	_at_battle(r, 1)
	for i in range(20):
		for it in r._loot_choices():
			var t: int = r.db.component_tier(it["id"]) if it["kind"] == "component" else int(r.db.modules[it["id"]]["tier"])
			assert_eq(t, 1, "tier one's loot is tier one")
	for battle_tier in range(Gauntlet.TOP_TIER + 1):
		_at_battle(r, 1 + battle_tier * Gauntlet.TIER_EVERY)
		var token: Array = r._token_choices()
		assert_eq(token.size(), Gauntlet.CHOICES, "a choice of three at tier %d" % (battle_tier + 1))
		var comps: Array = r.pool(battle_tier + 1).filter(func(it) -> bool: return it["kind"] == "component")
		var shown := 0
		for it in token:
			if it["kind"] == "component":
				shown += 1
				assert_eq(r.db.component_tier(it["id"]), battle_tier + 1, "the token's components at the battle's tier")
			else:
				assert_eq(int(r.db.modules[it["id"]]["tier"]), battle_tier + 1, "a module fills a thin tier")
		assert_eq(shown, mini(Gauntlet.CHOICES, comps.size()), "components first, all the tier holds")
	for i in range(30):
		for it in r._loot_choices():
			var t: int = r.db.component_tier(it["id"]) if it["kind"] == "component" else int(r.db.modules[it["id"]]["tier"])
			assert_true(t >= 1 and t <= 3, "loot of tiers one to three")
			if it["kind"] == "component":
				assert_false(r.db.is_fixed(it["id"]), "never a locked piece")
				assert_ne(t, 0, "never a basic")


func test_the_offer_is_one_makers_its_chassis_at_or_under_the_tier() -> void:
	var r := _run(11)
	for n in [1, 1 + Gauntlet.TIER_EVERY, 1 + 2 * Gauntlet.TIER_EVERY]:
		_at_battle(r, n)
		var shown := r.tier() + 1
		for mk in r.db.makers.keys():
			for it in r._offer_choices(str(mk)):
				match str(it["kind"]):
					"chassis":
						var c: Dictionary = r.db.chassis[it["id"]]
						assert_eq(str(c["maker"]), str(mk), "the maker's own chassis")
						assert_true(int(c["tier"]) <= shown, "at or under the battle's tier")
						assert_true(r.db.chassis_runnable(it["id"]), "one the engine fields")
						assert_false(r.roster.any(func(m) -> bool: return m.chassis == it["id"]), "one the roster does not hold")
					"component":
						assert_eq(str(r.db.components[it["id"]]["maker"]), str(mk), "the maker's own piece")
						assert_true(r.db.component_tier(it["id"]) <= shown and r.db.component_tier(it["id"]) >= 1, "at or under the tier, never a basic")
					"module":
						assert_eq(str(r.db.modules[it["id"]]["maker"]), str(mk), "the maker's own module")
						assert_true(int(r.db.modules[it["id"]]["tier"]) <= shown, "at or under the tier")
	_at_battle(r, 1 + 2 * Gauntlet.TIER_EVERY)
	var any_upper := false
	for mk in r.db.makers.keys():
		for it in r._offer_choices(str(mk)):
			if it["kind"] == "chassis" and r.db.chassis_tier(it["id"]) > 1:
				any_upper = true
	assert_true(any_upper, "a late offer can bring an upper-tier chassis (every maker, the capital's too)")


## The campaign's first battle, here too (Ryan, 19 November; one code tree): the opening
## domain's, fought by the draft's three, its offer the fourth machine.
func test_the_first_battle_is_the_opening_domains_and_its_offer_the_fourth_machine() -> void:
	var opening := ContentDB.load_default().opening_faction()
	assert_true(not opening.is_empty(), "content marks the opening domain")
	var later := {}
	for seed_value in range(1, 13):
		var r := _run(seed_value)
		assert_eq(r.battle, 1, "the first battle")
		assert_eq(r.lead, opening, "seed %d: the first battle is the opening domain's" % seed_value)
		for e in r.encounters:
			assert_eq(str(e["domain"]), opening, "every fight of it")
		r.start_battle()
		assert_eq(r.units.size(), Gauntlet.START_MACHINES, "fought by the draft's three")
		for i in range(r.encounters.size()):
			_end(r, Skirmish.Outcome.VICTORY)
		var offer: Dictionary = r.rewards[r.rewards.size() - 1]
		assert_eq(str(offer["kind"]), "offer", "the offer comes last")
		var choices: Array = offer["choices"]
		var held: Array = r.roster.map(func(m) -> String: return m.chassis)
		assert_eq(choices.size(), mini(Gauntlet.CHOICES, Campaign.machines_open(r.db, str(offer["maker"]), 0, held).size()), "three of the maker's machines, or as many as it has")
		assert_true(choices.size() >= 1, "a maker with a machine to put up")
		for it in choices:
			assert_eq(str(it["kind"]), "chassis", "machines alone: the fourth is never weighed against kit")
			assert_eq(str(r.db.chassis[it["id"]]["maker"]), str(offer["maker"]), "one maker's")
			assert_eq(r.db.chassis_tier(it["id"]), 1, "tier one")
			assert_true(r.db.chassis_runnable(it["id"]), "one the engine fields")
			assert_false(held.has(it["id"]), "one the roster lacks")
		while r.rewards.size() > 1:
			r.take(0)
		assert_true(r.take(0), "the machine taken")
		assert_eq(r.roster.size(), Gauntlet.SQUAD, "the fourth machine")
		assert_eq(r.squad.size(), Gauntlet.SQUAD, "in the squad")
		later[r.lead] = true
		# The second battle's offer is the catalogue's again: a chassis, a component, a module.
		r.start_battle()
		for i in range(r.encounters.size()):
			_end(r, Skirmish.Outcome.VICTORY)
		var second: Array = r.rewards[r.rewards.size() - 1]["choices"]
		assert_true(second.filter(func(it) -> bool: return it["kind"] == "chassis").size() <= 1, "a later offer holds one machine at most")
	assert_true(later.size() > 1, "the second battle's domain is drawn at random")


func test_taking_the_rewards_stocks_them_and_opens_the_hangar_on_the_next_battle() -> void:
	var r := _run()
	r.start_battle()
	for i in range(r.encounters.size()):
		_end(r, Skirmish.Outcome.VICTORY)
	var owed := r.rewards.size()
	var stocked := 0
	while r.state == Gauntlet.REWARDS:
		var reward: Dictionary = r.rewards[0]
		var pick := 0
		for i in range(reward["choices"].size()):
			if reward["choices"][i]["kind"] == "chassis":
				pick = i
		var item: Dictionary = reward["choices"][pick]
		var before_roster := r.roster.size()
		assert_true(r.take(pick), "taken")
		if item["kind"] == "chassis":
			assert_eq(r.roster.size(), before_roster + 1, "a chassis joins the roster")
			assert_eq(r.roster[r.roster.size() - 1].loadout, r.db.chassis[item["id"]].get("loadout", []), "in its stock")
			assert_true(r.squad.has(r.roster[r.roster.size() - 1].uid), "and the squad, which had room")
		elif item["kind"] == "component":
			assert_true(int(r.components.get(item["id"], 0)) >= 1, "a piece goes to the stores")
		else:
			assert_true(int(r.modules.get(item["id"], 0)) >= 1, "a module goes to the stores")
		stocked += 1
	assert_eq(stocked, owed, "every reward taken once")
	assert_eq(r.state, Gauntlet.HANGAR, "the hangar")
	assert_eq(r.battle, 2, "the next battle shown")
	assert_false(r.take(0), "nothing more owed")


func test_the_hangar_fits_from_the_stores_and_the_basics_are_free() -> void:
	var r := _run()
	var m: Gauntlet.Machine = r.roster[0]
	var piece := ""
	for it in r.pool(1):
		if it["kind"] == "component":
			piece = it["id"]
			break
	var basic := str(r.db.basics()[0])
	var old := str(m.loadout[0])
	assert_false(r.fit(m.uid, 0, piece), "nothing in the stores to fit")
	r.components[piece] = 1
	assert_true(r.fit(m.uid, 0, piece), "a stored piece fits")
	assert_eq(m.loadout[0], piece, "on that hardpoint")
	assert_false(r.components.has(piece), "out of the stores")
	assert_eq(int(r.components.get(old, 0)), 0 if r.db.is_basic(old) else 1, "the piece it replaced back in the stores, unless a basic")
	assert_true(r.fit(m.uid, 0, basic), "a basic fits without stores")
	assert_eq(int(r.components.get(piece, 0)), 1, "the stored piece back again")
	var size_before := m.loadout.size()
	assert_true(r.fit(m.uid, 0, ""), "a hardpoint stripped")
	assert_eq(m.loadout.size(), size_before - 1, "one fewer fitted")
	assert_false(r.fit(m.uid, r.hardpoints(m), basic), "no hardpoint past the chassis's")
	var mid := str(r.db.modules.keys()[0])
	assert_false(r.fit_module(m.uid, 0, mid), "no module in the stores")
	r.modules[mid] = 2
	assert_true(r.fit_module(m.uid, 0, mid), "a module in a slot")
	assert_true(r.fit_module(m.uid, 1, mid), "the same module twice")
	assert_false(r.fit_module(m.uid, r.module_slots(m), mid), "no slot past the chassis's")
	assert_true(r.fit_module(m.uid, 0, ""), "a slot emptied")
	assert_eq(int(r.modules.get(mid, 0)), 1, "back in the stores")
	assert_false(r.set_squad([]), "a squad has someone in it")
	assert_false(r.set_squad([m.uid, m.uid]), "each machine once")
	assert_true(r.set_squad([m.uid]), "one machine may go alone")
	r.start_battle()
	assert_false(r.fit(m.uid, 0, basic), "no refit while a battle is on")
	assert_eq(r.units[0].modules.size(), 1, "the battle's machine wears its module")


## A fight holds the pack it is against, as the map's does, whichever encounter it is and resumed too:
## what a pack calls back (the Wild Huntsman's Horn) is counted against what rode out with it.
func test_a_fight_holds_the_pack_it_is_against() -> void:
	var r := _run()
	var hunt := {}
	for t in [1, 2, 3]:
		for c in r.db.wandering_compositions(t):
			for m in c["members"]:
				for a in r.db.foes[str(m[0])].get("actions", []):
					if bool(a.get("refill", false)):
						hunt = {"composition": str(c["id"]), "caller": str(m[0]), "calls": a, "tier": t}
	assert_false(hunt.is_empty(), "content has a wanderer that calls its own back")
	_at_battle(r, 1 + Campaign.TIER_EVERY * (int(hunt["tier"]) - 1))
	assert_true(r.start_battle(), "into the battle")
	for i in range(r.encounters.size()):
		r.fight = i
		r.current = null
		var unit := r.encounter_unit(r.encounters[i])
		var got := r.open_fight().packs.map(func(u: Unit) -> Array: return [u.is_boss, u.member_list(), u.lineup, u.boss_tier])
		assert_eq(got, [[unit.is_boss, unit.member_list(), unit.lineup, unit.boss_tier]], "encounter %d (%s)" % [i, r.encounters[i]["kind"]])
	r.fight = 0
	r.encounters[0] = {"kind": "elite", "domain": r.lead, "foe": str(hunt["composition"])}
	r.current = null
	var sk := r.open_fight()
	sk.begin()
	sk.start_round()
	var back := SaveGame.gauntlet_from_dict(JSON.parse_string(JSON.stringify(SaveGame.gauntlet_to_dict(r))))
	for fight in [sk, back.current]:
		var caller: Foe = fight.field_foes().filter(func(f: Foe) -> bool: return f.content_id == str(hunt["caller"]))[0]
		var kind := str(hunt["calls"]["foe"])
		assert_eq(fight.refill_short(caller, hunt["calls"]), 0, "all that rode out stand")
		var one: Foe = fight.field_foes().filter(func(f: Foe) -> bool: return f.content_id == kind)[0]
		one.hp = 0
		one.stays_down = true
		fight._clear_dead()
		assert_eq(fight.refill_short(caller, hunt["calls"]), 1, "one down, one to call back")


func test_a_run_saves_and_resumes_mid_fight_alike() -> void:
	var r := _run(9)
	r.components[str(r.pool(2)[0]["id"])] = 1
	r.finals_won.append(str(r.db.factions.keys()[0]))
	r.start_battle()
	_end(r, Skirmish.Outcome.VICTORY)
	var sk := r.open_fight()
	sk.begin()
	sk.start_round()
	var pol := Policy.make(Policy.GREEDY, 3)
	pol.play_round(sk)
	if sk.outcome == Skirmish.Outcome.NONE:
		sk.end_round()
	assert_true(SaveGame.save_gauntlet(r, TMP), "written")
	var back := SaveGame.load_gauntlet(TMP)
	assert_true(back != null, "read back")
	assert_eq(back.state, r.state, "the state")
	assert_eq(back.battle, r.battle, "the battle")
	assert_eq(back.fight, r.fight, "the fight")
	assert_eq(back.encounters, r.encounters, "its encounters")
	assert_eq(back.squad, r.squad, "the squad")
	assert_eq(back.components, r.components, "the stores")
	assert_eq(back.party, r.party, "the party")
	assert_eq(back.finals_won, r.finals_won, "the finals won")
	assert_eq(back.rng.state, r.rng.state, "the run's random stream")
	assert_true(back.current != null, "the fight came back")
	for i in range(r.units.size()):
		assert_eq(back.units[i].hull, r.units[i].hull, "a machine's hull")
		assert_eq(back.units[i].shield, r.units[i].shield, "its shield")
	for ms in back.current.mechs:
		assert_true(back.units.has(ms.unit), "the fight's machines are the run's")
	# Both play on the same: the fight, then the run.
	var pa := Policy.make(Policy.GREEDY, 21)
	var pb := Policy.make(Policy.GREEDY, 21)
	for pair in [[pa, r.current], [pb, back.current]]:
		var p: Policy = pair[0]
		var s: Skirmish = pair[1]
		if s.outcome == Skirmish.Outcome.NONE:
			p.play(s)
	assert_eq(back.current.outcome, r.current.outcome, "the same outcome")
	assert_eq(back.current.round, r.current.round, "in the same round")
	var ra := r.finish_fight()
	var rb := back.finish_fight()
	assert_eq(rb["won"], ra["won"], "the run takes it alike")
	assert_eq(back.state, r.state, "and stands alike")
	SaveGame.clear(TMP)
	assert_true(SaveGame.load_gauntlet(TMP) == null, "cleared")


func test_the_bot_plays_a_battle_to_its_end() -> void:
	var r := _run(4)
	r.start_battle()
	var guard := 0
	while r.state == Gauntlet.BATTLE and guard < 16:
		guard += 1
		var sk := r.open_fight()
		sk.begin()
		var pol := Policy.make(Policy.GREEDY, guard)
		pol.play(sk)
		assert_false(pol.stalled, "the fight ends")
		r.finish_fight()
	assert_true(r.state == Gauntlet.REWARDS or r.state == Gauntlet.OVER, "won with rewards owed, or lost")
	assert_eq(r.history.size(), 1, "the battle reported")
