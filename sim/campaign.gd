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
## Rules, in one place:
##   won battle     the city's gate is restored to full (the siege is lifted) and its rift
##                  closes; the city opens no new rift for QUIET_TURNS; the battle's salvage
##                  banks; the boss drops a research token of its faction; the host maker
##                  owes an offer (the first battle's is the fourth machine, below)
##   third boss     a domain's FINAL_AFTER-th boss beaten sets its final: every standing
##                  city's rift it leads turns final at once, its hero the boss, and so does
##                  every rift it leads after
##   won final      the domain is beaten: it leads no new rift and guests none, and every
##                  standing city's rift it leads closes too, that city quiet for QUIET_TURNS,
##                  its gate as it stood and nothing paid (a free reprieve)
##   gate fallen    the city falls; the battle's salvage is lost; its rift stays open and
##                  its horde drains the capital every turn from then on
##   team wiped     the horde strikes the gate unopposed once, for wipe_toll (a share of the
##                  gate and so much a point of Convergence); at zero the city falls as above,
##                  otherwise it stands wounded, the rift stays, the salvage is kept; no token,
##                  no offer
##   every machine  hull repairs free; a wreck sits out SHOP_BATTLES battles, unless rushed
##   end of a turn  (after a battle, or a turn passed) open rifts bleed their cities, a gate
##                  at zero falls unfought, fallen cities drain the capital, the capital at
##                  zero loses the run, the Convergence rises, rifts open up to the tier's count
##   first battle   a run opens on a forced choice of city: its first rifts are the opening
##                  domain's (content's mark, ContentDB.opening_faction) and no turn passes
##                  until one is fought; it is fought by the draft's machines and brings the
##                  fourth: won, a choice of one of OFFER_MACHINES of the host maker's
##                  machines, taken before the next battle or pass (take_machine); not won,
##                  the machine left on the tender
##   the party      dealt as the run starts, one hero to each domain from its bench, the front
##                  jobs and the back as even as the benches allow; a domain's final is fought
##                  against its hero with its wildlife and counts when the hero falls; the
##                  finale against the party promoted, a beaten hero's column held by a
##                  standing domain's boss

const PICK := 0     # between battles: choose a front, refit, rush, repair the capital, or pass
const BATTLE := 1   # a battle is under way (`battle`, at `battle_city`)
const OVER := 2     # the run is over; `won` says which way

