extends SceneTree

## The choice of front with every battle won: the campaign's own engine (Campaign), each battle
## it starts ended as a win, so what is read is the ceiling a squad that never loses plays under:
## how often a gate chooses the front, the cities that fall, and how many domains, and which,
## are beaten before the finale. Prints its tables; writes nothing.
##   perl -e 'alarm 2700; exec @ARGV' godot --headless --path . -s tools/front_model.gd -- --seeds 200
## Options: --seeds N (40), --seed S (1, the first), --trace SEED (one run's fronts, battle by
## battle, for the player --guard N --pick any|oldest|chase|<a domain's id>; 1 and chase).
##
## A player is two rules. Its guard: a front whose gate holds `guard` points of the Convergence
## or fewer is fought first, the lowest gate among them (1 fights only what falls if left this
## once, 2 keeps every gate a point clear of that). Its pick past the guard: "any" a front at
## random, "oldest" the lowest gate, "chase" the front whose lead domain stands nearest its
## final (a final first, then the most of its bosses beaten), or a domain's id, the fronts that
## domain leads before any other and the lowest gate where it leads none.

var seeds := 40
var first_seed := 1
var trace := 0
var trace_guard := 1
var trace_pick := "chase"
var _db: ContentDB


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		match args[i]:
			"--seeds":
				i += 1
				seeds = int(args[i])
			"--seed":
				i += 1
				first_seed = int(args[i])
			"--trace":
				i += 1
				trace = int(args[i])
			"--guard":
				i += 1
				trace_guard = int(args[i])
			"--pick":
				i += 1
				trace_pick = args[i]
		i += 1
	_db = ContentDB.load_default()
	if trace > 0:
		_play(trace, trace_guard, trace_pick, true)
		quit()
		return
	var domains: Array = _db.factions.keys()
	print("The choice of front with every battle won: %d runs from seed %d, a row a player.\n" % [seeds, first_seed])
	print("| Guard | Pick | Cities fallen a run | Fronts a gate chose, by the Convergence's tier | Domains beaten: runs with 0, 1, 2, 3, 4 | Mean |")
	print("|---|---|---|---|---|---|")
	var any_by_domain := {}
	for guard in [1, 2]:
		for pick in ["any", "oldest", "chase"]:
			var r := _many(guard, pick)
			print("| %d | %s | %.2f | %s | %s | %.2f |" % [guard, pick, float(r["fallen"]) / seeds, _shares(r["forced"], r["picks"]), ", ".join(r["hist"].map(func(n) -> String: return str(n))), float(r["beaten"]) / seeds])
			if pick == "any":
				any_by_domain[guard] = r["by_domain"]
	print("\nA domain aimed at, against the same runs with the front picked at random:\n")
	print("| Guard | Domain | Beaten when aimed at | Beaten when the front is any | Domains beaten a run when aimed at | Cities fallen a run |")
	print("|---|---|---|---|---|---|")
	for guard in [1, 2]:
		for d in domains:
			var r := _many(guard, str(d))
			print("| %d | %s | %d%% | %d%% | %.2f | %.2f |" % [guard, str(_db.factions[d].get("name", d)), roundi(100.0 * int(r["by_domain"].get(d, 0)) / seeds), roundi(100.0 * int(any_by_domain[guard].get(d, 0)) / seeds), float(r["beaten"]) / seeds, float(r["fallen"]) / seeds])
	quit()


func _shares(forced: Array, picks: Array) -> String:
	var out: Array = []
	for t in range(forced.size()):
		out.append("%d%%" % roundi(100.0 * forced[t] / maxi(1, picks[t])))
	return ", ".join(out)


