extends SceneTree

## The siege battery's Charge tuning in real fights (Ryan, 1 December: "Can you run a sim to try any
## ballpark the charge tuning? I think either 1 roll 1 buff or 1 roll 2 buff. So any tuning past that
## needs to be the amount that makes a charge"). The bot (Policy, greedy) plays every tier-three patrol
## and formation of every domain, each at --seeds seeds, with the battery in a squad of four; the
## fights record, in the order they happen, the battery's own events that Power reads: each roll of its
## die, each buff it gains (counted by a tracer beside its passive, a status nothing else reads), and
## each use of its gun. Then that stream is replayed under every tuning asked: Power a roll, Power a
## buff (--buffs), Power a Charge (--steps), two Charges at most, every use spending every Charge, the
## rest kept; and each tuning's pace printed: the round of the first Charge and of the first lights, the
## share of the gun's uses at each level, the lights a fight. The fights themselves run at content's
## tuning, so what the bot fires there follows it; the replay moves no event, a ballpark, never a
## balance read (CLAUDE.md: read bands, a 30-seed run a direction).
##
##   perl -e 'alarm 3600; exec @ARGV' godot --headless --path . -s tools/siege_charge_sim.gd -- --seeds 10 [--steps 2,3,4,5,6] [--buffs 1,2] [--squads plain,support] [--out path]

const BATTERY := "siege_battery"
## The squads, the battery first: the runner's default three beside it, two of them with a Shoring
## Jack; and a squad that leans on support (the Giant Petrel's Reheat Uplink rolls an ally's die, the
## Puffin's coil Empowers one, the Polar Bear's Jack Armours one).
const SQUADS := {
	"plain": [BATTERY, "badger", "clydesdale", "kite"],
	"support": [BATTERY, "giant_petrel", "puffin", "polar_bear"],
}

var seeds := 10
var steps: Array = [2, 3, 4, 5, 6]
var buffs: Array = [1, 2]
var squads: Array = ["plain", "support"]
var out_path := ""
var db: ContentDB


## A fight that notes the battery's events as they happen (the replay's stream), in order.
class TraceSkirmish extends Skirmish:
	const TRACER := "essence"   # an uncapped count nothing on the battery reads: one a buff it gains
	var watch: Skirmish.MechState = null
	var events: Array = []   # [kind, round]: "roll", "buff", "gun"

	func _rolled(ms: Skirmish.MechState) -> void:
		if ms == watch:
			events.append(["roll", round])
		super._rolled(ms)

	func _buffs_since(before: int) -> void:
		for k in range(Effects.stacks_of(watch.unit, TRACER) - before):
			events.append(["buff", round])

	func start_round() -> void:
		var before := Effects.stacks_of(watch.unit, TRACER)
		super.start_round()
		_buffs_since(before)

	func end_round() -> int:
		var before := Effects.stacks_of(watch.unit, TRACER)
		var outcome := super.end_round()
		_buffs_since(before)
		return outcome

	func assign(mech_index: int, target = null, second = null) -> bool:
		var before := Effects.stacks_of(watch.unit, TRACER)
		var gun := mech_index == mechs.find(watch) and watch.face() != null and not watch.face().levels.is_empty()
		if gun:
			events.append(["gun", round])   # before the use, so an act-again roll it brings lands after it
		var ok := super.assign(mech_index, target, second)
		if gun and not ok:
			events.pop_back()
		_buffs_since(before)
		return ok


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var v: String = args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--seeds":
				seeds = int(v)
			"--steps":
				steps = Array(v.split(",")).map(func(x: String) -> int: return int(x))
			"--buffs":
				buffs = Array(v.split(",")).map(func(x: String) -> int: return int(x))
			"--squads":
				squads = Array(v.split(","))
			"--out":
				out_path = v
		i += 2
	db = ContentDB.load_default()
	var lines: Array[String] = []
	for sq in squads:
		lines.append_array(_read_squad(str(sq)))
		lines.append("")
	var text := "\n".join(lines)
	print(text)
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit()


## Every tier-three patrol and formation, a domain's members as content has them, its elites at the
## tier's numbers and its grid as a battle deals it.
func _packs() -> Array:
	var out: Array = []
	for fac in db.factions.keys():
		for c in db.compositions(str(fac), 3, "formation") + db.compositions(str(fac), 3, "patrol"):
			out.append({"id": "%s %s" % [fac, str(c.get("id", ""))], "mix": c["members"], "layout": c.get("layout", [])})
	return out


