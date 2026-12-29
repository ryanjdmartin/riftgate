extends TestCase

## The battlefield's turn (bible section 4, the round row; section 5, the fights-by-ring row):
## packs walk round grounded machines, through each other and under flyers, and never stop on
## another unit's hex; a pusher strikes the gate from its apron,
## a hunter catches its prey inside its ring and that fight is forced, and a fight at a pack
## is that pack alone, joined by no other pack, with the machines whose range covers it (the
## long wall brief 3.4).


func _field(w: int = 7, h: int = 13) -> Battlefield:
	return Battlefield.new(BattleMap.flat(w, h))


func _o(col: int, row: int) -> Vector2i:
	return Hex.offset_to_axial(col, row)


func test_reachable_respects_movespeed_and_occupancy() -> void:
	var f := _field()
	var m := f.add_unit(Unit.mech(1, "A", _o(3, 6), 2))
	f.add_unit(Unit.mech(2, "B", _o(3, 5), 2))
	var r := f.reachable(m)
	for h in r.keys():
		assert_true(r[h] <= 2, "no hex beyond movespeed")
		assert_true(Hex.distance(m.pos, h) <= 2, "no hex farther than two steps")
	assert_false(r.has(_o(3, 5)), "occupied hex is not reachable")
	assert_false(r.has(m.pos), "own hex is not listed")
	assert_true(r.size() >= 17, "the two-step ring on open ground, the other machine's hex alone left out: it is passed, never stopped on")


func test_a_budget_is_the_move_left() -> void:
	var f := _field()
	var m := f.add_unit(Unit.mech(1, "A", _o(3, 8), 3))
	var whole := f.reachable(m)
	var part := f.reachable(m, 1)
	assert_true(part.size() < whole.size(), "less move, fewer hexes")
	for h in part.keys():
		assert_eq(Hex.distance(m.pos, h), 1, "a move of one is one step")
	var two: Array = [_o(3, 7), _o(3, 6)]
	assert_eq(f.route_cost(m, two), 2, "two steps on the whole move")
	assert_eq(f.route_cost(m, two, 1), -1, "not on one")
	assert_eq(f.route_to(m, _o(3, 6), 1).size(), 0, "no route there on one")


func test_a_pusher_walks_toward_the_gate_as_shown() -> void:
	var f := _field()
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 2), "marsh", 2))
	var before := Hex.distance(sq.pos, f.map.gate)
	var walks := f.plan_walks()
	var w: Battlefield.Walk = walks[1]
	assert_eq(w.path.size(), 2, "two steps a turn at move 2")
	f.enemy_turn()
	assert_eq(Hex.distance(sq.pos, f.map.gate), before - 2, "two hexes closer to the gate")
	assert_eq(sq.pos, w.end, "it stopped where the walk said")


## No body blocking (Ryan, 10 November): a machine in the way is passed, never stopped on.
func test_packs_walk_through_a_machine_and_never_stop_at_it() -> void:
	var f := _field()
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 2), "marsh", 2))
	var first: Vector2i = (f.plan_walks()[1] as Battlefield.Walk).path[0]
	var m := f.add_unit(Unit.mech(2, "A", first, 0))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_true(w.path.has(m.pos), "the walk passes through the machine's hex")
	assert_true(w.end != m.pos, "and never ends on it")
	assert_eq(w.path.size(), 2, "using its whole move")
	assert_true(Hex.distance(w.end, f.map.gate) < Hex.distance(sq.pos, f.map.gate), "still closing on the gate")
	assert_false(w.waits, "it is not held")


func test_a_wall_across_the_only_way_makes_a_pusher_wait() -> void:
	# A lane one hex wide with a machine in it is no wall since 10 November: the pack passes
	# through it. A wall of crags across the lane is: no way round, so the pack waits, and the
	# map says so; the rift clock is the price of a wall.
	var f := _lane()
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(1, 2), "marsh", 2))
	var m := f.add_unit(Unit.mech(2, "A", _o(1, 3), 0))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_false(w.waits, "a machine in the lane holds nothing")
	assert_true(w.path.has(m.pos) and w.end != m.pos, "the pack passes through it and ends past it")
	f.map.terrain[_o(1, 6)] = BattleMap.Terrain.MOUNTAIN
	w = f.plan_walks()[1]
	assert_true(w.waits, "a crag across the only way: it waits")
	assert_true(w.path.is_empty(), "and walks nowhere")
	f.enemy_turn()
	assert_eq(sq.pos, _o(1, 2), "it waited")
	assert_true(str(f.log).contains("waits"), "and the log says so")


func test_a_flyer_is_walked_under_but_never_stopped_on() -> void:
	var f := _field()
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 2), "marsh", 2))
	var plain: Battlefield.Walk = f.plan_walks()[1]
	var fly := Unit.mech(2, "Kite", plain.path[0], 0)
	fly.traits = ["flyer"]
	f.add_unit(fly)
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.path, plain.path, "the walk passes under the flyer")
	fly.pos = plain.path[1]
	w = f.plan_walks()[1]
	assert_true(w.end != fly.pos, "but never stops on its hex")


func test_a_pack_on_the_apron_strikes_the_gate() -> void:
	var f := _field()
	var gate_o := Hex.axial_to_offset(f.map.gate)
	var front := _o(gate_o.x, gate_o.y - BattleMap.GATE_ROWS)   # the open row above the gate
	var sq := f.add_unit(Unit.pack(1, "ghouls", front, "marsh", 2, 6))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_true(w.strikes, "the walk shows the strike")
	assert_true(w.path.is_empty(), "standing on the apron already, it walks nowhere")
	var hp := f.gate_hp
	f.enemy_turn()
	assert_eq(f.gate_hp, hp - 3 * Battlefield.STRIKE_PER_PIP, "a pack of no composition is rated three: its rating's strike, whatever its count")
	assert_eq(sq.pos, front, "it holds at the gate")


## A pusher's wall segment (Ryan, 23 November: "they're skipping sections they could hit this turn
## to go hit something two turns away. I think the randomization of their movement should be chosen
## from targets of equivalent closeness, not distance from center"): the stretch of wall it reaches
## soonest, read from its own walk as it is dealt. A pack one move from the wall draws only among
## the columns it strikes this turn; one far out draws across everything it reaches no later; a
## hunter draws none.
func test_a_pushers_segment_is_a_stretch_of_wall_it_reaches_soonest() -> void:
	var f := _field(20, 12)
	var row := f.apron_row()
	for n in range(12):
		var near := f.add_unit(Unit.pack(0, "near%d" % n, _o(4, row - 2), "marsh", 2))
		f.phase = n
		f.assign_goal(near)
		assert_true(absi(near.goal_col - 4) <= 1, "a pack a move from the wall takes the wall in front of it (%d)" % near.goal_col)
		var w: Battlefield.Walk = f.plan_walks()[near.id]
		assert_true(w.strikes, "and strikes it this turn, never a stretch a turn further")
		f.units.erase(near)
	f.phase = 0
	var far := f.add_unit(Unit.pack(0, "far", _o(10, 1), "marsh", 2))
	var cols := f.soonest_columns(far)
	assert_eq(cols.size(), 9, "eight rows out at move 2: four turns, and the nine columns its walk reaches in them")
	assert_eq(cols[0], 6, "four columns either side of its own")
	assert_eq(cols[cols.size() - 1], 14, "and no further")
	f.assign_goal(far)
	assert_true(cols.has(far.goal_col), "its segment is one of them")
	var turns := 0
	while not f.on_apron(far, far.pos) and turns < 20:
		f.enemy_turn()
		turns += 1
	assert_eq(turns, 4, "at the wall in the fewest turns, whichever it drew")
	assert_eq(Hex.axial_to_offset(far.pos).x, far.goal_col, "on its own segment")
	var hunter := f.add_unit(Unit.pack(0, "wolves", _o(15, 3), "marsh", 2))
	hunter.behaviour = "hunt"
	f.assign_goal(hunter)
	assert_eq(hunter.goal_col, -1, "a hunter draws no segment")


## The turns are the walk's own: water on the way to a stretch of wall puts it a turn further, and
## a wreck on an apron hex takes that hex out for the battle.
func test_the_soonest_stretch_reads_the_ground_and_the_wrecks() -> void:
	var f := _field(20, 12)
	var row := f.apron_row()
	var sq := f.add_unit(Unit.pack(0, "ghouls", _o(10, row - 2), "marsh", 2))
	assert_eq(f.soonest_columns(sq), [9, 10, 11] as Array[int], "two steps out: its own column and one either side")
	f.map.terrain[_o(9, row)] = BattleMap.Terrain.WATER
	assert_eq(f.soonest_columns(sq), [10, 11] as Array[int], "a segment is a land hex: the flooded one is out")
	f.map.terrain[_o(9, row)] = BattleMap.Terrain.PLAIN
	var wreck := Unit.mech(9, "Wreck", _o(11, row), 3)
	f.wrecks.append(wreck)
	assert_eq(f.soonest_columns(sq), [9, 10] as Array[int], "nor one a wreck lies on")
	f.wrecks.clear()
	for h in [_o(10, row - 1), _o(9, row - 1), _o(11, row - 1), _o(10, row), _o(11, row)]:
		f.map.terrain[h] = BattleMap.Terrain.WATER   # a wade between it and the wall: two of its move a hex
	var wet := f.soonest_columns(sq)
	assert_true(wet.size() > 0, "it still reaches the wall")
	var walked := Unit.pack(0, "probe", sq.pos, "marsh", 2)
	assert_true(f._turns_along(walked, [_o(10, row - 1), _o(10, row)]) == 2, "a wade a turn: two turns straight down through the water")


## Eight pushers one mouth sends take eight columns of the nine they all reach soonest: the
## crowding keeps two from one column while an emptier one is among them.
func test_eight_pushers_from_one_mouth_take_eight_columns() -> void:
	var f := _field(20, 12)
	var cols := {}
	for n in range(8):
		var p := f.add_unit(Unit.pack(0, "p%d" % n, _o(10, 1), "marsh", 2))
		f.assign_goal(p)
		assert_true(absi(p.goal_col - 10) <= 4, "pusher %d among the nine columns" % n)
		cols[p.goal_col] = true
	assert_eq(cols.size(), 8, "eight columns of the nine")