# ---- placeholders, every one (bible section 10, the numbers row: measured, then set)
const CITY_GATE := 200        # a city's gate, full (the battle's gate was 200 before the campaign)
const CAPITAL_GATE := 300     # the capital's gate: the run's life bar
const BLEED := 50             # a city under an open rift it was not defended at loses this a turn
const DRAIN := 25             # each fallen city's horde takes this from the capital a turn
const SQUAD := 4              # machines a battle takes at most (four columns, section 5)
## A team wipe's toll on the gate (Ryan, 2 December: "just NOT keep the battle running - just
## like, show a loss display, bring the walls health up on screen, and animate the health reducing
## by some amount that slightly scales with convergence"): one unopposed strike, a share of the
## gate's full integrity and WIPE_PER_CONVERGENCE a point of the Convergence. Placeholders. Until
## 2 December the horde walked six more phases against the empty field with the rift frozen.
const WIPE_SHARE := 4             # the gate's full integrity over this: a quarter
const WIPE_PER_CONVERGENCE := 5   # and this much more a point of the Convergence
const SALVAGE_PER_PIP := 18  # salvage a pip of menace killed, in any fight however it ended (7 October: a kill is a kill; 30 October: weighted by danger; 11 November: menace a pack's threat rating, so a pip is a lone patrol and a formation three, the same in every domain and at every tier); set so a battle banks about what it banked at two a point of the old sum; salvage's growth by tier is the economy pass's to add ("only salvage needs to scale")
const START_SALVAGE := 0      # salvage builds; a run starts with nothing to build with but its blueprints
const FAVOUR_PER_WIN := 100   # the Council's Favour for a won battle (7 October: the second currency, earned by results, spent on purchases and services)
const FAVOUR_DOCK := 1        # Favour docked per point of gate damage the city took in that battle; never below nothing
const START_FAVOUR := 100     # enough for one rush
const RUSH_PRICE := 100       # Favour to bring a wreck out of the shop now (6 October: a choice after a wreck, never routine repair)
const UPGRADE_PRICE := 60     # salvage to buy a machine up a tier (the bible's tiers row: "cheap", the Convergence its gate); a placeholder, the economy pass's to price
const REPAIR_COST := 5        # salvage a point of the capital's gate costs (the one priced repair, section 3; materials, so salvage)
const START_MACHINES := 3     # a run starts with three machines and all SQUAD slots; the fourth is the first battle's offer, a choice among the host maker's chassis (Ryan, 11 November; bought when the player chose, 7 October, until then)
const OFFER_MACHINES := 3     # the first battle's offer: a choice of one of this many of the host maker's machines (Ryan, 19 November: "a choice of 1 of 3 machines from the maker")
const CONVERGENCE_PER_TURN := 1   # a turn passed raises it too, so waiting never stops the clock
const TIER_EVERY := 4         # Convergence per tier
const FINALE_AT := 12         # the Convergence that makes the finale due (twelve battles, section 3); each fallen city brings it one sooner
const RIFTS_BASE := 2         # rifts open at tier 0; one more a tier
const GUEST_TIER := 1         # from this tier a rift carries a guest faction
const QUIET_TURNS := 1        # a city whose rift was closed opens no new one for this many turns
const SHOP_BATTLES := 1       # a wreck sits out this many battles
const FINAL_AFTER := 3        # bosses of one faction beaten before its next rift is its final, fought against the domain's dealt hero


## One city. `id` is its host maker's id; the capital's is the capital maker's.
class City:
	var id: String = ""
	var capital: bool = false
	var gate: int = 0
	var gate_max: int = 0
	var fallen: bool = false
	var quiet: int = 0              # turns left before a new rift may open here
	var rift: Dictionary = {}       # empty for none; {"faction", "guest", "final", "tier", "seed", "boss"} (_rift)


## One machine of the roster: a chassis, what is fitted on its hardpoints, and the shop.
class Machine:
	var uid: int = 0
	var chassis: String = ""
	var loadout: Array = []         # hardpoint components fitted, in die order; fixed ones are the chassis's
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
var components: Dictionary = {}   # component id -> count owned and not fitted
var salvage: int = 0             # materials, earned by fighting (kills, loot); spent on building and the capital's gate (module slots are a number of the chassis, never bought)
var favour: int = 0              # the Council's Favour, earned by results (a won battle, docked for gate damage); spent on procurement and rushes
var blueprints: Array = []        # component ids the run can build without limit: the tier-one blueprints at the start (7 October), more from loot, offers and research
var tokens: Array = []            # research tokens, by the faction whose boss dropped them (unpacked in the hangar, not built)
var offers: Array = []            # city ids whose maker owes an offer (the offer itself waits on the catalogues); the first battle's is `machine_offer`
var machine_offer: Dictionary = {}   # the first battle's fourth machine while its choice waits: {"maker", "choices": [chassis ids]}, empty for none; no battle starts and no turn passes until one is taken (take_machine)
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
## bible's section 8; Battle.powers): set as the run is made, by whoever makes it (the harness's
## Team page; a runner and a test bring none). Where a run picks them is the bible's section 12.
var powers: Array = []
var sponsorship: Dictionary = {}   # measure -> the run's tally (the bible's Sponsorship row; never shown live): each battle's added at its end; sponsorship_by_maker reads it through the makers' content
var _next_uid: int = 1


