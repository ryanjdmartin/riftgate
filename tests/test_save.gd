extends TestCase

## Save and resume, headless: a battle written as data and read back plays on exactly as
## the original would have. Content builds the team (the real dice and passives are the
## point); the assertions never name a specific entry's passive.

const TMP := "user://test_battle.json"


func _team() -> Array:
	var db := ContentDB.load_default()
	var out: Array = []
	var uid := 1
	for id in db.default_team():
		out.append(db.make_mech(id, uid))
		uid += 1
	return out


func _battle(seed_value: int = 5) -> Battle:
	var b := Battle.new(seed_value)
	b.setup(_team(), "")
	quiet_start(b)   # a save's rules, not the opening's (TestCase.quiet_start)
	return b


## Park a pack beside a machine, rooted and pushing, so it can be attacked.
func _engage(b: Battle, sq: Unit, m: Unit) -> void:
	var spot := m.pos
	for n in Hex.neighbors(m.pos):
		if b.field.can_stand(sq, n):
			spot = n
			break
	sq.pos = spot
	sq.movespeed = 0
	sq.behaviour = "push"


## The same skirmish played from two copies of one state by the same bot with the same
## seed: the fights must match blow for blow.
func _play_alike(a: Skirmish, b: Skirmish) -> void:
	var pa := Policy.make(Policy.GREEDY, 11)
	var pb := Policy.make(Policy.GREEDY, 11)
	for pair in [[pa, a], [pb, b]]:
		var pol: Policy = pair[0]
		var sk: Skirmish = pair[1]
		# Finish the round under way first: the bot's play begins at a round's start.
		if sk.state == Skirmish.State.ASSIGN:
			pol.play_round(sk)
			if sk.outcome == Skirmish.Outcome.NONE:
				sk.end_round()
		if sk.outcome == Skirmish.Outcome.NONE:
			pol.play(sk)
	assert_eq(a.outcome, b.outcome, "the same outcome")
	assert_eq(a.round, b.round, "in the same round")
	assert_eq(a.log.size(), b.log.size(), "the same log length")
	for i in range(mini(a.log.size(), b.log.size())):
		if a.log[i] != b.log[i]:
			assert_eq(a.log[i], b.log[i], "the logs agree at line %d" % i)
			break
	for i in range(a.mechs.size()):
		assert_eq(a.mechs[i].unit.hull, b.mechs[i].unit.hull, "%s's hull" % a.mechs[i].unit.display_name)
		assert_eq(a.mechs[i].heat, b.mechs[i].heat, "%s's heat" % a.mechs[i].unit.display_name)


## A pack's heads as it was fielded ride in the save (10 November), so a pack a fight has worn
## strikes the wall by the same share after a reload.
func test_a_worn_packs_strike_rides_in_the_save() -> void:
	var b := _battle()
	var sq: Unit = b.field.packs()[0]
	assert_eq(sq.full_strength, Battlefield.heads(sq), "fielded, it remembers its heads")
	var whole := Battlefield.strike_of(sq)
	if sq.members.is_empty():
		sq.strength = maxi(1, sq.strength / 2)
	else:
		sq.set_members([[str(sq.members[0][0]), 1]])
	var worn := Battlefield.strike_of(sq)
	assert_true(worn < whole or Battlefield.heads(sq) == sq.full_strength, "worn, it strikes for less: %d against %d" % [worn, whole])
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))
	var back := SaveGame.from_dict(d)
	var again: Unit = back.field.unit_by_id(sq.id)
	assert_eq(again.full_strength, sq.full_strength, "the count comes back")
	assert_eq(Battlefield.strike_of(again), worn, "and so does its strike")


## A pusher's wall segment rides in the save (the long wall brief 3.3).
func test_a_pushers_wall_segment_rides_in_the_save() -> void:
	var b := _battle()
	var sq: Unit = b.field.packs()[0]
	sq.goal_col = 3
	var back := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	assert_eq(back.field.unit_by_id(sq.id).goal_col, 3, "the segment comes back")
	for p in b.field.packs():
		assert_eq(back.field.unit_by_id(p.id).goal_col, p.goal_col, "%s keeps its segment" % p.display_name)