## Several packs one mouth sends at once each make for a band of the wall of their own (Ryan, 23
## November: "sending multiple packs out of the rift at once, each headed a different direction";
## the bands are the tide's: "the far edges are 1s with a sprinkling of 2s, then 2s in between, and
## 3s coming right down the center"). A pack dealt for a band takes a column of that band,
## whichever it is and wherever it stands; two dealt for one band stand apart in it; and a peak's
## packs from the rift are each drawn a different band, each the pack of its band's rating.
func test_packs_sent_together_each_make_for_a_band_of_their_own() -> void:
	var f := _field(20, 12)
	var bands := Battlefield.BAND_RATING.size()
	for band in range(bands):
		var sq := f.add_unit(Unit.pack(0, "band%d" % band, _o(10, 1), "marsh", 2))
		f.assign_goal(sq, band)
		assert_eq(f.band_of(sq.goal_col), band, "a pack dealt for band %d makes for a column of it (%d)" % [band, sq.goal_col])
		if band == 0 or band == bands - 1:
			assert_false(f.soonest_columns(sq).has(sq.goal_col), "an end's stretch is none of the wall it reaches soonest: the band is what it makes for")
		f.units.erase(sq)
	var first := f.add_unit(Unit.pack(0, "first", _o(10, 1), "marsh", 2))
	f.assign_goal(first, 0)
	var second := f.add_unit(Unit.pack(0, "second", _o(10, 1), "marsh", 2))
	f.assign_goal(second, 0)
	assert_eq([f.band_of(first.goal_col), f.band_of(second.goal_col)], [0, 0], "two dealt for one band both make for it")
	assert_true(absi(first.goal_col - second.goal_col) >= 2, "on stretches of their own, neither beside the other (%d, %d)" % [first.goal_col, second.goal_col])
	# A band it cannot reach leaves a pack the wall it reaches soonest.
	var h := _field(20, 12)
	for col in range(4):   # the first band's row before the wall, all water: no segment in it
		h.map.terrain[_o(col, h.apron_row())] = BattleMap.Terrain.WATER
	var turned := h.add_unit(Unit.pack(0, "turned", _o(10, 1), "marsh", 2))
	assert_true(h.band_columns(turned, 0).is_empty(), "a band whose wall is all water has no column to make for")
	h.assign_goal(turned, 0)
	assert_true(h.soonest_columns(turned).has(turned.goal_col), "so the pack dealt for it takes the wall it reaches soonest (%d)" % turned.goal_col)
	# The peak: as many packs as a mouth sends, the game's own count and a trial's, each to a band
	# of its own and each its band's pack (an end's is now and then a pack for two).
	var was := Battlefield.sends_trial
	for sends in [0, 3, bands]:
		Battlefield.sends_trial = sends
		var g := _field(20, 12)
		g.spawn_faction = "marsh"
		var two := Battlefield.composition([["revenant", 2]], "marsh", "patrol", "for_two")
		two["squad"] = 2
		g.graded = {1: [Battlefield.composition([["revenant", 1]], "marsh", "patrol", "for_one")], 2: [two], 3: [Battlefield.composition([["revenant", 4]], "marsh", "formation", "for_three")]}
		g.peak()
		var sent: Array = g.packs()
		assert_eq(sent.size(), Battlefield.SENDS_A_PEAK if sends == 0 else sends, "the rift sent its packs (the dial at %d)" % sends)
		var drawn := {}
		for sq: Unit in sent:
			var band := g.band_of(sq.goal_col)
			drawn[band] = true
			var want := int(Battlefield.BAND_RATING[band])
			assert_true(sq.squad == want or (want == 1 and sq.squad == 2), "%s, a pack for %d, makes for a band of its rating (band %d)" % [sq.composition, sq.squad, band])
		assert_eq(drawn.size(), sent.size(), "each to a band of its own")
	Battlefield.sends_trial = was


## Two flankers dealt side by side never share a segment while another is as near (Ryan, 9
## November: "avoiding crowding ... make sure packs don't get stuck on one another"), and both
## strike, each on its own stretch of the apron.
## One row, one land test, one distance, one sentinel (the battle screen audit's Structure 3): the
## wall's rows and the apron are the map's to count, land is one test of the terrain, a catch is one
## test of the distance from where a pack stands or would stand, and every hex that is none is the
## field's NO_HEX.
func test_the_map_counts_its_rows_once_and_a_catch_is_one_distance() -> void:
	var f := _field(9, 14)
	assert_eq(f.map.wall_row(), f.map.height - BattleMap.GATE_ROWS, "the first wall row from the height, once")
	assert_eq(f.map.apron_row(), f.map.wall_row() - 1, "the apron the row before it")
	assert_eq(f.apron_row(), f.map.apron_row(), "the field reads the map's")
	for t in [BattleMap.Terrain.PLAIN, BattleMap.Terrain.ROAD, BattleMap.Terrain.ROUGH, BattleMap.Terrain.RUINS]:
		assert_true(BattleMap.is_land_terrain(t), "land: %d" % t)
	assert_false(BattleMap.is_land_terrain(BattleMap.Terrain.WATER), "water is no land")
	assert_false(BattleMap.is_land_terrain(BattleMap.Terrain.MOUNTAIN), "nor a wall")
	var sq := f.add_unit(Unit.pack(1, "pack", _o(3, 3), "marsh", 3))
	var m := f.add_unit(Unit.mech(2, "A", _o(3, 5), 3))
	assert_eq(Battlefield.distance_from(sq, sq.pos, m), Battlefield.unit_distance(sq, m), "the distance from where it stands is the units' distance")
	assert_eq(Battlefield.distance_from(sq, _o(3, 4), m), 1, "and from a hex it would stand on")
	assert_true(Battlefield.catches_at(sq, _o(3, 4), m), "a catch at the engage range from there")
	assert_false(Battlefield.in_ring(sq, m), "none from where it stands, two away")
	assert_eq(Battle.NO_HEX, Battlefield.NO_HEX, "one sentinel")
	assert_eq(BattleMapView.NO_TARGET, Battlefield.NO_HEX, "the map view's too")


func test_flankers_dealt_together_take_their_own_segments_and_both_strike() -> void:
	var f := _field(20, 12)
	var a := f.add_unit(Unit.pack(0, "a", _o(2, 4), "marsh", 2))
	f.assign_goal(a)
	var b := f.add_unit(Unit.pack(0, "b", _o(2, 5), "marsh", 2))
	f.assign_goal(b)
	assert_true(absi(a.goal_col - b.goal_col) >= 2, "two segments apart, none beside the other (%d, %d)" % [a.goal_col, b.goal_col])
	assert_true(f.soonest_columns(a).has(a.goal_col), "the first on a stretch it reaches soonest")
	assert_true(f.soonest_columns(b).has(b.goal_col), "and the second")
	for i in range(6):
		f.enemy_turn()
	var walks := f.plan_walks()
	assert_true((walks[a.id] as Battlefield.Walk).strikes or f.on_apron(a, a.pos), "the first at the wall")
	assert_true((walks[b.id] as Battlefield.Walk).strikes or f.on_apron(b, b.pos), "and the second, neither stuck behind the other")
	assert_ne(a.pos, b.pos, "on hexes of their own")


## A pack's whole way (Ryan, 9 November: "Pushers should show their current complete path to their
## targeted wall segment when tapped. Similarly, hunters should show their current complete path to
## their target"): the walk carries its route to its goal, this turn's path its first stretch; a
## pusher's ends on the apron hex of its segment, a hunter's where its prey stands inside its ring;
## each later turn's stop is its move along the rest, a water hex costing two.
func test_a_walk_carries_its_whole_way_and_the_stops_of_the_turns_after() -> void:
	var f := _field(20, 12)
	var sq := f.add_unit(Unit.pack(0, "ghouls", _o(3, 1), "marsh", 2))
	sq.goal_col = 3
	var w: Battlefield.Walk = f.plan_walks()[sq.id]
	assert_true(w.route.size() > w.path.size(), "the way runs past this turn's walk")
	assert_eq(w.route.slice(0, w.path.size()), w.path, "this turn's walk is its first stretch")
	assert_eq(Hex.axial_to_offset(w.route[w.route.size() - 1]), Vector2i(sq.goal_col, f.apron_row()), "a pusher's ends at its segment's apron hex")
	var stops := f.turn_ends(sq, w)
	assert_eq(stops[stops.size() - 1], w.route.size() - 1, "the last turn's stop is the goal")
	for n in range(stops.size()):
		assert_eq(stops[n] + 1, w.path.size() + 2 * (n + 1) if n < stops.size() - 1 else w.route.size(), "a stop a turn, two hexes on at move 2")
	# Water on the way: each turn that wades walks less far.
	var dry := f.turn_ends(sq, w).size()
	for i in range(w.path.size(), w.route.size()):
		if Hex.axial_to_offset(w.route[i]).y < f.apron_row():
			f.map.terrain[w.route[i]] = BattleMap.Terrain.WATER
	assert_true(f.turn_ends(sq, w).size() > dry, "wading takes more turns to the wall")
	# A hunter's ends where its prey stands inside its ring.
	var g := _field(20, 12)
	var m := g.add_unit(Unit.mech(5, "Prey", _o(10, 9), 2))
	var hunter := _hunter(g, _o(10, 1), 2, "nearest")
	var hw: Battlefield.Walk = g.plan_walks()[hunter.id]
	assert_eq(hw.prey, m.id, "it comes for the machine")
	assert_true(g.catches_at(hunter, hw.route[hw.route.size() - 1], m), "its way ends with its prey inside its ring")
	assert_false(g.catches_at(hunter, hw.end, m), "which this turn's walk does not reach")


## A segment whose apron hex is water or a wall resolves to the nearest land apron hex, a tie
## toward the gate's column.
func test_a_segment_on_water_or_a_wall_resolves_to_the_nearest_land_apron_hex() -> void:
	var f := _field(20, 12)
	var row := f.apron_row()
	f.map.terrain[_o(4, row)] = BattleMap.Terrain.WATER
	var wet := f.add_unit(Unit.pack(0, "wet", _o(4, 3), "marsh", 2))
	wet.goal_col = 4
	f.map.terrain[_o(15, row)] = BattleMap.Terrain.MOUNTAIN
	var walled := f.add_unit(Unit.pack(0, "walled", _o(15, 3), "marsh", 2))
	walled.goal_col = 15
	for i in range(8):
		f.enemy_turn()
	assert_eq(Hex.axial_to_offset(wet.pos), Vector2i(5, row), "water at its column: the next land apron hex toward the gate's column")
	assert_eq(Hex.axial_to_offset(walled.pos), Vector2i(14, row), "a wall at its column: likewise")