## A new run. `team` is the starting roster's chassis ids, the player's pick from
## `tender`; without one the run takes START_MACHINES of its tender at random.
func _init(seed_arg: int = 1, team: Array = []) -> void:
	seed_value = seed_arg
	rng.seed = seed_arg
	db = ContentDB.load_default()
	for id in db.city_makers():
		_add_city(str(id), false)
	_add_city(db.capital_maker(), true)
	# The starting team is the player's pick from the tender; a run made without one (the
	# runner, a test) takes START_MACHINES of the tender's machines at random.
	var start: Array = team
	if start.is_empty():
		start = tender(db, seed_arg)
		var pick := RandomNumberGenerator.new()
		pick.seed = seed_arg * 4813 + 5   # the pick's own stream, so it never reads the offer's draws nor moves the run's
		_shuffle(start, pick)
		start = start.slice(0, START_MACHINES)
	for cid in start:
		add_machine(str(cid))
	salvage = START_SALVAGE
	favour = START_FAVOUR
	blueprints = db.starting_blueprints()
	party = deal_party(db, seed_arg)
	_open_rifts()


## The starting draft (Ryan, 7 October): a tender. Each city maker offers one of its
## tier-one chassis, drawn by the run's seed, in its stock loadout, and the player takes
## START_MACHINES of them. The Arsenal never offers; a maker with no tier-one chassis
## offers nothing, and a chassis the engine cannot field yet (its passive or a locked piece
## planned; ContentDB.chassis_runnable) is never dealt, so a maker whose only tier one is a
## draft offers nothing until it lands. The same seed always offers the same machines, drawn on
## a stream of its own, as the party's (the mechanics audit, 25 October: on the run's own
## stream the runner's pick of three reread Minerva's offer, so the Polar Bear started every run
## it was offered, and the offer told where the first rifts would open).
static func tender(content: ContentDB, seed_arg: int) -> Array:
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


func tier() -> int:
	return convergence / TIER_EVERY


func fallen_count() -> int:
	var n := 0
	for c in cities.values():
		if c.fallen and not c.capital:
			n += 1
	return n


func finale_due() -> bool:
	return convergence >= FINALE_AT - fallen_count()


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
## undefended city's gate bleeds to zero and it falls unfought. -1 when nothing bleeds it.
func turns_to_fall(city_id: String) -> int:
	var c: City = cities.get(city_id)
	if c == null or c.fallen or c.capital or c.rift.is_empty():
		return -1
	return int(ceil(float(c.gate) / float(BLEED)))


# ---------------------------------------------------------------- a battle

## What a team wipe costs the gate: a share of its full integrity (WIPE_SHARE) and
## WIPE_PER_CONVERGENCE a point of the battle's Convergence (its ramp), the one strike the horde
## lands unopposed; the city falls at zero (finish_battle). The battle screen shows the same number
## falling off the gate's bar on its loss display.
static func wipe_toll(gate_max: int, c: int) -> int:
	return gate_max / WIPE_SHARE + WIPE_PER_CONVERGENCE * Ramp.clampc(c)


## The salvage a battle's kills bank: SALVAGE_PER_PIP a pip of the menace killed (a battle
## tallies menace in hundredths of a pip, ContentDB.MENACE_PER_PIP).
static func salvage_for(menace_killed: int) -> int:
	return (menace_killed * SALVAGE_PER_PIP) / ContentDB.MENACE_PER_PIP


## Open a battle at `city_id` with the ready machines `uids` (one to SQUAD). Null when the
## run is not between battles, the first battle's machine is still to be taken, the city is no
## front, or the squad is not ready.
func start_battle(city_id: String, uids: Array) -> Battle:
	if state != PICK or not machine_offer.is_empty() or not fronts().has(city_id) or uids.is_empty() or uids.size() > SQUAD:
		return null
	var team: Array = []
	for uid in uids:
		var m := machine(int(uid))
		if m == null or m.shop > 0:
			return null
		team.append(db.make_mech(m.chassis, m.uid, Vector2i.ZERO, m.loadout, [], m.branches.duplicate(), m.tier))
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
	b.blueprints_known = blueprints.duplicate()   # a cache's blueprint is one the run lacks
	b.setup(team, lead)
	b.field.gate_hp_max = c.gate_max
	b.field.gate_hp = c.gate
	battle = b
	battle_city = city_id
	squad = uids.duplicate()
	state = BATTLE
	return b


