extends TestCase

## Drives the battle screen through its handlers without a window: select, move, order a
## machine onto a pack by a tap or a drag and ENGAGE, the skirmish and back, a hunter's catch,
## the enemy's turn, and the outcome overlay (bible section 4, the round row).


func _screen(seed_value: int = 3) -> BattleScreen:
	var db := ContentDB.load_default()
	var team: Array = []
	for id in ["badger", "clydesdale", "kite"]:
		team.append(db.make_mech(id))
	var b := Battle.new(seed_value)
	# The ramp's field, the long wall's (its brief's Phase 2 lays the view for it), and the start
	# quiet: these tests read the screen's rules, not the opening's (TestCase.quiet_start).
	b.setup(team, "marsh")
	quiet_start(b)
	var s := BattleScreen.new()
	s.setup(b)
	return s


## A pack's hold wears its threat rating beside its name (the long wall brief 3.7), the bare
## chevrons the map wears (Ryan, 4 December: "NAME . threat_pips"), the boss's included, and no
## line says it again.
func test_a_packs_hold_wears_its_threat_rating_beside_its_name() -> void:
	var s := _screen()
	var seen := 0
	for sq in s.battle.field.packs():
		var lines: Array = s.pack_lines(sq)
		assert_eq(int(lines[0].get("pips", 0)), sq.squad, "%s's pips by its name" % sq.display_name)
		for l in lines:
			assert_false(EntryReadout.line_text(l).contains(str(sq.squad)) and EntryReadout.line_text(l).contains("Threat"), "and no line of it (%s)" % EntryReadout.line_text(l))
		seen += 1
	assert_true(seen >= 2, "every pack read, the boss among them")
	s.free()


## Park a pack beside a machine, rooted and pushing.
func _engage(b: Battle, sq: Unit, m: Unit) -> void:
	for n in Hex.neighbors(m.pos):
		if b.field.can_stand(sq, n):
			sq.pos = n
			break
	sq.movespeed = 0
	if not sq.is_boss:
		sq.behaviour = "push"


func test_screen_builds_on_the_players_turn() -> void:
	var s := _screen()
	assert_eq(s._top.battle, s.battle, "the top bar reads the battle: the gate, the rift's spawn, the Fractures")
	assert_true(s._board._title().ends_with("TURN 01"), "turn one on the board under the map, the top bar carrying no turn (Ryan, 9 November)")
	for r in s._board._rows():
		assert_eq(r["order"], "READY", "every machine ready, on the board")
	assert_false(s._resolve_btn.disabled, "the turn can end")
	assert_eq(s._resolve_btn.text, "END TURN", "nothing ordered: the button ends the turn")
	assert_true(s._clear_btn.disabled, "nothing to undo yet")
	assert_true(s._map.field == s.battle.field, "map shows the field")
	assert_eq(s._map.walks.size(), s.battle.field.packs().size(), "every pack's walk on the map")
	assert_true(s._map.scroll_y <= 0.0, "scrolled to the gate end")
	s.free()


func test_a_tap_selects_and_a_lit_hex_plans_the_move() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	var start := m.pos
	s._on_hex_tapped(m.pos)
	assert_eq(s._map.selected, m, "mech selected")
	assert_true(s._map.destinations.size() > 0, "destinations lit")
	assert_false(s._map.threat.is_empty(), "and in violet where it could attack from past them")
	var dest: Vector2i = s._map.destinations.keys()[0]
	s._on_hex_tapped(dest)
	assert_eq(m.pos, dest, "the battle has it there at once")
	assert_eq(s._map.shown[m.id][0], start, "the map shows it where it stood until the plan plays")
	assert_eq(s._map.plans.size(), 1, "with its route drawn")
	assert_eq(s._map.unit_at_shown(start), m, "a tap where it stands finds it")
	assert_eq(s._map.selected, m, "and it stays in hand, to pick a target from there")
	assert_eq(s._resolve_btn.text, "EXECUTE", "the button executes the machine in hand")
	assert_false(s._resolve_btn.disabled, "lit: a waypoint is laid")
	assert_false(s._clear_btn.disabled, "the move can be undone")
	assert_eq(s._clear_btn.text, "UNDO", "the button undoes whatever came last")
	s._on_undo()
	assert_eq(m.pos, start, "undo puts it back")
	assert_true(s._map.plans.is_empty() and s._map.shown.is_empty(), "and the plan with it")
	assert_true(s._clear_btn.disabled, "and there is nothing more to undo")
	assert_eq(s._map.selected, null, "nothing left of its plan: let go")
	assert_eq(s._resolve_btn.text, "END TURN", "and the button ends the turn")
	s._on_hex_tapped(m.pos)
	assert_eq(s._resolve_btn.text, "EXECUTE", "in hand with nothing laid ...")
	assert_true(s._resolve_btn.disabled, "... EXECUTE is dim")
	s._on_hex_tapped(dest)
	s._on_hex_tapped(dest)   # its latest waypoint: executed at once
	assert_true(s._map.plans.is_empty() and s._map.shown.is_empty(), "the tap on its waypoint plays the plan")
	assert_eq(m.pos, dest, "and it stands where it went")
	assert_eq(s._map.selected, null, "let go")
	s.free()


## A tap that moves nothing keeps every pack's walk as it was planned (4 December: planning them
## all again held the frame of every tap); a waypoint laid plans them again.
func test_a_tap_that_moves_nothing_keeps_the_packs_walks() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	var walks: Dictionary = s._map.walks
	s._on_hex_tapped(m.pos)
	assert_eq(s._map.selected, m, "taken in hand")
	assert_true(is_same(s._map.walks, walks), "its walks kept as they were planned")
	s._on_hex_tapped(m.pos)
	assert_eq(s._map.selected, null, "let go with nothing planned")
	assert_true(is_same(s._map.walks, walks), "kept as it is let go")
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(s._map.destinations.keys()[0])
	assert_false(is_same(s._map.walks, walks), "a waypoint laid: planned again")
	s.free()


## Anything changed between two taps (a pack moved, as a fight or the enemy's turn moves one) plans
## the walks again at the next tap, though the tap itself moves nothing.
func test_a_field_changed_between_taps_plans_the_walks_again() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	var walks: Dictionary = s._map.walks
	var sq: Unit = s.battle.field.packs()[0]
	_engage(s.battle, sq, m)
	s._on_hex_tapped(m.pos)
	assert_false(is_same(s._map.walks, walks), "a pack moved since: planned again")
	var fresh := s.battle.field.plan_walks()
	for id in fresh.keys():
		assert_eq((s._map.walks[id] as Battlefield.Walk).end, (fresh[id] as Battlefield.Walk).end, "each walk as the field stands")
	s.free()


## Waypoints (Ryan, 22 November): each tap on a lit hex lays one and draws the reach again from it;
## a tap on an earlier one cuts back to it; a tap on the machine cancels the plan, its steps off
## the undo; a tap on another machine cancels it and takes that one.
func test_waypoints_are_laid_cut_back_and_cancelled_by_taps() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var other: Unit = b.mechs()[1]
	var start := m.pos
	s._on_hex_tapped(start)
	var laid: Array = []
	while not s._map.destinations.is_empty() and laid.size() < 3:
		var h: Vector2i = s._map.destinations.keys()[0]
		s._on_hex_tapped(h)
		laid.append(h)
		assert_eq(s._map.selected, m, "still in hand")
	assert_true(laid.size() >= 2, "two waypoints laid")
	assert_eq(b.waypoints(m).size(), laid.size(), "a waypoint a tap")
	assert_eq(s._map.plans.size(), laid.size(), "every leg drawn")
	assert_eq(b.history.size(), laid.size(), "a step a waypoint")
	s._on_hex_tapped(laid[0])
	assert_eq(b.waypoints(m), [laid[0]] as Array[Vector2i], "an earlier waypoint cuts back to it")
	assert_eq(b.history.size(), 1, "its later steps off the undo")
	assert_eq(s._map.selected, m, "still in hand")
	s._on_hex_tapped(start)   # the machine itself, drawn where it started
	assert_eq(m.pos, start, "cancelled: back where it stood")
	assert_eq(s._map.selected, null, "and let go")
	assert_false(b.can_undo(), "nothing queued to undo")
	s._on_hex_tapped(start)
	s._on_hex_tapped(s._map.destinations.keys()[0])
	s._on_hex_tapped(other.pos)
	assert_eq(m.pos, start, "another machine tapped: the plan in hand cancelled")
	assert_eq(s._map.selected, other, "and that one in hand")
	assert_false(b.can_undo(), "its steps gone")
	s._on_hex_tapped(b.map.rift)
	assert_eq(s._map.selected, null, "a tap out of reach lets it go")
	s.free()


## UNDO follows the steps back across machines, taking each in hand while it has a plan left
## (Ryan, 22 November, his own example: a Skua lays a waypoint and an order and executes, a
## Badger lays two waypoints; five UNDOs take them back one at a time).
func test_undo_walks_back_across_machines_selecting_each() -> void:
	var s := _screen()
	var b := s.battle
	var skua: Unit = b.mechs()[0]
	var badger: Unit = b.mechs()[1]
	var sq: Unit = b.field.packs()[0]
	var s0 := skua.pos
	s._on_hex_tapped(s0)
	var wp: Vector2i = s._map.destinations.keys()[0]
	for h in s._map.destinations.keys():
		if int(s._map.destinations[h]) == 1:
			wp = h
			break
	s._on_hex_tapped(wp)
	# A pack beside the waypoint, for the order.
	for n in Hex.neighbors(wp):
		if b.field.can_stand(sq, n) and b.field.unit_at(n) == null:
			sq.pos = n
			break
	sq.behaviour = "push"
	s._select(skua)
	s._on_hex_tapped(sq.pos)
	assert_eq(b.order_of(skua), sq, "ordered from its waypoint, beside the pack")
	assert_eq(b.waypoints(skua), [wp] as Array[Vector2i], "no further move for it")
	s._on_hex_tapped(sq.pos)   # the pack it is ordered onto: executed
	assert_true(b.played.has(skua.id), "the Skua's move played")
	assert_eq(s._map.selected, null, "let go")
	assert_eq(s._resolve_btn.text, "ENGAGE", "with nothing in hand, the fight is ready")
	s._on_hex_tapped(badger.pos)
	var b0 := badger.pos
	for i in range(2):
		var h: Vector2i = Vector2i(-9999, -9999)
		for d in s._map.destinations.keys():
			if not Hex.are_adjacent(d, sq.pos) and d != sq.pos:
				h = d
				break
		s._on_hex_tapped(h)
	assert_eq(b.waypoints(badger).size(), 2, "the Badger's two waypoints")
	s._on_undo()
	assert_eq(b.waypoints(badger).size(), 1, "its last waypoint first")
	assert_eq(s._map.selected, badger, "in hand")
	s._on_undo()
	assert_eq(badger.pos, b0, "then its first")
	assert_eq(s._map.selected, null, "nothing left: let go")
	s._on_undo()
	assert_false(b.played.has(skua.id), "the Skua's execute undone")
	assert_eq(s._map.shown[skua.id][0], s0, "warped back where it stood")
	assert_eq(b.order_of(skua), sq, "its order intact")
	assert_eq(s._map.selected, skua, "and in hand")
	s._on_undo()
	assert_eq(b.order_of(skua), null, "then its order")
	assert_eq(s._map.selected, skua, "still in hand")
	s._on_undo()
	assert_eq(skua.pos, s0, "then its waypoint")
	assert_eq(s._map.selected, null, "and let go")
	assert_false(b.can_undo(), "the turn as it opened")
	s.free()


## EXECUTE plays the machine in hand's move with the turn going on (Ryan, 22 November: "Tapping
## Execute is analogous to the execute above"): no enemy turn, the next machine's moves laid and
## played after it, and UNDO takes them back in order.
func test_execute_plays_the_machine_in_hand_and_the_turn_goes_on() -> void:
	var s := _screen()
	var b := s.battle
	var a: Unit = b.mechs()[0]
	var c: Unit = b.mechs()[1]
	var a0 := a.pos
	var c0 := c.pos
	var packs := {}
	for sq in b.field.packs():
		packs[sq] = sq.pos
	s._on_hex_tapped(a.pos)
	var ha: Vector2i = s._map.destinations.keys()[0]
	s._on_hex_tapped(ha)
	assert_eq(s._resolve_btn.text, "EXECUTE", "a waypoint laid: the button executes it")
	s._on_main_button()
	assert_true(s._map.plans.is_empty() and s._map.shown.is_empty(), "EXECUTE plays the plan")
	assert_true(s._map.destinations.is_empty(), "and turns the reach off (Ryan, 16 November: \"When Execute is clicked, the movement range overlay should turn off if visible\")")
	assert_eq(s._map.selected, null, "the machine let go")
	assert_eq(a.pos, ha, "the machine stands where it went")
	assert_eq(b.field.phase, 0, "and the turn goes on")
	for sq in packs.keys():
		assert_eq(sq.pos, packs[sq], "no pack walked")
	assert_eq(s._resolve_btn.text, "END TURN", "nothing in hand: the button ends the turn")
	s._on_hex_tapped(c.pos)
	var hc: Vector2i = s._map.destinations.keys()[0]
	s._on_hex_tapped(hc)
	assert_false(s._map.shown.has(a.id), "the played one is not planned again")
	s._on_main_button()
	assert_eq([a.pos, c.pos], [ha, hc], "both played, in sequence")
	s._on_undo()
	assert_eq(s._map.selected, c, "UNDO takes the last execute back, its machine in hand")
	assert_eq(s._map.shown[c.id][0], c0, "shown where it stood, its waypoint laid")
	s._on_undo()
	assert_eq(c.pos, c0, "then its waypoint")
	s._on_undo()
	s._on_undo()
	assert_eq(a.pos, a0, "then the first's")
	assert_true(s._clear_btn.disabled, "back to the turn's start")
	s.free()


## EXECUTE shows only with a machine in hand; with none, ENGAGE comes first with a fight ready,
## and only the button with nothing in hand pulses.
func test_execute_is_the_machine_in_hands_and_engage_the_rest() -> void:
	var s := _screen()
	var b := s.battle
	var a: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, a)
	s._refresh()
	s._on_hex_tapped(a.pos)
	s._on_hex_tapped(sq.pos)
	assert_eq(b.order_of(a), sq, "ordered")
	assert_eq(s._resolve_btn.text, "EXECUTE", "in hand: the button executes")
	s._on_hex_tapped(sq.pos)
	assert_eq(s._map.selected, null, "the second tap on the pack executes and lets go")
	assert_eq(s._resolve_btn.text, "ENGAGE", "the fight's button")
	for m in b.mechs():
		if m != a:
			b.spent[m.id] = 1   # nothing else for anyone to do
	s._refresh()
	assert_true(b.nothing_left(), "nothing left but the button")
	assert_true(s._resolve_btn.pulse, "which pulses")
	s._select(b.mechs()[1])
	s._refresh()
	assert_false(s._resolve_btn.pulse, "but not while a machine is in hand")
	assert_true(s._resolve_btn.disabled, "whose EXECUTE is dim with nothing laid")
	s.free()


## END TURN with a machine still able to move or fight asks first (Ryan, 2 November: "If end turn
## is hit and there are movements/actions remaining, it should alert the player"); NO keeps the
## turn, YES ends it; with nothing left it ends at once.
func test_end_turn_asks_while_a_machine_can_still_act() -> void:
	var s := _screen()
	var b := s.battle
	assert_eq(s._resolve_btn.text, "END TURN", "nothing entered")
	s._on_main_button()
	assert_true(s._question.visible, "END TURN asks first")
	assert_eq(s._question.text.text, "%d Frames can still move or fight. End the turn anyway?" % b.mechs().size(), "in plain words")
	assert_eq(b.field.phase, 0, "and nothing has ended")
	s._question.shut()
	assert_false(s._question.visible, "NO puts it away")
	assert_eq(b.field.phase, 0, "with the turn as it was")
	s._on_main_button()
	s._question.yes()
	assert_false(s._question.visible, "YES puts it away")
	assert_eq(b.field.phase, 1, "and ends the turn")
	assert_true(s._board._title().ends_with("TURN 02"), "the next turn opens")
	assert_true(b.forced.is_empty(), "with no catch to fight first")
	for m in b.mechs():
		b.spent[m.id] = 1
	s._refresh()
	assert_true(s._resolve_btn.pulse, "nothing left: the button pulses")
	s._on_main_button()
	assert_false(s._question.visible, "and ends the turn without asking")
	assert_eq(b.field.phase, 2, "at once")
	s.free()


## A move played by EXECUTE is saved played: the save resumes with nothing planned, and its undo
## sets the machine back where it stood.
func test_an_executed_move_is_saved_played() -> void:
	const TMP := "user://test_screen_execute.json"
	SaveGame.clear(TMP)
	var s := _screen(4)
	s.autosave_enabled = true
	s.save_path = TMP
	var m: Unit = s.battle.mechs()[0]
	var start := m.pos
	s._on_hex_tapped(m.pos)
	var dest: Vector2i = s._map.destinations.keys()[0]
	s._on_hex_tapped(dest)
	s._on_main_button()
	var loaded := SaveGame.load(TMP)
	assert_true(loaded.planned.is_empty(), "the save holds the move played, nothing planned")
	assert_eq(loaded.field.unit_by_id(m.id).pos, dest, "the machine where it went")
	var r := BattleScreen.new()
	r.setup(loaded)
	r._resume_where_it_was()
	assert_true(r._map.shown.is_empty(), "resumed, the map shows it there")
	assert_eq(r._resolve_btn.text, "END TURN", "with nothing to execute")
	r._on_undo()
	assert_eq(r._map.shown[m.id][0], start, "and its undo sets it back where it stood")
	assert_eq(r._map.selected, loaded.field.unit_by_id(m.id), "its plan in hand again")
	r.free()
	s.free()
	SaveGame.clear(TMP)


func test_a_second_tap_lets_a_machine_go() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(m.pos)
	assert_eq(s._map.selected, null, "deselected")
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(s.battle.map.rift)
	assert_eq(s._map.selected, null, "a tap out of reach lets it go too")
	s.free()