## A pusher turns to a stretch of wall it can strike this turn (Ryan, 2 December: "re-route to the
## one closest to its original target, re-evaluating at the start of each foe phase"; 4 December, of
## a pack "standing in front of a line of mechs ... going the long way round right now, when there's
## a different wall it could reach this turn"): its own stretch far off, machines on the row before
## the wall in front of it, it strikes this turn from the free hex of that row inside its walk that
## lies nearest its own column, and keeps its segment. With every such hex taken it makes for its
## own stretch as before.
func test_a_pusher_turns_to_a_stretch_it_can_strike_this_turn() -> void:
	var f := _field(20, 12)
	var row := f.apron_row()
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(4, row - 1), "marsh", 2))
	sq.goal_col = 15
	var id := 10
	for col in [3, 4]:
		f.add_unit(Unit.mech(id, "M%d" % col, _o(col, row), 0))
		id += 1
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_true(w.strikes, "it strikes this turn")
	assert_eq(Hex.axial_to_offset(w.end), Vector2i(5, row), "from the free hex inside its walk nearest its own column, of the two either side of the machines")
	assert_eq(w.route.size(), w.path.size(), "its whole way is this turn's walk")
	assert_eq(sq.goal_col, 15, "its segment stays its own")
	f.enemy_turn()
	assert_eq(sq.pos, w.end, "the walk shown is the walk played")
	assert_true(f.gate_hp < f.gate_hp_max, "and it struck")
	# Every hex of that row inside its walk taken: its own stretch, the long way, as before.
	var g := _field(20, 12)
	var far := g.add_unit(Unit.pack(1, "ghouls", _o(4, row - 1), "marsh", 2))
	far.goal_col = 15
	for col in range(0, 8):
		g.add_unit(Unit.mech(id, "M%d" % col, _o(col, row), 0))
		id += 1
	var fw: Battlefield.Walk = g.plan_walks()[1]
	assert_false(fw.strikes, "nothing of the wall inside its walk: no strike this turn")
	assert_eq(Hex.axial_to_offset(fw.route[fw.route.size() - 1]), Vector2i(15, row), "its way ends at its own stretch")


## A pack's strike at the wall follows its threat rating (Ryan, 10 November: "otherwise a single
## giant dude that composes a threat 3 on his own could be ignored. It also makes elites make more
## sense too"): a pip's worth a pip, whatever its head count, so the pips say how hard it hits.
## A pack a fight has worn strikes by the share still standing, the heads it holds over the heads
## it took the field with, one at least; grown past that count it strikes for its rating and no
## more. A boss unit's commanders count among its heads.
func test_a_packs_strike_follows_its_threat_rating_and_wears_with_its_heads() -> void:
	var f := _field()
	var pip := Battlefield.STRIKE_PER_PIP
	for rating in [1, 2, 3, 4]:
		for count in [1, 3, 8]:
			var sq := Unit.pack(0, "pack", _o(1, 1), "marsh", 2, count)
			sq.squad = rating
			f.add_unit(sq)
			assert_eq(sq.full_strength, count, "fielded, it remembers its heads")
			assert_eq(Battlefield.strike_of(sq), rating * pip, "rated %d with %d heads: its rating's strike" % [rating, count])
			f.units.erase(sq)
	# A lone giant rated three and eight goblins rated three hit the wall alike.
	var giant := Unit.pack(0, "a giant", _o(1, 1), "marsh", 2, 1)
	var horde := Unit.pack(0, "a horde", _o(2, 1), "marsh", 2, 8)
	f.add_unit(giant)
	f.add_unit(horde)
	assert_eq(Battlefield.strike_of(giant), Battlefield.strike_of(horde), "the rating, not the count")
	# Worn by a fight it won, it strikes by the share still standing.
	horde.strength = 2
	assert_eq(Battlefield.strike_of(horde), (3 * pip * 2) / 8, "two of eight standing: a quarter of its strike")
	horde.strength = 1
	assert_eq(Battlefield.strike_of(horde), (3 * pip) / 8, "one of eight: an eighth")
	var swarm := Unit.pack(0, "a swarm", _o(3, 1), "marsh", 2, 18)
	swarm.squad = 1
	f.add_unit(swarm)
	swarm.strength = 1
	assert_eq(Battlefield.strike_of(swarm), 1, "never less than one")
	horde.strength = 11
	assert_eq(Battlefield.strike_of(horde), 3 * pip, "grown past the heads it was fielded with: its rating and no more")
	# By its members too: a composition's pack is rated by its size, and worn by its survivors.
	var patrol := Battlefield.pack_of({"id": "trio", "size": "patrol", "members": [["revenant", 3]]}, "marsh")
	var elite := Battlefield.pack_of({"id": "lord", "size": "elite", "members": [["revenant", 1]]}, "marsh")
	f.add_unit(patrol)
	f.add_unit(elite)
	assert_eq([Battlefield.strike_of(patrol), Battlefield.strike_of(elite)], [pip, 4 * pip], "a patrol one pip, a lone elite four")
	patrol.set_members([["revenant", 1]])
	assert_eq(Battlefield.strike_of(patrol), pip / 3, "the patrol worn to one of three")
	# A boss unit: its commanders are heads, so a boss alone is whole.
	var boss := Unit.boss(0, "the boss", _o(4, 1), "marsh", 2)
	boss.squad = 4
	boss.strength = 6
	f.add_unit(boss)
	assert_eq([Battlefield.heads(boss), boss.full_strength], [7, 7], "the boss and its six")
	assert_eq(Battlefield.strike_of(boss), 4 * pip, "whole: four pips")
	boss.strength = 0
	assert_eq(Battlefield.strike_of(boss), (4 * pip) / 7, "its escort gone, the one head of seven")
	# A pack never fielded (a test's, a save from before) is whole.
	var loose := Unit.pack(0, "loose", _o(5, 1), "marsh", 2, 4)
	assert_eq(Battlefield.strike_of(loose), 3 * pip, "no count to wear against: its rating")
	# And the enemy's turn strikes for it.
	var g := _field()
	var gate_o := Hex.axial_to_offset(g.map.gate)
	var at_wall := Unit.pack(1, "worn", _o(gate_o.x, gate_o.y - BattleMap.GATE_ROWS), "marsh", 2, 8)
	g.add_unit(at_wall)
	at_wall.strength = 4
	var hp := g.gate_hp
	g.enemy_turn()
	assert_eq(g.gate_hp, hp - (3 * pip * 4) / 8, "half the pack, half the strike")


## The whole wall is a target (Ryan, 30 October): a pack beside any hex of the bottom rows
## strikes the gate's bar, so the apron cannot be plugged. What it strikes for is its threat
## rating's worth (10 November), so a patrol rated one chips a third of what a formation does.
func test_the_wall_is_struck_anywhere_along_it_and_a_patrol_chips_less() -> void:
	var f := _field()
	var corner := _o(0, f.map.height - BattleMap.GATE_ROWS - 1)   # the apron row's west end, beside the wall and far from the gate
	assert_true(f.map.wall_hexes.size() > 0, "the wall stands across the rest of the bottom rows")
	var far := true
	for g in f.map.gate_hexes:
		if Hex.distance(corner, g) <= 1:
			far = false
	assert_true(far, "the corner is beside no gate hex")
	var stray := Unit.pack(1, "a stray pair", corner, "marsh", 2, 2)
	stray.squad = 1
	var pair := f.add_unit(stray)
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_true(w.strikes, "beside the wall it strikes")
	assert_true(w.path.is_empty(), "and walks nowhere")
	var hp := f.gate_hp
	f.enemy_turn()
	assert_eq(f.gate_hp, hp - Battlefield.STRIKE_PER_PIP, "rated one: one pip's strike")
	assert_eq(pair.pos, corner, "it holds at the wall")
	assert_eq(f.apron_row(), f.map.height - BattleMap.GATE_ROWS - 1, "the apron is the row before the wall")
	for col in range(f.map.width):
		assert_true(f.apron_hexes().has(_o(col, f.apron_row())), "column %d of the apron row strikes" % col)