## Apply a finished battle to the run, end the turn, and report what happened:
## {"turn", "city", "faction", "guest", "result" ("won", "held" or "fell"), "wiped",
##  "gate_left", "salvage", "favour", "wrecked" (uids), "phases"},
## and after the run's first battle "offer" (the machines its maker puts up, one to be taken) or
## "sent" (the machine that came unasked). Empty when no battle has finished.
func finish_battle() -> Dictionary:
	if state != BATTLE or battle == null or battle.state != Battle.State.DONE:
		return {}
	var b := battle
	var c: City = cities[battle_city]
	var first := first_battle_pending() and not c.capital   # the run's first battle: it brings the fourth machine
	var wiped := b.outcome == Battle.Outcome.WRECKED
	var toll := 0
	if wiped:
		# Nobody stands in the way: the horde strikes the gate unopposed, once (wipe_toll).
		toll = wipe_toll(b.field.gate_hp_max, b.ramp)
		b.field.gate_hp = maxi(0, b.field.gate_hp - toll)
	var report := {"turn": turn, "city": c.id, "faction": b.faction, "guest": b.guest, "wiped": wiped, "wipe_toll": toll,
		"phases": b.field.phase, "wrecked": [], "salvage": 0,
		"final": bool(c.rift.get("final", false)) and not c.capital, "finale": c.capital, "closed": [], "finals": [],
		"menace": b.menace_killed, "kills": b.foes_killed, "fractures": b.fractures, "fractures_of": b.thresholds.size(),
		"rupture_turn": b.rupture_turn, "elites": b.elites_spawned.size(),
		"peaks": b.field.peaks, "rift_spawns": b.field.rift_spawns, "tear_spawns": b.field.tear_spawns, "tears": b.field.tears.size()}
	anathema[b.faction] = int(anathema.get(b.faction, 0)) + b.menace_killed
	# The machines. (Salvage is the kills of every fight however it ended, tallied here at the
	# battle's end and never shown while it is fought, 7 October: one less number on the
	# screen, and no visible count to farm against.)
	var wrecked: Array = []
	for uid in squad:
		var m := machine(int(uid))
		var u := _fielded(b, int(uid))
		if m == null or u == null:
			continue
		var wreck := u.hull <= 0 or not b.field.units.has(u)
		if wreck:
			wrecked.append(m)
	for m in wrecked:
		report["wrecked"].append(m.uid)
	# The city.
	var faction := b.faction
	var gate_damage := maxi(0, c.gate - b.field.gate_hp)   # what the city's gate took in this battle
	c.gate = maxi(0, b.field.gate_hp)
	report["favour"] = 0
	if b.outcome == Battle.Outcome.VICTORY:
		report["result"] = "won"
		c.gate = c.gate_max
		var final := bool(c.rift.get("final", false))
		c.rift = {}
		c.quiet = QUIET_TURNS
		var banked := salvage_for(b.menace_killed) + _bank_loot(b, report)
		salvage += banked
		report["salvage"] = banked
		# The Council pays for results: its Favour for the win, docked for the gate damage the
		# city took (7 October); a battle not won pays nothing.
		var fee := maxi(0, FAVOUR_PER_WIN - gate_damage * FAVOUR_DOCK)
		favour += fee
		report["favour"] = fee
		tokens.append(faction)
		if not first:
			offers.append(c.id)   # the first battle's offer is the fourth machine (below)
		bosses_beaten[faction] = int(bosses_beaten.get(faction, 0)) + 1
		if not final and not c.capital and b.lineup.size() == 1:
			var ended: Array = bosses_ended.get(faction, [])
			ended.append(str(b.lineup[0]))
			bosses_ended[faction] = ended
		# A final counts when its hero falls (the bible's section 9): its hero commands the rift,
		# so the battle is won when it does (the Thief's Flee, when it lands, is the exception).
		if final and not c.capital and not finals_won.has(faction):
			finals_won.append(faction)
			report["closed"] = _close_beaten(faction)
		elif int(bosses_beaten[faction]) >= FINAL_AFTER and not finals_won.has(faction):
			report["finals"] = _set_finals(faction)
	elif c.gate <= 0:
		report["result"] = "fell"
		_fall(c)
	else:
		report["result"] = "held"
		var banked := salvage_for(b.menace_killed) + _bank_loot(b, report)
		salvage += banked
		report["salvage"] = banked
	report["gate_left"] = c.gate
	if first:
		_bring_the_fourth(c.id, b.outcome == Battle.Outcome.VICTORY, b.tier, report)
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
	elif c.capital and report["result"] == "fell":
		state = OVER
	if state != OVER:
		_end_turn(fought)
	for m in wrecked:
		m.shop = SHOP_BATTLES
	return report