func test_end_turn_walks_the_packs_and_opens_the_next_turn() -> void:
	var s := _screen()
	var sq: Unit = s.battle.field.packs()[0]
	var shown: Battlefield.Walk = s._map.walks[sq.id]
	s._on_end_turn()
	assert_eq(sq.pos, shown.end, "the pack walked where the map showed")
	assert_true(s._board._title().ends_with("TURN 02"), "next turn")
	assert_eq(s.battle.state, Battle.State.PLAN, "the player's turn again")
	assert_eq(s._skirmish, null, "no fight on its own")
	s.free()


func test_a_tap_on_a_pack_with_a_machine_in_hand_orders_it_and_engage_opens_the_fight() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	s._refresh()
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(sq.pos)
	assert_eq(b.order_of(m), sq, "ordered onto the pack")
	assert_eq(b.state, Battle.State.PLAN, "nothing opens on the tap")
	assert_eq(s._map.selected, m, "the machine still in hand")
	assert_false(s._map.attack.is_empty(), "the map shows the fight")
	assert_true((s._map.attack["committed"] as Array).has(m), "with the machine in it")
	s._on_hex_tapped(m.pos)
	assert_eq(b.order_of(m), null, "a tap on the machine cancels the order")
	assert_eq(s._map.selected, null, "and lets it go")
	assert_eq(s._resolve_btn.text, "END TURN", "and the button ends the turn again")
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(sq.pos)
	s._on_hex_tapped(sq.pos)   # executed
	assert_eq(s._resolve_btn.text, "ENGAGE", "the button reads ENGAGE")
	s._on_main_button()
	assert_true(s._skirmish != null, "ENGAGE opens the skirmish screen")
	assert_true(s._board._title().begins_with("FIGHT"), "the board says so")
	var sk: Skirmish = s._skirmish.sk
	assert_eq(sk.round, 1, "skirmish started")
	for f in sk.field_foes():
		f.hp = 0
	s._skirmish._end_turn_now()
	assert_true(s._skirmish._outcome.visible, "skirmish outcome shown")
	s._on_skirmish_back()
	assert_eq(s._skirmish, null, "skirmish screen gone")
	assert_false(b.field.units.has(sq), "pack wiped")
	assert_eq(b.state, Battle.State.PLAN, "back to the turn")
	assert_eq(b.actions_left(m), 0, "the machine is spent")
	assert_eq(s._board._rows().filter(func(r: Dictionary) -> bool: return r["order"] == "READY").size(), 2, "the board counts it out")
	s.free()


## A fight covers the map (the phone's frame-rate pass, 3 December): the map waits hidden, its
## process off and its views unrendered, so the fight's frame is the fight's alone; the fight
## back, the map is shown and running again. A map left covered would be a blank battle.
func test_a_fight_covers_the_map_until_it_is_back() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	s._refresh()
	assert_false(s._map.covered, "the turn's map is open")
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(sq.pos)
	s._on_hex_tapped(sq.pos)
	s._on_main_button()
	assert_true(s._skirmish != null, "the fight is open")
	assert_true(s._map.covered, "the map under it is covered")
	assert_false(s._map.visible, "hidden")
	assert_eq(s._map.process_mode, Node.PROCESS_MODE_DISABLED, "and paused")
	for f in s._skirmish.sk.field_foes():
		f.hp = 0
	s._skirmish._end_turn_now()
	s._on_skirmish_back()
	assert_false(s._map.covered, "the fight back, the map is uncovered")
	assert_true(s._map.visible, "shown")
	assert_eq(s._map.process_mode, Node.PROCESS_MODE_INHERIT, "and running")
	s.free()


## The phone's frame log splits its frames by what the battle screen shows (PerfLog.shown), so a
## run on the phone needs no marks: the map alone, a finger on it, a machine in hand, a fight.
func test_the_frame_log_reads_what_the_battle_screen_shows() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	s._refresh()
	assert_eq(PerfLog.shown(null), "other", "no battle screen")
	assert_eq(PerfLog.shown(s), "map", "the map alone")
	s._on_hex_tapped(m.pos)
	assert_eq(PerfLog.shown(s), "in hand", "a machine in hand")
	s._map._pressed = true
	s._map._dragged = true
	assert_eq(PerfLog.shown(s), "map touched", "a finger dragging the map")
	s._map._pressed = false
	assert_eq(PerfLog.shown(s), "in hand", "the finger lifted")
	s._on_hex_tapped(sq.pos)
	s._on_hex_tapped(sq.pos)
	s._on_main_button()
	assert_eq(PerfLog.shown(s), "fight", "a fight open")
	s.free()


## A battle screen freed since the frame log found it (it looks once a second) reads as none, so
## leaving a battle logs no error every frame until it looks again (4 December, on the phone).
func test_the_frame_log_reads_a_freed_battle_screen_as_none() -> void:
	var s := _screen()
	var perf := PerfLog.new()
	perf._battle = s
	perf._on_frame()
	assert_eq(perf._shown, "map", "the screen read")
	s.free()
	perf._on_frame()
	assert_eq(perf._shown, "other", "a freed screen reads as none")
	perf.free()


## A Fracture a fight earns is announced as the map comes back (Ryan, 9 November: "Fractures need
## to be announced. The fracture meter needs to be a prominent, always visible UI component"): the
## top bar's gauge flashes, and the bar reads the count the battle holds.
func test_a_fracture_earned_by_a_fight_is_announced_on_the_top_bar() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	b.thresholds = [1, 100000, 200000]   # any kill earns the first
	_engage(b, sq, m)
	s._refresh()
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(sq.pos)
	s._on_hex_tapped(sq.pos)
	s._on_main_button()
	var sk: Skirmish = s._skirmish.sk
	for f in sk.field_foes():
		f.hp = 0
	s._skirmish._end_turn_now()
	assert_false(s._top._flash.has("fractures"), "nothing earned until the fight is back")
	s._on_skirmish_back()
	assert_eq(b.fractures, 1, "the fight earned the first Fracture")
	assert_true(s._top._flash.has("fractures"), "the top bar's gauge flashes it")
	assert_true(b.is_sealed(), "the seal holds until the last")
	s.free()


## A pack's whole way shows while it is tapped, and no other's: not a hunter's while the machine
## it comes for is in hand (Ryan, 10 November: "When a machine is selected, don't need to see the
## whole hunter path to them").
func test_a_tapped_pack_alone_shows_its_whole_way() -> void:
	var s := _screen()
	var b := s.battle
	var packs := b.field.packs().filter(func(p: Unit) -> bool: return not p.is_boss)
	var sq: Unit = packs[0]
	var other: Unit = packs[1] if packs.size() > 1 else null
	var m: Unit = b.mechs()[0]
	s._refresh()
	s._on_hex_tapped(sq.pos)
	var w: Battlefield.Walk = s._map.walks[sq.id]
	assert_true(s._map.shows_whole_way(sq, w), "the tapped pack's way")
	if other != null:
		assert_false(s._map.shows_whole_way(other, s._map.walks[other.id]), "and no other's")
	sq.behaviour = "hunt"
	sq.prey = m.id
	s._refresh()
	s._on_hex_tapped(m.pos)
	assert_eq(s._map.selected, m, "the hunted machine in hand")
	assert_false(s._map.shows_whole_way(sq, s._map.walks[sq.id]), "its hunter's whole way stays put away")
	s.free()


## The boss stands far larger than a pack on the map (Ryan, 9 November: "enemy bosses need bigger
## map sprites ... very big and ominous").
func test_the_boss_draws_far_larger_than_a_pack() -> void:
	var s := _screen()
	var tex := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	var boss_size := BattleMapView.sprite_size(s.battle.boss, tex)
	var pack_size := BattleMapView.sprite_size(s.battle.field.packs()[0], tex)
	assert_eq(boss_size.y, BattleMapView.BOSS_SPRITE_H, "the boss at its height")
	assert_true(boss_size.y >= pack_size.y * 2.5, "far larger than a pack's")
	s.free()


func test_a_drag_onto_a_pack_orders_the_machine_into_range() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	sq.behaviour = "push"
	var spot := Vector2i(-99, -99)
	for h in b.field.map.all_hexes():
		if Hex.distance(h, m.pos) == 3 and b.field.can_stand(sq, h):
			spot = h
			break
	sq.pos = spot
	sq.movespeed = 0
	s._refresh()
	s._on_route_drag_started(m)
	s._on_route_drag_to(sq.pos)
	assert_eq(s._drag_target, sq, "the finger is on the pack")
	assert_true((s._map.attack.get("committed", []) as Array).has(m), "the map shows the fight it would join")
	s._on_route_drag_ended(true)
	assert_eq(b.order_of(m), sq, "letting go orders it onto the pack")
	assert_true(b.in_range_from(m, m.pos, sq), "having moved into range")
	s.free()


## The carry's block on the map (the Swallowtail's, Ryan, 21 October): a route drawn to a stop
## where a rider cannot land shows the riders' landing hexes and the one that fails, and letting
## go there moves nothing; with room, the block lands where it rode.
func test_a_carriers_route_marks_a_stop_with_no_room_and_lets_go_only_where_the_block_fits() -> void:
	var s := _screen()
	var b := s.battle
	var carrier: Unit = b.mechs()[0]
	var rider: Unit = b.mechs()[1]
	var third: Unit = b.mechs()[2]
	carrier.grant_passive({"id": "deck", "name": "Deck", "description": "", "effects": [{"trigger": "static", "effect": "carry"}]})
	var line := _open_line(b, [carrier, rider, third])
	assert_false(line.is_empty(), "a line of four open hexes")
	carrier.pos = line[0]
	rider.pos = line[1]
	third.pos = line[3]   # where the rider would land if the carrier stopped at the third hex
	s._refresh()
	s._on_route_drag_started(carrier)
	s._on_route_drag_to(line[2])
	assert_eq(s._map.draft, [line[1], line[2]], "the route over the rider")
	assert_eq(s._map.draft_land.get("bad", []), [line[3]] as Array[Vector2i], "the map marks the landing that fails")
	s._on_route_drag_ended(true)
	assert_eq([carrier.pos, rider.pos], [line[0], line[1]], "letting go there moves nothing")
	assert_true(s._map.draft_land.is_empty(), "and the mark goes with the route")
	third.pos = Vector2i(-50, -50)
	s._refresh()
	s._on_route_drag_started(carrier)
	s._on_route_drag_to(line[2])
	assert_true((s._map.draft_land.get("bad", []) as Array).is_empty(), "with room, nothing marked")
	s._on_route_drag_ended(true)
	assert_eq([carrier.pos, rider.pos], [line[2], line[3]], "the block lands where it rode")
	s.free()


## Four hexes in a line, open ground for the machines given (the first stands on the first and
## the third and crosses the second; the second on the second and the fourth), away from every
## other unit; empty when the map has none.
func _open_line(b: Battle, ours: Array) -> Array:
	var carrier: Unit = ours[0]
	var rider: Unit = ours[1]
	for c in b.field.map.all_hexes():
		for d in Hex.DIRECTIONS:
			var line: Array = [c, c + d, c + d * 2, c + d * 3]
			var ok := true
			for k in range(4):
				var h: Vector2i = line[k]
				if not b.field.map.has(h) or b.field.map.is_structure(h):
					ok = false
					break
				var o := b.field.unit_at(h)
				if o != null and not ours.has(o):
					ok = false
					break
				if k <= 2 and BattleMap.step_cost(b.field.map.terrain[h], carrier.traits) != BattleMap.STEP:
					ok = false
					break
				if (k == 1 or k == 3) and not BattleMap.passable(b.field.map.terrain[h], rider.traits):
					ok = false
					break
				for n in Hex.neighbors(h):
					var near := b.field.unit_at(n)
					if near != null and not ours.has(near):
						ok = false
			if ok:
				return line
	return []


func test_a_massive_foe_takes_both_its_columns_cells_in_a_formation() -> void:
	var db := ContentDB.load_default()
	var big := ""
	for fid in db.foes.keys():
		if FormationBox.is_massive(str(fid)):
			big = str(fid)
			break
	assert_false(big.is_empty(), "content has a massive foe")
	var cells := [big, "", "", "", "", "", "", ""]
	assert_true(FormationBox.covered(cells, 4), "its column's back cell is its own")
	assert_false(FormationBox.covered(cells, 5), "the next column's is not")
	var r := Rect2(0, 0, 300, 200)
	var span := FormationBox.cell_span(cells, 0, func(k: int) -> Rect2: return EntryReadout.formation_cell(r, k))
	assert_eq(span, EntryReadout.formation_cell(r, 0).merge(EntryReadout.formation_cell(r, 4)), "its picture over both ranks")


func test_a_packs_chevrons_hold_its_pictures_corner_at_every_zoom() -> void:
	var s := _screen()
	var sq: Unit = s.battle.field.packs()[0]
	var tex := BattleMapView.foe_picture(sq)
	for z in [1.0, 0.5, 2.0]:
		s._map.zoom = z
		var d: Rect2 = s._map._drawing_rect(sq, tex)
		var corner: Vector2 = s._map.to_screen(Vector2(d.end.x, d.position.y))
		var pips := Hud.threat_pips(null, s._map.pips_corner(sq, tex), sq.squad, BattleMapView.PIP_R, Color.BLACK, sq.is_elite())
		assert_true(absf(pips.get_center().x - corner.x) < 0.01, "centred on the picture's top right at zoom %s" % z)
		assert_true(pips.end.y < corner.y, "and over it")
	s.free()


func test_a_pack_tapped_with_nothing_in_hand_shows_its_fight() -> void:
	var s := _screen()
	var sq: Unit = s.battle.field.packs()[0]
	s._on_hex_tapped(sq.pos)
	assert_true(s.battle.orders.is_empty(), "nothing ordered")
	assert_false(s._map.attack.is_empty(), "its fight shows: who joins, where a machine must stand")
	assert_true(s._map.contact_hexes().is_empty(), "but no engage pulse on a pack only looked at")
	assert_true(s._details.visible, "and its readout")
	s._on_hex_tapped(s.battle.map.rift)
	assert_true(s._map.attack.is_empty(), "a tap elsewhere puts it away")
	s.free()


## What a pack comes for is the thing it attacks (Ryan, 10 November: "The "target" hexes for
## pushers and hunters should be the thing they're attacking. So an actual wall segment, and the
## actual machine"): a hunter's is the machine it hunts, where the map shows it; a pusher's is a
## hex of the wall or the gate beside where its way ends. And a landing that attacks says so: a
## walk that ends with a strike or a catch (attacks_on_landing), no other.
func test_a_packs_target_is_the_thing_it_attacks() -> void:
	var s := _screen()
	var b := s.battle
	var packs: Array = b.field.packs().filter(func(u: Unit) -> bool: return not u.is_boss)
	for p in packs:
		p.behaviour = "push"
	var hunter: Unit = packs[0]
	var pusher: Unit = packs[1]
	var m: Unit = b.mechs()[0]
	hunter.behaviour = "hunt"
	hunter.prey = m.id
	s._refresh()
	var hw: Battlefield.Walk = s._map.walks[hunter.id]
	assert_eq(s._map.target_hex(hunter, hw), m.pos, "the hunter's target is the machine it comes for")
	var pw: Battlefield.Walk = s._map.walks[pusher.id]
	var wall: Vector2i = s._map.target_hex(pusher, pw)
	assert_true(wall != BattleMapView.NO_TARGET, "the pusher has a target")
	assert_true(b.field.map.is_structure(wall), "a hex of the wall or the gate, the thing it strikes")
	var from: Vector2i = pw.route[pw.route.size() - 1] if not pw.route.is_empty() else pw.end
	assert_eq(Hex.distance(wall, from), 1, "beside where its way ends")
	assert_true(b.boss != null, "the battle has its boss")
	var bw: Battlefield.Walk = s._map.walks.get(b.boss.id, Battlefield.Walk.new())
	assert_eq(s._map.target_hex(b.boss, bw), BattleMapView.NO_TARGET, "the boss holds the rift and attacks nothing on the map: a tap on it marks no hex (Ryan, 4 December)")
	assert_false(BattleMapView.attacks_on_landing(pw) and not pw.strikes, "a landing warns only when it attacks")
	var struck := Battlefield.Walk.new()
	struck.strikes = true
	var caught := Battlefield.Walk.new()
	caught.catches = m.id
	assert_true(BattleMapView.attacks_on_landing(struck), "a strike from the landing hex is an attack")
	assert_true(BattleMapView.attacks_on_landing(caught), "a catch from it too")
	assert_false(BattleMapView.attacks_on_landing(Battlefield.Walk.new()), "a plain walk is none")
	s.free()


## A machine's order can be given again (Ryan, 10 November: "If I order a unit to move or engage,
## I should be able to re-order them by tapping on them again. Tapping on them when they are
## selected should cancel the order"; "When I tap a unit to cancel its order, it should
## deselect"; "The undo grows infinitely when I take back a move"): in hand it shows its reach
## from where it started; a new move replaces the planned one, one step on the undo where there
## was one; a tap on it takes its order back, lets it go and takes its step off the undo; and
## another machine's step given since keeps its own, forgetting the plan taken back.
## The packs lit for an order are the ones the engine lets the machine be ordered onto now (the
## audit of 1 December: the light asked the reach alone): a caught machine its catch's hunters
## alone, any other machine every pack its reach touches while the catch waits (Ryan, 19 December,
## from play: the others could "not engage anything other than the reaper"), and never a sealed
## boss, however near.
func test_the_engage_light_falls_on_the_packs_the_engine_lets_it_fight() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var helper: Unit = b.mechs()[1]
	var hunter: Unit = b.field.packs()[0]
	var other: Unit = b.field.packs()[1]
	_engage(b, hunter, m)
	_engage(b, other, m)
	assert_true(b.can_order(m, other), "both beside it, both fightable with no catch waiting")
	var lit := BattleMapView.engage_candidates(b.field, m, {}, b.can_order)
	assert_true(lit.has(hunter) and lit.has(other), "both lit")
	hunter.behaviour = "hunt"
	hunter.prey = m.id
	b._new_turn()
	assert_false(b.forced.is_empty(), "the catch waits")
	lit = BattleMapView.engage_candidates(b.field, m, {}, b.can_order)
	assert_eq(lit, [hunter], "the caught machine's hunter alone is lit while the catch waits")
	assert_eq(BattleMapView.engage_candidates(b.field, m, {}, Callable()).size(), 2, "with no engine to ask, the reach alone lights")
	_engage(b, other, helper)
	lit = BattleMapView.engage_candidates(b.field, helper, {}, b.can_order)
	assert_true(lit.has(other), "another machine's light falls on another pack while the catch waits")
	b.forced = []
	_engage(b, b.boss, m)
	b.boss.sealed = true
	lit = BattleMapView.engage_candidates(b.field, m, {}, b.can_order)
	assert_false(lit.has(b.boss), "a sealed boss beside it is never lit")
	b.boss.sealed = false
	lit = BattleMapView.engage_candidates(b.field, m, {}, b.can_order)
	assert_true(lit.has(b.boss), "and lit once the seal breaks")
	s._select(m)
	assert_true(s._map.may_fight.is_valid(), "the screen hands the map the engine's rule")