func test_a_battle_in_plan_round_trips() -> void:
	var b := _battle()
	var m: Unit = b.mechs()[0]
	var dest: Vector2i = b.destinations_for(m).keys()[0]
	b.move_to(m, dest)
	var hunted: Unit = b.mechs()[1]
	var hunter: Unit = b.field.packs()[0]
	_engage(b, hunter, hunted)
	hunter.behaviour = "hunt"
	hunter.prey = hunted.id
	b.forced = b.field.forced_fights()
	b.spent[b.mechs()[2].id] = 1
	b.orders[hunted.id] = hunter
	var d := SaveGame.to_dict(b)
	var text := JSON.stringify(d)
	var back := SaveGame.from_dict(JSON.parse_string(text))
	assert_eq(back.seed_value, b.seed_value, "the seed")
	assert_eq(back.faction, b.faction, "the faction")
	assert_eq(back.state, Battle.State.PLAN, "still planning")
	assert_eq(back.field.units.size(), b.field.units.size(), "every unit")
	assert_eq(back.map.terrain, b.map.terrain, "the same map from the same seed")
	assert_eq(back.field.gate_hp, b.field.gate_hp, "the gate")
	assert_eq(back.field.unit_by_id(m.id).pos, dest, "the machine where it moved")
	assert_eq(back.moved, b.moved, "who has moved this action")
	assert_true(back.moved.has(m.id), "the machine among them, in one go")
	assert_true(back.can_undo(), "and its move can still be taken back")
	assert_eq(back.spent, b.spent, "who has fought")
	assert_eq(back.forced.size(), 1, "the fight a hunter forced")
	assert_eq((back.forced[0]["prey"] as Unit).id, hunted.id, "on its prey")
	assert_eq((back.forced[0]["hunters"][0] as Unit).id, hunter.id, "by its hunter")
	assert_eq(back.orders.size(), 1, "the order given")
	assert_eq((back.orders[hunted.id] as Unit).id, hunter.id, "onto its pack")
	var bm: Unit = back.field.unit_by_id(m.id)
	assert_eq(bm.display_name, m.display_name, "the machine by id")
	assert_eq(bm.die.size(), m.die.size(), "its die")
	for i in range(m.die.size()):
		assert_eq(bm.die.faces[i].to_dict(), m.die.faces[i].to_dict(), "entry %d" % i)
		assert_eq(bm.die.faces[i].component, m.die.faces[i].component, "entry %d's component" % i)
		assert_eq(bm.die.faces[i].fixed, m.die.faces[i].fixed, "entry %d fixed" % i)
	assert_eq(bm.modifiers.size(), m.modifiers.size(), "its passives")
	assert_eq(Effects.describe(bm), Effects.describe(m), "read the same")
	assert_eq(bm.hull_max, m.hull_max, "the same hull through the pipeline")
	assert_eq(back.boss != null, b.boss != null, "the boss")
	if back.boss != null:
		assert_eq(back.boss.id, b.boss.id, "by id")
	# Written twice, the data is the same: nothing drifts through a round trip.
	assert_eq(JSON.stringify(SaveGame.to_dict(back)), JSON.stringify(SaveGame.to_dict(SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(back)))))), "stable")