## The caches the battle's machines claimed (the bible's loot rows; built 7 November), banked as
## the kills are, on a battle won or held and never on a fall: each component one copy into the
## stores, each blueprint into the run's (a blueprint found twice is one), and their salvage,
## returned for the battle's total. The report keeps them under "loot".
func _bank_loot(b: Battle, report: Dictionary) -> int:
	var got := 0
	report["loot"] = b.loot.duplicate(true)
	for l in b.loot:
		got += int(l.get("salvage", 0))
		for cid in l.get("components", []):
			if db.components.has(str(cid)):
				components[str(cid)] = int(components.get(str(cid), 0)) + 1
		var bp := str(l.get("blueprint", ""))
		if db.components.has(bp) and not blueprints.has(bp):
			blueprints.append(bp)
	report["loot_salvage"] = got
	return got


## The first battle brings the fourth machine (the bible's squad row; Ryan, 19 November: "First
## battle, meadow, 3 machines from the draft, reward is a choice of 1 of 3 machines from the
## maker, or the missing 4th draft pick on loss"). Won, the host maker puts up OFFER_MACHINES of
## its machines and the choice waits (machine_offer, take_machine), on a stream of its own as
## the tender's is. Not won, or a maker with none the roster lacks, the draft's missing pick
## comes unasked: the machine left on the tender, and with nothing left there (a tender shorter
## than a squad) content's first tier-one machine the engine fields and the roster lacks, so no
## run is left a machine short of the fights sized for four.
func _bring_the_fourth(maker: String, battle_won: bool, battle_tier: int, report: Dictionary) -> void:
	if battle_won:
		var r := RandomNumberGenerator.new()
		r.seed = seed_value * 9173 + 61
		var picks := machines_of(db, maker, battle_tier, held_chassis(), OFFER_MACHINES, r)
		if not picks.is_empty():
			machine_offer = {"maker": maker, "choices": picks}
			report["offer"] = picks.duplicate()
			return
	var left := tender_left()
	if left.is_empty():
		var held := held_chassis()
		for id in db.chassis_of_tier(1):
			if db.chassis_runnable(str(id)) and not held.has(str(id)):
				left.append(str(id))
				break
	if not left.is_empty():
		report["sent"] = add_machine(str(left[0])).chassis


## The machines a maker puts up after a battle: up to `count` of those it could (machines_open),
## drawn by `r`; fewer when the maker has fewer and none when it has none. The quick campaign's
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


## The machines left on the tender (the draft's missing pick): what the run's tender offered
## that the roster does not hold, in the tender's order.
func tender_left() -> Array:
	var held := held_chassis()
	return tender(db, seed_value).filter(func(id) -> bool: return not held.has(str(id)))