## A finger's tap that puts the readout away is the readout's alone: it lies over the board's LOG, and
## Godot gives a tap twice, as the mouse and then as a touch.
func live_test_a_tap_that_puts_the_readout_away_presses_nothing_under_it() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s := _screen()
	vp.add_child(s)
	s._on_hex_tapped(s.battle.field.packs()[0].pos)
	assert_true(s._details.visible, "a pack's readout up")
	var log_btn: HudButton = null
	for b in s.find_children("*", "HudButton", true, false):
		if (b as HudButton).text == "LOG":
			log_btn = b
	var at := log_btn.get_global_rect().get_center()
	assert_true(s._details.get_global_rect().has_point(at), "over the board's LOG")
	_tap(vp, at)
	assert_false(s._details.visible, "a tap puts it away")
	assert_false(s._log.visible, "and opens no log")
	_tap(vp, at)
	assert_true(s._log.visible, "the next one does")
	vp.free()


## A finger on a keyword of the docked readout opens its tip and leaves the readout up: the tap is the
## word's, both halves of it, never the panel's to shut on.
func live_test_a_finger_on_a_word_of_the_docked_readout_opens_its_tip() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	var s := _screen()
	vp.add_child(s)
	var words := 0
	var seen := {}
	for h in s.battle.map.terrain:
		var ground: String = s.battle.map.ground_id(h)
		if seen.has(ground) or s.battle.field.unit_at(h) != null:
			continue
		seen[ground] = true
		s._select(null)
		s._on_hex_tapped(h)
		_lay_out(vp)
		if not s._details.visible or s._details_entry._hits.is_empty():
			continue
		words += 1
		_tap(vp, s._details_entry.get_global_transform() * (s._details_entry._hits[0]["rect"] as Rect2).get_center())
		assert_true(KeywordTip.current() != null, "%s: its word's tip opens" % ground)
		assert_true(s._details.visible, "%s: over the readout, which stays" % ground)
		KeywordTip.close_open()
	assert_true(words > 0, "a ground whose readout carries a word")
	vp.free()


## A finger on a formation's Sprite opens its codex and leaves it open: the touch that follows the
## press it opened on lands on nothing of the codex's.
func live_test_a_finger_on_a_formations_sprite_opens_its_codex() -> void:
	for tall in [1280, 1616]:
		var vp := SubViewport.new()
		vp.size = Vector2i(720, tall)
		(Engine.get_main_loop() as SceneTree).root.add_child(vp)
		var s := _screen()
		vp.add_child(s)
		var pack: Unit = s.battle.field.packs()[0]
		s._formation.open("A PACK", "", FormationBox.cells_of(pack, s.battle.columns))
		_lay_out(vp)
		var held := 0
		for i in range(8):
			var fid := str(s._formation._grid.cells[i])
			if fid.is_empty():
				continue
			held += 1
			_tap(vp, s._formation._grid.get_global_transform() * s._formation._grid.cell_rect(i).get_center())
			assert_true(s._codex.is_open(), "cell %d's codex stays open at %d" % [i, tall])
			s._codex._go_back()
			_lay_out(vp)
			assert_true(s._formation.visible, "and BACK shows the formation again")
		assert_true(held > 0, "a pack to look at")
		# Wherever on its plate: a short entry's own BACK stands under the foot of a front cell.
		for fid in s.battle.db.foes:
			if str(s.battle.db.foes[fid].get("status", "")) == "planned":
				continue
			for foot in [Vector2(6.0, -6.0), Vector2(-6.0, -6.0)]:
				s._formation.open("A PACK", "SUBTITLE", [str(fid)])
				_lay_out(vp)
				var cell := FormationBox.cell_span(s._formation._grid.cells, 0, s._formation._grid.cell_rect)
				_tap(vp, s._formation._grid.get_global_transform() * (Vector2(cell.position.x if foot.x > 0.0 else cell.end.x, cell.end.y) + foot))
				assert_true(s._codex.is_open() and not s._formation.visible, "%s: its codex stays open at %d, tapped at a corner" % [fid, tall])
				_lay_out(vp)   # the plate where this entry leaves it, as the next tap finds it
				s._codex.close()
				s._formation.visible = false
		vp.free()


## Dismissing the readout clears the pack looked at with its hex, so the map draws its fight marks
## no longer (the battle screen audit, Bug 4: the pack was kept in a variable of its own, cleared
## apart from the hex, and the marks stayed after the panel was gone).
func test_dismissing_the_readout_clears_the_pack_looked_at_and_its_fight() -> void:
	var s := _screen()
	var b := s.battle
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, b.mechs()[0])
	s._on_hex_tapped(sq.pos)
	assert_eq(s._inspected_pack(), sq, "the pack looked at is the one on the inspected hex")
	assert_false(s._fight_preview().is_empty(), "its fight is shown")
	assert_true(s._details.visible, "in the readout")
	s._dismiss_readout()
	assert_false(s._details.visible, "dismissed")
	assert_true(s._inspected_pack() == null, "nothing looked at")
	assert_true(s._fight_preview().is_empty(), "and no fight shown")
	s.free()


## A refused order flashes what stopped it over the pack tapped, and the readout writes no notice
## (Ryan, 2 December: "Red text, with a red box around it but no background, so it's fairly subtle,
## that flashes briefly above the invalid selection"; "It's not the panels job to give error
## feedback, it shows information"): out of reach, and a caught machine refused a pack other than
## its hunter, while another machine is ordered onto that pack behind the catch.
func test_a_refused_order_flashes_over_the_pack_and_writes_no_notice() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var far: Unit = null
	for sq in b.field.packs():
		if Hex.distance(sq.pos, m.pos) > m.attack_range + m.movespeed + 3:
			far = sq
	assert_true(far != null, "a pack out of its reach")
	s._select(m)
	s._order_attack(m, far, [])
	assert_eq(s._map._flashes.size(), 1, "one flash")
	assert_eq(str(s._map._flashes[0]["text"]), Templates.say("map.refuse_reach", {"n": m.attack_range}), "its words say out of reach and the range")
	assert_eq(s._map._flashes[0]["hex"], far.pos, "over the pack tapped")
	assert_false(s._details.visible, "the readout shows no notice")
	assert_true(s._map.selected == null, "and the plan in hand is let go (22 November)")
	var hunter: Unit = b.field.packs()[0]
	var other: Unit = b.field.packs()[1]
	var m2: Unit = b.mechs()[1]
	_engage(b, hunter, m)
	_engage(b, other, m2)
	hunter.behaviour = "hunt"
	hunter.prey = m.id
	b._new_turn()
	assert_false(b.forced.is_empty(), "a catch waits")
	s._order_attack(m2, other, [])
	assert_eq(b.order_of(m2), other, "another machine is ordered onto another pack behind the catch")
	assert_eq(s._map._flashes.size(), 1, "with no flash")
	s._order_attack(m, other, [])
	assert_eq(s._map._flashes.size(), 2, "the caught machine's order flashes")
	assert_eq(str(s._map._flashes[1]["text"]), Templates.say("map.refuse_catch"), "the hunter's fight comes first")
	assert_false(s._details.visible, "and no notice")
	# The threat as chevrons pointing down, stacked as a rank's are (Ryan, 4 December: "Use the
	# chevrons for threat pips, but inverted (Vs)"), an elite's one chevron of its own in place of
	# the four ("Elites should have their own like large, slightly different chevron, instead of 4
	# stacked").
	var v := Hud.pip_outline(Hud.CHEVRON, Vector2(10.0, 10.0), 4.0)
	var point := v[0]
	for p in v:
		if p.y > point.y:
			point = p
	assert_eq(point.x, 10.0, "a chevron's point is its middle")
	assert_true(point.y > 10.0, "and points down: a V")
	var stack := Hud.threat_pips(null, Vector2(100.0, 50.0), 3, 7.0, Color.BLACK)
	assert_eq(stack.end, Vector2(100.0, 50.0), "the chevrons hang from their bottom right")
	assert_true(stack.size.y > stack.size.x, "and stack, as a rank's do")
	var four := Hud.threat_pips(null, Vector2(100.0, 50.0), 4, 7.0, Color.BLACK)
	assert_true(four.size.y > stack.size.y, "four stand taller than three")
	var elite := Hud.threat_pips(null, Vector2(100.0, 50.0), 4, 7.0, Color.BLACK, true)
	assert_eq(elite.end, Vector2(100.0, 50.0), "an elite's hangs as theirs do")
	assert_true(elite.size.x > four.size.x and elite.size.y < four.size.y, "one chevron larger than a pack's, in place of the four stacked")
	assert_eq(Hud.ELITE_GEM.size(), 4, "a gem in its notch: one mark, never a count")
	var lone := Unit.new()
	assert_false(lone.is_elite(), "a pack of no composition is no elite")
	lone.composition_size = "elite"
	assert_true(lone.is_elite(), "an elite is a composition of the elite size")
	s.free()


## A wreck is selectable as a cache is (Ryan, 2 December: "like how a cache is, where it still
## describes the hex"): a tap on its hex lights it and reads the machine it was, that it holds the
## hex, then the ground.
func test_a_tap_on_a_wreck_describes_it_and_the_ground() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[2]
	var h := m.pos
	b.field.units.erase(m)
	b.field.wrecks.append(m)
	s._on_hex_tapped(h)
	var lines: Array = s._details_entry.lines
	assert_eq(str(lines[0]["text"]), m.display_name.to_upper(), "the machine it was")
	assert_eq(str(lines[0]["type"]), Templates.say("map.wreck"), "as a wreck")
	assert_eq(EntryReadout.line_text(lines[1]), Templates.say("map.wreck_holds"), "it holds the hex")
	assert_true(lines.size() > 2, "then the ground's lines")
	assert_eq(s._map.inspected, h, "the hex lit")
	s.free()


## The top bar's gauges ease to their numbers with a highlight while they move (Ryan, 2 December:
## "The rupture and rift meters also need to have animated increases with highlights when they
## rise"), and the gate's bar stands through the round until each strike is shown, falling by that
## hit as it is ("the wall HP bar at the top flashes or something to show the damage being taken").
func test_the_gauges_ease_and_the_gate_falls_as_each_strike_is_shown() -> void:
	var s := _screen()
	var b := s.battle
	var top: TopBar = s._top
	top._process(0.0)
	var before := b.field.gate_hp
	assert_eq(top.shown("gate"), float(before), "first sight: the bar reads the battle, no animation")
	top.hold()
	b.field.gate_hp -= 7   # the engine's turn resolves a strike
	top._process(0.1)
	assert_eq(top.shown("gate"), float(before), "held: the bar stands until the strike is shown")
	top.strike(7)
	assert_true(top._flash.has("gate"), "the gauge flashes with the strike")
	top._process(0.1)
	var mid := top.shown("gate")
	assert_true(mid < float(before) and mid > float(before - 7), "it eases down (%0.2f)" % mid)
	assert_true(top.rising("gate"), "lit while it moves")
	for i in range(40):
		top._process(0.1)
	assert_eq(top.shown("gate"), float(before - 7), "and arrives at what the strike took")
	assert_false(top.rising("gate"), "the highlight gone once it has settled")
	top.release()
	b.field.rift_pressure += 1
	top._process(0.05)
	var p := top.shown("pressure")
	assert_true(p > float(b.field.rift_pressure - 1) and p < float(b.field.rift_pressure), "a rise eases up (%0.2f)" % p)
	assert_true(top.rising("pressure"), "with its highlight")
	# The strikes the round shows: each pack whose walk strikes, its hit and the wall hex nearest it.
	var sq: Unit = b.field.packs()[0]
	var apron := Hex.offset_to_axial(Hex.axial_to_offset(b.field.map.gate).x, b.field.apron_row())
	var w := Battlefield.Walk.new()
	w.end = apron
	w.strikes = true
	var quiet := Battlefield.Walk.new()
	quiet.end = b.field.packs()[1].pos
	var strikes := b.field.strikes_of({sq.id: w, b.field.packs()[1].id: quiet})
	assert_eq(strikes.size(), 1, "the striker alone")
	assert_eq(int(strikes[0]["id"]), sq.id, "by id")
	assert_eq(int(strikes[0]["hit"]), Battlefield.strike_of(sq), "its hit as the engine deals it")
	assert_true((b.field.map.gate_hexes + b.field.map.wall_hexes).has(strikes[0]["at"]), "on a wall hex")
	assert_true(Hex.distance(strikes[0]["at"], apron) <= 1, "the one nearest where it stands")
	# A strike shown on the map bursts on its hex and tells the screen, whose gauge falls by it.
	top.hold()
	var held := top._held_gate
	s._map._show_strike(strikes[0])
	assert_eq(s._map._strike_marks.size(), 1, "the burst on the wall hex")
	assert_eq(s._map._strike_marks[0]["at"], strikes[0]["at"], "where it hit")
	assert_eq(top._held_gate, held - int(strikes[0]["hit"]), "the gauge falls by the hit shown")
	assert_eq(s._strikes_shown, 1, "the screen counted it")
	s.free()


## A team wipe ends the battle on its loss display, and the city falls with it (economy_pass.md:
## "A squad wiped or a gate at nothing fells the city and banks nothing"): no strike on the gate.
func test_a_wipe_shows_the_loss_display_and_the_city_falling() -> void:
	var s := _screen()
	var b := s.battle
	var f := b.field
	var gate := f.gate_hp
	for u in b.mechs().duplicate():
		f.units.erase(u)
	b._check_outcome()
	assert_eq(b.outcome, Battle.Outcome.WRECKED, "a wipe")
	s._show_outcome()
	assert_true(s._outcome.visible, "the loss display")
	assert_eq(s._outcome.text.text, Templates.say("hud.outcome_wrecked"), "the city falls in its words")
	assert_eq(f.gate_hp, gate, "the battle's own gate is untouched")
	s.free()


## The readout carries a picture of what it is about at its right, the lines beside it narrowed to
## clear it (Ryan, 2 December: "could we put an image of the selected hex, small, an approximation
## or generic representation even, in the info panel?"; 4 December: "The hex preview in the info
## panel can be much bigger"): the hex, its ground in the map's colour, a wreck's machine dimmed,
## a cache's token and its tier's chest as the map stands them; a Frame's turning model where the
## 3D draws, its hex where it does not; a pack's formation in the map's tokens in the hex's place
## ("to the right, we can show a preview of the formation, using the map sprites").
func test_the_readout_carries_a_picture_at_its_right() -> void:
	var s := _screen()
	var b := s.battle
	var f := b.field
	var e := s._details_entry
	var mech: Unit = b.mechs()[0]
	s._read_unit(mech)
	var line: Dictionary = e.lines[0]
	assert_eq(str(line["style"]), "title", "the title carries it")
	assert_true(line.has("hex"), "a hex on it")
	assert_true((line["hex"]["tile"] as Dictionary).is_empty(), "headless, no still of the map's pixels (BattleMapView.tile_still) to show")
	assert_eq(line["hex"]["ground"], BattleMapView.TERRAIN[int(f.map.terrain[mech.pos])], "so the ground in the map's colour")
	assert_eq(line["hex"]["picture"], s._map.portrait_of(mech), "the machine's picture on it")
	# A Frame's picture is its model turning as the codex's turns (Ryan, 4 December: "can we show the
	# rotating model from the codex?"); headless the machines draw flat, so the hex stands in for it.
	assert_true(MechView3D.look_setting().is_empty(), "the tests draw no 3D")
	assert_false(line.has("model"), "so no model on it here")
	var model := {"key": "1|x", "chassis": mech.chassis_id}
	assert_eq(EntryReadout.picture_size({"model": model}), Vector2(EntryReadout.MODEL_FRAME), "where it draws, the model at its frame's size")
	assert_eq(e._pictures.size(), 1, "laid out once")
	var pic: Rect2 = e._pictures[0]["rect"]
	assert_eq(pic.size, Vector2(EntryReadout.HEX_SWATCH, EntryReadout.HEX_SWATCH), "at the hex's size")
	assert_true(EntryReadout.HEX_SWATCH >= 3.0 * 44.0, "much bigger than the swatch of 44 it was")
	assert_eq(pic.end.x, e.size.x, "at the readout's right")
	assert_true(e.size.y >= pic.end.y, "the readout at least as tall as its picture")
	for w in e._words:
		if float(w["top"]) < pic.end.y:
			assert_true((w["at"] as Vector2).x + float(w["w"]) <= pic.position.x, "a word beside it clears it (%s)" % str(w["text"]))
	for bar in e._bars:
		assert_true((bar["rect"] as Rect2).end.x <= pic.position.x, "and the gauge")
	var sq: Unit = f.packs()[0]
	s._on_hex_tapped(sq.pos)
	line = e.lines[0]
	assert_false(line.has("hex"), "a pack carries its formation in the hex's place")
	assert_eq(line["formation"], FormationBox.cells_of(sq, b.columns), "the grid its double-tap opens")
	assert_eq((e._pictures[0]["rect"] as Rect2).size, EntryReadout.picture_size(line), "at the formation's size")
	assert_eq(EntryReadout.formation_cell(Rect2(), 0).position.y, EntryReadout.FORM_CELL + EntryReadout.FORM_RANK_GAP, "the front rank under the back, as the formation box stands them")
	assert_eq(EntryReadout.fit(Vector2(16, 16), EntryReadout.FORM_CELL - 6.0), Vector2(48, 48), "a token at three times its pixels")
	var m: Unit = b.mechs()[2]
	var h := m.pos
	f.units.erase(m)
	f.wrecks.append(m)
	s._on_hex_tapped(h)
	assert_true(bool(s._details_entry.lines[0]["hex"]["dim"]), "a wreck's picture dimmed")
	var cache: Dictionary = f.caches[0] if not f.caches.is_empty() else {}
	if not cache.is_empty() and f.unit_at(cache["pos"]) == null:
		s._on_hex_tapped(cache["pos"])
		assert_eq(int(s._details_entry.lines[0]["hex"]["chest"]), int(cache["tier"]), "a cache's chest")
		assert_eq(s._details_entry.lines[0]["hex"]["picture"], Sprites.map_cache(str(cache["kind"])), "under it the token the map stands for it (Ryan, 4 December: \"the exact model/sprite on the hex as it looks on the map\")")
	s.free()