## A peak (the pacing session, 30 October): the rift sends its packs, each to a band of the wall
## drawn for it and each its band's rating's next; a tear opens on the tears' row and sends as
## many from the next peak on, each to its own band or one beside it; a hunting pack comes out of
## the rift every other peak from the second; the row steps toward the wall after each peak's
## tears have opened on it; and a spawn never lands beside a machine.
func test_a_peak_sends_from_the_rift_and_a_tear_sends_from_the_peak_after_it_opens() -> void:
	var f := _field(9, 20)
	f.spawn_faction = "marsh"
	var pair := Battlefield.composition([["revenant", 3]], "marsh", "patrol", "pair")
	pair["squad"] = 2
	var wolves := Battlefield.composition([["ghost", 3]], "marsh", "patrol", "wolves")
	wolves["hunts"] = "nearest"
	f.graded = {
		1: [Battlefield.composition([["revenant", 2]], "marsh", "patrol", "shamblers")],
		2: [pair],
		3: [Battlefield.composition([["revenant", 4], ["ghost", 2]], "marsh", "formation", "host")],
	}
	f.hunters = [wolves]
	var members := {"shamblers": [["revenant", 2]], "pair": [["revenant", 3]], "host": [["revenant", 4], ["ghost", 2]], "wolves": [["ghost", 3]]}
	var rated := {1: "shamblers", 2: "pair", 3: "host"}
	f.ramp = 0
	var sends := Battlefield.sends_a_peak()
	assert_eq(sends, Battlefield.SENDS_A_PEAK, "the game's own count of packs a mouth sends")
	var m := f.add_unit(Unit.mech(9, "A", _o(4, 2), 3))   # a machine right under the rift
	assert_eq(f.tear_row, f.tear_row_start(), "the tears' row at its start")
	f.peak()
	assert_eq(f.peaks, 1, "one peak")
	assert_eq(f.packs().size(), sends, "the rift sent its packs and the new tear sent nothing yet")
	var ids := func(list: Array) -> Array: return list.map(func(u: Unit) -> int: return u.id)
	assert_eq(f.last_sends.map(func(s: Dictionary) -> Vector2i: return s["mouth"]), [f.map.rift], "what it sent, mouth by mouth: the rift alone")
	assert_eq(ids.call(f.last_sends[0]["packs"]), ids.call(f.packs()), "every pack, in the order it came out")
	assert_eq([f.rift_spawns, f.tear_spawns], [sends, 0], "all of them the rift's")
	var drawn := {}
	for sent in f.packs():
		var band := f.band_of(sent.goal_col)
		drawn[band] = true
		var want := int(Battlefield.BAND_RATING[band])
		assert_true(sent.composition == str(rated[want]) or (want == 1 and sent.composition == "pair"), "%s makes for a band of its rating (band %d, for %d)" % [sent.composition, band, want])
		assert_eq(sent.members, members[sent.composition], "%s: the composition's members" % sent.composition)
		assert_eq(sent.composition_size, "formation" if sent.composition == "host" else "patrol", "and its size")
		assert_eq(sent.behaviour, "push", "the rift's packs at the first peak push")
		assert_false(f.machine_adjacent(sent.pos), "it landed beside no machine")
		assert_true(Hex.distance(sent.pos, f.map.rift) <= 3, "near the rift")
	assert_eq(drawn.size(), sends, "each to a band of its own")
	assert_eq(f.tears.size(), Ramp.tears_at(0), "the ramp's count of tears opened")
	var first: Vector2i = f.tears[0]["pos"]
	assert_eq(Hex.axial_to_offset(first).y, f.tear_row_start(), "the first tear opened on the start row (Ryan, 2 December: the crawl stays, the start row opens the first)")
	assert_eq(f.tear_row, f.tear_row_start() + Ramp.tear_creep_at(0), "and the row stepped toward the wall for the next peak's")
	var before := f.packs().size()
	f.peak()
	var second_wave: Array = f.packs().slice(before)
	assert_eq(f.rift_spawns, 2 * sends + 1, "the rift sent again, and a hunting pack with it at the second peak")
	assert_eq(f.tear_spawns, sends * Ramp.tears_at(0), "and the tear sent its first packs, as many as the rift's")
	assert_eq(second_wave.size(), sends + 1 + sends * Ramp.tears_at(0), "all of them on the field")
	var hunt: Unit = second_wave[second_wave.size() - 1]   # after the rift's own and the tears'
	assert_eq([hunt.composition, hunt.behaviour, hunt.hunts], ["wolves", "hunt", "nearest"], "the hunting pack, dressed to hunt by its composition's caveat")
	assert_eq(hunt.goal_col, -1, "it draws no stretch of wall")
	assert_eq(f.last_sends.map(func(s: Dictionary) -> Vector2i: return s["mouth"]), [f.map.rift, f.tears[0]["pos"]], "the rift's sends first, then the tear's")
	assert_eq(ids.call(f.last_sends[0]["packs"]), ids.call(second_wave.slice(0, sends) + [hunt]), "the rift's own with its hunting pack, though the tear's came out between")
	assert_eq(ids.call(f.last_sends[1]["packs"]), ids.call(second_wave.slice(sends, second_wave.size() - 1)), "and the tear's")
	f.rift_pressure_max = 5
	f.rift_pressure = 0
	assert_false(f.tick_pressure(1), "a tick short of the peak")
	assert_true(f.last_sends.is_empty(), "sends nothing")
	assert_true(Hex.distance(hunt.pos, f.map.rift) <= 3 and not f.machine_adjacent(hunt.pos), "out of the rift, beside no machine")
	var tear_band := f.band_of(Hex.axial_to_offset(first).x)
	var tear_bands := {}
	for sq: Unit in second_wave.slice(sends, second_wave.size() - 1):
		var band := f.band_of(sq.goal_col)
		tear_bands[band] = true
		assert_true(absi(band - tear_band) <= 1, "a tear's pack makes for the tear's own band or one beside it (band %d from a tear before band %d)" % [band, tear_band])
		var want := int(Battlefield.BAND_RATING[band])
		assert_true(sq.composition == str(rated[want]) or (want == 1 and sq.composition == "pair"), "%s from the tear is its band's pack (band %d)" % [sq.composition, band])
		assert_true(Hex.distance(sq.pos, first) <= 2, "landed by its tear")
		assert_false(f.machine_adjacent(sq.pos), "beside no machine")
	assert_eq(tear_bands.size(), sends * Ramp.tears_at(0), "each of the tear's to a band of its own")
	assert_eq(f.tears.size(), 2 * Ramp.tears_at(0), "another tear opened")
	var second: Vector2i = f.tears[1]["pos"]
	assert_true(Hex.distance(first, second) >= 3, "spread away from the first")
	var hunting := func() -> int: return f.packs().filter(func(sq: Unit) -> bool: return sq.behaviour == "hunt").size()
	f.peak()
	assert_eq(hunting.call(), 1, "no hunting pack at the third peak")
	f.peak()
	assert_eq(hunting.call(), 2, "and the next at the fourth: every other peak from the second")
	for i in range(10):
		for sq in f.packs():
			f.units.erase(sq)   # the read from here is the tears' row: the field is cleared so the packs of so many mouths never fill it
		f.peak()
	assert_eq(f.tear_row, f.tear_row_stop(), "the tears' row steps as far as its stop and no further")
	assert_eq(f.tear_row_stop(), f.apron_row() - Battlefield.TEAR_STOP_ROWS, "four rows short of the row before the wall")
	assert_eq(Ramp.tear_creep_at(0), 1, "a row a peak")
	for t in f.tears:
		assert_true(Hex.axial_to_offset(t["pos"]).y <= f.tear_row_stop() + 1, "no tear opens beside the wall")
	var shallow := _field(9, 8)
	assert_eq(shallow.tear_row_stop(), shallow.tear_row_start(), "on a field too shallow for the stop, the row never leaves its start")
	assert_true(f.units.has(m), "the machine still stands")


## The tide's lists (Battlefield.graded, a rating to its packs): each list is taken in turn and
## round again; a rating with no pack is dealt the nearest that has any, one lighter before one
## heavier; with no pack at all nothing is dealt. What a pack is worth on the Rupture meter
## before it is drawn is read off the same lists: a rating at the mean of the list it is taken
## from, a mouth's send at the mean of the bands it draws from, an end's with its one in
## END_TWO_IN for two.
func test_the_tides_lists_are_taken_in_turn_and_a_missing_rating_takes_the_nearest() -> void:
	var f := _field(20, 12)
	var pip := ContentDB.MENACE_PER_PIP
	var pack := func(id: String, rating: int) -> Dictionary:
		var c := Battlefield.composition([["revenant", rating]], "marsh", "patrol", id)
		c["squad"] = rating
		return c
	var deal := func(rating: int) -> String: return str(f.next_graded(rating).get("id", ""))
	assert_eq([f.rating_dealt(2), deal.call(2)], [-1, ""], "no pack at all: nothing to deal")
	assert_eq([f.rating_worth(1), f.send_worth(true), f.send_worth(false)], [0, 0, 0], "and nothing to count")
	f.graded = {1: [pack.call("a", 1), pack.call("b", 1), pack.call("c", 1)], 3: [pack.call("x", 3), pack.call("y", 3)]}
	assert_eq([deal.call(1), deal.call(1), deal.call(1), deal.call(1)], ["a", "b", "c", "a"], "a list is taken in turn and round again")
	assert_eq([f.rating_dealt(2), deal.call(2)], [1, "b"], "a rating with no pack takes the next of the one lighter, before the one heavier")
	assert_eq([deal.call(3), deal.call(1), deal.call(3), deal.call(3)], ["x", "c", "y", "x"], "each list stands where its own draws left it")
	f.graded = {2: [pack.call("p", 2)], 3: [pack.call("x", 3)]}
	assert_eq([f.rating_dealt(1), deal.call(1)], [2, "p"], "with nothing lighter, the one heavier")
	f.graded = {3: [pack.call("x", 3)]}
	assert_eq([f.rating_dealt(1), deal.call(1), f.rating_dealt(2), deal.call(2)], [3, "x", 3, "x"], "and the next heavier past it")
	f.graded = {1: [pack.call("a", 1)]}
	assert_eq([f.rating_dealt(3), deal.call(3), f.rating_dealt(2), deal.call(2)], [1, "a", 1, "a"], "or the lighter, however far")
	# The worth: every rating with its own packs, then a domain with no pack for two.
	f.graded = {1: [pack.call("a", 1)], 2: [pack.call("p", 2)], 3: [pack.call("x", 3)]}
	assert_eq([f.rating_worth(1), f.rating_worth(2), f.rating_worth(3)], [pip, 2 * pip, 3 * pip], "a rating is worth its pips")
	var end := pip + pip / Battlefield.END_TWO_IN   # an end's pack: for one, and one time in so many for two
	var bands := Battlefield.BAND_RATING.size()
	assert_eq(f.send_worth(true), (2 * end + 2 * 2 * pip + 3 * pip) / bands, "the rift's send: the mean of the wall's bands, two ends, two between and the middle")
	assert_eq(f.send_worth(false), (end + 2 * pip) / 2, "a tear's: the mean of an end's band and the one beside it")
	f.graded = {1: [pack.call("a", 1)], 3: [pack.call("x", 3)]}
	assert_eq(f.rating_worth(2), pip, "a rating with no pack is worth what it is dealt: the lighter one's")
	assert_eq([f.send_worth(true), f.send_worth(false)], [(2 * pip + 2 * pip + 3 * pip) / bands, pip], "and the sends are counted so, an end's odd pack for two no heavier than its own")
	f.graded = {3: [pack.call("x", 3), pack.call("z", 4)]}
	assert_eq(f.rating_worth(3), (3 * pip + 4 * pip) / 2, "a list is worth the mean of its packs, each at its own rating")


func test_gate_is_wider_than_one_hex() -> void:
	var f := _field()
	assert_eq(f.map.gate_hexes.size(), 7, "four gate hexes on the apron row, three below")
	assert_eq(f.map.rift_hexes.size(), 5, "five rift hexes: its row's three and the two in front of its middle")
	var side: Vector2i = f.map.gate_hexes[0]
	var side_o := Hex.axial_to_offset(side)
	f.add_unit(Unit.pack(1, "ghouls", _o(side_o.x, side_o.y - 1), "marsh", 2))
	assert_true((f.plan_walks()[1] as Battlefield.Walk).strikes, "beside a side gate hex is the apron too")
	var hp := f.gate_hp
	f.enemy_turn()
	assert_true(f.gate_hp < hp, "the gate takes the strike")