func _fight(ids: Array, pack: Dictionary, seed_value: int) -> Dictionary:
	var sk := TraceSkirmish.new(seed_value)
	var uid := 0
	for cid in ids:
		uid += 1
		var u := db.make_mech(str(cid), uid, Vector2i.ZERO, null, [], [], 3)
		if str(cid) == BATTERY:
			u.grant_passive({"id": "trace_buffs", "name": "Trace", "description": "The sim's count of the buffs it gains.",
				"effects": [{"trigger": "on_buffed", "effect": "stack_status", "value": TraceSkirmish.TRACER}]}, "runner")
		sk.add_mech(u)
	sk.watch = sk.mechs[0]
	var foes: Array = []
	for entry in pack["mix"]:
		for n in range(int(entry[1])):
			var f := db.make_foe(str(entry[0]))
			if db.is_boss(str(entry[0])) or db.is_elite(str(entry[0])):
				db.scale_boss(f, 3)
			foes.append(f)
			for part in db.parts_for(f):
				foes.append(part)
	sk.foe_factory = func(foe_id: String) -> Foe: return db.make_foe(foe_id) if db.foes.has(foe_id) else null
	sk.add_foes(foes)
	if not (pack["layout"] as Array).is_empty():
		sk.layout = Array(pack["layout"]).duplicate()
	sk.begin()
	var pol := Policy.make(Policy.GREEDY, seed_value)
	var outcome := pol.play(sk)
	return {"events": sk.events, "rounds": pol.rounds, "won": outcome == Skirmish.Outcome.VICTORY}


## One squad's fights and every tuning's pace over them.
func _read_squad(name: String) -> Array[String]:
	var ids: Array = SQUADS[name]
	var fights: Array = []
	var t0 := Time.get_ticks_msec()
	for pack in _packs():
		for s in range(seeds):
			fights.append(_fight(ids, pack, 1 + s))
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var rounds := 0
	var won := 0
	var rolls := 0
	var got := 0
	var guns := 0
	for f in fights:
		rounds += int(f["rounds"])
		won += 1 if f["won"] else 0
		for e in f["events"]:
			match str(e[0]):
				"roll":
					rolls += 1
				"buff":
					got += 1
				"gun":
					guns += 1
	var n := maxi(1, fights.size())
	var r := maxf(1.0, float(rounds))
	var out: Array[String] = []
	out.append("## %s squad: %s" % [name, ", ".join(PackedStringArray(ids))])
	out.append("")
	out.append("%d fights (every tier-three patrol and formation, %d seeds, the greedy bot, %.0f s): %.1f rounds a fight, %d%% won at content's tuning; its die rolls %.2f times a round, it gains %.2f buffs a round, and it uses its gun %.2f times a fight (%.2f a round)." %
		[fights.size(), seeds, secs, float(rounds) / n, roundi(100.0 * won / n), rolls / r, got / r, float(guns) / n, guns / r])
	out.append("")
	out.append("| Power a roll, a buff | Power a Charge | first Charge, round (median) | first lights, round (median) | fights with lights | lights a fight | gun's uses at 0 / 1 / 2 Charges |")
	out.append("|---|---|---|---|---|---|---|")
	for b in buffs:
		for step in steps:
			out.append(_replay_row(fights, 1, int(b), int(step)))
	return out


## The stream replayed under a tuning: Power `per_roll` a roll and `per_buff` a buff, a Charge every
## `step`, two Charges at most and the rest lost; each use of the gun at the level of the Charges held,
## spending them all and keeping the Power toward the next.
func _replay_row(fights: Array, per_roll: int, per_buff: int, step: int) -> String:
	var cap := 2 * step
	var first_charge: Array[int] = []
	var first_lights: Array[int] = []
	var lit := 0
	var levels := [0, 0, 0]
	for f in fights:
		var power := 0
		var charged_at := -1
		var lights_at := -1
		for e in f["events"]:
			match str(e[0]):
				"roll":
					power = mini(cap, power + per_roll)
				"buff":
					power = mini(cap, power + per_buff)
				"gun":
					var held := mini(2, power / step)
					levels[held] += 1
					power -= held * step
					if held == 2:
						lit += 1
						if lights_at < 0:
							lights_at = int(e[1])
			if charged_at < 0 and power >= step:
				charged_at = int(e[1])
		if charged_at >= 0:
			first_charge.append(charged_at)
		if lights_at >= 0:
			first_lights.append(lights_at)
	var uses := maxi(1, levels[0] + levels[1] + levels[2])
	return "| %d, %d | %d | %s | %s | %d%% | %.2f | %d%% / %d%% / %d%% |" % [per_roll, per_buff, step, _median(first_charge), _median(first_lights),
		roundi(100.0 * first_lights.size() / maxi(1, fights.size())), float(lit) / maxi(1, fights.size()),
		roundi(100.0 * levels[0] / uses), roundi(100.0 * levels[1] / uses), roundi(100.0 * levels[2] / uses)]


static func _median(xs: Array[int]) -> String:
	if xs.is_empty():
		return "never"
	var s := xs.duplicate()
	s.sort()
	return str(s[s.size() / 2])