## The board counts the packs and nothing of what they hold (Ryan, 2 December, of the HOSTILES
## total and the inspected pack's segments: "Both go"): a pack's formation says it.
func test_the_board_counts_packs_and_no_hostiles() -> void:
	var s := _screen()
	var line: String = s._board._field_lines()[0][0]
	assert_eq(line, "PACKS %02d" % s.battle.field.packs().size(), "the packs' count alone")
	assert_false(line.contains("HOSTILES"), "no total of foes")


## The board prints a pack's name whole (Ryan, 19 December: "Don't drop the The, just extend the
## area so that it can print a whole formation name"), sized from content: every Frame's name fits
## its column, and the widest rows a machine can show end inside the board with the longest pack's
## name in both places, an order onto it and the hunter's line.
func test_the_board_prints_the_longest_names_whole() -> void:
	var s := _screen()
	var db := ContentDB.load_default()
	var mono := Hud.mono()
	var wide := func(t: String) -> float: return mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	for id in db.chassis.keys():
		if db.chassis_runnable(str(id)):
			var frame := str(db.chassis[id]["name"]).to_upper()
			assert_true(wide.call(frame) <= OrdersBoard.NAME_W, "%s fits the Frames' column" % frame)
	# A pack goes by its lead's name, a boss by its own or the party's.
	var longest := Templates.say("unit.party").to_upper()
	for id in db.foes.keys():
		var f: Dictionary = db.foes[id]
		if not f.has("name") or str(f.get("status", "")) == "planned":
			continue
		var named := Templates.say("unit.pack", {"name": str(f["name"])}).to_upper()
		if wide.call(named) > wide.call(longest):
			longest = named
	var right: float = s._board.size.x - 10.0
	var fights := 4   # a fight a machine, four at most, the badge's widest number
	var rows := [
		{"order": Templates.say("hud.ordered", {"pack": longest}), "fight": fights, "meets": Templates.say("hud.hunted_by", {"hunter": longest})},
		{"order": Templates.say("hud.caught_row"), "fight": fights, "meets": Templates.say("hud.caught_by_more", {"hunter": longest, "n": 3})},
		{"order": Templates.say("hud.one_more"), "fight": 0, "meets": Templates.say("hud.hunted_by", {"hunter": longest})},
	]
	for r in rows:
		var at := OrdersBoard.row_layout(mono, r)
		assert_true(float(at["end"]) <= right, "%s | %s ends inside the board (%d of %d)" % [r["order"], r["meets"], int(at["end"]), int(right)])
		assert_true(float(at["meets"]) > float(at["order"]) + wide.call(str(r["order"])), "and the hunter's line starts past the order")
	s.free()


## A hunter's catch is fought first, and another machine may be ordered onto another pack while it
## waits, that fight opening after the catch (Ryan, 19 December, from play: "Petrel is caught by
## reaper. Clydesdale and echidna are able to move, but not engage anything other than the reaper").
func test_a_hunters_catch_is_fought_first() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var helper: Unit = b.mechs()[1]
	var hunter: Unit = b.field.packs()[0]
	var other: Unit = b.field.packs()[1]
	_engage(b, hunter, m)
	_engage(b, other, helper)
	hunter.behaviour = "hunt"
	hunter.prey = m.id
	b._new_turn()
	s._after_turn()
	assert_eq(s._resolve_btn.text, "ENGAGE", "the button reads ENGAGE with nobody ordered")
	assert_true(s._board._rows().any(func(r: Dictionary) -> bool: return r["order"] == "CAUGHT"), "the board says so")
	assert_false(s._map.attack.is_empty(), "the catch's fight shows")
	# The catch reads as the caught machine's attack order (Ryan, 2 November: "when caught, the
	# unit should show the attack order on the enemy that caught it for clarity").
	assert_true(s._map.order_pairs().has([m, hunter]), "the map draws its order onto the hunter")
	var row: Dictionary = {}
	for r in s._board._rows():
		if r["unit"] == m:
			row = r
	assert_eq(str(row.get("order", "")), "CAUGHT", "the board says it is caught")
	assert_eq(str(row.get("meets", "")), "> " + hunter.display_name.to_upper(), "and names its fight as an order does, in HUNTED BY's place, by the pack's whole name")
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(hunter.pos)
	assert_eq(b.order_of(m), hunter, "ordered onto its hunter as well")
	assert_eq(s._map.order_pairs().filter(func(p: Array) -> bool: return p[0] == m).size(), 1, "it is still the one line")
	s._on_hex_tapped(hunter.pos)   # executed
	s._on_hex_tapped(helper.pos)
	s._on_hex_tapped(other.pos)
	assert_eq(b.order_of(helper), other, "another machine is ordered onto another pack while the catch waits")
	s._on_hex_tapped(other.pos)   # executed
	assert_true(s._map.selected == null, "and let go")
	s._on_end_turn()
	assert_eq(b.field.phase, 0, "the turn does not end before the catch")
	assert_eq(s._resolve_btn.text, "ENGAGE 1 OF 2", "the catch and the fight behind it")
	s._on_main_button()
	assert_true(s._skirmish != null, "ENGAGE opens the catch")
	assert_true(s._skirmish.sk.packs.has(hunter) and not s._skirmish.sk.packs.has(other), "the catch first")
	for f in s._skirmish.sk.field_foes():
		f.hp = 0
	s._skirmish._end_turn_now()
	s._on_skirmish_back()
	assert_true(b.forced.is_empty(), "fought")
	assert_eq(b.order_of(helper), other, "the order behind it stands")
	assert_eq(s._resolve_btn.text, "ENGAGE", "and its fight is next")
	s._on_main_button()
	assert_true(s._skirmish != null and s._skirmish.sk.packs.has(other), "ENGAGE opens it")
	for f in s._skirmish.sk.field_foes():
		f.hp = 0
	s._skirmish._end_turn_now()
	s._on_skirmish_back()
	assert_eq(s._resolve_btn.text, "END TURN", "the turn may end")
	s.free()


## The boss's fight plays the family's theme when there is one (Ryan, 25 September).
func test_the_boss_fight_plays_its_theme() -> void:
	var s := _screen()
	var b := s.battle
	b.rupture()   # the seal broken: the boss can be fought
	_engage(b, b.boss, b.mechs()[0])
	s._refresh()
	s._on_hex_tapped(b.mechs()[0].pos)
	s._on_hex_tapped(b.boss.pos)
	s._on_hex_tapped(b.boss.pos)
	s._on_main_button()
	assert_true(b.boss_fight, "the boss's fight")
	assert_true(s._skirmish != null, "it opens")
	assert_true(s._board._title().begins_with("FIGHT"), "the board says so")
	assert_eq(s._skirmish.sk.mechs.size(), b.mechs().size(), "with every machine in it")
	var want := Sound.boss_set(b.faction)
	assert_eq(s._skirmish.music_set, want if not want.is_empty() else "skirmish", "the fight plays the family's theme, or the battle's pair on its battle half without one")
	s._on_skirmish_back()
	assert_false(b.boss_fight, "the flag drops on the way back")
	s.free()


## Every pack and machine past the view's edge gets a tag at the edge it lies past, in either
## view (the long wall brief 7.1: a wall longer than a screen), inside the view and never
## overlapping another.
func test_offscreen_packs_get_edge_tags() -> void:
	var s := _screen()
	var tags: Array = s._map.offscreen_tags()
	var hidden := 0
	var m := BattleMapView.HEX_SIZE * 0.3
	var view: Rect2 = Rect2(Vector2.ZERO, s._map.size).grow(m)
	var things: Array = s.battle.field.packs() + s.battle.field.mechs()
	for thing in things:
		var c: Vector2 = s._map.to_screen(s._map.center(thing.pos))   # center is map space; tags are judged on screen
		if not view.has_point(c):
			hidden += 1
	assert_true(hidden >= 1, "a long wall leaves packs off screen at the gate's end")
	assert_eq(tags.size(), hidden, "one tag for each thing off screen")
	for t in tags:
		var rect: Rect2 = t[0]
		assert_true(["top", "bottom", "left", "right"].has(str(t[2])), "a tag names its edge")
		assert_true(Rect2(Vector2.ZERO, s._map.size).encloses(rect), "tag inside the view")
	for i in range(tags.size()):
		for j in range(i + 1, tags.size()):
			assert_false((tags[i][0] as Rect2).intersects(tags[j][0] as Rect2), "tags do not overlap")
	var sq: Unit = s.battle.field.packs()[0]
	s._map.scroll_to_unit(sq)
	var still: Array = s._map.offscreen_tags()
	for t in still:
		assert_true(t[1] != sq, "the pack scrolled to has no tag")
	assert_eq(BattleMapView.foe_sprite_id(s.battle.boss), str(ContentDB.load_default().bosses_of("marsh")[0]), "boss uses its own art, the domain's first boss's")
	s.free()


## The board says what the gate takes next (10 November): the strikes the enemy's turn will land
## and what they take off its bar together, each by its pack's threat rating and what a fight has
## left of it (Battlefield.strike_of).
func test_the_board_says_what_the_gate_takes_next() -> void:
	var s := _screen()
	var f: Battlefield = s.battle.field
	var sq := Unit.pack(0, "revenants", Vector2i.ZERO, "marsh", 2, 6, "revenant")
	sq.squad = 3
	var placed := false
	for col in range(f.map.width):   # an apron hex nothing stands on, wherever this seed's map has one
		var h := Hex.offset_to_axial(col, f.apron_row())
		if not placed and f.on_apron(sq, h) and f.can_stand(sq, h) and f.unit_at(h) == null:
			sq.pos = h
			placed = true
	f.add_unit(sq)
	assert_true(placed and f.on_apron(sq, sq.pos), "the pack stands on the apron")
	s._refresh()
	var gate_line := ""
	for l in s._board._field_lines():
		if str(l[0]).begins_with("GATE //"):
			gate_line = str(l[0])
	var want := 0
	var count := 0
	for k in s._map.walks.keys():
		if (s._map.walks[k] as Battlefield.Walk).strikes:
			count += 1
			want += Battlefield.strike_of(f.unit_by_id(int(k)))
	assert_true(count >= 1, "a strike is planned")
	assert_eq(gate_line, "GATE // %d STRIKE%s NEXT // -%d" % [count, "" if count == 1 else "S", want], "the board counts the strikes and what they take")
	sq.strength = 3
	s._refresh()
	var worn := ""
	for l in s._board._field_lines():
		if str(l[0]).begins_with("GATE //"):
			worn = str(l[0])
	assert_true(worn.ends_with("-%d" % (want - 3 * Battlefield.STRIKE_PER_PIP + Battlefield.strike_of(sq))), "worn to half, it takes half as much: %s" % worn)
	s.free()


## A tear has no edge tag, as the rift has none (Ryan, 10 November: "Tear doesn't need an edge
## tag, same way the rift doesn't"): wherever the map looks, every tag is a unit's.
func test_a_tear_has_no_edge_tag() -> void:
	var s := _screen()
	var f: Battlefield = s.battle.field
	f.peak()
	assert_false(f.tears.is_empty(), "a peak opens a tear")
	for end in ["top", "bottom"]:
		if end == "top":
			s._map.scroll_to_top()
		else:
			s._map.scroll_to_bottom()
		for t in s._map.offscreen_tags():
			assert_true(t[1] is Unit, "a tag stands for a unit, never a tear")
	s.free()


## The enemy's turn is held until it is shown (Ryan, 10 November: a tear "needs ... an
## animation/cutscene when one opens"; 23 November: the seam grows under the round's view; 20
## December: "Tears, attacks, hunts, spawns, all highlighted in order"): the map holds the seam at
## the turn it stood at and the new tear unseen, and the turn's view lets the seam go to the field's
## own turn and opens the tear by its own event. Headless nothing plays, so it hands on at once with
## all of it shown.
func test_the_enemys_turn_is_held_until_its_views_play() -> void:
	var s := _screen()
	var f: Battlefield = s.battle.field
	var turn := f.phase
	var tears := f.tears.size()
	s._map.hold_peak()
	f.phase += 1
	f.peak()
	assert_eq(s._map.seam_shown, float(turn), "the seam drawn at the turn it stood at")
	assert_eq(s._map.tears_shown, tears, "the new tear not drawn yet")
	assert_true(Bleed.seam_radius(f, 48.0) > Bleed.seam_radius(f, 48.0, s._map.seam_shown), "the seam as held stands short of the field's")
	assert_eq(Bleed.sources(f, Vector2.ZERO, 48.0, {}, s._map.tears_shown).size(), Bleed.sources(f, Vector2.ZERO, 48.0).size() - 1, "and the held tear bleeds nothing yet")
	var beats: Array = []
	s._map.peak_beat.connect(func(what: String) -> void: beats.append(what))
	var handed := [false]
	s._map.play_turn([], [{"kind": "tear", "index": tears}], Callable(), Callable(), func() -> void: handed[0] = true)
	assert_true(handed[0], "the turn's view hands on")
	assert_false(s._map.cutscene_playing(), "and is over")
	assert_eq(s._map.seam_shown, -1.0, "the seam drawn as the field has it")
	assert_eq(s._map.tears_shown, -1, "every tear drawn")
	assert_eq(beats, ["tear"], "the tear opened by its own event, heard")
	# A turn with nothing to show hands on the same way.
	s._map.hold_peak()
	handed[0] = false
	s._map.play_turn([], [], Callable(), Callable(), func() -> void: handed[0] = true)
	assert_true(handed[0], "nothing to show: at once")
	assert_eq(s._map.tears_shown, -1, "and nothing left held")
	s.free()


## Every hunter that turns on a machine is declared, each in its turn (Ryan, 10 November: "We
## should pan and zoom to hunters when they acquire as well"; 20 December: "hunts ... highlighted
## in order"): the map hands each event to the screen's declaration and then hands on. Headless
## nothing glides, so all of it happens at once and the view is left as it was.
func test_every_lock_of_a_turn_is_declared() -> void:
	var s := _screen()
	var packs: Array = s.battle.field.packs()
	var m: Unit = s.battle.mechs()[0]
	var events := [{"kind": "hunt", "hunter": packs[0], "prey": m}, {"kind": "hunt", "hunter": packs[1], "prey": m}]
	var told: Array = []
	var handed := [false]
	var view := Vector3(s._map.scroll_x, s._map.scroll_y, s._map.zoom)
	s._map.play_events(events, func(ev: Dictionary) -> void: told.append([ev["hunter"], ev["prey"]]), func() -> void: handed[0] = true)
	assert_eq(told.size(), 2, "both locks declared")
	assert_true(told[0][0] == packs[0] and told[1][0] == packs[1] and told[1][1] == m, "each hunter with its prey, in order")
	assert_true(handed[0], "then it hands on")
	assert_false(s._map.cutscene_playing(), "nothing left playing")
	assert_eq(Vector3(s._map.scroll_x, s._map.scroll_y, s._map.zoom), view, "the view where the player had it")
	handed[0] = false
	s._map.play_events([], func(_ev: Dictionary) -> void: told.append([]), func() -> void: handed[0] = true)
	assert_true(handed[0] and told.size() == 2, "no lock: it hands on and declares nothing")
	s.free()


## The field has taken the enemy's turn before the map shows it, so until the turn's view plays
## them every pack that will walk is drawn where it stood, and what the tide sent is unseen and
## paints no ground; the turn's view lets both go (headless it plays nothing and does so at once).
func test_the_packs_stand_where_they_stood_until_the_round_plays_them() -> void:
	var s := _screen()
	var f: Battlefield = s.battle.field
	var walker: Unit = null
	for sq in f.packs():
		if not sq.is_boss:
			walker = sq
			break
	assert_true(walker != null, "a pack to walk")
	var from := walker.pos
	var to: Vector2i = Hex.neighbors(from)[5]
	s._map.hold_walks([[walker.id, [from, to]]])
	walker.pos = to   # the field moves it at once
	assert_eq(s._map._unit_center(walker), s._map.center(from), "drawn where it stood, the field having moved it")
	var sent := Unit.pack(0, "sent", Hex.neighbors(to)[5], "marsh", 2)
	f.add_unit(sent)
	s._map.hold_spawn(sent)
	var with_sent := Bleed.sources(f, Vector2.ZERO, 48.0)
	assert_eq(s._map._bleed_sources().size(), with_sent.size() - 1, "a pack unseen paints no ground")
	s._map.play_turn([], [{"kind": "spawn", "mouth": f.map.rift, "packs": [sent]}], Callable(), Callable(), Callable())
	assert_eq(s._map._unit_center(walker), s._map.center(to), "the turn played: where the field has it")
	assert_eq(s._map._bleed_sources().size(), with_sent.size(), "and what the tide sent is seen")
	# END TURN leaves nothing held once its views have played.
	s._on_end_turn()
	assert_true(s._map._held_px.is_empty() and s._map._spawn_hidden.is_empty(), "nothing left held after a turn")
	assert_eq(s._map.seam_shown, -1.0, "the seam as the field has it")
	assert_true(s._map._caches_held == null, "the caches as the field has them")
	assert_false(s._top._held or s._top._held_rift, "the gauges read the battle")
	assert_true(s._board._held_rows == null, "and so does the board")
	s.free()