## The mechanics audit (25 October): a battle read back from its save keeps the tide's lists (its
## packs by rating, its hunting packs, and where each list stands) and dresses every pack Rift
## Pressure spawns from the content (its move, its composition's pace where it names one, and its
## hunt as its composition says), a resumed fight calls content up as a fresh one does (a fallen
## Gel splits), and a final's commanders come back with it.
func test_a_resumed_battle_dresses_its_spawns_and_its_fight_calls_content_up() -> void:
	var b := Battle.new(4)
	b.lineup = ["warrior"]
	b.escort = ["goblin", 3]
	b.setup(_team(), "meadow")
	quiet_start(b)   # no catch from the opening comes first
	var back := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	assert_eq(back.lineup, b.lineup, "the rift's commanders")
	assert_eq(back.escort, b.escort, "and its escort")
	var profiles: Dictionary = b.db.pack_profiles()
	# A composition as the field reads it, whatever JSON made of its numbers.
	var read := func(c: Dictionary) -> Array: return [str(c["id"]), str(c["size"]), str(c["faction"]), ContentDB.squad_of(c), str(c.get("lead", "")), str(c.get("hunts", "")), int(c.get("pace", 0)), c["members"], Array(c.get("layout", []))]
	var ratings: Array = b.field.graded.keys()
	ratings.sort()
	var kept: Array = back.field.graded.keys()
	kept.sort()
	assert_false(ratings.is_empty(), "the tide has its lists by rating")
	assert_eq(kept, ratings, "a list for every rating rides in the save")
	for r in ratings:
		assert_eq((back.field.graded[r] as Array).map(read), (b.field.graded[r] as Array).map(read), "the packs for %d as they were, in their order" % int(r))
		assert_eq(int(back.field._graded_at.get(r, -1)), int(b.field._graded_at.get(r, -1)), "and where the list stands")
	assert_eq(back.field.hunters.map(read), b.field.hunters.map(read), "the hunting packs with them, each composition's hunt with it")
	assert_true(not back.field.hunters.is_empty() and back.field.hunters.all(func(c) -> bool: return c.has("hunts")), "a hunting composition among them, to read")
	assert_eq(back.field._hunter_index, b.field._hunter_index, "and which comes next")
	var by_id := {}
	for c in tide_lists(back.field):
		by_id[str(c["id"])] = c
	var hunted := 0
	for peak in range(4):   # a hunting pack comes out of the rift at the second peak and the fourth
		var before := back.field.packs().size()
		assert_true(back.field.tick_pressure(back.field.rift_pressure_max), "the rift spawns")
		var sent: Array = back.field.packs().slice(before)
		assert_true(sent.size() >= Battlefield.sends_a_peak(), "peak %d: the rift's packs at least (%d)" % [peak + 1, sent.size()])
		for spawned: Unit in sent:
			var p: Dictionary = profiles.get(spawned.foe_id, {})
			assert_false(p.is_empty(), "a content foe: %s" % spawned.foe_id)
			var comp: Dictionary = by_id.get(spawned.composition, {})
			assert_false(comp.is_empty(), "%s: one of the tide's own" % spawned.composition)
			var pace := 99
			for m in spawned.member_list():
				pace = mini(pace, int(profiles.get(str(m[0]), {}).get("movespeed", Unit.PACK_MOVE)))
			if int(comp.get("pace", 0)) > 0:
				pace = int(comp["pace"])
			assert_eq(spawned.movespeed, pace, "%s: its move, its composition's pace or else its slowest member's" % spawned.composition)
			assert_eq(spawned.behaviour, "hunt" if comp.has("hunts") else "push", "%s: its walk, its composition's" % spawned.composition)
			if comp.has("hunts"):
				hunted += 1
				assert_eq(spawned.hunts, str(comp["hunts"]), "%s: by its caveat" % spawned.composition)
	assert_true(hunted > 0, "a hunting pack came out of the resumed rift, dressed to hunt")
	var m: Unit = b.mechs()[0]
	# A pack that fields a Gel, sent by the rift: whichever of the tier's formations holds one
	# (the Meadow's stand in its formations since the pass of 10 November).
	var sq: Unit = null
	for c in b.db.compositions("meadow", 1, "formation"):
		if sq == null and (c["members"] as Array).any(func(e) -> bool: return str(e[0]) == "gel"):
			sq = b.field.emerge(c, b.map.rift)
	assert_true(sq != null, "the Meadow fields a Gel in a formation")
	_engage(b, sq, m)
	var sk := b.attack(sq, [m])
	sk.begin()
	sk.start_round()
	var resumed := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	var sk2: Skirmish = resumed.current
	assert_true(sk2.foe_factory.is_valid(), "the resumed fight can call content up")
	for f in sk2.field_foes():
		if f.content_id == "gel":
			f.hp = 0
			break
	sk2.end_round()
	var halves := 0
	for f in sk2.field_foes():
		if f.content_id == "gel_half":
			halves += 1
	assert_eq(halves, 2, "and a Gel it fells splits in two")