## Take one of the machines the first battle's offer holds: it joins the roster in its stock
## loadout, ready. Null when no offer waits or `index` names none of its choices.
func take_machine(index: int) -> Machine:
	var choices: Array = machine_offer.get("choices", [])
	if state != PICK or index < 0 or index >= choices.size():
		return null
	var m := add_machine(str(choices[index]))
	machine_offer = {}
	return m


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


## The rule itself, for both modes (the quick campaign reads it too; the battle screen audit's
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


func _fall(c: City) -> void:
	c.fallen = true
	c.gate = 0
	# The rift stays open: the city's horde is loose and marches on the capital.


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
## be a forced city choice with no option to pass"); nor while the first battle's machine is
## still to be taken. False when refused.
func pass_turn() -> bool:
	if state != PICK or finale_due() or first_battle_pending() or not machine_offer.is_empty():
		return false
	_end_turn("")
	return true


## The finale forfeited (the Council's demand unmet: nobody to field and no Favour to rush a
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
## bleeds its city BLEED, and each fallen city's horde, the ones that bleed fells among them,
## drains the capital DRAIN. The turn's end is this, and the mission map warns by it.
func gates_after(fought: String) -> Dictionary:
	var out := {}
	var fallen := fallen_count()
	for c in cities.values():
		if c.capital or c.fallen or c.rift.is_empty() or c.id == fought:
			continue
		out[c.id] = maxi(0, c.gate - BLEED)
		if int(out[c.id]) <= 0:
			fallen += 1
	var cap := capital()
	if cap != null and not cap.fallen:
		out[cap.id] = maxi(0, cap.gate - DRAIN * fallen)
	return out


func _end_turn(fought: String) -> void:
	turn += 1
	for m in roster:
		if m.shop > 0:
			m.shop -= 1
	# Every open rift the player did not fight at bleeds its city, a gate at zero falling, and
	# every fallen city's horde drains the capital; at zero the run is lost.
	var left := gates_after(fought)
	var cap := capital()
	for id in left.keys():
		var c: City = cities[id]
		c.gate = int(left[id])
		if c.gate <= 0 and not c.capital:
			_fall(c)
	if cap != null and cap.gate <= 0:
		_fall(cap)   # as any city falls; the run is lost with it
		state = OVER
		won = false
		return
	convergence += CONVERGENCE_PER_TURN
	_open_rifts()
	for c in cities.values():
		c.quiet = maxi(0, c.quiet - 1)


## Open rifts up to the tier's count at standing, quiet-free cities; once the finale is
## due, one at the capital.
func _open_rifts() -> void:
	var cap := capital()
	if finale_due() and cap != null and cap.rift.is_empty():
		cap.rift = _roll_rift()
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
		c.rift = _roll_rift()
		open += 1


## A rift's factions (6 October: rolled when the rift opens, never fixed to a city). The
## lead is any faction not yet beaten; a guest, from GUEST_TIER, any other faction not beaten
## (Ryan, 26 October: a beaten domain "should stop being a guest in new rifts"). A run's first
## rifts, the ones open before its first battle is fought, are the opening domain's where
## content marks one (Ryan, 19 November: the first battle is the Meadow's, the one fought by
## three machines), so which city to defend first chooses the maker whose machines are offered
## and never the foe; no turn passes before that battle (pass_turn), so no other rift opens.
func _roll_rift() -> Dictionary:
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
	return _rift(lead, guest, int(bosses_beaten.get(lead, 0)) >= FINAL_AFTER and not finals_won.has(lead))


## A rift as it opens, whole: its domains, whether it is its lead's final, the tier it is locked
## at, and what its card names before it is fought (the bible's mission map row: the ground and
## the boss), its battle's seed, which draws the map's shape, and its boss (draw_boss; a final's
## is the domain's dealt hero and the capital's the party's line, so neither draws one).
func _rift(lead: String, guest: String, final: bool) -> Dictionary:
	return {"faction": lead, "guest": guest, "final": final, "tier": tier(),
		"seed": rng.randi_range(1, 1 << 30), "boss": "" if final or finale_due() else draw_boss(lead)}


