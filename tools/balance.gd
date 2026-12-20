extends SceneTree

## The balance runner: every chassis alone, the default team, and each maker's team of three
## (5 October: an escort such as the Puffin reads only on a team that carries it), against
## every pack a faction sends through the rift, played by each rung of the policy ladder
## over many seeds. Writes docs/balance.md (and a JSON of every cell with --json) and prints it.
##   perl -e 'alarm 900; exec @ARGV' godot --headless --path . -s tools/balance.gd -- --seeds 200
## Options: --seeds N (200), --policies random,greedy (those two by default; blind and planner
## are the rungs the coordination gap is read between, the planner at about four greedy
## fights' time each, so it is run on the team rows: --rows team,... --policies blind,planner),
## --out path (docs/balance.md),
## --json path (none), --cool-above N (a persona that keeps each machine's heat under N percent of its maximum,
## venting early and holding a hot spend above it; 0, the default, cools only against an overheat),
## --overheat N (a what-if: an overheat burns N hull a point of heat past the maximum, where the
## engine burns one; Skirmish.overheat_scale, 30 October) and --overheat-corrupt N (a what-if:
## every overheat Corrupts the component that took the gauge past the maximum, N stacks),
## --pilot chassis=N (a what-if: that chassis gains N heat as each round opens, the Whip
## Scorpion's pilot light; Skirmish.pilot, 3 November), --shield-ahead (a persona valuing a shield left standing by the blows it turns next round),
## --refit SPEC (the refit pass's what-ifs over its model, which is content
## since 10 November, sim/refit.gd: "regen=N" or "regen=half" a flat shield regen in place of each
## chassis's own; "cooling=N" an offset; "hotter=N" every weapon N heat more; "barrier=cooldownN" or
## "barrier=heatN" a price on the Barrier basic, "barrier=none" the Armoured basic in its slot on
## every stock die; comma-separated),
## --damage F (every machine's blows scaled by F through a loadout modifier, to read a
## damage scale before the content is rewritten to it; 1.0 is the content as it stands),
## --rows id,id (only these rows, by the ids the JSON names: a chassis id, "team", "minerva
## team", "team:badger+kite"), --packs id,id (only these packs, by the ids the JSON
## names, "treant x1", "meadow formation" (tier one's; "meadow formation tier 2" and "tier 3"
## the ladder's, beside a cell for every recolour, "goblin_guard x4", since 28 October),
## "finale", --packs rating (the rating read, 16 November: every composition and boss at the --tiers
## given, tier one by default, fought by squads of exactly its threat rating drawn in turn from the
## --team pool, the six certain tier ones by default, its hull lost a share of a four's hull beside
## the budget; --seeds a squad, --domains narrows; printed or written to --out; no matrix),
## --packs promise (the promise read, the long wall brief section 5: every patrol, formation and
## elite composition at each tier it names, fought by the default four machines cut to its threat rating, one
## short and one over, into its own report, printed or written to --out; no matrix), --packs curve (the
## curve read for the formation pass, 7 November: every such composition against the four cut to every
## size from one to four, each cell's band and hull, its weight, ramp gate and the bands it shares with
## its peers, printed or written to --out; no matrix; with it --team id,id,id,id reads another team in
## that cut order, a light machine first for the rating of one, a tier's chassis for its compositions,
## and --tiers 1,2, --sizes patrol,formation, --domains meadow,waste and --ids a,b narrow the read, 9 November),
## "<elite composition> tier 2" with --packs elites (every elite composition at each tier
## it names, its elites scaled as a battle scales them; 4 November), or "big" for every big fight and
## "rank_and_file" for the rest: 22 October, so the planner's gap reads the big fights alone),
## --team id,id (repeatable: a row of exactly those machines,
## any number of them, so pairs and fours can be read beside the trios; an id may carry its branch
## picks after an @ and a tier after a #, nemesis#3 the tier's lift with no pick, 25 November; one
## of each chassis, a team naming one twice refused unless --repeat-chassis asks the what-if, never
## the default: Ryan, 27 November), --pack foe:n[+foe:n]
## (repeatable, 26 October: a composed pack beside the spawn lists', one foe type times a
## strength or several together, a front and a back in one fight, so the fight-size spectrum
## can be read: "goblin:3", "goblin:4+mandragora:2"; its id is "pack:" and the spec), --module id (every row
## run twice, as it stands and beside it with that module fitted to every machine, both in the
## one report with a section of their differences; 11 October, the Booster against the
## Databank; the twin rows since 21 October),
## --bump stat:N, repeatable (N more of a stat on every machine: hull, shield, armour, heat
## for the maximum, cooling, or damage for N more on every blow; the price of a stat, read
## against a run without it), --nopassive (every chassis without its passive, for what the
## passives are worth), --set path=json, repeatable (one content value replaced for this
## run only, e.g. components/vulcan_beam/face/keywords=[]; never validated, for a knock-out
## or a what-if, never a way to change content), --fit chassis=module,module, repeatable (those
## modules fitted to every machine of that chassis in every row, up to its slots: a late-game
## fit no stock carries, read beside --set loadouts; 23 October, the endgame fours),
## --noparty (the matrix without the party's cells, 21 October: each bench hero's final, the
## hero with its domain's first pack in the other columns as the campaign fields it, and the
## finale's line of each domain's first bench hero promoted, beside the packs by default),
## --powers (7 December: the greedy and the planner play every cell again with two of the
## commander's powers, each seed its pair, dealt in blocks of as many seeds as powers so every power
## comes twice a block (_power_pair: whole blocks deal them evenly); the win rates gain a figure for
## each, and a section reads every power's lift against the same seeds bare and how often the bot
## used it; the foes stay sized against the squad alone),
## --trace "<row id>|<pack id>|<policy>|<seed>" (play that one fight and print its log
## instead of the matrix; ids as the JSON names them, e.g. "kite|brute x4|greedy|3"; with
## --powers, the seed's pair in hand),
## --part i/n (21 October: run only every n-th cell from the i-th, counting from 0 and refused
## out of range, into the --json path and no report, so n processes share the matrix on n
## cores) and --merge a.json,b.json (the report from those parts' cells, with the same options
## the parts ran under; the time it prints is the longest part's):
##   for i in 0 1 2 3; do godot ... -s tools/balance.gd -- --part $i/4 --json part$i.json & done; wait
##   godot ... -s tools/balance.gd -- --merge part0.json,part1.json,part2.json,part3.json
##
## Read the bands, not the numbers: a pack random play beats is too easy; a pack greedy
## play cannot beat is a wall; a cell where the two rungs land together holds no decision.
## Pick share is the balance signal for components: one nobody spends is dead, one spent
## every time is the whole die.

const OUT := "res://docs/balance.md"

const GAP_MIN_WIN := 25   # the coordination gap reads a big fight only where both rungs win this percent or more
var seeds := 200
var policies: Array[int] = [Policy.RANDOM, Policy.GREEDY]
var out_path := OUT
var json_path := ""
var cool_above := 0
var shield_ahead := false
var guard_weight := 1.0   # --guard: a block's worth to the bot, as a share (Policy.guard_weight); 0.05 is the aggressor
var trace := ""
var with_powers := false    # --powers: every cell of a rung that uses them played again with a pair of the commander's powers (7 December)
var damage_scale := 1.0   # the player's blows, scaled; a question asked of the matrix, never written to content here
var only_rows: Array = []   # --rows: the row ids to run, all when empty
var boss_tiers := false     # --boss-tiers: every boss at tiers two and three, with its escort and alone (2 November)
var only_packs: Array = []  # --packs: the pack ids to run ("big" and "rank_and_file" for the two kinds), all when empty
var custom_teams: Array = []  # --team: extra rows, each a list of chassis ids; the curve read's team when one is given
var repeat_chassis := false   # --repeat-chassis: a --team may name a chassis twice, a what-if the game never fields (one of each chassis, 27 November)
var only_tiers: Array = []    # --tiers: the curve read's tiers (1 to 3), all when empty
var only_sizes: Array = []    # --sizes: the curve read's sizes (patrol, formation, elite), all when empty
var only_domains: Array = []  # --domains: the curve read's domains, all when empty
var only_ids: Array = []      # --ids: the curve read's compositions by id, all when empty
var refit_spec := ""          # --refit: the refit pass's what-if laid over the loaded content (sim/refit.gd)
var refit_notes: Array[String] = []   # what it changed, for a report's head
var custom_packs: Array = []  # --pack: extra packs, each a spec "foe:n+foe:n"
var fit_module := ""        # --module: a module fitted to every machine of every row
var bumps: Array = []       # --bump: [stat, amount] pairs given to every machine
var no_passive := false     # --nopassive: every chassis stripped of its passive
var party := true           # the party's cells (each bench hero's final, the finale's line); --noparty drops them
var unmeasured: Array = []  # chassis the engine cannot field yet (a planned passive or locked piece): no row, no trio
var edits: Array = []       # --set: "path=json" content replacements for this run only
var fits: Dictionary = {}   # --fit: chassis id -> the module ids fitted to every machine of it
var part := -1              # --part i/n: this process runs the cells whose place in the matrix is i modulo n
var parts := 1
var bad_part := ""         # a --part out of range (i from 0 to n-1), refused before any fight
var merge: Array = []       # --merge: the parts' JSON paths to build the report from

var db: ContentDB
var rows: Array = []      # {id, name, chassis: [ids]}
var packs: Array = []     # {id, name, foe, strength}
var cells: Dictionary = {}   # "row|pack|policy" -> aggregate


