class_name Campaign
extends RefCounted

## The run (bible sections 3 and 10, decided 5 October; the between-battle rules, first
## pass, 6 October). Five cities, one a capital, each gate the only number that tracks its
## city's health. Rifts open at cities, each with a faction rolled when it opens; the open
## ones are the fronts. A battle is fought at one front with up to four ready machines;
## what it ends in decides the city, the roster and the salvage, then the turn ends: every
## other open rift bleeds its city's gate, every fallen city's horde drains the capital,
## the Convergence rises and new rifts open. The finale is due at the Convergence's threshold and is
## fought at the capital on what its gate has left.
##
## Headless and seeded, like everything in sim/: the screens and the runner decide when to
## call it. Numbers here are placeholders (the constants below), measured by
## `tools/campaign_run.gd`, never tuned by guess.
##
## Rules, in one place (the economy as `docs/economy_pass.md` states it, 16 to 19 December):
##   won battle     the city's gate is restored to full (the siege is lifted) and its rift
##                  closes; the city opens no new rift for QUIET_TURNS; the battle's take (its
##                  kills' salvage and its loot, the elites' and the boss's drops among it) banks,
##                  and the city's maker pays a performance bonus (WIN_BONUS by the rift's tier,
##                  times the share of its gate still standing as the battle ends); the
##                  host maker's offer is owed, one taken before the run goes on (rewards, take;
##                  the first battle's offer is the fourth machine, below)
##   a rift's offer what its city's maker puts up for a win there, dealt as the rift opens so
##                  its card shows it: a chassis, a component and a module from its catalogue,
##                  one taken free
##   third boss     a domain's FINAL_AFTER-th boss beaten sets its final: every standing
##                  city's rift it leads turns final at once, its hero the boss, and so does
##                  every rift it leads after
##   won final      the domain is beaten: it leads no new rift and guests none, and every
##                  standing city's rift it leads closes too, that city quiet for QUIET_TURNS,
##                  its gate as it stood and nothing paid (a free reprieve)
##   lost           every machine wrecked or the gate at zero: the city falls and nothing of
##                  the battle's take banks; its rift stays open, as art
##   withdrawn      conceded from the battle's menu on the player's turn on the map (withdraw):
##                  the city falls, the machines standing come home whole, the wrecks stay
##                  wrecks, and the take so far banks
##   a city falls   it takes a quarter of the capital's full gate at once (FALL_SHARE); the
##                  fourth to fall takes the last and loses the run; nothing else drains or
##                  mends the capital
##   every machine  hull repairs free; a wreck sits out SHOP_BATTLES turns (a battle or a
##                  stand-down), unless rushed
##   end of a turn  (after a battle, or a turn passed) open rifts bleed their cities, a gate
##                  at zero falls unfought, the Convergence rises, rifts open up to the tier's
##                  count, and every standing city's maker restocks its shelf (restock)
##   first battle   a run opens on a forced choice of city: its first rifts are the opening
##                  domain's (content's mark, ContentDB.opening_faction) and no turn passes
##                  until one is fought; it is fought by the draft's machines and brings the
##                  fourth: won, a choice of one of OFFER_MACHINES of the host maker's
##                  machines, its rift's offer, taken before the next battle or pass (take);
##                  not won, the machine left in the draft
##   the party      dealt as the run starts, one hero to each domain from its bench, the front
##                  jobs and the back as even as the benches allow; a domain's final is fought
##                  against its hero with its wildlife and counts when the hero falls; the
##                  finale against the party promoted, a beaten hero's column held by a
##                  standing domain's boss

const PICK := 0     # between battles: choose a front, refit, rush, build, buy, sell, or pass
const BATTLE := 1   # a battle is under way (`battle`, at `battle_city`)
const OVER := 2     # the run is over; `won` says which way

# ---- placeholders, every one (bible section 10, the numbers row: measured, then set)
const CITY_GATE := 200        # a city's gate, full (the battle's gate was 200 before the campaign)
const CAPITAL_GATE := 300     # the capital's gate: the run's life bar
const BLEED := 50             # a city under an open rift it was not defended at loses this a turn
const SQUAD := 4              # machines a battle takes at most (four columns, section 5)
const SALVAGE_PER_PIP := 18  # salvage a pip of menace killed (7 October: a kill is a kill; 30 October: weighted by danger; 11 November: menace a pack's threat rating, so a pip is a lone patrol and a formation three, the same in every domain and at every tier); banked with the battle's take on a win or a withdrawal, never on a fall

# ---- the economy's placeholders (docs/economy_pass.md, its tables: Claude's round numbers, set
# to the shape and nothing finer, Ryan's play to move them). One currency, salvage; every price
# below is in it, and each tier's list runs tier one, two, three.
const START_SALVAGE := 200            # a run's purse at its start: one rush of a tier-one Frame (economy_pass.md)
const CHASSIS_PRICE := [600, 800, 1000]   # a chassis at the shelf by its tier; a machine up a tier costs the difference, a rush a share, a sale a share (economy_pass.md)
const RUSH_SHARE := 3                 # a rush costs this share of its wreck's chassis price at the tier it stands at, rounded to the ten: 200, 270, 330 (economy_pass.md)
const COMPONENT_PRICE := [150, 225, 300]  # a component at the shelf by its tier (economy_pass.md)
const MODULE_PRICE := 150             # a module at the shelf, flat (economy_pass.md)
const BASIC_PRICE := [50, 100]        # a basic built, one copy, by its tier; tier three builds none (economy_pass.md)
const WIN_BONUS := [100, 150, 200]    # the performance bonus a city's maker pays for a won battle at a whole gate, by the rift's tier; paid in the share of the gate still standing (Ryan, 21 December; economy_pass.md)
const REPAIR_PER_POINT := 1           # salvage a gate point to repair a city with no rift open (economy_pass.md)
const SELL_SHARE := 4                 # anything sold fetches its price over this: a quarter (economy_pass.md)
const WRECK_SELL_SHARE := 2           # a wreck sold from the shop goes with its kit, the lot for its sale price over this (Ryan, 19 December: "it would have to be reduced, and the components sold with it"; a placeholder, economy_pass.md)
const FALL_SHARE := 4                 # each city that falls takes the capital's full gate over this: a quarter, the fourth the last (economy_pass.md)
const SHELF_COMPONENTS := 3           # a standing city's maker stocks this many components (economy_pass.md)
const SHELF_MODULES := 2              # and this many modules
const SHELF_CHASSIS := 1              # and this many chassis the roster lacks
const SIEGE_MARKUP := 0.5             # a damaged city's maker raises its shop prices by up to this share, reached as the gate nears nothing (the bible's row on rifts that never close; a placeholder, economy_pass.md)
const SIEGE_THIN := 0.5               # and once this share of the gate is lost, the maker stocks less at each restock, down to nothing at a gate of nothing
const ARSENAL_PER_POINT := 0.08       # the chance each slot of the capital's shelf holds an Arsenal piece, this much a point of the Convergence the engine has counted (a simple ramp: 0 at the start, 0.96 at 12; economy_pass.md, "the Arsenal reaches the shelf more often as the Convergence falls")

const START_MACHINES := 3     # a run starts with three machines and all SQUAD slots; the fourth is the first battle's offer, a choice among the host maker's chassis (Ryan, 11 November; bought when the player chose, 7 October, until then)
const OFFER_MACHINES := 3     # the first battle's offer: a choice of one of this many of the host maker's machines (Ryan, 19 November: "a choice of 1 of 3 machines from the maker")
const CONVERGENCE_PER_TURN := 1   # a turn passed raises it too, so waiting never stops the clock
const TIER_EVERY := 4         # Convergence per tier
const TOP_TIER := 2           # the tiers count 0 to 2, shown 1 to 3
const FINALE_AT := 12         # the Convergence that makes the finale due (twelve battles, section 3); each fallen city brings it one sooner
const RIFTS_BASE := 2         # rifts open at tier 0; one more a tier
const GUEST_TIER := 1         # from this tier a rift carries a guest faction
const QUIET_TURNS := 1        # a city whose rift was closed opens no new one for this many turns
const SHOP_BATTLES := 1       # a wreck sits out this many turns: the next battle or stand-down
const FINAL_AFTER := 3        # bosses of one faction beaten before its next rift is its final, fought against the domain's dealt hero