## What the enemy's turn did is shown in its order (Ryan, 20 December: "Tears, attacks, hunts,
## spawns, all highlighted in order, slow enough to not feel rushed"): each strike on the wall,
## each mouth's sends with the rift's first, each tear opened, each hunter that turned on a machine,
## each catch. The turn's locks are taken as it is read. A turn that fells the gate shows its
## strikes and no more, the outcome following them.
func test_the_enemys_turn_shows_what_it_did_in_order() -> void:
	var s := _screen()
	var b := s.battle
	var f := b.field
	var packs: Array = []
	for k in range(7):
		packs.append(f.add_unit(Unit.pack(0, "p%d" % k, Vector2i(k, 8), "marsh")))
	var m: Unit = b.mechs()[0]
	var m2: Unit = b.mechs()[1]
	var tear_at := Vector2i(f.map.rift.x, f.map.rift.y + 4)
	b.last_turn = {
		"strikes": [{"id": packs[0].id, "hit": 2, "at": Vector2i(0, 0), "from": Vector2i(1, 0)}, {"id": packs[1].id, "hit": 3, "at": Vector2i(0, 1), "from": Vector2i(1, 1)}],
		"sends": [{"mouth": f.map.rift, "packs": [packs[2]]}, {"mouth": tear_at, "packs": [packs[3], packs[4]]}],
		"tears": [0],
	}
	f.locks = [[packs[5].id, m.id]]
	b.forced = [{"prey": m2, "hunters": [packs[6]]}]
	var events := s._turn_events()
	assert_eq(events.map(func(ev: Dictionary) -> String: return str(ev["kind"])), ["strike", "strike", "spawn", "spawn", "tear", "hunt", "catch"], "strikes, sends, tears, hunts, catches")
	assert_eq([int(events[0]["hit"]), int(events[1]["hit"])], [2, 3], "each strike with its hit")
	assert_true(events[2]["mouth"] == f.map.rift and events[2]["packs"] == [packs[2]], "the rift's sends first")
	assert_true(events[3]["mouth"] == tear_at and events[3]["packs"] == [packs[3], packs[4]], "then the tear's, its packs together")
	assert_eq(int(events[4]["index"]), 0, "the tear the turn opened")
	assert_true(events[5]["hunter"] == packs[5] and events[5]["prey"] == m, "the hunter that turned, on its prey")
	assert_true(events[6]["hunter"] == packs[6] and events[6]["prey"] == m2, "the catch, its hunter and its prey")
	assert_true(f.locks.is_empty(), "the turn's locks are taken")
	# The gate fell: its strikes, and no more.
	f.locks = [[packs[5].id, m.id]]
	f.gate_hp = 0
	b._check_outcome()
	assert_eq(b.state, Battle.State.DONE, "the battle is over")
	events = s._turn_events()
	assert_eq(events.map(func(ev: Dictionary) -> String: return str(ev["kind"])), ["strike", "strike"], "the strikes alone")
	assert_true(f.locks.is_empty(), "the locks taken all the same")
	s._after_turn()
	assert_true(s._outcome.visible, "the outcome follows the strikes")
	s.free()


## END TURN on a peak shows the rift's sends before any tear's, each pack heard as it bursts in, and
## a tear the turn opened after them; the rift's gauge is let go as its first pack bursts in, and
## the gauges and the board read the battle again once the turn has shown. Headless it all happens
## at once, in its order.
func test_an_end_turn_shows_its_peak_mouth_by_mouth() -> void:
	var s := _screen()
	var b := s.battle
	var f := b.field
	f.rift_pressure = f.rift_pressure_max - 1
	var beats: Array = []
	var held_before: Array = []   # the rift's gauge held as each beat comes, before the screen hears it
	var held_after: Array = []
	s._map.peak_beat.disconnect(s._on_peak_beat)
	s._map.peak_beat.connect(func(_what: String) -> void: held_before.append(s._top._held_rift))
	s._map.peak_beat.connect(s._on_peak_beat)
	s._map.peak_beat.connect(func(what: String) -> void:
		beats.append(what)
		held_after.append(s._top._held_rift))
	s._on_end_turn()
	assert_true(b.last_spawned, "the turn peaked")
	var sent := 0
	for mouth in b.last_turn["sends"]:
		sent += (mouth["packs"] as Array).size()
	assert_true(sent > 0, "the tide sent packs")
	var spawns := beats.filter(func(w: String) -> bool: return w == "spawn")
	assert_eq(spawns.size(), sent, "each heard as it burst in")
	assert_eq(beats.count("tear"), (b.last_turn["tears"] as Array).size(), "each tear the turn opened, heard")
	assert_eq(beats.slice(0, sent), spawns, "the sends before any tear")
	assert_true(held_before[0] and not held_after[0], "the rift's gauge held until the first pack burst in, and let go as it did")
	assert_false(s._top._held or s._top._held_rift, "the gauges read the battle again")
	assert_true(s._board._held_rows == null, "and the board")
	assert_true(s._map._spawn_hidden.is_empty() and s._map.tears_shown == -1, "nothing left unseen")
	s.free()


## The gauges and the board wait for what the map shows (the sequencing proposal, 20 December):
## the battle has taken the enemy's turn at the press, so the top bar holds the gate and the rift
## as they stood (the rift's boxes too, which a peak may change), the rift ticking with the round
## and let go when the tide bursts in, the gate falling by each strike shown; the board keeps its
## rows and lines until the turn has shown.
func test_the_gauges_and_the_board_wait_for_the_turns_view() -> void:
	var s := _screen()
	var b := s.battle
	var f := b.field
	var bar := s._top
	f.rift_pressure = 2
	var boxes := maxi(1, f.rift_pressure_max)
	var gate := f.gate_hp
	bar.hold()
	f.rift_pressure = 0          # the field peaked and began again
	f.rift_pressure_max = boxes + 3
	f.gate_hp = gate - 5
	assert_eq(bar.targets()["pressure"], 2.0, "the rift as it stood at the press")
	assert_eq(bar.rift_boxes(), boxes, "in the boxes it stood in")
	assert_eq(bar.targets()["gate"], float(gate), "and the gate")
	bar.tick_rift(3.0)
	assert_eq(bar.targets()["pressure"], 3.0, "the rift ticks with the round")
	bar.tick_rift(float(boxes + 10))
	assert_eq(bar.targets()["pressure"], float(boxes), "never past its boxes")
	bar.strike(2)
	assert_eq(bar.targets()["gate"], float(gate - 2), "the gate falls by a strike shown")
	bar.release_rift()
	assert_eq(bar.targets()["pressure"], 0.0, "the rift let go reads the field")
	assert_eq(bar.rift_boxes(), boxes + 3, "in the field's boxes")
	assert_eq(bar.targets()["gate"], float(gate - 2), "the gate still held")
	bar.release()
	assert_eq(bar.targets()["gate"], float(gate - 5), "and let go, the battle's")
	# The board.
	var board := s._board
	var rows := board.rows_shown()
	var lines := board.lines_shown()
	board.hold()
	f.gate_hp = 1
	var m: Unit = b.mechs()[0]
	b.forced = [{"prey": m, "hunters": [f.packs()[0]]}]
	assert_eq(board.rows_shown(), rows, "the rows as they read at the press")
	assert_eq(board.lines_shown(), lines, "and the field's lines")
	assert_true(board._rows() != rows or board._field_lines() != lines, "though the battle has moved on")
	board.release()
	assert_eq(board.rows_shown(), board._rows(), "let go, the battle's rows")
	assert_eq(board.lines_shown(), board._field_lines(), "and lines")
	s.free()


## A cache a machine will end on is claimed as the turn ends, before the machine's move plays; the
## map keeps drawing it until that move has played (the sequencing survey, 20 December: it vanished
## at the press).
func test_a_cache_stays_until_its_machine_has_reached_it() -> void:
	var s := _screen()
	var f := s.battle.field
	var c := {"id": 99, "kind": str(s.battle.db.loot.keys()[0]), "tier": 1, "pos": Vector2i(2, 2)}
	f.caches.append(c)
	s._map.hold_caches()
	f.caches.erase(c)   # claimed as the turn ends
	assert_true(s._map.caches_shown().has(c), "drawn while the machine's move plays")
	s._map.let_caches_go()
	assert_false(s._map.caches_shown().has(c), "gone once it has played")
	assert_eq(s._map.caches_shown(), f.caches, "the field's caches again")
	s.free()


## A hunter that turns on a machine while the player plans (its prey freed by a fight) is declared
## once the screen is at rest, before it walks (the sequencing survey, 20 December: it was declared
## after it had walked): over an overlay, a shade or the menu it waits.
func test_a_hunter_that_turns_while_the_player_plans_is_declared_at_rest() -> void:
	var s := _screen()
	var b := s.battle
	var hunter: Unit = b.field.packs()[0]
	var m: Unit = b.mechs()[0]
	b.field.locks = [[hunter.id, m.id]]
	s._outcome.visible = true
	s._process(0.016)
	assert_eq(b.field.locks.size(), 1, "under the overlay it waits")
	s._outcome.visible = false
	s._process(0.016)
	assert_true(b.field.locks.is_empty(), "at rest it is taken")
	assert_true(s._band != null and is_instance_valid(s._band), "and declared on the band")
	var said := Templates.say("hud.hunted", {"hunter": hunter.display_name.to_upper(), "prey": m.display_name.to_upper()})
	var named := false
	for c in s._band.get_children():
		if c is Label and (c as Label).text == said:
			named = true
	assert_true(named, "naming the hunter and its prey")
	s.free()


## The enemy's turn holds each thing long enough to read (Ryan, 20 December: "slow enough to not
## feel rushed"): the turn's hold on a strike, a hunt and a catch held until the band declaring it
## is over, a mouth's sends until its last pack has burst in; the ENEMY PACE setting divides every
## glide and hold of it.
func test_the_enemys_turn_holds_each_thing_long_enough_to_read() -> void:
	var s := _screen()
	var map := s._map
	var p: Unit = s.battle.field.packs()[0]
	var m: Unit = s.battle.mechs()[0]
	assert_eq(map.band_seconds, BattleScreen.WARN_BAND_S, "the map knows the band's length")
	assert_eq(map._event_hold({"kind": "strike"}), BattleMapView.TURN_HOLD, "a strike holds the turn's hold")
	for kind in ["hunt", "catch"]:
		assert_true(map._event_hold({"kind": kind, "hunter": p, "prey": m}) >= BattleScreen.WARN_BAND_S + BattleMapView.BAND_AFTER, "a %s holds until its band is over" % kind)
	var three := {"kind": "spawn", "mouth": Vector2i.ZERO, "packs": [p, p, p]}
	assert_true(BattleMapView.SPAWN_STAGGER * 2.0 + map._event_hold(three) >= BattleMapView.TURN_HOLD, "a mouth's sends stand the turn's hold from the first burst")
	assert_true(map._event_hold(three) >= BattleMapView.TEAR_OPEN_SECONDS, "and the last burst plays out before the view moves")
	var was := float(Settings.display["enemy_pace"])
	Settings.display["enemy_pace"] = 2.0
	s._apply_display()
	assert_eq(BattleMapView.turn_s(2.0), 1.0, "ENEMY PACE divides the turn's glides and holds")
	assert_eq(BattleMapView.turn_speed(), 2.0, "and the bands play at it")
	Settings.display["enemy_pace"] = was
	s._apply_display()
	s.free()


## Where the map looks for each thing: a mouth's sends with the mouth and every pack it sent in
## view, and a hunter declared standing clear under the band (BattleMapView.band_clear_y).
func test_the_map_looks_at_each_thing_the_turn_shows() -> void:
	var s := _screen()
	var map := s._map
	var f := s.battle.field
	var rift := f.map.rift
	var sent: Array = []
	for d in [Vector2i(2, 0), Vector2i(-2, 1), Vector2i(0, -2)]:
		sent.append(Unit.pack(0, "sent", rift + d, "marsh", 2))
	var cam := map._event_cam({"kind": "spawn", "mouth": rift, "packs": sent})
	var view := Rect2(Vector2.ZERO, map.size)
	for pt in [map.center(rift)] + sent.map(func(u: Unit) -> Vector2: return map.center(u.pos)):
		var at: Vector2 = (pt - Vector2(cam.x, cam.y)) * cam.z + map.size * 0.5
		assert_true(view.has_point(at), "the mouth and each pack it sent in view (%s)" % str(at))
	assert_true(cam.z >= map.zoom_min(), "no farther out than the whole field")
	var hunter: Unit = f.packs()[0]
	var hunt := map._event_cam({"kind": "hunt", "hunter": hunter, "prey": s.battle.mechs()[0]})
	var y := (map.center(hunter.pos).y - hunt.y) * hunt.z + map.size.y * 0.5
	assert_true(absf(y - map.band_clear_y) < 0.5, "the hunter stands where the band leaves clear (%.1f, %.1f)" % [y, map.band_clear_y])
	assert_true(map.band_clear_y >= BattleScreen.WARN_BAND_Y + BattleScreen.WARN_BAND_H, "under the band")
	s.free()


## The debug switch's turn (RIFTGATE_ROUND_DEBUG=1) plays what stands over again and moves nothing
## in the battle: the gauges fall and fill for the show and read the battle again after.
func test_the_debug_turn_moves_nothing_in_the_battle() -> void:
	var s := _screen()
	var f := s.battle.field
	var before := [f.gate_hp, f.rift_pressure, f.phase, f.tears.size()]
	var where := {}
	for u in f.units:
		where[u.id] = u.pos
	s._play_debug_turn()
	assert_eq([f.gate_hp, f.rift_pressure, f.phase, f.tears.size()], before, "nothing in the battle moves")
	for u in f.units:
		assert_eq(u.pos, where[u.id], "%s where it stood" % u.display_name)
	assert_false(s._top._held or s._top._held_rift, "the gauges read the battle again")
	assert_true(s._map._spawn_hidden.is_empty() and s._map.tears_shown == -1 and s._map.seam_shown == -1.0, "nothing left held")
	s.free()


## The seam is a circle about the rift and a picture alone (Ryan, 23 November: "I think the seam
## should be circular, radiating out from the rift ... It should start with a radius that
## encompasses the boss shield, and maybe one or two hexes around it"; "the seam should move every
## round"; "The seam is visual only"): as a battle opens the shell's seven hexes and the ring round
## them are the painting's and a hex six steps out is solid; it grows a round, never a peak; it
## stops at the wall's foot however far it has grown; and a tear paints its own ground wherever the
## seam stands, wider than a pack does. In either view.
func test_the_seam_is_a_circle_about_the_rift_that_grows_a_round() -> void:
	var s := _screen()
	var f: Battlefield = s.battle.field
	var was := Bleed.everywhere
	Bleed.everywhere = false
	var none := PackedVector3Array()
	var wall := Bleed.wall(f, Vector2.ZERO, 48.0)
	var seam := Bleed.seam(f, Vector2.ZERO, 48.0)
	var shell: Array = f.map.shell_hexes()
	assert_eq(shell.size(), 7, "the shell's seven")
	for h in shell:
		assert_eq(Bleed.solid(MapOrient.to_pixel(h, 48.0), wall, seam, none), 0.0, "a hex of the shell is the painting's")
		for n in Hex.neighbors(h):
			if f.map.has(n):
				assert_eq(Bleed.solid(MapOrient.to_pixel(n, 48.0), wall, seam, none), 0.0, "and the hexes round it")
	var rift_o := Hex.axial_to_offset(f.map.rift)
	var out := Hex.offset_to_axial(rift_o.x, 6)
	assert_eq(Hex.distance(out, f.map.rift), 6, "six steps down the field")
	assert_eq(Bleed.solid(MapOrient.to_pixel(out, 48.0), wall, seam, none), 1.0, "solid ground as the battle opens")
	var r0 := Bleed.seam_radius(f, 48.0)
	f.peak()
	assert_eq(Bleed.seam_radius(f, 48.0), r0, "a peak moves no seam")
	f.phase += 1
	assert_true(Bleed.seam_radius(f, 48.0) > r0, "a round does")
	f.phase = 400
	seam = Bleed.seam(f, Vector2.ZERO, 48.0)
	assert_eq(Bleed.solid(MapOrient.to_pixel(Hex.offset_to_axial(rift_o.x, f.apron_row()), 48.0), wall, seam, none), 0.0, "grown past everything, the row before the wall is the painting's")
	for g in f.map.gate_hexes:
		if Hex.axial_to_offset(g).y == f.map.height - 1:
			assert_eq(Bleed.solid(MapOrient.to_pixel(g, 48.0), wall, seam, none), 1.0, "and the wall's own row never is")
	f.phase = 0
	seam = Bleed.seam(f, Vector2.ZERO, 48.0)
	# A tear far from the seam paints its own ground, wider than a pack does.
	var far := Hex.offset_to_axial(0, f.apron_row() - 1)
	var beside := Hex.offset_to_axial(2, f.apron_row() - 1)
	assert_eq(Bleed.solid(MapOrient.to_pixel(far, 48.0), wall, seam, none), 1.0, "solid before a tear opens there")
	f.tears.append({"pos": far, "opened": 0})
	var src := Bleed.sources(f, Vector2.ZERO, 48.0)
	assert_eq(Bleed.solid(MapOrient.to_pixel(far, 48.0), wall, seam, src), 0.0, "a tear's hex is the painting's")
	assert_true(Bleed.tear_radius_hex > Bleed.pack_radius_hex, "its bleed wider than a pack's")
	f.tears.clear()
	Bleed.everywhere = was
	s.free()


## The boss's picture on the map is its own, drawn for its size (10 November: its 16-pixel token
## blown up to that size was a blob): every foe that can stand as the boss, a domain's bosses and
## its bench, has one wherever it has a combat sprite to cut it from (tools/foeforge `boss`),
## larger than its token, and every picture in art/foes names such a foe, so a renamed id or a
## new boss's art fails here until the cut is run again.
func test_every_boss_has_its_map_picture() -> void:
	var db := ContentDB.load_default()
	var can_lead := {}
	for fid in db.factions.keys():
		for id in db.bosses_of(str(fid)) + db.bench_of(str(fid)):
			can_lead[str(id)] = true
	assert_false(can_lead.is_empty(), "content names its bosses")
	for id in can_lead.keys():
		if not ResourceLoader.exists("res://art/foes/%s_combat.png" % id):
			continue
		assert_true(ResourceLoader.exists("res://art/foes/%s_boss.png" % id), "%s has its map picture (tools/foeforge/forge.py boss)" % id)
		var pic := Sprites.map_boss(str(id))
		var token := Sprites.map_foe(str(id))
		if pic != null and token != null:
			assert_true(pic.get_height() > token.get_height(), "%s's picture is drawn larger than its token" % id)
	for f in DirAccess.get_files_at("res://art/foes"):
		if f.ends_with("_boss.png"):
			assert_true(can_lead.has(f.trim_suffix("_boss.png")), "%s is a boss or a bench hero content names" % f)
	var s := _screen()
	var boss: Unit = s.battle.boss
	var tex := BattleMapView.foe_picture(boss)
	assert_true(tex != null, "the battle's boss has a picture")
	assert_eq(BattleMapView.sprite_size(boss, tex).y, BattleMapView.BOSS_SPRITE_H, "and stands at the boss's size")
	s.free()