## What a front's card says (the bible's mission map row), "" and 0 where it has none:
## {"city", "capital", "faction", "guest", "tier" (from 0), "final", "boss" (a foe id: the rift's
## boss, or its final's hero; "" at the capital, whose line is the party's), "ground" (a map shape,
## BattleMap.KINDS), "gate", "gate_max", "falls_in" (turns_to_fall)}. Empty for a city with no front.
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
		"gate": c.gate, "gate_max": c.gate_max, "falls_in": turns_to_fall(c.id)}


# ---------------------------------------------------------------- the hangar

## A machine's tier (ContentDB.machine_tier): its chassis's as it arrives, more for each upgrade.
func machine_tier(m: Machine) -> int:
	return db.machine_tier(m.chassis, m.branches, m.tier)


## The highest machine tier the Convergence opens: a tier's rifts open its machines' upgrades.
func open_tier() -> int:
	return clampi(tier() + 1, 1, 3)


## Why this machine may not be bought up a tier now with `pick`, "" when it may: between battles,
## the Convergence's gate, its branch's pick where its chassis has branches, and UPGRADE_PRICE
## salvage. A wreck in the shop may be bought up (it keeps its tier: "It's baked into the chassis").
func upgrade_error(uid: int, pick: String = "") -> String:
	var m := machine(uid)
	if m == null:
		return "no machine %d" % uid
	if state != PICK:
		return "between battles only"
	var err := db.upgrade_error(m.chassis, m.tier, m.branches, pick, open_tier())
	if not err.is_empty():
		return err
	if salvage < UPGRADE_PRICE:
		return "%d salvage" % UPGRADE_PRICE
	return ""


## Buy a machine up a tier, its branch's pick with it (the hangar's upgrade verb). False and
## nothing spent when upgrade_error refuses it.
func upgrade(uid: int, pick: String = "") -> bool:
	if not upgrade_error(uid, pick).is_empty():
		return false
	buy_up(db, machine(uid), pick)
	salvage -= UPGRADE_PRICE
	return true


## A machine bought up a tier, its branch's pick with it: the one change, for both modes (the
## quick campaign's upgrade pays nothing and reads it too; Structure 8).
static func buy_up(content: ContentDB, m, pick: String) -> void:   # `m` either mode's Machine (each an inner class of its own)
	m.tier = content.machine_tier(m.chassis, m.branches, m.tier) + 1
	if not pick.is_empty():
		m.branches.append(pick)


## Bring a wreck out of the shop now, for RUSH_PRICE Favour (each wreck its own cost).
func rush(uid: int) -> bool:
	var m := machine(uid)
	if state != PICK or m == null or m.shop == 0 or favour < RUSH_PRICE:
		return false
	favour -= RUSH_PRICE
	m.shop = 0
	return true


## Spend up to `spend` salvage on the capital's gate, REPAIR_COST a point, never past full.
## Returns the salvage spent.
func repair_capital(spend: int) -> int:
	var cap := capital()
	if state != PICK or cap == null:
		return 0
	var points := mini(maxi(0, mini(spend, salvage)) / REPAIR_COST, cap.gate_max - cap.gate)
	var cost := points * REPAIR_COST
	salvage -= cost
	cap.gate += points
	return cost


## Refit a hardpoint (instant, section 3; QuickRun.fit's verb): `slot` counts the chassis's
## hardpoints from 0. A component id fits one copy from the stores there, what the slot held going
## back to them; "" strips it. A slot past the fitted ones takes the next free hardpoint. False when
## refused: no battle under way, a slot the chassis lacks, nothing to strip, or none in the stores.
func fit(uid: int, slot: int, component_id: String) -> bool:
	var m := machine(uid)
	if state != PICK or m == null or slot < 0 or slot >= int(db.chassis[m.chassis].get("hardpoints", 0)):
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