## One city. `id` is its host maker's id; the capital's is the capital maker's.
class City:
	var id: String = ""
	var capital: bool = false
	var gate: int = 0
	var gate_max: int = 0
	var fallen: bool = false
	var quiet: int = 0              # turns left before a new rift may open here
	var rift: Dictionary = {}       # empty for none; {"faction", "guest", "final", "tier", "seed", "boss", "offer"} (_rift)


## One machine of the roster: a chassis, what is fitted on its hardpoints, and the shop.
class Machine:
	var uid: int = 0
	var chassis: String = ""
	var loadout: Array = []         # hardpoint components fitted, in die order; fixed ones are the chassis's
	var modules: Array = []         # the modules in its slots, in slot order (module_slots)
	var shop: int = 0               # battles left in the shop; 0 is ready
	var tier: int = 0               # the machine's tier (ContentDB.machine_tier), 0 its chassis's: bought up in the hangar (upgrade); a wreck keeps it
	var branches: Array = []        # its upgrades' picks along its chassis's branches, in the order taken


var seed_value: int = 1
## A map shape every battle of the run is fought on (BattleMap.KINDS), for the campaign runner's
## --shape; "" draws each battle's shape by its seed, as the game does. Never saved.
var map_kind := ""
var rng := RandomNumberGenerator.new()
var db: ContentDB
var state: int = PICK
var won: bool = false
var turn: int = 0                 # turns ended
var convergence: int = 0       # the campaign's clock toward the finale (named the Convergence, Ryan, 7 October)
var cities: Dictionary = {}       # city id -> City, the capital last
var roster: Array = []            # Machine
var components: Dictionary = {}   # the stores: component id -> copies owned and not fitted
var modules: Dictionary = {}      # the stores: module id -> copies owned and not fitted
var salvage: int = 0             # the run's one currency (economy_pass.md): earned in the field (kills, loot), spent on rushes, upgrades, basics built, the shelf and the damage fee; never below 0
## What a won battle owes, one choice taken (take): the host maker's offer, {"kind": "offer",
## "maker", "choices"}, the rift's own as it was dealt (the first battle's the fourth machine). A
## choice is {"kind": "chassis", "component" or "module", "id"}. No battle starts and no turn passes
## while one waits.
var rewards: Array = []
## What each standing city's maker has on its shelf (restock), city id -> choices {"kind", "id"}
## and what each costs (shelf_price); a fallen city has none. Drawn again at every point of the
## Convergence, and a piece bought leaves it.
var shelf: Dictionary = {}
## The run's purse, tallied by what moved it (the runner reads it; never shown): "kills", "loot",
## "sold", "bonus" earned; "rush", "upgrade", "build", "repair", "chassis", "component", "module" spent.
var ledger: Dictionary = {}
var bosses_beaten: Dictionary = {}   # faction id -> bosses beaten this run
var anathema: Dictionary = {}        # faction id -> the menace of its foes killed this run, every battle however it ended (the Rupture meter's weight; recorded beside the count of three bosses, which still decides the final)
var bosses_ended: Dictionary = {}    # faction id -> the bosses its battles ended on this run, by foe id, so the next draws another
var finals_won: Array = []        # factions beaten (their final won): they lead and guest no new rift
var party: Dictionary = {}        # faction id -> the hero dealt it at the run's start (its final; promoted, its column at the finale)
var battle: Battle = null
var battle_city: String = ""
var squad: Array = []             # roster uids fighting `battle`
var history: Array = []           # one report a battle (finish_battle's)
## The commander's powers the squad brings to every fight of every battle, by id in slot order (the
## bible's section 8: "chosen in the hangar"; Battle.powers), set in the hangar (set_power). A run
## made bare brings none (a runner, a test: the foes are sized against the squad alone); the
## campaign's screen opens a run on content's first, one a slot (Commander.defaults).
var powers: Array = []
var sponsorship: Dictionary = {}   # measure -> the run's tally (the bible's Sponsorship row; never shown live): each battle's added at its end; sponsorship_by_maker reads it through the makers' content
var _next_uid: int = 1


## A new run. `team` is the starting roster's chassis ids, the player's pick from
## `draft_choices`; without one the run takes START_MACHINES of its draft at random.
func _init(seed_arg: int = 1, team: Array = []) -> void:
	seed_value = seed_arg
	rng.seed = seed_arg
	db = ContentDB.load_default()
	for id in db.city_makers():
		_add_city(str(id), false)
	_add_city(db.capital_maker(), true)
	# The starting team is the player's pick from the draft; a run made without one (the
	# runner, a test) takes START_MACHINES of the draft's machines at random.
	var start: Array = team
	if start.is_empty():
		start = draft_choices(db, seed_arg)
		var pick := RandomNumberGenerator.new()
		pick.seed = seed_arg * 4813 + 5   # the pick's own stream, so it never reads the offer's draws nor moves the run's
		_shuffle(start, pick)
		start = start.slice(0, START_MACHINES)
	for cid in start:
		add_machine(str(cid))
	salvage = START_SALVAGE
	party = deal_party(db, seed_arg)
	_open_rifts()
	restock()