func test_a_skirmish_under_way_resumes_and_plays_on_alike() -> void:
	var b := _battle(9)
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	var sk := b.attack(sq, [m])
	assert_eq(b.state, Battle.State.SKIRMISH, "a fight")
	assert_true(sk != null, "a fight")
	sk.begin()
	sk.start_round()
	# A round in: dice spent, a reroll, statuses about, the enemy's blows landed.
	var pol := Policy.make(Policy.GREEDY, 3)
	pol.play_round(sk)
	if sk.outcome == Skirmish.Outcome.NONE:
		sk.end_round()
	if sk.outcome == Skirmish.Outcome.NONE:
		sk.start_round()
		if sk.rerolls_left > 0:
			sk.reroll([0])
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))
	var back := SaveGame.from_dict(d)
	assert_eq(back.state, Battle.State.SKIRMISH, "still in the fight")
	assert_true(back.current != null, "the skirmish came back")
	var sk2: Skirmish = back.current
	assert_eq(sk2.round, sk.round, "the round")
	assert_eq(sk2.rerolls_left, sk.rerolls_left, "the rerolls")
	assert_eq(sk2.state, sk.state, "the state")
	assert_eq(sk2.mechs.size(), sk.mechs.size(), "the machines")
	for i in range(sk.mechs.size()):
		assert_eq(sk2.mechs[i].face_index, sk.mechs[i].face_index, "the die showing")
		assert_eq(sk2.mechs[i].heat, sk.mechs[i].heat, "the heat")
		assert_eq(sk2.mechs[i].unit.id, sk.mechs[i].unit.id, "the same unit of the field")
		assert_true(back.field.units.has(sk2.mechs[i].unit), "and it is the field's unit, not a copy")
	assert_eq(sk2.field_foes().size(), sk.field_foes().size(), "the foes on the field")
	for col in range(sk.columns):
		var a_front: Foe = sk.front[col]
		var b_front: Foe = sk2.front[col]
		assert_eq(a_front == null, b_front == null, "column %d front" % col)
		if a_front != null and b_front != null:
			assert_eq(b_front.hp, a_front.hp, "its hit points")
			assert_eq(b_front.display_name, a_front.display_name, "its name")
			assert_eq(sk.mechs.find(a_front.target), sk2.mechs.find(b_front.target), "its target")
			assert_eq(Effects.describe(b_front), Effects.describe(a_front), "its statuses")
	assert_eq(sk2.rng.state, sk.rng.state, "the fight's random stream")
	assert_eq(sk2.packs.size(), sk.packs.size(), "the packs it will shrink")
	_play_alike(sk, sk2)
	# And the battle takes the resumed fight back the same way.
	b.finish_skirmish()
	back.finish_skirmish()
	assert_eq(back.state, b.state, "the battle's state after")
	assert_eq(back.field.units.size(), b.field.units.size(), "the same units left")
	assert_eq(back.field.rift_pressure, b.field.rift_pressure, "the same pressure")
	var m2 := back.field.unit_by_id(m.id)
	assert_eq(m2 == null, not b.field.units.has(m), "the machine wrecked alike, or standing alike")
	if m2 != null:
		assert_eq(back.actions_left(m2), b.actions_left(m), "and the machine spent alike")