func test_a_tap_shows_a_readout() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	s._read_unit(m)
	assert_true(s._details.visible, "readout shown")
	# Readout lines, as the fight's holds read (Ryan, 26 October: the map's looked like blocks
	# of text): the name, the gauges with their numbers, then the stats.
	var lines: Array = s._details_entry.lines
	assert_eq(str(lines[0]["style"]), "title", "the name heads it")
	assert_eq(str(lines[0]["text"]), m.display_name.to_upper(), "the machine's name")
	assert_eq(str(lines[1]["style"]), "bar", "its hull a gauge")
	assert_eq(str(lines[1]["text"]), "Hull %d/%d" % [m.hull, m.hull_max], "with its numbers")
	assert_false(s._details_entry.text().contains("Shield"), "no shield on the map: the shield is the fight's (the long wall brief 7.5)")
	assert_true(s._details_entry.text().contains(Templates.say("map.actions", {"left": s.battle.actions_left(m), "n": Battlefield.actions_for(m)})), "and its actions: %s" % s._details_entry.text())
	assert_true(s._details_entry.text().contains("Move %d" % int(m.base["move"])), "and its move")
	var sq: Unit = s.battle.field.packs()[0]
	s._read_unit(sq)
	# Ryan, 4 December: "NAME . threat_pips / move: 2 / Wall damage: 15 / Target: Wall / Estimated
	# time to target: 3 turns", its formation at the right.
	var held: Array = s._details_entry.lines
	assert_true((held[0]["formation"] as Array).has(str(sq.member_list()[0][0])), "the pack's members in its formation")
	assert_eq(EntryReadout.line_text(held[1]), Templates.say("map.move_winged" if sq.traits.has("winged") else "map.move", {"n": sq.movespeed}), "its move under its name")
	assert_false(s._details_entry.text().contains("×"), "and no count (23 November: its formation counts them)")
	assert_false(s._details_entry.text().contains("Ring"), "no ring line: a hunter catches at the engage range everyone shares (10 November)")
	if BattleScreen.bound_for_wall(sq, s._map.walks.get(sq.id, null)):
		assert_eq(EntryReadout.line_text(held[2]), Templates.say("map.wall_damage", {"n": Battlefield.strike_of(sq)}), "a pack bound for the wall says what it strikes it for (10 November)")
		assert_eq(EntryReadout.line_text(held[3]), Templates.say("map.target_wall"), "then its target")
	else:
		var prey := s.battle.field.unit_by_id(sq.prey)
		var aim := Templates.say("hunt." + sq.hunts)
		var target := Templates.say("map.target_prey", {"prey": prey.display_name, "aim": aim}) if prey != null else Templates.say("map.target_none", {"aim": aim})
		assert_true(s._details_entry.text().contains(target), "a hunter's target is its prey, its aim beside it: %s" % s._details_entry.text())
	assert_eq(bool(held[0]["elite"]), sq.is_elite(), "the title knows an elite from a pack")
	sq.composition_size = "elite"
	assert_true(bool(s.pack_lines(sq)[0]["elite"]), "an elite its one chevron (Ryan, 4 December)")
	s._read_unit(s.battle.boss)
	assert_eq(str(s._details_entry.lines[0]["type"]), Templates.say("map.boss"), "the boss says so beside its name")
	# No line says its size (Ryan, 4 December: "Omit Massive from the boss, its redundant - as is
	# Massive on a formation"): its formation beside it shows it.
	assert_false(s._details_entry.text().contains("Massive"), "the boss's readout says nothing of its size: %s" % s._details_entry.text())
	assert_true(s._details.size.y >= s._details_entry.custom_minimum_size.y, "the panel holds its lines")
	s.free()


func test_the_ground_and_a_refusal_read_as_lines() -> void:
	var s := _screen()
	var water := BattleScreen.ground_lines(BattleMap.Terrain.WATER)
	assert_eq(str(water[0]["text"]), "WATER", "the ground's name heads it")
	var text := ""
	for l in water:
		text += EntryReadout.line_text(l) + "\n"
	# One line a crossing, the Frames' ways and the packs' on it together (Ryan, 1 December: "Just
	# unify into one for both packs and frames"); the horde wades as a ground machine does (Ryan,
	# 29 October), a winged pack crosses as a flyer does.
	var packs := Templates.say("map.packs")
	var winged := Templates.say("map.winged_packs")
	assert_eq(water.size(), 3, "a line a crossing, nothing apart for the packs: %s" % text)
	# Said by what a hex costs (Ryan, 4 December: "The whole cross/wade/wall in the info panel is
	# silly. That can be cleaned up and simplified with more standard words"), the cheapest first.
	assert_eq(EntryReadout.line_text(water[1]), Templates.say("map.ground_cost", {"n": BattleMap.STEP, "ways": "Hover, Flyer, " + winged}), "a line a cost, the ways under it: %s" % text)
	assert_eq(EntryReadout.line_text(water[2]), Templates.say("map.ground_cost", {"n": BattleMap.WADE, "ways": "Tracked, Walker, Wheeled, " + packs}), "the ground ways and the packs wade it at its cost: %s" % text)
	var mountain := BattleScreen.ground_lines(BattleMap.Terrain.MOUNTAIN, "towers")
	assert_eq(str(mountain[0]["text"]), "TOWERS", "a wall is named by what it is (Ryan, 29 October)")
	assert_eq(str(BattleScreen.ground_lines(BattleMap.Terrain.MOUNTAIN)[0]["text"]), "CRAGS", "rock spikes when the map gives no look")
	assert_eq(EntryReadout.line_text(mountain[1]), Templates.say("map.ground_cost", {"n": BattleMap.STEP, "ways": "Flyer, " + winged}), "a wall is the flyer's and a winged pack's")
	assert_eq(EntryReadout.line_text(mountain[2]), Templates.say("map.ground_wall", {"ways": "Tracked, Walker, Wheeled, Hover, " + packs}), "and a wall to the rest, the packs among them")
	assert_eq(mountain.size(), 3, "and nothing more")
	var rough := BattleScreen.ground_lines(BattleMap.Terrain.ROUGH)
	assert_eq(EntryReadout.line_text(rough[1]), Templates.say("map.ground_cost", {"n": BattleMap.STEP, "ways": Templates.say("map.every_frame") + ", " + packs}), "rough is ground to every Frame and every pack")
	assert_eq(rough.size(), 2, "no winged line where a winged pack crosses as the rest do")
	s.free()


func test_gate_falling_shows_the_outcome() -> void:
	var s := _screen()
	var b := s.battle
	b.field.gate_hp = 5
	var sq: Unit = b.field.packs()[0]
	load("res://tests/test_battle.gd").threaten_gate(b, sq)
	s._refresh()
	s._on_end_turn()
	assert_true(s._outcome.visible, "overlay shown")
	assert_eq(s._outcome.title.text, "GATE FALLEN", "title")
	assert_true(s._resolve_btn.disabled, "no more turns")
	s.free()


## A hold on the map (Ryan, 23 November, a double-tap until 5 December): a machine's codex; a pack's formation, a foe in it
## its own codex over it, and the boss's as a pack's (1 December: "can't we just open its formation
## like any pack?"); a cache's codex.
func test_a_hold_opens_a_machines_codex_a_packs_and_the_bosss_formation_and_a_caches_codex() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	s._on_hex_held(m.pos)
	assert_true(s._codex.visible, "the codex opens for a machine")
	assert_true(s._codex._faces.visible, "with its die listed")
	s._codex.close()
	assert_false(s._codex.visible, "and closes")
	# What is in hand keeps its readout under a codex (Ryan, 5 December: "It should keep the unit
	# selected panel").
	s._on_hex_tapped(m.pos)
	s._on_hex_held(s.battle.mechs()[1].pos)
	assert_true(s._codex.visible, "another machine's codex over it")
	s._codex.close()
	assert_eq(s._map.selected, m, "the machine still in hand")
	assert_true(s._details.visible and s._details_entry.text().begins_with(m.display_name.to_upper()), "and its readout still open")
	s._on_hex_tapped(m.pos)
	var sq: Unit = s.battle.field.packs()[0]
	s._on_hex_held(sq.pos)
	assert_false(s._codex.visible, "a pack opens no codex")
	assert_true(s._formation.visible, "but its formation")
	assert_eq(s._formation._title.text, sq.display_name, "headed by the pack")
	assert_false(s._formation._sub.text.contains("×"), "no count in its subtitle")
	var cells := FormationBox.cells_of(sq)
	var heads := cells.filter(func(c) -> bool: return not str(c).is_empty()).size()
	assert_eq(heads, sq.member_list().reduce(func(a: int, m: Array) -> int: return a + int(m[1]), 0), "every foe in it a cell")
	var fid := ""
	for c in cells:
		if not str(c).is_empty():
			fid = str(c)
			break
	s._formation.foe_tapped.emit(fid)
	assert_true(s._codex.visible, "a foe tapped there opens its codex (Ryan, 24 November: a single tap)")
	assert_eq(s._codex._title.text, str(ContentDB.load_default().foes[fid]["name"]), "that foe's")
	assert_false(s._formation.visible, "in the formation's place: one shade, never two")
	assert_true(s._codex._back_btn.visible, "with BACK")
	s._codex._go_back()
	assert_true(s._formation.visible and not s._codex.visible, "BACK returns to the formation")
	s._formation.close()
	# The boss: its fight's grid, its commanders and their escort as the fight deals them, and no
	# line on its readout naming what fights beside it.
	var boss: Unit = s.battle.boss
	s._on_hex_held(boss.pos)
	assert_true(s._formation.visible and not s._codex.visible, "the boss opens its formation, as a pack does")
	var sk := s.battle._build_skirmish([boss, m])
	sk.begin()
	var dealt: Array = []
	for r in [0, 1]:
		for col in range(4):
			var f: Foe = sk.foe_at(r, col) if col < sk.columns else null
			dealt.append("" if f == null or (r == 1 and f.is_massive()) else f.content_id)
	assert_eq(s._formation._grid.cells, dealt, "the grid its fight deals")
	assert_true(dealt.any(func(c) -> bool: return not str(c).is_empty()), "with the boss in it")
	s._formation.close()
	var said := "\n".join(s.pack_lines(boss).map(func(l) -> String: return EntryReadout.line_text(l)))
	assert_false(said.contains("With"), "its readout names no escort: its formation shows it (%s)" % said)
	if not s.battle.field.caches.is_empty():
		var c: Dictionary = s.battle.field.caches[0]
		if s._map.unit_at_shown(c["pos"]) == null:
			s._on_hex_held(c["pos"])
			assert_true(s._codex.visible, "a cache opens its codex")
			assert_true(s._codex._sub.text.begins_with("CACHE"), "named a cache")
			s._codex.close()
	s.free()


## The gate and the rift are no selection on the map (Ryan, 9 November: "The rift and wall no
## longer need to show their bars, nor be selectable"): a tap on either lets go of what was held
## and opens nothing, a double-tap no entry; their numbers are the top bar's.
func test_the_gate_and_the_rift_are_not_selectable() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	for h in [s.battle.field.map.gate, s.battle.field.map.rift]:
		s._on_hex_tapped(m.pos)
		assert_eq(s._map.selected, m, "a machine in hand")
		s._on_hex_tapped(h)
		assert_eq(s._map.selected, null, "a tap on the structure lets it go")
		assert_false(s._details.visible, "and opens no readout")
		s._on_hex_held(h)
		assert_false(s._codex.visible, "a double-tap opens no entry")
	s.free()


func test_the_menu_opens_and_the_settings_persist() -> void:
	var s := _screen()
	s._open_menu()
	assert_true(s._menu.is_open(), "the menu opens")
	s._menu._show_page("settings")
	Settings.set_display("pace", 1.5)
	s._menu.display_changed.emit("pace", 1.5)
	assert_eq(BattleMapView.pace, 1.5, "the pace setting reaches the map")
	Settings._loaded = false
	Settings.display = Settings.DISPLAY_DEFAULTS.duplicate()
	Settings.apply()
	assert_eq(float(Settings.display["pace"]), 1.5, "and it comes back from the file")
	Settings.reset_display()
	BattleMapView.pace = 1.0
	s._menu.close()
	assert_false(s._menu.is_open(), "resume closes it")
	s.free()


func test_nothing_ends_or_moves_while_a_move_plays() -> void:
	var s := _screen()
	var m: Unit = s.battle.mechs()[0]
	s._map._anim_queue = [[]]   # a move in flight, as far as the screen knows
	assert_true(s._map.is_playing(), "the map is playing")
	var phase := s.battle.field.phase
	s._on_end_turn()
	assert_eq(s.battle.field.phase, phase, "End turn does nothing while the move plays")
	s._on_hex_tapped(m.pos)
	assert_eq(s._map.selected, null, "nor does a tap")
	s._refresh()
	assert_true(s._resolve_btn.disabled, "and the button is greyed")
	s._map._anim_queue = []
	s._refresh()
	assert_false(s._resolve_btn.disabled, "until it is done")
	s.free()


func test_the_pause_menu_survives_a_colour_change_and_quits_to_the_main_menu() -> void:
	var s := _screen()
	s._open_menu()
	var menu: PauseMenu = s._menu
	menu.hud_changed.emit()
	assert_true(is_instance_valid(s._menu) and s._menu == menu and menu.get_parent() == s, "the same menu after the rebuild")
	assert_eq(s.get_child(s.get_child_count() - 1), menu, "on top of the rebuilt screen")
	var quits: Array = []
	s.quit_requested.connect(func() -> void: quits.append(true))
	menu.quit_requested.emit()
	assert_eq(quits.size(), 1, "the battle screen passes QUIT up to the main menu")
	s.free()


func test_a_skirmish_quit_leaves_the_battle_too() -> void:
	var s := _screen()
	var b := s.battle
	_engage(b, b.field.packs()[0], b.mechs()[0])
	s._refresh()
	s._on_hex_tapped(b.mechs()[0].pos)
	s._on_hex_tapped(b.field.packs()[0].pos)
	s._on_hex_tapped(b.field.packs()[0].pos)
	s._on_main_button()
	assert_true(s._skirmish != null, "skirmish screen opened")
	var quits: Array = []
	s.quit_requested.connect(func() -> void: quits.append(true))
	s._skirmish.quit_requested.emit()
	assert_eq(quits.size(), 1, "the skirmish's QUIT goes straight out to the main menu")
	s.free()


func test_the_battle_is_saved_as_it_goes_and_resumes() -> void:
	const TMP := "user://test_screen_battle.json"
	SaveGame.clear(TMP)
	var s := _screen(4)
	s.autosave_enabled = true
	s.save_path = TMP
	var b := s.battle
	var m: Unit = b.mechs()[0]
	assert_false(SaveGame.exists(TMP), "nothing written until something changes")
	s._on_hex_tapped(m.pos)
	var dest: Vector2i = s._map.destinations.keys()[0]
	s._on_hex_tapped(dest)
	assert_true(SaveGame.exists(TMP), "the move is saved")
	assert_eq(SaveGame.load(TMP).field.unit_by_id(m.id).pos, dest, "where the machine went")
	# A hunter's catch, resumed: it is still the next fight.
	var hunter: Unit = b.field.packs()[0]
	_engage(b, hunter, m)
	hunter.behaviour = "hunt"
	hunter.prey = m.id
	b._new_turn()
	s._autosave()
	var loaded := SaveGame.load(TMP)
	assert_eq(loaded.forced.size(), 1, "the catch is in the save")
	var r := BattleScreen.new()
	r.setup(loaded)
	r._resume_where_it_was()
	assert_eq(r._resolve_btn.text, "ENGAGE", "the catch is ready to engage")
	assert_eq(r._skirmish, null, "no fight opened on its own")
	r.free()
	# Into the fight, and the save follows every change.
	s._select(null)
	s._refresh()
	s._on_main_button()
	var sk: Skirmish = s._skirmish.sk
	var before := FileAccess.get_file_as_string(TMP)
	sk.reroll([0])
	s._skirmish._refresh()
	assert_true(FileAccess.get_file_as_string(TMP) != before, "a reroll in the fight is saved")
	var mid := SaveGame.load(TMP)
	assert_true(mid.current != null, "the fight is in the save")
	assert_eq(mid.current.round, sk.round, "at its round")
	assert_eq(mid.current.mechs[0].face_index, sk.mechs[0].face_index, "with the die as it shows")
	var r2 := BattleScreen.new()
	r2.setup(mid)
	r2._resume_where_it_was()
	assert_true(r2._skirmish != null, "resumed straight into the skirmish screen")
	assert_eq(r2._skirmish.sk, mid.current, "on the saved fight")
	assert_true(r2._board._title().begins_with("FIGHT"), "the field reads as in a fight")
	r2.free()
	# A decided battle clears the save.
	for f in sk.field_foes():
		f.hp = 0
	s._skirmish._end_turn_now()
	s._on_skirmish_back()
	b.field.gate_hp = 0
	b._check_outcome()
	s._after_turn()
	assert_eq(b.state, Battle.State.DONE, "over")
	assert_false(SaveGame.exists(TMP), "and the save is gone")
	s.free()