func _init() -> void:
	_parse_args()
	if not bad_part.is_empty():
		push_error("--part %s: a part is i/n with i from 0 to n-1 (0/4 to 3/4)" % bad_part)
		quit(1)
		return
	# One of each chassis (Ryan, 27 November): a --team naming one twice is a what-if, asked for
	# with --repeat-chassis and never the default, in every read that takes a team.
	for t in custom_teams:
		if not repeat_chassis and ContentDB.one_of_each_chassis(t).size() < (t as Array).size():
			push_error("--team: %s names a chassis twice; a roster holds one of each (pass --repeat-chassis for the what-if)" % ",".join(PackedStringArray(t)))
			quit(1)
			return
	db = ContentDB.load_default()
	if not db.load_errors.is_empty():
		push_error("content did not load: " + "\n".join(db.load_errors))
		quit(1)
		return
	if not refit_spec.is_empty():
		# The refit pass's what-ifs (git show 0031c913:docs/briefs/refit_pass.md): a flat regen, a cooling offset,
		# hotter weapons or a price on the Barrier basic laid over this run's content, before any
		# --set, so an edit may still move one of its numbers.
		refit_notes = Refit.apply(db, Refit.parse(refit_spec))
	for e in edits:
		var err := _apply_edit(str(e))
		if not err.is_empty():
			push_error("--set %s: %s" % [e, err])
			quit(1)
			return
	if no_passive:
		for id in db.chassis.keys():
			db.chassis[id]["passive"] = null
	if only_packs.has("promise"):
		quit(_promise())
		return
	if only_packs.has("curve"):
		quit(_curve())
		return
	if only_packs.has("rating"):
		quit(_rating())
		return
	_build_matrix()
	if not fit_module.is_empty() and not db.modules.has(fit_module):
		push_error("no module '%s' (modules: %s)" % [fit_module, ", ".join(db.modules.keys())])
		quit(1)
		return
	for cid in fits.keys():
		var bad: Array = Array(fits[cid]).filter(func(m) -> bool: return not db.modules.has(str(m)))
		if not db.chassis.has(cid) or not bad.is_empty():
			push_error("--fit %s: no chassis or no module %s" % [cid, ", ".join(bad)])
			quit(1)
			return
	if not only_rows.is_empty():
		rows = rows.filter(func(r) -> bool: return only_rows.has(r["id"]))
	if not only_packs.is_empty():
		packs = packs.filter(func(p) -> bool: return only_packs.has(p["id"]) or (only_packs.has("big") and _is_big(p)) or (only_packs.has("rank_and_file") and not _is_big(p)) or (only_packs.has("elites") and bool(p.get("elite", false))))
	# --module: every row beside its twin wearing the module, in one report (21 October).
	if not fit_module.is_empty():
		var twinned: Array = []
		for r in rows:
			twinned.append(r)
			var t: Dictionary = r.duplicate(true)
			t["id"] = "%s+%s" % [r["id"], fit_module]
			t["name"] = "%s + %s" % [r["name"], str(db.modules[fit_module].get("name", fit_module))]
			t["module"] = fit_module
			twinned.append(t)
		rows = twinned
	if not trace.is_empty():
		quit(_trace_one())
		return
	var t0 := Time.get_ticks_msec()
	var fights := 0
	var secs := 0.0
	if not merge.is_empty():
		var got := _merge_parts()
		if got.is_empty():
			quit(1)
			return
		fights = int(got["fights"])
		secs = float(got["secs"])
	else:
		# Every row and pack in one order, so a part's share is the same whichever process asks;
		# a part takes both policies of a pair, so the greedy cells, the slow ones, spread evenly.
		var at := -1
		for r in rows:
			for p in packs:
				at += 1
				if part >= 0 and at % parts != part:
					continue
				for k in policies:
					var bare: Array = []   # each seed's result, for the powered cell's lifts
					cells[_key(r, p, k)] = _run_cell(r, p, k, false, bare)
					fights += seeds
					if with_powers and Policy.uses_powers(k):
						cells[_powered_key(r, p, k)] = _run_cell(r, p, k, true, bare)
						fights += seeds
		secs = (Time.get_ticks_msec() - t0) / 1000.0
	if part >= 0:
		var pj := FileAccess.open(json_path, FileAccess.WRITE)
		if pj == null:
			push_error("--part writes its cells to --json, and cannot write '%s'" % json_path)
			quit(1)
			return
		pj.store_string(JSON.stringify({"seeds": seeds, "part": "%d/%d" % [part, parts], "fights": fights, "secs": secs, "cells": cells}, "  "))
		pj.close()
		print("wrote part %d/%d to %s: %d fights in %.1f s" % [part, parts, json_path, fights, secs])
		quit(0)
		return
	var report := _report(fights, secs)
	print(report)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % out_path)
		quit(1)
		return
	f.store_string(report)
	f.close()
	if not json_path.is_empty():
		var j := FileAccess.open(json_path, FileAccess.WRITE)
		if j != null:
			j.store_string(JSON.stringify({"seeds": seeds, "rows": rows, "packs": packs, "cells": cells}, "  "))
			j.close()
	print("wrote %s: %d fights in %.1f s (%.0f a second)" % [out_path, fights, secs, fights / maxf(0.001, secs)])
	quit(0)


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var a: String = args[i]
		var v: String = args[i + 1] if i + 1 < args.size() else ""
		match a:
			"--seeds":
				seeds = maxi(1, int(v))
				i += 1
			"--policies":
				policies.clear()
				for name in v.split(","):
					for k in Policy.KIND_NAMES.keys():
						if Policy.KIND_NAMES[k] == name.strip_edges():
							policies.append(k)
				i += 1
			"--out":
				out_path = v
				i += 1
			"--json":
				json_path = v
				i += 1
			"--damage":
				damage_scale = maxf(0.05, float(v))
				i += 1
			"--cool-above":
				cool_above = clampi(int(v), 0, 100)
				i += 1
			"--pilot":
				var kv := v.split("=")
				Skirmish.pilot[kv[0]] = int(kv[1]) if kv.size() > 1 else 1
				i += 1
			"--overheat":
				Skirmish.overheat_scale = clampi(int(v), 1, 10)
				i += 1
			"--shield-ahead":
				shield_ahead = true
			"--repeat-chassis":
				repeat_chassis = true
			"--guard":
				guard_weight = clampf(float(v), 0.0, 1.0)
				i += 1
			"--overheat-corrupt":
				Skirmish.overheat_corrupt = clampi(int(v), 0, 10)
				i += 1
			"--refit":
				refit_spec = v
				i += 1
			"--rows":
				only_rows = Array(v.split(","))
				i += 1
			"--boss-tiers":
				boss_tiers = true
			"--packs":
				only_packs = Array(v.split(","))
				i += 1
			"--team":
				custom_teams.append(Array(v.split(",")))
				i += 1
			"--tiers":
				only_tiers.clear()
				for t in v.split(","):
					only_tiers.append(int(t))
				i += 1
			"--sizes":
				only_sizes = Array(v.split(","))
				i += 1
			"--domains":
				only_domains = Array(v.split(","))
				i += 1
			"--ids":
				only_ids = Array(v.split(","))
				i += 1
			"--pack":
				custom_packs.append(v.strip_edges())
				i += 1
			"--module":
				fit_module = v
				i += 1
			"--bump":
				var bp := v.split(":")
				if bp.size() == 2:
					bumps.append([bp[0], int(bp[1])])
				i += 1
			"--nopassive":
				no_passive = true
			"--noparty":
				party = false
			"--set":
				edits.append(v)
				i += 1
			"--fit":
				var fv := v.split("=")
				if fv.size() == 2:
					fits[fv[0]] = Array(fv[1].split(","))
				i += 1
			"--trace":
				trace = v
				i += 1
			"--powers":
				with_powers = true
			"--part":
				# A part counts from 0 (0/4 to 3/4). One out of range is refused, never clamped: a
				# clamped 4/4 runs 3/4's cells twice and leaves 0/4's unrun.
				var pp := v.split("/")
				if pp.size() == 2 and pp[0].is_valid_int() and pp[1].is_valid_int() and int(pp[1]) > 0 and int(pp[0]) >= 0 and int(pp[0]) < int(pp[1]):
					parts = int(pp[1])
					part = int(pp[0])
				else:
					bad_part = v
				i += 1
			"--merge":
				merge = Array(v.split(","))
				i += 1
		i += 1


## The parts' cells into this run's (--merge): each part's JSON read back, its numbers made
## whole again where the runner counts (JSON reads every number as a float), the fights summed
## and the time the longest part's. Empty when a part is missing, ran on other seeds, or
## leaves a cell of the matrix unrun.
func _merge_parts() -> Dictionary:
	var fights := 0
	var secs := 0.0
	for path in merge:
		var text := FileAccess.get_file_as_string(str(path))
		var data = JSON.parse_string(text) if not text.is_empty() else null
		if not (data is Dictionary):
			push_error("--merge: cannot read the part '%s'" % path)
			return {}
		if int(data.get("seeds", 0)) != seeds:
			push_error("--merge: '%s' ran %d seeds a cell, this run %d" % [path, int(data.get("seeds", 0)), seeds])
			return {}
		var src: Dictionary = data.get("cells", {})
		for key in src.keys():
			cells[key] = _whole(src[key])
		fights += int(data.get("fights", 0))
		secs = maxf(secs, float(data.get("secs", 0.0)))
	for r in rows:
		for p in packs:
			for k in policies:
				for key in [_key(r, p, k), _powered_key(r, p, k)]:
					if not cells.has(key) and (key == _key(r, p, k) or (with_powers and Policy.uses_powers(k))):
						push_error("--merge: no part ran %s" % key)
						return {}
	return {"fights": fights, "secs": secs}


## A cell read back from JSON with its counts whole again: every number an int but the two
## running percentages the runner sums as floats.
static func _whole(v, key: String = ""):
	if v is Dictionary:
		var out := {}
		for k in v.keys():
			out[k] = _whole(v[k], str(k))
		return out
	if v is float:
		return v if key in ["hull_lost_pct", "hull_lost_sq", "foes_killed_pct", "heat_peak", "forgone", "end_heat", "bare_lost_pct"] else int(roundf(v))
	return v