func test_a_foe_keeps_its_role_and_its_death_through_the_trip() -> void:
	# A fight resumed mid-way plays on alike: the plaque's boss (the content's word since 15
	# October), a splitter's summon and a foe gone whole all ride in the save.
	var sk := Skirmish.new(1)
	var boss := Foe.make("warden", 100, 20)
	boss.boss = true
	var splitter := Foe.make("blob", 40, 10)
	splitter.on_death = {"summon": "blob_half", "count": 2}
	var gone := Foe.make("cinder", 30, 10)
	gone.stays_down = true
	var trip := func(f: Foe) -> Foe: return SaveGame._foe_from(JSON.parse_string(JSON.stringify(SaveGame._foe_dict(f, sk))), sk)
	assert_true((trip.call(boss) as Foe).boss, "the boss stays the boss, human-sized")
	var split: Foe = trip.call(splitter)
	assert_eq(str(split.on_death.get("summon", "")), "blob_half", "the splitter still splits")
	assert_eq(split.on_death.get("count", 0), 2, "into as many, a whole number")
	assert_true((trip.call(gone) as Foe).stays_down, "a foe gone whole stays down")


## A composition's members ride in the save (30 October), and a fight's tallies by type with
## them, so a resumed battle keeps its packs by member and its kills at their menace.
func test_a_compositions_members_survive_the_trip() -> void:
	var b := _battle()
	var host: Unit = b.field.packs()[0]
	host.set_members([["revenant", 2], ["ghost", 1]])
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))
	var back := SaveGame.from_dict(d)
	var again := back.field.unit_by_id(host.id)
	assert_eq(again.members, [["revenant", 2], ["ghost", 1]], "the members as they were")
	assert_eq(again.foe_id, "revenant", "the lead's type")
	assert_eq(again.strength, 3, "and the count")
	var sk := Skirmish.new(3)
	sk.add_mech(b.mechs()[0])
	sk.add_foes(b.db.foes_for(host), host)
	sk.kills[host.id] = {"revenant": 1, "gel_half": 2}
	var sd: Dictionary = JSON.parse_string(JSON.stringify(SaveGame._skirmish_dict(sk, b.field)))
	var sk2 := SaveGame._skirmish_from(sd, b.field)
	assert_eq(sk2.kills_by_type(host), {"revenant": 1, "gel_half": 2}, "the kills by type survive the trip")


func test_damage_and_statuses_survive_the_trip() -> void:
	var b := _battle(4)
	var m: Unit = b.mechs()[0]
	# A battle reward and a skirmish status, by hand.
	Effects.grant(m, Effects.make({"id": "reward", "name": "Reward", "description": "", "effects": [{"trigger": "static", "effect": "add_stat", "stat": "hull", "value": 20}]}, Effects.BATTLE, "reward"))
	Effects.stack(m, Effects.STATUS["ablating_mech"], Effects.SKIRMISH, "foe:x", 2, Effects.DECAY_TURN)
	Effects.stack(m, Effects.STATUS["scorched"], Effects.SKIRMISH, "foe:x", 2, Effects.DECAY_TURN_ALL)
	m.hull = 33
	m.shield = 7
	var back := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	var bm: Unit = back.field.unit_by_id(m.id)
	for i in range(m.die.faces.size()):
		assert_eq(bm.die.faces[i].component, m.die.faces[i].component, "entry %d keeps its component" % i)
	assert_eq(bm.hull, 33, "hull as it was")
	assert_eq(bm.shield, 7, "shield as it was")
	assert_eq(bm.hull_max, m.hull_max, "the reward still counts")
	assert_eq(Effects.stacks_of(bm, "ablating_mech"), 2, "the status and its stacks")
	Effects.turn_tick(bm)
	assert_eq(Effects.stacks_of(bm, "ablating_mech"), 1, "Ablating still loses a stack at the turn's end")
	assert_eq(Effects.stacks_of(bm, "scorched"), 0, "and Scorched every stack: each keeps its decay")