func test_a_walk_turns_the_pack_to_its_last_step() -> void:
	var f := _field()
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 2), "marsh", 2))
	var w: Battlefield.Walk = f.plan_walks()[1]
	f.enemy_turn()
	assert_eq(Hex.DIRECTIONS[sq.facing], w.path[1] - w.path[0], "facing matches the final step")


func test_the_walks_shown_are_the_walks_played() -> void:
	# The preview is exact (bible section 4): nothing reacts to the plan, so where the map
	# says a pack ends is where it ends, on real maps with the team and the boss.
	for s in range(1, 12):
		var b := Battle.new(s)
		b.setup([Unit.mech(1, "A", Vector2i.ZERO, 3), Unit.mech(2, "B", Vector2i.ZERO, 3)], "marsh")
		var f := b.field
		var walks := f.plan_walks()
		f.enemy_turn()
		for sq in f.packs():
			assert_eq(sq.pos, (walks[sq.id] as Battlefield.Walk).end, "%s ends where shown (seed %d)" % [sq.display_name, s])


## The pack search was made cheap on 4 December (a hex's step read once, into a table the packs of
## one way of moving and one footprint share as the walks are planned, and a queue a cost) and
## keeps what a plain scan of every hex waiting for the least gave: the same costs and the same
## way back, its keys in the same order, since a walk takes the first of equals (Battlefield._walk).
## On every shape of map, over the enemy's turns, unbounded and inside the pack's move, each pack
## winged as well (water and crags crossed), with a table of its own and with one shared.
func test_the_pack_search_keeps_what_a_plain_scan_gave() -> void:
	for s in [1, 2]:
		for kind in BattleMap.KINDS.keys():
			var b := Battle.new(s)
			b.map_kind = kind
			b.setup([Unit.mech(1, "A", Vector2i.ZERO, 3), Unit.mech(2, "B", Vector2i.ZERO, 3)], "marsh")
			var f := b.field
			var differ: Array = []
			var compared := 0
			for turn in range(2):
				var shared := {}   # a way of moving and a footprint -> its packs' table, as plan_walks keeps them
				for sq in f.packs():
					var traits := sq.traits.duplicate()
					for winged in [false, true]:
						if winged and not sq.traits.has("winged"):
							sq.traits.append("winged")
						var key := "%s %s" % [BattleMap.way_of(sq.traits), sq.footprint]
						if not shared.has(key):
							shared[key] = {}
						for budget in [-1, sq.movespeed]:
							var want := _plain_scan(f, sq, budget)
							for table in [null, shared[key]]:
								var got: Array = f._walk_search(sq, {}, budget, table)
								compared += 1
								for k in 2:
									var w: Dictionary = want[k]
									var g: Dictionary = got[k]
									if g.keys() != w.keys() or g.values() != w.values():
										differ.append("%s at %s, turn %d, budget %d%s%s" % [sq.display_name, sq.pos, turn, budget, ", winged" if winged else "", ", shared" if table != null else ""])
										break
					sq.traits = traits
				f.enemy_turn()
			assert_true(compared > 0 and differ.is_empty(), "the search as the scan, %s seed %d (%d searches): %s" % [kind, s, compared, ", ".join(differ.slice(0, 3))])


## The pack search as it was first written: every hex reached waits in one list, scanned whole
## for the least cost each step (the first of equals), each step's ground read from the traits.
func _plain_scan(f: Battlefield, sq: Unit, budget: int) -> Array:
	var dist := {sq.pos: 0}
	var prev := {}
	var frontier: Array = [[0, sq.pos]]
	while not frontier.is_empty():
		var best := 0
		for i in range(1, frontier.size()):
			if frontier[i][0] < frontier[best][0]:
				best = i
		var cur: Array = frontier.pop_at(best)
		var d: int = cur[0]
		var h: Vector2i = cur[1]
		if d > dist[h]:
			continue
		for n in Hex.neighbors(h):
			if not f._walkable(sq, n):
				continue
			var c := BattleMap.spend(f.map.terrain[n], sq.traits, (1 << 20) if budget < 0 else budget - d)
			if c < 0:
				continue
			var nd := d + c
			if not dist.has(n) or nd < dist[n]:
				dist[n] = nd
				prev[n] = h
				frontier.append([nd, n])
	return [dist, prev]


func test_packs_pass_through_each_other_but_never_stop_on_one() -> void:
	# Ryan, 29 October: "Enemies can pass through other enemies ... enemy units are flat sprites
	# so it's not like they take up space". Packs plan in order, each walking through the others
	# and never stopping where one will end: a pack standing in a lane one hex wide holds it for
	# nobody.
	var f := _lane()
	var still := f.add_unit(Unit.pack(1, "still", _o(1, 6), "marsh", 0))
	var on := f.add_unit(Unit.pack(2, "on", _o(1, 2), "marsh", 5))
	var w: Battlefield.Walk = f.plan_walks()[on.id]
	assert_true(w.path.has(still.pos), "it walks through the pack in the lane")
	assert_eq(w.end, _o(1, 7), "on its whole move, out the other side")
	assert_false(w.waits, "it is not held")
	on.movespeed = 4
	w = f.plan_walks()[on.id]
	assert_eq(w.end, _o(1, 5), "a move that would end on the pack stops short of it")
	f.enemy_turn()
	assert_eq(on.pos, w.end, "and lands where shown")
	assert_eq(still.pos, _o(1, 6), "the pack it passed is where it was")


## The boss holds its hex and never walks (Ryan, 10 November: "I feel like the boss no longer
## should patrol"): its walk goes nowhere, turn after turn.
func test_the_boss_never_walks() -> void:
	var f := _field(7, 14)
	var home := Battle.boss_home(f.map)
	var boss := f.add_unit(Unit.boss(1, "colossus", home, "marsh"))
	for i in range(6):
		var w: Battlefield.Walk = f.plan_walks()[boss.id]
		assert_true(w.path.is_empty(), "no walk (turn %d)" % i)
		f.enemy_turn()
		f.phase += 1
		assert_eq(boss.pos, home, "it holds its hex (turn %d)" % i)


func test_pressure_spawns_pack_at_rift() -> void:
	var f := _field()
	f.spawn_faction = "marsh"
	f.graded = {1: [Battlefield.composition([["revenant", 6]], "marsh")]}
	f.rift_pressure_max = 2
	assert_false(f.tick_pressure(1), "one tick, no spawn")
	assert_true(f.packs().is_empty(), "nothing on the field yet")
	assert_true(f.tick_pressure(1), "the second spawns")
	assert_eq(f.packs().size(), Battlefield.sends_a_peak(), "the rift's packs now, as many as a mouth sends")
	assert_eq(f.rift_pressure, 0, "clock reset")
	var held := {}
	for sq in f.packs():
		assert_eq(sq.foe_id, "revenant", "spawned from the tide's list, the only one standing in for every rating")
		assert_eq(sq.members, [["revenant", 6]], "its members as its composition writes them")
		# Outside the shell (Ryan, 24 November: "spawns from the rift should probably spawn outside of
		# the shell"): on the ring round the seven, a hex past the rift's five.
		var at: Vector2i = sq.pos
		held[at] = true
		assert_true(f.rift_ring().has(at), "spawned on the ring outside the rift's shell")
		assert_false(f.map.shell_hexes().has(at), "never on one of the seven")
		var nearest := 1 << 20
		for r in f.map.rift_hexes:
			nearest = mini(nearest, Hex.distance(at, r))
		assert_eq(nearest, 2, "a hex past the rift's own")
	assert_eq(held.size(), f.packs().size(), "each on a hex of its own")


func test_a_hunter_picks_its_prey_by_its_caveat_and_keeps_it() -> void:
	var f := _field(7, 14)
	var sq := f.add_unit(Unit.pack(1, "brutes", _o(3, 2), "peak", 3))
	sq.behaviour = "hunt"
	var slow := f.add_unit(Unit.mech(2, "Polar Bear", _o(1, 9), 1))
	slow.hull = 90
	slow.shield_max = 30
	var weak := f.add_unit(Unit.mech(3, "Kite", _o(3, 9), 5))
	weak.hull = 20
	weak.shield_max = 10
	var mid := f.add_unit(Unit.mech(4, "Badger", _o(5, 9), 3))
	mid.hull = 60
	mid.shield_max = 20
	sq.hunts = "slowest"
	assert_eq(f.pick_prey(sq), slow, "the slowest")
	sq.prey = 0
	sq.hunts = "weakest"
	assert_eq(f.pick_prey(sq), weak, "the weakest, by hull and shield")
	# A shield the last fight broke is whole as the next one opens, so it makes nobody weaker.
	mid.hull = 15
	mid.shield = 0
	sq.prey = 0
	assert_eq(f.pick_prey(sq), weak, "by the shield it fights with, 35 to the Kite's 30")
	mid.hull = 60
	sq.prey = 0
	sq.hunts = "strongest"
	assert_eq(f.pick_prey(sq), slow, "the strongest")
	sq.prey = 0
	sq.hunts = "nearest"
	weak.pos = _o(3, 7)   # a step nearer than the other two
	assert_eq(f.pick_prey(sq), weak, "the nearest")
	weak.pos = _o(3, 9)
	# Single-minded: the lock holds while the prey lives, however the field changes.
	sq.hunts = "weakest"
	sq.prey = 0
	f.pick_prey(sq)
	weak.hull = 200
	assert_eq(f.pick_prey(sq), weak, "still the Kite, now the strongest")
	f.units.erase(weak)
	assert_eq(f.pick_prey(sq), null, "the prey gone, it picks nothing this round (Ryan, 2 December: wrecked and advanced on in one round is a double punishment)")
	assert_eq(sq.prey, Unit.PREY_FELL, "and holds its ground until the enemy turn has played")
	var held := sq.pos
	f.enemy_turn()
	assert_eq(sq.pos, held, "it did not move that enemy turn")
	assert_eq(sq.prey, 0, "the round played, it is free to pick")
	assert_eq(f.pick_prey(sq), mid, "and picks again as the next turn opens: the weakest left")
	# A machine whose passive says never_hunted (the Prairie Dog's) is never picked.
	var f2 := _field(7, 14)
	var sq2 := f2.add_unit(Unit.pack(1, "brutes", _o(3, 2), "peak", 3))
	sq2.behaviour = "hunt"
	var st := f2.add_unit(Unit.mech(2, "Prairie Dog", _o(3, 4), 3))
	st.grant_passive({"id": "scrub", "name": "Scrub", "description": "", "effects": [{"trigger": "static", "effect": "never_hunted", "value": 1}]}, "scrub")
	var open := f2.add_unit(Unit.mech(3, "Badger", _o(3, 10), 3))
	assert_eq(f2.pick_prey(sq2), open, "the nearest machine that can be seen")