func _many(guard: int, pick: String) -> Dictionary:
	var out := {"fallen": 0, "beaten": 0, "hist": [0, 0, 0, 0, 0], "forced": [0, 0, 0], "picks": [0, 0, 0], "by_domain": {}}
	for s in range(first_seed, first_seed + seeds):
		var r := _play(s, guard, pick, false)
		out["fallen"] += int(r["fallen"])
		var won: Array = r["beaten"]
		out["beaten"] += won.size()
		out["hist"][mini(won.size(), 4)] += 1
		for d in won:
			out["by_domain"][d] = int(out["by_domain"].get(d, 0)) + 1
		for t in range(3):
			out["forced"][t] += r["forced"][t]
			out["picks"][t] += r["picks"][t]
	return out


## One run: every battle it starts is won. Returns the domains beaten, the cities fallen and,
## by the Convergence's tier, the fronts fought and those the guard chose.
func _play(seed_value: int, guard: int, pick: String, say: bool) -> Dictionary:
	var team: Array = Campaign.draft_choices(_db, seed_value).slice(0, Campaign.START_MACHINES)
	var run := Campaign.new(seed_value, team)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value * 977 + 1
	var forced := [0, 0, 0]
	var picks := [0, 0, 0]
	var steps := 0
	while run.state != Campaign.OVER and steps < 60:
		steps += 1
		while not run.rewards.is_empty():
			run.take(0)
		if run.finale_due():
			break
		var fronts := run.fronts()
		if fronts.is_empty():
			if not run.pass_turn():
				break
			if say:
				print("  %2d left: no front, a stand-down" % run.convergence_left())
			continue
		var urgent: Array = fronts.filter(func(id) -> bool: return run.turns_to_fall(str(id)) <= guard)
		var by_gate := not urgent.is_empty()
		var id := _lowest(run, urgent) if by_gate else _pick(run, fronts, pick, dice)
		var t := mini(run.tier(), 2)
		picks[t] += 1
		if by_gate:
			forced[t] += 1
		if say:
			var words: Array = []
			for fid in fronts:
				var f: Dictionary = run.front(str(fid))
				words.append("%s %d%s holds %d" % [str(f["faction"]), int(run.bosses_beaten.get(str(f["faction"]), 0)), " FINAL" if bool(f["final"]) else "", run.turns_to_fall(str(fid))])
			var pf: Dictionary = run.front(id)
			print("  %2d left: [%s] -> %s%s%s" % [run.convergence_left(), "; ".join(words), str(pf["faction"]), " FINAL" if bool(pf["final"]) else "", "  (the gate's)" if by_gate else ""])
		var uids: Array = run.ready_machines().map(func(m) -> int: return m.uid).slice(0, Campaign.SQUAD)
		var b := run.start_battle(id, uids)
		if b == null:
			break
		b.outcome = Battle.Outcome.VICTORY
		b.state = Battle.State.DONE
		run.finish_battle()
	if say:
		print("  beaten: %s; bosses beaten %s; cities fallen %d" % [str(run.finals_won), str(run.bosses_beaten), run.fallen_count()])
	return {"beaten": run.finals_won.duplicate(), "fallen": run.fallen_count(), "forced": forced, "picks": picks}


func _lowest(run: Campaign, fronts: Array) -> String:
	var best := str(fronts[0])
	for id in fronts:
		if run.cities[id].gate < run.cities[best].gate:
			best = str(id)
	return best


func _pick(run: Campaign, fronts: Array, pick: String, dice: RandomNumberGenerator) -> String:
	match pick:
		"any":
			return str(fronts[dice.randi_range(0, fronts.size() - 1)])
		"oldest":
			return _lowest(run, fronts)
		"chase":
			var best := ""
			var score := -1
			for id in fronts:
				var f: Dictionary = run.front(str(id))
				var s := 100 if bool(f["final"]) else int(run.bosses_beaten.get(str(f["faction"]), 0))
				if s > score or (s == score and run.cities[id].gate < run.cities[best].gate):
					score = s
					best = str(id)
			return best
	var led: Array = fronts.filter(func(id) -> bool: return str(run.front(str(id))["faction"]) == pick)
	return _lowest(run, led if not led.is_empty() else fronts)