## The starting draft (Ryan, 7 October). Each city maker offers one of its
## tier-one chassis, drawn by the run's seed, in its stock loadout, and the player takes
## START_MACHINES of them. The Arsenal never offers; a maker with no tier-one chassis
## offers nothing, and a chassis the engine cannot field yet (its passive or a locked piece
## planned; ContentDB.chassis_runnable) is never dealt, so a maker whose only tier one is a
## draft offers nothing until it lands. The same seed always offers the same machines, drawn on
## a stream of its own, as the party's (the mechanics audit, 25 October: on the run's own
## stream the runner's pick of three reread Minerva's offer, so the Polar Bear started every run
## it was offered, and the offer told where the first rifts would open).
static func draft_choices(content: ContentDB, seed_arg: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_arg * 6151 + 29
	var tier_one := content.chassis_of_tier(1)
	var out: Array = []
	for mk in content.city_makers():
		var pool: Array = []
		for id in tier_one:
			if str(content.chassis[id].get("maker", "")) == str(mk) and content.chassis_runnable(str(id)):
				pool.append(str(id))
		if not pool.is_empty():
			out.append(pool[r.randi_range(0, pool.size() - 1)])
	return out


## The party (the bible's section 9, decided 9 October): one hero to each domain from its
## bench, drawn by the run's seed on a stream of its own, so the rest of the run rolls as it
## would without it. The deal keeps the front jobs and the back as even as the benches allow
## (two and two over four domains): every deal of one hero a domain is weighed, and one of the
## evenest is drawn. A domain with an empty bench is dealt nobody. Faction id -> hero id.
static func deal_party(content: ContentDB, seed_arg: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_arg * 7919 + 17
	var domains: Array = []
	var benches: Array = []
	for fid in content.factions.keys():
		var bench := content.bench_of(str(fid))
		if not bench.is_empty():
			domains.append(str(fid))
			benches.append(bench)
	var deals: Array = [[]]
	for bench in benches:
		var grown: Array = []
		for d in deals:
			for h in bench:
				grown.append(d + [h])
		deals = grown
	var best: Array = []
	var best_gap := 1 << 30
	for d in deals:
		var back := 0
		for h in d:
			if str(content.foes[h].get("rank", "front")) == "back":
				back += 1
		var gap := absi(d.size() - 2 * back)
		if gap < best_gap:
			best = [d]
			best_gap = gap
		elif gap == best_gap:
			best.append(d)
	var out := {}
	if best.is_empty() or domains.is_empty():
		return out
	var pick: Array = best[r.randi_range(0, best.size() - 1)]
	for i in range(domains.size()):
		out[domains[i]] = str(pick[i])
	return out


static func _shuffle(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func _add_city(id: String, capital: bool) -> void:
	var c := City.new()
	c.id = id
	c.capital = capital
	c.gate_max = CAPITAL_GATE if capital else CITY_GATE
	c.gate = c.gate_max
	cities[id] = c


## Add a machine of `chassis_id` in its stock loadout, ready. Its uid is the run's.
func add_machine(chassis_id: String) -> Machine:
	var m := Machine.new()
	m.uid = _next_uid
	_next_uid += 1
	m.chassis = chassis_id
	m.loadout = (db.chassis[chassis_id].get("loadout", []) as Array).duplicate()
	roster.append(m)
	return m


# ---------------------------------------------------------------- reading the run

func capital() -> City:
	for c in cities.values():
		if c.capital:
			return c
	return null


func machine(uid: int) -> Machine:
	for m in roster:
		if m.uid == uid:
			return m
	return null


func ready_machines() -> Array:
	var out: Array = []
	for m in roster:
		if m.shop == 0:
			out.append(m)
	return out


## The tier the Convergence stands in, from 0: three at most, so a run that reaches the count's end
## with no city fallen fights its finale at the third.
func tier() -> int:
	return mini(convergence / TIER_EVERY, TOP_TIER)


func fallen_count() -> int:
	var n := 0
	for c in cities.values():
		if c.fallen and not c.capital:
			n += 1
	return n


func finale_due() -> bool:
	return convergence >= FINALE_AT - fallen_count()


## The Convergence as the player reads it (Ryan, 12 December: "Convergence should probably count
## DOWN for the player, even if we track it upwards in the engine. Things converge by reducing"):
## the battles and stand-downs left before the finale is due, FINALE_AT at a run's start, one less
## for each that ends and one less again for each city that falls; 0 once the finale is due.
func convergence_left() -> int:
	return maxi(0, FINALE_AT - fallen_count() - convergence)


## How many more of them until the rifts open a tier up, -1 when no higher tier comes before the
## finale: the count the Convergence's track marks its tiers by.
func next_tier_in() -> int:
	var at := (tier() + 1) * TIER_EVERY
	return at - convergence if at < FINALE_AT - fallen_count() else -1


## Where a battle can be fought: every standing city under an open rift, or, once the
## finale is due, the capital alone.
func fronts() -> Array:
	var out: Array = []
	if finale_due():
		var cap := capital()
		if cap != null and not cap.rift.is_empty():
			out.append(cap.id)
		return out
	for c in cities.values():
		if not c.capital and not c.fallen and not c.rift.is_empty():
			out.append(c.id)
	return out


## The warning the front card shows (6 October: never a forced last stand): turns until an
## undefended city's gate bleeds to zero and it falls unfought. -1 when nothing bleeds it, as nothing
## does once the finale is due: no turn is left to end.
func turns_to_fall(city_id: String) -> int:
	var c: City = cities.get(city_id)
	if c == null or c.fallen or c.capital or c.rift.is_empty() or finale_due():
		return -1
	return int(ceil(float(c.gate) / float(BLEED)))


# ---------------------------------------------------------------- a battle

## The salvage a battle's kills bank: SALVAGE_PER_PIP a pip of the menace killed (a battle
## tallies menace in hundredths of a pip, ContentDB.MENACE_PER_PIP).
static func salvage_for(menace_killed: int) -> int:
	return (menace_killed * SALVAGE_PER_PIP) / ContentDB.MENACE_PER_PIP


## A machine as a battle fields it: its chassis in what it wears, at the tier its upgrades bought.
func make_unit(m: Machine) -> Unit:
	return db.make_mech(m.chassis, m.uid, Vector2i.ZERO, m.loadout.duplicate(), m.modules.duplicate(), m.branches.duplicate(), m.tier)


## Open a battle at `city_id` with the ready machines `uids` (one to SQUAD). Null when the
## run is not between battles, a won battle's choice is still to be taken (rewards), the city is
## no front, or the squad is not ready.
func start_battle(city_id: String, uids: Array) -> Battle:
	if state != PICK or not rewards.is_empty() or not fronts().has(city_id) or uids.is_empty() or uids.size() > SQUAD:
		return null
	var team: Array = []
	for uid in uids:
		var m := machine(int(uid))
		if m == null or m.shop > 0 or uids.count(uid) > 1:
			return null
		team.append(make_unit(m))
	var c: City = cities[city_id]
	var b := Battle.new(int(c.rift["seed"]))   # the rift's own, dealt as it opened, so its card names the ground
	# The tier is the rift's, locked as it opened and shown on its card (Ryan's form, the curve
	# proposal; 30 October); the ramp is the live Convergence, the same for every open front.
	b.tier = int(c.rift.get("tier", tier())) if not c.capital else tier()
	b.ramp = convergence
	b.guest = str(c.rift.get("guest", ""))
	var lead := str(c.rift.get("faction", ""))
	if c.capital:
		# The finale (the bible's section 9): the dealt party, promoted, at the capital.
		b.lineup = finale_line()
	elif bool(c.rift.get("final", false)) and db.foes.has(str(party.get(lead, ""))):
		# A domain's final: its dealt hero commands the rift, in its rank, the domain's wildlife
		# in the other columns (the tier's own units, unnamed here), and the final counts when
		# the hero falls.
		b.lineup = [str(party[lead])]
		b.escort = ["", b.columns - 1]
	else:
		# The boss the rift drew as it opened (_rift), the one its card names.
		var boss_id := str(c.rift.get("boss", ""))
		if not boss_id.is_empty():
			b.lineup = [boss_id]
	b.map_kind = map_kind
	b.powers = powers.duplicate()
	b.setup(team, lead)
	b.field.gate_hp_max = c.gate_max
	b.field.gate_hp = c.gate
	battle = b
	battle_city = city_id
	squad = uids.duplicate()
	state = BATTLE
	return b


## Apply a finished battle to the run, end the turn, and report what happened:
## {"turn", "city", "faction", "guest", "result" ("won", "withdrew" or "fell"), "wiped",
##  "gate_left" (as the battle left it, a win's before it refills), "salvage" (the take banked), "kill_salvage", "loot_salvage", "loot", "bonus" (the
##  maker's performance bonus paid), "bonus_full" (what a whole gate would have paid), "wrecked" (uids), "phases"},
## and after the run's first battle "offer" (the machines its maker puts up, one to be taken) or
## "sent" (the machine that came unasked). A won battle's choice waits in `rewards`. Empty when no
## battle has finished.
func finish_battle() -> Dictionary:
	if state != BATTLE or battle == null or battle.state != Battle.State.DONE:
		return {}
	var b := battle
	var c: City = cities[battle_city]
	var first := first_battle_pending() and not c.capital   # the run's first battle: it brings the fourth machine
	var wiped := b.outcome == Battle.Outcome.WRECKED
	var report := {"turn": turn, "city": c.id, "faction": b.faction, "guest": b.guest, "wiped": wiped,
		"phases": b.field.phase, "wrecked": [], "salvage": 0, "kill_salvage": 0, "loot_salvage": 0, "loot": [], "bonus": 0, "bonus_full": 0,
		"final": bool(c.rift.get("final", false)) and not c.capital, "finale": c.capital, "closed": [], "finals": [],
		"menace": b.menace_killed, "kills": b.foes_killed, "fractures": b.fractures, "fractures_of": b.thresholds.size(),
		"rupture_turn": b.rupture_turn, "elites": b.elites_spawned.size(),
		"peaks": b.field.peaks, "rift_spawns": b.field.rift_spawns, "tear_spawns": b.field.tear_spawns, "tears": b.field.tears.size()}
	for fid in b.menace_by.keys():
		anathema[fid] = int(anathema.get(fid, 0)) + int(b.menace_by[fid])
	# The machines: a wreck is one the battle left at nothing or off the field. A withdrawal brings
	# the ones standing home whole and leaves the wrecks wrecked.
	var wrecked: Array = []
	for uid in squad:
		var m := machine(int(uid))
		var u := _fielded(b, int(uid))
		if m == null or u == null:
			continue
		if u.hull <= 0 or not b.field.units.has(u):
			wrecked.append(m)
	for m in wrecked:
		report["wrecked"].append(m.uid)
	# The city.
	var faction := b.faction
	var gate_end := maxi(0, b.field.gate_hp)   # the gate as the battle leaves it: what it took in the battle and what it had lost before it
	c.gate = gate_end
	report["gate_left"] = gate_end
	if b.outcome == Battle.Outcome.VICTORY:
		report["result"] = "won"
		c.gate = c.gate_max
		var final := bool(c.rift.get("final", false))
		if not c.capital:
			_owe(c)   # before the rift closes: its offer is the rift's
		c.rift = {}
		c.quiet = QUIET_TURNS
		_bank_take(b, report)
		# The performance bonus (economy_pass.md): the city's maker pays for its defence, less for
		# the damage, by the share of the gate still standing as the battle ended.
		if not c.capital:
			report["bonus_full"] = bonus_for(b.tier, c.gate_max, c.gate_max)
			report["bonus"] = bonus_for(b.tier, gate_end, c.gate_max)
			_earn(int(report["bonus"]), "bonus")
		# The finale beats no domain's boss: the capital's rift takes a domain for its ground and
		# its packs, and the party commands it, so nothing below is the capital's.
		if not c.capital:
			bosses_beaten[faction] = int(bosses_beaten.get(faction, 0)) + 1
			if not final and b.lineup.size() == 1:
				var ended: Array = bosses_ended.get(faction, [])
				ended.append(str(b.lineup[0]))
				bosses_ended[faction] = ended
			# A final counts when its hero falls (the bible's section 9): its hero commands the rift,
			# so the battle is won when it does (the Thief's Flee, when it lands, is the exception).
			if final and not finals_won.has(faction):
				finals_won.append(faction)
				report["closed"] = _close_beaten(faction)
			elif int(bosses_beaten[faction]) >= FINAL_AFTER and not finals_won.has(faction):
				report["finals"] = _set_finals(faction)
	elif b.outcome == Battle.Outcome.WITHDRAWN:
		# Conceded (the battle's menu): the city falls, and the take so far comes home with the
		# machines still standing.
		report["result"] = "withdrew"
		_bank_take(b, report)
		_fall(c)
	else:
		# Lost: every machine wrecked or the gate at nothing. The city falls and the take is lost.
		report["result"] = "fell"
		_fall(c)
	if first:
		_bring_the_fourth(report)
	for k in b.sponsorship.keys():
		sponsorship[k] = int(sponsorship.get(k, 0)) + int(b.sponsorship[k])
	history.append(report)
	var fought := c.id
	battle = null
	battle_city = ""
	squad = []
	state = PICK
	if c.capital and report["result"] == "won":
		won = true
		state = OVER
	elif capital().fallen:
		state = OVER   # the finale lost, or the fourth city fallen
		won = false
	if state != OVER:
		_end_turn(fought)
	for m in wrecked:
		m.shop = SHOP_BATTLES
	return report


## Concede the battle under way (the battle's menu, economy_pass.md: "A withdrawal ... concedes the
## city, keeps the machines standing and banks the take so far"): only on the player's turn on the
## map, never inside a fight (Battle.can_withdraw). The battle ends withdrawn and the run takes it
## as finish_battle does; its report, or empty when refused.
func withdraw() -> Dictionary:
	if state != BATTLE or battle == null or not battle.withdraw():
		return {}
	return finish_battle()


## The performance bonus for a won battle (economy_pass.md; Ryan, 21 December: "bring back the
## victory fee as a 'performance bonus' from which damage gets subtracted for the health of the gate
## at the end"): WIN_BONUS at the rift's tier (from 0), times the share of the gate standing.
static func bonus_for(rift_tier: int, gate: int, gate_max: int) -> int:
	if gate_max <= 0:
		return 0
	return int(WIN_BONUS[clampi(rift_tier, 0, WIN_BONUS.size() - 1)]) * clampi(gate, 0, gate_max) / gate_max


## What it costs to repair a city's gate to whole: REPAIR_PER_POINT a point. 0 where there is
## nothing to repair or it may not be: the capital, a fallen city, a whole gate, or a city under an
## open rift (a siege is lifted by a win, never bought off).
func repair_price(city_id: String) -> int:
	var c: City = cities.get(city_id, null)
	if c == null or c.capital or c.fallen or not c.rift.is_empty() or c.gate >= c.gate_max:
		return 0
	return (c.gate_max - c.gate) * REPAIR_PER_POINT


## Repair a city's gate to whole for repair_price (Ryan, 21 December: "The repair can then be an
## independently scaled cost"). False when refused: not between battles, nothing to repair, or the
## salvage short.
func repair(city_id: String) -> bool:
	var price := repair_price(city_id)
	if state != PICK or price <= 0 or salvage < price:
		return false
	_spend(price, "repair")
	var c: City = cities[city_id]
	c.gate = c.gate_max
	return true


## The battle's take banked (a win or a withdrawal, never a fall): its kills' salvage, and every
## cache it claimed and every drop its elites and boss left (Battle.loot): each component one copy
## into the stores, each module one into the stores, and their salvage. The report keeps them.
func _bank_take(b: Battle, report: Dictionary) -> void:
	var kills := salvage_for(b.menace_killed)
	var got := 0
	report["loot"] = b.loot.duplicate(true)
	for l in b.loot:
		got += int(l.get("salvage", 0))
		for cid in l.get("components", []):
			if db.components.has(str(cid)):
				_store(str(cid))
		var mid := str(l.get("module", ""))
		if db.modules.has(mid):
			modules[mid] = int(modules.get(mid, 0)) + 1
	report["kill_salvage"] = kills
	report["loot_salvage"] = got
	report["salvage"] = kills + got
	_earn(kills, "kills")
	_earn(got, "loot")


func _earn(amount: int, kind: String) -> void:
	salvage += amount
	ledger[kind] = int(ledger.get(kind, 0)) + amount


func _spend(amount: int, kind: String) -> void:
	salvage = maxi(0, salvage - amount)
	ledger[kind] = int(ledger.get(kind, 0)) + amount


## A spend given back before it was kept (a Frame's page undone before SAVE): the salvage back in
## the purse and off the ledger's line for `kind`.
func refund(amount: int, kind: String) -> void:
	salvage += amount
	var left := int(ledger.get(kind, 0)) - amount
	if left > 0:
		ledger[kind] = left
	else:
		ledger.erase(kind)


## What a won battle at `c` owes (rewards), taken before the run goes on: the host maker's offer,
## the rift's own as it was dealt when it opened and its card showed it (deal_offer), less a chassis
## the roster has come to hold. A win's one payment (economy_pass.md: no boss's token).
func _owe(c: City) -> void:
	rewards = []
	var held := held_chassis()
	var put: Array = (c.rift.get("offer", []) as Array).filter(func(it) -> bool:
		return str(it.get("kind", "")) != "chassis" or not held.has(str(it.get("id", ""))))
	if not put.is_empty():
		rewards.append({"kind": "offer", "maker": c.id, "choices": put.duplicate(true)})


## The first battle brings the fourth machine (the bible's squad row; Ryan, 19 November: "First
## battle, meadow, 3 machines from the draft, reward is a choice of 1 of 3 machines from the
## maker, or the missing 4th draft pick on loss"). Won, the host maker's machines are its rift's
## offer and the choice waits (_owe, take). Not won, or a maker with none the roster lacks, the
## draft's missing pick comes unasked: the machine left in it, and with nothing left there
## (a draft shorter than a squad) content's first tier-one machine the engine fields and the
## roster lacks, so no run is left a machine short of the fights sized for four.
func _bring_the_fourth(report: Dictionary) -> void:
	for rw in rewards:
		if str(rw.get("kind", "")) == "offer":
			report["offer"] = (rw["choices"] as Array).map(func(it) -> String: return str(it["id"]))
			return
	var left := draft_left()
	if left.is_empty():
		var held := held_chassis()
		for id in db.chassis_of_tier(1):
			if db.chassis_runnable(str(id)) and not held.has(str(id)):
				left.append(str(id))
				break
	if not left.is_empty():
		report["sent"] = add_machine(str(left[0])).chassis


## What a city's maker puts up for a win at its rift, dealt as the rift opens (the bible's offers
## row; Ryan, 12 December: "let's show the maker offer always, not just for the first one"): before
## the run's first battle its machines, up to OFFER_MACHINES of them (the fourth machine's choice);
## after it one of each kind from its catalogue (offer_of). On a stream of the rift's own seed.
func deal_offer(city_id: String, rift_tier: int, rift_seed: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = rift_seed * 31 + 11
	if first_battle_pending():
		return machines_of(db, city_id, rift_tier, held_chassis(), OFFER_MACHINES, r).map(func(id) -> Dictionary:
			return {"kind": "chassis", "id": str(id)})
	return offer_of(db, city_id, rift_tier + 1, held_chassis(), r)


## A maker's offer after a won battle, for both modes (the Gauntlet deals its own here, the
## maker drawn from all five): one of each kind it can put up from its catalogue. A chassis the
## engine can field, at or under the battle's tier (`shown`, one to three) and not one the roster
## holds (`held`); a component of the battle's tier, else the highest under it the maker makes; a
## module at or under the tier. Each a choice {"kind", "id"}; fewer where the maker has fewer.
static func offer_of(content: ContentDB, maker: String, shown: int, held: Array, r: RandomNumberGenerator) -> Array:
	var out: Array = []
	var bodies: Array = []
	for id in content.chassis.keys():
		var c: Dictionary = content.chassis[id]
		if str(c.get("maker", "")) == maker and int(c.get("tier", 0)) <= shown and content.chassis_runnable(str(id)) and not held.has(str(id)):
			bodies.append(str(id))
	if not bodies.is_empty():
		out.append({"kind": "chassis", "id": bodies[r.randi_range(0, bodies.size() - 1)]})
	for item_tier in range(shown, 0, -1):
		var pieces: Array = pieces_of(content, item_tier).filter(func(it) -> bool: return it["kind"] == "component" and str(content.components[it["id"]].get("maker", "")) == maker)
		if not pieces.is_empty():
			out.append(pieces[r.randi_range(0, pieces.size() - 1)])
			break
	var mods: Array = []
	for item_tier in range(shown, 0, -1):
		for it in pieces_of(content, item_tier):
			if it["kind"] == "module" and str(content.modules[it["id"]].get("maker", "")) == maker:
				mods.append(it)
	if not mods.is_empty():
		out.append(mods[r.randi_range(0, mods.size() - 1)])
	return out


## The pieces of a tier a run may find, for both modes: the components the game deals that are
## neither Integrated nor a basic, and the modules it deals, each a choice {"kind", "id"}.
static func pieces_of(content: ContentDB, item_tier: int) -> Array:
	var out: Array = []
	for cid in content.components.keys():
		if content.component_tier(str(cid)) == item_tier and content.component_dealt(str(cid)) and not content.is_basic(str(cid)):
			out.append({"kind": "component", "id": str(cid)})
	for mid in content.modules.keys():
		if int(content.modules[mid].get("tier", 0)) == item_tier and content.module_dealt(str(mid)):
			out.append({"kind": "module", "id": str(mid)})
	return out


## The machines a maker puts up after a battle: up to `count` of those it could (machines_open),
## drawn by `r`; fewer when the maker has fewer and none when it has none. The Gauntlet's
## first offer is dealt here too (one code tree, 7 November).
static func machines_of(content: ContentDB, maker: String, battle_tier: int, held: Array, count: int, r: RandomNumberGenerator) -> Array:
	var open := machines_open(content, maker, battle_tier, held)
	_shuffle(open, r)
	return open.slice(0, maxi(0, count))


## Every machine a maker could put up after a battle, in content order: its chassis the engine
## can field, of the battle's tier or under (`battle_tier` counts from 0), that the roster does
## not hold (`held`, chassis ids).
static func machines_open(content: ContentDB, maker: String, battle_tier: int, held: Array) -> Array:
	var open: Array = []
	for id in content.chassis.keys():
		var ch: Dictionary = content.chassis[id]
		if str(ch.get("maker", "")) == maker and int(ch.get("tier", 0)) <= battle_tier + 1 \
				and content.chassis_runnable(str(id)) and not held.has(str(id)):
			open.append(str(id))
	return open


## The chassis the roster holds, one id a machine.
func held_chassis() -> Array:
	var out: Array = []
	for m in roster:
		out.append(m.chassis)
	return out


## The machines left in the draft (its missing pick): what the run's draft offered that the
## roster does not hold, in the draft's order.
func draft_left() -> Array:
	var held := held_chassis()
	return draft_choices(db, seed_value).filter(func(id) -> bool: return not held.has(str(id)))


## Take one of the choices of the reward owed first (rewards): a chassis joins the roster in its
## stock, ready, a component or a module the stores, one copy. False
## when nothing waits or `index` names none of its choices.
func take(index: int) -> bool:
	if state != PICK or rewards.is_empty():
		return false
	var choices: Array = (rewards[0] as Dictionary).get("choices", [])
	if index < 0 or index >= choices.size():
		return false
	var id := str(choices[index].get("id", ""))
	match str(choices[index].get("kind", "")):
		"chassis":
			add_machine(id)
			for city_id in shelf.keys():   # a shelf stocks only a chassis the roster lacks
				shelf[city_id] = (shelf[city_id] as Array).filter(func(it) -> bool: return str(it["kind"]) != "chassis" or str(it["id"]) != id)
		"component":
			_store(id)
		"module":
			modules[id] = int(modules.get(id, 0)) + 1
	rewards.pop_front()
	return true


## The reward owed first, {} when none waits.
func reward() -> Dictionary:
	return rewards[0] if not rewards.is_empty() else {}


## The boss a rift a domain leads draws as it opens (the bible's section 9, decided 15 October;
## built 22 October; drawn at the opening since the mission map, so the front's card names it):
## one of its bosses its battles have not ended on this run and no other open rift of its shows,
## by the run's seed; once every one is ended or shown, any of them. A domain with one boss draws
## nothing from the seed. Empty for a domain without one.
func draw_boss(faction_id: String) -> String:
	var taken: Array = (bosses_ended.get(faction_id, []) as Array).duplicate()
	for c in cities.values():
		if not c.fallen and not c.rift.is_empty() and str(c.rift.get("faction", "")) == faction_id and not taken.has(str(c.rift.get("boss", ""))):
			taken.append(str(c.rift.get("boss", "")))
	return draw_boss_from(db, rng, faction_id, {faction_id: taken})


## The rule itself, for both modes (the Gauntlet reads it too; the battle screen audit's
## Structure 8: it carried a copy): `ended` is faction id -> the bosses the run's battles ended on.
static func draw_boss_from(content: ContentDB, draw: RandomNumberGenerator, faction_id: String, ended_by_faction: Dictionary) -> String:
	var all := content.bosses_of(faction_id)
	if all.size() <= 1:
		return all[0] if not all.is_empty() else ""
	var ended: Array = ended_by_faction.get(faction_id, [])
	var open: Array = all.filter(func(id: String) -> bool: return not ended.has(id))
	if open.is_empty():
		open = all
	return str(open[draw.randi_range(0, open.size() - 1)])


## The finale's line (the bible's section 9): a column for each domain, in content order, the
## dealt hero's promoted form while its domain stands; a domain whose final was won leaves its
## column to boss-tier wildlife of a domain still standing, each standing domain's boss drawn
## in turn by the run's seed before any comes twice. The reserve behind the line (elites and
## bosses) waits on the elites and the bosses' slate.
func finale_line() -> Array:
	return finale_line_of(db, rng, finals_won, party)


## The rule itself, for both modes (Structure 8, as draw_boss_from): `won` the domains whose final
## was won, `heroes` domain id -> the hero dealt.
static func finale_line_of(content: ContentDB, draw: RandomNumberGenerator, won: Array, heroes: Dictionary) -> Array:
	var standing: Array = []
	for fid in content.factions.keys():
		if not won.has(fid):
			standing.append_array(content.bosses_of(str(fid)))
	var bag: Array = []
	var out: Array = []
	for fid in content.factions.keys():
		var promoted := content.promoted_form(str(heroes.get(fid, "")))
		if not won.has(fid) and not promoted.is_empty():
			out.append(promoted)
			continue
		if standing.is_empty():
			continue
		if bag.is_empty():
			bag = standing.duplicate()
		out.append(str(bag.pop_at(draw.randi_range(0, bag.size() - 1))))
	return out


## Each maker's Sponsorship measure as the run has tallied it (the bible's Sponsorship row):
## maker id -> the tally of the measure its content names; a maker that names none (the
## Arsenal, whose notice comes from the Convergence's top tier) is left out. The offer at the
## run's end, to the makers whose measure the player topped, waits on the catalogues.
func sponsorship_by_maker() -> Dictionary:
	var out := {}
	for id in db.makers.keys():
		var measure := str(db.makers[id].get("sponsorship", ""))
		if not measure.is_empty():
			out[id] = int(sponsorship.get(measure, 0))
	return out


## A battle's machine as the battle holds it: on the field, or among its wrecks.
func _fielded(b: Battle, uid: int) -> Unit:
	var u := b.field.unit_by_id(uid)
	if u != null and u.is_player():
		return u
	for w in b.field.wrecks:
		if w.id == uid:
			return w
	return null


## A beaten domain's other rifts close with its final (Ryan, 26 October: "if a domain gets
## beat, other rifts for that domain should close"): every standing city whose rift it leads is
## free of it, quiet for QUIET_TURNS as a won city is ("if that is too easy then we take it
## away"), its gate as it stood, since only a win restores one, and nothing paid, a reprieve
## and no battle. A rift it only guests keeps it, and a fallen city's rift is no front, so it
## stays as it is. Returns the cities freed.
func _close_beaten(faction: String) -> Array:
	var closed: Array = []
	for c in cities.values():
		if c.capital or c.fallen or c.rift.is_empty() or str(c.rift.get("faction", "")) != faction:
			continue
		c.rift = {}
		c.quiet = QUIET_TURNS
		closed.append(c.id)
	return closed


## A domain's final is set by its third boss beaten (FINAL_AFTER; Ryan, 26 October: "If the
## final is set, then all open rifts should change to show the final as the boss in the mission
## select"): every standing city's rift it leads turns final at once, its dealt hero the boss
## shown, so no rift opened before then brings a plain boss after; the ones it opens later are
## dealt final (_roll_rift). The capital's rift is the finale, and a fallen city's is no front.
## Returns the cities turned.
func _set_finals(faction: String) -> Array:
	var turned: Array = []
	for c in cities.values():
		if c.capital or c.fallen or c.rift.is_empty() or str(c.rift.get("faction", "")) != faction or bool(c.rift.get("final", false)):
			continue
		c.rift["final"] = true
		turned.append(c.id)
	return turned


## A city falls: its gate at nothing, its maker's shelf gone, and a quarter of the capital's full
## gate with it (FALL_SHARE; economy_pass.md: "The capital loses a quarter of its gate to each city
## that falls, and the fourth loses the run"); the capital at nothing falls too, the run lost.
func _fall(c: City) -> void:
	c.fallen = true
	c.gate = 0
	shelf.erase(c.id)
	# The rift stays open, as art: the city's horde is loose.
	if c.capital:
		return
	var cap := capital()
	if cap != null and not cap.fallen:
		cap.gate = maxi(0, cap.gate - fall_toll())
		if cap.gate <= 0:
			_fall(cap)


## What a city's fall takes from the capital's gate: its full gate over FALL_SHARE.
func fall_toll() -> int:
	var cap := capital()
	return (cap.gate_max if cap != null else CAPITAL_GATE) / FALL_SHARE


## Whether the run's first battle is still to be fought: the one reading of an empty history (the
## battle screen audit's Structure 9: it stood as a hidden flag three times). The first battle is
## forced (no pass before it) and brings the fourth machine; the opening domain leads it.
func first_battle_pending() -> bool:
	return history.is_empty()


## Spend the turn without a battle (6 October: waiting a cycle for the shop is a choice), never
## once the finale is due (Ryan, 8 November: "you can't pass a turn when the finale is due. That
## gate at the capital needs to be fought right now, the Council demands it"), so the Convergence
## never runs past the finale's; nor before the run's first battle is fought (Ryan, 19 November:
## "there being nothing to do initially, I feel like the first battle in a campaign should just
## be a forced city choice with no option to pass"); nor while a won battle's choice is still to
## be taken (rewards). False when refused.
func pass_turn() -> bool:
	if state != PICK or finale_due() or first_battle_pending() or not rewards.is_empty():
		return false
	_end_turn("")
	return true


## The finale forfeited (the Council's demand unmet: nobody to field and no salvage to rush a
## wreck): the capital falls unfought and the run is over. The runner's way out of a turn it
## cannot pass; a placeholder for what the game shows there.
func forfeit_finale() -> bool:
	if state != PICK or not finale_due():
		return false
	var cap := capital()
	if cap != null:
		_fall(cap)
	state = OVER
	won = false
	return true


## What a turn's end leaves of the gates it takes from, city id -> its gate after, were the turn
## to end now with `fought` the front fought at ("" for a turn passed): every other open rift
## bleeds its city BLEED, and each city that bleed fells takes its quarter of the capital's gate
## (fall_toll). The turn's end is this, and the mission map warns by it.
func gates_after(fought: String) -> Dictionary:
	var out := {}
	var falls := 0
	for c in cities.values():
		if c.capital or c.fallen or c.rift.is_empty() or c.id == fought:
			continue
		out[c.id] = maxi(0, c.gate - BLEED)
		if int(out[c.id]) <= 0:
			falls += 1
	var cap := capital()
	if cap != null and not cap.fallen and falls > 0:
		out[cap.id] = maxi(0, cap.gate - fall_toll() * falls)
	return out


func _end_turn(fought: String) -> void:
	turn += 1
	for m in roster:
		if m.shop > 0:
			m.shop -= 1
	# Every open rift the player did not fight at bleeds its city, a gate at zero falling and
	# taking its quarter of the capital's; the capital at zero loses the run.
	var left := gates_after(fought)
	for id in left.keys():
		var c: City = cities[id]
		if c.capital:
			continue
		c.gate = int(left[id])
		if c.gate <= 0:
			_fall(c)
	var cap := capital()
	if cap != null and cap.fallen:
		state = OVER
		won = false
		return
	convergence += CONVERGENCE_PER_TURN
	_open_rifts()
	for c in cities.values():
		c.quiet = maxi(0, c.quiet - 1)
	restock()


## Open rifts up to the tier's count at standing, quiet-free cities; once the finale is
## due, one at the capital.
func _open_rifts() -> void:
	var cap := capital()
	if finale_due() and cap != null and cap.rift.is_empty():
		cap.rift = _roll_rift("")   # the finale's: winning it wins the run, so no maker puts anything up
		cap.rift["final"] = false   # the capital's is the finale, never a domain's final
	var open := 0
	var free: Array = []
	for c in cities.values():
		if c.capital or c.fallen:
			continue
		if not c.rift.is_empty():
			open += 1
		elif c.quiet == 0:
			free.append(c)
	while open < RIFTS_BASE + tier() and not free.is_empty():
		var c: City = free.pop_at(rng.randi_range(0, free.size() - 1))
		c.rift = _roll_rift(c.id)
		open += 1


## A rift's factions (6 October: rolled when the rift opens, never fixed to a city). The
## lead is any faction not yet beaten; a guest, from GUEST_TIER, any other faction not beaten
## (Ryan, 26 October: a beaten domain "should stop being a guest in new rifts"). A run's first
## rifts, the ones open before its first battle is fought, are the opening domain's where
## content marks one (Ryan, 19 November: the first battle is the Meadow's, the one fought by
## three machines), so which city to defend first chooses the maker whose machines are offered
## and never the foe; no turn passes before that battle (pass_turn), so no other rift opens.
func _roll_rift(city_id: String) -> Dictionary:
	var all: Array = db.factions.keys()
	var leads: Array = []
	for f in all:
		if not finals_won.has(f):
			leads.append(f)
	if leads.is_empty():
		leads = all
	var opening := db.opening_faction()
	var lead := ""
	if first_battle_pending() and leads.has(opening):
		lead = opening
	elif not leads.is_empty():
		lead = str(leads[rng.randi_range(0, leads.size() - 1)])
	var guest := ""
	if tier() >= GUEST_TIER:
		var others: Array = []
		for f in all:
			if str(f) != lead and not finals_won.has(f):
				others.append(f)
		if not others.is_empty():
			guest = str(others[rng.randi_range(0, others.size() - 1)])
	return _rift(lead, guest, int(bosses_beaten.get(lead, 0)) >= FINAL_AFTER and not finals_won.has(lead), city_id)


## A rift as it opens, whole: its domains, whether it is its lead's final, the tier it is locked
## at, and what its card names before it is fought (the bible's mission map row: the ground, the
## boss and what a win brings), its battle's seed, which draws the map's shape, its boss (draw_boss;
## a final's is the domain's dealt hero and the capital's the party's line, so neither draws one)
## and its city's maker's offer (deal_offer; none with no city named, the capital's).
func _rift(lead: String, guest: String, final: bool, city_id: String = "") -> Dictionary:
	var rift := {"faction": lead, "guest": guest, "final": final, "tier": tier(),
		"seed": rng.randi_range(1, 1 << 30), "boss": "" if final or finale_due() else draw_boss(lead), "offer": []}
	if not city_id.is_empty():
		rift["offer"] = deal_offer(city_id, int(rift["tier"]), int(rift["seed"]))
	return rift


## What a front's card says (the bible's mission map row), "" and 0 where it has none:
## {"city", "capital", "faction", "guest", "tier" (from 0), "final", "boss" (a foe id: the rift's
## boss, or its final's hero; "" at the capital, whose line is the party's), "ground" (a map shape,
## BattleMap.KINDS), "gate", "gate_max", "falls_in" (turns_to_fall), "offer" (what its maker puts
## up for a win, the rift's own: choices {"kind", "id"})}. Empty for a city with no front.
func front(city_id: String) -> Dictionary:
	if not fronts().has(city_id):
		return {}
	var c: City = cities[city_id]
	var lead := str(c.rift.get("faction", ""))
	var final := bool(c.rift.get("final", false)) and not c.capital
	return {"city": c.id, "capital": c.capital, "faction": lead, "guest": str(c.rift.get("guest", "")),
		"tier": tier() if c.capital else int(c.rift.get("tier", 0)), "final": final,
		"boss": "" if c.capital else (str(party.get(lead, "")) if final else str(c.rift.get("boss", ""))),
		"ground": map_kind if BattleMap.KINDS.has(map_kind) else BattleMap.kind_for_seed(int(c.rift.get("seed", 0))),
		"gate": c.gate, "gate_max": c.gate_max, "falls_in": turns_to_fall(c.id),
		"offer": (c.rift.get("offer", []) as Array).duplicate(true)}


# ---------------------------------------------------------------- the hangar

## A machine's tier (ContentDB.machine_tier): its chassis's as it arrives, more for each upgrade.
func machine_tier(m: Machine) -> int:
	return db.machine_tier(m.chassis, m.branches, m.tier)


## The highest machine tier the Convergence opens: a tier's rifts open its machines' upgrades.
func open_tier() -> int:
	return tier() + 1


## Why this machine may not be bought up a tier now with `pick`, "" when it may: between battles,
## the Convergence's gate, its branch's pick where its chassis has branches, and its price in
## salvage (upgrade_price). A wreck in the shop may be bought up (it keeps its tier: "It's baked
## into the chassis").
func upgrade_error(uid: int, pick: String = "") -> String:
	var m := machine(uid)
	if m == null:
		return "no machine %d" % uid
	if state != PICK:
		return "between battles only"
	var err := db.upgrade_error(m.chassis, m.tier, m.branches, pick, open_tier())
	if not err.is_empty():
		return err
	if salvage < upgrade_price(uid):
		return "%d salvage" % upgrade_price(uid)
	return ""


## What a machine up a tier costs (economy_pass.md): the difference between the two tiers'
## chassis at the shelf (CHASSIS_PRICE), from the tier it stands at to the next; 0 at the top.
func upgrade_price(uid: int) -> int:
	var m := machine(uid)
	if m == null:
		return 0
	var t := machine_tier(m)
	if t < 1 or t >= CHASSIS_PRICE.size():
		return 0
	return int(CHASSIS_PRICE[t]) - int(CHASSIS_PRICE[t - 1])


## Buy a machine up a tier, its branch's pick with it (the hangar's upgrade verb). False and
## nothing spent when upgrade_error refuses it.
func upgrade(uid: int, pick: String = "") -> bool:
	if not upgrade_error(uid, pick).is_empty():
		return false
	var price := upgrade_price(uid)
	buy_up(db, machine(uid), pick)
	_spend(price, "upgrade")
	return true


## A machine bought up a tier, its branch's pick with it: the one change, for both modes (the
## Gauntlet's upgrade pays nothing and reads it too; Structure 8).
static func buy_up(content: ContentDB, m, pick: String) -> void:   # `m` either mode's Machine (each an inner class of its own)
	m.tier = content.machine_tier(m.chassis, m.branches, m.tier) + 1
	if not pick.is_empty():
		m.branches.append(pick)


## A chassis's price at the shelf at a machine tier (1 to 3; CHASSIS_PRICE), the unit a rush, an
## upgrade and a machine's sale are cut from.
static func chassis_price_at(machine_tier_arg: int) -> int:
	return int(CHASSIS_PRICE[clampi(machine_tier_arg, 1, CHASSIS_PRICE.size()) - 1])


## What bringing this wreck out of the shop costs (economy_pass.md): RUSH_SHARE's share of its
## chassis's price at the tier the machine stands at, rounded to the ten (200, 270, 330).
func rush_price(uid: int) -> int:
	var m := machine(uid)
	if m == null:
		return 0
	return roundi(float(chassis_price_at(machine_tier(m))) / float(RUSH_SHARE) / 10.0) * 10


## Bring a wreck out of the shop now, for its rush_price in salvage (each wreck its own cost).
func rush(uid: int) -> bool:
	var m := machine(uid)
	if state != PICK or m == null or m.shop == 0 or salvage < rush_price(uid):
		return false
	_spend(rush_price(uid), "rush")
	m.shop = 0
	return true


## Whether any wreck in the shop could be rushed now with the salvage in hand.
func can_rush_any() -> bool:
	for m in roster:
		if m.shop > 0 and salvage >= rush_price(m.uid):
			return true
	return false


## Refit a hardpoint (instant, section 3; Gauntlet.fit's verb): `slot` counts the chassis's
## hardpoints from 0. A component id fits one copy from the stores there, what the slot held going
## back to them; "" strips it. A slot past the fitted ones takes the next free hardpoint. False when
## refused: a battle under way, a wreck in the shop (its kit is there with it), a slot the chassis
## lacks, nothing to strip, or none in the stores.
func fit(uid: int, slot: int, component_id: String) -> bool:
	var m := machine(uid)
	if state != PICK or m == null or m.shop > 0 or slot < 0 or slot >= int(db.chassis[m.chassis].get("hardpoints", 0)):
		return false
	if component_id.is_empty():
		if slot >= m.loadout.size():
			return false
		_store(str(m.loadout[slot]))
		m.loadout.remove_at(slot)
		return true
	if int(components.get(component_id, 0)) <= 0:
		return false
	components[component_id] = int(components[component_id]) - 1
	if int(components[component_id]) == 0:
		components.erase(component_id)
	if slot < m.loadout.size():
		_store(str(m.loadout[slot]))
		m.loadout[slot] = component_id
	else:
		m.loadout.append(component_id)
	return true


func _store(component_id: String) -> void:
	components[component_id] = int(components.get(component_id, 0)) + 1


## What one copy of a basic costs to build (economy_pass.md), by its tier (BASIC_PRICE: tiers one
## and two; tier three is found only); 0 for a piece that is no basic the game deals.
func build_price(component_id: String) -> int:
	if not db.is_basic(component_id):
		return 0
	var t := db.component_tier(component_id)
	return int(BASIC_PRICE[t - 1]) if t >= 1 and t <= BASIC_PRICE.size() else 0


## The basics the hangar can build, in content order (ContentDB.is_basic, a build price).
func buildable() -> Array:
	var out: Array = []
	for cid in db.components.keys():
		if build_price(str(cid)) > 0:
			out.append(str(cid))
	return out


## Build one copy of a basic into the stores, for salvage, without limit (economy_pass.md: "Basics
## are built"). False and nothing spent when the run is not between battles, the piece is no basic
## or the salvage is short.
func build(component_id: String) -> bool:
	var price := build_price(component_id)
	if state != PICK or price <= 0 or salvage < price:
		return false
	_spend(price, "build")
	_store(component_id)
	return true


# ---------------------------------------------------------------- the shelf and selling

## What a piece costs at the shelf (economy_pass.md), {"kind", "id"}: a component by its tier
## (COMPONENT_PRICE; a basic its build price), a module MODULE_PRICE, a chassis by its tier
## (CHASSIS_PRICE). 0 for nothing the game deals. On `city_id`'s shelf, its siege marks it up
## (siege_markup); with no city named, the base price, which a sale is a share of.
func shelf_price(it: Dictionary, city_id: String = "") -> int:
	var base := _base_price(it)
	if city_id.is_empty() or base <= 0:
		return base
	var k := siege_markup(city_id)
	return base if k <= 1.0 else int(round(base * k / 5.0)) * 5


## How much a city's gate damage raises its maker's shop prices: 1 for a whole gate, up to
## 1 + SIEGE_MARKUP as the gate nears nothing. The bible's row on rifts that never close has the
## reason: neglecting a city costs its maker's stock, "a discrete reason to go fix it" (Ryan, 24
## October). The capital's shop, the Arsenal's, is never marked up: its odds follow the Convergence.
func siege_markup(city_id: String) -> float:
	return 1.0 + SIEGE_MARKUP * siege_of(city_id)


## The share of a standing city's gate its siege has taken, 0 to 1; 0 for the capital and a city
## fallen or unknown.
func siege_of(city_id: String) -> float:
	var c: City = cities.get(city_id, null)
	if c == null or c.capital or c.fallen or c.gate_max <= 0:
		return 0.0
	return clampf(1.0 - float(c.gate) / float(c.gate_max), 0.0, 1.0)


## The chance each slot of a city's shop is stocked at a restock: certain until SIEGE_THIN of its
## gate is lost, then falling to none at a gate of nothing.
func siege_stock(city_id: String) -> float:
	var s := siege_of(city_id)
	return 1.0 if s <= SIEGE_THIN else clampf((1.0 - s) / (1.0 - SIEGE_THIN), 0.0, 1.0)


func _base_price(it: Dictionary) -> int:
	var id := str(it.get("id", ""))
	match str(it.get("kind", "")):
		"component":
			if db.is_basic(id):
				return build_price(id)
			var t := db.component_tier(id)
			return int(COMPONENT_PRICE[t - 1]) if db.component_dealt(id) and t >= 1 and t <= COMPONENT_PRICE.size() else 0
		"module":
			return MODULE_PRICE if db.module_dealt(id) else 0
		"chassis":
			return chassis_price_at(db.chassis_tier(id)) if db.chassis.has(id) else 0
	return 0


## What a piece sells for: a quarter of its shelf price (SELL_SHARE), a basic a quarter of its
## build price; a machine's sale is sale_price_machine.
func sale_price(it: Dictionary) -> int:
	return shelf_price(it) / SELL_SHARE


## What a machine sells for: a quarter of its chassis's price at the tier it stands at. A wreck
## in the shop sells with what it wears, wrecked as it is: the chassis's and each fitted piece's
## and module's sale price together, over WRECK_SELL_SHARE.
func sale_price_machine(uid: int) -> int:
	var m := machine(uid)
	if m == null:
		return 0
	var body := chassis_price_at(machine_tier(m)) / SELL_SHARE
	if m.shop <= 0:
		return body
	var lot := body
	for cid in m.loadout:
		if db.components.has(str(cid)) and not db.is_fixed(str(cid)):
			lot += sale_price({"kind": "component", "id": str(cid)})
	for mid in m.modules:
		if db.modules.has(str(mid)):
			lot += sale_price({"kind": "module", "id": str(mid)})
	return lot / WRECK_SELL_SHARE


## Sell one unfitted copy of a component from the stores. False when refused: not between
## battles, or none in the stores.
func sell_component(component_id: String) -> bool:
	if state != PICK or int(components.get(component_id, 0)) <= 0:
		return false
	components[component_id] = int(components[component_id]) - 1
	if int(components[component_id]) <= 0:
		components.erase(component_id)
	_earn(sale_price({"kind": "component", "id": component_id}), "sold")
	return true


## Sell one unfitted module from the stores. False when refused, as sell_component.
func sell_module(module_id: String) -> bool:
	if state != PICK or int(modules.get(module_id, 0)) <= 0:
		return false
	modules[module_id] = int(modules[module_id]) - 1
	if int(modules[module_id]) <= 0:
		modules.erase(module_id)
	_earn(sale_price({"kind": "module", "id": module_id}), "sold")
	return true


## Sell a machine of the roster, never its last (economy_pass.md: "The last chassis is never
## sold"): what is fitted on its hardpoints and in its slots goes back to the stores first, then the
## chassis sells for sale_price_machine. A wreck's kit is wrecked with it and never comes off: it
## is sold in the one lot. False when refused: not between battles, no such machine, or the
## roster's last.
func sell_machine(uid: int) -> bool:
	var m := machine(uid)
	if state != PICK or m == null or roster.size() <= 1:
		return false
	var price := sale_price_machine(uid)
	if m.shop <= 0:
		for cid in m.loadout:
			_store(str(cid))
		for mid in m.modules:
			modules[str(mid)] = int(modules.get(str(mid), 0)) + 1
	roster.erase(m)
	_earn(price, "sold")
	return true


## Restock every standing city's shelf (economy_pass.md: "each standing maker three components,
## two modules and a chassis the roster lacks, drawn again at every point of the Convergence"),
## each on a stream of the run's seed, the point and the city, so the run's own rolls never move
## for it. A maker stocks from its own catalogue, the pieces the game deals and the chassis it
## fields at or under the tier the Convergence opens (open_tier), never a basic (the hangar builds
## those); the capital's maker stocks each slot only on a chance that rises with the Convergence
## (ARSENAL_PER_POINT). A fallen city has no shelf.
func restock() -> void:
	shelf.clear()
	var held := held_chassis()
	for c in cities.values():
		if c.fallen:
			continue
		var r := RandomNumberGenerator.new()
		r.seed = absi(hash([seed_value, "shelf", convergence, c.id]))
		var chance := clampf(ARSENAL_PER_POINT * convergence, 0.0, 1.0) if c.capital else siege_stock(c.id)
		var comps: Array = []
		var mods: Array = []
		var bodies: Array = []
		for t in range(1, open_tier() + 1):
			for it in pieces_of(db, t):
				var maker := str((db.components if it["kind"] == "component" else db.modules)[it["id"]].get("maker", ""))
				if maker == c.id:
					(comps if it["kind"] == "component" else mods).append(it)
		for id in db.chassis.keys():
			var ch: Dictionary = db.chassis[id]
			if str(ch.get("maker", "")) == c.id and int(ch.get("tier", 0)) <= open_tier() and db.chassis_runnable(str(id)) and not held.has(str(id)):
				bodies.append({"kind": "chassis", "id": str(id)})
		var stock: Array = []
		for pair in [[comps, SHELF_COMPONENTS], [mods, SHELF_MODULES], [bodies, SHELF_CHASSIS]]:
			var pool: Array = pair[0]
			_shuffle(pool, r)
			for it in pool.slice(0, int(pair[1])):
				if r.randf() < chance:
					stock.append(it)
		shelf[c.id] = stock


## Buy the `index`-th piece of a city's shelf for its shelf_price: a component or a module into the
## stores, a chassis onto the roster in its stock, ready (one of each chassis stays the rule). The
## piece leaves the shelf. False and nothing spent when refused: not between battles, a won battle's
## offer still to be taken (it may hold the same chassis), no such piece, a chassis the roster holds,
## or the salvage short.
func buy(city_id: String, index: int) -> bool:
	var stock: Array = shelf.get(city_id, [])
	if state != PICK or not rewards.is_empty() or index < 0 or index >= stock.size():
		return false
	var it: Dictionary = stock[index]
	var price := shelf_price(it, city_id)
	var id := str(it.get("id", ""))
	var kind := str(it.get("kind", ""))
	if price <= 0 or salvage < price or (kind == "chassis" and held_chassis().has(id)):
		return false
	_spend(price, kind)
	match kind:
		"chassis":
			add_machine(id)
		"component":
			_store(id)
		"module":
			modules[id] = int(modules.get(id, 0)) + 1
	stock.remove_at(index)
	return true


## How many modules this machine takes (ContentDB.module_slots: its chassis's, and what its
## picks add).
func module_slots(m: Machine) -> int:
	return db.module_slots(m.chassis, m.branches, m.tier)


## Put a module from the stores in a slot of a machine, the one it replaces going back to them; ""
## empties the slot (Gauntlet.fit_module's verb). A slot past the filled ones takes the next free.
## False when refused: a battle under way, a wreck in the shop, a slot the machine lacks, nothing to
## take out, or none in the stores.
func fit_module(uid: int, slot: int, module_id: String) -> bool:
	var m := machine(uid)
	if state != PICK or m == null or m.shop > 0 or slot < 0 or slot >= module_slots(m):
		return false
	if module_id.is_empty():
		if slot >= m.modules.size():
			return false
		modules[str(m.modules[slot])] = int(modules.get(str(m.modules[slot]), 0)) + 1
		m.modules.remove_at(slot)
		return true
	if int(modules.get(module_id, 0)) <= 0:
		return false
	modules[module_id] = int(modules[module_id]) - 1
	if int(modules[module_id]) <= 0:
		modules.erase(module_id)
	if slot < m.modules.size():
		modules[str(m.modules[slot])] = int(modules.get(str(m.modules[slot]), 0)) + 1
		m.modules[slot] = module_id
	else:
		m.modules.append(module_id)
	return true


## Bring a power in a slot (the bible's section 8: two powers, chosen in the hangar). Every power
## the engine runs is open to every run until what unlocks one is decided (Ryan, 12 December: "All
## unlocked powers are available. Powers unlock as part of meta progression, the mechanic of which
## we haven't decided"). A power another slot holds trades places with this slot's. False when
## refused: a battle under way, no such slot, or no such power.
func set_power(slot: int, power_id: String) -> bool:
	if state != PICK or slot < 0 or slot >= Commander.slots(db) or not Commander.ids(db).has(power_id):
		return false
	var picks: Array = Commander.legal(powers, db)
	var at := picks.find(power_id)
	if at >= 0 and at != slot:
		picks[at] = picks[slot]
	picks[slot] = power_id
	powers = picks
	return true