func test_a_hunter_walks_until_its_prey_is_in_its_ring_and_catches_it() -> void:
	var f := _field(7, 14)
	var sq := f.add_unit(Unit.pack(1, "brutes", _o(3, 3), "peak", 2))
	sq.behaviour = "hunt"
	var prey := f.add_unit(Unit.mech(2, "A", _o(3, 8), 0))
	f.add_unit(Unit.mech(3, "B", _o(3, 11), 0))
	assert_eq(Battlefield.unit_distance(sq, prey), 5, "five away")
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.prey, prey.id, "locked on the nearer machine")
	assert_eq(w.catches, 0, "five away at move two and a catch beside it: not this turn")
	assert_true(f.forced_fights().is_empty(), "nothing forced yet")
	f.enemy_turn()
	w = f.plan_walks()[1]
	assert_eq(w.catches, prey.id, "next turn it ends beside its prey")
	f.enemy_turn()
	assert_true(Battlefield.in_ring(sq, prey), "and does")
	var forced := f.forced_fights()
	assert_eq(forced.size(), 1, "the fight is forced")
	assert_eq(forced[0]["prey"], prey, "on its prey")
	assert_eq(forced[0]["hunters"], [sq], "by the hunter")
	var stay: Battlefield.Walk = f.plan_walks()[1]
	assert_true(stay.path.is_empty(), "a hunter beside its prey stays on it")
	assert_eq(stay.catches, prey.id, "and catches it again")


## One pack is one fight, a catch included (Ryan, 7 November, of two hunters on one machine:
## "Wouldn't it be two fights, since we're no longer merging fights?"): a fight per hunter, the
## prey in each.
func test_one_hunter_a_machine_and_the_rest_push() -> void:
	# One hunter a machine (Ryan, 8 November): a second hunter on the field takes another machine,
	# and with none free it pushes for the wall until one is, turning on it then, which the log says.
	var f := _field(7, 14)
	var m := f.add_unit(Unit.mech(1, "A", _o(3, 7), 0))
	var ring := Hex.neighbors(m.pos)
	var a := f.add_unit(Unit.pack(2, "brutes", ring[0], "peak", 2))
	var b := f.add_unit(Unit.pack(3, "ghouls", ring[3], "marsh", 2))
	for sq in [a, b]:
		sq.behaviour = "hunt"
	f.add_unit(Unit.pack(4, "pushers", ring[1], "marsh", 2))   # a pusher beside it forces nothing
	var forced := f.forced_fights()
	assert_eq(forced.size(), 1, "one machine, one catch: the first hunter's")
	assert_eq(forced[0]["hunters"], [a], "the first in field order")
	assert_eq(b.prey, 0, "the second has no prey")
	assert_true(f.hunted_by_other(m, b), "the machine is another's")
	var w: Battlefield.Walk = f.plan_walks()[b.id]
	assert_eq(w.prey, 0, "so it walks as a pusher")
	assert_true(f.log.any(func(l) -> bool: return str(l) == "brutes now targets A"), "the lock is logged")
	var m2 := f.add_unit(Unit.mech(5, "B", _o(5, 9), 0))
	assert_eq(f.pick_prey(b), m2, "a second machine: the second hunter turns on it")
	assert_true(f.log.any(func(l) -> bool: return str(l) == "ghouls now targets B"), "and the log says so")
	f.units.erase(a)
	assert_eq(f.pick_prey(b), m2, "and keeps it while it stands, whoever else is free")


## One pack is one fight (the long wall brief 3.4; Ryan, 5 November, of the rings: "it just
## adds so much complexity for not a lot of gain"; the rings purged, 8 November): a pack two
## behind the target, or beside it, stays out of its fight either way round.
func test_no_pack_joins_a_fight_however_near() -> void:
	var f := _field(7, 14)
	var front := f.add_unit(Unit.pack(1, "ghouls", _o(3, 6), "marsh", 2))
	var back := f.add_unit(Unit.pack(2, "casters", _o(3, 4), "marsh", 2))
	f.add_unit(Unit.pack(3, "brutes", _o(4, 6), "marsh", 2))
	assert_eq(Battlefield.unit_distance(front, back), 2, "two apart")
	assert_false(f.attack_roster([front]).has("joins"), "no pack joins a fight at the front: the roster has no such list")
	assert_false(f.attack_roster([back]).has("joins"), "nor at the back")
	assert_eq(f.attack_roster([front])["targets"], [front], "the fight is the one pack")


func test_the_machines_in_range_of_the_target_may_join() -> void:
	var f := _field(7, 14)
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 5), "marsh", 2))
	var near := f.add_unit(Unit.mech(2, "A", _o(3, 6), 0))
	var two := f.add_unit(Unit.mech(3, "B", _o(3, 7), 0))
	var far := f.add_unit(Unit.mech(4, "C", _o(3, 10), 0))
	var r := f.attack_roster([sq])
	assert_true((r["in_range"] as Array).has(near), "beside it: in range (adjacency, the long wall brief 3.4)")
	assert_false((r["in_range"] as Array).has(two), "two away: out of range")
	assert_false((r["in_range"] as Array).has(far), "five away: out of range")
	far.attack_range = 5
	assert_true((f.attack_roster([sq])["in_range"] as Array).has(far), "a longer attack range reaches it")


func test_range_counts_from_any_footprint_hex() -> void:
	var f := _field()
	var boss := f.add_unit(Unit.boss(1, "colossus", _o(3, 5), "marsh"))
	boss.footprint = Unit.TRIANGLE.duplicate()
	var far_hex: Vector2i = boss.hexes()[2]
	var spot := Vector2i.ZERO
	for h in f.map.all_hexes():
		if Hex.distance(h, far_hex) == 1 and Battlefield.unit_distance(Unit.mech(9, "probe", h, 0), boss) == 1 and Hex.distance(h, boss.pos) > 1:
			spot = h
			break
	assert_true(spot != Vector2i.ZERO, "a hex beside the far footprint hex and two from the anchor")
	var m := f.add_unit(Unit.mech(2, "A", spot, 0))
	assert_true((f.attack_roster([boss])["in_range"] as Array).has(m), "in range through a secondary footprint hex")


func test_a_passive_can_grant_a_second_action() -> void:
	var m := Unit.mech(1, "Dingo", Vector2i.ZERO, 4)
	assert_eq(Battlefield.actions_for(m), 1, "one action")
	m.grant_passive({"id": "twin", "name": "Twin", "description": "", "effects": [{"trigger": "static", "effect": "extra_action", "value": 1}]}, "twin")
	assert_eq(Battlefield.actions_for(m), 2, "two, by its passive")


func test_boss_covers_three_hexes_and_blocks_them() -> void:
	var f := _field()
	var boss := f.add_unit(Unit.boss(1, "colossus", _o(3, 5), "marsh"))
	boss.footprint = Unit.TRIANGLE.duplicate()   # the wide footprint, kept in the engine for later
	assert_eq(boss.hexes().size(), 3, "three hexes")
	for h in boss.hexes():
		assert_eq(f.unit_at(h), boss, "boss found at %s" % str(h))
		assert_false(f.is_free(h), "hex %s is not free" % str(h))
	var m := f.add_unit(Unit.mech(2, "A", _o(3, 7), 3))
	var r := f.reachable(m)
	for h in boss.hexes():
		assert_false(r.has(h), "mech cannot end on a boss hex")


func test_nobody_stands_on_structures() -> void:
	var f := _field()
	var gate_o := Hex.axial_to_offset(f.map.gate)
	var m := f.add_unit(Unit.mech(1, "A", _o(gate_o.x, gate_o.y - BattleMap.GATE_ROWS), 3))
	var r := f.reachable(m)
	for g in f.map.gate_hexes:
		assert_false(r.has(g), "gate hex %s not reachable" % str(g))
	assert_false(f.is_free(f.map.rift), "rift is not free ground")


func test_a_pack_is_dressed_from_its_foe_type() -> void:
	# Move and wings come from the content, never from a hardcoded id; whether a pack hunts is its
	# composition's and no foe carries a ring (8 November), so a foe's profile says neither.
	var f := _field(7, 14)
	f.foe_profiles = {"caster": {"movespeed": 4},
		"wyvern": {"movespeed": 1, "winged": true}}
	var sq := f.add_unit(f.dress_pack(Unit.pack(1, "casters", _o(3, 3), "marsh", 2, 4, "caster")))
	assert_eq(sq.behaviour, "push", "a pack of no composition pushes")
	assert_eq(sq.movespeed, 4, "move from the profile")
	assert_false(sq.traits.has("winged"), "no wings in the profile, none on the pack")
	var plain := f.add_unit(f.dress_pack(Unit.pack(2, "ghouls", _o(1, 3), "marsh", 2, 4, "revenant")))
	assert_eq(plain.behaviour, "push", "no profile: it pushes")
	assert_eq(plain.movespeed, 2, "and its own move")
	var wings := f.add_unit(f.dress_pack(Unit.pack(3, "wyverns", _o(5, 3), "marsh", 2, 1, "wyvern")))
	assert_true(wings.traits.has("winged"), "a winged foe's pack wears the word (the movement proposal's lever 2)")
	assert_eq(BattleMap.way_of(wings.traits), "winged", "and crosses by it")
	var said: Array = []
	for p in ContentDB.load_default().pack_profiles().values():
		for key in ["zone", "behaviour", "hunts"]:
			if (p as Dictionary).has(key):
				said.append(key)
	assert_eq(said, [], "no foe's profile carries a ring or a hunt")