func test_the_file_is_written_read_and_cleared() -> void:
	SaveGame.clear(TMP)
	assert_false(SaveGame.exists(TMP), "nothing to begin with")
	assert_true(SaveGame.load(TMP) == null, "and nothing loads")
	var b := _battle(2)
	assert_true(SaveGame.save(b, TMP), "written")
	assert_true(SaveGame.exists(TMP), "there")
	assert_true(SaveGame.save(b, TMP), "and written over")
	assert_false(FileAccess.file_exists(TMP + ".new"), "with nothing left beside it")
	var back := SaveGame.load(TMP)
	assert_true(back != null, "read")
	assert_eq(back.seed_value, 2, "the same battle")
	SaveGame.clear(TMP)
	assert_false(SaveGame.exists(TMP), "cleared")
	# A file from another version is refused rather than misread.
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 999}))
	f.close()
	assert_true(SaveGame.load(TMP) == null, "an unknown version loads nothing")
	SaveGame.clear(TMP)


## A save no build now reads, another version's or a file cut short, is no save: nothing offers to
## continue what would not open, a battle, a campaign and a Gauntlet alike.
func test_a_save_this_build_cannot_read_is_no_save() -> void:
	for f in [
			[func(at: String) -> bool: return SaveGame.save(_battle(2), at), func(at: String) -> bool: return SaveGame.exists(at), func(at: String) -> Variant: return SaveGame.load(at)],
			[func(at: String) -> bool: return SaveGame.save_campaign(Campaign.new(3), at), func(at: String) -> bool: return SaveGame.campaign_exists(at), func(at: String) -> Variant: return SaveGame.load_campaign(at)],
			[func(at: String) -> bool: return SaveGame.save_gauntlet(Gauntlet.new(3), at), func(at: String) -> bool: return SaveGame.gauntlet_exists(at), func(at: String) -> Variant: return SaveGame.load_gauntlet(at)]]:
		SaveGame.clear(TMP)
		assert_false((f[1] as Callable).call(TMP), "no file, no save")
		assert_true((f[0] as Callable).call(TMP), "written")
		assert_true((f[1] as Callable).call(TMP) and (f[2] as Callable).call(TMP) != null, "a save this build wrote is one, and opens")
		var text := FileAccess.get_file_as_string(TMP)
		var older: Dictionary = JSON.parse_string(text)
		older["version"] = int(older["version"]) - 1
		_write(JSON.stringify(older))
		assert_true((f[2] as Callable).call(TMP) == null, "a version older: it will not open")
		assert_false((f[1] as Callable).call(TMP), "so none is said to be saved")
		_write(text.left(text.length() / 2))
		assert_false((f[1] as Callable).call(TMP), "nor for a file cut short as it was written")
		SaveGame.clear(TMP)


func _write(text: String) -> void:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## The orders come back in the order they were given, through the file: ENGAGE fights the first
## first, and UNDO takes the last back. By the ids as words, 12 would stand before 3.
func test_the_orders_come_back_in_the_order_they_were_given() -> void:
	var b := _battle()
	var packs := b.field.packs()
	var given: Array = []
	for uid in [3, 12, 1]:
		b.orders[uid] = packs[given.size() % packs.size()]
		given.append(uid)
	assert_true(SaveGame.save(b, TMP), "written")
	var back := SaveGame.load(TMP)
	assert_eq(back.orders.keys(), given, "as given")
	SaveGame.clear(TMP)


## What a fight has tallied for Sponsorship, and what a drain took off this round's rerolls, are the
## fight's own numbers: put down mid-round and taken up again, it carries both on.
func test_a_fight_put_down_keeps_its_tallies() -> void:
	var b := _battle(9)
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	var sk := b.attack(sq, [m])
	sk.begin()
	sk.start_round()
	sk.sponsorship = {"guarded": 7, "damaging_spends": 3, "quiet_spends": 2}
	sk.drained = 1
	sk.reroll_debt = 2
	var back := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))).current
	assert_eq(back.sponsorship, {"guarded": 7, "damaging_spends": 3, "quiet_spends": 2}, "the Sponsorship tallies")
	assert_eq([back.drained, back.reroll_debt], [1, 2], "the rerolls drained, and those owed")
	var copy := SaveGame.clone_skirmish(sk)
	copy.sponsorship["guarded"] = 99
	assert_eq(sk.sponsorship["guarded"], 7, "a copy's tallies are its own")