## Rows: each chassis alone, then the starting team, then each maker's team (its first three
## machines in content order, for every maker with three; decided 5 October, so that a machine
## whose kit is for its allies, the Puffin's allies-only Prow Projector, is read at all: alone
## it can never spend it). Packs: every distinct foe and strength a faction's spawn list
## names, then each faction's boss alone.
func _build_matrix() -> void:
	for id in db.chassis.keys():
		if not db.chassis_runnable(str(id)):
			unmeasured.append(str(db.chassis[id].get("name", id)))
			continue
		rows.append({"id": str(id), "name": str(db.chassis[id].get("name", id)), "chassis": [str(id)]})
	var team: Array = db.default_team()
	rows.append({"id": "team", "name": "Team (%s)" % ", ".join(_names(team)), "chassis": team})
	for mk in db.makers.keys():
		var own: Array = []
		for id in db.chassis.keys():
			if str(db.chassis[id].get("maker", "")) == str(mk) and db.chassis_runnable(str(id)):
				own.append(str(id))
		if own.size() < 3:
			continue
		var trio: Array = own.slice(0, 3)
		rows.append({"id": "%s team" % mk, "name": "%s team (%s)" % [str(db.makers[mk].get("name", mk)), ", ".join(_names(trio))], "chassis": trio})
	# --team rows (13 October): any machines together, to read pairs and fours beside the trios.
	for ids in custom_teams:
		var team_ids: Array = []
		for id in ids:
			var cid := str(id).strip_edges()   # a chassis id, with its branch picks after an @ (mole@glacial, macaque@duelist+duelist), as a Frame's kit in the main menu fields them, and a tier after a # (_entry)
			if not db.chassis.has(_entry(cid)["id"]):
				push_error("--team: no chassis '%s' (chassis: %s)" % [cid, ", ".join(db.chassis.keys())])
				quit(1)
				return
			team_ids.append(cid)
		if team_ids.is_empty():
			continue
		rows.append({"id": "team:" + "+".join(team_ids), "name": "Team (%s)" % ", ".join(_names(team_ids)), "chassis": team_ids})
	for fac in db.factions.keys():
		for entry in db.spawn_table(fac, 1):
			var pid := "%s x%d" % [entry[0], entry[1]]
			if _has_pack(pid) or not db.foes.has(entry[0]):
				continue
			packs.append({"id": pid, "name": "%s x%d" % [str(db.foes[entry[0]].get("name", entry[0])), entry[1]], "foe": str(entry[0]), "strength": int(entry[1])})
	# The ladder's recolours (the ladder's brief, F; 28 October): a rank-and-file cell for every
	# recolour at its strength in its own tier's list, beside today's cells.
	for fac in db.factions.keys():
		for t in [2, 3]:
			for entry in db.spawn_table(fac, t):
				var fid := str(entry[0])
				if not db.foes.has(fid) or int(db.foes[fid].get("tier", 1)) != t:
					continue
				var pid := "%s x%d" % [fid, entry[1]]
				if not _has_pack(pid):
					packs.append({"id": pid, "name": "%s x%d" % [str(db.foes[fid].get("name", fid)), entry[1]], "foe": fid, "strength": int(entry[1])})
	for fac in db.factions.keys():
		for boss in db.bosses_of(str(fac)):
			if _has_pack(boss + " x1"):
				continue
			packs.append({"id": boss + " x1", "name": str(db.foes[boss].get("name", boss)), "foe": boss, "strength": 1})
	# --pack cells (26 October, the foes' fresh start): a composed pack, one foe type times a
	# strength (a plain cell, so a massive one reads as big and a small one does not), or
	# several together in one fight (a mix, read as a big fight like a formation).
	for spec in custom_packs:
		var mix: Array = []
		var names: Array[String] = []
		for part_spec in str(spec).split("+"):
			var bits := part_spec.strip_edges().split(":")
			var fid := bits[0].strip_edges()
			var n := int(bits[1]) if bits.size() > 1 else 1
			if not db.foes.has(fid) or n < 1:
				push_error("--pack %s: no foe '%s' or no strength (foes: %s)" % [spec, fid, ", ".join(db.foes.keys())])
				quit(1)
				return
			mix.append([fid, n])
			names.append("%s x%d" % [str(db.foes[fid].get("name", fid)), n])
		if mix.is_empty() or _has_pack("pack:" + str(spec)):
			continue
		if mix.size() == 1:
			packs.append({"id": "pack:" + str(spec), "name": names[0], "foe": str(mix[0][0]), "strength": int(mix[0][1])})
		else:
			packs.append({"id": "pack:" + str(spec), "name": " + ".join(names), "foe": "", "strength": 0, "mix": mix})
	# The mixed cells (the to-do, 2 October): every pack a faction sends through the rift in
	# one fight, a front and a back together, which is where targeting, spillover and the
	# Databank can be read at all.
	# One a tier since the ladder (its brief, F; 28 October): "meadow formation" is tier one's,
	# as before, and "meadow formation tier 2" and "tier 3" the lists of those tiers.
	for fac in db.factions.keys():
		for t in [1, 2, 3]:
			var mix: Array = []
			var names: Array[String] = []
			for entry in db.spawn_table(fac, t):
				if db.foes.has(entry[0]):
					mix.append([str(entry[0]), int(entry[1])])
					names.append("%s x%d" % [str(db.foes[entry[0]].get("name", entry[0])), int(entry[1])])
			if mix.size() < 2:
				continue
			var tier_id := "" if t == 1 else " tier %d" % t
			var tier_name := "" if t == 1 else ", tier %d" % t
			packs.append({"id": fac + " formation" + tier_id, "name": "%s formation%s (%s)" % [str(db.factions[fac].get("name", fac)), tier_name, ", ".join(names)], "foe": "", "strength": 0, "mix": mix})
	# A boss at a tier (2 November, the escorts' read; --boss-tiers): "<boss> tier 2" and "tier 3"
	# field the boss at the tier's numbers (ContentDB.scale_boss, its parts with it) beside its
	# own escort composition, and "<boss> tier 2 alone" the boss scaled with no escort, so the
	# pair reads what the escort adds. Tier one is the plain boss cell.
	if boss_tiers:
		for fac in db.factions.keys():
			for boss_id in db.bosses_of(str(fac)):
				for t in [2, 3]:
					var esc := db.escort_composition(str(fac), t, boss_id)
					var mix: Array = [[boss_id, 1]]
					var names: Array[String] = []
					for m in esc.get("members", []):
						mix.append([str(m[0]), int(m[1])])
						names.append("%s x%d" % [str(db.foes[m[0]].get("name", m[0])), int(m[1])])
					var bname := str(db.foes[boss_id].get("name", boss_id))
					packs.append({"id": "%s tier %d" % [boss_id, t], "name": "%s, tier %d (%s)" % [bname, t, ", ".join(names) if not names.is_empty() else "alone"], "foe": "", "strength": 0, "mix": mix, "tier": t - 1})
					packs.append({"id": "%s tier %d alone" % [boss_id, t], "name": "%s, tier %d, alone" % [bname, t], "foe": "", "strength": 0, "mix": [[boss_id, 1]], "tier": t - 1})
	# The elites' cells (4 November, Ryan: "Are the domain elites more or less balanced?"; --packs
	# elites): every elite composition, a domain's own and the wanderers', at each tier it names,
	# its elites at the tier's numbers as a battle fields them (ContentDB.foes_for scales every
	# elite as it scales a boss) and its rank and file as content has them: "<composition> tier N".
	if only_packs.has("elites"):
		var seen: Array[String] = []
		for fac in db.factions.keys():
			for t in [1, 2, 3]:
				for c in db.elite_compositions(str(fac), t) + db.wandering_compositions(t):
					var cid := str(c["id"])
					var pid := "%s tier %d" % [cid, t]
					if seen.has(pid):
						continue
					seen.append(pid)
					var mix: Array = []
					var names: Array[String] = []
					for m in c["members"]:
						mix.append([str(m[0]), int(m[1])])
						names.append("%s x%d" % [str(db.foes[m[0]].get("name", m[0])), int(m[1])])
					packs.append({"id": pid, "name": "%s, tier %d (%s)" % [cid, t, ", ".join(names)], "foe": "", "strength": 0, "mix": mix, "tier": t - 1, "elite": true})
	# The party's cells (21 October, the bible's section 9; --noparty drops them): each bench hero's final as
	# the campaign fields it, the hero with its domain's first pack in the other columns, and
	# the finale's line, a column a domain, each domain's first bench hero promoted.
	if party:
		var line: Array = []
		var called: Array[String] = []
		for fac in db.factions.keys():
			var spawn := db.spawn_table(fac, 1)
			var bench := db.bench_of(str(fac))
			for h in bench:
				var mix: Array = [[h, 1]]
				var beside := ""
				if not spawn.is_empty():
					mix.append([str(spawn[0][0]), Skirmish.DEFAULT_COLUMNS - 1])
					beside = " (with %s x%d)" % [str(db.foes[spawn[0][0]].get("name", spawn[0][0])), Skirmish.DEFAULT_COLUMNS - 1]
				packs.append({"id": h + " final", "name": "%s's final%s" % [str(db.foes[h].get("name", h)), beside], "foe": "", "strength": 0, "mix": mix})
			var up := db.promoted_form(str(bench[0])) if not bench.is_empty() else ""
			if not up.is_empty():
				line.append([up, 1])
				called.append(str(db.foes[up].get("name", up)))
		if not line.is_empty():
			packs.append({"id": "finale", "name": "The finale (%s, promoted)" % ", ".join(called), "foe": "", "strength": 0, "mix": line})