## A composition says whether its pack hunts, never its foes (Ryan, 8 November: "The composition
## should say if it hunts, not the units"), and a hunter catches at the pounce, one number for every
## hunter (the rings purged that day, after a goblin warband caught from three hexes through the
## Mandragoras' old back-rank ring: "caught from 3 spaces away").
func test_a_composition_says_whether_its_pack_hunts_and_it_catches_beside_it() -> void:
	var f := _field(7, 14)
	f.foe_profiles = {"stalker": {"movespeed": 2}, "howler": {"movespeed": 2}}
	var c := Battlefield.composition([["stalker", 4], ["howler", 2]], "meadow", "formation", "stalkers")
	assert_eq(f.dress_pack(Battlefield.pack_of(c)).behaviour, "push", "a composition that names no hunt pushes")
	c["hunts"] = "slowest"
	var sq := f.dress_pack(Battlefield.pack_of(c))
	assert_eq([sq.behaviour, sq.hunts], ["hunt", "slowest"], "one that names its caveat hunts by it")
	sq.pos = _o(3, 3)
	f.add_unit(sq)
	var prey := f.add_unit(Unit.mech(2, "A", _o(3, 6), 0))
	assert_eq(Battlefield.unit_distance(sq, prey), 3, "three away to start")
	var w: Battlefield.Walk = f.plan_walks()[sq.id]
	assert_eq(Hex.distance(w.end, prey.pos), Unit.ENGAGE_RANGE, "it walks until it stands beside its prey, the engage range everyone shares")
	assert_eq(w.catches, prey.id, "and catches it there")
	sq.pos = _o(3, 4)
	assert_eq(Battlefield.unit_distance(sq, prey), 2, "two away")
	assert_true(f.forced_fights().is_empty(), "is no catch, whatever stands in the pack: the pounce is gone (10 November)")


## A band of water across the field at `rows`, every column.
func _river(f: Battlefield, rows: Array) -> void:
	for r in rows:
		for col in range(f.map.width):
			f.map.terrain[_o(col, int(r))] = BattleMap.Terrain.WATER


func test_a_ground_machine_wades_water_at_two_a_hex() -> void:
	# Ryan, 28 October (the movement proposal's Q1): a water hex costs a ground machine two of
	# its move, and it can always enter one with whatever it has left, so nothing is reached
	# through it with nothing left; a hovercraft crosses it at one.
	var f := _field()
	_river(f, [5])
	var m := f.add_unit(Unit.mech(1, "W", _o(3, 6), 2))
	m.traits.append("walker")
	var r := f.reachable(m)
	assert_true(r.has(_o(3, 5)), "the water ahead is reached on a move of two")
	assert_eq(r[_o(3, 5)], 2, "and wading it spends both")
	for h in r.keys():
		assert_true(Hex.axial_to_offset(h).y >= 5, "nothing is reached through it: %s" % str(Hex.axial_to_offset(h)))
	assert_eq(f.route_cost(m, [_o(3, 5)]), 2, "a route into water costs two")
	assert_eq(f.route_cost(m, [_o(3, 5), _o(3, 4)]), -1, "and nothing follows it on a move of two")
	m.movespeed = 3
	assert_eq(f.route_cost(m, [_o(3, 5), _o(3, 4)]), 3, "on three it wades and steps out")
	var f2 := _field()
	_river(f2, [5, 4])
	var deep := f2.add_unit(Unit.mech(1, "W", _o(3, 6), 3))
	deep.traits.append("tracked")
	var r2 := f2.reachable(deep)
	assert_true(r2.has(_o(3, 5)) and r2.has(_o(3, 4)), "on three it reaches two water hexes deep, the second with the one left")
	assert_eq(r2[_o(3, 4)], 3, "for the whole move")
	assert_false(r2.has(_o(3, 3)), "and not the bank beyond")
	var hover := f2.add_unit(Unit.mech(2, "H", _o(5, 6), 3))
	hover.traits.append("hover")
	var rh := f2.reachable(hover)
	assert_eq(rh[_o(5, 5)], 1, "a hovercraft crosses water at one")
	assert_true(rh.has(_o(5, 3)), "and over the band in three")


func test_a_wade_is_entered_with_whatever_move_is_left() -> void:
	var f := _field()
	f.map.terrain[_o(3, 7)] = BattleMap.Terrain.WATER
	var car := f.add_unit(Unit.mech(1, "C", _o(3, 10), 3))
	car.traits.append("wheeled")
	var land_then_water: Array = [_o(3, 9), _o(3, 8), _o(3, 7)]
	assert_eq(f.route_cost(car, land_then_water), 3, "two steps, then the water with the one left")
	var r := f.reachable(car)
	assert_eq(r[_o(3, 7)], 3, "at the whole move")
	f.map.terrain[_o(3, 8)] = BattleMap.Terrain.ROUGH
	f.map.terrain[_o(3, 9)] = BattleMap.Terrain.RUINS
	assert_eq(f.route_cost(car, land_then_water), 3, "rough and ruins are a step to wheels like any ground")


func test_a_winged_pack_crosses_water_and_crags_and_may_stop_there() -> void:
	# Ryan, 28 October (lever 2): a winged foe's pack crosses water and crags as a flyer does and
	# stands where a flyer stands; a plain pack is walled by both.
	var f := _field()
	_river(f, [4])
	for col in range(f.map.width):
		f.map.terrain[_o(col, 5)] = BattleMap.Terrain.MOUNTAIN
	var sq := f.add_unit(Unit.pack(1, "drakes", _o(3, 3), "peak", 2))
	sq.traits.append("winged")
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.path.size(), 2, "it walks its whole move over the bands")
	assert_eq(f.map.terrain[w.path[0]], BattleMap.Terrain.WATER, "over the water")
	assert_eq(f.map.terrain[w.path[1]], BattleMap.Terrain.MOUNTAIN, "and onto the crags")
	assert_false(w.waits, "it is not held")
	f.enemy_turn()
	assert_eq(f.map.terrain[sq.pos], BattleMap.Terrain.MOUNTAIN, "and it stands on the crag")
	var plain := f.add_unit(Unit.pack(2, "ghouls", _o(1, 2), "marsh", 2))
	var pw: Battlefield.Walk = f.plan_walks()[2]
	assert_true(pw.waits, "a pack without wings wades the water but the crags wall it: it waits")
	assert_true(f.can_stand(plain, _o(1, 4)), "it may stand in the water (Ryan, 29 October)")
	assert_false(f.can_stand(plain, _o(1, 5)), "and never on a crag")


## A hunter by its caveat, catching beside it as everyone engages (Unit.ENGAGE_RANGE; the pounce
## of two retired 10 November with the body blocking).
func _hunter(f: Battlefield, at: Vector2i, move: int, hunts: String) -> Unit:
	var sq := f.add_unit(Unit.pack(1, "wolves", at, "meadow", move))
	sq.behaviour = "hunt"
	sq.hunts = hunts
	return sq


## Crags across row 7 but for a street at columns 2 to 4, and three machines holding it.
func _held_street(f: Battlefield) -> Array:
	for col in [0, 1, 5, 6]:
		f.map.terrain[_o(col, 7)] = BattleMap.Terrain.MOUNTAIN
	var line: Array = []
	for col in [2, 3, 4]:
		line.append(f.add_unit(Unit.mech(10 + col, "M%d" % col, _o(col, 7), 3)))
	return line


## A prey no hex beside it can be stood on (a flyer over a massif of crags) is not caught and
## nobody stands in for it: since 10 November nothing seals a prey off but the hexes beside it
## being taken, so the hunter closes on it and waits, the stand-in of 29 October gone with the
## body blocking. The lock holds, and a machine never hunted is never picked.
func test_a_hunter_whose_prey_cannot_be_stood_beside_closes_on_it_and_takes_nobody() -> void:
	var f := _field()
	var deep := _o(3, 6)
	for col in range(7):
		for row in range(13):
			if Hex.distance(_o(col, row), deep) <= 2:
				f.map.terrain[_o(col, row)] = BattleMap.Terrain.MOUNTAIN
	var sq := _hunter(f, _o(6, 1), 4, "slowest")
	var prey := f.add_unit(Unit.mech(2, "F", deep, 1))
	prey.traits.append("flyer")
	f.add_unit(Unit.mech(3, "N", _o(5, 1), 3))
	var near := f.add_unit(Unit.mech(4, "P", _o(6, 4), 3))
	var scout := f.add_unit(Unit.mech(5, "D", _o(5, 4), 3))
	scout.grant_passive({"id": "scrub", "name": "Scrub", "description": "", "effects": [{"trigger": "static", "effect": "never_hunted", "value": 1}]}, "scrub")
	assert_eq(f.pick_prey(sq), prey, "the flyer is the slowest")
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.prey, prey.id, "it comes for its prey and nobody else")
	assert_eq(w.catches, 0, "catching nothing: no hex beside the prey can be stood on")
	f.enemy_turn()
	assert_eq(sq.prey, prey.id, "the lock holds")
	assert_true(f.forced_fights().is_empty(), "nothing forced: the machines beside the massif go free")
	assert_true(Hex.distance(sq.pos, deep) < Hex.distance(_o(6, 1), deep), "it closed on its prey")
	sq.prey = 0
	near.pos = Vector2i(-50, -50)
	f.add_unit(Unit.mech(6, "S", _o(4, 1), 1))
	assert_true(f.pick_prey(sq) != scout, "a machine never hunted is never picked")


func test_a_prey_that_keeps_its_distance_is_chased_and_nobody_else_is_caught() -> void:
	# Safety in speed, not hiding (Ryan, 29 October): a prey any route reaches is the only machine
	# the hunter catches, however near the others stand.
	var f := _field(7, 16)
	var sq := _hunter(f, _o(3, 2), 2, "slowest")
	var prey := f.add_unit(Unit.mech(2, "Q", _o(3, 12), 1))
	var other := f.add_unit(Unit.mech(3, "A", _o(3, 4), 3))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.prey, prey.id, "it comes for its prey")
	assert_eq(w.catches, 0, "too far to catch this turn")
	f.enemy_turn()
	assert_true(Battlefield.in_ring(sq, other), "it ends beside another machine")
	assert_true(f.forced_fights().is_empty(), "and catches nobody: it comes for its prey alone")


## A line of machines holding a street is no wall (10 November): the hunter passes through it
## to stand beside the prey behind it, and catches the prey, never one of the line.
func test_a_hunter_passes_through_a_line_to_the_prey_behind_it() -> void:
	var f := _field()
	var line := _held_street(f)
	var sq := _hunter(f, _o(3, 4), 4, "slowest")
	var prey := f.add_unit(Unit.mech(2, "Q", _o(3, 9), 1))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.prey, prey.id, "it comes for its prey")
	assert_eq(w.catches, prey.id, "and catches it this turn, through the line")
	assert_true(Hex.distance(w.end, prey.pos) == Unit.ENGAGE_RANGE, "ending beside it")
	for m in line:
		assert_true(w.end != (m as Unit).pos, "never ending on a machine of the line")
	assert_eq(sq.prey, prey.id, "its lock unchanged")