## The long wall's two views (the long wall brief 7.1): with the wall at the left or at the
## bottom, the map opens on the gate's end with the gate in sight, the rift lies across the screen
## from it the way the view says, and a finger on any hex of the field reads that hex.
func test_either_view_opens_on_the_gate_and_reads_a_finger() -> void:
	var s := _screen()
	var map := s.battle.field.map
	for left in [true, false]:
		var view_name := "wall left" if left else "wall bottom"
		MapOrient.wall_left = left
		s._map.set_field(s.battle.field)
		var m: BattleMapView = s._map
		var view := Rect2(Vector2.ZERO, m.size)
		var gate := m.to_screen(m.center(map.gate))
		assert_true(view.has_point(gate), "%s: the gate opens in sight" % view_name)
		var rift := m.to_screen(m.center(map.rift))
		if left:
			assert_true(rift.x > gate.x and absf(rift.y - gate.y) < m.size.y, "%s: the rift lies right of the gate" % view_name)
		else:
			assert_true(rift.y < gate.y, "%s: the rift lies above the gate" % view_name)
		var read := 0
		for h in map.all_hexes():
			var c := m.center(h)
			m.scroll_x = m.size.x * 0.5 - c.x * m.zoom
			m.scroll_y = m.size.y * 0.5 - c.y * m.zoom
			m._clamp_scroll()
			var p := m.to_screen(c)
			if view.has_point(p):
				read += 1
				assert_eq(m.hex_at(p), h, "%s: a finger on %s reads it" % [view_name, str(h)])
		assert_eq(read, map.all_hexes().size(), "%s: every hex of the field can be scrolled to" % view_name)
	MapOrient.apply_setting()
	s.free()


## The fight queue (the long wall brief 7.4): two machines ordered onto two packs are two fights;
## the button reads ENGAGE 1 OF 2 and the map numbers both; once the first is fought the other
## order stands, the button reads ENGAGE and pulses until the player does something else.
func test_engage_counts_the_fights_waiting() -> void:
	var s := _screen()
	var b := s.battle
	var ms := b.mechs()
	var packs: Array = []
	for sq in b.field.packs():
		if not sq.is_boss:
			packs.append(sq)
	_engage(b, packs[0], ms[0])
	_engage(b, packs[1], ms[1])
	assert_true(b.order(ms[0], packs[0]), "the first machine ordered onto the first pack")
	assert_true(b.order(ms[1], packs[1]), "the second onto the second")
	s._refresh()
	assert_eq(b.fights_waiting().size(), 2, "two fights wait")
	assert_eq(b.fights_waiting()[0]["target"], packs[0], "the first order's first")
	assert_eq(s._resolve_btn.text, "ENGAGE 1 OF 2", "the button counts them")
	assert_eq(s._map.queue.size(), 2, "the map numbers both")
	var sk := b.engage()
	assert_true(sk != null and sk.packs.has(packs[0]), "ENGAGE opens the first")
	win_fight(sk)
	s._on_skirmish_back()
	assert_eq(b.fights_waiting().size(), 1, "the other order stands")
	assert_eq(b.order_of(ms[1]), packs[1], "intact")
	assert_eq(s._resolve_btn.text, "ENGAGE", "one left: the button names no count")
	assert_true(s._queue_pulse, "and it pulses: the next fight is waiting")
	s._select(ms[2])
	assert_false(s._queue_pulse, "until the player does something else")
	s.free()


## The engage badge (Ryan, 24 November: "The skirmish number label needs to change to a red icon
## that looks more engage-ey ... The info panel should indicate that icon with the number for
## machines involved in that fight"): the board gives each machine the place of its fight in the
## map's queue, and a machine in no fight none; the fight's marks stay up while ENGAGE's own moves
## play (the engage pulse "shouldn't disappear during a move animation").
func test_each_machine_in_a_fight_wears_its_place_in_the_queue() -> void:
	var s := _screen()
	var b := s.battle
	var ms := b.mechs()
	var packs: Array = []
	for sq in b.field.packs():
		if not sq.is_boss:
			packs.append(sq)
	_engage(b, packs[0], ms[0])
	_engage(b, packs[1], ms[1])
	assert_true(b.order(ms[0], packs[0]) and b.order(ms[1], packs[1]), "each machine ordered onto a pack")
	s._refresh()
	var n := OrdersBoard.fight_numbers(b)
	assert_eq([int(n.get(ms[0].id, 0)), int(n.get(ms[1].id, 0))], [1, 2], "each machine its fight's place, as the map numbers the packs")
	assert_false(n.has(ms[2].id), "a machine in no fight wears none")
	var rows := s._board._rows()
	assert_eq([int(rows[0]["fight"]), int(rows[1]["fight"]), int(rows[2]["fight"])], [1, 2, 0], "the board's rows carry it")
	# ENGAGE's moves playing: the next fight and the queue stay drawn.
	s._engaging = true
	s._map._blocking = true
	s._map._anim_queue = [[[ms[0].id, [ms[0].pos, ms[0].pos]]]]
	s._refresh()
	assert_true(s._map.is_blocking(), "a move holding the hands plays")
	assert_false(s._map.attack.is_empty(), "the next fight's pulse stays through ENGAGE's moves")
	assert_true(s._map.fights_through, "and the map draws the fights' marks through them")
	s._engaging = false
	s._refresh()
	assert_true(s._map.attack.is_empty(), "the enemy's turn playing hides them until it has")
	s._map._anim_queue = []
	s.free()


## A shell wall stands on the highest ground outside its corner (Ryan, 25 November: "Raised terrain
## looks weird next to the shell"): a cliff's or a crag's footing raises the end beside it, and an end
## with nothing raised outside it stands at the shell's own level.
func test_a_shell_wall_stands_on_the_ledge_beside_it() -> void:
	var s := _screen()
	var m: BattleMapView = s._map
	var map: BattleMap = s.battle.field.map
	var inside := {}
	for h in map.shell_hexes():
		inside[h] = true
	for r in map.rift_hexes:
		inside[r] = true
	var shell: Vector2i = map.shell_hexes()[0]
	var out := Vector2i(-999, -999)
	for n in Hex.neighbors(shell):
		if map.has(n) and not inside.has(n):
			out = n
			break
	assert_ne(out, Vector2i(-999, -999), "a shell hex with ground outside it")
	var corner: Vector2 = m.base(shell).lerp(m.base(out), 0.5)   # the shared edge's middle stands for its corners
	var flat := m._ledge(shell, corner, inside)
	var was_t: int = map.terrain_of(out)
	var was_look := str(map.wall_look.get(out, ""))
	map.terrain[out] = BattleMap.Terrain.MOUNTAIN
	map.wall_look[out] = "cliffs"
	var raised := m._ledge(shell, corner, inside)
	assert_eq(flat, 0.0, "nothing raised outside: the shell's own level")
	assert_eq(raised, float(DomainGround.RANGE_LOOKS["cliffs"]["lift"]) * DomainGround.scale_of(BattleMapView.HEX_SIZE), "beside a cliff: on its top")
	map.terrain[out] = was_t
	if was_look.is_empty():
		map.wall_look.erase(out)
	else:
		map.wall_look[out] = was_look
	s.free()


## A battle's screen on a map of one shape, the heights its ground would stand at read from a table
## the test lays: the headless map has no 3D ground, and the shell asks it how high each hex stands.
## The table is freed by the test, off the map first.
func _screen_on(kind: String) -> Array:
	var b := Battle.new(3)
	b.map_kind = kind
	var db := ContentDB.load_default()
	b.setup([db.make_mech("badger"), db.make_mech("kite")], "meadow")
	var screen: BattleScreen = load("res://game/battle/battle_screen.tscn").instantiate()
	screen.setup(b)
	return [screen, Map3D.new()]


## Every hex outside the shell's seven and beside one of them, once each.
func _outside_the_shell(map: BattleMap) -> Array:
	var seven := map.shell_hexes()
	var out: Array = []
	for h in seven:
		for n in Hex.neighbors(h):
			if map.has(n) and not seven.has(n) and not map.rift_hexes.has(n) and not out.has(n):
				out.append(n)
	return out


## A stretch of the wall stands on the edge its hex shares with the neighbour outside, however far
## down the glass that neighbour's ground is drawn (Ryan, 22 December: "I see this kind of broken
## shield too often"): beside a gorge the edge was found by where the chasm's floor shows, so a
## stretch stood on an inner edge and left its own open.
func test_a_gorge_beside_the_shell_never_breaks_its_wall() -> void:
	var made := _screen_on("river")
	var screen: BattleScreen = made[0]
	var heights: Map3D = made[1]
	var m: BattleMapView = screen._map
	var map: BattleMap = screen.battle.field.map
	var was_left := MapOrient.wall_left
	var deep := Map3D.height_of_step(-2) * cos(deg_to_rad(Map3D.PITCH)) * BattleMapView.HEX_SIZE / Map3D.HEX_WORLD
	for left in [true, false]:
		MapOrient.wall_left = left
		m.set_field(screen.battle.field)
		m._map3d = heights
		var ends := func() -> Array: return m._shell_walls(map).map(func(w: Dictionary) -> Array: return [w["plate"], w["a"], w["b"]])
		var level: Array = ends.call()
		var edges := 0
		for h in map.shell_hexes():
			for n in Hex.neighbors(h):
				edges += 1 if _outside_the_shell(map).has(n) else 0
		assert_eq(level.size(), edges, "a stretch for each edge the seven share with the field outside")
		for n in _outside_the_shell(map):
			heights._lift[n] = deep
			assert_eq(ends.call(), level, "a chasm at %s moves no stretch (%s)" % [str(n), "wall left" if left else "wall bottom"])
			heights._lift.erase(n)
		m._map3d = null
	MapOrient.wall_left = was_left
	heights.free()
	screen.free()


## A trial look's ring stands on the seal's own ground: what is raised in front of a corner, down the
## glass, lifts a foot onto its top, and what is raised behind it, or sunk, never moves it.
func test_a_trial_look_climbs_only_what_is_raised_in_front_of_it() -> void:
	var made := _screen_on("river")
	var screen: BattleScreen = made[0]
	var heights: Map3D = made[1]
	var m: BattleMapView = screen._map
	var map: BattleMap = screen.battle.field.map
	m._map3d = heights
	var level: Array = ShellLooks.new(m)._geometry(map)["ring"]
	var climbed := 0
	for n in _outside_the_shell(map):
		for lift in [12.0, -60.0]:
			heights._lift[n] = lift
			var ring: Array = ShellLooks.new(m)._geometry(map)["ring"]
			assert_eq(ring.size(), level.size(), "the same chain whatever stands or falls beside it")
			for i in range(ring.size()):
				var p: Vector2 = ring[i]["p"]
				var in_front := m.base(n).distance_to(p) < BattleMapView.HEX_SIZE * 1.05 and m.base(n).y > p.y
				var want: float = lift if in_front and lift > 0.0 else 0.0
				climbed += 1 if want > 0.0 else 0
				assert_eq((level[i]["at"] as Vector2).y - (ring[i]["at"] as Vector2).y, want, "corner %d beside %s at %.0f" % [i, str(n), lift])
			heights._lift.erase(n)
	assert_true(climbed > 0, "and some of it was in front")
	m._map3d = null
	heights.free()
	screen.free()


func test_the_rift_shell_cracks_a_plate_a_fracture_and_bursts_at_the_rupture() -> void:
	# The rift's shell over the seven hexes beside it (the bible's pacing row; built 16 November): a
	# plate cracked for each Fracture earned, the shell burst at the Rupture. What the map finds
	# already cracked or broken shows as it is; what changes while it watches plays.
	var b := Battle.new(3)
	var db := ContentDB.load_default()
	b.setup([db.make_mech("badger"), db.make_mech("kite")], "meadow")
	var screen: BattleScreen = load("res://game/battle/battle_screen.tscn").instantiate()
	screen.setup(b)
	var map: BattleMapView = screen._map
	assert_true(map._shell_up and map._shell_cracked == 0, "whole and standing as the battle opens")
	assert_true(map._shell_crack_at.is_empty() and map._shell_burst_at < 0.0, "nothing played for what it found")
	b.fractures = 1
	screen._refresh()
	assert_eq(map._shell_cracked, 1, "a Fracture cracks a plate")
	assert_true(map._shell_crack_at.has(0), "and its crack plays")
	b.fractures = b.thresholds.size()
	b.rupture()
	screen._refresh()
	assert_false(map._shell_up, "the Rupture breaks the shell")
	assert_true(map._shell_burst_at >= 0.0, "and its burst plays")
	assert_true(b.field.shell.is_empty(), "and the seven are open to the machines")
	screen.free()


## The shell's trial looks (Ryan, 22 December: "I wonder if we can try a few different ideas for
## what it should look like - not just as hex borders, even"; "Yes mock them all up"): the wall is
## the game's and stands unless a debug build's setting, or RIFTGATE_SHELL_LOOK, names another; a
## look spends its share of the seven a Fracture, ends first, six by the last Fracture before the
## Rupture and the boss's own hex left for it.
func test_a_trial_look_spends_its_share_of_the_seven_a_fracture() -> void:
	if not OS.get_environment("RIFTGATE_SHELL_LOOK").is_empty():
		return
	assert_eq(str(Settings.DISPLAY_DEFAULTS["shell_look"]), "wall", "the wall is the game's")
	assert_eq(Settings.SHELL_LOOKS[0], "wall", "and the first of the looks")
	assert_eq(Settings.shell_look(), "wall", "it stands while nothing asks for another")
	var was = Settings.display.get("shell_look", "wall")
	Settings.display["shell_look"] = "a castle"
	assert_eq(Settings.shell_look(), "wall", "a look that is none of them asks for nothing")
	Settings.display["shell_look"] = "pylons"
	assert_eq(Settings.shell_look(), "pylons" if OS.is_debug_build() else "wall", "a debug build's setting stands one of the five")
	Settings.display["shell_look"] = was
	for need in [3, 4, 5]:
		assert_eq(ShellLooks.spent_hexes(0, need), 0, "whole as the battle opens (%d)" % need)
		assert_eq(ShellLooks.spent_hexes(need - 1, need), 6, "six spent by the last Fracture before the Rupture (%d)" % need)
		for k in range(1, need):
			assert_true(ShellLooks.spent_hexes(k, need) > ShellLooks.spent_hexes(k - 1, need), "every Fracture spends something (%d of %d)" % [k, need])
		var taken: Dictionary = ShellLooks.spent(need - 1, need, BattleMapView.SHELL_CRACK_ORDER)
		assert_eq(taken.size(), 6, "each spent hex is named once (%d)" % need)
		assert_false(taken.has(3), "the boss's hex, the middle of the seven, is the Rupture's own (%d)" % need)
		var first: Dictionary = ShellLooks.spent(1, need, BattleMapView.SHELL_CRACK_ORDER)
		assert_true(first.has(0), "the first Fracture takes an end (%d)" % need)
		for place in first:
			assert_eq(int(first[place]), 0, "and what it took is its own")
	assert_eq(ShellLooks.ends_first(3), [0, 2, 1], "three in turn: the ends, then the middle")
	assert_eq(ShellLooks.ends_first(5), [0, 4, 1, 3, 2], "and five")


## What a trial look stands on the field: found from the seven's own outer edge, the same stretches
## the wall is built on, as one chain from one end of the rift's row to the other; each piece has its
## place down the glass, what it covers and how it is drawn. The pylons are one a Fracture the
## Rupture takes, the lightning chained through those still standing; the bramble keeps the middle
## of a hex something stands on clear. The dome's are the next test's.
func test_a_trial_look_stands_its_pieces_round_the_seven() -> void:
	if not OS.is_debug_build() or not OS.get_environment("RIFTGATE_SHELL_LOOK").is_empty():
		return
	var b := Battle.new(3)
	var db := ContentDB.load_default()
	b.setup([db.make_mech("badger"), db.make_mech("kite")], "meadow")
	var screen: BattleScreen = load("res://game/battle/battle_screen.tscn").instantiate()
	screen.setup(b)
	var map: BattleMapView = screen._map
	var was = Settings.display.get("shell_look", "wall")
	var need := b.thresholds.size()
	assert_eq(map._shell_need, need, "the map is told the Fractures the Rupture takes")
	var looks := map._shell_painter()
	var g := looks._geometry(b.field.map)
	var ring: Array = g["ring"]
	assert_eq(ring.size(), map._shell_walls(b.field.map).size() + 1, "one chain, end to end, over every stretch the wall has")
	for v in ring:
		var on_a_hex := false
		for h in b.field.map.shell_hexes():
			for c in MapOrient.corners(map.base(h), BattleMapView.HEX_SIZE):
				on_a_hex = on_a_hex or (c as Vector2).distance_to(v["p"]) < 1.0
		assert_true(on_a_hex, "every corner of the ring is a corner of one of the seven")
	for look in ShellLooks.LOOKS:
		assert_true(Settings.SHELL_LOOKS.has(look), "%s is a look the setting offers" % look)
	assert_eq(Settings.SHELL_LOOKS.size(), ShellLooks.LOOKS.size() + 1, "the wall and the five")
	# The pylons: one a Fracture, two anchors, the lightning from post to post.
	Settings.display["shell_look"] = "pylons"
	map._ring_t = 100.0
	var now := map._shell_now()
	assert_eq([int(now["count"]), int(now["need"])], [0, need], "the look counts the battle's own Fractures")
	var whole: Array = looks.items(b.field.map, now, "pylons")
	assert_eq(whole.size(), need + 2 + need + 1, "a pylon a Fracture, an anchor at each end, and a stroke between each pair")
	for it in whole:
		assert_true(it.has("y") and it.has("rect") and it["draw"] is Callable, "each piece has its place, what it covers and how it is drawn")
	b.fractures = 1
	screen._refresh()
	map._shell_crack_at[0] = map._ring_t - 10.0   # fallen long since
	var after: Array = looks.items(b.field.map, map._shell_now(), "pylons")
	assert_eq(after.size(), whole.size() - 1, "a Fracture fells a pylon: its stump stands, and the lightning skips it")
	# Where they stand, in either view: a corner each, in order along the ring so the lightning
	# never doubles back, none at an end of it, and none straight in front of the boss's own hex.
	var was_left := MapOrient.wall_left
	for left in [true, false]:
		MapOrient.wall_left = left
		map.set_field(b.field)
		var gv := looks._geometry(b.field.map)
		var boss := map.base(b.field.map.shell_hexes()[3])
		for many in [3, 4, 5]:
			var view_name := "%d, %s" % [many, "wall left" if left else "wall bottom"]
			var last := 0
			for i in range(many):
				var corner := looks._corner_at(gv, (float(i) + 0.5) / float(many))
				assert_true(corner > last, "each pylon further along the ring than the last, clear of its first end (%s)" % view_name)
				last = corner
				var foot: Vector2 = gv["ring"][corner]["p"]
				assert_false(absf(foot.x - boss.x) < BattleMapView.HEX_SIZE * 0.25 and foot.y > boss.y, "no pylon stands over the boss (%s)" % view_name)
			assert_true(last < (gv["ring"] as Array).size() - 1, "and clear of its other end (%s)" % view_name)
	MapOrient.wall_left = was_left
	map.set_field(b.field)
	# The bramble: its clumps on every hex, less the middle of a hex something stands on (and a cache's front).
	Settings.display["shell_look"] = "bramble"
	var held := {}
	for u in b.field.units:
		if b.field.map.shell_hexes().has(u.pos):
			held[u.pos] = true
	for c in map.caches_shown():
		if b.field.map.shell_hexes().has(c["pos"]):
			held[c["pos"]] = true
	map._shell_crack_at[0] = map._ring_t - 10.0
	var canes: Array = looks.items(b.field.map, map._shell_now(), "bramble").filter(func(it: Dictionary) -> bool: return (it["draw"] as Callable).get_method() == "_draw_cane")
	var thicket := 7 * ShellLooks.CLUMPS
	assert_true(canes.size() <= thicket - held.size() and canes.size() >= thicket - held.size() * 2, "every hex wears its clumps, the middle of a held hex clear (%d of %d, %d held)" % [canes.size(), thicket, held.size()])
	# The ground's pools: one a hex, painted once.
	var pool: Dictionary = looks._pool(g, 0)
	assert_true(pool["body"] is Texture2D and pool["veins"] is Texture2D and pool["stain"] is Texture2D, "a pool has its body, its veins and its stain")
	assert_true(looks._pool(g, 0) == pool, "and is painted once")
	# The Rupture: every look is gone with the seal.
	b.fractures = need
	b.rupture()
	screen._refresh()
	map._ring_t += BattleMapView.SHELL_BURST_S + 0.1
	assert_true(map._shell_now().is_empty(), "the Rupture takes a look as it takes the wall")
	Settings.display["shell_look"] = was
	screen.free()