func _names(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		var e := _entry(str(id))
		var nm := str(db.chassis[e["id"]].get("name", e["id"]))
		var notes: Array = (e["picks"] as Array).duplicate()
		if int(e["tier"]) > 0:
			notes.append("tier %d" % int(e["tier"]))
		out.append(nm if notes.is_empty() else "%s (%s)" % [nm, ", ".join(notes)])
	return out


## The pieces a row's branches remake, by the name of their form (the Obliterator's Doom Ray,
## 25 November), so the pick share names a piece as the battle log does: component id -> name,
## the row's first machine that remakes it.
func _forms(r: Dictionary) -> Dictionary:
	var out := {}
	for entry in r["chassis"]:
		var e := _entry(str(entry))
		if (e["picks"] as Array).is_empty():
			continue
		var u := db.make_mech(str(e["id"]), 1, Vector2i.ZERO, null, [], e["picks"], int(e["tier"]))
		for f in u.die.faces:
			var cid := str(f.component)
			var nm := Effects.form_name(u, cid)
			if not nm.is_empty() and not out.has(cid):
				out[cid] = nm
	return out


## A team entry read: its chassis id, its branch picks after an @ and its tier after a #
## (nemesis@breaker, nemesis#3: the machine at tier three, the tier's lift with no pick, so a
## branch's row reads beside its lift alone; 25 November). Tier 0 is the picks' own.
static func _entry(entry: String) -> Dictionary:
	var at_tier := entry.split("#")
	var parts := at_tier[0].split("@")
	return {"id": parts[0], "picks": Array(parts[1].split("+", false)) if parts.size() > 1 else [],
		"tier": int(at_tier[1]) if at_tier.size() > 1 else 0}


func _has_pack(pid: String) -> bool:
	for p in packs:
		if p["id"] == pid:
			return true
	return false


static func _key(r: Dictionary, p: Dictionary, k: int) -> String:
	return "%s|%s|%s" % [r["id"], p["id"], Policy.kind_name(k)]


## A powered cell's key (--powers): the bare cell's, its rung marked.
static func _powered_key(r: Dictionary, p: Dictionary, k: int) -> String:
	return _key(r, p, k) + "+powers"


## The commander's powers a seed brings (--powers), by id in slot order: the powers the engine runs
## (Commander.ids) dealt in blocks of a seed a power, each block pairing every power with the one a
## step further on, the step growing a block at a time, so every power comes twice a block and meets
## every other as the blocks run.
func _power_pair(seed_value: int) -> Array:
	var ids := Commander.ids(db)
	var n := ids.size()
	if n < 2:
		return ids
	var a := (seed_value - 1) % n
	var step := 1 + ((seed_value - 1) / n) % (n - 1)
	return [ids[a], ids[(a + step) % n]]


## One fight, played to its end: {sk, pol, hull_max, foes, outcome}. `pair`: the commander's powers
## it brings, by id (--powers); none by default.
func _fight(r: Dictionary, p: Dictionary, k: int, seed_value: int, pair: Array = []) -> Dictionary:
	var sk := Skirmish.new(seed_value)
	var hull_max := 0
	var uid := 0
	for entry in r["chassis"]:
		uid += 1
		var e := _entry(str(entry))   # a chassis id, its branch picks and its tier
		var cid := str(e["id"])
		var picks: Array = e["picks"]
		var fitted := str(r.get("module", ""))
		var mods: Array = Array(fits.get(cid, [])).duplicate()
		if not fitted.is_empty():
			mods.append(fitted)
		var u := db.make_mech(cid, uid, Vector2i.ZERO, null, mods, picks, int(e["tier"]))
		if not is_equal_approx(damage_scale, 1.0):
			# The scale rides on every blow as a loadout modifier, the way a number is asked
			# here, so the bot's outcomes and the resolver read the same thing.
			u.grant_passive({"id": "runner_damage_scale", "name": "Damage scale", "description": "The runner's damage scale.",
				"effects": [{"trigger": "on_attack", "effect": "multiply_damage", "value": damage_scale}]}, "runner")
		for b in bumps:
			# A bump is a question asked of the matrix, like the damage scale: a static stat
			# line, or damage on every blow, granted by the runner and never written to content.
			var eff := {"trigger": "on_attack", "effect": "add_damage", "value": b[1]} if b[0] == "damage" \
				else {"trigger": "static", "effect": "add_stat", "stat": b[0], "value": b[1]}
			u.grant_passive({"id": "runner_bump_" + str(b[0]), "name": "Bump", "description": "The runner's bump.", "effects": [eff]}, "runner")
			u.hull = u.hull_max
			u.shield = u.shield_max
		hull_max += u.hull_max
		sk.add_mech(u)
	var foes: Array = []
	if p.has("mix"):
		for entry in p["mix"]:
			for n in range(int(entry[1])):
				var f := db.make_foe(str(entry[0]))
				if p.has("tier") and (db.is_boss(str(entry[0])) or db.is_elite(str(entry[0]))):
					db.scale_boss(f, int(p["tier"]))   # a boss at its tier (2 November), an elite too (4 November), its parts below
				foes.append(f)
	else:
		for n in range(int(p["strength"])):
			foes.append(db.make_foe(p["foe"]))
	# As in a battle (30 October: the runner fielded none of them): a core's parts stand with it,
	# and a split, a summon and a regrown part call content up, so a Gel splits here as in play.
	var fielded: Array = []
	for f in foes:
		fielded.append(f)
		for part in db.parts_for(f):
			if p.has("tier") and db.is_boss(f.content_id):
				db.scale_boss(part, int(p["tier"]))   # a boss's parts at its tier, as a battle's; an elite's stand at their own (ContentDB.foes_for)
			fielded.append(part)
	sk.foe_factory = func(foe_id: String) -> Foe: return db.make_foe(foe_id) if db.foes.has(foe_id) else null
	sk.add_foes(fielded)
	if p.has("layout"):
		sk.layout = Array(p["layout"]).duplicate()   # a composition's grid, as a battle deals it (the long wall brief, section 6)
	if not pair.is_empty():
		sk.set_powers(Commander.build(pair, db))
	sk.begin()
	var pol := Policy.make(k, seed_value)
	pol.cool_above = cool_above
	pol.shield_ahead = shield_ahead
	pol.guard_weight = guard_weight
	var outcome := pol.play(sk)
	return {"sk": sk, "pol": pol, "hull_max": hull_max, "foes": foes, "outcome": outcome}


## The promise read (the long wall brief, section 5; --packs promise): every patrol, formation and
## elite composition of every domain at each tier it names, its members as content has them and
## its elites at the tier's numbers, fought by the default four machines (ContentDB.default_team)
## cut to its threat rating N, the first N in the team's order, and beside it cut to N - 1 (short)
## and to N + 1 (over, where N is under four), at the seeds given, each cell its win rate, its mean
## rounds and its mean hull lost. A boss's escort is no pack on the map and has no cell. A
## direction read beside the matrix, never a gate. Printed, and written to --out when one is given.
func _promise() -> int:
	var team: Array = db.default_team(4)
	var t0 := Time.get_ticks_msec()
	var fights := 0
	var L: Array[String] = []
	L.append("# The promise read")
	L.append("")
	var header := "| Domain | Composition | Tier | For | Short | At its rating | Over |"
	var table: Array[String] = [header, "|---|---|---|---|---|---|---|"]
	for fac in db.factions.keys():
		for t in [1, 2, 3]:
			for size in ["patrol", "formation", "elite"]:
				for c in db.compositions(str(fac), t, size):
					var mix: Array = c["members"].duplicate(true)
					var pack := {"id": "%s tier %d" % [str(c["id"]), t], "name": str(c["id"]), "foe": "", "strength": 0, "mix": mix, "tier": int(t) - 1, "layout": c["layout"]}
					var n := ContentDB.squad_of(c)
					var cells: Array[String] = []
					for cut in [n - 1, n, n + 1]:
						if cut < 1 or cut > 4 or cut > team.size():
							cells.append("")
							continue
						var row := {"id": "first %d" % cut, "name": "the first %d" % cut, "chassis": team.slice(0, cut)}
						var parts: Array[String] = []
						for k in policies:
							var a: Dictionary = _run_cell(row, pack, k)
							fights += seeds
							var f := maxi(1, int(a["fights"]))
							parts.append("%d%% · %.1f r · %d%% hull" % [_pct(a["victory"], a["fights"]), float(a["rounds"]) / f, int(roundf(float(a["hull_lost_pct"]) / f))])
						cells.append(" / ".join(parts))
					table.append("| %s | %s | %d | %d | %s | %s | %s |" % [str(db.factions[fac].get("name", fac)), str(c["id"]), int(t), n, cells[0], cells[1], cells[2]])
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	L.append("Generated by `tools/balance.gd --packs promise` on %s: %d fights in %.0f s, %d seeds a cell, policies %s, the team %s cut to each composition's threat rating (the first N in its order), one short and one over. Each cell: the win rate, the mean rounds and the mean hull lost (percent of the cut's hull), one figure set a policy. A direction, never a gate (the long wall brief, section 5)." % [
		Time.get_date_string_from_system(), fights, secs, seeds, ", ".join(_policy_names()), ", ".join(_names(team))])
	L.append("")
	L.append_array(table)
	L.append("")
	var text := "\n".join(L)
	print(text)
	if out_path != OUT:
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("cannot write %s" % out_path)
			return 1
		f.store_string(text)
		f.close()
	return 0


## The rating read (--packs rating; the anchor's every-fight-at-its-rating probe of 12 November,
## a tool beside the balance report since 16 November): every patrol, formation and elite
## composition of every domain at the tiers given (--tiers; tier one alone by default) and each
## boss with its escort at them, fought by squads of exactly as many machines as it is rated,
## drawn from a pool (--team, in the order given; by default the six tier ones every reading of
## 4-4-2 holds, the anchor's): every run of that many in the pool's order, wrapping round, so
## each machine stands in as many squads of a size as any other (six a size from a pool of six),
## each squad at the seeds given (--seeds, a squad). Each cell the win rate, the mean rounds and
## the mean hull lost as a share of a four's hull (four times the pool's mean), the hull budget's
## measure (the bible's scale row: a lone flanker a thirtieth or less, a hunter a tenth, a
## pusher's formation a twentieth, an elite a quarter), with the budget beside it. --domains
## narrows the domains. Printed, and written to --out when one is given. A direction.
const RATING_POOL := ["badger", "skua", "storm_petrel", "prairie_dog", "cassowary", "funnel_web"]
const RATING_BUDGET := {1: 100.0 / 30.0, 2: 10.0, 3: 5.0, 4: 25.0}   # percent of a four's hull, by the rating (the boss's is the elite's until its own)

func _rating() -> int:
	var pool: Array = custom_teams[0] if not custom_teams.is_empty() else RATING_POOL
	for cid in pool:
		if not db.chassis.has(_entry(str(cid))["id"]):
			push_error("--team: no chassis '%s'" % str(cid))
			return 1
	var four := 0.0
	for cid in pool:
		four += float(db.make_mech(_entry(str(cid))["id"]).hull_max)
	four = 4.0 * four / float(maxi(1, pool.size()))
	var tiers: Array = only_tiers if not only_tiers.is_empty() else [1]
	var t0 := Time.get_ticks_msec()
	var fights := 0
	var cells: Array = []   # [domain name, what, tier, rating, {policy: [won, fights, rounds, hull pct]}]
	for fac in db.factions.keys():
		if not only_domains.is_empty() and not only_domains.has(str(fac)):
			continue
		for t in tiers:
			var fights_of: Array = []   # [what, rating, pack]
			for size in ["patrol", "formation", "elite"]:
				for c in db.compositions(str(fac), int(t), size):
					fights_of.append([str(c["id"]), ContentDB.squad_of(c),
						{"id": "%s tier %d" % [str(c["id"]), int(t)], "name": str(c["id"]), "foe": "", "strength": 0, "mix": c["members"].duplicate(true), "tier": int(t) - 1, "layout": c["layout"]}])
			for boss_id in db.bosses_of(str(fac)):
				var mix: Array = [[boss_id, 1]]
				for m in db.escort_composition(str(fac), int(t), boss_id).get("members", []):
					mix.append([str(m[0]), int(m[1])])
				fights_of.append(["%s (boss)" % boss_id, ContentDB.SQUAD_BY_SIZE.get("elite", 4),
					{"id": "%s tier %d" % [boss_id, int(t)], "name": boss_id, "foe": "", "strength": 0, "mix": mix, "tier": int(t) - 1}])
			for f in fights_of:
				var n := clampi(int(f[1]), 1, mini(4, pool.size()))
				var by := {}
				for k in policies:
					var won := 0
					var played := 0
					var rounds := 0.0
					var hull := 0.0
					for start in range(pool.size()):
						var squad: Array = []
						for j in range(n):
							squad.append(pool[(start + j) % pool.size()])
						var row := {"id": "+".join(squad), "name": "+".join(squad), "chassis": squad}
						for sd in range(seeds):
							var fight := _fight(row, f[2], k, 1000 * (start + 1) + sd + 1)
							var sk: Skirmish = fight["sk"]
							var pol: Policy = fight["pol"]
							var left := 0
							for ms in sk.mechs:
								left += maxi(0, ms.unit.hull)
							played += 1
							fights += 1
							if fight["outcome"] == Skirmish.Outcome.VICTORY and not pol.stalled:
								won += 1
							rounds += pol.rounds
							hull += 100.0 * float(int(fight["hull_max"]) - left) / maxf(1.0, four)
					by[k] = [won, played, rounds, hull]
				cells.append([str(db.factions[fac].get("name", fac)), str(f[0]), int(t), n, by])
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var L: Array[String] = []
	L.append("# The rating read")
	L.append("")
	L.append("Generated by `tools/balance.gd --packs rating` on %s: %d fights in %.0f s, %d seeds a squad, policies %s, tiers %s. Every composition and every boss with its escort fought by squads of exactly as many machines as it is rated, each run of that many in the pool's order (%s), wrapping; hull lost is a share of a four's hull (%.0f, four times the pool's mean), beside the budget for its rating (a lone flanker a thirtieth, a hunter's pair a tenth, a formation a twentieth, an elite or a boss a quarter). Each cell: won, rounds, hull lost, one set a policy. A direction." % [
		Time.get_date_string_from_system(), fights, secs, seeds, ", ".join(_policy_names()), ", ".join(PackedStringArray(tiers.map(func(x) -> String: return str(x)))), ", ".join(_names(pool)), four])
	L.append("")
	L.append("| Domain | The fight | Tier | Rated | Budget | %s |" % " | ".join(_policy_names()))
	L.append("|---|---|---|---|---|%s" % "---|".repeat(policies.size()))
	for c in cells:
		var parts: Array[String] = []
		for k in policies:
			var e: Array = c[4][k]
			var nf := maxi(1, int(e[1]))
			parts.append("%d%% · %.1f r · %.1f%%" % [_pct(int(e[0]), nf), float(e[2]) / nf, float(e[3]) / nf])
		L.append("| %s | %s | %d | %d | %.1f%% | %s |" % [c[0], c[1], int(c[2]), int(c[3]), float(RATING_BUDGET.get(int(c[3]), 25.0)), " | ".join(parts)])
	L.append("")
	var text := "\n".join(L)
	print(text)
	if out_path != OUT:
		var fo := FileAccess.open(out_path, FileAccess.WRITE)
		if fo == null:
			push_error("cannot write %s" % out_path)
			return 1
		fo.store_string(text)
		fo.close()
	return 0


## The curve read (--packs curve; the formation pass, Ryan, 7 November: "we should be able to figure
## out somewhat empirically where in the tier-ramp curve that should sit, and then we have discrete
## combinations to apply data to for testing and such, we can make tables, and prune formations that
## have no place or are redundant"): every patrol, formation and elite composition of every domain
## at each tier it names, fought by the default four machines cut to every size from one to four,
## random and greedy at the seeds given. Each cell's band is the bible's reading: free (random play
## wins half its fights or more), a decision (greedy wins half or more and random less) or a wall
## (greedy wins less than half), with greedy's mean hull lost beside it. Each composition carries its
## weight (its members' own numbers added, ContentDB.weight: what its stat blocks come to beside the
## rating its menace is), its ramp gate, its threat rating, the sizes it is a decision for, and
## the compositions of its domain, size and tier whose bands match it at every size: a candidate for
## pruning. A direction read for placing variants, never a gate. Printed, and written to --out.
func _curve() -> int:
	# The team is the default four, or --team's (the formation pass, 9 November: a rating of one
	# is read by a light machine alone, a tier's compositions by a team of its tier), cut to its
	# first N; --tiers, --sizes and --domains narrow the read.
	var team: Array = custom_teams[0].duplicate() if not custom_teams.is_empty() else db.default_team(4)
	for cid in team:
		if not db.chassis.has(str(cid)):
			push_error("--team: no chassis '%s' (chassis: %s)" % [str(cid), ", ".join(db.chassis.keys())])
			return 1
	var t0 := Time.get_ticks_msec()
	var fights := 0
	var found: Array = []
	for fac in db.factions.keys():
		if not only_domains.is_empty() and not only_domains.has(str(fac)):
			continue
		for t in [1, 2, 3]:
			if not only_tiers.is_empty() and not only_tiers.has(t):
				continue
			for size in ["patrol", "formation", "elite"]:
				if not only_sizes.is_empty() and not only_sizes.has(size):
					continue
				for c in db.compositions(str(fac), t, size):
					if not only_ids.is_empty() and not only_ids.has(str(c["id"])):
						continue
					var mix: Array = c["members"].duplicate(true)
					var weight := 0
					var said: Array[String] = []
					for m in mix:
						weight += db.weight(str(m[0])) * int(m[1])
						said.append("%s ×%d" % [str(db.foes[str(m[0])].get("name", m[0])), int(m[1])])
					var pack := {"id": "%s tier %d" % [str(c["id"]), t], "name": str(c["id"]), "foe": "", "strength": 0, "mix": mix, "tier": int(t) - 1, "layout": c["layout"]}
					var bands: Array[String] = []
					var hulls: Array[String] = []
					for cut in range(1, 5):
						if cut > team.size():
							bands.append("")
							hulls.append("")
							continue
						var row := {"id": "first %d" % cut, "name": "the first %d" % cut, "chassis": team.slice(0, cut)}
						var r: Dictionary = _run_cell(row, pack, Policy.RANDOM)
						var g: Dictionary = _run_cell(row, pack, Policy.GREEDY)
						fights += 2 * seeds
						var rw := float(r["victory"]) / maxf(1.0, float(r["fights"]))
						var gw := float(g["victory"]) / maxf(1.0, float(g["fights"]))
						bands.append("free" if rw >= 0.5 else ("decision" if gw >= 0.5 else "wall"))
						# Greedy's hull lost, its rounds a fight and the fights it stalled in (the
						# bot's cap of rounds, neither side ending it), so a pusher is read by its
						# price and a stall is never read as a wall (the refit pass, 9 November).
						var gf := maxf(1.0, float(g["fights"]))
						hulls.append("%d%% · %.1f r%s" % [int(roundf(float(g["hull_lost_pct"]) / gf)), float(g["rounds"]) / gf,
							(" · %d stalled" % int(g["stalled"])) if int(g["stalled"]) > 0 else ""])
					var gate = c.get("ramp", null)
					found.append({"domain": str(db.factions[fac].get("name", fac)), "size": str(c["size"]), "tier": int(t), "id": str(c["id"]),
						"members": ", ".join(said), "weight": weight,
						"ramp": ("C%d to %d" % [int(gate[0]), int(gate[1])]) if gate is Array and (gate as Array).size() == 2 else "any",
						"rating": ContentDB.squad_of(c), "bands": bands, "hulls": hulls})
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var L: Array[String] = []
	L.append("# The curve read")
	L.append("")
	L.append("Generated by `tools/balance.gd --packs curve` on %s: %d fights in %.0f s, %d seeds a cell, random and greedy, the team %s cut to every size from one to four (its first N machines). Each cell: the band (free: random wins half or more; a decision: greedy wins half or more and random less; a wall: greedy wins less than half), greedy's mean hull lost (percent of the cut's hull), its mean rounds, and the fights it stalled in where any did. Read for: the sizes it is a decision for. Same as: the compositions of its domain, size and tier whose bands match it at every size, candidates for pruning. A direction for placing the formation pass's variants, never a gate." % [
		Time.get_date_string_from_system(), fights, secs, seeds, ", ".join(_names(team))])
	L.append("")
	var asides := ("" if refit_notes.is_empty() else "The refit what-if (`--refit %s`): %s." % [refit_spec, "; ".join(refit_notes)]) \
		+ ("" if guard_weight == 1.0 else " The fight bot's habit (`--guard`): a block at %d%% of its worth, the aggressor, which never rerolls for one." % int(round(guard_weight * 100.0)))
	if not asides.strip_edges().is_empty():
		L.append(asides.strip_edges())
	L.append("")
	L.append("| Domain | Size | Tier | Composition | Members | Weight | Ramp | Rated for | Read for | 1 | 2 | 3 | 4 | Same as |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for e in found:
		var read_for: Array[String] = []
		for k in range(4):
			if str(e["bands"][k]) == "decision":
				read_for.append(str(k + 1))
		var same: Array[String] = []
		for o in found:
			if o != e and o["domain"] == e["domain"] and o["size"] == e["size"] and o["tier"] == e["tier"] and o["bands"] == e["bands"]:
				same.append(str(o["id"]))
		var cells: Array[String] = []
		for k in range(4):
			cells.append("" if str(e["bands"][k]).is_empty() else "%s · %s" % [e["bands"][k], e["hulls"][k]])
		L.append("| %s | %s | %d | %s | %s | %d | %s | %d | %s | %s | %s | %s | %s | %s |" % [e["domain"], e["size"], e["tier"], e["id"], e["members"], e["weight"], e["ramp"], e["rating"],
			", ".join(read_for) if not read_for.is_empty() else "none", cells[0], cells[1], cells[2], cells[3], ", ".join(same)])
	L.append("")
	var text := "\n".join(L)
	print(text)
	if out_path != OUT:
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("cannot write %s" % out_path)
			return 1
		f.store_string(text)
		f.close()
	return 0


## --trace: one fight's log, with the dice as they were spent.
func _trace_one() -> int:
	var parts := trace.split("|")
	if parts.size() != 4:
		push_error("--trace wants \"<row id>|<pack id>|<policy>|<seed>\"")
		return 1
	var r: Dictionary = {}
	for row in rows:
		if row["id"] == parts[0]:
			r = row
	var p: Dictionary = {}
	for pack in packs:
		if pack["id"] == parts[1]:
			p = pack
	var k := -1
	for kind in Policy.KIND_NAMES.keys():
		if Policy.KIND_NAMES[kind] == parts[2]:
			k = kind
	if r.is_empty() or p.is_empty() or k < 0:
		push_error("unknown row, pack or policy in --trace (rows: %s; packs: %s)" % [_ids(rows), _ids(packs)])
		return 1
	var pair := _power_pair(int(parts[3])) if with_powers and Policy.uses_powers(k) else []
	var f := _fight(r, p, k, int(parts[3]), pair)
	var sk: Skirmish = f["sk"]
	print("%s vs %s, %s play, seed %s%s" % [r["name"], p["name"], parts[2], parts[3], "" if pair.is_empty() else ", powers %s" % ", ".join(PackedStringArray(pair))])
	for line in sk.log:
		print("  " + line)
	var pol: Policy = f["pol"]
	print("outcome %s after %d rounds%s; rerolls %d; overheat hull %d; spends %s%s%s" % [
		Skirmish.Outcome.keys()[f["outcome"]], pol.rounds, " (stalled)" if pol.stalled else "", pol.rerolls, pol.overheat_hull, str(pol.spends),
		"" if pol.kind != Policy.PLANNER else "; %d decisions weighed, %d spent otherwise than the greedy would" % [pol.plans, pol.plan_changes],
		"" if pair.is_empty() else "; powers used %s" % str(pol.power_uses)])
	for ms in sk.mechs:
		print("  %s: hull %d/%d, shield %d, heat %d" % [ms.unit.display_name, ms.unit.hull, ms.unit.hull_max, ms.unit.shield, ms.heat])
	return 0


static func _ids(list: Array) -> String:
	var out: Array[String] = []
	for e in list:
		out.append(str(e["id"]))
	return ", ".join(out)


## One cell: `seeds` fights of a row against a pack under one policy, summed. A bare cell writes each
## seed's result into `by_seed`; a powered one (--powers) brings each seed's pair (_power_pair) and
## reads it back, so every power's fights are summed beside the same seeds bare (`powers`: by id, the
## fights that brought it, the bot's uses, the wins and the hull lost with it and bare).
func _run_cell(r: Dictionary, p: Dictionary, k: int, powered := false, by_seed: Array = []) -> Dictionary:
	var agg := {"fights": 0, "victory": 0, "defeat": 0, "stalled": 0,
		"rounds": 0, "rounds_won": 0, "hull_lost_pct": 0.0, "mechs_lost": 0, "foes_killed_pct": 0.0,
		"overheat_hull": 0, "rerolls": 0, "spends": {}, "reach": {}, "taken": {},
		"overheats": 0, "heat_peak": 0.0, "hot_rounds": 0, "forced": 0, "forgone": 0.0, "end_heat": 0.0,
		"plans": 0, "plan_changes": 0, "actions": 0, "banked": 0, "gate_free": 0, "paints": 0, "paints_cashed": 0,
		"hull_lost_sq": 0.0,   # the squares, so a cell's spread of hull lost reads beside its mean (a swing, 3 November)
		"powers": {}}
	for s in range(seeds):
		var in_hand := _power_pair(s + 1) if powered else []
		var fight := _fight(r, p, k, s + 1, in_hand)
		var sk: Skirmish = fight["sk"]
		var pol: Policy = fight["pol"]
		var hull_max: int = fight["hull_max"]
		var foes: Array = fight["foes"]
		var outcome: int = fight["outcome"]
		agg["fights"] += 1
		if pol.stalled:
			agg["stalled"] += 1
		elif outcome == Skirmish.Outcome.VICTORY:
			agg["victory"] += 1
			agg["rounds_won"] += pol.rounds
		else:
			agg["defeat"] += 1
		agg["rounds"] += pol.rounds
		var hull := 0
		var lost := 0
		for ms in sk.mechs:
			hull += maxi(0, ms.unit.hull)
			if not ms.alive():
				lost += 1
		var lost_pct := 100.0 * (hull_max - hull) / maxi(1, hull_max)
		agg["hull_lost_pct"] += lost_pct
		agg["hull_lost_sq"] += lost_pct * lost_pct
		var won := not pol.stalled and outcome == Skirmish.Outcome.VICTORY
		if not powered:
			by_seed.append({"won": won, "lost_pct": lost_pct})
		elif s < by_seed.size():
			for id in in_hand:
				var e: Dictionary = agg["powers"].get(id, {"fights": 0, "uses": 0, "victory": 0, "bare_victory": 0, "hull_lost_pct": 0.0, "bare_lost_pct": 0.0})
				e["fights"] += 1
				e["uses"] += int(pol.power_uses.get(id, 0))
				e["victory"] += 1 if won else 0
				e["bare_victory"] += 1 if by_seed[s]["won"] else 0
				e["hull_lost_pct"] += lost_pct
				e["bare_lost_pct"] += float(by_seed[s]["lost_pct"])
				agg["powers"][id] = e
		agg["mechs_lost"] += lost
		var dead := 0
		for f in foes:
			if not f.alive():
				dead += 1
		agg["foes_killed_pct"] += 100.0 * dead / maxi(1, foes.size())
		agg["overheat_hull"] += pol.overheat_hull
		agg["rerolls"] += pol.rerolls
		# The heat report (Ryan, 13 October: spikes, not actions): the peak, the rounds near the
		# maximum, the overheats, the damaging dice held for heat, and the heat left at the end.
		agg["overheats"] += pol.overheats
		agg["heat_peak"] += pol.heat_peak_pct
		agg["hot_rounds"] += pol.hot_rounds
		agg["forced"] += pol.forced_holds
		agg["forgone"] += pol.forgone
		agg["plans"] += pol.plans
		agg["plan_changes"] += pol.plan_changes
		agg["actions"] += pol.actions_bought
		agg["banked"] += pol.banked
		agg["gate_free"] += pol.gate_free
		agg["paints"] += pol.paints
		agg["paints_cashed"] += pol.paints_cashed
		var end_heat := 0.0
		for ms in sk.mechs:
			end_heat += 100.0 * float(ms.heat) / float(maxi(1, ms.heat_max))
		agg["end_heat"] += end_heat / float(maxi(1, sk.mechs.size()))
		for c in pol.spends.keys():
			agg["spends"][c] = int(agg["spends"].get(c, 0)) + int(pol.spends[c])
		for pair in [["reach", sk.reach_tally]]:
			var src: Dictionary = pair[1]
			for rk in src.keys():
				var into: Dictionary = agg[pair[0]].get(rk, {})
				for f in src[rk].keys():
					into[f] = int(into.get(f, 0)) + int(src[rk][f])
				agg[pair[0]][rk] = into
		for rk in sk.taken_by_rank.keys():
			agg["taken"][rk] = int(agg["taken"].get(rk, 0)) + int(sk.taken_by_rank[rk])
	return agg


## One --set: a content value replaced in memory for this run, by a path through the
## loaded content ("components/<id>/face/keywords", "chassis/<id>/loadout/0") and a JSON value.
## An empty string is success; anything else says what was wrong.
func _apply_edit(e: String) -> String:
	var eq := e.find("=")
	if eq < 0:
		return "no '='"
	var path := e.substr(0, eq).split("/")
	var parsed := JSON.new()
	if parsed.parse(e.substr(eq + 1)) != OK:
		return "the value is not JSON"
	var roots := {"components": db.components, "chassis": db.chassis, "modules": db.modules, "foes": db.foes}
	if path.size() < 3 or not roots.has(path[0]):
		return "a path starts components/, chassis/, modules/ or foes/ and names a field"
	var node = roots[path[0]]
	for k in range(1, path.size() - 1):
		if node is Array and path[k].is_valid_int() and int(path[k]) < node.size():
			node = node[int(path[k])]
		elif node is Dictionary and node.has(path[k]):
			node = node[path[k]]
		else:
			return "no '%s'" % path[k]
	var last := path[path.size() - 1]
	if node is Array:
		if not last.is_valid_int() or int(last) >= node.size():
			return "no index %s" % last
		node[int(last)] = parsed.data
	elif node is Dictionary:
		node[last] = parsed.data
	else:
		return "'%s' is not a list or a record" % path[path.size() - 2]
	return ""


# ---------------------------------------------------------------- the report

func _report(fights: int, secs: float) -> String:
	var L: Array[String] = []
	L.append("# Balance")
	L.append("")
	L.append("Generated by `tools/balance.gd` on %s: %d fights in %.0f s%s, %d seeds a cell, policies %s%s%s. Do not edit by hand." % [
		Time.get_date_string_from_system(), fights, secs, "" if merge.size() < 2 else " (%d parts side by side)" % merge.size(), seeds, ", ".join(_policy_names()),
		("" if cool_above <= 0 else ", keeping heat under %d%% of the maximum" % cool_above) + ("" if Skirmish.pilot.is_empty() else ", a pilot light (%s)" % str(Skirmish.pilot)) + ("" if Skirmish.overheat_scale <= 1 else ", an overheat burning %d hull a point" % Skirmish.overheat_scale) + ("" if Skirmish.overheat_corrupt <= 0 else ", an overheat corrupting its component ×%d" % Skirmish.overheat_corrupt) + ("" if not shield_ahead else ", a standing shield valued by next round's blows") + ("" if guard_weight == 1.0 else ", a block at %d%% of its worth (the aggressor's habit)" % int(round(guard_weight * 100.0))) + ("" if _powered_policies().is_empty() else ", %s played again with two of the commander's powers" % ", ".join(_powered_policies().map(func(k) -> String: return Policy.kind_name(k)))),
		"" if is_equal_approx(damage_scale, 1.0) else ", the player's damage scaled by %.2f" % damage_scale]
		+ ("" if fit_module.is_empty() else " Each row runs beside its twin with the %s fitted to every machine." % str(db.modules[fit_module].get("name", fit_module)))
		+ ("" if bumps.is_empty() else " Every machine bumped: %s." % ", ".join(bumps.map(func(b) -> String: return "%s %+d" % [b[0], b[1]])))
		+ ("" if fits.is_empty() else " Modules fitted: %s." % "; ".join(fits.keys().map(func(c) -> String: return "%s %s" % [str(db.chassis[c].get("name", c)), ", ".join(Array(fits[c]).map(func(m) -> String: return str(db.modules[str(m)].get("name", m))))])))
		+ ("" if not no_passive else " No chassis has its passive.")
		+ ("" if unmeasured.is_empty() else " Not measured, the engine lacking their kit: %s." % ", ".join(unmeasured))
		+ ("" if edits.is_empty() else " Content changed for this run: %s." % ", ".join(edits)))
	L.append("")
	L.append("Read the bands, not the numbers. A pack random play beats is too easy; a pack greedy play cannot beat is a wall; a cell where both rungs land together holds no decision. Numbers in content are placeholders, so this is the shape of the game, not its balance.")
	L.append("")
	var win_names := _policy_names()
	for k in _powered_policies():
		win_names.append("%s with powers" % Policy.kind_name(k))
	L.append("## Win rate, %s" % " / ".join(win_names))
	L.append("")
	L.append("Percent of fights won, one figure per policy. Each row fights each pack from full hull, with its default loadout." + ("" if not with_powers else " A rung with powers brings two of the commander's powers, each seed its pair, on the same seeds as its bare figure."))
	L.append("")
	L.append(_header())
	for r in rows:
		var cell: Array[String] = ["**%s**" % r["name"]]
		for p in packs:
			var parts: Array[String] = []
			for k in policies:
				var a: Dictionary = cells[_key(r, p, k)]
				parts.append("%d" % _pct(a["victory"], a["fights"]))
			for k in _powered_policies():
				var a: Dictionary = cells[_powered_key(r, p, k)]
				parts.append("%d" % _pct(a["victory"], a["fights"]))
			cell.append(" / ".join(parts))
		L.append("| " + " | ".join(cell) + " |")
	L.append("")
	L.append_array(_rounds_report())
	var top := policies[policies.size() - 1]
	L.append("## Cost of a win, %s" % Policy.kind_name(top))
	L.append("")
	L.append("Mean rounds and mean hull lost (percent of the row's total hull), over every fight in the cell, won or not. An s marks a cell with a stalled fight (past %d rounds)." % Policy.MAX_ROUNDS)
	L.append("")
	L.append(_header())
	for r in rows:
		var cell: Array[String] = ["**%s**" % r["name"]]
		for p in packs:
			var a: Dictionary = cells[_key(r, p, top)]
			var n: int = maxi(1, a["fights"])
			var flags := ""
			if a["stalled"] > 0:
				flags += " s"
			cell.append("%.1f r, %d%% hull%s" % [float(a["rounds"]) / n, int(roundf(a["hull_lost_pct"] / n)), flags])
		L.append("| " + " | ".join(cell) + " |")
	L.append("")
	L.append_array(_heat_report(top))
	if not fit_module.is_empty():
		L.append_array(_module_report())
	L.append("## Pick share, %s" % Policy.kind_name(top))
	L.append("")
	L.append("How each row's spends divide between its components over every pack: the die's entries as the bot actually uses them. Blank spends (an empty hardpoint or a disabled component) are listed last. Rerolls are per round.")
	L.append("")
	for r in rows:
		var spends := {}
		var total := 0
		var rounds := 0
		var rerolls := 0
		var fought := 0
		var actions := 0
		var banked := 0
		var gate_free := 0
		var paints := 0
		var cashed := 0
		for p in packs:
			var a: Dictionary = cells[_key(r, p, top)]
			gate_free += int(a.get("gate_free", 0))
			paints += int(a.get("paints", 0))
			cashed += int(a.get("paints_cashed", 0))
			rounds += int(a["rounds"])
			rerolls += int(a["rerolls"])
			fought += int(a["fights"])
			actions += int(a.get("actions", 0))
			banked += int(a.get("banked", 0))
			for c in a["spends"].keys():
				spends[c] = int(spends.get(c, 0)) + int(a["spends"][c])
				total += int(a["spends"][c])
		var named: Array = []
		var blanks: Array = []
		var forms := _forms(r)
		for c in spends.keys():
			if not c in ["empty", "disabled"]:
				var charged := str(c).ends_with(" (charged)")   # a muster's spend (the Swallowtail's), apart
				var cid := str(c).trim_suffix(" (charged)")
				named.append([str(forms.get(cid, db.component_name(cid))) + (" charged" if charged else ""), spends[c], c])
		for c in ["empty", "disabled"]:
			if spends.has(c):
				blanks.append([c, spends[c]])
		named.sort_custom(func(a, b) -> bool: return a[1] > b[1] or (a[1] == b[1] and str(a[0]) < str(b[0])))   # a tie by name, so a merged run reads as a whole one
		var parts: Array[String] = []
		for e in named:
			parts.append("%s %d%%" % [e[0], _pct(e[1], total)])
		for e in blanks:
			parts.append("%s %d%%" % [e[0], _pct(e[1], total)])
		# The reroll economy (the Giant Petrel's, 30 October): an ally's action bought with the
		# team's rerolls, a fight, and what the bank carried, a round, where either happened.
		var economy := ""
		if actions > 0:
			economy += " An ally's action bought %.2f a fight." % (float(actions) / maxi(1, fought))
		if banked > 0:
			economy += " Rerolls banked %.2f a round." % (float(banked) / maxi(1, rounds))
		# The gate and the paints (the Swift's rows, 3 November): its spends a once-a-round
		# gate made Rapid, and its paints an ally's Direct weapon spend cashed while they stood.
		if gate_free > 0:
			economy += " Spends the gate made free: %d%%." % _pct(gate_free, total)
		if paints > 0:
			economy += " Paints %.2f a fight, %d%% cashed by an ally's Direct spend." % [float(paints) / maxi(1, fought), _pct(cashed, paints)]
		L.append("- **%s**: %s. Rerolls %.2f a round.%s" % [r["name"], ", ".join(parts), float(rerolls) / maxi(1, rounds), economy])
	L.append("")
	for k in _powered_policies():
		L.append_array(_powers_report(k))
	L.append_array(_reach_report(top))
	return "\n".join(L)


## Does a pack field a back rank? Indirect's premium is reaching it (Ryan, 9 October), and
## since danger close retired (22 October) it is its only one.
func _has_back_rank(p: Dictionary) -> bool:
	var ids: Array = []
	if p.has("mix"):
		for entry in p["mix"]:
			ids.append(str(entry[0]))
	else:
		ids.append(str(p["foe"]))
	for fid in ids:
		if str(db.foes.get(fid, {}).get("rank", "front")) == "back":
			return true
	return false


## Rounds to win (the stock pass, 22 October; the bible's section 2 tests): the mean rounds of
## the fights each policy won, a cell a figure each, then the coordination gap: blind play's
## rounds over the planner's where both ran (the rungs the tests name, 22 October), else the
## lowest rung's over the top's, on the big fights and on the rank and file, where both win
## often enough to read; then how often the planner spent otherwise than the greedy would.
func _rounds_report() -> Array[String]:
	var L: Array[String] = []
	L.append("## Rounds to win, %s" % " / ".join(_policy_names()))
	L.append("")
	L.append("Mean rounds of the fights won, one figure per policy, a dash where none was won. The tests (the bible's section 2): the rank and file die to a die or two, so both rungs land together there; on the big fights (a massive foe, a boss, a formation, a final) play that works the team together wins in about half the rounds blind play takes. A rung that wins a cell rarely reads its quickest fights, so the gap below counts only the cells both rungs win at least %d%% of." % GAP_MIN_WIN)
	L.append("")
	L.append(_header())
	for r in rows:
		var cell: Array[String] = ["**%s**" % r["name"]]
		for p in packs:
			var parts: Array[String] = []
			for k in policies:
				var a: Dictionary = cells[_key(r, p, k)]
				var won := int(a["victory"])
				parts.append("-" if won == 0 else "%.1f" % (float(a.get("rounds_won", 0)) / won))
			cell.append(" / ".join(parts))
		L.append("| " + " | ".join(cell) + " |")
	L.append("")
	if policies.size() >= 2:
		var low: int = policies[0]
		var top: int = policies[policies.size() - 1]
		if policies.has(Policy.BLIND) and policies.has(Policy.PLANNER):
			low = Policy.BLIND
			top = Policy.PLANNER
		L.append("The coordination gap, %s rounds over %s rounds on the cells both win at least %d%% of (the mean of the cells, and how many): the big fights should read about 2, the rank and file about 1." % [Policy.kind_name(low), Policy.kind_name(top), GAP_MIN_WIN])
		L.append("")
		for r in rows:
			var parts: Array[String] = []
			for which in [["big fights", true], ["rank and file", false]]:
				var ratios := _gap_ratios(r, low, top, which[1])
				if ratios.is_empty():
					parts.append("%s none both win often enough" % which[0])
				else:
					var sum := 0.0
					for x in ratios:
						sum += x
					parts.append("%s %.2f over %d" % [which[0], sum / ratios.size(), ratios.size()])
			L.append("- %s: %s" % [r["name"], "; ".join(parts)])
		L.append("")
	if policies.has(Policy.PLANNER):
		L.append("The planner's decisions: how many a fight it weighed (more than one spend worth rolling out) and the share where it spent otherwise than the greedy rung would, over every pack, then over the big fights alone. A share near nothing says the planner played the greedy's game there.")
		L.append("")
		for r in rows:
			var parts: Array[String] = []
			for which in [["every pack", false], ["big fights", true]]:
				var plans := 0
				var changes := 0
				var fights := 0
				for p in packs:
					if which[1] and not _is_big(p):
						continue
					var a: Dictionary = cells[_key(r, p, Policy.PLANNER)]
					plans += int(a.get("plans", 0))
					changes += int(a.get("plan_changes", 0))
					fights += int(a["fights"])
				if fights > 0:
					parts.append("%s %.1f a fight, %d%% changed" % [which[0], float(plans) / fights, _pct(changes, plans)])
			L.append("- %s: %s" % [r["name"], "; ".join(parts)])
		L.append("")
	return L


## The gap's cells for one row: the low rung's rounds over the top's on each pack of the kind
## asked (a big fight or the rank and file) that both win at least GAP_MIN_WIN percent of.
func _gap_ratios(r: Dictionary, low: int, top: int, big: bool) -> Array[float]:
	var ratios: Array[float] = []
	for p in packs:
		if _is_big(p) != big:
			continue
		var a: Dictionary = cells[_key(r, p, low)]
		var b: Dictionary = cells[_key(r, p, top)]
		if _pct(a["victory"], a["fights"]) < GAP_MIN_WIN or _pct(b["victory"], b["fights"]) < GAP_MIN_WIN:
			continue
		var ra := float(a.get("rounds_won", 0)) / maxi(1, int(a["victory"]))
		var rb := float(b.get("rounds_won", 0)) / maxi(1, int(b["victory"]))
		if rb > 0.0:
			ratios.append(ra / rb)
	return ratios


## A big fight, for the coordination gap: a formation, a final or the finale (a mix), or a
## massive foe, bosses included.
func _is_big(p: Dictionary) -> bool:
	if p.has("mix"):
		return true
	return int(db.foes.get(str(p.get("foe", "")), {}).get("size", 1)) >= 2


## The reach table: what a spend of each reach did, over every row and pack under the top
## policy, then over the packs with a back rank alone (Ryan, 9 October: does each attack
## type carry a premium, and is indirect's priced at all?).
func _reach_report(top: int) -> Array[String]:
	var L: Array[String] = []
	L.append("## Reach, %s" % Policy.kind_name(top))
	L.append("")
	L.append("What a spend of each reach did (lures and probes, which deal nothing, left out): its share of attack spends, the HP it took off foes a spend (every foe the blows reached, overkill not counted), the heat it paid a spend, and the spends aimed at the back rank. Over every row and pack, then over the packs that field a back rank.")
	L.append("")
	for only_back in [false, true]:
		var tot := {}
		for r in rows:
			for p in packs:
				if only_back and not _has_back_rank(p):
					continue
				var a: Dictionary = cells[_key(r, p, top)]
				for rk in a.get("reach", {}).keys():
					var into: Dictionary = tot.get(rk, {})
					for f in a["reach"][rk].keys():
						into[f] = int(into.get(f, 0)) + int(a["reach"][rk][f])
					tot[rk] = into
		var all_spends := 0
		for rk in tot.keys():
			all_spends += int(tot[rk].get("spends", 0))
		L.append("**%s**" % ("Packs with a back rank" if only_back else "Every pack"))
		L.append("")
		L.append("| Reach | Share of attack spends | HP a spend | Heat a spend | Aimed at the back |")
		L.append("|---|---|---|---|---|")
		for rk in ["direct", "indirect"]:
			if not tot.has(rk):
				continue
			var t: Dictionary = tot[rk]
			var n := maxi(1, int(t.get("spends", 0)))
			L.append("| %s | %d%% | %.1f | %.1f | %d%% |" % [rk, _pct(int(t.get("spends", 0)), all_spends), float(t.get("damage", 0)) / n, float(t.get("heat", 0)) / n, _pct(int(t.get("back", 0)), n)])
		L.append("")
	# Who the hits came from: the share of the damage the machines took (shield and hull)
	# that came from the back rank, in the packs that field one.
	var taken := {}
	for r in rows:
		for p in packs:
			if not _has_back_rank(p):
				continue
			var a: Dictionary = cells[_key(r, p, top)]
			for rk in a.get("taken", {}).keys():
				taken[rk] = int(taken.get(rk, 0)) + int(a["taken"][rk])
	var all_taken := int(taken.get("front", 0)) + int(taken.get("back", 0))
	L.append("In the packs with a back rank, %d%% of the damage the machines took (shield and hull) came from the back rank." % _pct(int(taken.get("back", 0)), all_taken))
	L.append("")
	return L


## The heat report (Ryan, 13 October: spikes, not actions), a row over every pack: the hottest
## a machine stood as a turn ended, the rounds a machine ended at four fifths of its maximum
## or more, the overheats and the hull they burned, the damaging dice held because their heat
## would have crossed the maximum and the damage held back with them, and the team's heat left
## at the fight's end beside its length.
func _heat_report(top: int) -> Array[String]:
	var L: Array[String] = []
	L.append("## Heat, %s" % Policy.kind_name(top))
	L.append("")
	L.append("A row over every pack, per fight: the peak heat (the hottest machine as a turn ended, percent of its maximum), the rounds a machine ended at four fifths of its maximum or more, the overheats and the hull they burned, the damaging dice held because spending them would cross the maximum and the damage they held back, and the team's heat left at the end (percent) against the rounds fought.")
	L.append("")
	L.append("| Row | Peak | Hot rounds | Overheats | Hull burned | Held for heat | Damage held | Heat left / rounds |")
	L.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for r in rows:
		var t := {"fights": 0, "heat_peak": 0.0, "hot_rounds": 0, "overheats": 0, "overheat_hull": 0, "forced": 0, "forgone": 0.0, "end_heat": 0.0, "rounds": 0}
		for p in packs:
			var a: Dictionary = cells[_key(r, p, top)]
			for k in t.keys():
				t[k] += a.get(k, 0)
		var n := float(maxi(1, int(t["fights"])))
		L.append("| %s | %d%% | %.1f | %.2f | %.1f | %.2f | %.1f | %d%% / %.1f |" % [r["name"], int(roundf(t["heat_peak"] / n)), float(t["hot_rounds"]) / n,
			float(t["overheats"]) / n, float(t["overheat_hull"]) / n, float(t["forced"]) / n, float(t["forgone"]) / n, int(roundf(t["end_heat"] / n)), float(t["rounds"]) / n])
	L.append("")
	return L


## The module's worth (--module, 21 October): each row's mean win rate over every pack, as it
## stands and with the module fitted, per policy, and the difference. Read the band: at 200
## seeds a row mean's is about 1.5 points (docs/measurements.md).
func _module_report() -> Array[String]:
	var L: Array[String] = []
	L.append("## The %s, fitted against stock" % str(db.modules[fit_module].get("name", fit_module)))
	L.append("")
	L.append("Each row's mean win rate over every pack, %s: as it stands, then with the module on every machine, and the difference." % " / ".join(_policy_names()))
	L.append("")
	L.append("| Row | Stock | Fitted | Difference |")
	L.append("| --- | --- | --- | --- |")
	for r in rows:
		if r.has("module"):
			continue
		var twin_id := "%s+%s" % [r["id"], fit_module]
		var twin: Dictionary = {}
		for t in rows:
			if t["id"] == twin_id:
				twin = t
		if twin.is_empty():
			continue
		var stock: Array[String] = []
		var fitted: Array[String] = []
		var delta: Array[String] = []
		for k in policies:
			var a := _row_mean(r, k)
			var b := _row_mean(twin, k)
			stock.append("%.1f" % a)
			fitted.append("%.1f" % b)
			delta.append("%+.1f" % (b - a))
		L.append("| %s | %s | %s | %s |" % [r["name"], " / ".join(stock), " / ".join(fitted), " / ".join(delta)])
	L.append("")
	return L


## A row's mean win rate over every pack under one policy, in percent.
func _row_mean(r: Dictionary, k: int) -> float:
	var total := 0.0
	for p in packs:
		var a: Dictionary = cells[_key(r, p, k)]
		total += 100.0 * float(a["victory"]) / float(maxi(1, a["fights"]))
	return total / float(maxi(1, packs.size()))


func _header() -> String:
	var names: Array[String] = [""]
	for p in packs:
		names.append(str(p["name"]))
	var sep: Array[String] = []
	for i in range(names.size()):
		sep.append("---")
	return "| " + " | ".join(names) + " |\n| " + " | ".join(sep) + " |"


## The rungs played again with powers (--powers): those of the run that use them.
func _powered_policies() -> Array[int]:
	var out: Array[int] = []
	if with_powers:
		for k in policies:
			if Policy.uses_powers(k):
				out.append(k)
	return out


## The commander's powers under rung `k` (--powers): over every row and pack, each power's fights,
## the bot's uses a fight, and the win rate and the hull lost of those fights beside the same seeds
## bare, the largest lift in wins first.
func _powers_report(k: int) -> Array[String]:
	var L: Array[String] = []
	var per := {}
	var fights := 0
	var won := 0
	var bare_won := 0
	var lost := 0.0
	var bare_lost := 0.0
	for r in rows:
		for p in packs:
			var a: Dictionary = cells[_powered_key(r, p, k)]
			var b: Dictionary = cells[_key(r, p, k)]
			fights += int(a["fights"])
			won += int(a["victory"])
			bare_won += int(b["victory"])
			lost += float(a["hull_lost_pct"])
			bare_lost += float(b["hull_lost_pct"])
			var got: Dictionary = a.get("powers", {})
			for id in got.keys():
				var into: Dictionary = per.get(id, {})
				for key in got[id].keys():
					into[key] = into.get(key, 0) + got[id][key]
				per[id] = into
	L.append("## The commander's powers, %s" % Policy.kind_name(k))
	L.append("")
	L.append("Every cell played again with two of the commander's powers, each seed its pair, dealt so that every power comes as often as any and meets every other. Over every row and pack, each power's fights, the bot's uses of it a fight, and those fights' win rate and hull lost (percent of the row's hull) with the pair against the same seeds bare. Its partner is any of the others, so a lift is the power's beside an average one. The foes are sized against the squad alone, so a lift reads what a power adds to it.")
	L.append("")
	L.append("With two powers the %s won %d%% of %d fights where it won %d%% bare, and lost %d%% of its hull where it lost %d%%." % [
		Policy.kind_name(k), _pct(won, fights), fights, _pct(bare_won, fights), int(roundf(lost / maxi(1, fights))), int(roundf(bare_lost / maxi(1, fights)))])
	L.append("")
	L.append("| Power | Fights | Uses a fight | Won, bare to with | Hull lost, bare to with |")
	L.append("| --- | --- | --- | --- | --- |")
	var ids: Array = per.keys()
	var lift := func(id) -> float: return float(int(per[id]["victory"]) - int(per[id]["bare_victory"])) / maxi(1, int(per[id]["fights"]))
	ids.sort_custom(func(x, y) -> bool: return lift.call(x) > lift.call(y) or (lift.call(x) == lift.call(y) and str(x) < str(y)))   # a tie by id, so a merged run reads as a whole one
	for id in ids:
		var e: Dictionary = per[id]
		var n := maxi(1, int(e["fights"]))
		var w := _pct(int(e["victory"]), n)
		var bw := _pct(int(e["bare_victory"]), n)
		var h := int(roundf(float(e["hull_lost_pct"]) / n))
		var bh := int(roundf(float(e["bare_lost_pct"]) / n))
		L.append("| %s | %d | %.2f | %d%% to %d%% (%+d) | %d%% to %d%% (%+d) |" % [
			str(db.powers.get(id, {}).get("name", id)), int(e["fights"]), float(e["uses"]) / n, bw, w, w - bw, bh, h, h - bh])
	L.append("")
	return L


func _policy_names() -> Array[String]:
	var out: Array[String] = []
	for k in policies:
		out.append(Policy.kind_name(k))
	return out


static func _pct(n: int, of: int) -> int:
	return int(roundf(100.0 * n / maxi(1, of)))