func test_a_hunter_short_of_its_prey_closes_on_it_and_catches_nothing() -> void:
	var f := _field()
	_held_street(f)
	var sq := _hunter(f, _o(3, 1), 1, "slowest")
	var prey := f.add_unit(Unit.mech(2, "Q", _o(1, 9), 1))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(w.prey, prey.id, "it keeps to its prey, whoever stands nearer")
	assert_eq(w.catches, 0, "and catches nothing")
	assert_eq(w.path.size(), 1, "closing on it as far as its move goes")
	f.enemy_turn()
	assert_eq(sq.prey, prey.id, "the lock is unchanged")
	assert_true(f.forced_fights().is_empty(), "nothing forced")


func test_packs_wade_water_as_ground_machines_do() -> void:
	# Ryan, 29 October: "Enemies can cross water just like player units, since that seems fair".
	# A water hex costs a pack two of its move and can be entered with whatever is left, so a
	# pack at 2 wades a hex a turn and may stand in the river; a river is no wall to it.
	var f := _field()
	_river(f, [6])   # every column: no ford
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 4), "marsh", 2))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_false(w.waits, "a river is no wall to the horde")
	assert_eq(w.path.size(), 2, "a step, then the water with the one left")
	assert_eq(f.map.terrain[w.end], BattleMap.Terrain.WATER, "it ends the turn in the river")
	f.enemy_turn()
	assert_true(f.can_stand(sq, sq.pos), "standing in it")
	var out: Battlefield.Walk = f.plan_walks()[1]
	assert_eq(out.path.size(), 2, "and walks out the far bank on its next move")
	assert_true(f.map.terrain[out.end] != BattleMap.Terrain.WATER, "onto land")


func test_a_hunter_whose_prey_stands_in_water_closes_on_the_shore() -> void:
	var f := _field()
	var water := _o(3, 7)
	f.map.terrain[water] = BattleMap.Terrain.WATER
	var sq := f.add_unit(Unit.pack(1, "brutes", _o(3, 3), "peak", 3))
	sq.behaviour = "hunt"
	var prey := f.add_unit(Unit.mech(2, "A", water, 0))
	prey.traits.append("walker")
	f.enemy_turn()
	f.enemy_turn()
	assert_true(sq.pos != water, "never in the water")
	assert_true(f.map.terrain[sq.pos] != BattleMap.Terrain.WATER, "on land")
	assert_true(Hex.distance(sq.pos, water) <= Unit.ENGAGE_RANGE, "beside its prey")
	assert_eq(f.forced_fights().size(), 1, "and it has caught it")


func test_flyers_and_the_ground_pass_each_other_and_never_stop_on_one() -> void:
	# Ryan, 29 October: "Make sure that everything can pass under a player or enemy flyer, but not
	# stop there", and its mirror, "flyers and ground never interact except to fight". In a lane
	# one hex wide: a grounded machine passes under a friendly flyer and a winged pack and stops
	# on neither; a flyer passes over grounded machines and packs.
	var f := _lane()
	var walker := f.add_unit(Unit.mech(1, "W", _o(1, 10), 5))
	walker.traits.append("walker")
	var kite := f.add_unit(Unit.mech(2, "K", _o(1, 8), 0))
	kite.traits.append("flyer")
	var drakes := f.add_unit(Unit.pack(3, "drakes", _o(1, 6), "peak", 0))
	drakes.traits.append("winged")
	var r := f.reachable(walker)
	assert_true(r.has(_o(1, 7)) and r.has(_o(1, 5)), "it passes under both: %s" % str(r.keys()))
	assert_false(r.has(kite.pos), "but never stops under the flyer")
	assert_false(r.has(drakes.pos), "nor under the winged pack")
	assert_eq(f.route_cost(walker, [_o(1, 9), _o(1, 8), _o(1, 7)]), 3, "a route under the flyer costs its steps")
	assert_eq(f.route_cost(walker, [_o(1, 9), _o(1, 8)]), -1, "and one ending under it is no route")
	var g := _lane()
	var fly := g.add_unit(Unit.mech(1, "F", _o(1, 10), 4))
	fly.traits.append("flyer")
	g.add_unit(Unit.mech(2, "A", _o(1, 9), 0)).traits.append("tracked")
	g.add_unit(Unit.pack(3, "ghouls", _o(1, 7), "marsh", 0))
	assert_eq(g.route_cost(fly, [_o(1, 9), _o(1, 8), _o(1, 7), _o(1, 6)]), 4, "a flyer passes over a machine and a pack")
	assert_false(g.reachable(fly).has(_o(1, 9)), "and stops on neither")
	var wings := Unit.pack(4, "wyverns", _o(1, 2), "marsh", 2)
	wings.traits.append("winged")
	assert_true(g._walkable(wings, _o(1, 9)), "a winged pack passes over a grounded machine")
	assert_false(g._landable(wings, _o(1, 9), {}), "and never stops on it")


## Every unit passes every other (Ryan, 10 November: the units "slide under each other, as
## theoretically they're from two different dimensional counts"): in a lane one hex wide a
## grounded machine passes a grounded machine and a grounded pack, and stops on neither.
func test_grounded_machines_and_grounded_packs_pass_each_other_and_stop_on_neither() -> void:
	var f := _lane()
	var a := f.add_unit(Unit.mech(1, "A", _o(1, 10), 5))
	a.traits.append("tracked")
	var b := f.add_unit(Unit.mech(2, "B", _o(1, 8), 0))
	b.traits.append("walker")
	var r := f.reachable(a)
	assert_true(r.has(_o(1, 9)), "up to the machine ahead")
	assert_false(r.has(b.pos), "never stopping on it")
	assert_true(r.has(_o(1, 7)) and r.has(_o(1, 6)), "and on past it: a grounded machine is passed")
	b.pos = _o(0, 11)
	var pack := f.add_unit(Unit.pack(3, "ghouls", _o(1, 8), "marsh", 0))
	r = f.reachable(a)
	assert_true(r.has(_o(1, 7)), "a grounded pack too")
	assert_false(r.has(pack.pos), "and never a stop on it")
	assert_eq(f.route_cost(a, [_o(1, 9), _o(1, 8), _o(1, 7)]), 3, "a route through it costs its steps")
	assert_eq(f.route_cost(a, [_o(1, 9), _o(1, 8)]), -1, "and one ending on it is no route")


func test_a_rift_pressure_spawn_takes_its_foes_shown_name() -> void:
	# The mechanics audit's 30: a spawn was named by its content id ("zombie_knight pack"), where
	# the setup names its packs by the foe's shown name.
	var f := _field()
	f.foe_profiles = {"bone_hound": {"movespeed": 2, "name": "Bone Hound"}}
	f.graded = {1: [Battlefield.composition([["bone_hound", 3]], "marsh")]}
	f.spawn_faction = "marsh"
	assert_true(f.tick_pressure(f.rift_pressure_max), "the rift spawns")
	assert_false(f.packs().is_empty(), "its packs on the field")
	for sq in f.packs():
		assert_eq(sq.display_name, Templates.say("unit.pack", {"name": "Bone Hound"}), "named by its foe's shown name, with its capitals (Ryan, 1 December: \"Capitalize them\")")
		assert_eq(sq.foe_id, "bone_hound", "and still its foe by id")


func test_the_boss_takes_its_move_from_content() -> void:
	var f := _field()
	f.foe_profiles = {"colossus": {"movespeed": 1}}
	var b := f.add_unit(f.dress_pack(Unit.boss(1, "colossus", _o(3, 2), "marsh"), "colossus"))
	assert_eq(b.movespeed, 1, "a boss's move is dressed from its foe type too")
	assert_true(b.is_boss, "and it stays the boss")


func test_a_pack_held_off_its_nearest_gate_hex_by_its_own_side_turns_for_another() -> void:
	# Ryan, 6 October: a stalled horde is never the norm. The row the gate is struck from is
	# held at the three middle columns; the pack behind walks for a free part of the apron.
	var f := _field(7, 13)
	for col in [2, 3, 4]:
		f.add_unit(Unit.pack(10 + col, "wall", _o(col, 10), "marsh", 2))
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 8), "marsh", 2))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_false(w.waits, "it found a way")
	assert_false(w.path.is_empty(), "and walks")
	var before := sq.pos
	f.enemy_turn()
	assert_true(sq.pos != before, "it moved")


func test_a_pack_with_no_way_to_the_gate_waits_and_is_marked() -> void:
	var f := _field(7, 13)
	for col in range(7):
		f.add_unit(Unit.pack(10 + col, "wall", _o(col, 10), "marsh", 2))
	var sq := f.add_unit(Unit.pack(1, "ghouls", _o(3, 8), "marsh", 2))
	var w: Battlefield.Walk = f.plan_walks()[1]
	assert_true(w.waits, "marked: it waits")
	f.enemy_turn()
	assert_eq(sq.pos, _o(3, 8), "it waited")


func _lane() -> Battlefield:
	var f := _field(3, 14)
	for r in range(3, 10):
		f.map.terrain[_o(0, r)] = BattleMap.Terrain.MOUNTAIN
		if r != 5:
			f.map.terrain[_o(2, r)] = BattleMap.Terrain.MOUNTAIN
	return f


## A tear holds its hex: the next opens on another, on the row before or after the tears' own once
## that row has none left, so no hex is ever two mouths.
func test_no_tear_opens_where_one_stands() -> void:
	var f := _field(9, 20)
	f.spawn_faction = "marsh"
	f.graded = {1: [Battlefield.composition([["revenant", 1]], "marsh")]}
	var row := f.tear_row
	var on_row := 0
	for col in range(f.map.width):
		if f._tear_fits(Hex.offset_to_axial(col, row)):
			on_row += 1
	assert_true(on_row > 0, "the row holds hexes that fit")
	var held := {}
	for i in range(on_row + 3):
		var at := f.tear_hex()
		assert_ne(at, Battlefield.NO_HEX, "tear %d finds a hex" % i)
		assert_false(held.has(at), "tear %d on a hex of its own" % i)
		held[at] = true
		f.tears.append({"pos": at, "opened": 0})
	assert_eq(held.keys().filter(func(h: Vector2i) -> bool: return Hex.axial_to_offset(h).y == row).size(), on_row, "the row filled first")
	assert_true(held.keys().all(func(h: Vector2i) -> bool: return absi(Hex.axial_to_offset(h).y - row) <= 1), "and then the rows beside it")