## The dome is a field round the seven and the rift that comes apart as it curves over, "so it doesn't
## actually cover the rift visually" (Ryan, 24 December), in either view: no part of it reaches the
## vortex, it covers nothing standing outside it, and what it seals is behind its near side.
func test_the_dome_covers_neither_the_rift_nor_what_stands_outside_it() -> void:
	var b := Battle.new(3)
	var db := ContentDB.load_default()
	b.setup([db.make_mech("badger"), db.make_mech("kite")], "meadow")
	var screen: BattleScreen = load("res://game/battle/battle_screen.tscn").instantiate()
	screen.setup(b)
	var map: BattleMapView = screen._map
	var ground := b.field.map
	var seven := ground.shell_hexes()
	var looks := map._shell_painter()
	var was_left := MapOrient.wall_left
	for left in [true, false]:
		MapOrient.wall_left = left
		map.set_field(b.field)
		var view_name := "wall left" if left else "wall bottom"
		var g := looks._geometry(ground)
		var foot := looks._dome_foot(g)
		var line: PackedVector2Array = foot["grid"]
		assert_true(line[0].distance_to(line[line.size() - 1]) < 0.01, "its foot is closed (%s)" % view_name)
		for h in seven + ground.rift_hexes:
			assert_true(Geometry2D.is_point_in_polygon(map.base(h), line), "round every one of the seven and the rift's five (%s)" % view_name)
		var ends: PackedFloat32Array = foot["ends"]
		assert_eq(ends.size(), seven.size() + 1, "a stretch of it to each of the seven, for the Fractures to take (%s)" % view_name)
		for i in range(1, ends.size()):
			assert_true(ends[i] > ends[i - 1] and ends[i] < float(foot["length"]), "in order round the rift (%s)" % view_name)
		var shape := looks._dome_shape(g)
		assert_true(is_same(looks._dome_shape(g), shape), "its shape is found once (%s)" % view_name)
		assert_true((shape["held"] as PackedVector2Array).has(map.base(seven[3])), "it comes apart lower in front of the boss (%s)" % view_name)
		var pieces: Array = shape["pieces"]
		var nearest := INF
		for v in shape["mesh"][Mesh.ARRAY_VERTEX]:
			for piece in pieces:
				if (piece["src"] as Rect2).has_point(v):
					nearest = minf(nearest, ((piece["at"] as Rect2).position + (v - (piece["src"] as Rect2).position) * ShellLooks.PX).distance_to(g["eye"]))
		assert_true(nearest > ShellLooks.HEX * 2.0, "no part of it reaches the vortex: %.0f map pixels from its eye at the nearest (%s)" % [nearest, view_name])
		var still := {"need": 3, "count": 0, "cracked": {}, "crack_at": {}, "burst": -1.0}
		var standing: Array = looks.items(ground, still, "dome")
		assert_eq(standing.size(), pieces.filter(func(p: Dictionary) -> bool: return p["near"]).size(), "its near side takes its place among what stands (%s)" % view_name)
		assert_eq(looks.draw_ground(ground, still, "dome").size(), pieces.size() - standing.size(), "and the rest is laid down before the overlays (%s)" % view_name)
		for h in seven:
			for n in Hex.neighbors(h):
				if ground.has(n) and not (g["inside"] as Dictionary).has(n):
					for it in standing:
						assert_false((it["rect"] as Rect2).has_point(map.center(n)) and float(it["y"]) >= map.center(n).y, "what stands outside it is drawn over it (%s, %s)" % [n, view_name])
		if not left:
			var boss := map.center(seven[3])
			assert_true(standing.any(func(it: Dictionary) -> bool: return (it["rect"] as Rect2).has_point(boss + Vector2(0.0, ShellLooks.HEX)) and float(it["y"]) > boss.y), "the boss stands behind its near side")
		var flying := still.duplicate()
		flying["burst"] = 0.3
		var thrown: Array = looks.items(ground, flying, "dome")
		for i in range(thrown.size()):
			assert_true((thrown[i]["rect"] as Rect2).get_center().distance_to(g["mouth"]) > (standing[i]["rect"] as Rect2).get_center().distance_to(g["mouth"]), "the Rupture throws each piece out from the mouth (%s)" % view_name)
	var before := looks._dome_shape(looks._geometry(ground))
	b.mechs()[0].pos = seven[0]
	assert_false(is_same(looks._dome_shape(looks._geometry(ground)), before), "and in front of whatever else comes to stand inside, its shape found again for it")
	MapOrient.wall_left = was_left
	screen.free()


## A debug build's BARRIER DEMO runs the shell through its Fractures and its Rupture over and over,
## as RIFTGATE_SHELL_DEBUG does, so a look is judged running: a trial look a Fracture at a time
## through all but the last, which is the Rupture's own, then its burst, then nothing for a beat.
func test_the_barrier_demo_runs_a_look_through_its_fractures_and_its_rupture() -> void:
	if not OS.is_debug_build() or not OS.get_environment("RIFTGATE_SHELL_LOOK").is_empty() or BattleMapView.SHELL_DEBUG:
		return
	var b := Battle.new(3)
	var db := ContentDB.load_default()
	b.setup([db.make_mech("badger"), db.make_mech("kite")], "meadow")
	var screen: BattleScreen = load("res://game/battle/battle_screen.tscn").instantiate()
	screen.setup(b)
	var map: BattleMapView = screen._map
	var was_look = Settings.display.get("shell_look", "wall")
	var was_demo = Settings.display.get("shell_demo", false)
	assert_false(bool(Settings.DISPLAY_DEFAULTS["shell_demo"]), "the demo is off as the game ships")
	Settings.display["shell_look"] = "ground"
	Settings.display["shell_demo"] = true
	var need := b.thresholds.size()
	var every := ShellLooks.DEBUG_EVERY
	map._ring_t = every * 0.5
	assert_eq(int(map._shell_now()["count"]), 0, "whole first")
	for k in range(1, need):
		map._ring_t = every * (float(k) + 0.5)
		var now := map._shell_now()
		assert_eq(int(now["count"]), k, "then a Fracture at a time (%d)" % k)
		assert_true(float(now["burst"]) < 0.0, "standing still")
		assert_eq((now["cracked"] as Dictionary).size(), ShellLooks.spent_hexes(k, need), "its share of the seven spent")
	map._ring_t = every * float(need) + 0.2
	assert_true(float(map._shell_now()["burst"]) >= 0.0, "then the Rupture, its burst playing")
	map._ring_t = every * (float(need) + 1.9)
	assert_true(map._shell_now().is_empty(), "then nothing for a beat")
	map._ring_t = every * (float(need) + 2.5)
	assert_eq(int(map._shell_now()["count"]), 0, "and round again")
	Settings.display["shell_demo"] = false
	assert_true(map._shell_up and int(map._shell_now()["count"]) == 0, "off, the battle's own shell shows")
	Settings.display["shell_look"] = was_look
	Settings.display["shell_demo"] = was_demo
	screen.free()


## EXECUTE ends the action of every machine it moves (Ryan, 16 November: "if an attack wasn't
## ordered, it cannot attack ... Once execute is run, the action is forfeit (barring undo, of
## course)"): the machine in hand is let go, a pack beside where it stopped cannot be ordered on,
## and UNDO gives the action back with the move.
func test_execute_lets_the_machine_go_and_its_action_is_over() -> void:
	var s := _screen()
	var b := s.battle
	var a: Unit = b.mechs()[0]
	var a0 := a.pos
	var sq: Unit = b.field.packs()[0]
	# A move that ends beside a pack.
	var stop := Vector2i(-9999, -9999)
	s._on_hex_tapped(a.pos)
	for h in s._map.destinations.keys():
		for n in Hex.neighbors(h):
			if b.field.can_stand(sq, n) and b.field.unit_at(n) == null:
				stop = h
				sq.pos = n
				break
		if stop != Vector2i(-9999, -9999):
			break
	assert_true(stop != Vector2i(-9999, -9999), "a move that ends beside a pack")
	sq.behaviour = "push"
	s._select(a)
	s._on_hex_tapped(stop)
	assert_eq(s._map.selected, a, "laid, the machine stays in hand for an attack from the waypoint")
	assert_false(s._map.threat.is_empty(), "its reach for one drawn")
	s._on_main_button()
	assert_eq(a.pos, stop, "the move played")
	assert_eq(s._map.selected, null, "the machine let go")
	assert_true(s._map.destinations.is_empty() and s._map.threat.is_empty(), "nothing lit")
	assert_eq(b.actions_left(a), 0, "its action over")
	s._on_hex_tapped(a.pos)
	s._on_hex_tapped(sq.pos)
	assert_eq(b.order_of(a), null, "the pack beside it cannot be ordered on")
	assert_true(s._resolve_btn.disabled, "nothing to execute")
	s._select(null)
	s._refresh()
	assert_eq(s._resolve_btn.text, "END TURN", "no fight waiting")
	s._on_undo()
	assert_eq(s._map.shown[a.id][0], a0, "UNDO takes the execute back, the machine where it stood")
	assert_eq(b.actions_left(a), 1, "and gives the action back")
	s.free()


## Every move of a gauge flashes it, the gate's loss loudest (Ryan, 9 December: "The fracture,
## spawn, and rift meters don't draw enough attention when they change. Might need a colour
## highlight or flash or something, especially the gate health"): a box of the rift filling, the
## meter rising, the gate struck (its plate flooding in the loss colour and shaking, the hit falling
## from it as a number); the first sight is no move.
func test_every_move_of_a_gauge_flashes_it_and_the_gate_s_loss_loudest() -> void:
	var s := _screen()
	var b := s.battle
	var top: TopBar = s._top
	top._process(0.0)
	top._process(0.0)
	assert_true(top._flash.is_empty(), "first sight: nothing flashes")
	b.field.rift_pressure += 1
	top._process(0.05)
	assert_true(top._flash.has("rift"), "a box of the rift filling flashes its gauge")
	b.field.gate_hp -= 4
	top._process(0.05)
	assert_true(top._flash.has("gate"), "the gate struck flashes")
	assert_eq(top._flash_col.get("gate", Color.BLACK), Palette.LOSS, "in the loss colour")
	assert_true(top._shake >= 0.0, "its plate shakes")
	assert_eq(top._hits.map(func(h: Array) -> int: return int(h[0])), [4], "and the hit falls from it as its number")
	b.field.gate_hp += 4
	top._process(0.05)
	assert_false(top._flash_col.has("gate"), "mended, it flashes in its own colour")
	for i in range(40):
		top._process(0.1)
	assert_true(top._flash.is_empty() and top._hits.is_empty() and top._shake < 0.0, "and all of it settles")
	s.free()


## The fight's outcome over a battle carries its summary above BACK TO THE FIELD (Ryan, 9 December:
## "Fracture should be shown as a growing meter in the 'return to the field' popup after a skirmish
## (along with salvage and anathema) as a post skirmish summary"): the meter stands where it stood,
## then grows to what the fight pays, its numbers counting up to the salvage and the Anathema; BACK
## then leaves the battle's meter where the summary's stands.
func test_the_fights_outcome_shows_its_summary_the_meter_growing_to_what_it_pays() -> void:
	var s := _screen()
	var b := s.battle
	var m: Unit = b.mechs()[0]
	var sq: Unit = b.field.packs()[0]
	_engage(b, sq, m)
	s._refresh()
	s._on_hex_tapped(m.pos)
	s._on_hex_tapped(sq.pos)
	s._on_hex_tapped(sq.pos)
	s._on_main_button()
	var screen: SkirmishScreen = s._skirmish
	assert_true(screen._outcome_extra is FightSummary, "the outcome carries the fight's summary")
	var summary: FightSummary = screen._outcome_extra
	var bar: TopBar = summary._meter
	assert_true(bar != null and bar.fractures_only, "with the meter's gauge alone")
	var before := b.meter()
	for f in screen.sk.field_foes():
		f.hp = 0
	screen._end_turn_now()
	assert_true(screen._outcome.visible, "the outcome shows")
	var worth := ContentDB.worth_of(sq.squad)
	var dropped := 0
	for d in b.fight_drops():
		dropped += int(d["salvage"])
	assert_eq(summary.earned(), {"menace": worth, "salvage": Campaign.salvage_for(b.menace_killed + worth) - Campaign.salvage_for(b.menace_killed) + dropped, "meter": worth + Battle.pack_bonus()}, "it reads what the fight pays, what its fallen dropped among it")
	assert_eq(summary._drops.get_child_count(), b.fight_drops().size(), "a line for each drop")
	assert_eq(summary._salvage.text, Templates.say("hud.gain", {"n": 0}), "its numbers count up from nothing")
	bar._process(0.0)
	summary._process(0.1)
	bar._process(0.1)
	assert_eq(bar.shown("meter"), float(before), "the meter stands a moment where it stood")
	for i in range(8):
		summary._process(0.1)
		bar._process(0.1)
	assert_eq(bar.preview_meter, float(before + worth + Battle.pack_bonus()), "then grows toward what the fight leaves it")
	assert_true(bar.shown("meter") > float(before), "rising")
	assert_true(bar._flash.has("fractures"), "flashing as it grows")
	for i in range(40):
		summary._process(0.1)
		bar._process(0.1)
	assert_eq(summary._salvage.text, Templates.say("hud.gain", {"n": int(summary.earned()["salvage"])}), "the salvage counted up")
	assert_eq(summary._anathema.text, Templates.say("hud.gain", {"n": FightSummary.pips(worth)}), "and the Anathema, in pips")
	assert_eq(bar.shown("meter"), float(before + worth + Battle.pack_bonus()), "the meter arrived")
	s._on_skirmish_back()
	assert_eq(b.meter(), before + worth + Battle.pack_bonus(), "and BACK leaves the battle's meter where the summary's stood")
	assert_eq([FightSummary.pips(300), FightSummary.pips(150), FightSummary.pips(25)], ["3", "1.5", "0.25"], "pips whole or to the hundredth")
	s.free()


## The round's overlay carries the rift's gauge, centred under ROUND N (Ryan, 9 December: "Rift
## should appear as a centered meter on the map round overlay, growing as the ring grows"): the
## turn's box filling on the seam's clock, from where the turn began to where its tick took the
## pressure; a tick that fills the beat fills every box, the rift sending. END TURN hands it the
## turn's tick, the beat's boxes past a peak.
func test_the_rounds_overlay_carries_the_rifts_gauge_growing_as_the_seam_grows() -> void:
	var s := _screen()
	var b := s.battle
	var f := b.field
	s._round_rift = {"from": 2, "to": 3, "boxes": 6}
	s._show_round(1.2)
	var plate: Control = s._round_plate
	var rift: RoundRift = null
	for c in plate.get_children():
		if c is RoundRift:
			rift = c
	assert_true(rift != null, "the overlay carries the rift's gauge")
	assert_eq([rift.from, rift.to, rift.boxes, rift.grow], [2.0, 3.0, 6, 1.2], "the turn's tick, on the seam's clock")
	assert_true(absf(rift.position.x + rift.size.x * 0.5 - plate.size.x * 0.5) < 1.0, "centred on the plate")
	assert_true(s._round_rift.is_empty(), "the tick is read once")
	assert_eq(rift.shown(), 2.0, "it stands where the turn began")
	rift._process(0.6)
	assert_true(absf(rift.shown() - 2.5) < 0.01, "half way through the seam's growth, the box half full (%.3f)" % rift.shown())
	rift._process(0.7)
	assert_eq(rift.shown(), 3.0, "and full as the seam stops")
	assert_false(rift.peaked(), "short of the beat, no peak")
	s._round_rift = {"from": 5, "to": 6, "boxes": 6}
	s._show_round(1.2)
	var peak: RoundRift = null
	for c in s._round_plate.get_children():
		if c is RoundRift:
			peak = c
	peak._process(2.0)
	assert_true(peak.peaked() and peak.shown() == 6.0, "a tick that fills the beat fills every box")
	# END TURN hands the overlay the turn's tick.
	var before := f.rift_pressure
	var beat := f.rift_pressure_max
	s._on_end_turn()
	assert_eq(s._round_rift, {"from": before, "to": before + 1, "boxes": beat}, "a turn's tick, from where the pressure stood")
	var s2 := _screen()
	var f2 := s2.battle.field
	f2.rift_pressure = f2.rift_pressure_max - 1
	var beat2 := f2.rift_pressure_max
	s2._on_end_turn()
	assert_true(s2.battle.last_spawned, "the tick peaked")
	assert_eq(s2._round_rift, {"from": beat2 - 1, "to": beat2, "boxes": beat2}, "past a peak, the beat's boxes filled")
	s.free()
	s2.free()