## The menace a battle's packs have paid, by domain, rides in its save; a battle a build from before
## the count by domain (25 December) saved has the whole tally alone, and all of it is its own
## domain's, as that build banked it.
func test_a_battles_menace_by_domain_survives_the_trip() -> void:
	var b := _battle()
	b.menace_killed = 900
	b.menace_by = {"peak": 700, "marsh": 200}
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))
	assert_eq(SaveGame.from_dict(d).menace_by, b.menace_by, "each domain's count comes back")
	d.erase("menace_by")
	assert_eq(SaveGame.from_dict(d).menace_by, {b.faction: 900}, "a save without it gives the tally to the battle's own domain")


## The Mines (the Lammergeier's, 9 November) ride the save: a foe's Mine is a status, its damage
## and its riders, so a resumed fight blows it alike.
func test_the_mines_survive_the_trip() -> void:
	var b := _battle(9)
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	var sk := b.attack(sq, [m])
	sk.begin()
	sk.start_round()
	m.grant_passive({"id": "bay", "name": "Bay", "description": "", "effects": [{"trigger": "static", "effect": "mine_on_spend", "value": 2}]})
	var foe: Foe = sk.field_foes()[0]
	sk._add_mine(foe, 5, {"stacks": {"ablating": 2, "vitriol": 1}, "keywords": ["shock", "expose"]})
	var back := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	var sk2: Skirmish = back.current
	var foe2: Foe = sk2.field_foes()[0]
	var mine := Skirmish.mine_of(foe2)
	assert_eq(int(mine.get("damage", 0)), 5, "its damage")
	assert_eq([int(mine["riders"]["stacks"]["ablating"]), int(mine["riders"]["stacks"]["vitriol"])], [2, 1], "its stacks by status")
	assert_eq(mine["riders"]["keywords"], ["shock", "expose"], "its flags, as a list")
	assert_eq(JSON.stringify(mine), JSON.stringify(Skirmish.mine_of(foe)), "the Mine as it was")


## The planner's copy (SaveGame.clone_skirmish, 22 October): every unit its own, the fight under
## way carried whole, so the copy plays on blow for blow as the original would, and playing it
## to its end touches nothing of the original's.
func test_a_clone_plays_on_alike_and_leaves_the_original_alone() -> void:
	var b := _battle(9)
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	var sk := b.attack(sq, [m])
	sk.begin()
	sk.start_round()
	var first := Policy.make(Policy.GREEDY, 3)
	first.play_round(sk)
	if sk.outcome == Skirmish.Outcome.NONE:
		sk.end_round()
	if sk.outcome == Skirmish.Outcome.NONE:
		sk.start_round()
	var c := SaveGame.clone_skirmish(sk)
	assert_eq(c.mechs.size(), sk.mechs.size(), "the machines")
	for i in range(sk.mechs.size()):
		assert_true(c.mechs[i].unit != sk.mechs[i].unit, "each machine the copy's own")
		assert_eq(c.mechs[i].unit.id, sk.mechs[i].unit.id, "of the same unit")
		assert_eq(c.mechs[i].face_index, sk.mechs[i].face_index, "the die showing")
	assert_eq(c.rng.state, sk.rng.state, "the random stream where it stood")
	assert_eq(c.field_foes().size(), sk.field_foes().size(), "the foes on the field")
	assert_eq(c.log.size(), 0, "and no log")
	var mark := sk.log.size()
	var stream := sk.rng.state
	var hull: Array = []
	for ms in sk.mechs:
		hull.append(ms.unit.hull)
	var hp: Array = []
	for f in sk.field_foes():
		hp.append(f.hp)
	var copy_pol := Policy.make(Policy.GREEDY, 11)
	if c.state == Skirmish.State.ASSIGN:
		copy_pol.play_round(c)
		if c.outcome == Skirmish.Outcome.NONE:
			c.end_round()
	if c.outcome == Skirmish.Outcome.NONE:
		copy_pol.play(c)
	assert_true(c.outcome != Skirmish.Outcome.NONE, "the copy was played to its end")
	assert_eq(sk.log.size(), mark, "the original's log untouched")
	assert_eq(sk.rng.state, stream, "its random stream")
	for i in range(sk.mechs.size()):
		assert_eq(sk.mechs[i].unit.hull, hull[i], "its machines' hull")
	var now: Array = []
	for f in sk.field_foes():
		now.append(f.hp)
	assert_eq(now, hp, "its foes' hit points")
	var pol := Policy.make(Policy.GREEDY, 11)
	if sk.state == Skirmish.State.ASSIGN:
		pol.play_round(sk)
		if sk.outcome == Skirmish.Outcome.NONE:
			sk.end_round()
	if sk.outcome == Skirmish.Outcome.NONE:
		pol.play(sk)
	assert_eq(sk.outcome, c.outcome, "the same outcome")
	assert_eq(sk.round, c.round, "in the same round")
	var tail := sk.log.slice(mark)
	assert_eq(tail.size(), c.log.size(), "the same log from the copy's start")
	for i in range(mini(tail.size(), c.log.size())):
		if tail[i] != c.log[i]:
			assert_eq(tail[i], c.log[i], "the logs agree at line %d" % i)
			break
	for i in range(sk.mechs.size()):
		assert_eq(c.mechs[i].unit.hull, sk.mechs[i].unit.hull, "%s's hull" % sk.mechs[i].unit.display_name)
		assert_eq(c.mechs[i].heat, sk.mechs[i].heat, "%s's heat" % sk.mechs[i].unit.display_name)


## A fight saved mid-turn keeps its undo (the snapshots ride in the save, JSON's way) and the
## trail's bars, and a foe's stun resist and a machine's overheat culprit come back with it.
func test_a_saved_fight_keeps_its_undo_its_bars_and_the_numbers_of_2_november() -> void:
	var b := _battle(9)
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	var sk := b.attack(sq, [m])
	sk.keeps_undo = true
	sk.begin()
	sk.start_round()
	var foe: Foe = sk.field_foes()[0]
	var slot := Vector2i(foe.rank, foe.column)
	for f in sk.field_foes():
		f.resist = 2   # every foe, since the spend below may fell the first
		f.elite = true
	var ms: Skirmish.MechState = sk.mechs[0]
	ms.heat = ms.heat_max + 5
	ms.hot_entry = 1
	var opened := sk.log.size()
	var spent := false
	for i in range(ms.die.faces.size()):
		ms.face_index = i
		var f := ms.face()
		if f == null or f.kind == Face.Kind.BLANK or f.disabled:
			continue
		if f.is_attack():
			var reached: Array[Foe] = sk.targets_for(0)
			spent = not reached.is_empty() and sk.assign(0, reached[0])
		else:
			spent = sk.assign(0, null)
		if spent:
			break
	assert_true(spent, "a die spent")
	assert_true(sk.can_undo(), "and can be taken back")
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(b)))
	var back := SaveGame.from_dict(d)
	var sk2: Skirmish = back.current
	assert_eq(sk2.roll_marks, sk.roll_marks, "the bars came back")
	assert_eq(sk2.mechs[0].hot_entry, 1, "the overheat's culprit came back")
	assert_eq([sk2.field_foes()[0].resist, sk2.field_foes()[0].elite], [2, true], "a foe's stun resist and its elite flag came back")
	assert_true(sk2.can_undo(), "the undo came back")
	assert_true(sk2.undo(), "and takes the spend back")
	assert_eq([sk2.mechs[0].assigned, sk2.log.size()], [false, opened], "the die unspent, the trail as the round opened")
	assert_eq(sk2.foe_at(slot.x, slot.y).resist, 2, "the snapshot carries the stun resist too")
	assert_eq(sk2.mechs[0].hot_entry, 1, "and the culprit")
	assert_false(sk2.can_undo(), "nothing more")
