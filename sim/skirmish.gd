class_name Skirmish
extends RefCounted

## The dice skirmish. Machines have no positions. Foes stand in a two-rank, four-column
## formation, a pack what its eight slots hold: nothing steps into a kill's slot (no
## reinforcement inside a fight, Ryan, 6 November). The rules are docs/rules.md's.
##
## Round loop:
##   start_round()       a reboot's recovery, what cooling and regen are granted, roll every live
##                       machine's die (a die a commander held keeps its entry, a told one lands
##                       on its forecast), telegraph the foes' intents and their picks among their own
##   reroll([...])       up to REROLLS_PER_ROUND times, any subset of unspent dice, before or
##                       after spending others: a low number is information; a reroll always
##                       lands on a different entry (see Die.reroll)
##   assign(i, target)   spend a machine's entry on a foe (a weapon or a debuff) or on a machine
##                       (a buff; an Integrated shield or vent alike); the
##                       death check runs as the hits land, and a decided fight ends at once
##   reboot_mech(i)      a machine that has spent nothing gives its turn to a reboot: its shield
##                       drops at once and its heat with it, and both are whole as the next round
##                       opens (the rule of the shield and of heat, below)
##   use_power(s, i, c)  the commander's power in slot s on machine i (c: Direct Order's entry, or
##                       the Sprite a power is aimed at), each on its own cooldown in rounds, every
##                       one up as the skirmish opens (set_powers; the bible's section 8)
##   end_round()         the player's turn ends: a machine's Ablate takes its points, the shield
##                       first, and loses a stack, Scorched goes, then heat past the maximum burns
##                       hull; then the foes act, each after its own ticks, the dead are cleared,
##                       the machines' statuses tick, a part due grows back in its corpse's slot,
##                       and the outcome is checked
##   undo()              takes back the last spend or reroll, in the order made, back to the
##                       last roll (the round's, a reroll's draw, a spend's own); the screen's
##                       fight keeps the snapshots (keeps_undo); can_undo(), undo_depth()
##
## Every number is flat and small (the basics deal 3 for 4 heat; a stack is a point). Nothing
## rolls but the dice.

enum State { SETUP, ROUND_START, ASSIGN, DONE }
enum Outcome { NONE, VICTORY, DEFEAT }   # a fight ends in the foes' fall or the team's: there is no withdrawal (the long wall brief 3.5)
## How a spend at a foe pays for its hits (_pay_hits), the caller's to say: the firer's gauge takes
## the heat the pipeline makes of them (HEAT); a forging machine's gun paid ammo before it fired,
## and only a foe's debuff still heats it (AMMO: the Musk Ox's Desublimation Forge, the salvo's
## magazine); a burst of lights paid its heat and its vent as it fired, so its hits pay neither
## (FREE: the Giant Sloth's, _burst_lights). Passed as an `int`, as every enum here is (CLAUDE.md).
enum Pays { HEAT, AMMO, FREE }

const SQUAD_SPOTS := 4   # the squad's spots across the floor, one under each of the foes' columns (the screen draws them)
const DEFAULT_COLUMNS := 4   # the formation's width (Ryan, 23 September: four plays better than three)
const REROLLS_PER_ROUND := 2   # two since 6 November (Ryan: a reroll gained is worth more, and two is the standard; a trial)
## The shapes a foe past a strike's target stands in (area by shape, numbered: Ryan, 28 October),
## each its own number in place of the roll (area_shapes, area_number).
const AREA_ROW := 1      # beside the target in its rank: Spread's
const AREA_COLUMN := 2   # the other rank of its column: Penetrate's
const AREA_ALL := 3      # any other foe a reach over every foe adds: nothing
const AREA_SIDE := 5     # the foe to the right of the target in its rank: the Macaque's Beam Rifle's blow, beside any area's (19 November)
## A spend's hits in the order they land (_hit): the entry's strikes, the sword's hit again after
## each (the Macaque's Beam Sword, 19 November), and a Ricochet's after them all.
const HIT_STRIKE := 0
const HIT_AGAIN := 1
const HIT_BOUNCE := 2
static var overheat_scale: int = 1   # hull an overheat burns a point of heat past the maximum; tools/balance.gd's --overheat sets it for one run's what-if (30 October)
## The Phased trial (Ryan, 20 November: "Set the debug toggle for phased"; the reactive form of
## docs/domain_statuses_proposal.md, section 5): a debug build's TRIALS → PHASED and RIFTGATE_PHASED
## set it (Settings.field_trial). At once, a machine's Phased lands as its entry is spent and stands
## until the round ends, and every foe whose pick it was and that can no longer reach it picks
## again (_phase_at_once); off, it lands as the round ends and stands through the next, the
## game's. A foe's Phased lands as the round ends either way.
static var phase_at_once: bool = false
static var pilot: Dictionary = {}   # chassis id -> heat it gains as each round opens, a what-if for tools/balance.gd's --pilot (the Whip Scorpion's pilot light, 3 November); never content
# One more what-if on the overheat (Ryan, 30 October), set by tools/balance.gd for one run: every
# overheat Corrupts the component that took the gauge past the maximum, so many stacks
# (--overheat-corrupt N).
static var overheat_corrupt: int = 0
static var piece_names: Dictionary = {}   # component id -> its name in content, for the log; ContentDB fills it as it loads
## The reboot, the shield's and the heat's rule (Ryan, 13 November; folded in on his go of 15
## November: "Go ahead on the fold and build"; git show 0031c913:docs/briefs/refit_pass.md, section 22, has his
## words and the spec line by line):
##   - A chassis has no shield regen and no cooling of its own; a module, a passive or a status
##     may grant either (shield_regen_of, cooling_of).
##   - A machine that has spent nothing this turn may reboot (reboot_mech): its shield goes to
##     nothing at once, and as the next round opens its heat is nothing and its shield whole.
##     Nothing forces one.
##   - Heat past the maximum stays (MechState.overheat_stacks), and at the end of the player's
##     turn every point of it burns a point of hull, every turn it stands ("the overheat damage
##     stacks, damages the hull every turn for the total stacks, and keeps building until the
##     player is essentially forced to reboot, or die").
##   - The first time a machine's heat passes its maximum since its last reboot its shield
##     breaks at once, and whatever an overheat sets off fires: once between reboots.
##   - A shield at nothing is broken, whatever took it there, its own machine's spend or cost
##     included ("you can break yourself"), and gains no shield by any method until the reboot.
##   - A Barrier is a buff in front of the gauges and is untouched by any of it.


class MechState:
	var unit: Unit
	var die: Die
	var heat: int = 0:
		set(v):
			heat = v
			if heat <= heat_max:
				hot_entry = -1   # back at or under the maximum (a vent, the settle): no spend stands accused (the overheat's what-ifs)
	var heat_max: int = 60
	var face_index: int = -1
	var assigned: bool = false
	var free_rerolls: int = 0   # rerolls of this die alone left this round, from a passive, on top of the team's
	var ammo: int = 0           # the magazine (the Musk Ox's Desublimation Forge): a resource beside heat, never a status
	var ammo_max: int = 0       # its size; 0 for a machine that forges nothing
	var hot_entry: int = -1     # the entry whose spend last took the gauge past its maximum this turn (the overheat's what-ifs)
	var spends: int = 0             # the entries it has spent this turn: a reboot is for a machine that has spent nothing
	var rebooting: bool = false     # it gave this turn to a reboot: its heat went as its shield dropped, it is bare through the enemy's turn, and its shield is back as the next round opens
	var shield_broken: bool = false # its shield has stood at nothing since its last reboot: it gains none by any method until the reboot's recovery
	var overheated: bool = false    # it has overheated since its last reboot: one overheat, and one shield broken by it, between reboots
	var ray_from: int = -1          # the entry its die showed before its reboot piece came up (the Whip Scorpion's Death Ray, Skirmish.reboot_mech); -1 while it is not up
	var killed_round: bool = false  # an attack of its own killed this round: what its passive reads as the round ends (on_round_kill: the Ammit's flare)
	var offhand: int = -1           # the form its offhand holds, by its place in the cycle (Effects.offhand_forms: the Macaque's); -1 for none
	var last_used: Face = null      # the die entry it used last this skirmish, null before its first use: what Spitter I carries (the Cottonmouth's, Ryan, 28 November: "the last used component"), the entry itself, so a die that folds or turns keeps it
	var last_shape: int = 0         # the shape of that use: AREA_ROW (a Spread shot, aimed at the front rank), AREA_COLUMN (Penetrate, at the back) or 0 (no shot): what Stalker I compares
	var held_entry: int = -1        # the entry a commander's lock keeps (Lock In, Skirmish.use_power): the die rerolls nothing this round, used or not, and opens the next on this entry with no roll; -1 for none

	## The heat it carries past its maximum, a stack a point (the reboot's Overheated).
	func overheat_stacks() -> int:
		return maxi(0, heat - heat_max)

	## The entry showing, as it is right now: a disabled one shows as blank (the component
	## itself is untouched; the status is what says so).
	func face() -> Face:
		if face_index < 0 or face_index >= die.faces.size():
			return null
		if Effects.is_entry_disabled(unit, face_index):
			return Face.disabled_stand_in(die.faces[face_index])
		return die.faces[face_index]

	func alive() -> bool:
		return unit.hull > 0


## The order a hit's riders land in (_queue_riders), each hit's in turn, so the log tells them so
## and a needle's bolt fires on what stands as its needle lands: the passives' lays (the Ambush's
## Vitriol, the needles), each keyword that lays its status (its number in stacks, or one), the stun,
## the Web Bomb's web, the Harpoon's pin and Purge. A Ward turns every one of them away (_lay).
const RIDER_ORDER := ["lays", "ablate", "suppress", "web", "cryo", "sap", "brittle", "volatile_gas", "aftershock", "pin", "dispel", "shock", "expose"]




## What one source lays on the Sprites it reaches, every mark through _lay and told and counted once
## at its end (_close_lays): a use's riders, queued as its hits land and landed at its Resolve (rule
## 31: "riders land here, so no hit of a use feeds on what the use lays"), a Mine's blast, the drill,
## a burst web, the gas, what a Frame struck lays on its striker, a lay on the foe in front.
class Lays:
	var by: String = ""                # who lays, for the line that tells it; "" where the source says its own
	var source := "mech"               # the modifier's source (the drill's mark names its driller)
	var through_ward := false          # its source ignores Ward (the Inertia Drill's)
	var payload := {}                  # what a mark with a payload carries: a Mine's riders
	var landed: Effects.Modifier = null   # the modifier the last lay stood up, for a mark that carries more
	var queued: Array[Callable] = []   # a use's riders, in the order its hits earned them
	var gained := {}                   # Sprite -> {status: what it gained}: the line, and the Paradox's count (a status a Sprite, an application)
	var turned := {}                   # Sprite -> [status]: what its Ward turned away
	var webbed: Array[Foe] = []        # the Sprites a web caught, for its line
	var told_shut := {}                # the Sprites a condition turned a keyword from, told once
	var doubled := 1                   # a use's stacks multiplied (an on_attack multiply_stacks)
	var exact := false                 # a timer laid at the count given, below its own where it says less (Peacekeeper II's 1 Exposed)
	var answers := -1                  # the foes' blow (its turn_events seq) a struck Frame answers with what it lays, for the screen's replay (turn_needles); -1 for none


## What a weapon's or a debuff's hits did (_hit), for the spend that fired them to tell them and pay
## for them (_finish_hits).
class Hits:
	var reach: int = 0              # the entry's reach as the hits began (the runner's reach tally)
	var aimed_back := false         # the target stood in the back rank as they began (the tally)
	var heat := 0                   # the spend's heat through the pipeline, once a spend
	var vent := 0                   # what the firer's modifiers vent off it
	var dealt := 0                  # hull the blows took off foes standing, for the tally
	var total := 0                  # what the hits landed on their own foes, for the log and the screen
	var armoured := 0               # what the target's armour took off, for the log
	var fired := 0                  # what Vents all fired into every blow, for the log
	var vented_all := 0             # the heat Vents all emptied, for the log
	var reached: Array = []         # every foe the blows reached, felled or not (the casings' refund)
	var thawed := 0                 # Cryo stacks the hits spent, cooling the hitter once its heat lands (_pay_hits)
	var damaged := 0                # the foes the blows took HP off (the on_damage trigger's read)
	var hit_heated := 0             # the heat the hits gave their machine as their riders landed (the Incinerator's), for the log
	## What the hits aimed at the spend's target fired at it, for the Mine its machine leaves there
	## (Ryan, 9 November: "the mine should take the entire result of the spend, then apply it"):
	## each status's stacks every hit laid, as its machine deepened and doubled them, its Purge
	## and Chain at every hit's number, the flags once (Skirmish.mine_riders' shape).
	var mine := {"stacks": {}, "dispel": 0, "chain": 0, "keywords": []}

	func mine_stack(sid: String, n: int) -> void:
		if n <= 0:
			return
		var st: Dictionary = mine["stacks"]
		st[sid] = int(st.get(sid, 0)) + n

	func mine_flag(k: int) -> void:
		var kws: Array = mine["keywords"]
		var name := str(Face.KEYWORD_NAMES.get(k, ""))
		if not name.is_empty() and not kws.has(name):
			kws.append(name)


var rng := RandomNumberGenerator.new()
var mechs: Array[MechState] = []
var packs: Array[Unit] = []
var columns: int = DEFAULT_COLUMNS
var terrain: int = BattleMap.Terrain.PLAIN   # the ground the fight is on (the contact hex), for the screen
var ground: String = "plain"                 # its word for the header, a wall by its look (BattleMap.ground_id)
var front: Array = []
var back: Array = []
var dealt: Array[Foe] = []   # the foes dealt to the fight before it begins (add_foes); `begin` stands them in the formation and leaves none waiting, so nothing reads it after (no reinforcement inside a fight, Ryan, 6 November)
## A fallen part whose core will regrow it holds its slot until it does (Ryan, 7 November: "anything
## that regrows should leave it's corpse in place, to make it clear"; "How on earth would that
## spot ever get filled?"): Vector2i(rank, column) -> the fallen part. Nothing steps into it.
var corpses: Dictionary = {}
## The lights standing over the enemy's slots (the Giant Sloth's gun at two Charges, Ryan, 30
## November): a record a use, laid order, {mech: its machine's place in the squad, slots: the lit
## Vector2i(rank, column), face: the form it fired as content writes one, with its slot's fields
## (component, fixed, tags), fired: every modifier its machine carried as it fired, as SaveGame writes
## them}, each bursting as the round ends (_burst_lights). A light is its slot's, whatever stands in it
## then.
var lights: Array = []
## The lights' last burst, for the screen as the round ends: a record a use {mech, component: the gun
## that fired them, slots, blows: its hits as spend_blows records them, acts: the last acts its kills
## brought, as last_acts does}.
var light_bursts: Array = []
var round: int = 0
var rerolls_left: int = 0
var state: int = State.SETUP
var outcome: int = Outcome.NONE
var log: Array[String] = []
var _last_gasp: Foe = null   # the Sprite whose fall's act is resolving, its lines named by the term (_move_name)

## The most recent attack, for the screen to show: {mech, target, rolled, final, tags}; the tags it
## was fired with (the Cottonmouth's drum adds its own) say how the screen animates it, a lunge in
## place of a kick back for melee with nothing that crosses the field.
var last_roll: Dictionary = {}
## The fight's share of the run's Sponsorship measures (the bible's Sponsorship row; tallied 21
## October, never shown live): damage the team took on shield and armour, dice spent on
## entries that deal damage and on entries that deal none.
## The battle adds them up with the hexes its machines move; each maker's content names its own.
var sponsorship := {"guarded": 0, "damaging_spends": 0, "quiet_spends": 0}
## What each reach did this fight, for the balance runner's reach table (tools/balance.gd):
## by reach name, the spends, the hull its blows took off foes, the spends aimed at the back
## rank and the heat paid. Never read by the game.
var reach_tally: Dictionary = {}
## The damage the foes dealt by the rank they struck from. The runner's alone.
var taken_by_rank: Dictionary = {}
## The returns a spend holds until it ends (Ryan, 7 November: "check death - end spend -
## revive/split"; "nothing normal should hit a unit and it's revive/split/spawn in the same
## spend"): while a die entry is spent its kills are checked and their slots cleared as ever,
## but a foe getting back up and a split's arrivals wait in these, [foe, rank, column] each,
## until the spend is done (_release_returns). Outside a spend they return at once. The hold is
## the spend's scope, opened and closed by _assign alone and read by every death check inside
## it, the falls a Mine's blast in the spend makes included (a blast set off by a spend is part
## of it: the audit's Question 9, settled with the Lammergeier's rework, 9 November).
var _holding_returns := false
var _risers: Array = []
var _splitters: Array = []
## The Mines of the foes the death check under way has cleared, each blowing once their slots
## are clear and before what the falls bring back stands (_clear_dead_slots): {mine, rank, col,
## massive, where, by: the foe that carried it}.
var _blasts: Array = []
## The enemy's turn is under way (_enemy_turn): a Mine's Disrupt does nothing then, the foes' moves
## being under way.
var _enemy_acting := false
## The round is ending (_finish_round): every foe has had this round's turn, so a stun laid now
## (a web's burst, a Paradox the gas trips) costs it its next (_suppress).
var _round_over := false
## From the enemy's turn until the next round opens, the picks among the foes' own hold (Ryan, 26
## November: a shift "should only happen on the players turn"): none is drawn again, and no stun
## reads as freed, the cleanse itself lifting it.
var _foes_turn := false
## The machine whose spend, or whose lights' burst, is under way: the one that makes
## the kills its death check clears, as the kill trigger reads them (_after_kills). Null
## outside one: a tick's kill, a Mine blowing in the enemy's turn and a foe's own burst are
## nobody's. A fall's curse lands on it (_last_act).
var _killer: MechState = null
## Every blow of the last enemy turn, in order, for the screen to replay:
## {foe, mech (index), absorbed, through, blocked, broke_shield, shield, hull,
## seq, name, boss, all}. `seq` orders it among the turn's specials; `name` is the move's shown
## name, `boss` whether a massive foe struck and `all` whether the blow struck every machine,
## for the plaque (decided 9 October; `all` 15 October).
var turn_events: Array = []
## Every Sonic Needle a blow on a machine laid on its striker in the last enemy turn, in order, for the
## screen to fly from the needler's spines as the replay lands that blow (Ryan, 2 December: "is there a
## way to actually incorporate the spines into when it applies Sonic Needle"): {mech: the needler's
## index, foe, status, seq: the blow's (turn_events'), after: the foe's stacks with it, left: what its
## bolt left, -1 when it fired none, bolt: [[foe, HP lost, HP after], ...] every conductor the bolt
## pinged}. A spend's needles and bolts are its blows (spend_blows' "needle" and "bolt").
var turn_needles: Array = []
## The last acts of foes that fell during the latest spend (15 October), for the screen to name
## and land: {foe, name, mechs (indices struck), gauges (each struck machine's [shield, hull] as
## the act met it, so the screen lands the act's damage with the act)}.
var last_acts: Array = []
## Every foe a kill brought back this round, in order (Ryan, 7 November: "a revive or a split
## SHOULD be a preview chip that shows up, taking the place of a death chip"): {foe, how:
## "rises" for a foe getting back up, "splits" for one whose arrivals stood}. The round preview
## reads its copy's; cleared as each round opens.
var returned: Array = []
## Every blow the latest spend landed on a foe, in the order it landed, for the screen to land a
## blow at a time in step with the strikes (Ryan, 2 November: "flechette pod and other multistrikes
## need to clearly show the strikes in order, with individual ticks of damage ... damage needs to
## be timed to the animation across the board"): {foe, strike (from 0, a later blow after the last),
## taken (what the blow took off its HP), hp (after it), kind ("strike", "ricochet", "area",
## "chain", "spill", "mine", "needle" or "bolt")}, a blow on a foe an earlier hit felled
## included. A Sonic Needle the spend laid is a "needle" of its own beat that takes nothing (Ryan, 2
## December: the spines in the needle's lay), with `by` (the needler's index), `status` and `after`
## (the foe's stacks with it); its bolt's pings are "bolt" blows a beat after it, with `by`,
## `status`, `from` (the foe it fired in) and `left` (what it left there). Cleared as a spend begins;
## the rules never read it.
var spend_blows: Array = []
## What the latest spend did to its own machine's gauges, step by step in the order it resolved,
## for the screen to play a beat each (Ryan, 20 December: "Petrel uses a corrupted face, gains
## shield from heat, those should happen in order"): {mech, kind, cause, n, before, after, broke},
## `before` and `after` the machine's [shield, hull, heat] either side of the step. Its price, paid
## at its Commit before any hit: "toll" (a shield cost), "bite" (a corrupted entry's), "volatile"
## (a volatile entry's hull, or a passive's price per spend, `cause` its name); then, after its
## hits, "heat" (the use's own heat, `broke` where its overheat broke a standing shield) and
## "heat_gain" (the shield gaining it stood up, `cause` the passive's name). Cleared as a spend
## begins; the rules never read it.
var spend_steps: Array = []
var _using := false   # a use is resolving (_assign): the heat its own entry lays is a step of it
## The foes the latest spend at a foe reached, felled or not (Hits.reached): what a grant on its
## own machine counts a stack for (Face.self_statuses' per_foe). The rules never read it otherwise.
var _reached_last := 0
## The Sprites the use in hand's Lures turned onto its machine (_lure), its own Lure and the Drone's
## Resolve lure alike: what Warden II reads at its Resolve (_rapid_by_lure). Cleared as a use begins.
var _turned_by_use := 0
## The zap the spend in hand paid for (the Buzzard's: _pay_zap), added to its every blow; 0 between spends.
var _zap_now := 0
## The heat scale on the spend in hand's every blow (the Whip Scorpion's: Effects.heat_damage_multiple),
## read as its hit begins, before a shot fires that heat; 1 between spends.
var _scale_now := 1.0
## The multiply on the number of every blow of the use in hand that its Commit doubled (the Cassowary's
## Spun Up at 6: Use.base_times); 1 between spends.
var _base_now := 1.0
## Every special of the last enemy turn (a defend, buff or debuff in place of a blow), for
## the screen to announce on its plaque in order: {foe, name, kind, seq}.
var turn_specials: Array = []
## Every foe whose action a stun took in the last enemy turn, at its place in the order, for the
## screen to show it lost (Ryan, 9 December: "There needs to be a suppressed animation or something
## to indicate it's skipping its action"): {foe, seq}. The rules never read it.
var turn_skips: Array = []
## Every Sprite's own turn's end in the last enemy turn, a tick at a time at its place in the order,
## after its action, for the screen to land each on it in turn (Ryan, 20 December: "end of turn
## effects ... should happen in order, breaking it down"): {foe, seq, status ("ablating",
## "vitriol" or "regenerating"), n (the HP it took, or stood up), hp (after it), left (the status's
## stacks after it)}. The rules never read it.
var turn_ticks: Array = []
var _seq: int = 0   # the order of the turn's blows, specials, skips and ticks, shared by the lists
## The team's kills this fight (is_kill), counted at the death check: a spend's kills are the
## difference across it (the kill triggers), and a grudge reads the whole.
var team_kills: int = 0
## The same by pack and type, pack id -> {content id: kills}: the battle's count of kills
## (kills_by_type).
var kills: Dictionary = {}
## A dealt composition's layout (the long wall brief, section 6; Battle._build_skirmish passes it
## when the fight holds that one pack): eight cells, the front rank's four then the back's, each
## a foe id or "" for empty. The first deployment places by it; empty, the heaviest hitters first.
var layout: Array = []
## The twin slot (Ryan, 26 October: the Gel's halves "should exist as a pair taking the place of
## one unit"): Vector2i(rank, column) -> the right-hand half, the left standing in front or back
## as any foe. The slot is one slot to the formation, full while either stands, so nothing else
## joins it; an area blow that reaches it reaches both, a single-target blow the one it is spent
## on. When one falls the other keeps the slot alone,
## and with both gone it is a plain slot again: the pair exists only as its split made it.
var twins: Dictionary = {}
## The runner's Mine tally (the game never reads it): spends that left a Mine, Mines that blew,
## the drone's detonations and the Mines the Contractor gathered, and the HP the blasts took.
var mine_tally := {"laid": 0, "blasts": 0, "detonated": 0, "gathered": 0, "damage": 0}
## The player's turn's end as it resolved (_end_player_turn), every step in the order it came, for
## the screen to play a beat a step before the foes' turn (Ryan, 20 December: "end of turn effects,
## like getting ablate and knell and overheat should happen in order, breaking it down") and the
## round preview to read: {mech (index), kind, status (the term it is shown by), n (what it moved),
## shield, hull, heat (its gauges after it), broke (it took a standing shield to nothing, or an
## overheat it brought did), left (the status's stacks after it)}, `kind` one of
##   "ablate": its Ablating's points, off the shield first, then the hull past armour;
##   "regen": the shield its Regenerating stood up;
##   "cool": the heat its Coolant took, `rebooted` where that rebooted a raging machine;
##   "doom_tick": a stack of a doom gone (n 1);
##   "doom": a doom's last stack striking, `n` what it took;
##   "heat": the seal's heat;
##   "burn": the hull its heat past the maximum burnt, `over` that excess.
## A change with no gauge (Empowered halving, a status fading) is not a step: it settles with the
## turn (Ryan, 21 December: "Changes with no bar can resolve as they do now").
var turn_end: Array = []
## Every overheat of the fight, in the order they came (_overheat): {mech (index), broke (its
## shield stood, and the overheat took it to nothing)}. Never cleared: the screen reads what a
## spend added, to shatter the shields it broke as the spend lands, the round preview what its
## copy added, for the Broken it brings, and the runner how often a machine overheats.
var overheat_log: Array = []
## The turn event of the blow that has just landed on a machine ([event index, machine index]),
## while what it sets off on that machine resolves (its Hull Damaged, its When Hit): an overheat
## the blow's heat brings breaks the shield on that event, so the replay shatters it on the
## blow's beat (the Nemesis's Crucible Capacitor). Empty outside a blow.
var _blow_event: Array = []
## The foes that have finished their action in the enemy turn under way, so a suppress that
## lands on one of them afterwards (a machine's loop catching a status it just gained) skips
## its next action rather than an action already taken.
var _acted: Array = []
var _move_hits: Array = []   # the machines this foe's debuff move has hit in its action, each answering once (_debuff_hit)
var _move_seq := -1          # that move's seq in turn_specials, what the needles answering it play from
var _gold_due: Dictionary = {}   # a foe gone gold this turn: its count, laid as its turn ends (Golden, a timer)
## The round preview (Ryan, 26 October: it "should account for every single thing that will
## happen other than 1) random active effects ... and 2) player decisions"): set on a copy of the
## fight that plays the rest of the round (preview_round), so every rule runs as it will, and a
## random draw is never made there: the copy holds it back and notes it, and the preview
## promises nothing a roll decides.
var previewing := false
## Rerolls a foe's roar has cost the team for the coming round.
var reroll_debt: int = 0
## The rerolls a drain took from this round, as it opened: what the REROLL button's note says
## while the round lasts (Ryan, 15 November: "There should be an effect on the reroll button
## when this happens"). The count itself is rerolls_left.
var drained: int = 0
## The drains that landed in the enemy's turn just played, for the screen to strike the REROLL
## button as each lands: {foe, value, seq}.
var turn_drains: Array = []
## The team's rerolls banked as the last player's turn ended (Maverick's Playbook, the Giant
## Petrel's; built 30 October), back at the next round's start while a banker fights.
var banked: int = 0
## Makes a foe from a content id, for a summoning action; set by the battle (the content
## database), left empty by tests, in which case a summon calls nothing up.
var foe_factory: Callable = Callable()
## The undo (Ryan, 2 November, the randomness pass: "undo to your last roll"): every spend and
## reroll since the last draw from the stream can be taken back, in the order made, the fight
## put back as it was before each. A draw is the floor, since a draw taken back would show its
## result for free: the round's roll, a reroll that draws, a spend that draws inside itself
## (Rapid's reroll, a roll again). A stepping die draws nothing, so
## its step is no floor. The screen's fight keeps the snapshots (the save's own dictionaries,
## SaveGame.snapshot_skirmish); the runners and the preview's copy keep none, and the bars are
## kept whoever plays.
var keeps_undo := false
var history: Array[Dictionary] = []   # the fight before each spend or reroll since the last roll, in order
var roll_marks: Array[int] = []       # the log's length at each roll of the fight: the trail's bars
## The commander's powers this skirmish (the bible's section 8, built 3 December; Commander.build),
## in slot order, each a record of its own: {id, name, effect, value, cooldown, ready}, `ready` the
## first round it may be used again (0: up as the skirmish opens, every one). Empty for a fight no
## commander leads: the runners, the campaign and the tests' own.
var powers: Array = []
## The columns a commander's rank flip traded this turn (Feint; Ryan, 4 December: "Flipping the ranks
## for one turn is actually pretty cool. That could work."), by index, each trading back as the
## Frames' turn ends, before the Sprites act (trade_ranks_back). Empty with no flip standing.
var flipped_columns: Array = []


func _init(seed_value: int = 0, columns_arg: int = DEFAULT_COLUMNS) -> void:
	rng.seed = seed_value
	columns = maxi(1, columns_arg)
	front.resize(columns)
	front.fill(null)
	back.resize(columns)
	back.fill(null)


# ---------------------------------------------------------------- setup

func add_mech(u: Unit, d: Die = null) -> MechState:
	# Every machine in a fight answers to an id of its own: a mark that names its machine (a drill's, an
	# Enforcer's) reads it, so one that comes in carrying an id a machine here has already
	# (a standalone fight's builder numbering nobody) takes the next free one. A battle's are its own,
	# and never collide.
	for other in mechs:
		if other.unit.id == u.id:
			var top := 0
			for m in mechs:
				top = maxi(top, m.unit.id)
			u.id = top + 1
			break
	var ms := MechState.new()
	ms.unit = u
	ms.die = d if d != null else u.die
	ms.heat_max = u.heat_max
	# The magazine opens each fight at its start (the Musk Ox's Forge, Ryan's go of 21 October).
	var forge := Effects.forge_rule(u)
	if not forge.is_empty():
		ms.ammo_max = maxi(1, int(forge.get("value", 10)))
		ms.ammo = clampi(int(forge.get("start", 0)), 0, ms.ammo_max)
	mechs.append(ms)
	return ms


func add_foes(list: Array, from_pack: Unit = null) -> void:
	for f in list:
		if from_pack != null:
			f.pack_id = from_pack.id
		dealt.append(f)
	if from_pack != null and not packs.has(from_pack):
		packs.append(from_pack)


## The grid a fight deals these foes, as a formation shows it (FormationBox, in Unit.layout's
## order: the front rank's four cells, then the back's, each a foe id or "", a massive foe in its
## front cell): the fight's own deal (_deal) on a fight of its own, so the map's formation of a unit
## with no grid of its own, the boss's (Ryan, 1 December: "can't we just open its formation like any
## pack?"), never disagrees with the fight it opens.
static func dealt_cells(foes: Array, columns_arg: int = DEFAULT_COLUMNS, layout_arg: Array = []) -> Array:
	var sk := Skirmish.new(0, columns_arg)
	sk.layout = layout_arg.duplicate()
	sk.add_foes(foes)
	sk._deal()
	var out: Array = []
	for rank in [0, 1]:
		for col in range(4):
			var f: Foe = sk.foe_at(rank, col) if col < sk.columns else null
			out.append("" if f == null or (rank == 1 and f.is_massive()) else f.content_id)
	return out


## The first deployment: heaviest hitters first, so they stand left and strike first, and the
## player sees the big blow coming from the jump. Ties keep arrival order, so a formation is
## predictable; a dealt layout places its own cells.
func _deal() -> void:
	var ordered: Array = dealt.duplicate()
	var ranked: Array = []
	for i in range(ordered.size()):
		ranked.append([ordered[i].threat(), -i, ordered[i]])
	ranked.sort_custom(func(a, b) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	dealt.clear()
	for r in ranked:
		dealt.append(r[2])
	if layout.is_empty():
		_first_deployment()
	else:
		_deploy_layout()


func begin() -> void:
	_deal()
	if not dealt.is_empty():
		# A pack is what its eight slots hold (no reinforcement inside a fight). Every fight the
		# game deals is one pack, validated to fit, and the main menu fits its own, so nothing
		# reaches here; a fight given more stays honest all the same: what does not stand was
		# never in it and is no kill (the tally counts only what a death check clears).
		log.append(Templates.say("log.formation_full", {"n": dealt.size()}))
		dealt.clear()
	_refresh_guards()
	for f in field_foes():
		_arm_lock(f)
	state = State.ROUND_START
	# Passives that fire once as the fight begins.
	for ms in live_mechs():
		_fired(ms, Effects.fire(ms.unit, "on_skirmish_start"), Templates.say("log.skirmish_start"))
	# The offhand (the Macaque's, Ryan, 19 November): every fight opens on its first form.
	for ms in live_mechs():
		_take_up_form(ms, 0)
	# A folded die's Changed Over (the Clydesdale's): its chip says the Carriage active from the first round.
	for ms in live_mechs():
		Effects.lay_carriage(ms.unit)


# ---------------------------------------------------------------- queries

## A foe with a move locked behind an Approach (`unlocks_after` on the move: the Pilgrim's Chef's
## Knife, 29 November) carries that many stacks from the fight's start.
func _arm_lock(f: Foe) -> void:
	for a in f.actions:
		var n := int(a.get("unlocks_after", 0))
		if n > 0 and not Effects.has(f, "approach"):
			Effects.stack(f, Effects.STATUS["approach"], Effects.SKIRMISH, "foe:" + f.content_id, n)


## Every foe on the field once. A massive foe sits in both slots of its column.
func field_foes() -> Array[Foe]:
	var out: Array[Foe] = []
	for r in range(2):
		var row: Array = front if r == 0 else back
		for col in range(row.size()):
			var f: Foe = row[col]
			if f != null and not out.has(f):
				out.append(f)
			var t: Foe = twins.get(Vector2i(r, col), null)
			if t != null:
				out.append(t)   # the right-hand half acts after the left
	return out


## The other half of a twin slot's pair (the Gel's), or null.
func twin_of(f: Foe) -> Foe:
	if f == null or f.rank < 0 or f.column < 0:
		return null
	var key := Vector2i(f.rank, f.column)
	if not twins.has(key):
		return null
	var right: Foe = twins[key]
	var left := foe_at(f.rank, f.column)
	if f == right:
		return left
	return right if f == left else null


## A slot's foes, the left first: one, two for a twin slot's pair, or none.
func slot_foes(rank: int, col: int) -> Array[Foe]:
	var out: Array[Foe] = []
	var lead := foe_at(rank, col)
	if lead != null:
		out.append(lead)
	var t: Foe = twins.get(Vector2i(rank, col), null)
	if t != null:
		out.append(t)
	return out


func foe_at(rank: int, col: int) -> Foe:
	return front[col] if rank == 0 else back[col]


func is_exposed(col: int) -> bool:
	return front[col] == null


## Is this foe in Direct reach: the front rank, a back-rank foe whose column's front is empty
## (the layout, nothing said about it), or any foe carrying Exposed (the debuff, 21 October).
func in_direct_reach(foe: Foe) -> bool:
	if foe == null or foe.rank < 0:
		return false
	return foe.rank == 0 or is_exposed(foe.column) or Effects.has(foe, "exposure")


func live_mechs() -> Array[MechState]:
	var out: Array[MechState] = []
	for m in mechs:
		if m.alive():
			out.append(m)
	return out


## The live machines `by` reaches (is_out): the ones a foe may pick, and every one its blow or
## its special at every machine lands on (a foe's turn, a last act, the forecast, a scorch all;
## the audit's ninth bug, 8 November). A Swallowed machine is none of them, whoever asks (a
## foe's swallow, 30 October); a Phased one is among them for a Phased foe alone. Unsaid, as a
## foe that is not Phased reads them.
func targetable_mechs(by = null) -> Array[MechState]:
	var out: Array[MechState] = []
	for m in live_mechs():
		if not is_out(m, by):
			out.append(m)
	return out


## Phased's rule (Ryan, 19 November: "Phased: Cannot be targeted, damaged, or affected in any way
## by non-phased units"), the one question every path asks of who lands a thing and whom it
## lands on: can `by` reach `whom`, each a machine in the fight (or its Unit) or a foe, from
## either side to either side? Yes when `whom` is not Phased, when `by` is Phased too, or when
## they are one unit, which always reaches itself (Effects.reaches). An effect's source is the
## unit that lands it now: a spend's is its machine, a move's or a fall's its foe, and what a
## status does is its carrier's, so everything a Phased unit carries acts on it, and a Mine or a
## web on a foe reaches what that foe reaches. Where a piece's own words name who lands a thing,
## they say whose it is: a needle's bolt is the Echidna's, which fires it. So a Phased unit acts on
## everybody, and nothing of a unit that is not Phased lands on it: no pick and no die, no
## blow, area or arc, no rider, debuff, purge or cleanse, no buff, mend or shield, its own
## side's included. Every list of whom a spend or a move lands on is read through here, so the
## resolver, the bot and the screen ask the same.
static func reaches(by, whom) -> bool:
	return Effects.reaches(by.unit if by is MechState else by, whom.unit if whom is MechState else whom)


## Is the machine Swallowed (a foe's swallow, 30 October: out of the fight until its rounds run
## out or its swallower falls)?
static func is_swallowed(ms: MechState) -> bool:
	return ms != null and Effects.has(ms.unit, "swallowed")


## Is the machine beyond `by`'s reach: Swallowed, out of the fight whoever asks, or Phased where
## `by` is not (reaches)? Unsaid, as a unit that is not Phased reads it. The two part on more
## than who reaches them (Ryan, 16 November: "Swallowed it's out of play so everything should
## pause"): a Swallowed machine is out of play, its die spent, nothing damaging it and
## everything it carries waiting (paused); a Phased one acts, and everything it carries acts on
## it.
static func is_out(ms: MechState, by = null) -> bool:
	return ms != null and (is_swallowed(ms) or not reaches(by, ms))


## Is everything this machine carries paused (Swallowed)? No stack fades, halves or pays, no
## timed status runs out but the swallow itself (each moves a round later for every round's end
## it sits out: Effects.pause_round), nothing of its own cools, regenerates or fires, a buff of
## its own holds nothing on the field, and it burns nothing: the rounds it sat out never came
## for it. Let go as its swallow's rounds run out or sooner (its swallower felled or hurt), it
## goes on from where it stood. Two things are no clock and reach it all the same: an
## event of its fight (a foe felled banks its count), and a reboot it had begun, which recovers
## as the next round opens, the second half of a turn it gave before it was taken.
static func paused(ms: MechState) -> bool:
	return is_swallowed(ms)


## The pack's own foes left standing, on the field or waiting: what it keeps on the map. A pack
## is one foe type times a strength (docs/rules.md, the packs), so a foe that joined it in the
## fight (a Gel's half, a raised Revenant, a part) is never a survivor: counted, it would come
## back as one of the pack's own and the pack would grow (the mechanics audit, 25 October).
func survivors_for(sq: Unit) -> int:
	var n := 0
	for f in field_foes():
		if f.pack_id == sq.id and f.alive() and is_own(sq, f):
			n += 1
	return n


## Is this foe one of the pack's own, the foes it came with (a readied one that got back up
## among them), rather than one that joined it in the fight (a Gel's half, a summon, a part)?
## A boss unit's own are its commanders and its escort; a pack's, its foe type.
static func is_own(sq: Unit, f: Foe) -> bool:
	if f.joined:
		return false   # a half, a summon or a part: never own, whatever its type
	if sq.is_boss:
		return f.commands or f.escorts
	if not sq.members.is_empty():
		return sq.member_ids().has(f.content_id)   # a composition's own are its members' types
	return sq.foe_id.is_empty() or f.content_id == sq.foe_id


## A pack's members left after this fight, [[content id, count], ...] in the pack's own order
## (a boss unit's: its escort, never its commanders): its own foes alive on the field. What the
## map keeps of a composition (Battlefield.apply_skirmish_result).
func members_left(sq: Unit) -> Array:
	var counts := {}
	for f in field_foes():
		if f.pack_id == sq.id and f.alive() and is_own(sq, f) and not f.commands:
			counts[f.content_id] = int(counts.get(f.content_id, 0)) + 1
	var out: Array = []
	for m in sq.member_list():
		var cid := str(m[0])
		if int(counts.get(cid, 0)) > 0:
			out.append([cid, int(counts[cid])])
			counts.erase(cid)
	for cid in counts.keys():
		if int(counts[cid]) > 0:
			out.append([str(cid), int(counts[cid])])
	return out


## The foes of a pack this fight killed, by type (content id -> count), for the battle's count of
## kills (Battle.foes_killed): every kill (is_kill) of its own and of the foes that joined it,
## counted at the death check. Read before the map takes the result. Salvage and menace are the
## pack's worth, never a kill's.
func kills_by_type(sq: Unit) -> Dictionary:
	return (kills.get(sq.id, {}) as Dictionary).duplicate()


## What a kill is (Ryan, 8 November): a foe the death check clears that stays down. A foe getting
## back up or splitting goes on ("If a foe is killed during the death check and revives, that
## shouldn't count for kill triggers. Same with gel splits"); a part is never one, felled alone or
## taken with its core, since a core and its parts are one unit whose kill is the core's
## ("technically one giant unit, thematically, the parts are extensions"; "I thought I said only
## the core counts"); a Bomb's burst was never the team's; and a merge's foes never reach the
## death check. The kill triggers, the grudge and the battle's count of kills all read it.
func is_kill(f: Foe) -> bool:
	return not f.stays_down and not Effects.has(f, "risen") and not f.on_death.has("summon") and not is_part(f)


## A core's part (parts_of): a foe whose type a core of its pack on the field names, the core
## standing or felled.
func is_part(f: Foe) -> bool:
	for c in field_foes():
		if c != f and c.pack_id == f.pack_id and c.part_ids.has(f.content_id):
			return true
	return false


## A kill counted, as the death check clears it: the team's whole and its pack's by type.
func _count_kill(f: Foe) -> void:
	team_kills += 1
	var t: Dictionary = kills.get(f.pack_id, {})
	t[f.content_id] = int(t.get(f.content_id, 0)) + 1
	kills[f.pack_id] = t


## Every kill a death check counts, whoever or whatever made it (on_foe_killed; the Ammit's Essence,
## Ryan, 12 November: "Souls granted by any kill"): each machine standing in the fight fires its
## passives once for each foe that fell, which is what the trigger is and no option of an
## effect's, so an ally's kill, an Ablate tick and a Mine's blast all feed it, and a foe getting
## back up, a part or a Bomb's burst, no kill, feeds nothing. One line in the log a machine,
## however many fell.
func _foes_fell(n: int) -> void:
	if n <= 0:
		return
	for ms in live_mechs():
		var parts: Array[String] = []
		var granted := {"statuses": [] as Array[String]}
		for i in range(n):
			var got := Effects.fire(ms.unit, "on_foe_killed")
			for part in _apply(ms, got):
				if not parts.has(part):
					parts.append(part)
			for status_name in got["statuses"]:
				if not (granted["statuses"] as Array).has(status_name):
					(granted["statuses"] as Array).append(status_name)
		if not parts.is_empty():
			log.append(Templates.say("log.on_foes_defeated", {"name": ms.unit.display_name, "result": ", ".join(_with_counts(ms, parts, granted)), "n": n}))


## A trigger's log pieces with each status it granted read at its count as it stands ("Souls ×7"):
## a count the machine banks says where it is, as its chip does.
func _with_counts(ms: MechState, parts: Array[String], result: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for p in parts:
		if (result["statuses"] as Array).has(p):
			var n := 0
			for m in ms.unit.modifiers:
				if m.name == p:
					n += m.stacks
			out.append(Templates.say("log.status_count", {"status": p, "n": n}))
		else:
			out.append(p)
	return out


## A boss unit's commanders still standing in this fight (Foe.commands: its boss, a final's
## hero, the finale's line), alive on the field, a readied one that got back up among them: their
## content ids. The unit stands while one does.
func commanders_left(sq: Unit) -> Array:
	var out: Array = []
	for f in field_foes():
		if f.pack_id == sq.id and f.commands and f.alive():
			out.append(f.content_id)
	return out


## A boss unit's escort left after this fight (Foe.escorts): its strength on the map.
func escort_left(sq: Unit) -> int:
	var n := 0
	for f in field_foes():
		if f.pack_id == sq.id and f.escorts and f.alive():
			n += 1
	return n


## What a vent-on-fire attack adds to every blow from the heat it fires: its power_per_heat
## for each `per_heat` the machine carries right now (the Heliographic Death Ray; the Buzzard's cannon first, 28 September;
## the step a field since the stock pass, 22 October).
static func heat_bonus(ms: MechState, f: Face) -> int:
	if f == null or not f.vents_all:
		return 0
	return f.power_per_heat * int(ms.heat / maxi(1, f.per_heat))


## What a gun that fires its machine's whole shield adds to every blow from the shield it fires: its
## power_per_shield for each `per_shield` the shield holds right now, nothing on a shield at nothing
## (the Shield-burner Cannon since 18 November, Ryan: "the cannon fires its whole field").
static func shield_bonus(ms: MechState, f: Face) -> int:
	if f == null or not f.spends_shield or ms.shield_broken:
		return 0
	return f.power_per_shield * int(maxi(0, ms.unit.shield) / maxi(1, f.per_shield))


## The zap a weapon's spend at a foe would pay for now (the Buzzard's, Effects.zap_of): its damage
## when the shield holds the cost, 0 when it is short or broken, so the gun fires plain (Ryan, 11
## November: "when it can't pay it doesn't zap"). The die's number and the bot read it here.
static func zap_ready(ms: MechState, f: Face) -> int:
	if ms == null or f == null or ms.shield_broken:
		return 0
	var z := Effects.zap_of(ms.unit, f)
	if z.is_empty() or ms.unit.shield < int(z["cost"]):
		return 0
	return int(z["damage"])


## The Ore a spend of a hopper-emptying attack takes (empties_hopper, the Bullion Fragmenter,
## Ryan, 20 November: "Empties the hopper, striking once for every load emptied"): every Ore the
## machine holds, a strike each (Effects.effective_face). Read as the die is spent.
static func hopper_loads(u, f: Face) -> int:
	if f == null or not f.empties_hopper:
		return 0
	return Effects.stacks_of(u, "hopper")


## The Ore each foe a spend of this entry damages puts in its machine's hopper: the machine's
## passive's for any weapon (the Ore Hopper's one), none for a weapon that empties the hopper
## ("Grants no Ore"); equipment deals no damage and fills nothing.
static func hopper_fill_of(u, f: Face) -> int:
	if f == null or not f.is_weapon() or f.empties_hopper:
		return 0
	return Effects.hopper_fill(u)


## What one blow of an attack entry will deal, as the die shows it (decided 10 October, bible
## section 5: the game does the arithmetic and the player reads it): one flat number. Without a
## target, every source that needs none: the pipeline's adds and multiplies, what Vents all fires
## and the zap a cannon pays, its heat scale. Over a foe, what it deals to that foe: its missing
## hull, conditions on it (a status it carries), what it takes (its Brittle, a point a stack on a
## weapon's blow; a Guarded core's nothing) and its armour off the blow. A shock is left out, the
## foe's own chip, and spent by the first blow of many.
## `f` is the entry as this machine's passives make it (shown_face); 0 for no attack.
## A split entry's base (the Skua's Split-cycle Breech, Ryan, 7 November: "base weapon damage is
## halved"; "the spirit of buffs and riders is they happen after"): the number and what the entry
## prints from its firer, divided by the split before the firer's modifiers, rounded down and never
## below one while there is a number at all (Ryan, 27 October: "rounded down, min 1", so a Twin
## Autoguns' 1 strikes 1 twice where it struck 0 twice); a number of nothing stays nothing. Every
## buff, passive and foe's condition then counts on each hit, whole.
static func split_share(roll: int, split: int) -> int:
	if split <= 1:
		return roll
	return maxi(1, roll / split) if roll > 0 else 0


## What a machine's own gauges put into its blows, as the attack pipeline reads them (Effects.attack's
## context): the zap it would pay for, beside Empowered's add (the Buzzard's), and its heat scale's
## multiple at the heat it holds now (the Whip Scorpion's, read before a shot fires that heat). The die,
## the bot and the hit read it here.
static func firer_ctx(ms: MechState, f: Face) -> Dictionary:
	var ctx := {}
	var zap := zap_ready(ms, f) if not ms.assigned else 0
	if zap > 0:
		ctx["zap"] = zap
	var scale := Effects.heat_damage_multiple(ms.unit, ms.heat, ms.heat_max)
	if scale != 1.0:
		ctx["heat_scale"] = scale
	# The Commit double its store would pay for (the Cassowary's Spun Up at 6): a weapon committed now
	# doubles the number of its every blow, so the die shows them doubled.
	if f != null and f.is_weapon() and Effects.commit_full(ms.unit):
		ctx["base_times"] = float(Effects.commit_double(ms.unit)["times"])
	return ctx


func shown_number(ms: MechState, f: Face, target: Foe = null) -> int:
	if f == null or not f.is_attack():
		return 0
	var add := heat_bonus(ms, f) + shield_bonus(ms, f)   # what the entry prints from its firer, inside the pipeline
	var own := (f.missing_bonus(target) + f.consume_bonus(target)) if not f.is_debuff() else 0   # the foe's own reads, flat after it (the blow's order)
	# A split entry (the Skua's) shows a hit's blow: its base halved, rounded down, never below one, then the buffs.
	var d := int(hit_number(ms, f, split_share(f.power + add, f.split), target, firer_ctx(ms, f), own)["damage"])
	if target != null:
		d = int(hit_taken(target, d, ms.unit, not f.is_debuff(), false, target.armour_for(f), false)["taken"])   # every add and multiply it takes (its Brittle, a Guarded core's nothing) but a Shocked doubling and a Barrier, the Sprite's own chips
	return d


## What the riders a machine's passive puts beside each strike of entry `f` deal, now or over the
## foe in hand, as the die's passive box shows them (the Macaque's offhand; Ryan, 9 December:
## "Macaques sword needd to display the damage they will deal, somehow ... so it can show the current
## offhand icon and the number or effect there"), each read as the hit reads it (_hit): "again", the
## sword's hit again after each strike, the share it says of the strike's own number, rounded down,
## through the firer's pipeline and the foe's own reads as any later strike's; "side", the rifle's
## blow on the foe to the right of the target, over a foe the blow that foe takes and nothing where
## none stands to its right. -1 for a rider the entry does not carry. A reach over every foe has no
## target, so neither rides it, and equipment carries neither.
func rider_numbers(ms: MechState, f: Face, target: Foe = null) -> Dictionary:
	var out := {"again": -1, "side": -1}
	if ms == null or f == null or not f.is_weapon() or f.reach == Face.Reach.EVERY_FOE:
		return out
	var add := heat_bonus(ms, f) + shield_bonus(ms, f)   # what the entry prints from its firer, as the strike's own number carries it
	var again := Effects.strike_again(ms.unit, f, target)
	if again > 0:
		var n := floori(split_share(f.power + add, f.split) * again / 100.0)
		var d := int(hit_number(ms, f, n, target, firer_ctx(ms, f), f.missing_bonus(target))["damage"])
		if target != null:
			d = int(hit_taken(target, d, ms.unit, true, false, target.armour_for(f), false)["taken"])
		out["again"] = d
	var side := Effects.side_strike(ms.unit, f, target)
	if side > 0:
		var right: Foe = right_of(target, ms) if target != null else null
		var d := _side_blow(ms, f, side, add, f.split, right, firer_ctx(ms, f)) + ((f.missing_bonus(right) + f.consume_bonus(right)) if right != null else 0)   # that foe's own reads, flat after it, as the hit's landing
		if target != null:
			d = int(hit_taken(right, d, ms.unit, true, false, right.armour_for(f), false)["taken"]) if right != null else 0
		out["side"] = d
	return out


## The shield an entry gives the machine it is spent on: a shield's number, or what takes it to its
## maximum (the Sutler's Hoist's full reset). The spend, the die dragged over the machine and the
## bot all read it here.
func shield_amount(_ms: MechState, f: Face, who: MechState) -> int:
	if f == null:
		return 0
	if f.kind == Face.Kind.SHIELD and f.fills_shield:
		return maxi(0, who.unit.shield_max - who.unit.shield) if who != null else 0   # the Hoist's full reset
	return maxi(0, f.power) if f.kind == Face.Kind.SHIELD else 0


## Why a keyword of entry `f` would land nothing on `foe`, or "" where it lands: one rule, read by
## the die (shut_gates: the chip struck over the foe), by the resolver as it lands the keyword
## (_disrupt, _lure, each saying why) and by the bot, which prices such a keyword at nothing. A gate
## shut on this foe ("gate": Effects.gate_holds). A Ward turning the mark the keyword lays, the stun
## and a Purge among them ("ward": Effects.turns_mark, the one path every mark takes in _lay, and
## _purge_foe's), unless the entry ignores Ward. A Disrupt on a foe that stepped up this round
## ("fresh": its round is over), on one committed to a follow-up it announced ("committed": Ryan,
## 2 November, the first move was the window) or on one immune to it ("immune": its own Ability,
## Foe.immune). A stun on a foe immune to it ("immune"; a Numbed foe takes it as a stripped stack,
## so it lands). A Lure on a fresh foe, on one whose move holds no pick ("idle": a blow at every
## machine, a move at nobody) or on one that cannot target the lurer ("blind": is_out). `ms` and
## `f` may be null where the asker has neither (the resolver's Disrupt): the gate and the Ward's
## exception then go unasked.
func keyword_turned(ms: MechState, f: Face, kw: int, foe: Foe) -> String:
	if foe == null:
		return ""
	if ms != null and f != null and not Effects.gate_holds(ms.unit, f, kw, foe):
		return "gate"
	var through := f != null and f.ignores_ward
	match kw:
		Face.Keyword.DISRUPT:
			if foe.fresh:
				return "fresh"
			if foe.committed:
				return "committed"
			if foe.immune_to("disrupt"):
				return "immune"
		Face.Keyword.LURE:
			if foe.fresh:
				return "fresh"
			if not foe.aims_at_one():
				return "idle"
			if ms != null and is_out(ms, foe):
				return "blind"
		Face.Keyword.SUPPRESS:
			if foe.immune_to("suppress"):
				return "immune"
			if Effects.turns_mark(foe, "suppressed", through):
				return "ward"
		Face.Keyword.DISPEL:
			if Effects.has(foe, "ward") and not through:
				return "ward"
		_:
			var sid := str(Face.KEYWORD_STATUS.get(kw, ""))
			if not sid.is_empty() and Effects.turns_mark(foe, sid, through):
				return "ward"
	return ""


## The keywords of `f` that would land nothing on this foe (keyword_turned): the die held over it
## strikes their chips. None without a foe in hand.
func shut_gates(ms: MechState, f: Face, foe: Foe) -> Array[int]:
	var out: Array[int] = []
	if f == null or foe == null:
		return out
	for k in f.keywords:
		if not keyword_turned(ms, f, k, foe).is_empty():
			out.append(k)
	return out


## The number the die prints for entry `f`: a weapon's blow, one strike's (shown_number), its
## strikes the strikes mark's beside it (Ryan, 10 December: "It shows the attacker output when not
## held"), a gun whose blow is nothing here "0"; a debuff and any other entry its own
## (Face.number_text). Held over a Sprite the screen prints the spend's total there instead
## (preview_round's "spend").
func shown_number_text(ms: MechState, f: Face, target: Foe = null) -> String:
	if f == null or not f.is_attack() or f.is_debuff():
		return f.number_text() if f != null else ""
	return str(shown_number(ms, f, target))


## The foes that will strike this mech when the round ends, in the order they act: alive,
## not suppressed, aimed at it with an attack (a foe bracing, rallying or roaring lands no
## blow), and not about to die to its Ablating first.
func attackers_of(ms: MechState) -> Array[Foe]:
	var out: Array[Foe] = []
	for f in acting_on(ms):
		if f.attacks():
			out.append(f)
	return out


## Every foe that will act on this mech when the round ends, whatever its action: alive, not
## suppressed, showing intent on it (its pick, or a move at every machine, a blow or a scream; a
## special that acts on nobody in particular shows none, nor a foe that cannot reach the machine, a Phased one
## where the foe is not: Foe.intent_on). A foe its Ablating will fell strikes first: its ticks
## come as its turn ends (16 November; at its action's start until then, when a doomed foe's
## blow was left out here).
func acting_on(ms: MechState) -> Array[Foe]:
	var out: Array[Foe] = []
	if is_swallowed(ms):
		return out   # nothing reaches a machine out of the fight
	for f in field_foes():
		if not f.intent_on(ms.unit):
			continue
		out.append(f)
	return out


## The HP a foe's ticks leave it as its turn ends (its Ablating, then Vitriol's share): static
## numbers, so its gauge shows the loss to come (Ryan, 26 October). At 0 its ticks fell it
## once it has acted: its blow lands and its rally lands first (16 November, his four places).
## A Phased foe's as any other's: what it carries is its own.
func hp_after_ticks(f: Foe) -> int:
	return maxi(0, f.hp - int(Effects.tick_preview(f)["hp"]))


func incoming_for(ms: MechState) -> int:
	var total := 0
	for f in attackers_of(ms):
		total += foe_blow(f) * f.strikes()
	return total


## The blow a foe's move lands, as its intent shows it (Ryan, 26 October: "The intents should
## take into account incoming buffs"): its own statuses and the rallies on their way to it
## (rallies_on), one damage formula, every add on the move's own number (Foe.damage_of).
func foe_blow(f: Foe) -> int:
	return f.damage_of(f.action, incoming_rally(f))


## The number a foe's intent shows: the blow one strike lands as it leaves the foe (foe_blow) for a
## move that strikes, a climb's to come included, its strikes the plate's strikes mark (Ryan, 10
## December: "show the output from the attacker on the intent chip, going back to {modified base} x
## hits"); its move's own value for any other (a rally's, a mend's). The one read for the field's
## plate and the readout's; what the blows take off a Frame is the intent line's (preview_round's
## "dealt").
func intent_value(f: Foe) -> int:
	return foe_blow(f) if Foe.is_attack_action(f.action) else int(f.action.get("value", 0))


## What the rallies on their way to a foe add to its move (rallies_on), each at its move's value.
func incoming_rally(x: Foe) -> int:
	var n := 0
	for r in rallies_on(x):
		n += maxi(0, int(r.action.get("value", 0)))
	return n


## The foes whose rally reaches this one before its move lands this round: every other foe on
## the field rallying this round (rallies_now) and acting ahead of it. Nothing reaches a foe that
## has acted or one that stepped up this round (its next move is next round's): its intent shows
## what it would deal now (Ryan, 8 November: "It shouldn't forecast rounds in the future. Show
## what it would deal at the current game state"). A rallier killed, Suppressed or Disrupted drops out at once, so the intents do
## too; once a rally lands it is the foe's own Empowered. A rally passes by a Phased foe its
## rallier cannot reach (own_side).
func rallies_on(x: Foe) -> Array[Foe]:
	var out: Array[Foe] = []
	if x == null or not x.alive() or x.fresh or _acted.has(x):
		return out
	for r in field_foes():
		if r == x:
			break
		if rallies_now(r) and reaches(r, x) and buffs_reach(r, x):
			out.append(r)   # none reaches a Sprite whose Enforced shuts its allies' Buffs out (Peacekeeper I)
	return out


## Will this foe's move this round rally the others: a rally, the foe alive and yet to act, not
## Suppressed and not stepped up this round.
func rallies_now(r: Foe) -> bool:
	if r == null or not r.alive() or r.fresh or r.stays_stunned() or _acted.has(r):
		return false
	return not Foe.is_attack_action(r.action) and str(r.action.get("effect", "")) == "rally"


## The rest of the round as it stands (Ryan, 26 October: the preview "should account for every
## single thing that will happen other than 1) random active effects ... and 2) player decisions
## such as spending dice faces. Die faces only apply to the preview when hovered over a valid
## target"). A copy of the fight plays it out, every rule as it runs: the die in hand spent on
## `hover_target` when one is given, the end of the player's turn, the enemy's turn (each foe's
## move as announced: its heal, its death before it acts, a last act, a web's burst, a rally, a
## self-destruct) and the round's end. A pick made again (a foe whose machine fell first) is the
## next machine in line, so the copy strikes the machine the round will. Nothing random is
## drawn: a strike at a random foe among several is held back (`notes`), and a stun on a Numbed
## foe strips a stack as the fight would. Returns {"mechs": the forecast's keys for each machine by
## index, plus "coming" (the statuses the round lands on it, a spent entry's own cooldown no status:
## {id: {"stacks", "name", "description", "modifier": the first grant's}}), "overheat_break" (an
## overheat the round brings takes its standing shield to nothing) and "shield_spend", "hull_spend"
## and "heat_spend" (each gauge as the die in hand's spend leaves it), "foes": {foe on the
## field: {"hp", "alive", "struck" (the machines its blows land on, by index), "coming", "returns"
## ("rises" for a foe the round fells that gets back up, "splits" for one whose halves step up, ""
## for none), "dealt" ({machine index: what its move's blows take off that machine's shield and
## hull, as they land}), "skips" (a stun takes its turn), "intent" (its move's number at its turn,
## intent_value) and "move" (the move it makes in place of the one it shows, a Disrupt's switch)}},
## "spend": {foe: {"taken", "hits"}: what the die in hand's strikes take off it}}; the fight itself is
## untouched.
func preview_round(hover_mech: int = -1, hover_target = null) -> Dictionary:
	var copy: Skirmish = SaveGame.clone_skirmish(self)
	copy.previewing = true
	# Every status the copy's play lands (Ryan, 26 October: "All incoming chips should appear as
	# pulsing opacity versions"), noted by the copy's own machines and foes (Effects._record).
	var recorded: Array = []
	for cm in copy.mechs:
		cm.unit.recorder = recorded
	var ours := field_foes()
	var theirs := copy.field_foes()
	for cf in theirs:
		cf.recorder = recorded
	var back := {}   # the copy's foe -> ours
	for i in range(mini(ours.size(), theirs.size())):
		back[theirs[i]] = ours[i]
	# What the die in hand's strikes take off each Sprite they land on (Ryan, 9 December: "dragging
	# over a sprite should 100% show barrier and shocked ... The die would show 3 damage despite killing
	# a 6hp sprite?"): the spend's own blows on the copy (spend_blows), its strikes' on the Sprite
	# aimed at and a reach over every foe's on each, every read of the hit in them (a Shocked double,
	# a Barrier's whole blow, a consumer's stacks, a charged hit, Brittle, armour), a kill's overkill
	# kept. Hits again, a Ricochet's, an area's on another Sprite and a spill are their own boxes.
	var spend := {}
	if hover_mech >= 0 and hover_mech < mechs.size() and hover_target != null:
		var t = hover_target
		if t is Foe:
			var at := ours.find(t)
			t = theirs[at] if at >= 0 and at < theirs.size() else null
		elif t is MechState:
			var at := mechs.find(t)
			t = copy.mechs[at] if at >= 0 else null
		if t != null:
			var held: Face = copy.mechs[hover_mech].face()
			var every := held != null and held.reach == Face.Reach.EVERY_FOE
			copy.assign(hover_mech, t)
			for b in copy.spend_blows:
				var kind := str(b.get("kind", ""))
				var mine: Foe = back.get(b["foe"], null)
				if mine == null or not bool(b.get("weapon", true)) or not (kind == "strike" or (every and kind == "area")):
					continue
				var was: Dictionary = spend.get(mine, {"taken": 0, "hits": 0})
				spend[mine] = {"taken": int(was["taken"]) + int(b["taken"]), "hits": int(was["hits"]) + 1}
	# Each machine's gauges as the die in hand's spend leaves them, before the turn ends (Ryan, 20
	# December: "The Storm petrel doesn't preview the shield it gains by heating"): a gain the spend
	# brings that the round takes back (its heat's shield, the foes' blows taking it) shows from there.
	var on_spend: Array = []
	for cm in copy.mechs:
		on_spend.append([cm.unit.shield, cm.unit.hull, cm.heat])
	# The rerolls the die in hand would bring the team, or cost it (a piece that grants one, a
	# kill's, an ally use's price): the REROLL button lights on a gain (Ryan, 15 November: "We
	# can communicate by highlighting the reroll button as part of the preview, if one will be
	# granted").
	var rerolls_gained := copy.rerolls_left - rerolls_left
	var events: Array = copy.turn_events.duplicate()   # a last act the spend set off lands now
	var over: Array[int] = []
	var burnt: Array[int] = []
	var ablated: Array[int] = []
	over.resize(mechs.size())
	burnt.resize(mechs.size())
	ablated.resize(mechs.size())
	if copy.outcome == Outcome.NONE:
		copy._end_player_turn()
		for st in copy.turn_end:
			match str(st["kind"]):
				"burn":
					over[int(st["mech"])] += int(st["over"])
					burnt[int(st["mech"])] += int(st["n"])
				"ablate", "doom":
					ablated[int(st["mech"])] += int(st["n"])
		# Heat past a maximum that burns nothing (the Heatsink's share rounded down) is Overheated all
		# the same: no step tells it, so the gauge does.
		for i in range(mechs.size()):
			var ended: MechState = copy.mechs[i]
			if burnt[i] == 0 and ended.alive() and not paused(ended):
				over[i] = ended.overheat_stacks()
	var heat_end: Array[int] = []
	for i in range(mechs.size()):
		heat_end.append(copy.mechs[i].heat)   # the gauge does not settle: what stands past the maximum stays
	var played := copy.outcome == Outcome.NONE   # a spend that wins, or a burn that wrecks the last machine, ends the fight at once
	# Each foe's intent as its turn comes (Ryan, 2 December: "A sapped drag over a target doesn't
	# change its intent number like it should"): the number its plate shows (intent_value), read
	# on the copy once the player's turn is played, so a Sap dragged over it lowers it and a
	# rallier the die in hand kills takes its rally out of it; with the move it makes, where a
	# Disrupt's switch makes another than the one it shows.
	var intents := {}
	# What each foe's move takes off each Frame's shield and hull, its intent line's number (Ryan, 10
	# December: "on the intent LINE show the resulting total on the target"): its blows in the enemy's
	# turn as they land, each meeting what the blows before it left (a shield the first took, armour on
	# what passes it, a Barrier taking one whole); and the foes whose turn a stun takes.
	var dealt := {}   # the copy's foe -> {machine index: shield and hull its blows take there}
	var skipped := {}
	if played:
		for cf in theirs:
			if cf.alive():
				intents[cf] = [copy.intent_value(cf), _move_key(cf.action), cf.action]
		copy._enemy_turn()
		events.append_array(copy.turn_events)
		for ev in copy.turn_events:
			var by = ev.get("foe", null)
			if by == null:
				continue
			var d: Dictionary = dealt.get(by, {})
			var at := int(ev.get("mech", -1))
			d[at] = int(d.get(at, 0)) + int(ev.get("absorbed", 0)) + int(ev.get("through", 0))
			dealt[by] = d
		for s in copy.turn_skips:
			skipped[s["foe"]] = true
	if played and copy.outcome == Outcome.NONE:   # a fight decided in the enemy's turn has no round's end
		copy._finish_round()
	var coming := {}   # the copy's unit or foe -> {status id: {"stacks", "name", "description", "modifier": the first grant's}}
	for r in recorded:
		var per: Dictionary = coming.get(r[0], {})
		var m: Effects.Modifier = r[1]
		if m.source == "cooldown":
			continue   # a spent entry's own cooldown is its price, no status (Ryan, 2 December: "Cooldown is not a debuff, and should not be a chip"): its entry says it, and a foe's Jam on that entry stands alone
		var c: Dictionary = per.get(m.id, {"stacks": 0, "name": m.name, "description": m.description, "modifier": m})
		c["stacks"] = int(c["stacks"]) + int(r[2])
		per[m.id] = c
		coming[r[0]] = per
	# A wait the round's end lands is coming as what it lands as (Ryan, 2 December: "Floraison shows
	# two incoming Swallowed on the target"): Swallowing beside the Swallowed it becomes is one status.
	for per in coming.values():
		for id in per.keys():
			var lands := Effects.landing_of(str(id))
			if lands != str(id) and per.has(lands):
				per.erase(id)
	var out_mechs: Array = []
	for i in range(mechs.size()):
		var cm: MechState = copy.mechs[i]
		var incoming := 0
		for ev in events:
			if int(ev.get("mech", -1)) == i:
				incoming += int(ev.get("amount", 0))
		# The shield an overheat the round brings takes to nothing (Ryan, 9 December: "We need to make
		# it clear that overheating is going to kill the shield. Pulse the shield break icon"): the
		# die in hand's heat, the turn end's, a hit's in the enemy's turn.
		var heat_breaks := false
		for e in copy.overheat_log:
			heat_breaks = heat_breaks or (int(e["mech"]) == i and bool(e["broke"]))
		out_mechs.append({
			"overheat_break": heat_breaks,
			"coming": coming.get(cm.unit, {}),
			"incoming": incoming,
			"shield_after": cm.unit.shield,
			"hull_after": cm.unit.hull,
			"shield_spend": int(on_spend[i][0]),   # each gauge as the die in hand's spend leaves it (as it stands with none)
			"hull_spend": int(on_spend[i][1]),
			"heat_spend": int(on_spend[i][2]),
			"heat_end": heat_end[i],       # the gauge as the turn ends, uncapped: what the burn reads
			"heat_after": cm.heat,         # the gauge after the round
			"overheat": over[i],
			"burn": burnt[i],              # the hull the excess burns (overheat_scale a point)
			"ablated": ablated[i],         # what its Ablating takes as the turn ends, the shield first
			"destroyed": mechs[i].alive() and not cm.alive(),
		})
	# What a kill the round brings back (Ryan, 7 November: "a revive or a split SHOULD be a preview
	# chip that shows up, taking the place of a death chip"): the copy's foes that got back up or
	# split, by how; the last return of each counts.
	var came_back := {}
	for r in copy.returned:
		came_back[r["foe"]] = str(r["how"])
	var out_foes := {}
	for cf in back.keys():
		var struck: Array[int] = []
		for ev in events:
			if ev.get("foe", null) == cf and not struck.has(int(ev.get("mech", -1))):
				struck.append(int(ev.get("mech", -1)))
		out_foes[back[cf]] = {"hp": maxi(0, cf.hp), "alive": cf.alive(), "struck": struck, "coming": coming.get(cf, {}), "returns": str(came_back.get(cf, "")),
			"dealt": dealt.get(cf, {}), "skips": skipped.has(cf)}
		if intents.has(cf):
			out_foes[back[cf]]["intent"] = int(intents[cf][0])
			if str(intents[cf][1]) != _move_key(back[cf].action):
				out_foes[back[cf]]["move"] = intents[cf][2]   # the move it makes in its place (a Disrupt's switch)
	return {"mechs": out_mechs, "foes": out_foes, "rerolls": rerolls_gained, "spend": spend}


## A move as one key, its id and name, so a copy's move is matched to the one its foe shows.
static func _move_key(action: Dictionary) -> String:
	return "%s|%s" % [str(action.get("id", "")), str(action.get("name", ""))]


## What a rally adds to this round's blows, on every machine they reach: each foe acting after
## the rallier with a blow landing this round, its blow with the rally less without, its strikes
## on its machines. The bot reads it as the rallier's threat, so killing, Suppressing or
## Disrupting the rallier weighs what it saves; the next round's share, on the foes that acted
## before it, is left out. Nothing for a foe whose move is no rally that will land.
func rally_worth(r: Foe) -> int:
	if not rallies_now(r):
		return 0
	var v := maxi(0, int(r.action.get("value", 0)))
	var total := 0
	for x in field_foes():
		if not rallies_on(x).has(r) or not x.attacks() or x.stays_stunned() or not x.intends():
			continue
		var machines := targetable_mechs(x).size() if x.hits_all() else 1
		total += (foe_blow(x) - x.damage_of(x.action, incoming_rally(x) - v)) * x.strikes() * machines
	return total


## What spending the entry showing would cost its owner through Corrupted stacks: nothing
## for a blank (a blank is not spent) or a die already spent. A Phased machine pays it as any
## other: its own entry's bite is its own.
func pending_bite(ms: MechState) -> int:
	var f := ms.face()
	if f == null or ms.assigned or f.kind == Face.Kind.BLANK:
		return 0
	return Effects.corrupt_stacks(ms.unit, ms.face_index) * corrupt_bite()


## What a stack of Corrupted bites its owner each time its entry is spent: the corrupted
## status's own number (the stock pass's engine, 22 October; a constant before).
static func corrupt_bite() -> int:
	return Effects.status_value("corrupted", "corrupt_bite")


## The heat a weapon's hit sheds for its hitter for each stack of Cryo it spends on a foe:
## the Cryo status's own number (the stock pass's engine, 22 October; a constant before).
static func cryo_cool() -> int:
	return Effects.status_value("cryoed", "cool_hitter")


## Aftershock's hit (the Giant Sloth's lights' rider, Ryan, 30 November: "Hit By Weapon: Take
## another hit equal to 2 damage per stack of Aftershock"): a weapon's hit on a Sprite carrying it
## brings another, its status's own number a stack, a hit no use makes (_land_plain: its Brittle, a
## Barrier and its Armour meet it, no Shock read), so it sets off nothing a weapon's hit does, its own
## Aftershock, a Shock or a Cryo; its stacks stand until its turn ends. Recorded in `strike`, the hit's.
func _aftershock(foe: Foe, strike: int) -> void:
	var n := aftershock_hit(foe)
	if n > 0:
		var taken := _land_plain(foe, n, strike, "aftershock")
		log.append(Templates.say("log.change", {"name": foe.display_name, "result": Templates.say("log.hp_loss", {"n": taken}), "cause": str(Effects.status_name("aftershocked"))}))


## What a weapon's hit on this Sprite brings by its Aftershock: its stacks times the status's own
## number (two), before the Sprite's own reads; nought with none. The hit and the bot read it here.
static func aftershock_hit(foe: Foe) -> int:
	return Effects.stacks_of(foe, "aftershocked") * Effects.status_value("aftershocked", "aftershock") if foe != null else 0


## What spending the entry showing costs its owner as a volatile component (the Arsenal's
## keyword, 28 September): hull straight away, past shield and armour, whatever the
## component does. Nothing for a die already spent or an entry that is not volatile. A Phased
## machine pays it as any other: what its own spend costs it is its own.
func pending_volatile(ms: MechState) -> int:
	var f := ms.face()
	if f == null or ms.assigned:
		return 0
	return spend_bite(ms.unit, entry_in_use(ms, f))


## The hull a volatile entry costs its owner per spend, the number its Volatile carries (a
## numbered keyword since the stock pass's engine, 22 October); zero for any other entry.
static func volatile_cost(f: Face) -> int:
	return f.volatile if f != null else 0


## The hull spending this entry costs its owner: a volatile bite, and a passive's price on
## every component spent (hull_per_spend; never on a blank, which is no component).
static func spend_bite(u, f: Face) -> int:
	if f == null:
		return 0
	var tithe := 0 if f.kind == Face.Kind.BLANK else Effects.hull_per_spend(u)
	return volatile_cost(f) + tithe


## What the end of the round does to this mech as the fight stands, no die counted: the bot's
## estimate, added up here without a copy of the fight (the screen reads preview_round, a copy
## playing the round out, the die in hand spent on it). Recomputed after every action, so
## shielding or killing an attacker moves the numbers at once. `extra_shield` asks the same
## question with that much more shield standing (a shield component about to be spent here), for
## whoever weighs one. Its Ablating ticks first, as the player's turn ends: the shield, then the hull, none
## for a Swallowed machine, a Phased one's as any other's. Then the blows of each foe that reaches
## it walk the shield they meet (blows_on, the
## blow that lands' own arithmetic). Heat is what the gauge holds and a seal's, before the enemy
## acts (11 October), the foes adding none (their fire leaves Ablating, which is damage, and
## Scorched, which taxes the next turn's spends), then the heat a passive banks with their blows
## (the Nemesis's). A hit on a hot gauge that doubles (the Whip Scorpion's) is read at the heat
## the machine holds now.
func forecast(ms: MechState, extra_shield: int = 0) -> Dictionary:
	var shield := mini(maxi(ms.unit.shield_max, ms.unit.shield), ms.unit.shield + extra_shield)
	var hull := ms.unit.hull
	var ablated := 0 if paused(ms) else int(Effects.tick_preview(ms.unit, true)["hp"])
	var off_shield := clampi(shield, 0, ablated)
	shield -= off_shield
	hull -= ablated - off_shield
	var hull_heat := Effects.heat_on(ms.unit, "on_hull_damage")   # what hull lost to anything heats it (the Nemesis's Berserker)
	var tick_heat := hull_heat if ablated > off_shield else 0       # the tick's, before the burn reads the gauge
	# Its Regenerating pays as its turn ends, after the Ablating and before the foes strike (16
	# November): a point of shield a stack, none for a shield that is broken or that the tick
	# has just taken to nothing, none while it is Swallowed.
	var regrow := 0 if paused(ms) else Effects.regrowth(ms.unit)
	if regrow > 0 and not ms.shield_broken and not (off_shield > 0 and shield <= 0):
		shield = mini(maxi(ms.unit.shield_max, shield), shield + regrow)
	var cooled := 0 if paused(ms) else mini(ms.heat + tick_heat, Effects.coolant(ms.unit))   # its Coolant's, after the tick and before the seal's heat and the burn
	# An overheat the turn's end brings (a tick's heat, a seal's) breaks the shield as the gauge
	# passes the maximum (_overheat), so the foes' blows meet none.
	if not ms.overheated and not paused(ms) and maxi(ms.heat + tick_heat, ms.heat + tick_heat - cooled + seal_heat(ms)) > ms.heat_max:
		shield = 0
	var incoming := 0
	var walk := {"shield": shield, "barrier": Effects.has(ms.unit, "barrier")}
	var blow_heat := 0   # the heat the blows lay on it, as they land (the Nemesis's)
	var struck := 0      # the hull the blows take
	for f in attackers_of(ms):
		incoming += foe_blow(f) * f.strikes()
		for r in blows_on(ms, f, walk):
			hull -= int(r["through"])
			struck += int(r["through"])
			blow_heat += Effects.blow_heat(ms.unit, int(r["through"]) > 0)   # the heat a hit lays on it as it lands, whatever it dealt (the Nemesis's)
	if not is_swallowed(ms):
		for f in field_foes():
			if f.debuff_hits(ms.unit):
				blow_heat += Effects.blow_heat(ms.unit, false)   # a debuff move's hit heats it as a blow's does (_debuff_hit)
	shield = int(walk["shield"])
	var heat_end := ms.heat + tick_heat - cooled + seal_heat(ms)
	var over := maxi(0, heat_end - ms.heat_max)
	if paused(ms):
		over = 0   # a Swallowed machine neither burns nor overheats (_burn_stacks); a Phased one burns as any, and so does a rebooting one, which has vented, on what it carries
	var burn := burn_for(ms, over)
	hull -= burn
	# The gauge does not settle: what stands past the maximum stays, and burns again; the heat the
	# burn's hull and the foes' hits lay on it lands after (the Nemesis's Crucible Capacitor).
	var heat_after := heat_end + (hull_heat if burn > 0 else 0) + blow_heat
	return {
		"incoming": incoming,
		"ablated": ablated,           # what its Ablating takes as the turn ends, the shield first
		"shield_after": shield,
		"hull_after": hull,
		"struck": struck,           # the hull the foes' blows take, the burn and the Ablating aside
		"heat_end": heat_end,       # the gauge as the turn ends, uncapped: what the burn reads
		"heat_after": heat_after,   # the gauge after the round: what the turn left on it, then the foes' heat
		"overheat": over,
		"burn": burn,               # the hull the excess burns as the turn ends (overheat_scale a point)
		"destroyed": hull <= 0 and ms.alive(),
	}


## One foe's blows on a machine as they would land now, in order: each through what the
## machine takes (damage_taken), a Barrier that stands taking the first that deals anything,
## each against the shield the one before left. `walk`
## carries the shield and the Barrier from blow to blow, and from foe to foe for a caller
## walking every attacker: {"shield": int, "barrier": bool}, updated.
## Returns each blow's arithmetic (blow_on's).
## A purge its move lays before the blow (purge_ahead) is read as landed: the machine's
## buffs are held, purged for the reckoning and given back before this returns, and the walk
## carries the stacks taken (`purged`) to the foes after it.
func blows_on(ms: MechState, f: Foe, walk: Dictionary) -> Array:
	var out: Array = []
	var purged := int(walk.get("purged", 0)) + purge_ahead(f, ms)
	var held: Array = []
	if purged > 0:
		held = _hold_buffs(ms.unit)
		Effects.purge(ms.unit, purged)
		walk["purged"] = purged
		walk["barrier"] = bool(walk.get("barrier", false)) and Effects.has(ms.unit, "barrier")
	for s in range(f.strikes()):
		var r := blow_on(ms, foe_blow(f), f, int(walk["shield"]), bool(walk.get("barrier", false)))
		if bool(r["barred"]):
			walk["barrier"] = false
		walk["shield"] = r["shield"]
		out.append(r)
	if purged > 0:
		_give_back(ms.unit, held)
	return out


## The stacks a foe's move purges from this machine before its blow lands (its `before`
## steps: the Pilgrim's knife, 18 November), nothing where a Ward turns a purge away.
func purge_ahead(f: Foe, ms: MechState) -> int:
	if f == null or ms == null or not turned_by(ms, false).is_empty():
		return 0
	var n := 0
	for st in Foe.before_of(f.action):
		if str(st.get("effect", "")) == "dispel":
			n += maxi(1, int(st.get("value", 0)))
	return n


## A unit's modifiers and their stacks as they stand, for a reckoning that changes them and
## gives them back (blows_on's purge ahead of a blow): the list and each stack count.
static func _hold_buffs(u) -> Array:
	var stacks: Array = []
	for m in u.modifiers:
		stacks.append(m.stacks)
	return [u.modifiers.duplicate(), stacks]


static func _give_back(u, held: Array) -> void:
	var mods: Array = held[0]
	for i in mods.size():
		mods[i].stacks = int(held[1][i])
	u.modifiers = mods


## One foe's blow on a machine, the arithmetic the blow that lands (_damage_mech), the
## forecast's walk (blows_on) and the bot's read of a last act (Policy._last_blow_cost) share, changing nothing: what the machine takes of `amount`
## (damage_taken, the striker read for its statuses, a plate that stands with the shield reading
## `shield`, the shield this blow meets), a Barrier standing (`barrier`) taking it whole if it deals
## anything, then the shield, the armour (the machine's and
## what it holds against the striker's rank) and the hull (_blow). Returns _blow's dictionary
## with `amount` (the blow as it arrives, before a Barrier) and `barred`. No blow of a foe's
## passes a shield or armour (Ryan, 15 November: "Sure, let's cut breach").
func blow_on(ms: MechState, amount: int, source: Foe, shield: int, barrier: bool) -> Dictionary:
	var hot := Effects.hot_hits(ms.unit, ms.heat, ms.heat_max)   # a hit on it doubled past half its heat (the Whip Scorpion's)
	var arrived := Effects.damage_taken(ms.unit, amount, source, false, true, maxi(0, shield)) * hot
	var barred := arrived > 0 and barrier
	var r := _blow(shield, ms.unit.armour, 0 if barred else arrived)
	r["amount"] = arrived
	r["barred"] = barred
	r["reduced"] = Effects.damage_reduced(ms.unit, amount, source, false, true, maxi(0, shield)) * hot   # what its reductions kept off, before a Barrier and armour
	return r


## Machines a buff may be spent on (an Integrated shield or vent alike): itself, its allies, or both, as the
## component says (Ryan, 26 September: not every shield reaches an ally). Live machines only,
## and only those the spender reaches (is_out): no ally spends on a Swallowed machine, and none
## on a Phased one but a Phased ally, so no buff, mend, cleanse, shield or second grant of
## Phased lands on it from a machine that is not Phased. A machine always reaches itself.
func machine_targets_for(ms: MechState, f: Face) -> Array[MechState]:
	var out: Array[MechState] = []
	if f == null or not f.on_machines() or cannot_pay(ms, f):
		return out
	for who in live_mechs():
		if who != ms and is_out(who, ms):
			continue   # an ally beyond its reach is no target: Swallowed (Ryan, 20 October), or Phased where the spender is not
		if (f.act_again or f.action_price > 0) and who != ms and who.rebooting:
			continue   # a reboot is its whole turn: it leaves the die spent as a use does, and no grant gives that turn back
		if f.act_again and (who == ms or not who.assigned):
			continue   # an ally acting again: one whose die is spent (the Reveille Horn's charged form)
		if f.action_price > 0 and who != ms and (not who.assigned or rerolls_left < f.action_price):
			continue   # an ally's action bought (the Immelmann Booster): one whose die is spent, while the team's rerolls pay its price
		if (who == ms and f.can_target_self()) or (who != ms and f.can_target_ally()):
			out.append(who)
	return out


## The machines an entry reaching every ally lands on (the Swallowtail's team shield, its
## Phased): every one it may target, the yet-to-act alone for a grant that needs it. It passes
## a Phased ally by unless its spender is Phased too (machine_targets_for).
func reached_machines(ms: MechState, f: Face) -> Array[MechState]:
	var out: Array[MechState] = []
	for who in machine_targets_for(ms, f):
		if f.not_acted and who.assigned:
			continue
		out.append(who)
	return out


## Can this machine spend its entry charged (the Swallowtail's locked pieces): the entry has a
## charged form and its musters hold the price.
func can_charge(ms: MechState) -> bool:
	var f := ms.face() if ms != null else null
	return f != null and not f.charged.is_empty() and charge_held(ms, f) >= f.charge_price()


## What the machine's musters hold toward a charged entry's price.
static func charge_held(ms: MechState, _f: Face) -> int:
	return Effects.muster_charges(ms.unit)


## Whether the entry goes out charged now (Ryan, 22 October: never primed, "it just gets used
## if it's up"): a muster pays for it and its charged form has somewhere to land, a foe in its
## reach or a machine it may be spent on (the Horn's act again an ally whose die is
## spent). A grant reaching every ally yet to act (the Mooring Screens' Phased) lands only while
## no ally has acted this round (Ryan, 22 October: else "it can be used as a selective
## protection which is not the intent"). A charged form with nothing to land on leaves the plain
## one, and the muster waits.
func charge_lands(ms: MechState) -> bool:
	if not can_charge(ms):
		return false
	var cf := ms.face().charged_form()
	if cf.is_attack():
		return not targets_for_face(ms, cf).is_empty()
	if cf.on_machines():
		var eff := entry_in_use(ms, cf)
		if cf.reaches_all:
			if cf.not_acted:
				for who in machine_targets_for(ms, eff):
					if who != ms and who.assigned:
						return false   # an ally has acted: the whole team or nobody
			return not reached_machines(ms, eff).is_empty()
		return not machine_targets_for(ms, eff).is_empty()
	return false


## The entry as this machine uses it, over the foe it is aimed at: the one reading of an entry in a
## fight. Effects.effective_face (its form, the drum's rewrite, every passive's grant and change),
## with the piece its last use carries in where Spitter I says so (carried_from), then Stalker II's
## strikes where only the target would be hit (the Cottonmouth's branches, Ryan, 28 November). The
## use, the die, the screen and the bot all read the entry here and nowhere else (tests/test_pipeline.gd
## holds them to it). Any entry may be given: one already in use starts again from its printed entry
## (Face.printed), so a second reading is the first, never the first applied twice.
func entry_in_use(ms: MechState, f: Face, target = null) -> Face:
	if f == null:
		return null
	var raw := f.printed if f.printed != null else f
	var e := Effects.effective_face(ms.unit, raw, target if target is Foe else null, carried_from(ms, raw))
	if e != null and e.is_attack() and target is Foe:
		e = _alone_strikes(ms, e, target)
	return e


## Spitter I (the Cottonmouth's, Ryan, 29 November, always on: "If the last used component was a weapon
## or debuff, and had a different name than this component, add its keywords and unique effects to
## this one"): the last component this machine used this skirmish, a reboot between or not, when it is
## another than `raw`; null when it is the same, when nothing was used yet or when the machine carries
## nothing. The pipeline appends it, weapon or debuff to weapon or debuff (Effects.rewritten,
## Face.merge_from: "take the previous one, and append it to the new one, and merge anything that's a
## match").
func carried_from(ms: MechState, raw: Face) -> Face:
	if raw == null or not Effects.carries_last(ms.unit) or ms.last_used == null:
		return null
	var prev: Face = ms.last_used
	return prev if prev != null and prev.component != raw.component else null


## Stalker II (the Cottonmouth's, Ryan, 28 November: "Commit: If only the target would be hit, fire as
## 3x3 instead"): a weapon whose hits would land on its target alone strikes it the step's number of
## times (his: "3x3 is three hits on one, by definition that there's nothing else to hit being the only
## way the 3x3 procs"). A reach over every foe has no lone target.
func _alone_strikes(ms: MechState, f: Face, target: Foe) -> Face:
	var n := Effects.alone_strikes(ms.unit, f, target)
	if n <= 1 or not f.is_weapon() or f.reaches_all or not target.alive():
		return f
	var hit := ridden_by(f, target, ms)
	if hit.size() != 1 or hit[0] != target:
		return f
	var c := f.duplicate_face()
	c.strikes = n * maxi(1, f.split)   # a split's halving serves each of them (the Split-cycle Breech's: each hit two of half its number)
	return c


## A use's shape for Stalker I (the drum's, by the rank its shot is aimed at: the front rank's Spread,
## the back rank's Penetrate): AREA_ROW, AREA_COLUMN, or 0 for a use that is no shot at a foe (a buff,
## a reach over every foe).
func shot_shape(f: Face, target) -> int:
	if f == null or not f.is_weapon() or f.reaches_all or not (target is Foe):
		return 0
	return AREA_ROW if (target as Foe).rank == 0 else AREA_COLUMN


## Stalker I (the Cottonmouth's, Ryan, 28 November: "Weapons Gain: Resolve: If the last used component
## had a different shape than this one (spread vs. penetrate), gain 1 Caustic Coating"): as a weapon's
## use resolves, a shape the other of the last use's gains its machine the step's status; a use with no
## shape before it (a buff, the skirmish's first) gains nothing.
func _shape_switched(ms: MechState, shape: int) -> void:
	if shape == 0 or ms.last_shape == 0 or shape == ms.last_shape:
		return
	for grant in Effects.shape_switch_grants(ms.unit):
		var sid := str(grant[0])
		if not Effects.STATUS.has(sid):
			continue
		var m = Effects.stack(ms.unit, Effects.STATUS[sid], Effects.SKIRMISH, "self", int(grant[1]))
		if m != null:
			log.append(Templates.say("log.shape_switch", {"name": ms.unit.display_name, "status": str(Effects.status_name(sid)), "n": Effects.stacks_of(ms.unit, sid)}))


## The entry as it would be spent: a piece with levels as the form of the Charges its store holds
## (the Giant Sloth's gun: it fires at every level, so its form is the level's whatever stands
## where it is aimed), a charged form whenever it goes out charged, else itself.
func spend_face(ms: MechState) -> Face:
	var f := ms.face()
	if f != null and not f.levels.is_empty():
		return f.level_form(charges_held(ms, f))
	if charge_lands(ms):
		return f.charged_form()
	return f


## The conditions a live effect may carry that are an if-then on the fight, true or not as it stands
## (`when`): one of these holding on an entry lights it (condition_met). The others say only what an
## effect is on (a weapon, one piece), or name a form with a mark of its own (sealed, juggernaut, a
## carriage).
const CONDITION_WHENS := ["target_status", "target_unhurt", "target_no_intent", "target_rank", "commit_full"]


## Is an if-then on entry `f` true as the fight stands, `target` the Sprite its die is held over
## (none in the tray), `taken` what the spend would take off it (the round preview's, -1
## unknown) and `ally` the Frame it is held over (none in the tray)? The die glows while one is (Ryan, 14 December: "If a face has a condition that is met
## that enhances or changes it, regardless of the origin of that condition, it should pulse or
## glow"; 15 December: "Anything you might consider a gate, an if-then being true"), each case his
## or read against his: the entry's own finish, its blow for the hull its target is missing, the
## stacks it consumes, a gate that opens, a reroll or a refill its kill would bring, a spill past
## that kill, its muster paid or its Charges held, an ally's turn it buys (the Immelmann Booster's,
## 17 December: "needs to show the 'act again' chip on hover - and glow - if its condition is met");
## and what its machine writes on it, a store full
## for the next weapon's Commit (the Cassowary's), a shield to pay a zap with (the Buzzard's), Juggernaut held
## (the Wild Boar's), and any live effect whose condition holds there (CONDITION_WHENS). Never
## what is simply on: a rule with no if (Ignores Armour), a buff on everything (Empowered: "It's
## also just on, affecting everything"), a number that scales all the time (the Stingray's, the
## Whip Scorpion's), what the piece does at every use (the Death Ray's vent, the Shield-burner's
## spend: "burning the shield is what it does, every time"), or a pair of conditions one of which
## always holds (the Cottonmouth's ranks).
func condition_met(ms: MechState, f: Face, target: Foe = null, taken: int = -1, ally: MechState = null) -> bool:
	if ms == null or f == null or f.kind == Face.Kind.BLANK or not ms.alive():
		return false
	if buys_action(ms, f, ally):
		return true
	var u = ms.unit
	if f == ms.face() and charge_lands(ms):
		return true
	if charges_held(ms, f) > 0:
		return true
	if f.is_weapon() and (Effects.commit_full(u) or Effects.juggernaut(u)):
		return true
	if zap_ready(ms, f) > 0:
		return true
	if target != null:
		if f.finishes(target) or f.missing_bonus(target) > 0 or f.consume_bonus(target) > 0:
			return true
		for k in f.keywords:
			if f.gates.has(Face.KEYWORD_NAMES[k]) and Effects.gate_holds(u, f, k, target):
				return true
		if f.is_weapon() and taken >= 0 and taken >= target.hp:
			if f.kill_rerolls > 0 or Effects.any_of(u, "on_kill", "refill_shield", f, target):
				return true
			var behind: Foe = back[target.column] if target.rank == 0 and target.column >= 0 and target.column < columns else null
			if (f.spills or Effects.grants_spill(u, f, target)) and behind != null and behind.alive() and not out_of_reach(behind, ms):
				return true
	for trigger in ["static", "on_attack"]:
		for pair in Effects._taking_part(u, trigger, f, target):
			var eff: Dictionary = pair[0]
			var when := str(eff.get("when", ""))
			if not CONDITION_WHENS.has(when):
				continue
			if when == "target_rank" and _either_rank(pair[1], eff):
				continue
			if trigger == "on_attack" and not (f.is_weapon() if bool(eff.get("damaging", false)) else f.is_attack()):
				continue   # a rider on a blow, never equipment's
			return true
	return false


## Whether entry `f` spent on `ally` buys it a turn (the Immelmann Booster's: another Frame whose
## die is used, while the team's rerolls pay its price; machine_targets_for).
func buys_action(ms: MechState, f: Face, ally: MechState) -> bool:
	return ally != null and f != null and f.action_price > 0 and ally != ms and machine_targets_for(ms, f).has(ally)


## Whether an entry may buy any ally's action now (buys_action on one of its targets): the Immelmann
## Booster's act again, which its gear holds in the tray while a turn is for sale.
func buys_any_action(ms: MechState, f: Face) -> bool:
	for who in machine_targets_for(ms, f):
		if buys_action(ms, f, who):
			return true
	return false


## Whether a condition on the rank aimed at stands beside its mirror on the other rank in the same
## source, so one of the two always holds (the Cottonmouth's drum: Penetrate at the back, Spread at
## the front).
static func _either_rank(m: Effects.Modifier, eff: Dictionary) -> bool:
	for other in m.effects:
		if other != eff and str(other.get("when", "")) == "target_rank" and str(other.get("trigger", "")) == str(eff.get("trigger", "")) \
				and str(other.get("rank", "front")) != str(eff.get("rank", "front")) and str(other.get("reach", "")) == str(eff.get("reach", "")):
			return true
	return false


## The Charges that pick a piece's form and that its use spends: every whole Charge its store holds
## (Ryan, 30 November: "Each charge level fundamentally changes the gun and consumes all charge"),
## nought for a piece with no levels.
static func charges_held(ms: MechState, f: Face) -> int:
	if ms == null or f == null or f.levels.is_empty():
		return 0
	return Effects.charges_of(ms.unit, f.level_store)


## Is this foe out of `by`'s reach right now, `by` the unit that lands the thing asked about: a
## machine for its spend, a foe for a Mine or a web it carries? Two ways. A foe Aloft (a move that
## climbs, `aloft`: the Rocs' Stoop, the Lancer's Jump; Ryan, 16 November: "the stoop can make it
## untargetable ... it
## should still take damage from its riders, unlike phased"; 17 November: "the roc doesn't get
## splashed while aloft"), whoever asks: it is no target of a spend, a Swap's second included,
## and nothing a spend lands with no aim reaches it either, a neighbour's Spread, a blow or a
## mark at every foe, a Chain's arc, a Mine's blast beside it, a web's catch or a spill from the
## foe in front. And a Phased foe where `by` is not Phased (reaches): the same
## list, and a Phased machine's die, its areas and its arcs reach it as they reach any foe.
## What either carries is its own: its Ablating and Vitriol tick and damage it, a web on it
## bursts on it and a Mine on it blows on it. Unsaid, as a machine that is not Phased reads
## it. Every list of the foes a spend reaches is read through here (targets_for_face,
## swap_targets, _footprint, conducting_foes, right_of, web_catch), so the bot
## and the screen read the same.
static func out_of_reach(foe: Foe, by = null) -> bool:
	return foe != null and (Effects.has(foe, "aloft") or not reaches(by, foe))


## Whether the screen draws this foe away, a ghost under a dashed edge, for `by` (the machine whose die
## is in hand, or none): Aloft, or Phased where `by` is not.
static func drawn_away(foe: Foe, by = null) -> bool:
	if foe == null:
		return false
	return Effects.has(foe, "aloft") or not Effects.phase_reaches(by.unit if by is MechState else by, foe)


## Is this foe Phased (Ryan, 15 November: "I think we give this to the foes too"; 16 November:
## "Phased foes act")? It fades as the round its move lands in ends (_land_phases) and is back
## as the next one ends. Meanwhile only a Phased unit reaches it (reaches), a machine's die or
## its own side's rally or mend alike, what it carries acts on it in full, and it acts on
## every machine, Phased or not. Never the last foe standing, and never two rounds running.
static func foe_phased(foe: Foe) -> bool:
	return foe != null and Effects.has(foe, "phased")


## Would a step that fades this foe (`phase`) lay its wait now? Never on one Phased already or
## waiting for it, so none is out two rounds running: the step's own rule, and the intent's
## read of it, so its chip wears the mark only on a round the fade would land.
static func fade_lands(foe: Foe) -> bool:
	return foe != null and not Effects.has(foe, "phased") and not Effects.has(foe, "phasing")


## Foes this mech's current face may be spent on.
func targets_for(mech_index: int) -> Array[Foe]:
	var ms := mechs[mech_index]
	return targets_for_face(ms, ms.face())


## Foes this mech could spend `f` on, whether or not the die shows it: the same reach rules,
## asked about any entry (a player weighing a reroll, or a bot weighing a die).
## The second targets a Swap entry takes beside its first (the Dingo's Combat Translocator, Ryan's
## go of 19 October): every other foe on the field its machine `by` reaches (out_of_reach) and
## every empty slot, the slot as Vector2i(rank, column); never a massive foe, which fills its
## column and stays, and nothing for a massive first.
func swap_targets(first: Foe, carries: bool = false, by: MechState = null) -> Array:
	var out: Array = []
	if first == null or not first.alive() or (first.is_massive() and not carries):
		return out
	var pair := twin_of(first)
	for foe in field_foes():
		if foe != first and foe != pair and foe.alive() and (carries or not foe.is_massive()) and not out_of_reach(foe, by):
			out.append(foe)
	for col in range(columns):
		if front[col] == null and not corpses.has(Vector2i(0, col)):
			out.append(Vector2i(0, col))
		if back[col] == null and not corpses.has(Vector2i(1, col)):
			out.append(Vector2i(1, col))
	return out   # a slot a corpse holds is no empty slot: its part regrows there


## Does this entry, spent now, take a second target (a Swap)?
func needs_second(ms: MechState) -> bool:
	var f := ms.face()
	return f != null and entry_in_use(ms, f).swaps


## Whether this machine's Swap carries a rider beside it (the Combat Translocator's Shock; Ryan,
## 11 November: "Translocator should still target two, always ... maybe you want to target two
## things and not have them move, just shock both of them"): such an entry may name a massive
## foe as either target, which stays where it stands, the rider landing on both all the same.
func swap_carries(ms: MechState) -> bool:
	var f := ms.face()
	if f == null:
		return false
	var ef := entry_in_use(ms, f)
	return ef.swaps and not ef.keywords.is_empty()


func targets_for_face(ms: MechState, f: Face) -> Array[Foe]:
	var out: Array[Foe] = []
	if f == null or not f.is_attack() or not can_fire(ms, f) or cannot_pay(ms, f):
		return out   # a dry gun on a forging machine (the Musk Ox's), or an entry whose price its machine cannot pay (a shield cost, a count it spends), has nothing it may be spent on
	# Reach: direct hits the front and any exposed column's back; indirect hits everyone, and a
	# reach over every foe is dropped on any. A foe already killed this round still stands until the dead
	# are cleared, but it is no target: a die spent on it would be wasted. Nor is a foe out of
	# its machine's reach (out_of_reach): one Aloft, or one Phased where its machine is not.
	var anyone := reach_of(ms, f) != Face.Reach.DIRECT
	for col in range(columns):
		for foe in slot_foes(0, col):
			if foe.alive() and not out.has(foe) and not out_of_reach(foe, ms):
				out.append(foe)
		for foe in slot_foes(1, col):
			if not foe.alive() or out.has(foe) or out_of_reach(foe, ms):
				continue
			if anyone or in_direct_reach(foe):
				out.append(foe)
	var ef := entry_in_use(ms, f)
	# A Swap moves its target, and a massive foe fills its column and stays (the Dingo's row).
	# A Swap that carries a rider beside it may still name a foe it cannot move (the Combat
	# Translocator's Shock, Ryan, 11 November: "not dead versus ... massives and bosses that can't
	# be swapped"), with its second target as ever.
	if ef.swaps and ef.keywords.is_empty():
		out = out.filter(func(foe: Foe) -> bool: return not foe.is_massive())
	return out


## A component's reach as it is right now: its own, unless the mech's passive says
## otherwise while a condition holds (a passive's set_reach). Computed on
## every read and never written to the component, so the answer always has a source: an
## ally reading the same component gets its own answer, and a suppressed passive stops
## answering.
func reach_of(ms: MechState, f: Face) -> int:
	return Effects.effective_reach(ms.unit, f)


## The component as the player should see it and as the resolver spends it: a copy carrying
## the effective reach and any keyword a passive grants. The die keeps the real one. An
## attack also shows the heat a spend adds through every live source (a Scorched machine's
## weapons and debuffs run hotter, 13 October; the Thrust Overboost's double): the game does the arithmetic.
## Over a target, the keywords its rank grants too (the Cottonmouth's drum: Spread at the
## front, Penetrate at the back), as the spend will carry them.
func shown_face(ms: MechState, f: Face, target: Foe = null) -> Face:
	var sf := entry_in_use(ms, f, target)
	if sf != null and cannot_pay(ms, sf):
		if sf == f:
			sf = f.duplicate_face()
		sf.short = true   # its machine cannot pay: the cost struck through, like a dry gun's ammo
	if sf != null and not sf.spends.is_empty() and not sf.short:
		# An entry that spends a count for its stacks (the Quintessence Tap): the die shows what it would
		# take now, and so what it would grant; with none to take it shows its most, struck.
		if sf == f:
			sf = f.duplicate_face()
		sf.buff_stacks = spend_take(ms, sf)
	if sf != null and sf.passes_heat:
		# An entry that passes its machine's heat for its stacks (the Puffin's dump): what the heat it
		# carries now would grant (pass_preview).
		if sf == f:
			sf = f.duplicate_face()
		sf.buff_stacks = int(pass_preview(ms, sf)["stacks"])
	if sf != null and (sf.vents_all or sf.self_vent > 0):
		# A piece that cools its own machine (the Knuckles of Fury's Lose 3, the Heliographic Death
		# Ray's all): the heat its use would take off now (Ryan, 17 December: "is it possible to
		# dynamically show the cooling to zero as a number like the knuckles does?").
		if sf == f:
			sf = f.duplicate_face()
		sf.cools_now = use_cooling(ms, sf)
	if sf == null or not sf.is_attack():
		return sf
	var heat := int(Effects.attack(ms.unit, sf, 0, sf.heat)["heat"])
	var price := ammo_price_of(ms, sf)
	if price > 0:
		# A forging machine's gun (the Musk Ox's): its price in ammo in the heat slot's place, and
		# on the heat bar only what a foe's debuff adds (Scorched's extra).
		if sf == f:
			sf = f.duplicate_face()
		sf.ammo = price
		sf.dry = not can_fire(ms, sf)
		sf.heat = Effects.debuff_heat(ms.unit, sf)
		return sf
	if heat == sf.heat:
		return sf
	if sf == f:
		sf = f.duplicate_face()
	sf.heat = heat
	return sf


# ---------------------------------------------------------------- round flow

func start_round() -> void:
	assert(state == State.ROUND_START, "start_round called out of order")
	_blow_event = []   # the enemy's turn is over: a turn start's heat breaks no blow's shield
	round += 1
	returned.clear()
	# The bank (Maverick's Playbook): what the last turn left unspent comes back while a banker
	# still fights, a reroll like any other; a roar's cost comes off the whole.
	var from_bank := mini(banked, bank_cap())
	banked = 0
	rerolls_left = maxi(0, REROLLS_PER_ROUND + from_bank - reroll_debt)   # a roar last round costs rerolls now
	drained = REROLLS_PER_ROUND + from_bank - rerolls_left   # what the drains took of this round's, never more than it had
	if from_bank > 0:
		log.append(Templates.say("log.bank", {"n": from_bank}))
	if reroll_debt > 0:
		log.append(Templates.say("log.roar_debt", {"n": reroll_debt}))
	reroll_debt = 0
	last_roll.clear()
	# The player's side's turn opens: what lasts until then goes, every stack at once (a
	# machine's Armoured, from a buff or a brace; Ryan, 16 November: "Armoured we
	# should change so its end is symmetrical on both sides. Probably means until "start of its
	# next turn.""), as a foe's goes when the foes' turn opens. Before the foes announce, so their
	# blows are drawn against the armour that will stand.
	for ms in mechs:
		if not paused(ms):
			Effects.turn_opens(ms.unit, round)   # its turn starts: Armoured, a Barrier and a Ward go, its Brittle halves, and an Exposed whose round is past falls
	# The turn begins with what cooling a machine is granted (a module's, a passive's, a
	# status's: a chassis has none of its own since the reboot), one log line for all.
	var cooled: Array[String] = []
	for ms in mechs:
		# A swallowed machine cannot act while it is out (30 October): its die is spent before it rolls.
		ms.assigned = is_swallowed(ms)
		ms.spends = 0
		if not ms.alive():
			continue
		# A reboot's recovery: the machine that gave its last turn to one opens the round with its
		# shield whole, before anything cools or regenerates and before the foes pick. Its heat
		# went as its shield dropped.
		if ms.rebooting:
			_recover(ms)
		elif Effects.has(ms.unit, "burrowed") and not paused(ms):
			_burrowed_turn(ms)   # a turn under opens (the Mole's): before anything cools and before its die rolls the Drill
		# A sealed machine's cooling stops (the Polar Bear's Lockdown, 20 October): opening or
		# a reboot is its way down.
		var drop := 0 if Effects.is_sealed(ms.unit) or paused(ms) else mini(ms.heat, cooling_of(ms))
		if drop > 0:
			ms.heat -= drop
			cooled.append(Templates.say("log.cooling_part", {"name": ms.unit.display_name, "n": drop}))
		if pilot.has(ms.unit.chassis_id):
			ms.heat += int(pilot[ms.unit.chassis_id])
			_log_change(ms.unit.display_name, Templates.say("log.heat_gain", {"n": int(pilot[ms.unit.chassis_id])}), Templates.say("log.pilot_light"))
			_overheat(ms)   # the what-if's heat passing the maximum breaks the shield as any heat does
		ms.hot_entry = -1
		ms.ray_from = -1   # the round's roll stands in place of a reboot piece still up (the Whip Scorpion's Death Ray)
		# What its passives give it as its turn starts (on_turn_start: the Whip Scorpion's
		# Obliterator, Ryan, 24 November: "Turn Start: Gain 1 heat"), after a reboot's recovery and
		# the cooling, before a Rage reads the gauge and before its die rolls; none while Swallowed.
		if not paused(ms):
			var opened := _apply(ms, Effects.fire(ms.unit, "on_turn_start"))
			if not opened.is_empty():
				_log_change(ms.unit.display_name, ", ".join(opened), Templates.say("log.turn_start"))
		# A Swallowed machine's die stands down (Ryan, 16 November: "Swallowed it's out of play so
		# everything should pause"): no Rage is read off its gauge, no roll is made and nothing a
		# roll fires lands. Let go in the player's turn, its turn opens then (_release_swallowed).
		if not paused(ms):
			_turn_opens(ms)
		ms.free_rerolls = Effects.free_rerolls(ms.unit)
		# The forge's trickle (the Musk Ox's), from the second round: the first holds its start, 3
		# in all (Ryan, 22 October: "make it a total of 3").
		if ms.ammo_max > 0 and round > 1 and not paused(ms):
			_reload(ms, int(Effects.forge_rule(ms.unit).get("per_round", 0)), "")
	if not cooled.is_empty():
		log.append(Templates.say("log.cooling", {"parts": ", ".join(cooled)}))
	# The shield regen a machine is granted (a chassis has none of its own since the reboot):
	# up to its maximum, after the cooling and before the round-start passives, a shield gain
	# like any other (on_shield_gain fires), one log line for all. A sealed machine's regen runs:
	# nothing stops it, where the seal stops its cooling.
	var regened: Array[String] = []
	for ms in live_mechs():
		var gained := 0 if paused(ms) else _gain_shield(ms, shield_regen_of(ms))   # a broken shield takes none
		if gained > 0:
			regened.append(Templates.say("log.regen_part", {"name": ms.unit.display_name, "n": gained}))
	if not regened.is_empty():
		log.append(Templates.say("log.regen", {"parts": ", ".join(regened)}))
	# Every foe announces its move for the round: which action, at whom. Chosen now, before
	# the player acts, so the intent chips and the forecast are exact. The move first, from
	# the ones its conditions allow (never the same special twice running), then its pick, each
	# foe on its own, when the move is aimed at one machine: a move at every machine or at
	# nobody draws none (Ryan, 17 November). The foes draw in the order they strike and never
	# over-commit (Ryan, 24 October, after Slice and Dice): a machine the blows already drawn
	# would wreck is skipped while another stands.
	_refresh_kin()
	var ahead := {}
	var announced: Array = []   # the foes whose move for this round is out, in the order they strike
	_foes_turn = false   # the player's turn opens: the picks among the foes' own are drawn, and may move until it ends
	for f in field_foes():
		f.fresh = false   # a half that stepped up last round acts from this one
		f.freed = false
		_tick_countdown(f, announced)
		_choose_foe_action(f, announced)
		# Its pick among its own (Ryan, 26 November: "Intents pick their target at round start"),
		# past what the casters announced ahead of it cover; a stun a cleanse ahead of it will lift
		# reads as freed, so its blows are drawn as it will strike.
		f.ally_pick = _pick_ally(f, announced)
		f.freed = _is_freed(f)
		announced.append(f)
		if not f.aims_at_one():
			f.target = null   # nothing of it lands on one machine: no pick, and no draw
		else:
			f.target = _pick_mech_target(f, _doomed(ahead))
		_draw_blows(f, ahead)
	# The White Rhino's Drone attaches once every Sprite has announced its move and its pick, so it
	# reads each move as the intents show it (_attach_drones).
	_attach_drones()
	state = State.ASSIGN
	_refresh_freed()
	_mark_roll()   # the round's roll: the undo reaches back to here, and the trail shows the bar


## The machines the blows drawn so far this round would wreck.
func _doomed(ahead: Dictionary) -> Array:
	var out: Array = []
	for ms in ahead.keys():
		if int(ahead[ms]["hull"]) <= 0:
			out.append(ms)
	return out


## A foe's blows this round walked through the machines they would land on as the picks are
## drawn, each machine's shield, Barrier and hull carried from the blows before it, as the
## forecast reads them: a blow at every machine on each it reaches (targetable_mechs), any
## other on its pick. A special and a suppressed foe land nothing this round.
func _draw_blows(f: Foe, ahead: Dictionary) -> void:
	if not f.attacks() or foe_blow(f) <= 0 or f.stays_stunned():
		return
	var on: Array = []
	if f.hits_all():
		on = targetable_mechs(f)
	elif f.target != null:
		on = [f.target]
	for ms in on:
		if not ahead.has(ms):
			ahead[ms] = {"shield": ms.unit.shield, "barrier": Effects.has(ms.unit, "barrier"), "hull": ms.unit.hull}
		var walk: Dictionary = ahead[ms]
		for r in blows_on(ms, f, walk):
			walk["hull"] = int(walk["hull"]) - int(r["through"])


## The moves a foe may announce this round: those whose conditions hold, less the special
## it announced last round when anything else is open (a special never fires twice running,
## so the swing after the roar can be counted on). Nothing legal falls back to its blow, one
## whose own condition holds before any other.
## `announced` is the foes whose move for this round is already out, as the round's opening
## hands them down the strike order; unsaid, it is every foe on the field (the player's turn,
## where a Disrupt reads what a foe would turn to).
func legal_actions(f: Foe, announced = null) -> Array:
	var legal: Array = []
	var follow := Foe.follow_ups(f.actions)
	# A move locked behind an Approach (the Pilgrim's Chef's Knife; Ryan, 29 November: "a countdown
	# to UNLOCK it's stab move. After which it can stab as much as it wants"): shut while a stack
	# stands, and once none does, the only move the foe makes.
	var locked := Effects.has(f, "approach")
	if not locked:
		for a in f.actions:
			if int(a.get("unlocks_after", 0)) > 0 and _when_holds(f, a, announced):
				return [a]
	for a in f.actions:
		if locked and int(a.get("unlocks_after", 0)) > 0:
			continue   # still locked: its Approach stands
		if follow.has(str(a.get("id", ""))):
			continue   # a follow-up comes only after the move that names it (30 October)
		if Foe.countdown_of(a) > 0:
			continue   # a move a Countdown counts toward comes at its 0 alone (_tick_countdown)
		if Foe.does(a, "drain_rerolls") and drain_announced(f, announced) >= REROLLS_PER_ROUND:
			continue   # the drains already out take every reroll a round gives (Ryan, 15 November: "mandragoras shouldn't try to scream away 3 rerolls, they should be smarter than that when declaring intents")
		if Foe.does(a, "swallow") and (swallow_room() < 2 or swallowable(f).is_empty()):
			continue   # never the last machine in the fight, and never with none in its reach
		if Foe.exposes(a) and (expose_announced(f, announced) or _any_exposed()):
			continue   # one at a time (Ryan, 15 November): none while another's Expose is out, nor while a machine stands Exposed, so the whole field's fire comes every other round at most
		if str(a.get("effect", "")) == "merge" and mergeable(f, a).is_empty():
			continue   # nothing of its kinds stands to take in
		if str(a.get("effect", "")) == "revive_once" and Effects.has(f, "risen"):
			continue   # readied already: Undying would only renew and the move be wasted (the first mechanics audit's finding 21); the ally's form passes a readied foe the same way (_unready_ally)
		if str(a.get("effect", "")) == "summon" and not _summon_has_room(f, a):
			continue   # a summoner never summons with no room (Ryan, 7 November: "a summoner should not summon if there's no space")
		if bool(a.get("refill", false)) and refill_short(f, a) < 1:
			continue   # a call back with nothing lost (the Wild Huntsman's Horn): none of its kind has fallen
		if bool(a.get("once", false)) and f.spent_once.has(str(a.get("id", ""))):
			continue   # used once this fight already
		if _when_holds(f, a, announced):
			legal.append(a)
	if f.strikes_when_buffed and not legal.is_empty():
		# The goblins (Ryan, 20 November: "goblins only attack when they have any buff, or are
		# predicted to get one"; "If a goblin is getting a shield from its peer in the intent, it
		# should queue an attack"): with a buff on it, or one a move announced ahead of it lays on
		# it, its blows alone; with none, anything but a blow, where it has one open.
		var buffed := buffed_or_coming(f, announced)
		var kept_buffed: Array = []
		for a in legal:
			if Foe.is_attack_action(a) == buffed:
				kept_buffed.append(a)
		if not kept_buffed.is_empty():
			legal = kept_buffed
	if legal.size() > 1 and not f.last_special.is_empty():
		var kept: Array = []
		for a in legal:
			if Foe.is_attack_action(a) or str(a.get("id", "")) != f.last_special:
				kept.append(a)
		if not kept.is_empty():
			legal = kept
	if legal.is_empty():
		# Nothing legal falls back to its blow: first a blow whose own condition holds, which
		# only a rule of announcing held back (a blow that also takes a reroll past the round's
		# two, the Thief's Mug; a blow whose rider is a second Expose, the Piercing Eye's Gaze),
		# so a foe never reaches for a move its own condition shuts; then any blow at all.
		for a in f.actions:
			if Foe.is_attack_action(a) and not follow.has(str(a.get("id", ""))) and Foe.countdown_of(a) == 0 and _when_holds(f, a, announced) and not (bool(a.get("once", false)) and f.spent_once.has(str(a.get("id", "")))):
				legal.append(a)
	if legal.is_empty():
		for a in f.actions:
			if Foe.is_attack_action(a) and Foe.countdown_of(a) == 0:
				legal.append(a)
	if legal.is_empty():
		for a in f.actions:
			if Foe.is_attack_action(a):
				legal.append(a)
	return legal


## Does any live machine stand Exposed, in reach or out of it? What the rule of announcing
## reads: a machine marked and then Phased or Swallowed is marked still.
func _any_exposed() -> bool:
	for ms in live_mechs():
		if Effects.has(ms.unit, "exposure_mech"):
			return true
	return false


## Whether a summon has a slot for what it calls: an empty slot of the called foe's rank no
## corpse holds. Without the battle's content (a test with no factory) it calls nothing up and
## stays legal.
func _summon_has_room(f: Foe, a: Dictionary) -> bool:
	var who := str(a.get("foe", ""))
	if not foe_factory.is_valid() or who.is_empty():
		return true
	var probe = foe_factory.call(who)
	if not (probe is Foe):
		return true
	# Room for one at least (Ryan, 8 November: "Summoner should be able to summon whatever they're
	# able to", so a slot left just short never shuts it); the call stands as many as fit.
	return _free_slots_for(probe) >= 1


## A summon that calls back only what its pack has lost (`refill`, the Wild Huntsman's Horn, Ryan's
## go of 20 November on "a fallen rider rides back"): how many of the kind it calls its pack stands
## short of what rode out, its pack's own lineup less those of the kind standing in the fight. A
## pack the fight does not hold (a test's bare foes) rode out with none, so nothing is short.
func refill_short(f: Foe, a: Dictionary) -> int:
	var who := str(a.get("foe", ""))
	var rode := 0
	for sq in packs:
		if sq.id == f.pack_id:
			for m in sq.member_list():
				if str(m[0]) == who:
					rode += int(m[1])
	var standing := 0
	for o in field_foes():
		if o.alive() and o.pack_id == f.pack_id and o.content_id == who:
			standing += 1
	return maxi(0, rode - standing)


## The slots a foe of `n`'s rank could step into now: its rank's empty slots holding no corpse, a
## massive foe's the columns empty in both ranks.
func _free_slots_for(n: Foe) -> int:
	var out := 0
	for c in range(columns):
		if n.is_massive():
			if front[c] == null and back[c] == null and not corpses.has(Vector2i(0, c)) and not corpses.has(Vector2i(1, c)):
				out += 1
		elif n.prefers_back:
			if back[c] == null and not corpses.has(Vector2i(1, c)):
				out += 1
		elif front[c] == null and not corpses.has(Vector2i(0, c)):
			out += 1
	return out


## The rerolls the other foes' announced moves would take from the team's next round: every
## live foe on the field but `f` whose move is a drain, among `announced` (every foe on the
## field when unsaid). What a foe reads before it announces a drain of its own, so the field
## never announces more than a round's rerolls.
func drain_announced(f: Foe, announced = null) -> int:
	var out := 0
	var said: Array = announced if announced is Array else Array(field_foes())
	for o in said:
		if o == f or not o.alive() or not o.on_field() or not Foe.does(o.action, "drain_rerolls"):
			continue
		if o.fresh or o.is_suppressed():
			continue   # stepped up this round with no move out, or held this round: it takes nothing yet
		for st in Foe.effects_of(o.action):
			if str(st.get("effect", "")) == "drain_rerolls":
				out += maxi(0, int(st.get("value", 0)))
	return out


## Whether a foe holds a buff (what a Purge would reach, Effects.buff_stacks), or one a move of its
## own side announced ahead of it this round will lay on it: a wall beside it, a brace or a rally
## on every foe, a Ward on every foe. What a foe that strikes only when buffed reads (the goblins'
## rule). `announced` as legal_actions takes it: unsaid, every foe on the field. A Phased foe
## carries a buff, its Phased, so it asks no further; any other is in every foe's reach.
func buffed_or_coming(f: Foe, announced = null) -> bool:
	if Effects.buff_stacks(f) > 0:
		return true
	var said: Array = announced if announced is Array else Array(field_foes())
	for o in said:
		if o == f or not o.alive() or not o.on_field():
			continue
		if o.fresh or o.is_suppressed():
			continue   # stepped up with no move out, or held this round: it lays nothing yet
		if not buffs_reach(o, f):
			continue   # its Enforced shuts its allies' Buffs out (Peacekeeper I): only its own reach it
		for st in Foe.effects_of(o.action):
			var e := str(st.get("effect", ""))
			if e in ["brace_all", "rally", "ward_all"]:
				return true
			if e == "brace_beside" and foes_beside(o).has(f):
				return true
	return false


func _choose_foe_action(f: Foe, announced = null) -> void:
	if Effects.has(f, "aloft"):
		for a in f.actions:
			if Foe.climbs(a):
				# Up, its move is the one that climbed, coming down (Foe.climbs): no roll, and no
				# Disrupt turns it, nothing reaching it while it is up; a stun holds it a round.
				f.action = a
				f.committed = true
				f.last_special = ""
				return
	if f.counting() and f.charge <= 0:
		# Its Countdown at 0: the move it counted toward is its move this round, ahead of a
		# follow-up, which waits for the round after.
		f.action = f.pending
		f.committed = false
		f.last_special = "" if f.attacks() else str(f.action.get("id", ""))
		return
	# A follow-up (30 October): the move its last move named in `then` comes now, announced like
	# any; a borrowed swing with nothing taken has nothing to swing and a summon with no slot free
	# calls nobody, and the roll decides.
	var next := f.next_move
	f.next_move = ""
	f.committed = false
	if not next.is_empty():
		for a in f.actions:
			if str(a.get("id", "")) == next and (Foe.power_status(a).is_empty() or Effects.has(f, Foe.power_status(a))) \
					and (str(a.get("effect", "")) != "summon" or _summon_has_room(f, a)):
				f.action = a
				f.committed = true   # announced a round ahead, so no Disrupt turns it (Ryan, 2 November): the first move was the window
				f.last_special = "" if f.attacks() else str(f.action.get("id", ""))
				return
	f.choose_from(legal_actions(f, announced), rng)
	f.last_special = "" if f.attacks() else str(f.action.get("id", ""))


## The Countdown (Ryan, 29 November: "Round Start: Reduce stacks by 1. At 0: The Obsidian Tyrant
## uses Firestorm this round"), a count on a chip toward a move of the foe's own (`countdown`, the
## Firestorm), run as the round opens, before its move is chosen, while the foe acts as ever. It
## starts at the move's count the first Round Start the move's condition holds with no count
## running, and a stack goes each Round Start after; at 0 the move is its move that round
## (_choose_foe_action), and once it is used the count is done, to start again the next Round
## Start its condition holds. Nothing else moves it: a stun or a Disrupt on its foe turns the
## round's move alone, and at 0 holds the counted move a round.
func _tick_countdown(f: Foe, announced = null) -> void:
	if f.counting():
		if f.charge > 0:
			f.charge -= 1
			if f.charge == 0:
				log.append(Templates.say("log.countdown_done", {"name": f.display_name, "move": str(f.pending.get("name", ""))}))
		return
	for a in f.actions:
		var n := Foe.countdown_of(a)
		if n <= 0 or (bool(a.get("once", false)) and f.spent_once.has(str(a.get("id", "")))):
			continue
		if _when_holds(f, a, announced):
			f.pending = a
			f.charge = n
			log.append(Templates.say("log.countdown_start", {"name": f.display_name, "n": n, "move": str(a.get("name", ""))}))
			return


## Does a move's condition hold right now? One word or a list meaning any (Foe.WHENS).
## `announced` as legal_actions takes it: the casters whose picks among their own come before
## this foe's, so a heal, a cleanse or a revive casts only while one of its own is left for it.
func _when_holds(f: Foe, a: Dictionary, announced = null) -> bool:
	var whens := Foe.whens_of(a)
	if whens.is_empty():
		return true
	for w in whens:
		if _when_word_holds(f, a, str(w), announced):
			return true
	return false


func _when_word_holds(f: Foe, a: Dictionary, w: String, announced = null) -> bool:
	match w:
		"below_half":
			return f.hp * 2 <= f.hp_max
		"missing_hull":
			return f.hp <= f.hp_max - maxi(1, int(a.get("value", 0)))
		"back_behind":
			if f.rank != 0 or f.column < 0 or f.column >= columns:
				return false
			var behind: Foe = back[f.column]
			return behind != null and behind != f and behind.alive()
		"ally_hurt":
			return heal_target(f, _ally_cover(_casters_ahead(f, announced), "heal")) != null   # one of its own it reaches is hurt, past what the heals ahead of it mend
		"others_on_field":
			for o in field_foes():
				if o != f and o.alive():
					return true
			return false
		"ally_unready":
			return _unready_ally(f, _ally_cover(_casters_ahead(f, announced), "revive_once_ally").keys()) != null
		"machine_buffed":
			for ms in live_mechs():
				if reaches(f, ms) and Effects.buff_stacks(ms.unit) > 0:
					return true   # a buff its purge could take: none on a Phased machine it cannot reach
			return false
		"ally_marked":
			return cleanse_target(f, _ally_cover(_casters_ahead(f, announced), "cleanse").keys()) != null
		"part_fallen":
			return parts_down(f) > 0
		"calm":
			return not Effects.has(f, "golden")   # a rage at a time (4 November): it goes gold again only once calm
	return true


## The player's Purge N on one foe (28 October; by its number since 2 November): every buff it
## carries loses N stacks (Effects.purge: its abilities stay, a core's guard and a golden rage
## among them), told when anything moved; a Ward turns it away and stands (Ryan, 2 November:
## nothing but damage lands on a Warded foe).
func _purge_foe(by: String, foe: Foe, n: int, lays: Lays) -> void:
	if Effects.has(foe, "ward") and not lays.through_ward:
		_note_turned(lays.turned, foe, "dispel")   # no status of its own: the tell names it by its term
		return
	var touched := Effects.purge(foe, n)
	if not touched.is_empty():
		log.append(Templates.say("log.purge", {"by": by, "target": foe.display_name, "parts": ", ".join(touched)}))


## A foe's Barrier (28 October): the next weapon blow that would deal damage deals nothing, the
## blow's riders landing; a debuff pops nothing, nor a blow of nothing (Ryan, 29 November: "When
## Hit: If the hit would deal damage, negate the damage, then remove Barrier", the Frames' rule
## too). `would` is the blow before the Barrier and armour. True when this blow was the one it took.
func _barrier_eats(foe: Foe, weapon: bool, would: int = 1) -> bool:
	if not weapon or would <= 0 or not Effects.has(foe, "barrier"):
		return false
	Effects.remove(foe, "barrier")
	log.append(Templates.say("log.barrier", {"name": foe.display_name, "status": str(Effects.status_name("barrier"))}))
	return true


## A foe's own side as its moves reach it: every live foe on the field it reaches (reaches), in
## the order they stand, itself among them while it stands. A Phased foe is none of them for a
## foe that is not Phased, so a rally, a mend, a cleanse, a ward, a wall, a priming or a
## readying passes it by, as an ally's spend passes a Phased machine by; a Phased foe's reach
## every one. What a foe's own side gains from it, and whom it mends, cleanses or readies, is
## read through here, a fall's steps too (a fallen foe is no longer among them).
func own_side(f: Foe) -> Array[Foe]:
	var out: Array[Foe] = []
	for o in field_foes():
		if o.alive() and reaches(f, o):
			out.append(o)
	return out


## The foe a cleanse picks (28 October), as the round opens (Ryan, 26 November: "Intents pick their
## target at round start"): the one on its side it reaches (own_side), itself included, carrying the
## most of the team's marks, the stun among them (each status one; Effects.team_marks), the first in
## strike order on a tie; never one another cleanse already takes (`covered`, Ryan: a second
## cleanser passes over a Sprite the first covers); null when none is left carrying one.
func cleanse_target(f: Foe, covered: Array = []) -> Foe:
	var best: Foe = null
	var most := 0
	for o in own_side(f):
		if covered.has(o):
			continue
		var n := Effects.team_marks(o)
		if n > most:
			best = o
			most = n
	return best


## The foe a heal mends (15 October, foes helping foes): the most hurt of its side by hull
## missing, the healer included, the first in the order they stand on a tie; null when none
## is hurt. One rule for the move and for the bot's read of it.
## The foe a heal picks (15 October), as the round opens (26 November): the most hurt of its side
## it reaches (own_side) by HP missing, itself included, the first in the order they stand on a
## tie, less what the heals already picked will mend (`mends`, foe -> points: a second healer
## passes over a Sprite the first fills); null when none is left hurt.
func heal_target(f: Foe, mends: Dictionary = {}) -> Foe:
	var hurt: Foe = null
	var most := 0
	for other in own_side(f):
		var missing := other.hp_max - other.hp - int(mends.get(other, 0))
		if missing > most:
			hurt = other
			most = missing
	return hurt


## The casters whose picks among their own come before this foe's: those announced ahead of it as
## the round opens (`announced`), every other foe on the field when a pick is drawn again in the
## player's turn (`announced` null).
func _casters_ahead(f: Foe, announced = null) -> Array:
	if announced is Array:
		return (announced as Array).filter(func(o) -> bool: return o != f)
	return field_foes().filter(func(o) -> bool: return o != f)


## What the casters' picks already cover, for the next pick (Ryan, 26 November: a second healer or
## cleanser passes over a Sprite the first covers, and two revivers never pick the same ally):
## foe -> the points the heals picked on it mend, for "heal"; foe -> true for a cleanse's pick (a
## Cure's among them: it cleanses its patient) or a revive's.
func _ally_cover(by: Array, effect: String) -> Dictionary:
	var out := {}
	for c in by:
		var x: Foe = c.ally_pick
		if x == null or not c.alive() or not Foe.does(c.action, effect):
			continue
		if effect == "heal":
			out[x] = int(out.get(x, 0)) + maxi(0, Foe.step_value(c.action, "heal"))
		else:
			out[x] = true
	return out


## A move's pick among its own (Ryan, 26 November): by the rule of its first step that lands on one
## of its own (Foe.ally_effect), past what the casters in `by` already cover; null for a move that
## lands on none of its own, or when none is left for it.
func _pick_ally(f: Foe, by: Array) -> Foe:
	match Foe.ally_effect(f.action):
		"heal":
			return heal_target(f, _ally_cover(by, "heal"))
		"cleanse":
			return cleanse_target(f, _ally_cover(by, "cleanse").keys())
		"revive_once_ally":
			return _unready_ally(f, _ally_cover(by, "revive_once_ally").keys())
	return null


## The one of its own a move's step lands on as it acts: its pick, while that stands on the field
## and can be reached; none once the pick has fallen, gone or faded, since the enemy's turn never
## picks again (Ryan, 26 November). A Cleanse whose pick carries nothing stays on it (his "It
## stays") and lifts nothing.
func ally_landing(f: Foe) -> Foe:
	var x: Foe = f.ally_pick
	if x == null or not x.alive() or not field_foes().has(x) or not reaches(f, x):
		return null
	return x


## The player's turn's one way a pick among the foes' own moves (Ryan, 26 November: "the only way
## they shift is if the player shifts them ..., or if the intended target dies or otherwise
## becomes invalid ... that should only happen on the players turn"): after each spend and as the
## turn ends, a caster whose pick fell, left the field or faded draws again by its move's rule, in
## the order they strike, past what the others cover. A move that drew none as the round opened
## holds none; one a Disrupt turned drew for its new move as it turned. Then the freed stuns are
## read again.
func _keep_ally_picks() -> void:
	if _foes_turn or state != State.ASSIGN:
		return
	for f in field_foes():
		if not f.alive():
			continue
		if Foe.ally_effect(f.action).is_empty():
			f.ally_pick = null
		elif f.ally_pick != null and ally_landing(f) == null:
			f.ally_pick = _pick_ally(f, _casters_ahead(f))
	_refresh_freed()


## Would a cleanse picked on this foe lift a stun before it acts this round: one is cast ahead of it
## in the order they strike, by a caster alive, not fresh, yet to act and
## unstunned (or freed in turn). A stun it carries is freed (_is_freed), and one laid on it now
## would not hold (the bot's suppress_worth). Never in the foes' own turn, where the cleanse lifts
## the stun itself.
func cleanse_frees(x: Foe) -> bool:
	if _foes_turn or x == null or not x.alive() or _acted.has(x):
		return false
	var order := field_foes()
	var at := order.find(x)
	for i in range(maxi(0, at)):
		var c: Foe = order[i]
		if c.ally_pick != x or not c.alive() or c.fresh or _acted.has(c) or not Foe.does(c.action, "cleanse"):
			continue
		if c.is_suppressed() and not _is_freed(c):
			continue
		return true
	return false


## Is this stunned foe freed this round (Ryan, 26 November: "a stunned sprite shows no intent line,
## but on cleanse it does show"): a cleanse picked on it lifts the stun before its turn
## (cleanse_frees), so it acts.
func _is_freed(x: Foe) -> bool:
	return x != null and x.is_suppressed() and cleanse_frees(x)


## Every foe's freed read, after anything that moves a stun, a pick or a cleanser (Foe.freed).
func _refresh_freed() -> void:
	for f in field_foes():
		f.freed = _is_freed(f)


## A foe that splits (the Gel): destroyed, so many of the named foe step up at once (Ryan, 25
## October: "spawn the half-gel immediately in place, not wait for the reinforcement phase"; the
## Gel is a wall, not an attacker), made by the battle's content; without a factory nothing
## steps in. The first takes the slot it fell from, the rest the nearest empty slots of their
## rank, the left on a tie, and one with no room never forms (no reinforcement inside a fight,
## Ryan, 6 November, as a summon with no room is never cast). Its round is over, so it shows no
## intent and acts from the next round (Foe.fresh).
func _split(f: Foe, at_rank: int = -1, at_col: int = -1) -> void:
	if f.on_death.is_empty() or not foe_factory.is_valid():
		return
	var who := str(f.on_death.get("summon", ""))
	var count := maxi(1, int(f.on_death.get("count", 1)))
	var made: Array[Foe] = []
	for i in range(count):
		var n := _called_up(who, f)
		if n != null:
			made.append(n)
	if made.is_empty():
		return
	# A pair (the Gel's halves, 26 October): both stand in the slot it fell from, one slot to the
	# formation, their round over.
	if bool(f.on_death.get("pair", false)) and made.size() == 2 and at_col >= 0 and foe_at(at_rank, at_col) == null:
		var at := Vector2i(at_rank, at_col)
		for n in made:
			n.fresh = true
		_set_contents(at, [made[0], made[1]])
		log.append(Templates.say("log.split_pair", {"name": f.display_name, "child": made[0].display_name, "n": made.size()}))
		return
	var stood := 0
	for n in made:
		if _step_up(n, at_col):
			stood += 1
	var unformed := made.size() - stood
	var name_of := made[0].display_name
	if stood > 0 and unformed > 0:
		log.append(Templates.say("log.split_short", {"name": f.display_name, "child": name_of, "n": stood, "left": unformed}))
	elif stood > 0:
		log.append(Templates.say("log.split", {"name": f.display_name, "child": name_of, "n": stood}))
	else:
		log.append(Templates.say("log.split_no_room", {"name": f.display_name, "child": name_of}))


## A foe made inside the fight (a split's half, a summon, a part growing back) for `by`'s pack, none of
## what rode out with it (Foe.joined); null where the fight has no content or none of that id. The
## pack's leaders stand at the battle's tier here as they were dealt (ContentDB.foes_for): an elite
## by its kind, and a part (`part_of`) with the core it grows on.
func _called_up(who: String, by: Foe, part_of: bool = false) -> Foe:
	var n = foe_factory.call(who) if foe_factory.is_valid() and not who.is_empty() else null
	if not (n is Foe):
		return null
	n.pack_id = by.pack_id
	n.joined = true
	if n.elite or (part_of and (by.commands or by.elite)):
		for sq in packs:
			if sq.id == by.pack_id:
				ContentDB.scale_boss(n, sq.boss_tier, sq.boss_step)
	return n


## A foe that arrives mid-round (a split's half, a summon) steps up into the slot `_split_slot`
## finds near `at_col`, its round over (Foe.fresh). False when there is no room, and it is not
## placed.
func _step_up(n: Foe, at_col: int) -> bool:
	var slot := _split_slot(n, at_col)
	if slot.y < 0:
		return false
	n.fresh = true
	_place(n, slot.x, slot.y)
	return true


## Where a split's arrival steps up: the slot of its rank in the column the foe fell from, then
## the nearest column with that slot empty, the left on a tie (a massive arrival a whole empty
## column). (-1, -1) when there is no room, or nowhere it fell from.
func _split_slot(n: Foe, at_col: int) -> Vector2i:
	if at_col < 0 or at_col >= columns:
		return Vector2i(-1, -1)
	var want := 1 if n.prefers_back and not n.is_massive() else 0
	for d in range(columns):
		for c in [at_col - d, at_col + d]:
			if c < 0 or c >= columns or (d == 0 and c != at_col):
				continue
			if n.is_massive():
				if front[c] == null and back[c] == null and not corpses.has(Vector2i(0, c)) and not corpses.has(Vector2i(1, c)):
					return Vector2i(0, c)
			elif (front if want == 0 else back)[c] == null and not corpses.has(Vector2i(want, c)):
				return Vector2i(want, c)
	return Vector2i(-1, -1)


## Every foe on the field learns how many of its kind stand with it, for a swarm blow. Kept
## current as foes fall and step in, so the intent chips drop as the pack thins.
func _refresh_kin() -> void:
	var live := field_foes()
	for f in live:
		var n := 0
		for o in live:
			if o != f and o.alive() and _same_kind(o, f):
				n += 1
		f.kin = n
		f.grudge = team_kills   # a blow that grows with the team's kills (`per_kill`) reads them as it is shown


static func _same_kind(a: Foe, b: Foe) -> bool:
	if not a.content_id.is_empty() or not b.content_id.is_empty():
		return a.content_id == b.content_id
	return a.display_name == b.display_name


## Reroll the dice named. One die alone, on a machine with a free reroll of its own left
## (the Trim Tabs module's), spends that instead of the team's; anything else
## spends one of the team's.
func reroll(mech_indices: Array) -> bool:
	if state != State.ASSIGN:
		return false
	var snap := SaveGame.snapshot_skirmish(self) if keeps_undo and not previewing else {}
	var before := rng.state
	if not _reroll(mech_indices):
		return false
	if rng.state != before:
		_mark_roll()   # a draw: the undo's floor
	elif not snap.is_empty():
		history.append(snap)   # a stepping die's step draws nothing: taken back like a spend
	return true


## The reroll itself: a machine's own free reroll when one die alone is named and it has one,
## else one of the team's on every die named; nothing named that can roll, nothing spent (the
## audit's tenth bug, 8 November).
func _reroll(mech_indices: Array) -> bool:
	var live: Array[MechState] = []
	for i in mech_indices:
		if int(i) < 0 or int(i) >= mechs.size():
			continue
		var ms := mechs[i]
		if ms.alive() and not ms.assigned and ms.ray_from < 0 and not Effects.raging(ms.unit) and ms.held_entry < 0:
			live.append(ms)   # a die showing its reboot piece, a raging machine's, which rolls only its Knuckles, or one a commander's lock keeps rerolls nothing
	if live.is_empty():
		return false
	if live.size() == 1 and live[0].free_rerolls > 0:
		live[0].free_rerolls -= 1
		_reroll_die(live[0])
		log.append(Templates.say("log.free_reroll", {"name": live[0].unit.display_name}))
		return true
	if rerolls_left <= 0:
		return false
	for ms in live:
		_reroll_die(ms)
	rerolls_left -= 1
	return true


## One die rerolled: never the same entry. A stepping die steps (a reroll is a roll); a folded
## die (the Clydesdale's) rerolls among its live entries, the battery up and its fixed pieces.
func _reroll_die(ms: MechState) -> void:
	_rolled(ms)
	ms.face_index = _step(ms) if Effects.steps_die(ms.unit) else ms.die.reroll_among(rng, Effects.live_entries(ms.unit, ms.die), ms.face_index)


## A die rolling (Ryan's wording for the Cassowary, 12 October: "Whenever its die rolls, it
## moves to the next entry instead, in sequence"): a stepping die steps, once the fight's
## first roll has spun it to a random chamber (Ryan, 18 October: "like a revolver spinning");
## any other die rolls.
func _roll(ms: MechState) -> int:
	if previewing:
		return ms.face_index   # the copy's die keeps its entry: a roll is never promised
	_rolled(ms)
	if ms.face_index >= 0 and Effects.steps_die(ms.unit):
		return _step(ms)
	return ms.die.roll_among(rng, Effects.live_entries(ms.unit, ms.die))


## A machine's turn opening on its die: a Rage its gauge calls for first, then the round's roll.
## As the round opens for a machine in play; as it is let go for one Swallowed until the
## player's turn, whose die stood down.
func _turn_opens(ms: MechState) -> void:
	_rage_cooled(ms)   # a raging machine its granted cooling took to nothing reboots now
	_rage_opens(ms)    # one that opens its turn at its heat maximum or past it rages, before its die rolls
	ms.face_index = _round_face(ms)


## The entry a die opens the round on: a commander's lock kept, no roll made (Lock In); else the
## round's roll. A lock whose entry could not come up now is let go and the die rolls
## (_may_come_up: a burrow, a rage), and so is one whose entry is dark as the round opens (a jam
## laid in the Sprites' turn; one its own cooldown darkened let go as it was used, _lapse_lock),
## the log saying so. The lock is spent as the round opens, whatever came of it.
func _round_face(ms: MechState) -> int:
	if previewing:
		return _roll(ms)   # the copy keeps its entry
	var keep := ms.held_entry
	ms.held_entry = -1
	if keep >= 0 and _may_come_up(ms, keep) and not Effects.is_entry_disabled(ms.unit, keep):
		log.append(Templates.say("log.power_keeps", {"name": ms.unit.display_name, "piece": entry_name(ms, keep), "power": _power_name("hold")}))
		return keep
	if keep >= 0 and keep < ms.die.faces.size():
		log.append(Templates.say("log.power_lapses", {"name": ms.unit.display_name, "piece": entry_name(ms, keep), "power": _power_name("hold")}))
	return _roll(ms)


## Whether entry `at` may come up on its die now: an entry a roll could land on (Effects.live_entries).
static func _may_come_up(ms: MechState, at: int) -> bool:
	if at < 0 or at >= ms.die.faces.size():
		return false
	var live := Effects.live_entries(ms.unit, ms.die)
	return live.is_empty() or live.has(at)


## The entry after the one showing, past the last back to the first.
func _step(ms: MechState) -> int:
	var n := ms.die.faces.size()
	return 0 if n == 0 or ms.face_index < 0 else (ms.face_index + 1) % n


## The entry a stepping die's next step turns to (the Cassowary's), its place on the die; -1 for
## a die that rolls. The hold's cylinder points its arrow at it.
func next_index(ms: MechState) -> int:
	if ms == null or ms.face_index < 0 or not Effects.steps_die(ms.unit) or ms.die.faces.is_empty():
		return -1
	return _step(ms)


## What a stepping die shows after its next step, as the die would show it (a dark entry's
## stand-in, the passives' reach and heat): the screen's next-chamber chip. Null for a die
## that rolls.
func next_face(ms: MechState) -> Face:
	if ms.face_index < 0 or not Effects.steps_die(ms.unit) or ms.die.faces.is_empty():
		return null
	return _chamber_face(ms, _step(ms))



## The heat a use of `f` would take off its own machine now, as the spend takes it: a gun that vents
## it all, what the gauge holds as it fires (h.vented_all), its own heat landing after; one that
## cools its firer once its heat has landed, as much of its count as the gauge then holds
## (self_vent); 0 for any other.
func use_cooling(ms: MechState, f: Face) -> int:
	if f == null:
		return 0
	if f.vents_all:
		return ms.heat
	if f.self_vent > 0:
		var added := int(Effects.attack(ms.unit, f, 0, f.heat)["heat"]) if f.is_attack() else 0
		return mini(ms.heat + added, f.self_vent)
	return 0


## A stepping die's entry `at` as the die would show it on landing there (a dark entry's stand-in,
## the passives' reach and heat).
func _chamber_face(ms: MechState, at: int) -> Face:
	if Effects.is_entry_disabled(ms.unit, at):
		return Face.disabled_stand_in(ms.die.faces[at])
	return shown_face(ms, ms.die.faces[at])


## The most of the team's unspent rerolls the bank carries to the next round (Maverick's
## Playbook): the largest cap of a live machine that banks, so two never bank twice; 0 when none
## fights.
func bank_cap() -> int:
	var cap := 0
	for ms in live_mechs():
		cap = maxi(cap, Effects.bank_cap(ms.unit))
	return cap


## Is any reroll open: an unspent die to roll (one a commander's lock keeps rolls nothing), and the
## team's reroll or a machine's own?
func can_reroll() -> bool:
	if state != State.ASSIGN:
		return false
	var unspent := false
	for ms in live_mechs():
		if not ms.assigned and ms.held_entry < 0:
			unspent = true
			if ms.free_rerolls > 0:
				return true
	return unspent and rerolls_left > 0


## Whether UNDO has anything to take back: the player's turn, and a spend or a reroll since
## the last roll.
func can_undo() -> bool:
	return state == State.ASSIGN and not history.is_empty()


## How far the undo reaches: the spends and rerolls it can take back, in order.
func undo_depth() -> int:
	return history.size() if state == State.ASSIGN else 0


## Take back the last spend or reroll: the fight as it was before it, the machines' units (the
## field's own) with their numbers written back, the foes as they stood (new objects: the
## screen draws by slot), the log and the stream as they were. False with nothing to take back.
func undo() -> bool:
	if not can_undo():
		return false
	var snap: Dictionary = history.pop_back()
	SaveGame.restore_skirmish(self, snap)
	return true


## A draw made (the round's roll, a reroll's, a spend's own): the undo reaches no further
## back, and the trail shows a bar where the draw was.
func _mark_roll() -> void:
	history.clear()
	if roll_marks.is_empty() or roll_marks[-1] != log.size():
		roll_marks.append(log.size())


# ---------------------------------------------------------------- the commander's powers

## The fight's powers as the squad brings them (Commander.build), each up: a skirmish opens with
## every power ready (the bible's section 8, a cooldown that resets each skirmish).
func set_powers(list: Array) -> void:
	powers = []
	for p in list:
		if p is Dictionary:
			var rec: Dictionary = (p as Dictionary).duplicate(true)
			rec["ready"] = 0
			powers.append(rec)


## The rounds power `slot` stays dark, this one included, as a component's cooldown counts them
## (Effects.dark_rounds): used with a cooldown of N, the rest of its round and the next N. 0: up.
func power_dark_rounds(slot: int) -> int:
	if slot < 0 or slot >= powers.size():
		return 0
	return maxi(0, int(powers[slot].get("ready", 0)) - round)


## The name a power's effect goes by in this fight, for the log's cause (the first slot carrying
## it); "" with none.
func _power_name(effect: String) -> String:
	for p in powers:
		if str(p.get("effect", "")) == effect:
			return str(p.get("name", ""))
	return ""


## The entries a commander may turn a die to (Retask's other kind, Direct Order's pick): those a
## roll could land on now (Effects.live_entries), never the one showing, a blank or a dark one.
func _turnable(ms: MechState) -> Array:
	var out: Array = []
	for i in range(ms.die.faces.size()):
		var f := ms.die.faces[i]
		if i == ms.face_index or f == null or f.kind == Face.Kind.BLANK or Effects.is_entry_disabled(ms.unit, i) or not _may_come_up(ms, i):
			continue
		out.append(i)
	return out


## Retask's landing places (Ryan, 4 December, of a chooser in its place: "If retask is chosen, then
## we need a new UI ... mechanics can overlap"): the turnable entries of the other kind from the one
## showing, Weapon to Non-Weapon or back (the text standard's rule 44: Non-Weapon takes in the
## Integrated shield and vent beside a Buff or Debuff), as the Swift's die turns; none from a
## blank, which is no kind. A copy of the component showing may come up, as on a reroll.
func _retask_pool(ms: MechState) -> Array:
	var out: Array = []
	var showing := ms.face()
	if showing == null or showing.kind == Face.Kind.BLANK:
		return out
	for i in _turnable(ms):
		if ms.die.faces[i].is_weapon() != showing.is_weapon():
			out.append(i)
	return out


## Direct Order's picks: the turnable entries, a copy of the component showing left out (setting
## it would change nothing).
func _call_pool(ms: MechState) -> Array:
	var showing := ms.die.faces[ms.face_index].component if ms.face_index >= 0 and ms.face_index < ms.die.faces.size() else ""
	var out: Array = []
	for i in _turnable(ms):
		if showing.is_empty() or ms.die.faces[i].component != showing:
			out.append(i)
	return out


## Whether entry `at` of a machine's die will still be dark as the next round opens: dark now and
## not lighting as this turn ends (Effects.dark_rounds: 1 is this round alone), or dark by what no
## round's clock ends (a jam until the reboot). A lock on it would keep nothing.
func _dark_next_round(ms: MechState, at: int) -> bool:
	return Effects.is_entry_disabled(ms.unit, at) and Effects.dark_rounds(ms.unit, at, round) != 1


## A commander's lock let go the moment its entry can no longer come up next round (Lock In): dark
## past this round, a cooldown its own use began, the log saying so as the round-start lapse does
## (_round_face). The die is then free as any, and rolls as the next round opens.
func _lapse_lock(ms: MechState) -> void:
	if ms.held_entry < 0 or not _dark_next_round(ms, ms.held_entry):
		return
	log.append(Templates.say("log.power_lapses", {"name": ms.unit.display_name, "piece": entry_name(ms, ms.held_entry), "power": _power_name("hold")}))
	ms.held_entry = -1


## The Frames a power over the whole team lands on: every live one in the fight, a Swallowed one
## being out of it. The commander is no unit on the field, so a Phased Frame is one of them (Phased
## bars what a unit that is not Phased does: the rules, Phased).
func power_team() -> Array[MechState]:
	var out: Array[MechState] = []
	for ms in live_mechs():
		if not paused(ms):
			out.append(ms)
	return out


## Whether a Frame carries anything a cleanse removes (Effects.cleanse).
static func _cleansable_on(ms: MechState) -> bool:
	for m in ms.unit.modifiers:
		if m.tags.has(Effects.CLEANSABLE):
			return true
	return false


## The marks a power aimed at a Sprite lays, by its effect: each status and its count (Paint
## Target's Exposed at its value, Pin Down's Pinned and Seared).
static func power_marks(p: Dictionary) -> Dictionary:
	match str(p.get("effect", "")):
		"expose":
			return {"exposure": maxi(1, int(p.get("value", 0)))}
		"pin_sear":
			return {"pinned": 1, "seared": 1}
	return {}


## What a power grants each Frame it lands on, by its effect: each status and its count (Safeguard's
## Barrier and Ward, Special Munitions' primers at its value, a regen's or a cooling's stacks at its
## value); {} for one that grants nothing.
static func power_grants(p: Dictionary) -> Dictionary:
	var n := int(p.get("value", 0))
	match str(p.get("effect", "")):
		"barrier_ward":
			return {"barrier": 1, "ward": 1}
		"primers":
			return {"charged": n, "primed": n, "supercooled": n}
		"team_regen":
			return {"regenerating": n}
		"team_cooling":
			return {"coolant": n}
	return {}


## Whether a power may be aimed at this Sprite: one standing on the field, never one waiting off it
## nor one Aloft, which nothing reaches. The commander is no unit on the field, so a Phased Sprite
## is in reach (Phased bars what a unit does).
func _power_foe_ok(foe) -> bool:
	return foe is Foe and (foe as Foe).alive() and field_foes().has(foe) and not Effects.has(foe, "aloft")


## Whether power `slot` may be used now: the player's turn, the power up, and its aim and choice
## sound. `mech_index` is the Frame it is aimed at, the one a Lure turns its Sprite on; -1 for a
## power aimed at nobody (the rerolls), at the whole team, at a Sprite or at the whole field.
## `choice` is what it asks for: Direct Order's entry by its place on the die, or the Sprite a power
## is aimed at (Paint Target's, Pin Down's, a Lure's first pick). A Frame yet to act (retask, call)
## has its die unused this round, no reboot piece up and no lock on it (both are rolls); any Frame
## is one alive and in the fight. The commander is no unit on the field, so Phased shuts no power out; a Swallowed Frame
## is out of the fight. A power that would change nothing is refused, so no cooldown is spent on it:
## a lock on a die locked already, on a blank, on an entry no roll could land on or one dark next
## round (one dark this round alone may be locked into the next), used or not; a Retask from a blank
## or with nothing of the other kind; a Shield Boost on a Broken, full or
## rebooting Shield (a broken shield gains none until the reboot, whatever raises it); a Coolant
## Dump on no Heat; a cleanse with nothing to remove; a Barrier and Ward on a Frame carrying both; a
## Phasing on one waiting already; marks a Ward would turn away whole, or that the Sprite holds
## already; a Lure its Sprite could not take or answers already; a regen where no Shield could take
## any; a rank flip with no column to trade.
func can_use_power(slot: int, mech_index: int = -1, choice = null) -> bool:
	if state != State.ASSIGN or slot < 0 or slot >= powers.size() or power_dark_rounds(slot) > 0:
		return false
	var p: Dictionary = powers[slot]
	var effect := str(p.get("effect", ""))
	var aim := Commander.target_of(p)
	match aim:
		"":
			return effect == "rerolls" and int(p.get("value", 0)) > 0
		"team":
			return _team_power_ok(p)
		"foe":
			return _foe_power_ok(p, choice)
		"lure":
			return _lure_power_ok(mech_index, choice)
		"field":
			return _field_power_ok(p)
	if mech_index < 0 or mech_index >= mechs.size():
		return false
	var ms := mechs[mech_index]
	if not ms.alive() or paused(ms):
		return false
	if aim == "unready" and (ms.assigned or ms.ray_from >= 0 or ms.held_entry >= 0):
		return false
	match effect:
		"hold":
			# The entry as printed: a dark one lighting as this turn ends may be locked into the next.
			var raw: Face = ms.die.faces[ms.face_index] if ms.face_index >= 0 and ms.face_index < ms.die.faces.size() else null
			return ms.held_entry < 0 and raw != null and raw.kind != Face.Kind.BLANK and _may_come_up(ms, ms.face_index) and not _dark_next_round(ms, ms.face_index)
		"retask":
			return not _retask_pool(ms).is_empty()
		"call":
			return (choice is int or choice is float) and _call_pool(ms).has(int(choice))
		"shield_fill":
			return not ms.rebooting and not ms.shield_broken and ms.unit.shield > 0 and ms.unit.shield < ms.unit.shield_max
		"heat_dump":
			return ms.heat > 0
		"barrier_ward":
			return not (Effects.has(ms.unit, "barrier") and Effects.has(ms.unit, "ward"))
		"primers":
			return int(p.get("value", 0)) > 0
		"phase":
			return not Effects.has(ms.unit, "phasing")
	return false


## Whether a power over the whole team would change anything: a cleanse with something to remove
## on some Frame, a regen with some Shield that could take it (standing, or coming back whole from
## a Reboot), a cooling with stacks to give, a Frame in the fight in each case.
func _team_power_ok(p: Dictionary) -> bool:
	var team := power_team()
	if team.is_empty():
		return false
	match str(p.get("effect", "")):
		"team_cleanse":
			for ms in team:
				if _cleansable_on(ms):
					return true
		"team_regen":
			if int(p.get("value", 0)) > 0:
				for ms in team:
					if ms.unit.shield_max > 0 and (ms.rebooting or not ms.shield_broken):
						return true
		"team_cooling":
			return int(p.get("value", 0)) > 0
	return false


## Whether a power aimed at a Sprite would lay anything on `foe` (_power_foe_ok): a mark no Ward
## turns away, and one the Sprite does not hold already at its count (a timer renews to the larger,
## a pin is one).
func _foe_power_ok(p: Dictionary, foe) -> bool:
	if not _power_foe_ok(foe):
		return false
	var marks := power_marks(p)
	for sid in marks:
		if Effects.turns_mark(foe, sid):
			continue
		var stacks := Effects.stacks_of(foe, sid)
		if (Effects.is_timer(sid) and stacks >= int(marks[sid])) or (not Effects.is_timer(sid) and Effects.counts_once(sid) and stacks > 0):
			continue
		return true
	return false


## Whether a Lure power may turn `foe` on machine `mech_index`: a Sprite in the power's reach, a
## live Frame in the fight, and a pick the Sprite would move as a Lure's (keyword_turned: a move at
## every Frame or at nobody holds none, one stepped up mid-round has had its round, one that cannot
## target the Frame keeps its own), never one on that Frame already. A Suppressed Sprite makes no
## move this round, so it has no pick to turn. The turn is the Frame's, as its own Lure's would be,
## so the Frame must reach the Sprite (Ryan, 4 December: "A phased sprite shouldn't be allowed to be
## lured to an unphased frame"): a Phased Sprite turns onto a Phased Frame alone.
func _lure_power_ok(mech_index: int, foe) -> bool:
	if not _power_foe_ok(foe) or mech_index < 0 or mech_index >= mechs.size():
		return false
	var ms := mechs[mech_index]
	var f := foe as Foe
	if not ms.alive() or paused(ms) or f.target == ms or f.is_suppressed() or not reaches(ms, f):
		return false
	return keyword_turned(ms, null, Face.Keyword.LURE, f).is_empty()


## Whether a power over the whole field would change anything: a rank flip with a column to trade
## (_flippable_columns) and none standing this turn, since a second would only trade the first back.
func _field_power_ok(p: Dictionary) -> bool:
	match str(p.get("effect", "")):
		"rank_flip":
			return flipped_columns.is_empty() and not _flippable_columns().is_empty()
	return false


## What a power aimed at machine `mech_index` leaves the player to choose: Direct Order's entries;
## [] for a power that asks nothing.
func power_choices(slot: int, mech_index: int) -> Array:
	if slot < 0 or slot >= powers.size() or mech_index < 0 or mech_index >= mechs.size():
		return []
	if str(powers[slot].get("effect", "")) == "call":
		return _call_pool(mechs[mech_index])
	return []


## The entries a power aimed at machine `mech_index` may turn its die to, by their places: Direct
## Order's picks (power_choices) or Retask's landing places, one of them drawn; [] for a power that
## turns no die. The bot's read of what a turn could bring.
func power_landings(slot: int, mech_index: int) -> Array:
	if slot < 0 or slot >= powers.size() or mech_index < 0 or mech_index >= mechs.size():
		return []
	match str(powers[slot].get("effect", "")):
		"call":
			return _call_pool(mechs[mech_index])
		"retask":
			return _retask_pool(mechs[mech_index])
	return []


## Whether power `slot` may be aimed at machine `mech_index` now, whatever it then asks: the
## screen's hover while a power is dragged. A power over the whole team lands on any Frame in the
## fight, one aimed at nobody with no Frame named (-1); one aimed at a Sprite, a Lure's first pick
## among them, or at the whole field, on no Frame (power_aims_foe).
func power_aims(slot: int, mech_index: int = -1) -> bool:
	if slot < 0 or slot >= powers.size():
		return false
	match Commander.target_of(powers[slot]):
		"":
			return mech_index < 0 and can_use_power(slot)
		"foe", "lure", "field":
			return false
		"team":
			return mech_index >= 0 and mech_index < mechs.size() and mechs[mech_index].alive() and not paused(mechs[mech_index]) and can_use_power(slot)
	if str(powers[slot].get("effect", "")) == "call":
		for c in power_choices(slot, mech_index):
			if can_use_power(slot, mech_index, c):
				return true
		return false
	return can_use_power(slot, mech_index)


## Whether power `slot` may be aimed at Sprite `foe` now: one aimed at a Sprite that would lay
## something on it, a Lure with a Frame left to turn it on (lure_frames, its second pick), or one
## over the whole field with a use to make, dropped on any Sprite in its reach (_power_foe_ok).
func power_aims_foe(slot: int, foe) -> bool:
	if slot < 0 or slot >= powers.size():
		return false
	match Commander.target_of(powers[slot]):
		"foe":
			return can_use_power(slot, -1, foe)
		"lure":
			return not lure_frames(slot, foe).is_empty()
		"field":
			return _power_foe_ok(foe) and can_use_power(slot)
	return false


## The Frames a Lure power aimed at `foe` may turn it on, by index: its second pick, which the
## screen lights.
func lure_frames(slot: int, foe) -> Array:
	var out: Array = []
	for i in range(mechs.size()):
		if can_use_power(slot, i, foe):
			out.append(i)
	return out


## Use power `slot` (can_use_power says when it may), then start its cooldown. A power that draws
## from the stream (a Retask among more than one entry) is the undo's floor; any other is taken
## back like a spend. A power sets its die where it lands, a stepping die's too, never a step (Ryan,
## 19 December: "The Commander power should always set it"): a Retask is a roll of it, so whatever
## reads one answers (the Giant Sloth's Power, a Muster, the Cassowary's Spun Up), and a Direct Order
## is a set and none ("Direct order probably shouldn't count, as it's a 'set.'"). What a power
## grants or lays lands as any grant or mark does, on its own clock, a Ward turning a mark as it
## turns any. False when it may not.
func use_power(slot: int, mech_index: int = -1, choice = null) -> bool:
	if not can_use_power(slot, mech_index, choice):
		return false
	var snap := SaveGame.snapshot_skirmish(self) if keeps_undo and not previewing else {}
	var before := rng.state
	var p: Dictionary = powers[slot]
	var name := str(p.get("name", p.get("id", "")))
	var ms: MechState = mechs[mech_index] if mech_index >= 0 and mech_index < mechs.size() else null
	var n := int(p.get("value", 0))
	match str(p.get("effect", "")):
		"hold":
			ms.held_entry = ms.face_index   # used or not (Ryan, 4 December: "As a player I would expect it to hold, used or not")
			log.append(Templates.say("log.power_holds", {"name": ms.unit.display_name, "piece": entry_name(ms, ms.face_index), "power": name}))
		"retask":
			var pool := _retask_pool(ms)
			log.append(Templates.say("log.power_rolls", {"name": ms.unit.display_name, "power": name}))
			_rolled(ms)
			ms.face_index = int(pool[0]) if pool.size() == 1 else int(pool[rng.randi_range(0, pool.size() - 1)])   # one place to land draws nothing
		"call":
			log.append(Templates.say("log.power_sets", {"name": ms.unit.display_name, "piece": entry_name(ms, int(choice)), "power": name}))
			ms.face_index = int(choice)
		"rerolls":
			rerolls_left += n
			log.append(Templates.say("log.team_rerolls", {"name": name, "n": n}))
		"shield_fill":
			var gained := _gain_shield(ms, ms.unit.shield_max - ms.unit.shield)
			_log_change(ms.unit.display_name, Templates.say("log.shield_gain", {"n": gained}), name)
		"heat_dump":
			var dumped := ms.heat
			ms.heat = 0
			_log_change(ms.unit.display_name, Templates.say("log.heat_loss", {"n": dumped}), name)
			_rage_cooled(ms)   # a raging machine at no heat reboots, however it got there (the Nemesis's Rage)
		"team_cleanse":
			for who in power_team():
				var gone := Effects.cleanse(who.unit)
				if not gone.is_empty():
					log.append(Templates.say("log.cleanses", {"name": name, "target": who.unit.display_name, "list": ", ".join(gone)}))
		"barrier_ward", "primers":
			_power_grants(ms, power_grants(p), name)
		"team_regen", "team_cooling":
			for who in power_team():
				_power_grants(who, power_grants(p), name)
		"phase":
			# Phased lands as the round ends (Ryan, 15 November: "all sources of Phased should say "at
			# the end of this round, grant Phased""): the wait for it now, or Phased at once under the
			# Phased trial's switch, as a buff's grant has it.
			if phase_at_once:
				_phase_at_once(ms, "power")
			elif Effects.grant_buff(ms.unit, "phasing", 1, "power", round) != null:
				log.append(Templates.say("log.phasing", {"target": ms.unit.display_name, "status": str(Effects.status_name("phasing")), "phased": str(Effects.status_name("phased"))}))
		"expose", "pin_sear":
			_power_marks_on(choice as Foe, power_marks(p), name)
		"lure":
			var foe := choice as Foe
			var was = foe.target
			foe.target = ms   # its move now falls on the Frame, as a Lure's pick does
			log.append(Templates.say("log.power_lures", {"name": foe.display_name, "target": ms.unit.display_name, "power": name}))
			if was != ms:
				_drawn_onto(ms)
		"rank_flip":
			_flip_ranks(name)
	p["ready"] = round + maxi(0, int(p.get("cooldown", 0))) + 1
	if rng.state != before:
		_mark_roll()   # a draw: the undo's floor
	elif not snap.is_empty():
		history.append(snap)
	return true


## The columns a rank flip may trade (Feint): every column holding something to move, a Sprite, a
## twin slot's pair or a corpse, but one a massive Sprite fills (both its slots are its own) and one
## holding a Sprite Aloft, which no power reaches, the Sprite in its column staying with it.
func _flippable_columns() -> Array:
	var out: Array = []
	for col in range(columns):
		var standing := slot_foes(0, col) + slot_foes(1, col)
		if standing.is_empty() and not corpses.has(Vector2i(0, col)) and not corpses.has(Vector2i(1, col)):
			continue
		if standing.any(func(f: Foe) -> bool: return f.is_massive() or Effects.has(f, "aloft")):
			continue
		out.append(col)
	return out


## The Sprites' front and back ranks trade places for the Frames' turn (Feint): each column with
## something to move trades its two slots (_trade_column), and the columns are kept to trade back
## as the turn ends (trade_ranks_back). A Sprite keeps its pick and its move, as a swap's does; a
## light stays over its slot, whatever stands in it then. A column an Aloft Sprite holds stays,
## the log saying so.
func _flip_ranks(name: String) -> void:
	for f in field_foes():
		if Effects.has(f, "aloft"):
			log.append(Templates.say("log.flip_aloft", {"name": f.display_name, "status": str(Effects.status_name("aloft"))}))
	flipped_columns = _flippable_columns()
	for col in flipped_columns:
		_trade_column(int(col))
	log.append(Templates.say("log.power_flips", {"power": name}))
	_refresh_kin()
	_refresh_guards()


## The ranks a flip traded trade back as the Frames' turn ends, before the Sprites act (Feint):
## each column it traded trades again, whatever its slots hold now, so a Sprite killed leaves its
## slot empty and a corpse laid since goes with its slot. True when a flip stood. END TURN's
## (_end_player_turn), and the screen's just before it, so the field is drawn as the Sprites will
## act from it.
func trade_ranks_back() -> bool:
	if flipped_columns.is_empty():
		return false
	for col in flipped_columns:
		_trade_column(int(col))
	flipped_columns = []
	log.append(Templates.say("log.power_flips_back", {"power": _power_name("rank_flip")}))
	_refresh_kin()
	_refresh_guards()
	return true


## What a power grants a Frame (Safeguard's Barrier and Ward, Special Munitions' primers, a regen's
## or a cooling's stacks), each status on its own clock as any grant: a Regenerating (a machine's,
## in Shield: Effects.regenerating_mech) or a Coolant fading a stack a turn, anything else by its
## own definition (Effects.grant_buff). Told in one line with the power as its cause.
func _power_grants(who: MechState, grants: Dictionary, name: String) -> void:
	var bits: Array[String] = []
	for sid in grants:
		var n := int(grants[sid])
		if n <= 0 or not Effects.STATUS.has(sid):
			continue
		var m: Effects.Modifier = null
		if sid == "regenerating" or sid == "coolant":
			var def: Dictionary = Effects.regenerating_mech() if sid == "regenerating" else Effects.STATUS[sid]
			m = Effects.stack(who.unit, def, Effects.status_scope(def), "power", n)
		else:
			m = Effects.grant_buff(who.unit, sid, n, "power", round)
		if m == null:
			continue
		var status := str(Effects.status_name(sid))
		bits.append(status if Effects.counts_once(sid) else Templates.say("log.gain_part", {"n": n, "status": status}))
	if not bits.is_empty():
		log.append(Templates.say("log.power_gains", {"target": who.unit.display_name, "list": ", ".join(bits), "power": name}))


## What a power lays on a Sprite (Paint Target's Exposed, Pin Down's Pinned and Seared): each mark
## through _lay, the one path every mark takes (a Ward turns away what it turns), at its count,
## told in one line with the power as its cause and counted as any lay's (_close_lays: the
## Paradox's count, what a Ward turned).
func _power_marks_on(foe: Foe, marks: Dictionary, name: String) -> void:
	var lays := Lays.new()
	lays.exact = true   # content's count, a timer's too
	for sid in marks:
		_lay(foe, str(sid), int(marks[sid]), lays)
	var got: Dictionary = lays.gained.get(foe, {})
	var bits: Array[String] = []
	for sid in got:
		var status := str(Effects.status_name(sid))
		bits.append(status if Effects.counts_once(sid) else Templates.say("log.gain_part", {"n": int(got[sid]), "status": status}))
	if not bits.is_empty():
		log.append(Templates.say("log.power_gains", {"target": foe.display_name, "list": ", ".join(bits), "power": name}))
	_close_lays(lays)


## Whether die `mech_index` may be spent on `target` now (a Foe for a weapon or a debuff, a MechState or
## null for a buff): the checks `assign` makes before it acts, changing nothing. The
## screen asks it while a die is dragged, for the hover over a valid target.
func can_assign(mech_index: int, target) -> bool:
	if state != State.ASSIGN or mech_index < 0 or mech_index >= mechs.size():
		return false
	var ms := mechs[mech_index]
	if not ms.alive() or ms.assigned or ms.face() == null:
		return false
	var raw := spend_face(ms)
	return _may_land(ms, raw, entry_in_use(ms, raw), target)


## Where entry `f` (as used; `raw` as printed) may land now: the slots the lights may aim at, a
## Sprite's or an empty one (light_aims, the Giant Sloth's); the foes its machine may spend any
## other weapon or debuff on (targets_for_face); the machines a buff may go to, its own among them
## where its chip allows (machine_targets_for; an Integrated shield or vent, which the engine still
## runs for the two pieces that are one, lands as a buff does); nowhere for a blank. The one list
## of a spend's legality, asked whether it holds the target in hand (_may_land) and whether it
## holds any (can_spend).
func landing_targets(ms: MechState, raw: Face, f: Face) -> Array:
	if f.lights:
		return light_aims()
	if f.is_attack():
		return targets_for_face(ms, raw)
	if f.on_machines():
		return machine_targets_for(ms, f)
	return []


## Whether entry `f` may land on `target` now (landing_targets): a slot for the lights, a foe for
## any other weapon or debuff; a machine for a buff, itself when none is named. The one check,
## asked by can_assign for the screen's drag and by the use's commit before it acts.
func _may_land(ms: MechState, raw: Face, f: Face, target) -> bool:
	if f.is_attack() and not (target is Vector2i if f.lights else target is Foe):
		return false
	if f.on_machines() and not target is MechState:
		target = ms
	return landing_targets(ms, raw, f).has(target)


## The spot machine `i` stands in across the floor (Ryan, 29 October): a squad of one or two in
## the middle spots, the outer ones left empty, a squad of three from the left; a wrecked machine
## keeps its spot. The screen draws the squad by it, and a machine faces the foes' column of its
## spot (Ryan, 11 November: "The machines are lined up, very clearly, in four columns with gaps
## for missing ones").
func mech_spot(i: int) -> int:
	return i + floori((maxi(SQUAD_SPOTS, mechs.size()) - mechs.size()) * 0.5)


## The foes' column a machine faces: its spot's, within the formation's width.
func mech_column(ms: MechState) -> int:
	return clampi(mech_spot(mechs.find(ms)), 0, columns - 1)


## The foe in front of a machine (the Photosphere Lance's; Ryan, 11 November: "The enemy directly
## in front of them gets the debuff, or if none in either rank in front, the closest column that
## does, searching left-right-left-right"): its column's front rank, then its back; else the next
## column left, then right, then two left, two right. Null with no foe standing. `by` is the
## machine whose entry asks: a Phased foe it cannot reach is passed over as if it stood nowhere
## (reaches), and the search goes on, so the lay lands on the next foe and is never lost (his to
## keep, Ryan, 27 November, of this reading, the eighth of that day's list: "Keep 8 as built");
## unsaid, as a machine that is not Phased reads it.
func foe_in_front(ms: MechState, by = null) -> Foe:
	var c := mech_column(ms)
	var order: Array[int] = [c]
	for d in range(1, columns):
		order.append(c - d)
		order.append(c + d)
	for col in order:
		if col < 0 or col >= columns:
			continue
		for rank in [0, 1]:
			var foe := foe_at(rank, col)
			if foe != null and foe.alive() and reaches(by, foe):
				return foe
	return null


## What an entry lays on the foe in front of the machine it lands on (the Photosphere Lance's
## Sapped beside its Empowered), deepened by the spender's passives as any stack it lays. The
## spender lays it, so it lands on the foe in front that the spender reaches.
func _lay_in_front(ms: MechState, who: MechState, f: Face) -> void:
	if f.front_status.is_empty() or who == null:
		return
	var foe := foe_in_front(who, ms)
	if foe == null:
		return
	var lays := Lays.new()
	lays.through_ward = f.ignores_ward
	var n := _stacks_from(ms, f.front_status, f.front_stacks)
	if _lay(foe, f.front_status, n, lays) > 0:
		log.append(Templates.say("log.gains_in_front", {"target": foe.display_name, "n": n, "status": str(Effects.status_name(f.front_status)), "who": who.unit.display_name}))
	_close_lays(lays)


## Whether die `mech_index` has anywhere to be spent now: alive and unspent, an entry that is no
## blank (a dark one is), and a target it may land on (landing_targets: a foe in reach, a machine
## its chip allows). The screen's END TURN pulses once no die has (25 October).
func can_spend(mech_index: int) -> bool:
	if state != State.ASSIGN or mech_index < 0 or mech_index >= mechs.size():
		return false
	var ms := mechs[mech_index]
	if not ms.alive() or ms.assigned or ms.face() == null or ms.face().kind == Face.Kind.BLANK:
		return false
	var raw := spend_face(ms)
	return not landing_targets(ms, raw, entry_in_use(ms, raw)).is_empty()


## A locked piece of the Swallowtail's goes out in its charged form whenever a muster pays for it
## and it has somewhere to land (charge_lands), the muster spent with it.
## Spend a mech's face. `target` is a Foe for attacks, a MechState (or null for self) for
## shield and vent. Returns false if the assignment is not legal. The undo's snapshot is taken
## before it; a spend that draws from the stream (Rapid's reroll, a roll again) is the undo's
## floor instead.
func assign(mech_index: int, target = null, second = null) -> bool:
	if state != State.ASSIGN:
		return false
	var snap := SaveGame.snapshot_skirmish(self) if keeps_undo and not previewing else {}
	var before := rng.state
	if not _assign(mech_index, target, second):
		return false
	if rng.state != before:
		_mark_roll()
	elif not snap.is_empty():
		history.append(snap)
	return true


## A use, from the die dropped on its target to its die's turn after, in the text standard's events
## (rule 31): Commit, the target chosen and the use's price paid before any hit; its effect, the hits
## of one aimed at a foe and what each brings; Resolve, every hit done, what the use lays and what it
## spends; then the die, its cooldown, Rapid's or Instant's roll and the Relay's turn. Each phase is
## its own function below, reading this record.
class Use:
	var index: int = -1          # the machine's place in the squad
	var ms: MechState
	var at: int = -1             # the die entry used: the last used component once it resolves (Spitter I's carry)
	var printed: Face            # the entry as printed, the form its Charges pick, or its charged form where a muster pays for it
	var entry: Face              # the entry as used over its target (Skirmish.entry_in_use)
	var target = null            # a Sprite, a Frame, or nothing
	var second = null            # a Swap's second target
	var shape: int = 0           # its shot's shape by the rank aimed at (Stalker I's), read before a hit can fell or move its target
	var once: Array = []         # the once-a-turn rules it takes, read before it lays anything
	var turn: Array[int] = []    # where a one-of-each die may turn once it is out (the Swift's), read before the use
	var spent_kind: int = 0      # the kind the Relay sends onto cooldown: 1 the weapons, 2 the equipment, 0 none
	var charged := false         # Charges pay for its form: a muster's for a charged form (the Swallowtail's), its store's for a level (the Giant Sloth's)
	var price: int = 0           # the Charges that form costs
	var killed: int = 0          # the Sprites its hits killed, arcs and spills included (a kill trigger)
	var wrecked := false         # its own price wrecked its machine: it acts no further
	var base_times := 1.0        # the multiply its Commit laid on the number of its every blow (the Cassowary's double at 6 Spun Up)


func _assign(mech_index: int, target = null, second = null) -> bool:
	if state != State.ASSIGN:
		return false
	last_acts.clear()
	spend_blows.clear()
	spend_steps.clear()
	_blow_event = []
	_turned_by_use = 0
	var held := _juggernauts()   # who holds Juggernaut as the use begins, so its Resolve can tell who gained it
	_using = true
	var use := _commit(mech_index, target, second)
	if use == null:
		_using = false
		spend_steps.clear()
		return false
	if use.wrecked:
		_using = false
		use.ms.assigned = true
		_check_outcome()
		return true
	_take_effect(use)
	_resolve(use)
	_juggernauts_gained(held)
	_after_use(use)
	_using = false
	return true


## A machine's gauges as a spend's step reads them (spend_steps): [shield, hull, heat].
static func _gauges(ms: MechState) -> Array:
	return [ms.unit.shield, ms.unit.hull, ms.heat]


## One step of a spend on its own machine on record (spend_steps), the gauges `before` it and as it
## leaves them; it broke the shield where it took a standing one to nothing.
func _spend_step(ms: MechState, kind: String, n: int, before: Array, cause: String = "", broke: bool = false) -> void:
	broke = broke or (int(before[0]) > 0 and ms.unit.shield <= 0)
	spend_steps.append({"mech": mechs.find(ms), "kind": kind, "cause": cause, "n": n, "before": before, "after": _gauges(ms), "broke": broke})


## Who holds Juggernaut now (the Wild Boar's ability: a Barrier or Armoured standing on it), by squad
## place.
func _juggernauts() -> Array:
	return mechs.map(func(ms) -> bool: return Effects.juggernaut(ms.unit))


## Juggernaut gained by a use (Ryan, 3 December: "While the Boar has Barrier or Armoured, it has
## Juggernaut"), its own Plow's Armoured or an ally's Barrier or Armoured landing on a machine that
## had neither as the use began: told, and what gaining it sets off (on_juggernaut: Unstoppable I's
## "When gained, Cleanse self"), at the use's Resolve, before its die rolls again. Only a use lays a
## Barrier or Armoured on a Frame, so a use is where it is gained; one carried through a turn's start
## was never lost (Unbreakable I), so nothing is gained there.
func _juggernauts_gained(held: Array) -> void:
	for i in range(mechs.size()):
		var ms := mechs[i]
		if i < held.size() and not bool(held[i]) and ms.alive() and Effects.juggernaut(ms.unit):
			log.append(Templates.say("log.gains_one", {"target": ms.unit.display_name, "status": str(Effects.status_name("juggernaut"))}))
			_fired(ms, Effects.fire(ms.unit, "on_juggernaut"), Templates.say("log.on_juggernaut", {"status": str(Effects.status_name("juggernaut"))}))


## Commit (rule 31: "the target is chosen, before any hit"): the entry read over its target, the
## target checked against it, and its price paid, its shield cost, a corrupted entry's bite, a
## volatile one's hull and a muster's charges. Null where the use may not be made.
func _commit(mech_index: int, target, second) -> Use:
	var ms := mechs[mech_index]
	if not ms.alive() or ms.assigned:
		return null
	var f := ms.face()
	if f == null:
		return null
	var use := Use.new()
	use.index = mech_index
	use.ms = ms
	use.at = ms.face_index
	use.target = target
	use.second = second
	var store := charge_store(ms, f)   # the store its Charges come from: a piece's levels' (Power), a muster's
	if not f.levels.is_empty():
		use.price = charges_held(ms, f)   # every Charge it holds, the form theirs (the Giant Sloth's gun)
		use.charged = use.price > 0
	else:
		use.price = f.charge_price()
		use.charged = charge_lands(ms)
	var raw := spend_face(ms)   # the entry as used: the form its Charges pick, its charged form when a muster pays for it
	use.printed = raw
	f = raw
	use.turn = turn_entries(ms, f)
	use.spent_kind = _turn_kind(ms, f) if Effects.one_of_each(ms.unit) and not f.acts_again() else 0
	f = entry_in_use(ms, raw, null if raw.lights else target)   # the entry as this machine's passives make it, over the foe it is aimed at (the lights aim at a slot, no foe), with what its last use carries
	use.entry = f
	use.shape = shot_shape(f, target)
	use.once = Effects.once_taken(ms.unit, f, target if target is Foe else null)
	var charged := use.charged
	var price := use.price
	# Where it may land (_may_land, can_assign's check too); a blank is spent on nothing, so the
	# die greys and the turn goes on (can_spend says it has nowhere to go).
	if f.kind != Face.Kind.BLANK and not _may_land(ms, raw, f, target):
		return null
	# A Swap takes its second target with it (Ryan, 21 October: drag to the first, drop, then
	# tap the second): another foe or an empty slot, never a massive foe.
	if f.swaps and not swap_targets(target, swap_carries(ms), ms).has(second):
		return null
	# A shield cost (Ryan, 26 October: "if you don't have the shield, the face cannot be played,
	# and overshield does cheat it out at the cost of using two actions for one effect"): taken
	# first, from the shield as it stands; short of it the entry is locked
	# (cannot_pay) and never reaches here.
	var toll := f.shield_cost
	if toll > 0:
		if ms.unit.shield < toll:
			return null
		var paying := _gauges(ms)
		ms.unit.shield -= toll
		_note_break(ms)   # a cost may take its own machine's last point ("you can break yourself")
		log.append(Templates.say("log.use_cost", {"name": ms.unit.display_name, "component": entry_word(ms.unit, f), "result": Templates.say("log.shield_loss", {"n": toll})}))
		_spend_step(ms, "toll", toll, paying)
	# A corrupted entry bites its owner as it is spent (shield first, no armour: the rot is
	# inside the machine), before the component does its work. A machine it finishes acts
	# no further.
	var bite := pending_bite(ms)
	if bite > 0:
		var bitten := _gauges(ms)
		var b := _bite(ms.unit.shield, ms.unit.hull, bite)
		_log_change(ms.unit.display_name, said_losses(ms.unit.shield - int(b["shield"]), ms.unit.hull - int(b["hull"])), str(Effects.status_name("corrupted")))
		var hull_lost: bool = int(b["hull"]) < ms.unit.hull
		ms.unit.shield = b["shield"]
		ms.unit.hull = b["hull"]
		_note_break(ms)
		_spend_step(ms, "bite", bite, bitten, "corrupted")
		if hull_lost:
			_hull_damaged(ms)
		if not ms.alive():
			log.append(Templates.say("log.wrecked_by", {"name": ms.unit.display_name, "cause": str(Effects.status_name("corrupted"))}))
			use.wrecked = true
			return use
	# A volatile component bites too, hull outright: shield and armour never see it (the
	# Arsenal's keyword, 28 September). It fires whatever the component is, so a volatile
	# shield costs hull to raise. A machine it finishes acts no further.
	var volatile := pending_volatile(ms)
	if volatile > 0:
		var costing := _gauges(ms)
		ms.unit.hull -= volatile
		# What takes it, by name: the keyword printed on the entry, else the passive that charges every
		# spend (the Tithe Coupling's).
		var cause := ContentDB.load_default().term_name("volatile") if f.volatile > 0 else Effects.source_name(ms.unit, "static", "hull_per_spend")
		if f.volatile > 0:
			log.append(Templates.say("log.use_cost", {"name": ms.unit.display_name, "component": entry_word(ms.unit, f), "result": Templates.say("log.hull_loss", {"n": volatile})}))
		else:
			_log_change(ms.unit.display_name, Templates.say("log.hull_loss", {"n": volatile}), cause)
		_spend_step(ms, "volatile", volatile, costing, cause)
		_hull_damaged(ms)
		if not ms.alive():
			log.append(Templates.say("log.wrecked_by", {"name": ms.unit.display_name, "cause": cause}))
			use.wrecked = true
			return use
	if charged:
		# The Charges spent: a muster's for a charged form (the Swallowtail's), every Charge for a form
		# its levels pick (the Giant Sloth's gun), the points toward the next one kept. The log
		# counts each store in its own unit: a muster a Muster, Power its points.
		var points := price * int(store[1])
		Effects.spend_stacks(ms.unit, str(store[0]), points)
		log.append(Templates.say("log.use_cost", {"name": ms.unit.display_name, "component": entry_word(ms.unit, f), "result": Templates.say("log.status_loss", {"n": price if str(store[0]) == "muster" else points, "status": str(Effects.status_name(str(store[0])))})}))
	# The Commit double (the Cassowary's Syntropy Cylinder, Ryan, 18 December: "Weapons Gain: Commit: If
	# Spun Up is 6, double base damage before modifiers. Then, remove all Spun Up"): a weapon committed
	# while the store holds its most doubles the number of its every blow (_base_now), and the store
	# empties whole now. The entry in use was read before it empties, so a rule its fullness grants the
	# use (Deadeye I's Ignore Armour and Barrier, commit_full) rides every blow of it.
	if f.is_weapon() and Effects.commit_full(ms.unit):
		var double := Effects.commit_double(ms.unit)
		use.base_times = float(double["times"])
		var spent := Effects.stacks_of(ms.unit, str(double["status"]))
		Effects.remove(ms.unit, str(double["status"]))
		log.append(Templates.say("log.use_cost", {"name": ms.unit.display_name, "component": entry_word(ms.unit, f), "result": Templates.say("log.status_loss", {"n": spent, "status": str(Effects.status_name(str(double["status"])))})}))
	return use


## The Charges a machine banks toward its pieces' forms as its gauge shows them (the Swallowtail's
## Muster; the Giant Sloth's Power, Ryan, 29 November: "two separate segments on its resource bar"):
## [points held, points at its cap, points a Charge], a notch a Charge; empty for a machine that banks
## none.
static func charge_gauge(ms: MechState) -> Array:
	var rule := Effects.muster_rule(ms.unit)
	if not rule.is_empty():
		var per := maxi(1, int(rule.get("value", 30)))
		return [Effects.stacks_of(ms.unit, "muster"), per * maxi(1, int(rule.get("cap", 3))), per]
	for id in Effects.STATUS.keys():
		var step := int(Effects.STATUS[id].get("step", 0))
		if step > 0 and (Effects.STATUS[id].get("tags", []) as Array).has("store"):
			var cap := Effects.store_cap(ms.unit, str(id))
			if cap > 0:
				return [Effects.stacks_of(ms.unit, str(id)), cap, step]
	return []


## The store a piece's Charges come from and the points a Charge is: its levels' store and its step
## (the Giant Sloth's Power), else the machine's Muster at its rule's points (the
## Swallowtail's).
static func charge_store(ms: MechState, f: Face) -> Array:
	if f != null and not f.levels.is_empty():
		return [f.level_store, maxi(1, int(Effects.STATUS.get(f.level_store, {}).get("step", 1)))]
	return ["muster", maxi(1, int(Effects.muster_rule(ms.unit).get("value", 30)))]


## The use's effect: a shield's, a vent's or a buff's on the machines it lands on, or the hits of one
## aimed at a foe (_spend_at: On Hit, When Hit and After Hit as each lands, the riders gathered for
## Resolve). The spend's order (Ryan, 7 November): its hits, their riders, the death check, the
## spend's end, then what its kills bring back, so the returns wait until Resolve.
func _take_effect(use: Use) -> void:
	var ms := use.ms
	var f := use.entry
	var target = use.target
	var second = use.second
	var mech_index := use.index
	if f.is_equipment():
		_feed_rage(ms, f)   # a Buff or Debuff feeds every raging foe on the field, before it acts, so a Purge clears its own feed (3 November; equipment alone since 1 December)
	_holding_returns = true
	_killer = ms
	match f.kind:
		Face.Kind.BLANK:
			pass
		Face.Kind.SHIELD:
			var who: MechState = target if target is MechState else ms
			# A team shield reaches every ally (the Swallowtail's Mooring Screens, 21 October).
			var whom: Array[MechState] = []
			if f.reaches_all:
				whom = reached_machines(ms, f)
			else:
				whom.append(who)
			for w in whom:
				var amount := shield_amount(ms, f, w)   # sized at the spend, on the heat its cooling leaves
				# The Sutler's Hoist: its cooling first, then the shield; charged, the heat to
				# nothing and the shield to its maximum.
				if f.cools_all or f.vents > 0:
					var cooled := w.heat if f.cools_all else mini(w.heat, f.vents)
					w.heat -= cooled
					log.append(Templates.say("log.cools", {"by": ms.unit.display_name, "target": w.unit.display_name, "n": cooled}))
				_gain_shield(w, amount)
				log.append(Templates.say("log.shields", {"by": ms.unit.display_name, "target": w.unit.display_name, "n": amount}))
				if w != ms:
					_shield_granted(ms, w, amount)
				_cleanse_with(ms, w, f)
		Face.Kind.VENT:
			var who: MechState = target if target is MechState else ms
			who.heat = maxi(0, who.heat - f.power)
			log.append(Templates.say("log.vents", {"by": ms.unit.display_name, "target": who.unit.display_name, "n": f.power}))
			_cleanse_with(ms, who, f)
		Face.Kind.BUFF:
			# Equipment that grants a status for the round (or more): the pipeline reads it
			# like any modifier, and end_round lets it go.
			var who: MechState = target if target is MechState else ms
			var landed: Array[MechState] = [who]   # whom it lands on, read before it does: the allies a pull reads
			if f.reaches_all:
				landed = reached_machines(ms, f)
			if f.act_again:
				# The Reveille Horn's charged form (the gun platform's engine): the ally's spent die
				# rolls again by the reroll rule, never onto the entry it spent (Ryan, 8 November:
				# "It's a roll, it should follow roll rules, like everything that rolls"), and it acts
				# again.
				_act_again(who)
				log.append(Templates.say("log.rallies", {"by": ms.unit.display_name, "target": who.unit.display_name}))
			elif f.turns_die:
				# The Changeover (the Clydesdale's; Ryan, 2 December: "Instant. Resolve: Swap
				# Carriages."): its die swaps to its other Carriage, which stays active from fight to
				# fight; Instant's roll lands among it after the use, never on the Changeover itself.
				_swap_carriages(ms)
			elif f.team_rerolls > 0 and not (f.action_price > 0 and who != ms):
				# A reroll for the team (the Reveille Horn, the Immelmann Booster's own use; Ryan, 15
				# November, in the place of the Rallied buff: "This doesn't need to be a temporary buff
				# or a keyword"; "allow it" past the round's two): given at once, no status and no chip.
				rerolls_left += f.team_rerolls
				log.append(Templates.say("log.team_rerolls", {"name": ms.unit.display_name, "n": f.team_rerolls}))
			elif f.action_price > 0 and who != ms:
				# The Immelmann Booster's ally use (the Giant Petrel's, Ryan's go of 21 October; built
				# 30 October): on an ally whose die is spent, the team's rerolls pay its price, banked
				# or fresh, and the ally's die rolls again by Rapid's path, never onto the entry it
				# showed, and it acts again. The Booster's own Rapid gives the Petrel its turn back too,
				# so no turn is traded for the ally's.
				rerolls_left -= f.action_price
				_act_again(who)
				log.append(Templates.say("log.pays_rerolls", {"name": ms.unit.display_name, "n": f.action_price, "target": who.unit.display_name}))
			else:
				var until := round + f.buff_rounds - 1
				var src := "buff:" + f.component if not f.component.is_empty() else "buff"
				# A grant reaching every ally (the Mooring Screens' Phased, on those yet to act).
				var whom: Array[MechState] = []
				if f.reaches_all:
					whom = reached_machines(ms, f)
				else:
					whom.append(who)
				# A buff that spends a count of its machine's for its stacks (the Quintessence Tap, Ryan,
				# 12 November: "Consume up to 5 souls, granting 1 Empowered per soul"): as many as it
				# holds, up to its most, taken as it is spent, a stack granted a one.
				var grants := f.buff_stacks
				var pumped := {}   # the Heatsink's split: each Frame's stacks, by the heat it took (_pass_heat_all)
				if not f.spends.is_empty():
					grants = Effects.spend_stacks(ms.unit, f.spends, f.spends_up_to)
					var spent_name := str(Effects.status_name(f.spends))
					log.append(Templates.say("log.consumes", {"name": ms.unit.display_name, "n": grants, "status": spent_name, "left": Effects.stacks_of(ms.unit, f.spends)}))
				elif f.passes_heat and f.reaches_all:
					pumped = _pass_heat_all(ms, whom, f)
				elif f.passes_heat:
					grants = _pass_heat(ms, who, f)
				for w in whom:
					if f.buff_status == "phased" and phase_at_once:
						_phase_at_once(w, src)
						_lay_in_front(ms, w, f)
						continue
					if f.buff_status == "phased":
						# Phased is granted as the round ends (Ryan, 15 November: "all sources of
						# Phased should say "at the end of this round, grant Phased""): what lands
						# now is the wait for it, on a machine that has acted or not. On one Phased
						# already it carries its Phased through the round after, and only its own
						# entry or a Phased ally's lays it there: no other reaches it (`whom`).
						if Effects.grant_buff(w.unit, "phasing", 1, src, round) != null:
							log.append(Templates.say("log.phasing", {"target": w.unit.display_name, "status": str(Effects.status_name("phasing")), "phased": str(Effects.status_name("phased"))}))
						_lay_in_front(ms, w, f)
						continue
					var stacks := _stacks_from(ms, f.buff_status, int(pumped.get(w, 0)) if f.passes_heat and f.reaches_all else grants)
					if stacks <= 0:
						continue   # a dump of too little heat for a stack grants nothing
					var m := Effects.grant_buff(w.unit, f.buff_status, stacks, src, until)
					if m == null:
						continue
					log.append(Templates.say("log.gains", {"target": w.unit.display_name, "n": stacks, "status": m.name}) if f.buff_rounds == 1 else Templates.say("log.gains_rounds", {"target": w.unit.display_name, "n": stacks, "status": m.name, "rounds": f.buff_rounds}))
					_lay_in_front(ms, w, f)
					# The Reheat Uplink's roll (the Giant Petrel's, Ryan's go of 21 October; built 30
					# October): the die of the machine it lands on rolls again, never onto the entry
					# showing; a spent die rolls nothing.
					if f.rolls_target and w.alive() and not w.assigned:
						_roll_again(w)
						log.append(Templates.say("log.rolls_again", {"name": w.unit.display_name}))
			_cleanse_with(ms, who, f)
			# The Puffin's pull: equipment spent on an ally takes some of its heat onto the spender,
			# once for each ally it lands on; the piece that passes heat pulls none, its heat going the
			# other way.
			if not f.passes_heat and ms.alive():
				for w in landed:
					if w != ms and w.alive():
						_pull_heat(ms, w)
			# The Retrocausal Shroud (the Baboon's, Ryan, 11 November: "Cleanse an ally. Disrupt all
			# enemies targeting it"; "Targeting all means targeting the ally"): every foe showing intent
			# on the machine, its pick or a move at every machine (a blow, a scream), takes Disrupt, the
			# keyword's effect.
			# The spender lands it, so a Phased foe aiming at the machine is turned by a Phased
			# spender alone (reaches).
			if f.disrupts_attackers:
				var aiming: Array = acting_on(who).filter(func(foe: Foe) -> bool: return reaches(ms, foe))
				if aiming.is_empty():
					log.append(Templates.say("log.disrupt_none", {"by": ms.unit.display_name, "target": who.unit.display_name}))
				else:
					log.append(Templates.say("log.disrupt_guard", {"by": ms.unit.display_name, "target": who.unit.display_name}))
					_disrupt(aiming)
			# What the buff lays on its own spender beside its grant (the Aile Assaulter's Empowered,
			# Ryan, 19 November: "Gain 1 Empowered"), once it has landed.
			if not f.self_statuses.is_empty() and ms.alive():
				_self_grants(ms, f, 0)
		Face.Kind.ATTACK:
			var kills_before := team_kills   # the use's kills are counted at its death check (is_kill)
			if f.lights:
				_lay_lights(use)   # its hits wait for the round's end (_burst_lights)
			elif target != null:
				# A Mine laid, the gather, the detonation and the Swap land in the rider phase,
				# before the death check, on a target the hit felled too (_spend_at).
				_base_now = use.base_times
				_spend_at(mech_index, ms, f, target, second)
				_base_now = 1.0
			use.killed = team_kills - kills_before


## Resolve (rule 31: "every hit done"): what its target's fall gives a weapon's use (Rapid, a store
## filled), what a weapon or debuff's use spends and earns once its hits are done (the primers, its
## kills, what it lays on itself, what waits on the next weapon, the offhand's turn), what its kills
## bring back, then what every use does as it ends: a hold on the field, the brace, its own fire, the
## once-a-turn marks, a form's shift, every use's own Resolve (on_use), Stalker I's switch and the last
## used component, the spends counted, a reboot its piece or its rage brings.
func _resolve(use: Use) -> void:
	_rapid_by_lure(use)
	_rapid_by_kill(use)
	_fill_by_kill(use)
	var ms := use.ms
	var f := use.entry
	var raw := use.printed
	var target = use.target
	var killed := use.killed
	var once := use.once
	var shape := use.shape
	var used_index := use.at
	if f.kind == Face.Kind.ATTACK and not f.lights:
		_attack_resolve(ms, f, target, killed)   # the lights' hits and their Resolve wait for the round's end (_burst_lights)
	_holding_returns = false
	_killer = null
	_release_returns()   # the spend is done with the field: what its kills bring back stands now
	if f.on_machines():
		_machine_spend_after(ms, f, target)
	# A hold on the whole field (the Quintessence Tap's, Ryan, 12 November: "No Empowered decays this
	# round. And I mean none, not ally or enemy"): the spender gains the buff that holds the status
	# the entry names (Essence Flare, its own since 15 November: "an Ammit specific buff ... even
	# though it affects the whole battlefield"), until the round's end. While a live machine
	# carries it, no unit's stacks of that status run down this round (field_holds).
	if not f.holds_all.is_empty() and Effects.ROUND_HOLDERS.has(f.holds_all):
		var flare: Dictionary = Effects.STATUS[str(Effects.ROUND_HOLDERS[f.holds_all])]
		Effects.grant_for_rounds(ms.unit, flare, "self", round)
		log.append(Templates.say("log.holds_all", {"name": ms.unit.display_name, "status": Effects.status_name(str(Effects.ROUND_HOLDERS[f.holds_all])), "held": Effects.status_name(f.holds_all)}))
	# The brace (Ryan, 12 October; the Breaching Plow's in place of the Glacis): spending the
	# entry Armours its owner until its side's next turn begins, so the plate stands behind the
	# charge through the enemy's turn and goes as the next round opens.
	if f.braces > 0 and ms.alive():
		var bm := Effects.grant_buff(ms.unit, "braced", f.braces, "brace:" + f.component, round)
		if bm != null:
			log.append(Templates.say("log.gains", {"target": ms.unit.display_name, "n": f.braces, "status": bm.name}))
	# The Stoker's fire on its own firer (the stock pass's landing, 22 October): spending it
	# sets its machine Ablating, the stacks it prints, after the blow. Since Ablate took Burn's
	# place (15 November) that is a point a stack off its own shield, then its hull, as its turn
	# ends, where it was heat: a price, and fuel for no machine. A cleanse lifts it.
	if f.self_ablate > 0 and ms.alive():
		Effects.stack(ms.unit, Effects.STATUS["ablating_mech"], Effects.SKIRMISH, "self:" + f.component, f.self_ablate)
		log.append(Templates.say("log.gains", {"target": ms.unit.display_name, "n": f.self_ablate, "status": str(Effects.status_name("ablating_mech"))}))
	Effects.mark_once(ms.unit, once)
	_shift_form(ms, f, target)
	if f.kind != Face.Kind.BLANK:
		var deals := f.is_attack() and f.power > 0
		var measure := "damaging_spends" if deals else "quiet_spends"
		sponsorship[measure] = int(sponsorship[measure]) + 1
	ms.assigned = true
	# Every use's Resolve (on_use), once its hits and riders are done, an effect scoped to a piece firing
	# for that piece's uses alone (the Cassowary's Quickdraw I, Ryan, 18 December: "Negentropy Spinner
	# Gains: Resolve: Gain 1 reroll", the team's).
	if f.kind != Face.Kind.BLANK and ms.alive():
		_fired(ms, Effects.fire(ms.unit, "on_use", 0, null, f), entry_word(ms.unit, f))
	# Stalker I's switch read against the last use, then this use is the last used component (the
	# Cottonmouth's branches, Ryan, 28 November): what Spitter I carries into the next.
	if f.kind != Face.Kind.BLANK:
		if ms.alive():
			_shape_switched(ms, shape)
		ms.last_used = ms.die.faces[used_index] if used_index >= 0 and used_index < ms.die.faces.size() else null
		ms.last_shape = shape
	if not (f.acts_again() and Effects.one_of_each(ms.unit)):
		ms.spends += 1   # on a one-of-each machine (the Swift's) a Rapid or Instant spend is none of its spends (Ryan, 18 November: "rapid does not consume any of the spends")
	# An entry that reboots its machine as its use ends (the Heliographic Death Ray's own rule, Ryan, 23
	# November: "The death ray does it's thing when used, then the Scorpion reboots"; read off the entry
	# as spent, so a form keeps it only where its own face prints it), or a raging machine its spend took
	# to no heat (the Nemesis's Rage: "Rage ends when the Nemesis' heat reaches zero, at which point it
	# immediately reboots, regardless of how it got there"): the reboot comes now, and nothing acts
	# again. A reboot piece brought up is spent either way, so the die shows what it spent.
	ms.ray_from = -1
	if f.reboots and ms.alive() and not ms.rebooting:
		_reboot_now(ms, Templates.say("log.reboot_fired", {"piece": _piece_name(ms, raw.component)}))
	for m in mechs:
		_rage_cooled(m)


## Warden II (the White Rhino's, Ryan, 16 December: "Weapons and Debuffs gain: Resolve: If any Sprite
## was Lured, this gains Rapid"): a weapon's or a debuff's use whose Lures turned a Sprite onto its
## machine (_turned_by_use: Lured is turned, his "Sure" of 16 December) is Rapid from its Resolve on, so
## its die rolls again for free and the entry goes dark for the round, as a printed Rapid's does
## (_after_use). A copy of the entry in use carries it (Face.printed kept), never the die's own entry;
## an entry Rapid already gains nothing.
func _rapid_by_lure(use: Use) -> void:
	var f := use.entry
	if _turned_by_use <= 0 or f == null or f.has(Face.Keyword.RAPID) or not use.ms.alive():
		return
	if not Effects.rapid_on_lure(use.ms.unit, f):
		return
	var c := f.duplicate_face()
	c.printed = f.printed if f.printed != null else f
	c.add_keyword(Face.Keyword.RAPID)
	use.entry = c
	log.append(Templates.say("log.gains_one", {"target": entry_word(use.ms.unit, f), "status": ContentDB.load_default().term_name("rapid")}))


## Quickdraw II (the Cassowary's, Ryan, 18 December: "Weapons Gain: Resolve: If the target Sprite was
## defeated, gain Rapid"): a weapon's use whose target fell is Rapid from its Resolve on, so its die rolls
## again at random and the entry goes dark for the round, as a printed Rapid's does (_after_use). The
## target alone counts (his: "It's not kill any sprite, it's kill the target that was targeted"). A copy
## of the entry in use carries it, never the die's own entry; an entry Rapid already gains nothing.
func _rapid_by_kill(use: Use) -> void:
	var f := use.entry
	if f == null or f.has(Face.Keyword.RAPID) or not use.ms.alive() or not _target_fell(use):
		return
	if not Effects.rapid_on_kill(use.ms.unit, f):
		return
	var c := f.duplicate_face()
	c.printed = f.printed if f.printed != null else f
	c.add_keyword(Face.Keyword.RAPID)
	use.entry = c
	log.append(Templates.say("log.gains_one", {"target": entry_word(use.ms.unit, f), "status": ContentDB.load_default().term_name("rapid")}))


## Deadeye II (the Cassowary's, Ryan, 18 December: "Weapons Gain: Resolve: If the target Sprite was
## defeated, fill Spun Up to maximum"): a weapon's use whose target fell fills the store to its most at
## its Resolve, its Commit having emptied it. The target alone counts, as Quickdraw II's.
func _fill_by_kill(use: Use) -> void:
	var ms := use.ms
	if use.entry == null or not ms.alive() or not _target_fell(use):
		return
	var id := Effects.fills_on_kill(ms.unit, use.entry)
	if id.is_empty():
		return
	var short := Effects.store_cap(ms.unit, id) - Effects.stacks_of(ms.unit, id)
	if short <= 0:
		return
	var def: Dictionary = Effects.STATUS[id]
	var m := Effects.stack(ms.unit, def, Effects.status_scope(def), "fill_on_kill", short)
	if m != null:
		log.append(Templates.say("log.gains", {"target": ms.unit.display_name, "n": short, "status": m.name}))


## Whether the Sprite a use was aimed at has fallen by its Resolve (the Cassowary's branches: "If the
## target Sprite was defeated"): a use aimed at a Frame, at a slot or at nothing has none.
static func _target_fell(use: Use) -> bool:
	return use.target is Foe and not (use.target as Foe).alive()


## A weapon's or a debuff's Resolve once its hits are done: the primers it spends, its kills and the
## reroll they bring, what it lays on its own machine, what a weapon's use takes (what waits on
## the next weapon) and the offhand's turn. The
## lights split it: the shot spends as it fires, and the burst's kills bring theirs as the round ends.
func _attack_resolve(ms: MechState, f: Face, target, killed: int) -> void:
	# The primers (Ryan, 2 November): a weapon fired spends a stack of Charged and of
	# Supercooled, which rode it as its keywords (Effects.effective_face); a salvo is one
	# fire, and equipment spends nothing.
	if f.is_weapon():
		_spend_primers(ms)
	_kills_bring(ms, f, killed)
	# What the spend lays on its own spender (the Storm Petrel's lure and its branches, 17
	# November: Hardened for each foe it reached, Charged): after the primers, so a weapon
	# that grants Charged never spends the stack it has just laid.
	if not f.self_statuses.is_empty() and target is Foe and ms.alive():
		_self_grants(ms, f, _reached_last)
	_spend_with_weapon(ms, f)
	# The offhand turns (the Macaque's, Ryan, 19 November: "It cycles after a spend"; the
	# spends that carry its rider, his answer that day): every weapon used takes its next form
	# up, a Rapid second spend riding the form after; equipment carries no form and turns none, so
	# a debuff keeps the form up (2 December: "I think weapon only. It also gives another option of
	# saving an offhand").
	if target != null and f.is_weapon() and ms.alive():
		_turn_offhand(ms)


## What a use's kills bring its machine (_after_kills: the muster, the round's kill, on_kill) and the
## team (the Spindrift Salvo's kill rider, the Giant Petrel's, Ryan's go of 21 October; built 30
## October: a spend that kills gives the team its rerolls this round, banked if unspent).
func _kills_bring(ms: MechState, f: Face, killed: int) -> void:
	_after_kills(ms, killed)
	if f.kill_rerolls > 0 and killed > 0:
		rerolls_left += f.kill_rerolls
		log.append(Templates.say("log.kill_rerolls", {"name": ms.unit.display_name, "n": f.kill_rerolls}))


## What a weapon's use takes from its machine, whatever it hit: what waits on the next weapon fired,
## every strike of its spend having had it (Ryan, 19 November: "Next weapon fired. Applies to the
## whole spend"): the Aile Booster's buffs and the Parry's return. The lights' shot takes them as it
## fires, carrying them to the burst (_lay_lights).
func _spend_with_weapon(ms: MechState, f: Face) -> void:
	if not f.is_weapon():
		return
	for id in ["aile_boost", "aile_blitz", "aile_assault", "parry", "max_overdrive"]:
		if Effects.remove(ms.unit, id):
			log.append(Templates.say("log.loses", {"name": ms.unit.display_name, "status": str(Effects.status_name(id))}))


## The die after the use: a cooldown or Rapid's own dark, Rapid's or Instant's roll and the machine
## acting again, or the Relay's turn of a one-of-each die; then the fight read, ended the moment it
## is decided.
func _after_use(use: Use) -> void:
	var ms := use.ms
	var f := use.entry
	var spent_kind := use.spent_kind
	var turn := use.turn
	# A cooldown (Ryan, 14 October; counted after the round of the spend since 12 November:
	# "change the count so 1 is how I intended"): the entry is dark for the rest of this round and
	# for the rounds it prints after it, shown on the die with the rounds left. Rapid's own
	# switch-off is the keyword's and never printed (Ryan, 12 November: "rapid gets its innate
	# cooldown zero back without the explicit display"): a Rapid entry, its own or the Swift's
	# gate's, is dark for the rest of the round. Instant's darkens nothing, its roll free to land
	# on it again.
	var cd := f.cooldown_rounds()
	if cd > 0 or f.has(Face.Keyword.RAPID):
		Effects.disable_entry(ms.unit, ms.face_index, "cooldown", round + cd)
	_lapse_lock(ms)   # a lock its own cooldown leaves nothing to keep lets go now
	# Rapid: the die rerolls for free (never the same entry; a copy of it may come up, so
	# stacked copies chain, each copy dark once spent), and the mech may act again. Instant (Ryan, 12
	# November: "reroll after use, can land on itself"): the die rolls again as the round opens, itself
	# included, so the same entry may show again and be spent again; its limit is what it costs and the
	# odds (a raging machine's Knuckles of Fury, its heat). A stepping die rolls so too (the Cassowary's,
	# Ryan, 18 December: "rapid or instant does a fully random roll. Every other type of roll or face
	# swap just steps in order"). A piece that swaps its die's Carriages never rolls itself (the Clydesdale's
	# Changeover, Ryan, 9 December: "Clydesdale switchover shouldn't be able to roll switchover"): its
	# Instant roll leaves it out, landing among the Carriage it swapped to, so only another roll (a
	# team reroll, the next round's, Workhorse II's turn back) brings it round to be used again. A
	# fight already won, or a machine its own spend wrecked, rolls nothing.
	if f.acts_again() and ms.alive() and not ms.rebooting and not field_foes().is_empty():
		_act_again(ms, f.has(Face.Keyword.INSTANT) and not f.turns_die, true)
		log.append(Templates.say("log.rolls_again", {"name": ms.unit.display_name}))
	# The first use each round that is neither Rapid nor Instant swaps the Carriages and gives the
	# machine its turn back (the Clydesdale's Workhorse II, Ryan, 2 December: "The first non-Rapid,
	# non-Instant component used each round gains: Resolve: Swap Carriages. The Clydesdale may act
	# again this turn"): the die rolls by the reroll rule on the Carriage it swapped to, as an act
	# again's does (the entry spent stowed with the other Carriage), once a round. A fight already won
	# swaps nothing.
	elif not f.acts_again() and f.kind != Face.Kind.BLANK and ms.alive() and not ms.rebooting and not field_foes().is_empty() \
			and Effects.folds_die(ms.unit) > 0 and not Effects.swap_and_act(ms.unit).is_empty():
		Effects.mark_once(ms.unit, Effects.swap_and_act(ms.unit))
		_swap_carriages(ms)
		_act_again(ms)
		log.append(Templates.say("log.rolls_again", {"name": ms.unit.display_name}))
	# Two things a round (the Swift's Quick-turn Avionics Relay, Ryan, 11 November; rewritten
	# on 18 November: "just to send the 'unlit' kinds onto cooldown. There's no special cases or
	# states then"): a spend of a weapon sends every weapon on its die onto cooldown for the rest
	# of the round, one of equipment its equipment, and while a lit entry of the other kind stands
	# its die flips to one and it acts again. A Rapid or Instant spend sends nothing but itself
	# (its own rule), so its kind stays lit (his ruling: "rapid does not consume any of the
	# spends"). A fight already won flips nothing.
	elif spent_kind != 0 and ms.alive() and not ms.rebooting:
		for at in range(ms.die.faces.size()):
			if _turn_kind(ms, ms.die.faces[at]) == spent_kind:
				Effects.disable_entry(ms.unit, at, "cooldown", round)
		if not turn.is_empty() and not field_foes().is_empty():
			var lit: Array[int] = []
			for at in turn:
				if not Effects.is_entry_disabled(ms.unit, at):
					lit.append(at)   # still lit once the spend is done
			if not lit.is_empty():
				_turn_die(ms, lit)
				log.append(Templates.say("log.quick_turn", {"name": ms.unit.display_name}))
	# The fight ends the moment it is decided (Ryan, 22 September): the last foe down, or
	# the last machine burnt out by its own heat, and nobody waits for End turn.
	_keep_ally_picks()   # a pick among the foes' own whose foe the spend felled draws again, and the stuns' freed read follows
	_check_outcome()


func end_round() -> int:
	assert(state == State.ASSIGN, "end_round called out of order")
	_end_player_turn()
	if outcome != Outcome.NONE:
		return outcome   # the burn wrecked the last machine: the enemy never acts
	_enemy_turn()
	if outcome != Outcome.NONE:
		return outcome   # decided in the enemy's turn: the fight ends there, no round's end after it
	_finish_round()
	# No reinforcement phase (Ryan, 6 November: "Cut"): a pack is what its grid holds, so a kill's
	# slot stays empty unless a split, a summon or a part regrowing in its corpse's place fills it.
	_check_outcome()
	if outcome == Outcome.NONE:
		state = State.ROUND_START
	return outcome


## The statuses the field holds from decaying right now, on every unit of either side: what a
## live machine's buff holds (Effects.holds_all: Essence Flare's hold on Empowered). A wreck holds
## nothing, and a buff a Purge took holds nothing: the hold stands while its carrier does. The
## holder lands it on each unit it holds for, so asked for one (`whom`, a machine or a foe) it
## is what the holders that reach it hold (reaches): a Phased unit's stacks are held by a
## Phased holder alone, or by itself. Unsaid, everything any holder holds.
func field_holds(whom = null) -> Array:
	var out: Array = []
	for ms in live_mechs():
		if paused(ms):
			continue   # out of play: its buff waits with it, holding nothing meanwhile
		if whom != null and not reaches(ms, whom):
			continue   # it holds nothing on a Phased unit it cannot reach
		for id in Effects.holds_all(ms.unit):
			if not out.has(id):
				out.append(id)
	return out


## The round's end, once the enemy's turn is done and the fight undecided: the webs burst, a
## Peacekeeper's Enforced runs down a stack, the machines' once-a-round notes go, a machine whose own
## attack killed fires what its passive grants for it, the parts due grow back and each core's guard
## stands as its parts do. Nothing halves or ticks here since 16 November: each does at its carrier's
## turn start or end. The fight's own (end_round, which then reads the outcome) and the round preview's
## copy (preview_round) both run it, so the preview's round ends as the round will.
func _finish_round() -> void:
	_round_over = true
	_burst_webs()
	_burst_lights()   # after the webs, so a web on a Sprite the lights kill still catches its neighbour
	_enforced_runs_down()   # after the lights: a Sprite they kill takes its Enforced with it
	_tick_mechs()
	_round_kills()
	_regrow_parts()
	_transform_gas()   # last of what acts, so what the gas becomes acts from the next round
	_refresh_guards()   # a part grown back guards its core again
	_round_over = false


## Volatile Gas (the Cottonmouth's Volatile Gas Canister, Ryan, 27 November: "Round End: Transform
## into another random debuff"): as the round ends, after every other end-of-round effect, each stack
## on a Sprite turns into one stack of a debuff the team can lay, drawn from those it may become now
## (gas_pool), each as likely, the stack after it drawing once that one has landed. What it becomes
## lands as any of the team's marks does: a Ward turns it away, a Suppress is its next turn lost
## (the stun's brake and immunity as ever), a Sonic Needle is its Echidna's, a Paradox its Baboon's
## meter's. The round's preview draws nothing: the gas stands there as it is.
func _transform_gas() -> void:
	if previewing:
		return
	for foe in field_foes():
		var n := Effects.stacks_of(foe, "gassed")
		if n <= 0:
			continue
		Effects.remove(foe, "gassed")
		for i in range(n):
			var pool := gas_pool(foe)
			if pool.is_empty():
				log.append(Templates.say("log.gas_nothing", {"name": foe.display_name, "gas": ContentDB.load_default().term_name("volatile_gas")}))
				break
			_gas_becomes(foe, pool[rng.randi_range(0, pool.size() - 1)])
	_clear_dead()   # a needle it became may fire its bolt: the dead cleared before the round's outcome is read


## The debuffs a stack of Volatile Gas on this Sprite may become now (the gas's `becomes`): never
## one it carries already that does not stack (his: "if a non stacked debuff exists on a unit
## already (like shock), don't choose that one"), nor one it is immune to; a conditional one only
## while its condition holds (his: "it's fair to include conditional statuses if the condition is
## met"): a pin only on a Sprite carrying what it holds (Pinned on Brittle, Seared on Ablate), a
## Sonic Needle only while a machine in the fight lays them and reaches the Sprite (needler_of), a
## Paradox only while one with a Paradox meter does.
func gas_pool(foe: Foe) -> Array[String]:
	var out: Array[String] = []
	var immune_keys := {}
	for kw in Face.KEYWORD_STATUS.keys():
		immune_keys[Face.KEYWORD_STATUS[kw]] = Face.KEYWORD_NAMES[kw]
	for v in Effects.STATUS["gassed"].get("becomes", []):
		var sid := str(v)
		if not Effects.STATUS.has(sid):
			continue
		var def: Dictionary = Effects.STATUS[sid]
		if immune_keys.has(sid) and foe.immune_to(str(immune_keys[sid])):
			continue
		if sid == "suppressed":
			if suppressed_through(foe, round + 1):
				continue
		elif Effects.counts_once(sid) and Effects.has(foe, sid):
			continue   # one it carries that never stacks would gain nothing (_lay)
		var held := ""
		for eff in def.get("effects", []):
			if str(eff.get("effect", "")) == "hold_status":
				held = str(eff.get("value", ""))
		if not held.is_empty() and not Effects.has(foe, held):
			continue
		match str(def.get("laid_by", "")):
			"needles":
				var needler := needler_of(sid)
				if needler == null or not reaches(needler, foe):
					continue
			"paradox":
				if _paradoxer(foe) == null:
					continue
		out.append(sid)
	return out


## The machine whose Paradox meter a Sprite's Paradox would be (Effects.paradox: the Baboon's), the
## first in the team's order still in the fight that reaches it; null when none.
func _paradoxer(foe: Foe) -> MechState:
	for ms in mechs:
		if ms.alive() and not is_swallowed(ms) and Effects.paradox(ms.unit)[1] > 0 and reaches(ms, foe):
			return ms
	return null


## Stacks of Paradox landing on a Sprite (_lay's, from its meter's feed, _foe_gained_status, or laid
## as themselves, the gas's draw): the meter's, whose machine is in the fight and reaches the Sprite
## (_paradoxer), and at Paradox's own count every stack is consumed and it is Suppressed, a stun laid
## as any (_lay), which feeds no Paradox as no Suppressed does (the Pocket Paradox: "other than
## Paradox or Suppressed"). Returns the stacks laid.
func _lay_paradox(foe: Foe, n: int, through_ward: bool) -> int:
	var baboon := _paradoxer(foe)
	if baboon == null or Effects.stack(foe, Effects.STATUS["paradox"], Effects.SKIRMISH, "mech", n, Effects.DECAY_OWN, -1, through_ward) == null:
		return 0
	if Effects.stacks_of(foe, "paradox") >= Effects.paradox(baboon.unit)[1]:
		Effects.remove(foe, "paradox")
		log.append(Templates.say("log.paradox", {"name": foe.display_name, "by": baboon.unit.display_name, "status": str(Effects.status_name("paradox"))}))
		var stun := Lays.new()
		stun.through_ward = through_ward
		_lay(foe, "suppressed", 1, stun)
		_close_lays(stun)
	return n


## One stack of Volatile Gas lands as the debuff it drew (_transform_gas).
func _gas_becomes(foe: Foe, sid: String) -> void:
	var lays := Lays.new()
	var whose := ""
	var needler := needler_of(sid)
	if needler != null:
		whose = needler.unit.display_name
	elif sid == "paradox" and _paradoxer(foe) != null:
		whose = _paradoxer(foe).unit.display_name
	var gas := {"name": foe.display_name, "gas": ContentDB.load_default().term_name("volatile_gas"), "status": str(Effects.status_name(sid)), "by": whose}
	log.append(Templates.say("log.gas_becomes", gas) if whose.is_empty() else Templates.say("log.gas_becomes_whose", gas))   # said whether it lands or a Ward or a Numbed takes it (Ryan, 29 November: "it just needs to be called out")
	_lay(foe, sid, 1, lays)
	_close_lays(lays)


## What a machine's passive grants as the round ends, when an attack of its own killed in it
## (on_round_kill; the Ammit's Quintessence Reactor, Ryan, 16 November: "At the start of the
## skirmish, or at the end of a round where the Ammit killed at least one enemy, the Essences
## Flare, granting 1 Empowered per 5 Essences it holds"): once a round however many fell and
## however many attacks felled them, after the enemy's turn, so the stacks stand whole through
## its next turn and halve as that turn ends. A machine wrecked in the enemy's turn flares
## nothing; a Swallowed one waits with the rest of what it carries.
func _round_kills() -> void:
	for ms in live_mechs():
		if not ms.killed_round or paused(ms):
			continue
		ms.killed_round = false
		var got := Effects.fire(ms.unit, "on_round_kill")
		var parts := _apply(ms, got)
		if not parts.is_empty():
			_log_change(ms.unit.display_name, ", ".join(_with_counts(ms, parts, got)), Templates.say("log.round_end_kill"))


## The end of the player's turn (Ryan, 11 October): heat over the maximum burns hull now,
## before the enemy acts, so an overheat is the machine's own doing on its own turn, like a
## volatile bite. A machine it wrecks is gone before the enemy strikes, and a fight it
## decides ends here. A machine's Ablating takes its points just before it (15 November; as
## heat, 13 October), the shield first, so a cleanse took it off in the turn the player had.
## END TURN's.
func _end_player_turn() -> void:
	trade_ranks_back()   # a rank flip's ranks trade back as the Frames' turn ends (Feint), before anything of the turn's end
	turn_end.clear()
	_clear_turn_records()   # a fight the turn's end decides has no enemy's turn: nothing of the last one is left to replay
	_blow_event = []
	history.clear()   # the enemy's turn draws: nothing before it comes back
	# Maverick's Playbook (the Giant Petrel's, built 30 October): the team's rerolls left unspent
	# as the turn ends are banked, up to its cap, for the next round while it still fights.
	banked = mini(rerolls_left, bank_cap())
	_ablate_mechs()
	_doom_mechs()
	_seal_heat()
	_burn_overheated()
	# The machines' turn ends: a machine's Empowered halves (Ryan, 16 November: "Empowered
	# should decay at the end of turn, clearly, not end of round"; a foe's halves as its own
	# turn ends). What it gains in the enemy's turn it now carries whole into
	# its next turn. A hold on the field (Essence Flare) is read here for the machines' own.
	for ms in live_mechs():
		if not paused(ms):
			Effects.halve_buffs(ms.unit, field_holds(ms))
			Effects.entries_relight(ms.unit, round)   # a dark entry whose rounds are done lights as its machine's turn ends: a cooldown, a jam, Rapid's switch-off
	_keep_ally_picks()   # the turn's end is the player's: a pick its burns felled draws again before the foes' turn holds them
	_check_outcome()


## The enemy's turn's records for the screen emptied (turn_events, turn_needles, turn_specials,
## turn_skips, turn_ticks, turn_drains and the round's end's light_bursts), and their order counted
## again: as the foes' turn starts, and as the player's turn ends, so a fight the turn's end decides
## replays nothing of the round before it.
func _clear_turn_records() -> void:
	turn_events.clear()
	turn_needles.clear()
	turn_specials.clear()
	turn_skips.clear()
	turn_ticks.clear()
	turn_drains.clear()
	light_bursts = []
	_seq = 0


## One tick of a Sprite's own turn's end on record (turn_ticks), at its place in the turn's order:
## `n` the HP it took or stood up, `hp` the Sprite's HP after it.
func _turn_tick(f: Foe, status: String, n: int, hp: int) -> void:
	turn_ticks.append({"foe": f, "seq": _seq, "status": status, "n": n, "hp": hp, "left": Effects.stacks_of(f, status)})
	_seq += 1


## The enemy's turn: every foe on the field acts in order, statuses tick, timed effects run
## out. The end of a round's.
func _enemy_turn() -> void:
	_release_drones()   # a machine its own burn wrecked as the round ended takes its Enforcer with it before the foes act
	_clear_turn_records()
	_blow_event = []
	# Foes act in the order they stand: front rank left to right, then the back rank. A
	# suppressed foe skips, and a foe with two strikes lands two separate blows, so a shield
	# stops the first and the second reaches the hull. Each foe's statuses tick as its turn
	# ends, its action done or lost (Ryan, 16 November, his four places: "Its turn End:
	# Empowered, Regeneration, Brittle, Ablate, Vitriol ..."; at its action's start until then,
	# when a burn could fell a foe before it struck): its Ablating takes its points and Vitriol
	# its share of what is left, finishing nobody; what it regrows comes after them; its stacks
	# fade, its Empowered halves, its Sapped goes and its Numbed counts down or lands. A foe is
	# never struck down and then left to strike (Ryan, 4 November: "What we absolutely do not
	# want to do is have a zero-hp enemy attacking and then dying after, because burn ticked
	# first"): it strikes whole and burns after. A web on a foe bursts as the round ends, no
	# foe's own turn's business since 16 November (_burst_webs). The death check runs as each foe's action is done
	# and again on a foe its tick fells: its last act lands, its parts fall, its machine is let
	# go and a return stands before the next foe moves; and the fight ends the moment it is
	# decided, the foes after the blow that wrecks the last machine doing nothing.
	_acted.clear()
	_enemy_acting = true
	_foes_turn = true   # the picks among the foes' own hold from here (Ryan, 26 November), and the cleanse lifts a stun itself
	for f in field_foes():
		f.freed = false
	_drill_ticks()   # the drills at work, before the side's opening (the Mole's): a fight they end, the loop below breaks on
	# The foes' turn starts (his four places: "Its turn Start: Armoured, Barrier, Ward"; Brittle
	# with them, the team's blows having used it): every foe's plate, Barrier and Ward from its
	# last turn go here, before the first foe acts, its Brittle halves unless a pin holds it,
	# and an Exposed whose round is past falls. The whole side's opening, never each foe's own
	# action: what one foe lays on the rest must outlast their actions that turn (a guard on
	# every foe), and no blow of the team's lands between the two moments.
	for f in field_foes():
		if f.alive():
			Effects.turn_opens(f, round)
	for f in field_foes():
		if outcome != Outcome.NONE:
			break
		if not f.alive():
			continue   # fallen earlier this turn (with its core, taken in by a merge), and does nothing
		var skip := f.is_suppressed() and not f.fresh   # one that stood this round had no turn in it to lose: the stun takes its next
		# A foe that stepped up this round has had its round, so it keeps its priming for its next,
		# and a climb strikes nothing, so it keeps its priming for its dive.
		var moves := not f.fresh and f.attacks()
		if skip:
			f.recovering = true   # its action lost to a stun: its stun resist lands as Numbed as its turn ends
			turn_skips.append({"foe": f, "seq": _seq})
			_seq += 1
		if not skip and not f.fresh:   # a suppressed foe does nothing, and a web on it still bursts; one that stepped up this round has had its round
			_foe_turn(f)
			# Its Approach at the move's Resolve (29 November): a stack a move it makes, so a stun
			# that takes its move holds the count; at none its locked move is open.
			if f.alive() and Effects.has(f, "approach"):
				Effects.spend_stacks(f, "approach", 1)
				if not Effects.has(f, "approach"):
					log.append(Templates.say("log.approach_done", {"name": f.display_name, "status": str(Effects.status_name("approach"))}))
			# A move that landed names its follow-up for next round (30 October); one lost to a
			# Suppress or turned by a Disrupt names nothing, so either answer breaks the pair.
			if f.alive() and f.action.has("then"):
				f.next_move = str(f.action["then"])
		if moves and not skip:
			Effects.spend_stacks(f, "primed", 1)   # a stoker's priming rides a move that strikes, a stack a move (15 November: the primers' format); a special or a move lost to a stun spends none
		_turn_death_check()   # what its action felled, and the fight's end if its blow decided it: nothing ticks after that
		if outcome != Outcome.NONE:
			break
		if not f.alive():
			continue   # spent by its own blow (a Bomb's burst): it takes its web with it
		# Its turn ends. Regenerating (28 October) is read before the tick fades its stack, and
		# regrows after the Ablating and the Vitriol, so an Ablate is a race and never a wall; a
		# suppressed foe ticks and regrows too, its turn being its own.
		var regrow := Effects.regrowth(f)
		var tick := Effects.tick(f)   # a Phased foe's as any other's: what it carries is its own, and may fell it
		var share := int(tick.get("share", 0))
		var ablated := int(tick["hp"]) - share
		if ablated > 0:
			_log_change(f.display_name, Templates.say("log.hp_loss", {"n": ablated}), str(Effects.status_name("ablating")))
			_turn_tick(f, "ablating", ablated, f.hp - ablated)
		if share > 0:
			_log_change(f.display_name, Templates.say("log.hp_loss", {"n": share}), str(Effects.status_name("vitriol")))
			_turn_tick(f, "vitriol", share, f.hp - int(tick["hp"]))
		if int(tick["hp"]) > 0:
			f.hp -= int(tick["hp"])
			if not f.alive():
				_turn_death_check()   # ablated to death, its action done: a web it carried goes with it
				continue
		if regrow > 0 and f.hp < f.hp_max:
			var before := f.hp
			f.hp = mini(f.hp_max, f.hp + regrow)
			_log_change(f.display_name, Templates.say("log.hp_gain", {"n": f.hp - before}), str(Effects.status_name("regenerating")))
			_turn_tick(f, "regenerating", f.hp - before, f.hp)
		# Its Empowered halves, its own turn over (16 November: a machine's at END TURN, a foe's
		# here, where it halved as the round ended until then): a rally stands whole on the next
		# blow of a foe that had acted before it landed. Essence Flare holds it while it stands.
		_gold_lands(f)
		Effects.halve_buffs(f, field_holds(f))
		Effects.foe_turn_end(f)   # what lasts until after its next turn goes (Sapped)
		# Numbed's clock (Ryan, 2 November; at its turn's end since 16 November, "Numbed (applied
		# or reduced)"): a stack goes, then a foe that lost this action to a stun gains its stun
		# resist in stacks, so its chip reads the turns until one stun lands.
		if Effects.stacks_of(f, "numbed") > 0:
			Effects.spend_stacks(f, "numbed", 1)
		if f.recovering:
			f.recovering = false
			var r := f.stun_resist()
			if r > 0:
				Effects.stack(f, Effects.STATUS["numbed"], Effects.SKIRMISH, "mech", r)
				log.append(Templates.say("log.recovers", {"name": f.display_name, "status": str(Effects.status_name("numbed")), "n": Effects.stacks_of(f, "numbed")}))
		if skip:
			# The Suppress is spent with the turn it cost (his four places: "Its turn End: ...
			# Suppressed"): the foe has had its turn, so a stun that reaches it later this turn
			# meets its Numbed and costs its next action like any foe's that has acted.
			_spend_suppress(f)
			if not _acted.has(f):
				_acted.append(f)
		_turn_death_check()   # with the foe in _acted: a gold rage its own tick broke staggers it out of its next action, not the one it has had
	if outcome == Outcome.NONE:
		_turn_death_check()   # and once the turn is done, for a foe that fell outside an action's check
	_enemy_acting = false
	_acted.clear()
	_gold_due.clear()
	if outcome != Outcome.NONE:
		return
	# A Swallowed machine first (Ryan, 16 November: "Swallowed it's out of play so everything
	# should pause"): the swallow's own count runs, and everything else timed on it moves a round
	# later, on the round's end it is let go at too, since a swallow lands after its own round's
	# count (_land_swallows). Let go here, it is in the fight for what the round's end still reads
	# (_finish_round), which its own round's end passed it by for: a kill of its own.
	for ms in mechs:
		if paused(ms):
			Effects.pause_round(ms.unit, "swallowed")
	_land_phases()   # before the round's timed effects run out: the wait for Phased is one of them
	for ms in mechs:
		if not paused(ms):
			Effects.end_round(ms.unit, round)   # timed effects run out; a Swallowed machine's wait
	for f in field_foes():
		Effects.end_round(f, round)
	_land_swallows()   # after the round's count: a swallow taken this round counts from the next


## The enemy's turn's death check, after a foe's action or a tick that kills it: the dead cleared
## (_clear_dead) and the fight's outcome read.
func _turn_death_check() -> void:
	_clear_dead()
	_check_outcome()


## One foe's action in the enemy's turn: its pick (or a new one, its machine gone), its blow at
## one machine or at every machine, or its special in place of a blow; then a self-destruct spends
## it. With no machine standing to strike (every one fallen or beyond its reach, Swallowed or
## Phased where it is not) only its blow is lost: a special on its own side acts, and the turn
## goes on to the foes after it, whose ticks, webs and specials are their own (the mechanics
## audit's 13, 27 October). The move its Countdown reached 0 for, used, ends the count.
func _foe_turn(f: Foe) -> void:
	var t := f.target as MechState
	if f.aims_at_one() and (t == null or not t.alive() or is_out(t, f)):
		var was := t
		t = _repick(f)   # its machine fell, or is beyond its reach: the next in line
		if t != was:
			_drawn_onto(t)   # its move now falls on that one (Warden I), before its blow
	_acted.append(f)   # from its first blow, a suppress landing on it costs its next action
	if f.climbing():
		# It climbs (Foe.climbs): out of the dice's reach as it leaves the ground, landing nothing
		# this turn; the next, its move holds (_choose_foe_action) and hits, and it comes down.
		Effects.stack(f, Effects.STATUS["aloft"], Effects.SKIRMISH, "foe:" + f.content_id, 1)
		turn_specials.append({"foe": f, "name": str(f.action.get("name", "")), "kind": "climb", "seq": _seq})
		_seq += 1
		log.append(Templates.say("log.climbs", {"name": f.display_name}))
		return
	var dives := Foe.climbs(f.action) and Effects.has(f, "aloft")
	if f.uses_count():
		f.pending = {}   # its Countdown's move is used: the count is done
		f.charge = 0
	# What its blow does before it lands (`before`, 18 November: the Pilgrim's knife purges
	# first), each step in order on the move's own pick: the blow meets the machine as they
	# leave it. A blow with no machine to strike does none of them.
	if f.attacks() and (t != null or f.hits_all()):
		for st in Foe.before_of(f.action):
			if not f.alive():
				break
			_foe_acts(f, t, st)
	# The move's first step: its blow, or its one special in a blow's place.
	var swung := false
	if not f.attacks():
		_foe_acts(f, t)   # a defend, buff or debuff instead of a blow; on its own side it acts with no machine standing
	elif f.hits_all():
		# A blow at every machine (`all`, Ryan, 15 October): its strikes land on each live
		# machine in turn, left to right, so no aim or lure moves it; a machine beyond its
		# reach is out of it, a Phased one for a foe that is not Phased, and a Phased foe's
		# lands on every one.
		for m in targetable_mechs(f):
			if not f.alive():
				break   # its blow on the last one brought its bolt (_needle_bolt): one its own blow fells strikes no more
			_strike(f, m)
		swung = true
	elif t == null:
		log.append(Templates.say("log.no_frame", {"name": f.display_name}))   # nobody to strike: a blow has nowhere to land
	else:
		_strike(f, t)
		swung = true
	if dives and swung:
		Effects.remove(f, "aloft")   # After Hit: it comes down, in reach again (Aloft's own line)
		log.append(Templates.say("log.comes_down", {"name": f.display_name}))
	# What the move does also (16 November: a move is a short list of steps), each in order
	# once the first is done, on the move's own pick where it has a target: a step on its own
	# side acts whoever stands, and one aimed at a machine that fell to the blow, or is out of
	# the fight, lands on nobody. A foe its own blow spent does nothing more.
	for st in f.action.get("also", []):
		if not f.alive():
			break
		_foe_acts(f, t, st)
	if swung and not Foe.power_status(f.action).is_empty():
		Effects.remove(f, Foe.power_status(f.action))   # the borrowed swing spends what it took (30 October; Appropriated since 16 November)
	if f.has_keyword(f.action, "self_destruct") and f.alive():
		# The blow spends the striker (the Bomb): it dies whole and never gets back up.
		f.hp = 0
		f.stays_down = true
		log.append(Templates.say("log.bursts", {"name": f.display_name}))
	return


## Every web on the field bursts as the round ends (the funnel-web's Web Bomb, Ryan's go of 18
## October; at the round's end since 16 November, his: "moved to End of Round and be
## repositioned as a double suppress on a delay, not suppress one this turn and one the next",
## with no cooldown): a Suppress on the webbed foe and one on the foe beside it (web_catch),
## each for its next turn. Every foe's own turn has ended
## by then, so the stun meets the Numbed the foe ends the round with: one the team stunned this
## round has just gained its Numbed, and the web strips a stack of it and stuns nothing. A foe
## already Suppressed for its next turn gains nothing, and a Ward turns the stun away. The web
## is spent either way. A foe felled before the round ends takes its web with it, and a foe's
## cleanse may lift it first. In the order the foes stand. A web is its carrier's (reaches): on
## a Phased foe it bursts on it and catches its neighbour, Phased or not; on any other it
## catches no Phased neighbour.
func _burst_webs() -> void:
	for f in field_foes():
		if not f.alive() or not Effects.has(f, "webbed"):
			continue
		Effects.remove(f, "webbed")
		var beside := web_catch(f)
		log.append(Templates.say("log.web_bursts", {"name": f.display_name, "status": str(Effects.status_name("webbed"))}) if beside == null else Templates.say("log.web_bursts_catch", {"name": f.display_name, "status": str(Effects.status_name("webbed")), "other": beside.display_name}))
		var lays := Lays.new()
		_lay(f, "suppressed", 1, lays)
		if beside != null:
			_lay(beside, "suppressed", 1, lays)
		_close_lays(lays)


## The foe a web on `f` catches, the one beside it in its rank: its right-hand neighbour, or
## with none standing there the one to its left; a massive foe stands in
## both ranks, so it is beside either. Null with nobody standing beside it.
func web_catch(f: Foe) -> Foe:
	if f.column < 0 or f.rank < 0:
		return null
	# The rank left to right, a twin slot's pair left then right: the next after it, or with
	# none standing there the one before.
	var order: Array[Foe] = []
	for c in range(columns):
		for foe in slot_foes(f.rank, c):
			if not order.has(foe):
				order.append(foe)
	var i := order.find(f)
	if i < 0:
		return null
	for j in [i + 1, i - 1]:
		if j < 0 or j >= order.size():
			continue
		var n: Foe = order[j]
		if absi(n.column - f.column) <= 1 and n != f and n.alive() and not out_of_reach(n, f):
			return n   # one out of reach is no catch, and the other side is tried: Aloft, or Phased where the webbed foe is not (the web is its carrier's)
	return null


## The foes beside `f` (the goblins' Shield Wall, Ryan, 20 November: "I said neighbors, not all, so
## it would be 3 max if they all rolled it at the same time"): every live foe in its rank one column
## to its left or right, a twin slot's other half with it, and a massive foe in a column beside it,
## which stands in both ranks; a massive `f` has those of both ranks beside it. Never itself.
func foes_beside(f: Foe) -> Array[Foe]:
	var out: Array[Foe] = []
	if f == null or f.column < 0 or f.rank < 0:
		return out
	var ranks: Array = [0, 1] if f.is_massive() else [f.rank]
	for r in ranks:
		for c in [f.column - 1, f.column, f.column + 1]:
			if c < 0 or c >= columns:
				continue
			for o in slot_foes(int(r), int(c)):
				if o != f and o.alive() and not out.has(o):
					out.append(o)
	return out


## A foe's blows on one machine, a move's use with a Frame's events (Ryan, 29 November: "Build the
## Resolve"): each hit lands on its own, against the shield the one before left, with what the
## hit itself does (a drain, what the struck machine lays on its striker); then, every
## hit done, the move's Resolve lays its riders (_resolve_riders). So no hit of a move feeds on
## what the move lays, as no hit of a Frame's use does, and the riders' tips say Resolve on both
## sides.
func _strike(f: Foe, t: MechState) -> void:
	var standing := f.alive()   # a fall's last act strikes from a foe already down, and strikes whole
	var landed := 0   # the hits that reached the machine, each laying its riders' stacks at Resolve
	for s in range(f.strikes()):
		if not t.alive():
			break   # the enemy's turn is sequenced as it happens (Ryan, 4 November): a wreck takes no more
		if standing and not f.alive():
			break   # felled between its blows (a needle bolt its last blow brought): no zero-HP foe strikes on
		var hull_before := t.unit.hull
		var events_before := turn_events.size()
		_damage_mech(t, f.damage(), f)
		if turn_events.size() == events_before:
			break   # a machine out of the fight took nothing, and nothing rides it
		landed += 1
		var ev: Dictionary = turn_events[turn_events.size() - 1]
		# A drain (the Vampire Lord's, 30 October; its own Ability since 16 November, every blow
		# of its, Foe.drains): the striker regrows what the blow took from the
		# hull, no more than the machine had, so a shield starves it (one of shield and hull walled
		# the slow trios, the shield no answer to the heal). It lays nothing on the machine, so no
		# Ward turns it away; a Barrier's blow deals nothing, and Ablating on the striker races it.
		if f.drains and f.alive() and turn_events.size() > events_before:
			var dealt := clampi(int(ev["through"]), 0, maxi(0, hull_before))
			var had := f.hp
			f.hp = mini(f.hp_max, f.hp + dealt)
			if f.hp > had:
				_log_change(f.display_name, Templates.say("log.hp_gain", {"n": f.hp - had}), ContentDB.load_default().term_name("drain"))
		# The blow done, what the struck machine lays on its striker (on_struck: the echidna's
		# needle), whose bolt may fell it before its next blow.
		_struck_by(t, f)
	_resolve_riders(f, t, landed)


## A foe's move's Resolve on one machine (29 November): the riders its `landed` hits earned, felled
## or not, a stack a hit of every status a rider lays, the entry the die shows jammed or corrupted,
## Exposed once. A Ward turns them all away, and so does an immunity to every debuff (turned_by); a
## machine the hits wrecked takes none.
func _resolve_riders(f: Foe, t: MechState, landed: int) -> void:
	if landed <= 0 or not t.alive():
		return
	# A Ward, or an immunity to debuffs, turns away every rider a foe's blows lay; the damage has landed.
	var by := turned_by(t)
	if not by.is_empty():
		if _rides(f):
			log.append(Templates.say("log.riders_turned", {"target": t.unit.display_name, "by": by, "name": f.display_name}))
		return
	if f.has_keyword(f.action, "scorch"):
		var ns := f.rider(f.action, "scorch") * landed
		if _fire_on(t, "scorched", ns, f):
			log.append(Templates.say("log.gains", {"target": t.unit.display_name, "n": ns, "status": str(Effects.status_name("scorched"))}))
	if f.has_keyword(f.action, "ablate"):
		var nb := f.rider(f.action, "ablate") * landed
		if _fire_on(t, "ablating_mech", nb, f):
			log.append(Templates.say("log.gains", {"target": t.unit.display_name, "n": nb, "status": str(Effects.status_name("ablating_mech"))}))
	# Primed (a stoker's, 28 October; the primers' format since 15 November): each blow of a
	# move that strikes leaves Ablating 1, as an Ablate rider would, and the move spends a
	# stack (_enemy_turn).
	if Effects.stacks_of(f, "primed") > 0:
		if _fire_on(t, "ablating_mech", landed, f):
			log.append(Templates.say("log.gains_cause", {"target": t.unit.display_name, "n": landed, "status": str(Effects.status_name("ablating_mech")), "cause": Templates.say("log.whose", {"name": f.display_name, "piece": str(Effects.status_name("primed"))})}))
	if f.has_keyword(f.action, "jam") and t.face_index >= 0:
		# Jam: the entry the die shows is Jammed, switched off until the machine reboots.
		Effects.disable_entry(t.unit, t.face_index, "foe:" + f.content_id, Effects.JAM_REBOOT)
		log.append(Templates.say("log.entry_gains", {"target": t.unit.display_name, "component": entry_word(t.unit, t.die.faces[t.face_index]), "status": ContentDB.load_default().term_name("jammed")}))
	if f.has_keyword(f.action, "corrupt") and t.face_index >= 0:
		# The entry the die shows is corrupted for the fight: it bites when spent.
		Effects.corrupt_entry(t.unit, t.face_index, "foe:" + f.content_id, f.rider(f.action, "corrupt") * landed)
		log.append(Templates.say("log.entry_count", {"target": t.unit.display_name, "component": entry_word(t.unit, t.die.faces[t.face_index]), "status": str(Effects.status_name("corrupted")), "n": Effects.corrupt_stacks(t.unit, t.face_index)}))
	if f.has_keyword(f.action, "brittle"):
		# Brittle on the machine (15 November; the World Eater's pin, a crush until then): a
		# point more on every blow it takes a stack, so the pack's blows after this move land
		# harder; the stacks halve as its next turn starts, and an ally's Cleanse lifts them.
		var nc := f.rider(f.action, "brittle") * landed
		if _fire_on(t, "brittled_mech", nc, f):
			log.append(Templates.say("log.gains", {"target": t.unit.display_name, "n": nc, "status": str(Effects.status_name("brittled_mech"))}))
	if f.has_keyword(f.action, "expose") and not _any_exposed():
		# One machine at a time, and never a mark renewed (the rule of announcing, legal_actions):
		# a blow whose rider this is may be its foe's one move (the Piercing Eye's Gaze), so the
		# rider lands nothing while a machine stands Exposed, and the whole field's fire still
		# comes every other round at the most.
		_expose_mech(f, t)


## Whether this foe's blows carry a rider a Ward turns away: a scorch, an ablate, a jam, a
## corrupt, a Brittle or an expose (a purge is a special).
static func _rides(f: Foe) -> bool:
	for kw in ["scorch", "ablate", "jam", "corrupt", "brittle", "expose"]:
		if f.has_keyword(f.action, kw):
			return true
	return Effects.has(f, "primed")   # a primed foe's blows carry Ablating as a rider (28 October)


## A Swap (the Dingo's Combat Translocator, Ryan's go of 19 October; built 21 October): the
## first target and the second trade places, a foe for a foe, or the foe into an empty slot (a
## back foe into an empty front slot is a pull). A foe keeps its pick and its move; the rank it
## stands in is the swap's, so a caster pulled forward stands exposed to Direct fire.
func _swap(first: Foe, second) -> void:
	# A massive foe fills its column and stays: named by a Swap that carries a rider, nothing
	# moves, and the rider lands all the same.
	if first.is_massive() or (second is Foe and (second as Foe).is_massive()):
		log.append(Templates.say("log.holds_ground", {"name": first.display_name if first.is_massive() else (second as Foe).display_name}))
		return
	var from := Vector2i(first.rank, first.column)
	var ours := _slot_contents(from)   # a twin slot's pair moves together, and a Mine with its foe
	if second is Foe:
		var other: Foe = second
		var to := Vector2i(other.rank, other.column)
		var theirs := _slot_contents(to)
		_set_contents(to, ours)
		_set_contents(from, theirs)
		log.append(Templates.say("log.trade_places", {"name": first.display_name, "other": other.display_name}))
	elif second is Vector2i:
		var slot: Vector2i = second
		_set_contents(from, [null, null])
		_set_contents(slot, ours)
		log.append(Templates.say("log.to_front" if slot.x == 0 else "log.to_back", {"name": first.display_name}))
	_refresh_kin()
	_refresh_guards()


## Column `col`'s two slots trade what they hold (a rank flip, Feint): a Sprite, a twin slot's pair
## together, a corpse with its slot, or nothing. A massive Sprite fills both and is left as it stands.
func _trade_column(col: int) -> void:
	var top := Vector2i(0, col)
	var bottom := Vector2i(1, col)
	var lead := foe_at(0, col)
	if lead != null and lead.is_massive():
		return
	var ours := _slot_contents(top)
	var theirs := _slot_contents(bottom)
	var fallen_top = corpses.get(top, null)
	var fallen_bottom = corpses.get(bottom, null)
	_set_contents(top, theirs)
	_set_contents(bottom, ours)
	corpses.erase(top)
	corpses.erase(bottom)
	if fallen_bottom != null:
		corpses[top] = fallen_bottom
	if fallen_top != null:
		corpses[bottom] = fallen_top


## A slot's contents, [the left foe or null, its twin or null].
func _slot_contents(at: Vector2i) -> Array:
	return [foe_at(at.x, at.y), twins.get(at, null)]


## Stand [left, twin] in a slot, as they are.
func _set_contents(at: Vector2i, c: Array) -> void:
	_set_slot(at, c[0])
	if c[1] != null:
		twins[at] = c[1]
	else:
		twins.erase(at)
	for f in c:
		if f != null:
			f.rank = at.x
			f.column = at.y


## A swap read without making it (the bot's bunching, 22 October): the two foes, or the foe and
## the empty slot, trade places while `read` runs, then stand where they stood; no log, no kin or
## guard refreshed.
func swap_what_if(first: Foe, second, read: Callable) -> void:
	var from := Vector2i(first.rank, first.column)
	var other: Foe = second if second is Foe else null
	var to: Vector2i = Vector2i(other.rank, other.column) if other != null else second
	var ours := _slot_contents(from)
	var theirs := _slot_contents(to)
	_set_contents(to, ours)
	_set_contents(from, theirs)
	read.call()
	_set_contents(from, ours)
	_set_contents(to, theirs)


func _set_slot(at: Vector2i, f: Foe) -> void:
	if at.x == 0:
		front[at.y] = f
	else:
		back[at.y] = f


## A foe's Purge N (28 October; by its number since 2 November): every buff the machine carries
## loses N stacks for good, whatever granted it (Ryan, 8 November: "A stack is a stack, doesn't
## matter where it came from"); its abilities, its stores and a stack its passive keeps stay.
func _purge(t: MechState, f: Foe, n: int = 1) -> void:
	var touched := Effects.purge(t.unit, n)
	log.append(Templates.say("log.purge", {"by": f.display_name, "target": t.unit.display_name, "parts": ", ".join(touched)}) if not touched.is_empty() else Templates.say("log.purge_none", {"by": f.display_name, "target": t.unit.display_name}))


## The round ends for the machines, after the enemy has struck: their once-a-round notes go.
## What ticks on a machine does so as its turn ends (_ablate_mechs), and what halves as its
## turn ends or starts.
func _tick_mechs() -> void:
	for ms in live_mechs():
		if not paused(ms):
			Effects.tick(ms.unit, true)


## A machine's shield regen as the round opens: what it is granted (a module's, a passive's, a
## status's; a chassis has none of its own). The Buzzard's heat added to it until 18 November.
static func shield_regen_of(ms: MechState) -> int:
	return maxi(0, Effects.stat(ms.unit, "shield_regen"))


## A machine's cooling as the round opens: what it is granted, a chassis having none of its own.
static func cooling_of(ms: MechState) -> int:
	return Effects.stat(ms.unit, "cooling")


## The heat a sealed machine runs at the end of its turn (the Polar Bear's Lockdown): the
## seal's own number, or nothing.
func seal_heat(ms: MechState) -> int:
	if not Effects.is_sealed(ms.unit):
		return 0
	return int(Effects.seal_form(ms.unit).get("heat", 0))


## Sealed machines run hotter at the end of the player's turn, after Ablating and before the
## overheat, so the clock bites on the turn the player ended.
func _seal_heat() -> void:
	for ms in live_mechs():
		var h := 0 if paused(ms) else seal_heat(ms)
		if h > 0:
			var shield_before := ms.unit.shield
			var log_from := overheat_log.size()
			_log_change(ms.unit.display_name, Templates.say("log.heat_gain", {"n": h}), str(Effects.status_name("sealed")))
			_add_heat(ms, h)
			_end_step(ms, "heat", "sealed", h, shield_before, log_from)


## One step of the player's turn's end on record (turn_end), machine `ms`'s gauges as it left them.
## It broke the shield where it took a standing one (`shield_before`) to nothing, or where an
## overheat it brought did (the overheat log past `log_from`); a step that cannot break one
## passes -1 for both.
func _end_step(ms: MechState, kind: String, status: String, n: int, shield_before: int, log_from: int, extra: Dictionary = {}) -> void:
	var at := mechs.find(ms)
	var broke := shield_before > 0 and ms.unit.shield <= 0
	if log_from >= 0:
		for e in overheat_log.slice(log_from):
			broke = broke or (int(e["mech"]) == at and bool(e["broke"]))
	var step := {"mech": at, "kind": kind, "status": status, "n": n, "shield": ms.unit.shield, "hull": ms.unit.hull, "heat": ms.heat, "broke": broke,
		"left": Effects.stacks_of(ms.unit, status) if Effects.is_status(status) else 0}
	step.merge(extra, true)
	turn_end.append(step)


## The player's turn's end steps of one kind (turn_end's `kind`), in order.
func turn_end_of(kind: String) -> Array:
	return turn_end.filter(func(st: Dictionary) -> bool: return str(st["kind"]) == kind)


## The form change (the Polar Bear's Lockdown, Ryan's framework of 15 October, his go 20
## October; its trigger since the refit pass took the shields off the die, Ryan, 11 November:
## "target equipment at itself to seal. And then the only way to open is with a weapon. Offensive
## equipment like it's lure remain neutral"): equipment it spends on itself seals the machine, a
## weapon it fires opens it; equipment on an ally and a debuff (its lures) leave the form as it
## is, and so does a shield or a vent, kinds no die is dealt. The seal is one chip carrying the
## passive's armour; the heat clock and the stopped cooling read it.
func _shift_form(ms: MechState, f: Face, target) -> void:
	if not ms.alive():
		return
	match form_change(ms, f, not (target is MechState) or target == ms):
		"seal":
			var seal := Effects.seal_form(ms.unit)
			Effects.stack(ms.unit, Effects.STATUS["sealed"], Effects.SKIRMISH, "seal", 1)
			log.append(Templates.say("log.sealed", {"name": ms.unit.display_name, "status": str(Effects.status_name("sealed")), "armour": int(seal["armour"]), "heat": int(seal["heat"])}))
		"open":
			Effects.remove(ms.unit, "sealed")
			log.append(Templates.say("log.loses", {"name": ms.unit.display_name, "status": str(Effects.status_name("sealed"))}))


## What a spend does to its machine's form (_shift_form), read off the form as it stands: "seal"
## for a buff spent on itself while open, "open" for a weapon while sealed, "" for nothing. The
## die's mark reads it too. `on_self` says the spend lands on its own machine: a buff dropped on
## itself, or one written for itself alone.
static func form_change(ms: MechState, f: Face, on_self: bool = true) -> String:
	if ms == null or f == null or Effects.seal_form(ms.unit).is_empty():
		return ""
	if Effects.is_sealed(ms.unit):
		return "open" if f.is_weapon() else ""
	return "seal" if f.kind == Face.Kind.BUFF and on_self else ""


## The end of the player's turn, before the overheat (Ryan, 15 November: Ablate, one rule on
## both sides): each machine's Ablating takes a point a stack and loses a stack, its Regenerating
## pays a point of shield a stack and loses one, its Coolant takes a point of heat a stack and
## loses one, and its Scorched and Sapped go. A Phased machine's as any other's, what it carries
## being its own, and a tick that wrecks it wrecks it; a Swallowed one's wait and tick again the
## turn it is back, as its overheat does.
func _ablate_mechs() -> void:
	for ms in live_mechs():
		if paused(ms):
			continue   # Swallowed: out of play, so its Ablating, its Scorched and its Sapped wait for the turn it is back
		var regrow := Effects.regrowth(ms.unit)   # read before the tick fades its stack
		var cool := Effects.coolant(ms.unit)      # and its Coolant's
		var points := int(Effects.turn_tick(ms.unit)["hp"])
		if points > 0:
			_ablate(ms, points)
		# Regenerating (16 November, his four places: its turn's end, after its Ablating, the
		# foes' order): a point of shield a stack, a shield gain like any, so a shield the tick
		# just broke takes none; the stack has faded either way.
		if regrow > 0 and ms.alive():
			var mended := _gain_shield(ms, regrow)
			if mended > 0:
				_log_change(ms.unit.display_name, Templates.say("log.shield_gain", {"n": mended}), str(Effects.status_name("regenerating")))
				_end_step(ms, "regen", "regenerating", mended, -1, -1)
		# Coolant (the commander's team cooling, 4 December): a point of heat a stack, after its
		# Regenerating and before the seal's heat and the burn read the gauge, so what it takes
		# burns nothing; the stack has faded either way. A raging machine it takes to nothing
		# reboots, however it got there (the Nemesis's Rage), on the same step.
		var cooled := mini(ms.heat, cool) if ms.alive() else 0
		if cooled > 0:
			ms.heat -= cooled
			_log_change(ms.unit.display_name, Templates.say("log.heat_loss", {"n": cooled}), str(Effects.status_name("coolant")))
			var rebooted := _rage_cooled(ms)
			_end_step(ms, "cool", "coolant", cooled, -1, -1, {"rebooted": rebooted})


## The dooms a foe laid on the machines (the Reaper's Knell, the Augur's Omen; Ryan, 29 November:
## "on the end of turn 2 it strikes with an animation, then the enemies take their turns"): as the
## player's turn ends, after the Ablate, a stack of each goes, and the last one strikes its machine,
## a hit of the doom's own number (its `blow`) through its Barrier, its shield and its armour as any
## hit, landed with the turn's end before the foes' turn and shown with it (turn_end: a stack going
## and the strike, each a step). Nothing reads a striker: its caster may have fallen, and the doom is
## its carrier's own.
func _doom_mechs() -> void:
	for ms in live_mechs():
		if paused(ms):
			continue   # Swallowed: its doom waits with everything it carries
		for id in Effects.DOOMS:
			if not ms.alive() or not Effects.has(ms.unit, id):
				continue
			Effects.spend_stacks(ms.unit, id, 1)
			if Effects.has(ms.unit, id):
				_end_step(ms, "doom_tick", str(id), 1, -1, -1)
				continue
			var shield_before := ms.unit.shield
			var hull_before := ms.unit.hull
			var log_from := overheat_log.size()
			_doom_hit(ms, int(Effects.STATUS[id].get("blow", 0)), id)
			_end_step(ms, "doom", str(id), shield_before - ms.unit.shield + hull_before - ms.unit.hull, shield_before, log_from)


## What a machine's Ablating takes as its turn ends: the shield first ("hits shield first, I
## think. Pretty deadly otherwise"), then the hull past armour ("Bypasses armour when damaging
## hull"). A tick is no blow: a Barrier neither stops it nor is spent on it ("Tick of ablate
## ignores barrier yes"), nothing that reads a blow on the shield fires, and what reads hull
## damage does where it reaches the hull. A shield it takes to nothing is broken like any other.
func _ablate(ms: MechState, points: int) -> void:
	var from_shield := clampi(ms.unit.shield, 0, points)
	var from_hull := points - from_shield
	var shield_before := ms.unit.shield
	var log_from := overheat_log.size()
	ms.unit.shield -= from_shield
	ms.unit.hull -= from_hull
	var bits: Array[String] = []
	if from_shield > 0:
		bits.append(Templates.say("log.shield_loss", {"n": from_shield}))
	if from_hull > 0:
		bits.append(Templates.say("log.hull_loss", {"n": from_hull}))
	_log_change(ms.unit.display_name, ", ".join(bits), str(Effects.status_name("ablating_mech")))
	_note_break(ms)
	if from_hull > 0 and ms.alive():
		_hull_damaged(ms)
	_end_step(ms, "ablate", "ablating_mech", points, shield_before, log_from, {"shield_lost": from_shield, "hull_lost": from_hull})


## What a foe lays on a machine that ticks or fades at the end of the player's turn (Ryan, 13
## October, as Burn and Scorch; Ablate since 15 November): stacks of Ablating or Scorched for
## the skirmish, decaying as each says there (Ablating a stack, Scorched every stack).
## A foe's Expose lands on a machine (Ryan, 15 November: "all armour of all kinds"; "So the
## whole field targets up until predicted death, then the rest pick intent targets as
## normal"): Exposed at once and through the round after, its armour counting for nothing
## (the status's own effect, read through the stat) and, as that round opens, every targeted
## intent turning on it (_pick_mech_target). Refreshed, never added. The caller has read the
## Ward.
func _expose_mech(f: Foe, t: MechState, said: String = "") -> void:
	Effects.lay_timer(t.unit, Effects.STATUS["exposure_mech"], "foe:" + f.content_id)   # a stack goes as each of its turns starts
	var exposed := str(Effects.status_name("exposure_mech"))
	log.append(Templates.say("log.gains_one", {"target": t.unit.display_name, "status": exposed}) if said.is_empty() else Templates.say("log.move", {"name": f.display_name, "move": said, "result": Templates.say("log.gains_one", {"target": t.unit.display_name, "status": exposed})}))


## The machine that stands Exposed and `by` can pick (targetable_mechs), or null: one at a time
## is the foes' rule of announcing (legal_actions), so the first is the one. So an Exposed
## machine that is Phased too draws the Phased foes' moves and no others (his to keep, Ryan, 28
## November, of this reading, the twelfth of the list of the 27th: "Yes those 9 and 10 are
## correct", the ten a slip for it, as he confirmed when asked).
func exposed_mech(by = null) -> MechState:
	for ms in targetable_mechs(by):
		if Effects.has(ms.unit, "exposure_mech"):
			return ms
	return null


## Is another foe's Expose out this round: a live foe on the field but `f`, among `announced`
## (every foe on the field when unsaid), whose move lays Exposed and will land? What a foe
## reads before it announces one of its own (Ryan, 15 November: "Enemy units should be smart
## enough to only try to Expose one player unit at a time"), the reroll drain's pattern.
func expose_announced(f: Foe, announced = null) -> bool:
	var said: Array = announced if announced is Array else Array(field_foes())
	for o in said:
		if o == f or not o.alive() or not o.on_field() or not Foe.exposes(o.action):
			continue
		if o.fresh or o.is_suppressed():
			continue   # stepped up this round with no move out, or held this round: it lays nothing
		return true
	return false


## Would this foe's blow lay its Exposed as the round stands (a rider on a blow, _strike): no
## machine stands Exposed, and no foe that strikes before it this round is laying one? The
## intent's read, so the mark on its chip is the truth: one machine at a time.
func expose_rider_lands(f: Foe) -> bool:
	if _any_exposed():
		return false
	var ahead: Array = []
	for o in field_foes():
		if o == f:
			break
		ahead.append(o)
	return not expose_announced(f, ahead)


## A status a Sprite lays on a machine (every debuff of its riders and its moves): nothing where the
## machine turns it away (turned_by, the one question) or is immune to it, which the log tells here;
## true when it landed, the gain its caller's to tell.
func _fire_on(t: MechState, id: String, n: int, f: Foe) -> bool:
	if not turned_by(t).is_empty():
		return false
	if Effects.stack(t.unit, Effects.STATUS[id], Effects.SKIRMISH, "foe:" + f.content_id, n) != null:
		return true
	log.append(Templates.say("log.immune", {"name": t.unit.display_name, "status": str(Effects.status_name(id))}))
	return false


# ---------------------------------------------------------------- resolution

## A weapon's or a debuff's spend at a foe (the salvo's among them, paying the magazine). A forging machine's gun pays ammo first for the heat its own spend would
## make (the Musk Ox's Desublimation Forge), a dry magazine firing nothing; then its hits (_hit);
## then, in the rider phase before the death check, on a target the hit felled too: the Mine its
## machine leaves on the target (_lay_mine, what the hits fired at it) and what the entry does
## past its blow (_entry_effects: the gather, the detonation, the Swap with
## its `second` target); then the hits' end (_finish_hits).
func _spend_at(mech_index: int, ms: MechState, f: Face, target: Foe, second = null) -> void:
	var pays: int = Pays.HEAT
	var price := ammo_price_of(ms, f)
	if price > 0:
		if ms.ammo < price:
			log.append(Templates.say("log.no_ammo", {"name": ms.unit.display_name}))
			return
		if f.spends_magazine:
			log.append(Templates.say("log.empties_magazine", {"name": ms.unit.display_name, "n": price}))
		ms.ammo -= price
		pays = Pays.AMMO
	_zap_now = _pay_zap(ms, f)
	var h := _hit(ms, f, target)
	_zap_now = 0
	_scale_now = 1.0
	_reached_last = h.reached.size()
	_drilled_hits(h.reached)
	_lay_mine(ms, target, h.mine, f.ignores_ward)
	_drill(mech_index, ms, f, target)
	_entry_effects(ms, f, target, second)
	_finish_hits(mech_index, ms, f, target, h, pays)


## The Inertia Drill's Resolve, a burrower's burrow piece (the Mole's; Ryan, 24 November: "Resolve:
## Target gains Applied Momentum"; "Firing the drill exits burrowed, as it does now"): its hit is its
## own, the pipeline's (a weapon, Indirect, Rapid, ignoring armour, Ward and Barrier); then the
## machine is up, its drill out, and its foe carries the drill's form (Effects.momentum_of: Applied
## Momentum, or the form its branch names), a mark that never stacks, carrying its tick as its
## machine stands now, so a branch learned later changes the next drill. A Ward turns it away unless
## the piece ignores Ward. No Momentum is spent: the drill drains it as its foe's turns start.
func _drill(mech_index: int, ms: MechState, f: Face, target: Foe) -> void:
	var rule := Effects.burrow_rule(ms.unit)
	if rule.is_empty() or f.component != str(rule.get("piece", "")):
		return
	Effects.remove(ms.unit, "burrowed")
	Effects.stack(ms.unit, Effects.STATUS["drill_out"], Effects.SKIRMISH, "burrow", 1)
	if target == null or not target.alive():
		log.append(Templates.say("log.drill_left", {"name": ms.unit.display_name}))
		return
	var tick := Effects.momentum_of(ms.unit, f)
	var sid := str(tick["status"])
	var lays := Lays.new()
	lays.source = drill_source(ms)
	lays.through_ward = f.ignores_ward
	_lay(target, sid, 1, lays)
	var m: Effects.Modifier = lays.landed
	if m == null:
		log.append(Templates.say("log.drill_left", {"name": ms.unit.display_name}))
		_close_lays(lays)   # what turned it away, told
		return
	m.effects = [{"blow": int(tick["blow"]), "drain": int(tick["drain"]), "lays": (tick["lays"] as Dictionary).duplicate(), "mech": mech_index}]   # a fresh array: the preview's copy shares the fight's
	log.append(Templates.say("log.drills", {"name": ms.unit.display_name, "target": target.display_name, "status": str(Effects.status_name(sid))}))
	_close_lays(lays)


## The Momentum a use gives the machines whose drills are in the foes it hit (Ryan, 24 November:
## "Hits on the target add 1 momentum to the mole. So focused fire can extend it by a turn or two,
## but not forever"; "Go to Resolve, and include area hits as well"): once a use for each drilled
## foe among every foe its blows reached, an area's included (Chain's ping is no hit), up to the cap.
## Called before the use lays its own marks, so the drill's own use feeds nothing.
func _drilled_hits(reached: Array) -> void:
	for foe in reached:
		var by := driller_of(foe)
		if by == null:
			continue
		var cap := Effects.store_cap(by.unit, "momentum")
		var had := Effects.stacks_of(by.unit, "momentum")
		if cap > 0 and had >= cap:
			continue
		Effects.stack(by.unit, Effects.STATUS["momentum"], Effects.SKIRMISH, "burrow", 1)
		log.append(Templates.say("log.gains_cause", {"target": by.unit.display_name, "n": 1, "status": str(Effects.status_name("momentum")), "cause": Templates.say("log.drill_in", {"target": foe.display_name})}))


## The source a machine's Enforced carries, naming it (the White Rhino's; the drill's pattern), so a
## save, an undo and the preview's copy keep it with no references.
static func drone_source(ms: MechState) -> String:
	return "drone:%d" % ms.unit.id


## The source of the Enforced a machine's Drone has left on a Sprite under Peacekeeper II (Ryan, 16
## December: "allow 2 Enforced targets at once"): it stays there on its stacks, no longer where the
## Drone is (drone_of reads the Drone's own alone), and runs down as the rounds end.
static func left_source(ms: MechState) -> String:
	return "drone_left:%d" % ms.unit.id


## The Sprite this machine's Enforcer is attached to (its Enforced, by its source: drone_source), or
## null while it is docked.
func drone_of(ms: MechState) -> Foe:
	var src := drone_source(ms)
	for foe in field_foes():
		for m in foe.modifiers:
			if m.id == "enforced" and m.source == src:
				return foe
	return null


## The machine whose Enforcer is attached to this Sprite, or null: the first in the team's order where
## two are.
func drone_owner(foe: Foe) -> MechState:
	for m in foe.modifiers:
		if m.id == "enforced":
			for ms in mechs:
				if drone_source(ms) == m.source:
					return ms
	return null


## Every machine whose Enforced this Sprite carries: its Drone's own (drone_owner) and one its Drone
## has left there (Peacekeeper II), in the team's order.
func enforcers_of(foe: Foe) -> Array[MechState]:
	var out: Array[MechState] = []
	for m in foe.modifiers:
		if m.id != "enforced":
			continue
		for ms in mechs:
			if (drone_source(ms) == m.source or left_source(ms) == m.source) and not out.has(ms):
				out.append(ms)
	return out


## Peacekeeper I (the White Rhino's, Ryan, 16 December: "Enforced gains: This Sprite is unaffected by
## Buffs from its allies"): does this Sprite carry an Enforced from a machine with the step, so no Buff
## another Sprite lays reaches it (buffs_reach)?
func shuts_buffs(foe: Foe) -> bool:
	if foe == null:
		return false
	for ms in enforcers_of(foe):
		if Effects.enforced_shuts_buffs(ms.unit):
			return true
	return false


## Does the Buff `sid` that `by` lays land on `o` (buffs_reach)? Where Peacekeeper I's Enforced keeps it
## off, the log says so, as a Ward's turn is told.
func _buff_lands(by: Foe, o: Foe, sid: String) -> bool:
	if buffs_reach(by, o):
		return true
	log.append(Templates.say("log.enforced_keeps_off", {"target": o.display_name, "status": str(Effects.status_name("enforced")), "buff": str(Effects.status_name(sid))}))
	return false


## Does a Buff `by` lays reach `o` (Peacekeeper I): always on itself, and on another Sprite unless that
## one carries an Enforced that shuts them out. Read as `o` stands when the Buff lands, the way Phased is
## ("unaffected" as Phased's "affected in any way": what it carries before acts on it in full), so a
## Buff laid before its Enforced stays; a heal and a cleanse are no Buff and land (the session's
## reading, 16 December). Every lay of a Buff on another Sprite and every forecast of one reads it.
func buffs_reach(by: Foe, o: Foe) -> bool:
	return o == by or not shuts_buffs(o)


## Every Enforced of this machine's Drone taken off the Sprite it is on: its drone goes home. Under
## Peacekeeper II (Effects.enforced_lingers, Ryan, 16 December) the Sprite keeps it on its stacks,
## no longer the Drone's (left_source), until they run out (_enforced_runs_down).
func _recall_drone(ms: MechState) -> void:
	var src := drone_source(ms)
	var keeps := Effects.enforced_lingers(ms.unit) > 0
	for foe in field_foes():
		if keeps:
			for m in foe.modifiers:
				if m.id == "enforced" and m.source == src:
					m.source = left_source(ms)
		else:
			foe.modifiers = foe.modifiers.filter(func(m) -> bool: return not (m.id == "enforced" and m.source == src))


## The damage a Sprite intends this round as a machine's Drone reads it (Ryan, 14 December: "the Sprite
## with the highest damage intent this round"; of a hit at every Frame, "Total damage, yeah"): its
## blow as its intent shows it (foe_blow: its statuses and the rallies on their way to it) times its
## strikes, times the Frames it lands on for a blow at every Frame; nothing for a move that lands no
## blow or a Sprite that shows no intent (a stun holding, no Frame to land on). Read without this
## machine's own Enforced, so its Drone weighs what each would deal were it not there, and never
## leaves a Sprite for the damage its own Enforced takes off it, the one it left there under Peacekeeper
## II among them.
func drone_intent(ms: MechState, foe: Foe) -> int:
	if foe == null or not foe.alive() or not foe.shows_intent() or not Foe.is_attack_action(foe.action):
		return 0
	var src := drone_source(ms)
	var left := left_source(ms)
	var own: Array = []
	for k in range(foe.modifiers.size() - 1, -1, -1):
		if foe.modifiers[k].id == "enforced" and (foe.modifiers[k].source == src or foe.modifiers[k].source == left):
			own.push_front([k, foe.modifiers[k]])
			foe.modifiers.remove_at(k)
	var blow := foe_blow(foe)
	for pair in own:
		foe.modifiers.insert(int(pair[0]), pair[1])
	var frames := targetable_mechs(foe).size() if foe.hits_all() else 1
	return blow * foe.strikes() * frames


## The Sprite this machine's Drone attaches to as the round starts (_attach_drones), or the one it is
## on where it stays: the Sprite whose move this round deals the most (drone_intent), skipping one
## carrying a Ward (Ryan, 14 December: "Skip") and one the machine cannot reach (Phased's rule); on a
## tie with the Sprite it is on it stays, and else it takes the first in the strike order; with no
## Sprite intending damage it stays where it is (his "Yes" to both). [the pick, the Sprite a Ward kept
## it off (the one it would have taken), or null].
func drone_pick(ms: MechState) -> Array:
	var now := drone_of(ms)
	var best: Foe = null
	var most := 0
	var top: Foe = null
	var top_n := 0
	for foe in field_foes():
		if not foe.alive() or foe.rank < 0 or not reaches(ms, foe):
			continue
		var n := drone_intent(ms, foe)
		if n <= 0:
			continue
		if n > top_n or (n == top_n and foe == now):
			top = foe
			top_n = n
		if Effects.has(foe, "ward"):
			continue
		if n > most or (n == most and foe == now):
			best = foe
			most = n
	if best == null:
		return [now, null]
	return [best, top if top != best and top != null and Effects.has(top, "ward") else null]


## The White Rhino's Askari Enforcement Drone (Ryan, 14 December: "Round start: The drone attaches to
## the Sprite with the highest damage intent this round. While the drone remains attached, that Sprite
## gains Enforced"): as each round starts, once every Sprite has announced its move and its pick, each
## machine carrying a Drone, in the team's order, attaches its Enforcer where drone_pick says. Staying
## lays nothing again, but Peacekeeper II's stacks go back up (Ryan, 16 December: "Yes it should re-up to
## 2 if it stays put"); a move lifts its Enforced where it was, or under Peacekeeper II leaves it there on
## its stacks (_recall_drone), and lays it on its new Sprite: one stack, or the step's (Effects.
## enforced_lingers: "it gains Enforced 2 instead"), a Sprite it left last round taking the Drone's own
## at the step's stacks and never more. None for a machine wrecked or out of the fight (Swallowed): its
## Enforcer stays where it was, and under Peacekeeper II its stacks run down as the rounds end.
func _attach_drones() -> void:
	for ms in mechs:
		if not ms.alive() or paused(ms) or not Effects.flies_drone(ms.unit):
			continue
		var pick := drone_pick(ms)
		if pick[1] != null:
			log.append(Templates.say("log.ward_keeps_off", {"target": (pick[1] as Foe).display_name, "status": str(Effects.status_name("ward")), "name": ms.unit.display_name, "piece": Templates.say("log.enforcer")}))
		var to: Foe = pick[0]
		var stacks := Effects.enforced_lingers(ms.unit)
		if to == null:
			continue
		if to == drone_of(ms):
			if stacks > 0:
				_renew_enforced(ms, to, stacks)
			continue
		_recall_drone(ms)
		var left := left_source(ms)
		to.modifiers = to.modifiers.filter(func(o) -> bool: return not (o.id == "enforced" and o.source == left))
		var m := Effects.make(Effects.STATUS["enforced"], Effects.SKIRMISH, drone_source(ms))
		if m == null:
			continue
		m.stacks = maxi(1, stacks)
		m.decay = Effects.status_decay(Effects.STATUS["enforced"])
		Effects.grant(to, m)
		var said := str(Effects.status_name("enforced"))
		log.append(Templates.say("log.drone_attaches", {"name": ms.unit.display_name, "piece": Templates.say("log.enforcer"), "target": to.display_name, "status": Templates.say("term.stacks", {"n": m.stacks, "term": said}) if m.stacks > 1 else said}))


## Peacekeeper II's re-up (Ryan, 16 December: "Yes it should re-up to 2 if it stays put"): the Enforced
## of the Drone staying on its Sprite back to the step's stacks as the round starts, on a tie, with no
## Sprite intending damage, or with its Sprite the highest again alike.
func _renew_enforced(ms: MechState, foe: Foe, stacks: int) -> void:
	var src := drone_source(ms)
	for m in foe.modifiers:
		if m.id == "enforced" and m.source == src and m.stacks < stacks:
			m.stacks = stacks
			log.append(Templates.say("log.status_now", {"name": foe.display_name, "status": str(Effects.status_name("enforced")), "n": stacks}))


## Peacekeeper II's Enforced as each round ends (the White Rhino's, Ryan, 16 December: "Enforced gains:
## Round end: Reduce Enforced by 1. At 0 stacks, remove Enforced"): every Enforced a machine with the
## step laid, on the Sprite its Drone is on and on one it has left, loses a stack, and goes at none. The
## Drone's own is back up as the next round starts while it stays (_attach_drones: "Yes it should re-up
## to 2 if it stays put"), so it runs out on a Sprite the Drone has left, a round after it left: two
## Sprites carry it for that round ("The spirit of the change is to allow 2 Enforced targets at once").
func _enforced_runs_down() -> void:
	for foe in field_foes():
		var out := false
		for m in foe.modifiers:
			if m.id == "enforced" and enforced_lingers_by(m.source) > 0:
				m.stacks -= 1
				out = out or m.stacks <= 0
		if out:
			foe.modifiers = foe.modifiers.filter(func(m) -> bool: return not (m.id == "enforced" and m.stacks <= 0))
			log.append(Templates.say("log.loses", {"name": foe.display_name, "status": str(Effects.status_name("enforced"))}))


## The stacks the machine whose Enforced carries this source lays it at (Effects.enforced_lingers: its
## Drone's own, or one it has left), 0 for none and for a machine without Peacekeeper II.
func enforced_lingers_by(source: String) -> int:
	for ms in mechs:
		if source == drone_source(ms) or source == left_source(ms):
			return Effects.enforced_lingers(ms.unit)
	return 0


## Does this Sprite's Enforced run down as the rounds end (Peacekeeper II), its stacks its clock: any of
## it laid by a machine with the step. The chip counts it and the tip says so.
func enforced_ticks(foe: Foe) -> bool:
	if foe == null:
		return false
	for m in foe.modifiers:
		if m.id == "enforced" and enforced_lingers_by(m.source) > 0:
			return true
	return false


## The Magnetic Inversion Field's Resolve (the White Rhino's, Ryan, 14 December: "If the target has
## Enforced, it gains Suppressed"): its target, carrying Enforced (any Frame's), gains Suppressed as any
## Suppress lands (its immunity, a Suppress already holding, its Ward, its Numbed), after the use's
## hits and riders (its Sapped, its Lure), so a stun that lands spends the field's Sap with it (his
## "Your read is correct with my intent").
func _suppress_enforced(ms: MechState, target: Foe, through_ward: bool) -> void:
	if target == null or not target.alive() or not Effects.has(target, "enforced"):
		return
	var lays := Lays.new()
	lays.by = ms.unit.display_name
	lays.through_ward = through_ward
	_lay(target, "suppressed", 1, lays)
	_close_lays(lays)


## A wrecked Frame's Enforcer leaves the field with it (Ryan, 30 November, of the field it carried
## then: "If the Rhino leaves the field for any reason like wreck ... the tether should break"): its
## Enforced goes from its Sprite, or under Peacekeeper II stays there on its stacks as on any Sprite its
## Drone leaves (_recall_drone), running out as the rounds end. Read at every death check and as the
## round's end lands its burns.
func _release_drones() -> void:
	for ms in mechs:
		if ms.alive():
			continue
		var src := drone_source(ms)
		for foe in field_foes():
			var held := false
			for m in foe.modifiers:
				held = held or (m.id == "enforced" and m.source == src)
			if not held:
				continue
			if Effects.enforced_lingers(ms.unit) > 0:
				for m in foe.modifiers:
					if m.id == "enforced" and m.source == src:
						m.source = left_source(ms)
			else:
				foe.modifiers = foe.modifiers.filter(func(m) -> bool: return not (m.id == "enforced" and m.source == src))
			log.append(Templates.say("log.let_go", {"name": ms.unit.display_name, "piece": Templates.say("log.enforcer"), "target": foe.display_name}))


## The machine whose drill is in this foe, or null (Effects.DRILL_STATUSES by its source).
func driller_of(foe: Foe) -> MechState:
	for m in foe.modifiers:
		if Effects.DRILL_STATUSES.has(m.id):
			for ms in mechs:
				if drill_source(ms) == m.source:
					return ms
	return null


## The drills at work, as the foes' turn starts and before their side's opening (the Mole's; Ryan,
## 24 November: "Turn Start: Gain 1 Brittle and Pinned. Then, take 1 damage and drain 5 Momentum from
## the Mole. If 0 Momentum, remove and return to the Mole"; "The take 1 is a blow"): each foe carrying
## a drill's form gains what its tick lays (Applied Momentum's Brittle and the Pinned that holds it,
## the Glacial Mole's Cryo and Frozen, the Magma Mole's Ablate and the Seared that holds it), then
## takes its plain blow (_land_plain: its Brittle adds, its armour and a Barrier from its last turn
## take it, no Shock read), then the drill drains its machine's Momentum; at
## none the mark goes and the drill comes home. Before the opening, so the Pinned it lays holds the
## Brittle the opening would halve. A drilled foe that falls takes the mark with it. The drill's
## form is a status its foe carries, so it works on a Phased foe as on any (reaches: what a unit
## carries is its own); what passes between the drill and its machine, the Momentum drained and
## the homecoming, is the machine's own drill's, whichever of the two is Phased.
func _drill_ticks() -> void:
	for foe in field_foes():
		if outcome != Outcome.NONE:
			return
		if not foe.alive():
			continue
		var mark: Effects.Modifier = null
		for m in foe.modifiers:
			if Effects.DRILL_STATUSES.has(m.id):
				mark = m
		if mark == null:
			continue
		var tick: Dictionary = mark.effects[0] if not mark.effects.is_empty() and mark.effects[0] is Dictionary else {}
		var by: MechState = null
		var at := int(tick.get("mech", -1))
		if at >= 0 and at < mechs.size():
			by = mechs[at]
		var marks := Lays.new()
		var lays: Dictionary = tick.get("lays", {})
		for sid in lays:
			_lay(foe, str(sid), int(lays[sid]), marks)
		_close_lays(marks)
		var blow := int(tick.get("blow", 0))
		if blow > 0:
			var before := foe.hp
			var dealt := _land_plain(foe, blow, 0, "")
			log.append(Templates.say("log.hit", {"by": Templates.say("log.drill_of", {"name": by.unit.display_name}) if by != null else Templates.say("log.drill"), "target": foe.display_name, "n": blow, "result": Templates.say("log.hp_loss", {"n": clampi(dealt, 0, maxi(0, before))})}))
		var left := 0
		if by != null:
			var drain := int(tick.get("drain", 0))
			Effects.spend_stacks(by.unit, "momentum", mini(drain, Effects.stacks_of(by.unit, "momentum")))
			left = Effects.stacks_of(by.unit, "momentum")
			log.append(Templates.say("log.drill_drains", {"target": foe.display_name, "name": by.unit.display_name, "status": str(Effects.status_name("momentum")), "n": left}))
		if left <= 0:
			Effects.remove(foe, mark.id)
			if by != null:
				Effects.remove(by.unit, "drill_out")
				log.append(Templates.say("log.drill_home", {"name": by.unit.display_name, "target": foe.display_name}))
		_turn_death_check()


## The hits a use lands, in the order they land, each a place of its own on the screen: every strike,
## the sword's hit again after each (Effects.strike_again), then the Ricochet's. The one order _hit
## lands and a read of a use ahead counts (use_gains).
## Ricochet (the Skua's, Ryan, 12 November: "After firing a weapon, it hits the primary target 1 more
## time per stack"; 25 November, of its four reads: buffs "yes-no-no-yes", with "riders on skua ...
## has plenty of abuse cases without being able to stack Brittle to infinity"): once the weapon's
## strikes are done, a hit of 1 more a stack at the target alone, Targeted. Each is the Frame's, never
## the weapon's: its number 1 in place of the entry's, the firer's pipeline on it (its buffs, passives
## and modules), the foe's own Brittle, Armour and Barrier; nothing of the weapon, so no damage rule
## it prints (its finish, its reads), no Ignores Armour or Barrier, no rider, no passive's lay, no
## spill and nothing into a Mine. Read as the spend begins, so a stack the spend earns bounces none
## of it. A reach over every foe targets the field (Ryan, 12 November: "Target all shouldn't need a
## target in the same way that sweep didn't"; 24 November: "should probably be coded as none are
## targeted, since its targeting the field. Important semantics"): no hit of it is aimed at a foe,
## the one the die was dropped on included, so it doubles and spends no Shock and lands no next
## strike's add, and with no target neither the hit again nor a Ricochet follows. Its Chain pings as
## any use's does, and its Mine goes on the foe the die was dropped on.
func hit_order(ms: MechState, f: Face, target: Foe) -> Array[int]:
	var everyone := f.reach == Face.Reach.EVERY_FOE
	var again := 0 if everyone else Effects.strike_again(ms.unit, f, target)
	var bounces := Effects.stacks_of(ms.unit, "ricochet") if f.is_weapon() and not everyone else 0
	var order: Array[int] = []
	for s in range(maxi(1, f.strikes)):
		order.append(HIT_STRIKE)
		if again > 0:
			order.append(HIT_AGAIN)
	for b in range(bounces):
		order.append(HIT_BOUNCE)
	return order


## One weapon's or debuff's hits on its target, shared by every spend at a foe (the plain one, the
## salvo) and a burst of lights, and paying for none of it: every strike is its own blow (its own number,
## its keywords and passives), landing on every foe the component reaches; then its Resolve: the
## riders every hit queued (_queue_riders, each through _lay), the hopper's loads, the moves it turns
## (_turn_foes), and what it laid told once (_close_lays). The death check and what the spend pays
## are its caller's (_finish_hits). With `lit`, a burst of lights (_burst_lights) and no target: a
## strike a lit slot, each on that light's own footprint (light_reach), none of them Targeted.
func _hit(ms: MechState, f: Face, target: Foe, lit: Array = []) -> Hits:
	var h := Hits.new()
	h.reach = reach_of(ms, f)
	h.aimed_back = target != null and target.rank == 1
	var touched: Array = []    # every foe the blows reached, felled or not, for Shock, Expose, Lure and Disrupt
	var rs := Lays.new()       # what the hits lay, landed at the use's Resolve
	rs.by = ms.unit.display_name
	rs.through_ward = f.ignores_ward   # a piece that ignores Ward lays every mark of its use through one
	# A vent-on-fire attack fires the machine's whole heat into the blow: its bonus is read now and
	# the gauge emptied before the strikes land.
	var fired := heat_bonus(ms, f) + shield_bonus(ms, f)
	h.fired = fired
	_scale_now = Effects.heat_damage_multiple(ms.unit, ms.heat, ms.heat_max)   # its heat scale, at the heat it holds before a shot fires it (the Whip Scorpion's Death Ray)
	var loads := hopper_loads(ms.unit, f)   # the Ore this spend empties from the hopper, a strike each, read once too
	var own := fired   # what the entry prints from its firer, on every blow of the spend
	var damaged: Array = []    # every foe the blows took HP off, for the hopper's loads (Ryan, 31 October: "per foe damaged")
	h.vented_all = ms.heat if f.vents_all else 0
	if f.vents_all:
		ms.heat = 0
	# A gun that fires its whole shield (the Shield-burner Cannon since 18 November): the shield goes to
	# nothing before the strikes, broken, as any shield a spend of its own takes to nothing is (Ryan:
	# "Yes, same answer as 1 now. Breaks the shield").
	if f.spends_shield and ms.unit.shield > 0:
		log.append(Templates.say("log.fires_shield", {"name": ms.unit.display_name, "n": ms.unit.shield, "fired": fired}))
		ms.unit.shield = 0
		_note_break(ms)
	# Every foe one strike reaches (a Spread's neighbours, a Penetrate's column, every foe for a
	# reach over them all), the same for each strike, since a kill clears its slot only after the
	# spend.
	var hit: Array[Foe] = []   # the strike's own footprint, as far as its machine reaches: Chain's conductors are struck apart, after it (below)
	var shapes := {}           # the shape each foe past the target stands in, for its number
	var lit_reach: Array = []  # a burst of lights: each light's foes and their shapes, a strike each, every foe of them judged once
	if lit.is_empty():
		hit = ridden_by(f, target, ms)
		shapes = area_shapes(f, target, ms)
	else:
		for slot in lit:
			var lr := light_reach(f, slot, ms)
			lit_reach.append(lr)
			for foe in lr["foes"]:
				if not hit.has(foe):
					hit.append(foe)
	# The offhand's riders (the Macaque's, Ryan, 19 November; "I had intended for everything to
	# apply riders"; on its weapons alone since 2 December): the rifle's blow on the foe to the
	# right of the target with every strike, its own blow beside an area's ("Two spreads on the
	# same weapon would combine, but the rifle buff is a different form"), and the sword's hit
	# again on the target after every strike, its number the share it says of the strike's blow,
	# rounded down. A reach over every foe has no one target, so
	# neither rides it. Neither follows a Ricochet's hit, the entry's strikes alone setting them off.
	var everyone := f.reach == Face.Reach.EVERY_FOE or not lit.is_empty()   # no hit Targeted: a reach over every foe targets the field, a burst of lights its slots
	var side := 0 if everyone else Effects.side_strike(ms.unit, f, target)
	var right: Foe = right_of(target, ms) if side > 0 else null
	var again := 0 if everyone else Effects.strike_again(ms.unit, f, target)
	var pen_stuns := Effects.penetrate_stuns(ms.unit, f, target)   # Penetrate's hit Suppresses the Sprite it lands on (Unstoppable II)
	# What the hit judges on each foe it reaches, before it lands (_judge): its machine's lays,
	# the foe's own reads and the gates, once, as the die is spent.
	var judging: Array[Foe] = hit.duplicate()
	if right != null and not judging.has(right):
		judging.append(right)
	var judged := _judge(ms, f, judging)
	var lays: Dictionary = judged["lays"]
	var reads: Dictionary = judged["reads"]
	var shut: Dictionary = judged["shut"]
	var landed_as: Dictionary = judged["landing"]
	var judged_hp: Dictionary = judged["hp"]   # each foe's HP as the hit judged it, for a condition on it
	var riders: Array[Callable] = rs.queued
	rs.doubled = Effects.stack_multiplier(ms.unit, f, target)
	var hit_heat := Effects.hit_heat(ms.unit, f, target)   # the heat each hit gives its machine (the Incinerator's)
	var spend_heat := Effects.hit_heat(ms.unit, f, target, true)   # and what it gives once a spend, on the spend's first hit
	var spend_heated := false   # that heat given: once a spend
	var split := maxi(1, f.split)    # a split: the hits it doubles, each base halved (Effects.split_of; the Split-cycle Breech, a module)
	# One shape of weapon (Sweep, the one multi-target mode, went on 12 November): its hits all on
	# the target, an area's shape riding each, every hit's riders, then the death check.
	var struck_once := {}            # every foe a blow of the spend has met, for what a foe reads on its first
	var blocked := 0                 # the weapon's blows a living foe's armour or Barrier took whole (on_blocked)
	var order: Array[int] = []   # the hits in the order they land, each a place of its own on the screen
	if lit.is_empty():
		order = hit_order(ms, f, target)
	for slot in lit:
		order.append(HIT_STRIKE)   # a light a strike, laid order, with no hit again and no Ricochet: no target
	var spread := hit                # the foes a strike reaches and the shapes they stand in, for the strikes between the hits on the target alone
	var spread_shapes := shapes
	var strike := -1                 # the entry's own strike a hit belongs to
	for at in range(order.size()):
		var step: int = order[at]
		var bounce := step == HIT_BOUNCE
		var echo := step == HIT_AGAIN
		if step == HIT_STRIKE:
			strike += 1
		if bounce or echo:
			var only: Array[Foe] = [target]
			hit = only
			shapes = {}
		elif not lit_reach.is_empty():
			hit = lit_reach[strike]["foes"]   # the light's own footprint
			shapes = lit_reach[strike]["shapes"]
		else:
			hit = spread
			shapes = spread_shapes
		var heat := f.heat if at == 0 else 0
		# The blow's order (Ryan, 28 October), the target first:
		# the entry's number and what it prints from its firer (the heat Vents all fired, the
		# hopper's loads), a split's halving of that base (Ryan, 7 November: "base
		# weapon damage is halved"), then the firer's pipeline, every live modifier's adds,
		# multiplies and floors in that order, its conditions read on that foe; then that foe's own
		# reads, flat (_foe_reads): "the spirit of buffs and riders is they happen after".
		# A Ricochet's strike is 1 where the entry's number and its reads of the foe would stand. The
		# sword's hit again is a strike of its own (Ryan, 19 November: "it should be based on the base
		# damage, then its own math applied, just like a multi-strike weapon"; "Base 4 -> treat like a
		# 4,2 weapon (two strikes)", "Base 2x2 -> treat like a 2,1,2,1"): its number the share it says
		# of the strike's own, rounded down, then the firer's pipeline and the entry's reads of the foe
		# as any later strike's, so a buff on one strike never lands on the other.
		var number := split_share(f.power + own, split)
		if bounce:
			number = 1
		elif echo:
			number = floori(number * again / 100.0)
		var ctx := _zapped(_judged(judged_hp, target))
		if bounce:
			ctx["plain"] = true   # a Ricochet's hit: none of the entry's own damage rules (Effects.attack)
		if at == 0 and not everyone:
			ctx["first_blow"] = true   # the spend's first blow, its first strike's on its target (the strike order): a next strike's add lands on it alone (the Parry's return); a reach over every foe has no target for it
		var modded := hit_number(ms, f, number, target, ctx, 0 if bounce else _foe_reads(f, reads, target, not struck_once.has(target)), heat)
		var dmg: int = modded["damage"]
		if at == 0:
			h.heat += modded["heat"]   # heat is paid once a spend, every modifier's with it (the rules: a blow)
		h.vent += modded["vent"]
		var landed := dmg
		# Area by shape, numbered (Ryan, 28 October; the half retired): every other foe the strike
		# reaches takes its shape's number (Spread's, Penetrate's, Chain's on a Shocked
		# conductor, whose Shock stands, no strike being aimed at it) in place of the roll,
		# through the same order, the firer's modifiers on it and its own reads. Every blow of the
		# strike is read before any lands, so no blow of it reads what another did.
		var blows := {}
		for foe in hit:
			var actx := _zapped(_judged(judged_hp, foe))
			blows[foe] = dmg if foe == target and not everyone else _area_blow(ms, f, int(shapes.get(foe, AREA_ALL)), foe, own, split, actx) + _foe_reads(f, reads, foe, not struck_once.has(foe))
		# Every blow of the strike in the strike order, [foe, its blow, the shape it stands in] (Ryan,
		# 19 November: "Spread always computes before Penetrate, and Penetrate computes before
		# Rifle"): the target, Spread's left and right, Penetrate's other rank, then the rifle's blow
		# on the foe to the right, a blow of its own on a foe an area of the strike reached too, then
		# Chain's arcs, which follow the impact.
		var landings: Array = []
		for foe in hit:
			landings.append([foe, blows[foe], int(shapes.get(foe, 0))])
		if step == HIT_STRIKE and right != null:
			var first_right := not struck_once.has(right) and not hit.has(right)
			var sctx := _zapped(_judged(judged_hp, right))
			landings.append([right, _side_blow(ms, f, side, own, split, right, sctx) + _foe_reads(f, reads, right, first_right), AREA_SIDE])
		for landing_at in landings:
			var foe: Foe = landing_at[0]
			var shape: int = landing_at[2]
			var was_alive := foe.alive()
			var hp_before := foe.hp
			var first := not struck_once.has(foe)   # the foe's first blow of the spend
			struck_once[foe] = true
			var rides := not bounce   # a Ricochet's hit carries nothing of the weapon: no rider, no lay, no spill (Ryan, 25 November)
			var into_mine := foe == target and not everyone and rides   # the blow on the spend's target: its riders are the Mine's too
			var struck := foe == target and not everyone   # a strike aimed at this foe, never a blow that only reaches it, nor one of a reach over every foe
			if not h.reached.has(foe):
				h.reached.append(foe)
			var blow: int = landing_at[1]
			# Spillover (Overwhelm until 6 October): damage past the kill of a front-rank foe carries
			# into the foe behind it (_spill). A massive foe fills its column: nothing is behind it.
			var spills := f.spills and rides and foe.rank == 0 and not foe.is_massive()
			var taken := 0   # what the foe takes of the blow, nothing for a corpse a later strike spills past
			if spills and not was_alive:
				# A later strike on a foe an earlier strike of this spend killed (Ryan, 15 October:
				# "All its damage or subsequent strikes spill over"): the fallen foe takes nothing
				# more, its armour included, and the strike's whole number goes on behind it; with
				# nothing standing there, it is lost. The blow's record counts it whole, as it
				# counts the killing strike's excess. Its riders land on the corpse as any hit's do
				# (the audit's eighth bug, 8 November: a Wild Boar's ×2 Brittle 1 that kills with its
				# first strike leaves Brittle 2).
				if struck:
					_note_blow(foe, at, 0, "ricochet" if bounce else ("again" if echo else "strike"))   # the shot lands on the corpse before it spills
				_spill(ms, f, foe, blow, hit, at, not f.is_debuff())
				if foe == target:
					landed = blow
			else:
				# What the foe takes of the blow: its own statuses read last (its Brittle adds to a
				# weapon's blow, a strike of 0 included: Ryan, 25 October; a Shocked foe takes the
				# strike aimed at it double, spending the shock, while a blow that only reaches it, an
				# area's or a Chain's arc, neither doubles nor spends it: Ryan, 29 October), then its armour comes off, flat,
				# so small blows bounce off a braced foe the way they do off a heavy machine; a
				# piece that ignores armour meets none (Foe.armour_for). Every blow is recorded, one on a
				# foe an earlier hit of the spend felled included, so the screen shows every hit and
				# shot land (Ryan, 7 November: "Anything truncated confuses the player").
				var landing := _land_blow(foe, blow, ms.unit, not f.is_debuff(), struck, foe.armour_total() if bounce else foe.armour_for(f), at, ("ricochet" if bounce else ("again" if echo else "strike")) if struck else "area", bounce or not f.ignores_barrier)   # a Ricochet's hit meets the foe's own Armour and Barrier
				taken = int(landing["taken"])
				var foe_armoured := int(landing["armoured"])
				var barred := bool(landing["barred"])
				if was_alive and not f.is_debuff() and taken == 0 and (barred or foe_armoured > 0):
					blocked += 1   # a blow its armour or its Barrier took whole, every foe's and every strike's
				if was_alive and taken > 0 and not damaged.has(foe):
					damaged.append(foe)
				var eaten := int(reads.get(foe, [0, 0])[1]) if first else 0   # each foe struck eats its own, on its first blow
				if eaten > 0:
					Effects.remove(foe, f.consumes)
					log.append(Templates.say("log.consumes_on", {"name": ms.unit.display_name, "n": eaten, "status": str(Effects.status_name(f.consumes)), "target": foe.display_name, "bonus": eaten * f.per_consumed}))
				if was_alive:
					h.dealt += clampi(taken, 0, maxi(0, hp_before))
				if foe == target:
					landed = taken
					h.armoured += foe_armoured
				# A weapon's strike aimed at the foe spends a shock, even one that deals nothing (Ryan,
				# 25 October: "The important part is that it was a damaging weapon"; 29 October: "when
				# targeted and struck by a weapon"); equipment (a lure, a probe) and a blow that only
				# reaches the foe leave it standing.
				if not f.is_debuff() and struck and Effects.remove(foe, "shocked"):
					log.append(Templates.say("log.shock_barred", {"name": foe.display_name, "status": str(Effects.status_name("shocked")), "barrier": str(Effects.status_name("barrier"))}) if barred else Templates.say("log.shock_lands", {"name": foe.display_name, "status": str(Effects.status_name("shocked")), "n": blow}))
			# The heat a hit gives its machine (hit_heat), landed with the hit's riders and ahead of its
			# lays, so a lay that reads Overheated reads the heat the hit brought. Once a spend (the
			# Whip Scorpion's Incinerator, Ryan, 24 November: "Resolve: Gain 1 heat and apply 1 Ablate.
			# If Overheated, apply 3 Ablate instead"; "It should apply to everything hit, not just the
			# target"): its heat with the spend's first hit, its lay with each Sprite's first. A Chain's
			# ping is no hit of the spend's (Resolve, after the strikes), so it gives none.
			var first_hit := first
			var hh := hit_heat
			if not spend_heated:
				hh += spend_heat
				spend_heated = true
			if hh > 0:
				riders.append(func() -> void:
					if ms.alive():
						_add_heat(ms, hh, -1, true)
						h.hit_heated += hh)
			# The killing strike: what it had past the kill carries on.
			if spills and was_alive and not foe.alive():
				_spill(ms, f, foe, taken - hp_before, hit, at)
			# Every rider lands on the foe its strike struck, felled or not (Ryan, 3 November: "the
			# point is to show that the riders hit, AND it dies"; death is the spend's last check, so
			# the preview shows them beside the skull and no trigger goes unfired).
			# When Hit, on the Sprite: a weapon's hit cashes its Cryo (Cryo's own rule).
			# Cryo (20 October): a weapon's hit spends every stack the foe carries (Ryan, 25
			# October), and the hitter cools for them once the spend's own heat has landed (below);
			# equipment spends none. The blow's own Cryo lands with the riders, so a spend never
			# eats what it lays.
			if was_alive and not f.is_debuff() and Effects.has(foe, "cryoed"):   # the weapon's own hit cashes it
				h.thawed += Effects.stacks_of(foe, "cryoed")
				if Effects.has(foe, "frozen"):
					# Frozen (the Glacial Mole's, Ryan, 24 November): the hitter cooled as ever, the Cryo
					# kept, a Numbed spent in its place if the foe has one, and Frozen gone.
					if Effects.has(foe, "numbed"):
						Effects.spend_stacks(foe, "numbed", 1)
					Effects.remove(foe, "frozen")
					log.append(Templates.say("log.frozen_keeps", {"name": foe.display_name, "status": str(Effects.status_name("frozen")), "cryo": str(Effects.status_name("cryoed"))}))
				else:
					Effects.remove(foe, "cryoed")
			# Hit By Weapon, on the Sprite: its Aftershock brings another hit (the Giant Sloth's lights,
			# Ryan, 30 November: "Take another hit equal to 2 damage per stack of Aftershock"; "hit by
			# weapon works, i want it to synergize with other hit effects"), after the weapon's. A
			# Ricochet's hit is the Frame's, never the weapon's, so it brings none.
			if was_alive and rides and not f.is_debuff():
				_aftershock(foe, at)
			# What the hit lays, queued for the use's Resolve in the order the riders land (_queue_riders),
			# as its keywords land on this Sprite (_judge: a keyword under a condition where a line of it
			# holds, at the sum of the lines that do).
			if rides:
				_queue_riders(ms, f, landed_as.get(foe, f), foe, into_mine, shut, lays.get(foe, []), first_hit, rs, h, foe == target)
				# Penetrate's hit Suppresses the Sprite it lands on (the Wild Boar's Unstoppable II, Ryan, 3
				# December: "Suppress targets hit with Penetrate"; "only the back rank guy"), a rider of
				# the hit through the one path, landing at the use's Resolve.
				if shape == AREA_COLUMN and pen_stuns:
					rs.queued.append(func() -> void: _lay(foe, "suppressed", 1, rs))
			if into_mine and f.has(Face.Keyword.CHAIN) and not f.is_debuff():
				h.mine["chain"] = int(h.mine["chain"]) + maxi(0, f.chain)   # every hit's arc number
			if not touched.has(foe):
				touched.append(foe)   # every foe the blows reached, felled or not: Shock, Expose, Lure and Disrupt land on it below
		h.total += landed
	# Chain at Resolve (Ryan, 24 November: "The under-armour ping is simpler. Resolve: All Sprites
	# with Shock, Static, or Sonic Needle lose {N} HP"): once a use, whatever its reach or strikes,
	# before its own riders land, so a Shock or a needle the use lays conducts none of it (_chain_ping).
	if f.has(Face.Keyword.CHAIN):
		_chain_ping(ms.unit.display_name, f.number_of(Face.Keyword.CHAIN), _next_beat() if not _enemy_acting else 0, ms)
	# Riders land after the hits (Ryan, 3 November: "a multi-hit weapon with Shock would apply it
	# after both hits ... Cryo should work the same way, resulting in 2 applications, not
	# apply-cash-apply-cash, and not hit-hit-apply once"; and "It should be standard, not
	# branching code"): every rider the hits earned, gathered above in the order the hits earned
	# them, lands now the hits are done, an application a hit on each hit's own foe, so nothing in
	# the hit cashes, feeds on or reads what it lays. Shock, Expose, Lure and Disrupt land below,
	# after the blow, as they did.
	_land_queued(rs)
	if h.hit_heated > 0:
		_log_change(ms.unit.display_name, Templates.say("log.heat_gain", {"n": h.hit_heated}), Templates.say("log.its_hits"))
	# The hopper (11 October; the Ore Hopper, 31 October): a shot that fires it spends the loads
	# it took; then each foe the spend's blows damaged puts loads in, after the blow, so a claw
	# never feeds the shot it is part of: a weapon's own number where it prints one, the passive's
	# for any other weapon, never past the hopper's cap. The Ore's armour follows the loads' worth
	# both ways (Effects._plate).
	if loads > 0:
		Effects.spend_loads(ms.unit, loads)
		log.append(Templates.say("log.hopper_empty", {"name": ms.unit.display_name, "n": loads, "status": str(Effects.status_name("hopper"))}))
	h.damaged = damaged.size()
	var per_foe := hopper_fill_of(ms.unit, f)
	if per_foe > 0 and not damaged.is_empty():
		var n := Effects.add_loads(ms.unit, per_foe * damaged.size())
		if n > 0:
			_log_change(ms.unit.display_name, Templates.say("log.status_gain", {"n": n, "status": str(Effects.status_name("hopper"))}))
	_turn_foes(ms, f, touched, landed_as)
	_close_lays(rs)
	if blocked > 0:
		_blows_blocked(ms, blocked)
	if f.has(Face.Keyword.DISRUPT):
		h.mine_flag(Face.Keyword.DISRUPT)   # a Mine's blast turns the moves it meets too
	return h


## One blow of a hit landing on a foe, a strike's, an area's, an arc's or a spill's: what the foe
## takes of `blow` (Effects.damage_taken: its own statuses read last, a `weapon`'s blow taking its
## Brittle even at 0, a Shocked foe's double on a weapon's strike `aimed` at it), a Barrier taking a
## weapon's blow whole (28 October), then its `armour`, flat; off its HP and recorded for the
## screen as `kind` in `strike`. Returns {taken: what came off its HP, armoured: what the armour
## took, barred: whether a Barrier took it}.
func _land_blow(foe: Foe, blow: int, by: Unit, weapon: bool, aimed: bool, armour: int, strike: int, kind: String, eats := true) -> Dictionary:
	var t := hit_taken(foe, blow, by, weapon, aimed, armour, eats)   # a piece that ignores Barrier passes it by (the Inertia Drill's)
	if bool(t["barred"]):
		_barrier_eats(foe, weapon)   # it pops; the hit's riders land all the same
	foe.hp -= int(t["taken"])
	_note_blow(foe, strike, int(t["taken"]), kind, weapon)
	return t


## A hit no use makes on a Sprite (the text standard's rule 40: a Mine's blast, the spill past a kill,
## the drill's tick): its number alone, no Frame's bonus and no Shock read,
## meeting the Sprite's own Brittle, a Barrier and its Armour (hit_taken), off its HP; nothing on a
## Guarded core, as every hit there. `kind` records it for the screen in `strike`, where a use is under
## way; a drill's tick, on the Sprite's own turn, records nothing. Returns what came off its HP.
func _land_plain(foe: Foe, n: int, strike: int, kind: String) -> int:
	if foe == null or n <= 0:
		return 0
	var t := plain_hit(foe, n)
	if bool(t["barred"]):
		_barrier_eats(foe, true)   # it pops
	foe.hp -= int(t["taken"])
	if not kind.is_empty():
		_note_blow(foe, strike, int(t["taken"]), kind)
	return int(t["taken"])


## A hit no use makes on a Sprite (the rules' rule 40: "brings its number alone and meets the Sprite's
## own Armour"), through its Brittle, a Barrier and its armour: what it takes (hit_taken's). The one
## reading of such a hit, _land_plain's and the bot's (a spill's).
static func plain_hit(foe: Foe, n: int) -> Dictionary:
	return hit_taken(foe, n, null, true, false, foe.armour_total(), true)


## A hit's number on a Sprite before its defences (the blow's order, Ryan, 28 October): `number`, a
## split's share already taken, through the firer's pipeline on this Sprite (Effects.attack, read
## with `ctx`), then the Sprite's own reads, flat (`reads`: its missing HP, and on its first hit of
## the use a consumer's stacks). With `heat`, the heat the use adds through the firer's modifiers.
## The hit itself, the die and the bot all read a hit's number here: {"damage", "heat", "vent"}.
static func hit_number(ms: MechState, f: Face, number: int, foe: Foe, ctx: Dictionary = {}, reads: int = 0, heat: int = 0) -> Dictionary:
	var modded := Effects.attack(ms.unit, f, number, heat, foe, ctx)
	return {"damage": int(modded["damage"]) + (0 if f.is_debuff() else reads), "heat": modded["heat"], "vent": modded["vent"]}


## What a Sprite takes of a hit's number, its own read last (the blow's order): its Brittle and its
## own statuses (Effects.damage_taken; a Shocked Sprite takes a weapon's hit `aimed` at it double),
## a Barrier taking a weapon's hit that would deal damage whole where `barrier` lets it meet one
## (Ryan, 29 November: "When Hit: If the hit would deal damage, negate the damage, then remove
## Barrier"), then its Armour (`armour`), flat. Read alike by the hit (_land_blow, which applies it),
## the die and the bot; nothing changes here. {"taken", "armoured", "barred"}.
static func hit_taken(foe: Foe, n: int, by: Unit, weapon: bool, aimed: bool, armour: int, barrier: bool) -> Dictionary:
	var taken := Effects.damage_taken(foe, n, by, weapon, aimed)
	var barred := barrier and weapon and taken > 0 and Effects.has(foe, "barrier")
	if barred:
		taken = 0
	var armoured := mini(taken, armour)
	return {"taken": taken - armoured, "armoured": armoured, "barred": barred}


## The end of a spend's hits, in the spend's order (Ryan, 7 November: the hits and their riders,
## the death check, the spend's end): told (_tell_hits), the death check, then what the
## spend pays (_pay_hits, `pays` one of Pays).
func _finish_hits(mech_index: int, ms: MechState, f: Face, target: Foe, h: Hits, pays: int) -> void:
	_tell_hits(mech_index, ms, f, target, h, pays)
	# The death check (Ryan, 7 November), once the hits and their riders are done: a kill clears
	# its slot (Ryan, 22 September: burning a hole through the front opens the
	# back rank to direct fire), and what it brings back waits for the spend's end. Indirect fire
	# at the front rank costs its firer nothing (danger close retired with the stock pass, 22 October).
	_clear_dead()
	_pay_hits(ms, f, h, pays)
	# What damaging a foe earns the machine (on_damage; the Skua's stack of Ricochet, once a round
	# by its own gate): after the spend that did it, so none of that spend's shots bounce off it.
	if h.damaged > 0 and f.is_weapon() and ms.alive():
		_fired(ms, Effects.fire(ms.unit, "on_damage"), Templates.say("log.on_damage"))


## The hits told: the screen's last roll and the log's line, then the heat Vents all fired into
## them.
func _tell_hits(mech_index: int, ms: MechState, f: Face, target: Foe, h: Hits, pays: int) -> void:
	if target == null:
		log.append(Templates.say("log.lights_deal", {"name": ms.unit.display_name, "n": h.dealt}))   # a burst of lights, its own record for the screen (light_bursts), no last roll
		return
	last_roll = {"mech": mech_index, "target": target, "final": h.total, "tags": f.tags.duplicate()}
	var hit := {"by": ms.unit.display_name, "target": target.display_name, "n": h.total + h.armoured}
	if f.is_debuff():
		log.append(Templates.say("log.hit_bare", hit))   # equipment deals none
	elif h.total + h.armoured <= 0:
		log.append(Templates.say("log.hit_none", hit))   # a Barrier took it, told as it did
	else:
		hit["result"] = Templates.say("log.hp_loss", {"n": h.total})
		if h.armoured > 0:
			hit["result"] = Templates.say("log.cause", {"result": hit["result"], "cause": Templates.say("log.armour")}) if h.total > 0 else Templates.say("log.blocked", {"cause": Templates.say("log.armour")})
		log.append(Templates.say("log.hit", hit))
	if h.vented_all > 0:
		log.append(Templates.say("log.fires_heat", {"name": ms.unit.display_name, "n": h.vented_all, "fired": h.fired}))


## What a spend pays for its hits once its death check is done, in order: the runner's reach tally
## (a lure or a probe deals nothing and is no spend of damage; a burst of lights tallies its damage,
## its heat its use's), the heat the firer's modifiers vent, the spend's heat as `pays` says (Pays: the gauge takes
## the hits'; the forge took the gun's own in ammo, the salvo's included, a foe's debuff still
## heating it, Ryan, 8 November: "scorch affects the actual heat bar, not the ammo cost"; a burst
## of lights pays neither, both paid as it fired), the Shrapnel Recuperator's casings (ammo back for every foe
## its blows reached), and the Cryo its hits spent, cooling the hitter once its heat has landed.
func _pay_hits(ms: MechState, f: Face, h: Hits, pays: int) -> void:
	if f.power > 0:
		_tally_reach(h.reach, h.dealt, h.aimed_back, 0 if pays == Pays.FREE else h.heat)
	if h.vent > 0 and pays != Pays.FREE:
		ms.heat = maxi(0, ms.heat - h.vent)
	var heat := h.heat
	if pays == Pays.AMMO:
		heat = Effects.debuff_heat(ms.unit, f)
	elif pays == Pays.FREE:
		heat = 0
	_add_heat(ms, heat, ms.face_index)
	if f.ammo_per_foe_hit > 0 and ms.ammo_max > 0 and not h.reached.is_empty():
		_reload(ms, f.ammo_per_foe_hit * h.reached.size(), Templates.say("log.reload_casings"))
	if h.thawed > 0:
		var cooled := mini(ms.heat, h.thawed * cryo_cool())
		ms.heat -= cooled
		_log_change(ms.unit.display_name, Templates.say("log.heat_loss", {"n": cooled}), Templates.say("log.status_count", {"status": str(Effects.status_name("cryoed")), "n": h.thawed}))
	# A weapon that cools its own firer (the Nemesis's Knuckles of Fury, Ryan, 23 November: "It deals
	# damage and cools the Nemesis by 3"), once the spend's heat has landed.
	if f.self_vent > 0 and ms.alive():
		var eased := mini(ms.heat, f.self_vent)
		if eased > 0:
			ms.heat -= eased
			_log_change(ms.unit.display_name, Templates.say("log.heat_loss", {"n": eased}), entry_word(ms.unit, f))


## What a hit judges on each foe it reaches, read before it lands (the blow's order, Ryan, 28
## October): its machine's lays, judged alone (the funnel-web's Ambush, 18 October: a Suppress gun
## never feeds its own read), foe -> [[status id, stacks a hit, asks a weapon], ...]; the foe's
## own reads (the mechanics audit's 19), foe -> [the hull it is missing (the Coriolis's), the
## stacks a consumer eats on it (the Backdraft Charge's)], landed on its blow after the firer's
## pipeline, flat, beside its Brittle, the eaten stacks a point each on its first blow and gone as it
## lands; and the gates (the stock pass's engine, 22 October: the Suppression Battery's Suppress on
## a foe carrying Brittle), foe -> [keywords turned away], so a hit never opens its own gate. A
## weapon's hits judge once, at the spend.
func _judge(ms: MechState, f: Face, foes: Array) -> Dictionary:
	var lays := {}
	var reads := {}
	var shut := {}
	var landing := {}   # foe -> the entry as its keywords land on it (Effects.landing_face), where a condition changes it
	var hp := {}
	for foe in foes:
		var l := Effects.laid_statuses(ms.unit, f, foe)
		if not l.is_empty():
			lays[foe] = l
		reads[foe] = [f.missing_bonus(foe), Effects.stacks_of(foe, f.consumes) if not f.consumes.is_empty() else 0]
		hp[foe] = foe.hp   # the HP a condition on it reads for every blow of the hit (the Kite's opener, its lock's finish)
		var lf := Effects.landing_face(ms.unit, f, foe)
		if lf != f:
			landing[foe] = lf
			var turned_away: Array = f.keywords.filter(func(k: int) -> bool: return not lf.has(k))
			if not turned_away.is_empty():
				shut[foe] = turned_away
	return {"lays": lays, "reads": reads, "shut": shut, "hp": hp, "landing": landing}


## What an entry does past its blow, landed in the rider phase before the death check, on a
## target the hit felled too (Ryan, 7 November: "deal damage, then swap (in the rider phase),
## check death, end spend, and revive in the NEW spot, since the split/revive is attached to the
## unit, not the spot"): the Lorentz Contractor gathers every Mine onto the target, the Syrinx
## Drone detonates the target's (each after the spend's own Mine joined it), and the Swap moves
## the target and its `second`.
func _entry_effects(ms: MechState, f: Face, target: Foe, second = null) -> void:
	if target == null or target.rank < 0:
		return
	if f.suppress_enforced:
		_suppress_enforced(ms, target, f.ignores_ward)
	if f.gathers_mines:
		_gather_mines(ms, target, f.ignores_ward)
	if f.detonates:
		_detonate(ms, target)
	if f.swaps and second != null:
		_swap(target, second)
		# What the Swap carries lands on the foe traded with too (the Translocator's Shock: both
		# come out Shocked).
		if second is Foe and (second as Foe).alive() and f.has(Face.Keyword.SHOCK):
			var lays := Lays.new()
			lays.by = ms.unit.display_name
			lays.through_ward = f.ignores_ward
			_lay(second, "shocked", 1, lays)
			_close_lays(lays)


## The riders a use's hit lays on a Sprite, each as the entry says it as it lands there (`rf`,
## _judge's), queued for the use's Resolve in their order (RIDER_ORDER), every one through _lay; the
## passives' lays among them (`passive`, Effects.laid_statuses on this Sprite: the Ambush's Vitriol
## where a weapon hits, the needles), and each a Mine's too on the use's target. A keyword a condition
## turns away is told once a Sprite.
func _queue_riders(ms: MechState, f: Face, rf: Face, foe: Foe, into_mine: bool, shut: Dictionary, passive: Array, first_hit: bool, rs: Lays, h: Hits, on_target := true) -> void:
	if shut.has(foe) and foe.alive() and not rs.told_shut.has(foe):
		rs.told_shut[foe] = true
		for k in shut[foe]:
			log.append(Templates.say("log.keyword_gated", {"name": ms.unit.display_name, "keyword": Face.keyword_label(k), "target": foe.display_name, "gate": Effects.gate_text(f.gates.get(Face.KEYWORD_NAMES[k], {}))}))
	for m in hit_marks(f, rf, passive, first_hit, on_target):
		var sid := str(m["status"])
		match str(m["rider"]):
			"lays":
				# A stack a hit; one with its stacks past the heat maximum reads the gauge as it lands.
				var plain := int(m["n"])
				var hot := int(m["hot"])
				rs.queued.append(func() -> void: _lay(foe, sid, _stacks_from(ms, sid, hot if hot > 0 and ms.heat > ms.heat_max else plain) * rs.doubled, rs))
				if into_mine:
					h.mine_stack(sid, _stacks_from(ms, sid, plain) * rs.doubled)
			"web":
				# The Web Bomb's web (its piece's own rule since 15 November): one web however often the
				# Sprite is webbed, bursting as the round ends (_burst_webs). No Mine carries it: a rule one
				# piece prints is that piece's.
				rs.queued.append(func() -> void: _lay(foe, sid, 1, rs))
			"pin":
				# A pin (the Hollow-point Harpoon's; Ryan, 16 November: "the next time it would decay,
				# it doesn't"): spent by the decay it stops (Effects.spend_hold), or gone as its Sprite's
				# turn ends where it held nothing.
				var held_id := str(m["holds"])
				rs.queued.append(func() -> void:
					if _lay(foe, sid, 1, rs) > 0:
						log.append(Templates.say("log.holds_next", {"name": foe.display_name, "status": str(Effects.status_name(sid)), "held": str(Effects.status_name(held_id))})))
			"dispel":
				# Purge (28 October): every buff the Sprite carries, Numbed among them, never an Ability; one the hit
				# killed loses its Getting Back Up, so it stays down. A Ward turns it away.
				var purged := int(m["n"])
				rs.queued.append(func() -> void: _purge_foe(ms.unit.display_name, foe, purged, rs))
				if into_mine:
					h.mine["dispel"] = int(h.mine["dispel"]) + purged
			_:
				# A keyword that lays its status: its number in stacks a hit, whatever the hit dealt, or one
				# where the status counts once (Shocked, Exposed, the stun).
				var once := Effects.counts_once(sid)
				var n := 1 if once else _stacks_from(ms, sid, int(m["n"])) * rs.doubled
				rs.queued.append(func() -> void: _lay(foe, sid, n, rs))
				if into_mine:
					if once:
						h.mine_flag(int(m["keyword"]))   # each foe the blast meets judges its own
					else:
						h.mine_stack(sid, n)
	# Maximum Overdrive (the Overdrive Injector's grant in its Afterburner form; Ryan, 7 December):
	# every stack its machine carried as the weapon was used, as Ablate on the target, once whatever
	# its hits, at the use's Resolve with its other riders; a Sprite its area reaches takes none.
	if f.overdrive > 0 and on_target and first_hit:
		var od := _stacks_from(ms, "ablating", f.overdrive) * rs.doubled
		rs.queued.append(func() -> void: _lay(foe, "ablating", od, rs))


## The marks one hit of an entry lays on a Sprite, in the order they land (RIDER_ORDER): the one list
## a hit queues (_queue_riders) and a read of a use ahead counts (use_gains). Each {"rider", "status",
## "n" (its number a hit, one for a mark that counts once), "hot" (a passive lay's number past the
## heat maximum, read as it lands)}; a pin names what it holds ("holds"), a keyword's names it
## ("keyword"), and the Purge is {"rider": "dispel", "n": its number}. `rf` is the entry as its
## keywords land on this Sprite (Effects.landing_face), `passive` its machine's lays on it
## (Effects.laid_statuses: the Ambush's Vitriol where a weapon hits, the needles), `first_hit` whether
## this is the use's first hit on it (a lay asked for once a use), `on_target` whether it is the use's
## target.
static func hit_marks(f: Face, rf: Face, passive: Array, first_hit: bool, on_target := true) -> Array:
	var out: Array = []
	for rider in RIDER_ORDER:
		match rider:
			"lays":
				for pair in passive:
					if bool(pair[2]) and f.is_debuff():
						continue   # a lay that asks for a weapon's hit (the Ambush's, its text says so: Ryan, 25 October)
					if (pair as Array).size() > 4 and bool(pair[4]) and not first_hit:
						continue   # a lay on a Sprite's first hit of the use alone
					out.append({"rider": rider, "status": str(pair[0]), "n": int(pair[1]), "hot": int(pair[3]) if (pair as Array).size() > 3 else 0})
			"web":
				if f.webs:
					out.append({"rider": rider, "status": "webbed", "n": 1, "hot": 0})
			"pin":
				if not f.holds.is_empty():
					out.append({"rider": rider, "status": str(Effects.HOLDERS[f.holds]), "n": 1, "hot": 0, "holds": f.holds})
			"dispel":
				if rf.has(Face.Keyword.DISPEL):
					out.append({"rider": rider, "status": "", "n": maxi(1, rf.dispel), "hot": 0})
			_:
				var k := Face.keyword_from_name(rider)
				if rf.has(k):
					var sid: String = Face.KEYWORD_STATUS[k]
					out.append({"rider": rider, "status": sid, "n": 1 if Effects.counts_once(sid) else rf.number_of(k), "hot": 0, "keyword": k})
	return out


## What laying `n` of a status on this Sprite would gain it now (_lay's count, read ahead of it: the
## one reading of a lay for whoever weighs one before it lands, the bot). Nothing where a Ward turns
## it (unless its source ignores Ward), and nothing for a stun the Sprite is immune to or is Suppressed
## for already, nor for a Paradox no machine in the fight lays on it; `n` stuns land one once they
## outnumber its Numbed stacks (each strips one in its place); one for a mark that counts once and is
## new to it, nothing for one it carries; else its stacks. `spent`: the use's own hits take the
## Sprite's mark before this lands (a weapon's hit aimed at it spends its Shock), so it carries none.
func lay_gain(foe: Foe, sid: String, n: int, through_ward := false, spent := false) -> int:
	if foe == null or n <= 0 or not Effects.STATUS.has(sid) or Effects.turns_mark(foe, sid, through_ward):
		return 0
	var held := Effects.has(foe, sid) and not spent
	if sid == "suppressed":
		var next := _round_over or _acted.has(foe) or foe.fresh
		if foe.immune_to("suppress") or suppressed_through(foe, round + 1 if next else round) or Effects.stacks_of(foe, "numbed") >= n:
			return 0
		return 1
	if sid == "paradox" and _paradoxer(foe) == null:
		return 0
	if Effects.counts_once(sid):
		return 0 if held else 1
	return n


## What a use's own hits and marks would gain its target, read ahead (status -> what lay_gain counts):
## every hit's riders on it (hit_marks, each a hit in hit_order but a Ricochet's), at the stacks its
## machine lays them now (a passive's deepening, the use's multiplier), its Shock spent by the use's
## own hit where a weapon aims at it; the Mine its machine leaves; the drill's mark; the White Rhino's
## lock's Suppress where its Enforcer is on the target. The bot's read of what a use lays on its target
## and feeds a Paradox, held to what lands (tests/test_lays.gd).
func use_gains(ms: MechState, f: Face, target: Foe) -> Dictionary:
	var laid := {}
	if f == null or target == null or not f.is_attack():
		return {}
	var rf := Effects.landing_face(ms.unit, f, target)
	var passive := Effects.laid_statuses(ms.unit, f, target)
	var doubled := Effects.stack_multiplier(ms.unit, f, target)
	var order := hit_order(ms, f, target)
	# The gauge as the riders land: what the hits bring on it (the Incinerator's heat, once a spend),
	# a gun that vents it all having emptied it first.
	var heat := (0 if f.vents_all else ms.heat) + Effects.hit_heat(ms.unit, f, target, true) + Effects.hit_heat(ms.unit, f, target) * order.size()
	var first := true
	for step in order:
		if step == HIT_BOUNCE:
			continue   # a Ricochet's hit carries nothing of the weapon
		for m in hit_marks(f, rf, passive, first):
			var sid := str(m["status"])
			var n := 0
			match str(m["rider"]):
				"dispel":
					continue   # the Purge lays nothing
				"web", "pin":
					n = 1
				"lays":
					var base := int(m["hot"]) if int(m["hot"]) > 0 and heat > ms.heat_max else int(m["n"])
					n = (base + Effects.extra_stacks(ms.unit, sid, heat)) * doubled
				_:
					n = 1 if Effects.counts_once(sid) else (int(m["n"]) + Effects.extra_stacks(ms.unit, sid, heat)) * doubled
			laid[sid] = int(laid.get(sid, 0)) + n
		first = false
	var mine := Effects.mine_damage(ms.unit)
	if mine > 0 and target.rank >= 0:
		laid["mine"] = int(laid.get("mine", 0)) + mine   # one Mine a spend on its target (_lay_mine)
	var burrow := Effects.burrow_rule(ms.unit)
	if not burrow.is_empty() and f.component == str(burrow.get("piece", "")):
		var drill := str(Effects.momentum_of(ms.unit, f)["status"])
		laid[drill] = int(laid.get(drill, 0)) + 1   # the drill's mark (_drill)
	if f.suppress_enforced and Effects.has(target, "enforced"):
		laid["suppressed"] = int(laid.get("suppressed", 0)) + 1   # the Magnetic Inversion Field's Resolve on a target carrying Enforced (_suppress_enforced)
	if f.overdrive > 0 and not order.is_empty():
		laid["ablating"] = int(laid.get("ablating", 0)) + (f.overdrive + Effects.extra_stacks(ms.unit, "ablating", heat)) * doubled   # Maximum Overdrive's Ablate, once a use (_queue_riders)
	var aimed := not f.is_debuff() and f.reach != Face.Reach.EVERY_FOE   # a weapon's hit on its target spends its Shock first
	var out := {}
	for sid in laid.keys():
		var got := lay_gain(target, str(sid), int(laid[sid]), f.ignores_ward, aimed and sid == "shocked")
		if got > 0:
			out[sid] = got
	return out


## A use's riders landing at its Resolve (Ryan, 3 November: "a multi-hit weapon with Shock would
## apply it after both hits"): every one its hits earned, in the order they earned them, an
## application a hit on each hit's own Sprite, felled or not.
func _land_queued(lays: Lays) -> void:
	var queued := lays.queued.duplicate()
	lays.queued.clear()
	for land in queued:
		land.call()


## What a use does to the moves of the Sprites its hits reached, felled or not, once its riders have
## landed: Disrupt then Lure, so an entry carrying both ends with the Sprite's new move aimed at the
## spender; each on the Sprites its entry lands it on (_judge: a condition of its).
func _turn_foes(ms: MechState, f: Face, touched: Array, landed_as: Dictionary) -> void:
	var on := func(k: int) -> Array: return touched.filter(func(foe) -> bool: return (landed_as.get(foe, f) as Face).has(k))
	if f.has(Face.Keyword.DISRUPT):
		_disrupt(on.call(Face.Keyword.DISRUPT))
	if f.has(Face.Keyword.LURE):
		_lure(ms, on.call(Face.Keyword.LURE))
	# The White Rhino's Drone (Ryan, 14 December: "Weapons and Debuffs gain: Resolve: If any sprite hit
	# has Enforced, Lure it"): each Sprite the use hit that carries Enforced and stands, and that the
	# use's own Lure has not turned already, is Lured.
	if Effects.lures_enforced(ms.unit, f):
		var lured: Array = on.call(Face.Keyword.LURE) if f.has(Face.Keyword.LURE) else []
		var enforced: Array = touched.filter(func(foe) -> bool: return foe.alive() and Effects.has(foe, "enforced") and not lured.has(foe))
		if not enforced.is_empty():
			_lure(ms, enforced)
	touched.clear()


## A mark the team lays on a Sprite, the one path for every source (Lays): a use's riders (its
## keywords, the stun, Shock and Expose among them, and its passives' lays, the Ambush's Vitriol and
## the needles), a piece's printed mark (the web, a pin, the drill's), a Mine and its blast, a burst
## web, the gas, what a Frame struck lays on its striker, a lay on the foe in front, the Paradox's
## feed and its trip, a golden rage's stagger, a Mine a merger takes in. First the Ward, for every
## mark and the stun alike (Effects.turns_mark, asked here alone): it turns the mark away and stands
## (the rules, Ward: "On either side a Ward turns the whole thing and stands"), unless its source
## ignores Ward (Lays.through_ward). Then the status lands its own way: the stun its lost action
## (_suppress: an immune Sprite takes none, Foe.IMMUNITIES, a Numbed stack is stripped in its place,
## nothing on a Sprite already Suppressed), a needle a stack at a time and its bolt at its count, a
## Paradox its meter's stacks and its trip, a Mine its damage and riders joined, a timer its clock
## renewed, any other its stacks. What the Sprite gained is noted for the source's line and the
## Paradox (_close_lays): its stacks, or one for a mark that counts once (Effects.counts_once), and
## nothing where it carried that mark already. Returns what it gained.
func _lay(foe: Foe, sid: String, n: int, lays: Lays) -> int:
	if foe == null or n <= 0 or not Effects.STATUS.has(sid):
		return 0
	lays.landed = null
	if Effects.turns_mark(foe, sid, lays.through_ward):
		_note_turned(lays.turned, foe, sid)
		return 0
	var def: Dictionary = Effects.STATUS[sid]
	var held := Effects.has(foe, sid)
	var once := Effects.counts_once(sid)
	var got := 0
	var needler := needler_of(sid)
	if sid == "suppressed":
		got = 1 if _suppress(foe, lays.through_ward) else 0
	elif needler != null:
		got = _lay_needles(needler, foe, n, lays)
	elif sid == "paradox":
		got = _lay_paradox(foe, n, lays.through_ward)
	elif sid == "mine":
		lays.landed = _add_mine(foe, n, lays.payload, lays.through_ward)
		got = 1 if lays.landed != null and not held else 0
	else:
		var stacks := (n if lays.exact else maxi(n, maxi(1, int(def.get("stacks", 1))))) if Effects.is_timer(sid) else n   # a timer its own count, or the lay's where it says more (Invert N's field), or exactly the lay's (Lays.exact)
		lays.landed = Effects.stack(foe, def, Effects.SKIRMISH, lays.source, stacks, Effects.DECAY_OWN, -1, lays.through_ward)
		if lays.landed != null:
			got = (0 if held else 1) if once else n
	if sid == "webbed" and got > 0 and foe.alive() and not lays.webbed.has(foe):
		lays.webbed.append(foe)   # a fallen Sprite's web never bursts: nothing to tell
	if got > 0:
		_gained(lays, foe, sid, got)
	return got


static func _gained(lays: Lays, foe: Foe, sid: String, n: int) -> void:
	var got: Dictionary = lays.gained.get(foe, {})
	got[sid] = int(got.get(sid, 0)) + n
	lays.gained[foe] = got


## A source's lays told and counted, once, as it ends: what each Sprite gained (`by`'s line, one a
## Sprite; a source that tells its own says nothing here), the webs and where each will burst, what
## each Ward turned away, then every debuff gained for the Paradox (_foe_gained_status).
func _close_lays(lays: Lays) -> void:
	_land_queued(lays)
	if not lays.by.is_empty():
		for foe in lays.gained.keys():
			var bits: Array[String] = []
			for sid in lays.gained[foe].keys():
				var name := str(Effects.status_name(sid))
				bits.append(name if Effects.counts_once(sid) else Templates.say("log.gain_part", {"n": int(lays.gained[foe][sid]), "status": name}))
			log.append(Templates.say("log.gains_list", {"target": foe.display_name, "list": ", ".join(bits)}))
		for foe in lays.webbed:
			var caught := web_catch(foe)
			log.append(Templates.say("log.webbed", {"target": foe.display_name, "status": str(Effects.status_name("webbed"))}) if caught == null else Templates.say("log.webbed_catch", {"target": foe.display_name, "status": str(Effects.status_name("webbed")), "other": caught.display_name}))
	_tell_turned(lays.turned)
	for foe in lays.gained.keys():
		for sid in lays.gained[foe]:
			_foe_gained_status(foe, sid, int(lays.gained[foe][sid]))
	lays.gained.clear()
	lays.turned.clear()
	lays.webbed.clear()


## A spend's kills, counted at its death check (is_kill):
## the muster its guns earn (the Swallowtail's) and the kill trigger, once however many fell (the
## Kite's shield back whole;
## the Ammit's flare, Ryan, 12 November: "the flare should be the Ammit kill only", and of a
## flare for each foe, built first: "Flaring twice for an AoE is probably wrong, let's make it
## 'one of more killed' by an attack"; the Essence its kills banked are in already, the death
## check's).
func _after_kills(ms: MechState, killed: int) -> void:
	if killed <= 0:
		return
	_muster(ms, killed * int(Effects.muster_rule(ms.unit).get("kill", 0)))
	ms.killed_round = true   # what its passive reads as the round ends (_round_kills)
	if ms.alive():
		var got := Effects.fire(ms.unit, "on_kill")
		var parts := _apply(ms, got)
		if not parts.is_empty():
			_log_change(ms.unit.display_name, ", ".join(_with_counts(ms, parts, got)), Templates.say("log.after_kill"))


## The foes a Lure entry spent on `aimed` would turn on this machine, as the arrows show them:
## every foe it reaches, alive, not suppressed, with an arrow to move (a move at every machine
## and a special that acts on nobody keep theirs), and not on it already. A reach over every
## foe (the Shift Whistle) needs no aim. Empty for an entry without Lure. A foe that cannot
## target the machine keeps its arrow (_lure): none turns on a Phased machine but a Phased foe.
func lure_turns(ms: MechState, aimed: Foe = null) -> Array[Foe]:
	var out: Array[Foe] = []
	for foe in _lured(ms, aimed):
		if foe.alive() and not foe.is_suppressed() and foe.target != ms and not foe.reaches_every_machine() and not foe.acts_on_nobody() and not is_out(ms, foe):
			out.append(foe)
	return out


## Every foe a Lure entry reaches from `aimed` as _lure would turn them (a reach over every foe
## from any of them); nothing for a spent die, an entry without Lure, or an aim it cannot take.
func _lured(ms: MechState, aimed: Foe) -> Array[Foe]:
	var out: Array[Foe] = []
	if ms == null or ms.assigned or ms.face() == null:
		return out
	var f := spend_face(ms)
	if f == null or not f.is_attack():
		return out
	var targets := targets_for_face(ms, f)
	if aimed == null and f.reaches_all and not targets.is_empty():
		aimed = targets[0]
	if aimed == null or not targets.has(aimed):
		return out
	var ef := entry_in_use(ms, f, aimed)
	if not ef.has(Face.Keyword.LURE):
		return out
	for foe in ridden_by(ef, aimed, ms):
		if not foe.fresh:
			out.append(foe)
	return out


## The slots an area reaches past slot `at`, in the strike order (Ryan, 19 November: "Center ->
## Left -> Right for Spread, and Center -> Front/Rear for penetrate. Spread always computes before
## Penetrate"), [slot, shape] each: Spread's left and its right in its rank (AREA_ROW), then
## Penetrate's other rank of its column (AREA_COLUMN). The one geometry of an area: a strike walks
## it round its target (_footprint), a light round its own slot (light_reach).
func _area_slots(f: Face, at: Vector2i) -> Array:
	var out: Array = []
	if f.reaches_row():
		for c in [at.y - 1, at.y + 1]:
			if c >= 0 and c < columns:
				out.append([Vector2i(at.x, c), AREA_ROW])
	if f.reaches_column():
		out.append([Vector2i(1 - at.x, at.y), AREA_COLUMN])
	return out


## The strike's own footprint past its target: every foe one strike of an entry reaches from it,
## each once, with the shape it stands in (area by shape, numbered: Ryan, 28 October), as [foe,
## shape]. One walk, in the strike order (Ryan, 19 November: "Center -> Left -> Right for Spread,
## and Center -> Front/Rear for penetrate. Spread always computes before Penetrate"): the target's
## own twin, then Spread's left and its right, then Penetrate's other rank, each with its twin, an
## area blow reaching a twin slot whole (26 October) where the machine `by` that fires reaches that
## half (reaches). AREA_ROW is beside the target in its rank (Spread's), AREA_COLUMN the other rank
## of its column (Penetrate's), a twin slot's other half as the half it pairs with (the target's own
## twin beside it in the row, or the column's when the entry reaches no row). A reach over every
## foe (the Shift Whistle's lure-all, the Musk Ox's salvo) is every foe in the fight, front and
## back, in the field's order, each in its area's shape or AREA_ALL. A foe out of its machine's
## reach (out_of_reach: Aloft, or Phased where `by` is not) is passed over by all of it, a Phased
## half of a twin slot among them; unsaid, as a machine that is not Phased reads it. A foe killed
## this round still standing in its slot is in it, as the strikes find it. Chain's conductors are
## struck apart (conductors), never a shape of the strike. The resolver and the bot read this one
## walk, as ridden_by, reached_by and area_shapes give it; its slots are an area's (_area_slots).
func _footprint(f: Face, target: Foe, by: MechState = null) -> Array:
	var out: Array = []
	if f == null or target == null:
		return out
	var seen: Array[Foe] = [target]
	var area := f.has_area()
	# The slots the strike reaches past its target, in the strike order: [the slot's foe, its
	# shape, whether its twin alone is reached], the target's own slot for its twin first.
	var slots: Array = [[target, AREA_ROW if f.reaches_row() else AREA_COLUMN, true]]
	for s in _area_slots(f, Vector2i(target.rank, target.column)):
		var at: Vector2i = s[0]
		slots.append([foe_at(at.x, at.y), s[1], false])
	for s in slots:
		var foe: Foe = s[0]
		var shape: int = s[1]
		if foe == null:
			continue
		if not s[2]:
			if seen.has(foe) or out_of_reach(foe, by):
				continue
			seen.append(foe)
			out.append([foe, shape])
		# Its twin right after it, the slot reached whole, where `by` reaches that half.
		var t := twin_of(foe)
		if area and t != null and not seen.has(t) and reaches(by, t):
			seen.append(t)
			out.append([t, shape])
	if f.reaches_all:
		var shaped := {}
		for e in out:
			shaped[e[0]] = e[1]
		out = []
		for foe in field_foes():
			if foe != target and not out_of_reach(foe, by):
				out.append([foe, shaped.get(foe, AREA_ALL)])
	return out


## The strike's own footprint, the foes a spend's riders land on (Ryan, 18 November: "take riders
## off chain. Thematically it's a lightning arc, not part of the impact"): its target and every foe
## an area of it reaches (_footprint), in the strike order, never a foe Chain's arc alone strikes; a
## conductor an area reaches is in it, and takes the arc besides (21 November). What a lure's turn,
## a Shock, a mark and a passive's lay are read over, and the blows the resolver lands before the arcs.
func ridden_by(f: Face, target: Foe, by: MechState = null) -> Array[Foe]:
	var out: Array[Foe] = [target]
	for e in _footprint(f, target, by):
		out.append(e[0])
	return out


## Every foe one strike of an entry reaches from its target, each once, in the list a spend counts
## its foes by: the strike's own footprint (ridden_by), then Chain's conductors (conductors); a
## conductor a shape reached is struck by both (21 November), the arc apart (_hit). The resolver
## and the bot read the same list.
func reached_by(f: Face, target: Foe, by: MechState = null) -> Array[Foe]:
	var hit := ridden_by(f, target, by)
	for foe in conductors(f, target, by):
		if not hit.has(foe):
			hit.append(foe)
	return hit


## Chain's conductors, the foes a spend's arcs will strike (Ryan, 21 November: "All foes on the
## field with Shock are struck for {value}. Does not use or consume Shock"; "Any conductor"): every
## foe on the field alive and conducting (Shocked, or a Sonic Needle in it), wherever it stands and
## whatever the entry's reach, in the field's order; its own target too unless the strike's own
## blow takes away what it conducts by, which a weapon's strike aimed at it does to a Shock alone
## (a needle stays, and equipment spends no Shock). None for an entry without Chain. Read as the
## die is spent; the resolver reads the field again once the strike's own blows have landed, and a
## Shock or a needle the spend lays lands after its arcs, so it never conducts its own. `by` is
## the machine that fires: its arcs strike the conductors it reaches (conducting_foes).
func conductors(f: Face, target: Foe, by: MechState = null) -> Array[Foe]:
	var out: Array[Foe] = []
	if f == null or not f.has(Face.Keyword.CHAIN):
		return out
	var spends := not f.is_debuff()   # a weapon's strike aimed at a foe spends its Shock before the ping
	for foe in conducting_foes(null, by):
		var aimed := foe == target and f.reach != Face.Reach.EVERY_FOE   # a reach over every foe aims at none
		if aimed and spends and not Effects.conducts_but(foe, "shocked"):
			continue
		out.append(foe)
	return out


## Chain's ping (Ryan, 24 November: "The under-armour ping is simpler. Resolve: All Sprites with
## Shock, Static, or Sonic Needle lose {N} HP"): every foe on the field conducting loses `n` HP,
## flat: no armour, Brittle or Barrier reads it, no Shock is doubled or spent, and it is no hit, so
## nothing a hit sets off follows it (no rider, no needle, no Cryo cashed, no Momentum). What it
## fells falls at the death check that follows. `source` is the unit that lands it, the machine
## that fired (a weapon's, or the Echidna's needles' bolt) or the foe a Mine blew on: it reaches
## the conductors that unit reaches (conducting_foes), so a Phased foe loses none to a machine or
## a foe that is not Phased. `by` names it in the log, and
## `beat` is the screen's moment for a spend's; 0 for none (the foes' turn records none on a foe).
## `kind` is the blow's for the screen: "chain", or a needle bolt's "bolt". Returns every conductor it
## pinged, [foe, the HP it lost, its HP after] each.
func _chain_ping(by: String, n: int, beat: int, source = null, kind := "chain") -> Array:
	var out: Array = []
	if n <= 0:
		return out
	for c in conducting_foes(null, source):
		var before := c.hp
		c.hp -= n
		if beat > 0:
			_note_blow(c, beat, n, kind)
		out.append([c, clampi(n, 0, maxi(0, before)), c.hp])
		log.append(Templates.say("log.chain", {"by": by, "chain": ContentDB.load_default().term_name("chain"), "target": c.display_name, "n": clampi(n, 0, maxi(0, before))}))
	return out


## Every foe on the field alive and conducting Chain but `but` (Effects.conducts: Shocked, a Sonic
## Needle), in the field's order: a Chain's conductors, a Mine's blast's and a needle bolt's
## included. `by` is the unit whose Chain it is, a machine or a foe (_chain_ping): one out of its
## reach conducts none of it (out_of_reach); unsaid, as a unit that is not Phased reads them. Nor
## does one its guard keeps all damage from, HP lost with no hit included, as its ticks are.
func conducting_foes(but: Foe, by = null) -> Array[Foe]:
	var out: Array[Foe] = []
	for foe in field_foes():
		if foe != but and foe.alive() and Effects.conducts(foe) and not out.has(foe) and not out_of_reach(foe, by) and Effects.ticks_taken(foe) > 0.0:
			out.append(foe)
	return out


## The shape each foe one strike reaches past its target stands in (_footprint), for the number
## it takes in place of the roll (area_number); the target is not in it. The resolver and the bot
## read the same map.
func area_shapes(f: Face, target: Foe, by: MechState = null) -> Dictionary:
	var out := {}
	for e in _footprint(f, target, by):
		out[e[0]] = e[1]
	return out


## The number a foe in a shape takes in place of the roll: the row's (Spread's), the column's
## (Penetrate's), and the entry's own for a foe a reach over every foe adds or a light's own slot
## holds (a weapon's strikes each whole, the Unrestricted Expenditure's; equipment's blow is
## nothing, the Shift Whistle's lure-all's).
static func area_number(f: Face, shape: int) -> int:
	match shape:
		AREA_ROW:
			return f.row_number()
		AREA_COLUMN:
			return f.column_number()
		AREA_ALL:
			return f.power
	return 0


## What one foe reads for itself in a spend (the blow's order): the hull it is missing, on
## every blow, and on its first blow the stacks a consumer eats on it, a point each
## (per_consumed); flat, after the firer's pipeline, beside its Brittle. A debuff's blow stays
## nothing. A foe the spend did not judge (none in practice) is read now.
static func _foe_reads(f: Face, reads: Dictionary, foe: Foe, first: bool) -> int:
	if f.is_debuff():
		return 0
	var r: Array = reads.get(foe, [f.missing_bonus(foe), 0])
	return int(r[0]) + (int(r[1]) * f.per_consumed if first else 0)


## The rifle's blow on the foe to the right of a strike's target (the Macaque's Beam Rifle, Ryan,
## 19 November: "Each strike also strikes the foe to the right for 2"; "The rifle is half of a
## Spread"), before the foe's own reads, statuses and armour: its number with `prints` (what the
## entry prints from its firer), a split's halving of that base, through the firer's pipeline with
## its conditions judged on that foe, as a Spread's blow is; equipment's blow nothing, its riders
## landing all the same.
func _side_blow(ms: MechState, f: Face, side: int, prints: int, split: int, foe: Foe, ctx: Dictionary = {}) -> int:
	if f.is_debuff():
		return 0
	return int(hit_number(ms, f, split_share(side + prints, split), foe, ctx)["damage"])


## The foe to the right of `foe` in its rank (the Beam Rifle's, Ryan, 19 November: "the foe to the
## right"): a twin slot's right half beside its left, else the next slot's foe, its left half for a
## twin; none past the rank's end, in an empty slot, or out of the reach of the machine `by` that
## fires (out_of_reach: Aloft, or Phased where it is not). A foe the
## spend has felled still stands in its slot until the spend's death check, as an area finds it.
func right_of(foe: Foe, by: MechState = null) -> Foe:
	if foe == null or foe.rank < 0 or foe.column < 0:
		return null
	var pair := twin_of(foe)
	if pair != null and foe == foe_at(foe.rank, foe.column):
		return null if out_of_reach(pair, by) else pair
	var c := foe.column + 1
	if c >= columns:
		return null
	var n := foe_at(foe.rank, c)
	if n == null or n == foe or out_of_reach(n, by):
		return null
	return n


## One hit's blow on a foe past its own, before the foe's own reads, statuses and armour: its
## shape's number with `prints` (what the entry prints from its firer), a split's halving of that
## base, through the firer's pipeline with its conditions judged on that foe.
func _area_blow(ms: MechState, f: Face, shape: int, foe: Foe, prints: int, split: int, ctx: Dictionary = {}) -> int:
	if f.is_debuff():
		return 0   # a debuff deals nothing under any effect (Effects.attack), its areas' blows included
	return int(hit_number(ms, f, split_share(area_number(f, shape) + prints, split), foe, ctx)["damage"])


## What a blow's pipeline reads of a foe in place of its own state: the HP its hit judged it at,
## so a condition on it (unhurt, at half) holds for every blow of the hit or for none.
static func _judged(judged_hp: Dictionary, foe) -> Dictionary:
	return {"hp": int(judged_hp[foe])} if judged_hp.has(foe) else {}


## A blow's context with the zap this spend paid for (_zap_now), so the pipeline adds it where
## Empowered's add goes, on every blow of the spend, an area's and a Ricochet's among them.
func _zapped(ctx: Dictionary) -> Dictionary:
	if _zap_now > 0:
		ctx["zap"] = _zap_now
	if _scale_now != 1.0:
		ctx["heat_scale"] = _scale_now   # the Whip Scorpion's heat scale, read as the hit began
	if _base_now != 1.0:
		ctx["base_times"] = _base_now   # the Commit double its use took (the Cassowary's)
	return ctx


## The Buzzard's zap paid as a weapon's spend at a foe begins (Ryan, 11 November: "Automatically
## paid"; "when it can't pay it doesn't zap"): its cost off the shield when the shield holds it, a
## shield it takes to nothing broken like any (18 November: "being able to break its own shield is
## fine"); its damage for the spend's blows, 0 when it fires plain.
func _pay_zap(ms: MechState, f: Face) -> int:
	var dmg := zap_ready(ms, f)
	if dmg <= 0:
		return 0
	var cost := int(Effects.zap_of(ms.unit, f)["cost"])
	ms.unit.shield -= cost
	log.append(Templates.say("log.zap", {"name": ms.unit.display_name, "cost": cost, "n": dmg}))
	_note_break(ms)
	return dmg


## A foe's defend, buff or debuff action, resolved in its turn in place of a blow (the ten
## planned actions of 14 September, built 30 September). Every field is the action's;
## nothing here keys on a foe's id. `Foe.ACTION_EFFECTS` says what each kind may do. The foe
## lands each, so it lands on what the foe reaches (reaches): its own side as own_side lists it,
## every machine as targetable_mechs does, and a machine it is aimed at only while that one is
## within its reach.
func _foe_acts(f: Foe, t: MechState, step: Dictionary = {}) -> void:
	# The move's own special, or a step it does also (Foe.steps_of): the same effects by the
	# same rules, a step speaking under its move's name and announced with it.
	var first := step.is_empty()
	var a := f.action if first else step
	if not first and not a.has("name") and f.action.has("name"):
		a = a.duplicate()
		a["name"] = f.action["name"]
	var effect := str(a.get("effect", ""))
	var value := int(a.get("value", 0))
	if effect in ["ablate", "jam", "brittle", "dispel", "swallow", "expose", "appropriate", "doom"] and (t == null or (not first and (not t.alive() or is_out(t, f)))):
		log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, effect), "result": Templates.say("log.no_target")}))
		return
	if first:
		turn_specials.append({"foe": f, "name": str(a.get("name", "")), "kind": Foe.kind_of(a), "seq": _seq})
		_move_seq = _seq
		_move_hits.clear()
		_seq += 1
		if bool(a.get("once", false)):
			f.spent_once.append(str(a.get("id", "")))   # a move used once a fight is spent as it acts
	match effect:
		"brace":
			# Armoured, the machines' status (Ryan, 16 October: an effect and the buff it creates
			# share a name; Braced until 18 October): the move's value in stacks of armour, a
			# point each, flat off every blow, every stack going at once at the foe's next action
			# (its tick), as a foe's armour from a defend always lasted.
			var n := Effects.brace_stacks(value)
			if n > 0:
				Effects.stack(f, Effects.STATUS["braced"], Effects.SKIRMISH, "foe:" + f.content_id, n)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "braces"), "result": Templates.say("log.gains", {"target": f.display_name, "n": n, "status": str(Effects.status_name("braced"))})}))
		"recover":
			var before := f.hp
			f.hp = mini(f.hp_max, f.hp + value)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "recovers"), "result": Templates.say("log.hp_gain", {"n": f.hp - before})}))
		"heal":
			# Foes helping foes (15 October): the most hurt of its own by HP missing, itself
			# included, picked as the round opened (heal_target; Ryan, 26 November: "Intents pick
			# their target at round start"), and never again in this turn: a pick that has fallen
			# or gone takes nothing.
			var hurt := ally_landing(f)
			if hurt == null:
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "heals"), "result": Templates.say("log.none_hurt")}))
			else:
				var before := hurt.hp
				hurt.hp = mini(hurt.hp_max, hurt.hp + value)
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "heals"), "result": Templates.say("log.heals", {"target": hurt.display_name, "n": hurt.hp - before})}))
		"brace_all":
			# Armoured on every foe in the fight, on the one clock every Armoured runs (15
			# November): it stands through the player's turn and goes as the foes' next turn
			# opens, the foes acting after this one in the turn keeping it (turn_opens).
			var n := Effects.brace_stacks(value)
			var braced := 0
			for other in own_side(f):
				if n > 0 and _buff_lands(f, other, "braced"):
					Effects.stack(other, Effects.STATUS["braced"], Effects.SKIRMISH, "foe:" + f.content_id, n)
					braced += 1
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "protects"), "result": Templates.say("log.sprites_gain", {"count": braced, "n": n, "status": str(Effects.status_name("braced"))})}))
		"brace_beside":
			# Armoured on itself and on every foe beside it (the goblins' Shield Wall, Ryan, 21
			# November: "neighbors, not all"), on the one clock every Armoured runs, so walls
			# raised side by side add: three at the most on a goblin between two that wall.
			var n := Effects.brace_stacks(value)
			var walled: Array[Foe] = [f]
			for o in foes_beside(f):
				if reaches(f, o) and _buff_lands(f, o, "braced"):
					walled.append(o)   # a Phased neighbour is walled by a Phased goblin alone, and one Peacekeeper I's Enforced shuts by none
			if n > 0:
				for o in walled:
					Effects.stack(o, Effects.STATUS["braced"], Effects.SKIRMISH, "foe:" + f.content_id, n)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "walls"), "result": Templates.say("log.gains", {"target": f.display_name, "n": n, "status": str(Effects.status_name("braced"))}) if walled.size() <= 1 else Templates.say("log.self_and_beside_gain", {"name": f.display_name, "count": walled.size() - 1, "n": n, "status": str(Effects.status_name("braced"))})}))
		"revive_once":
			Effects.stack(f, Effects.STATUS["risen"], Effects.SKIRMISH, "foe:" + f.content_id, 1)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "readies"), "result": Templates.say("log.gains_one", {"target": f.display_name, "status": str(Effects.status_name("risen"))})}))
		"revive_once_ally":
			# Reraise on an ally (Ryan, 16 October: the promoted Cleric's, cast on the other
			# party members, never itself): Undying on one of its own.
			# On its pick, drawn as the round opened (_unready_ally; Ryan, 26 November).
			var ally := ally_landing(f)
			if ally != null and not ally.stays_down and not Effects.has(ally, "risen") and not _buff_lands(f, ally, "risen"):
				pass   # its pick's Enforced keeps the Undying off (Peacekeeper I), told by _buff_lands
			elif ally == null or ally.stays_down or Effects.has(ally, "risen"):
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "readies"), "result": Templates.say("log.none_to_ready")}))
			else:
				Effects.stack(ally, Effects.STATUS["risen"], Effects.SKIRMISH, "foe:" + f.content_id, 1)
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "readies"), "result": Templates.say("log.gains_one", {"target": ally.display_name, "status": str(Effects.status_name("risen"))})}))
		"summon":
			var count := maxi(1, int(a.get("count", 1)))
			var who := str(a.get("foe", ""))
			if bool(a.get("refill", false)):
				count = mini(count, refill_short(f, a))   # never more of the kind than rode out
			if foe_factory.is_valid() and not who.is_empty():
				# A summon takes an empty slot of its rank at once, the nearest the summoner's
				# column (Ryan, 26 October), its round over, so it strikes from the next; one with
				# no room is never called (no pool: Ryan, 6 and 7 November).
				var stood := 0
				var named := who   # the foe's own name in the log, never its content id (the audit's thirteenth bug)
				for i in range(count):
					var n := _called_up(who, f)
					if n != null and _step_up(n, f.column):
						named = n.display_name
						stood += 1
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "calls"),
					"result": Templates.say("log.answers", {"count": stood, "named": named}) if stood > 0 else Templates.say("log.none_answers")}))
			else:
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "calls"), "result": Templates.say("log.none_answers")}))
		"merge":
			_merge(f, a)
		"rally":
			# Empowered lands at once on every foe on the field, the rallier too (Ryan, 15 November:
			# "Buff itself too. Helps with low foe counts"; every other foe until then), at the
			# move's own value in stacks (Ryan, 26 October: "howl is more clear if it gives kindled
			# for the next action, which could be the turn its granted"): one acting after the
			# rallier this turn hits harder now, and every intent showed it from the round's start
			# (incoming_rally). The stacks halve as its own turn ends, like a machine's (Ryan, 4
			# November: one clock on both sides), so one that has acted, the rallier among them,
			# carries half to the next round; two rallies add. It passes a Phased foe by unless
			# its rallier is Phased too (own_side).
			var rallied := 0
			for other in own_side(f):
				if not _buff_lands(f, other, "overcharged"):
					continue
				Effects.stack(other, Effects.STATUS["overcharged"], Effects.SKIRMISH, "foe:" + f.content_id, maxi(0, value))
				rallied += 1
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "rallies"), "result": Templates.say("log.sprites_gain", {"count": rallied, "n": value, "status": str(Effects.status_name("overcharged"))})}))
		"drain_rerolls":
			# A move's, in the enemy's turn (a fall's drain left with the roots' scream, 19
			# November): the screen strikes the REROLL button as each lands.
			reroll_debt += maxi(0, value)
			turn_drains.append({"foe": f, "value": maxi(0, value), "seq": _seq})
			_seq += 1
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "roars"), "result": Templates.say("log.team_loses_rerolls", {"n": value})}))
		"golden":
			# The Thunder Ape's Golden Rage (4 November): Golden for the rounds the move says, its
			# numbers Golden's own; a quarter of its HP lost from then Suppresses it (_break_golden),
			# and a Suppress that lands ends it (_suppress).
			# Golden is a timer (22 November), laid as this turn ends, after its tick (_gold_due).
			var rounds := clampi(int(a.get("rounds", 3)), 1, 5)
			_gold_due[f] = rounds
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "goes gold"), "result": Templates.say("log.gains_at_turn_end", {"target": f.display_name, "n": rounds, "status": str(Effects.status_name("golden"))})}))
		"ablate":
			# A Ward turns away every rider a foe lays on its machine, a special's as a blow's
			# (Ryan, 25 October: "Should stop all riders, even from non-damaging attacks").
			if not _move_turned(f, t, a, "stokes") and _fire_on(t, "ablating_mech", maxi(1, value), f):
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "stokes"), "result": Templates.say("log.gains", {"target": t.unit.display_name, "n": maxi(1, value), "status": str(Effects.status_name("ablating_mech"))})}))
			_debuff_hit(f, t)
		"doom":
			# A doom on its target (the Reaper's Knell, the Augur's Omen; Ryan, 29 November: "apply a
			# debuff that ticks down at the end of the target's turn. Two stacks"): the move's value
			# in stacks of the doom it names, striking as its last goes (_doom_mechs). A Ward or a
			# Rage turns it away, as any debuff.
			var doom := str(a.get("doom", ""))
			if _move_turned(f, t, a, doom):
				pass
			elif Effects.DOOMS.has(doom) and _fire_on(t, doom, maxi(1, value), f):
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, doom), "result": Templates.say("log.gains", {"target": t.unit.display_name, "n": maxi(1, value), "status": str(Effects.status_name(doom))})}))
			_debuff_hit(f, t)
		"brittle":
			# Brittle on its target, a curse (the Mandragora's scream on its killer, 19 November):
			# a point more on every blow a foe lands on it a stack, halving as its turn starts.
			if not _move_turned(f, t, a, "curses") and _fire_on(t, "brittled_mech", maxi(1, value), f):
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "curses"), "result": Templates.say("log.gains", {"target": t.unit.display_name, "n": maxi(1, value), "status": str(Effects.status_name("brittled_mech"))})}))
			_debuff_hit(f, t)
		"brittle_all":
			# Brittle on every machine in the fight (the higher roots' scream, 19 November): every
			# one the foe reaches, as each special at every machine below, so it passes a Phased
			# machine by unless the foe is Phased too.
			var cracked: Array[String] = []
			for ms in targetable_mechs(f):
				if _move_turned(f, ms, a, "curses"):
					continue
				if _fire_on(ms, "brittled_mech", maxi(1, value), f):
					cracked.append(ms.unit.display_name)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "curses"), "result": Templates.say("log.these_gain", {"names": ", ".join(cracked), "count": cracked.size(), "n": maxi(1, value), "status": str(Effects.status_name("brittled_mech"))}) if not cracked.is_empty() else Templates.say("log.none_gains", {"status": str(Effects.status_name("brittled_mech"))})}))
			_debuff_hit_all(f)
		"sap_all":
			# Sapped on every machine in the fight (the Fell Rider's Shriek, 20 November): its
			# attacks a point lower a stack through its next turn, gone as that turn ends.
			var sapped: Array[String] = []
			for ms in targetable_mechs(f):
				if _move_turned(f, ms, a, "saps"):
					continue
				if _fire_on(ms, "sapped", maxi(1, value), f):
					sapped.append(ms.unit.display_name)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "saps"), "result": Templates.say("log.these_gain", {"names": ", ".join(sapped), "count": sapped.size(), "n": maxi(1, value), "status": ContentDB.load_default().term_name("sapped")}) if not sapped.is_empty() else Templates.say("log.none_gains", {"status": ContentDB.load_default().term_name("sapped")})}))
			_debuff_hit_all(f)
		"swallow":
			_swallow(f, t, maxi(1, value))
			_debuff_hit(f, t)
		"expose":
			# Exposed on a machine (Ryan, 15 November): a move of its own here, a rider on a blow in
			# _strike. A Ward turns it away as it turns every rider.
			if not _move_turned(f, t, a, "exposes"):
				_expose_mech(f, t, str(a.get("name", "exposes")))
			_debuff_hit(f, t)
		"jam":
			# The entry the die shows is Jammed, switched off until the machine reboots, no blow.
			if _move_turned(f, t, a, "hushes"):
				pass
			elif t.face_index >= 0:
				Effects.disable_entry(t.unit, t.face_index, "foe:" + f.content_id, Effects.JAM_REBOOT)
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "hushes"), "result": Templates.say("log.entry_gains", {"target": t.unit.display_name, "component": entry_word(t.unit, t.die.faces[t.face_index]), "status": ContentDB.load_default().term_name("jammed")})}))
			_debuff_hit(f, t)
		"appropriate":
			# Gilgamesh's own rule (30 October, the slate's signature: "takes the weapon a machine
			# shows and fights with it; now and then the piece it took is a fake"; a step of his
			# Collect since 16 November, on Ryan's mark: "It grants Jammed on the target, and
			# Gilgamesh gains Appropriated with the value"): the foe gains Appropriated, the number
			# of the entry the machine's die shows, a weapon's printed blow and 1 for anything
			# else, the fake. What it held is replaced: one piece at a time. It acts on the
			# machine, so a Ward turns it away as it turns the jam it follows; it lays no debuff, so a
			# Rage does not.
			if _move_turned(f, t, a, "takes", false):
				pass
			elif t.face_index >= 0:
				var taken: Face = t.die.faces[t.face_index]
				Effects.remove(f, "appropriated")
				Effects.stack(f, Effects.STATUS["appropriated"], Effects.SKIRMISH, "foe:" + f.content_id, stolen_number(taken))
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "takes"), "result": Templates.say("log.takes" if taken.is_weapon() else "log.takes_fake", {"target": t.unit.display_name, "component": entry_word(t.unit, taken), "status": str(Effects.status_name("appropriated")), "n": Effects.stacks_of(f, "appropriated")})}))
			_debuff_hit(f, t)
		"cleanse":
			# A foe's cleanse (28 October, the Marsh's lever: "debuffs are hard here"): every mark
			# the team laid off the most-marked of its own, itself included, its stun too (Ryan,
			# 26 November: "Change the cleanse to remove suppress, I never approved that"); never
			# Numbed, never a buff.
			# It lands on the move's pick, drawn as the round opened (cleanse_target; Ryan, 26
			# November), and a cleanse that follows a heal in one move has the heal's patient, the
			# move's one pick (the Cleric's Cure, Ryan's yes of 17 November: "Cure heals 4, then
			# cleanses the same foe"). A pick that carries nothing stays (his "It stays").
			var marked: Foe = ally_landing(f)
			if marked == null:
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "cleanses"), "result": Templates.say("log.none_marked")}))
			else:
				var gone := Effects.clear_marks(marked)
				if gone.is_empty():
					log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "cleanses"), "result": Templates.say("log.carries_none", {"target": marked.display_name})}))
				else:
					log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "cleanses"), "result": Templates.say("log.loses", {"name": marked.display_name, "status": ", ".join(gone)})}))
		"phase":
			# A foe's Phased (foe_phased), its own move or a step of one: the wait for it, as a
			# machine's is laid, landing as the round ends (_land_phases). A foe Phased already
			# gains none, so none is out two rounds running.
			if not fade_lands(f):
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "fades"), "result": Templates.say("log.fade_too_soon")}))
			else:
				Effects.stack(f, Effects.STATUS["phasing"], Effects.SKIRMISH, "foe:" + f.content_id, 1)
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "fades"), "result": Templates.say("log.fades_at_end")}))
		"unready_all":
			# The Lich's fall (Ryan's yes of 17 November to the bench's row: "Killed, every foe it
			# readied loses its readiness to rise"): every other foe still standing loses the
			# Undying this foe's kind gave it. What a foe readied for itself is its own and
			# stays, and one felled by the same blow has fallen with its readiness: it gets up.
			# So does a Phased foe the falling one cannot reach (own_side).
			var lost: Array[String] = []
			for other in own_side(f):
				if other == f:
					continue
				var keep: Array = []
				var stripped := false
				for m in other.modifiers:
					if m.id == "risen" and m.source == "foe:" + f.content_id:
						stripped = true
					else:
						keep.append(m)
				if stripped:
					other.modifiers = keep
					lost.append(other.display_name)
			if lost.is_empty():
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "falls"), "result": Templates.say("log.none_readied")}))
			else:
				log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "falls"), "result": Templates.say("log.stay_down", {"names": ", ".join(lost)})}))
		"barrier":
			# A foe's Barrier (28 October, the Waste's burrow by lean): the next weapon blow it
			# takes deals nothing, its riders landing; a debuff pops nothing; it goes as its next
			# turn starts if nothing pops it (the foes' turn opening, the end of the player's).
			Effects.stack(f, Effects.STATUS["barrier"], Effects.SKIRMISH, "foe:" + f.content_id, 1)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "shelters"), "result": Templates.say("log.gains_one", {"target": f.display_name, "status": str(Effects.status_name("barrier"))})}))
		"ward_all":
			# A sanctuary (28 October, the Marsh's by lean): a Ward on every foe on the field,
			# itself included, until its next turn starts: no mark the team lays lands, a stun
			# among them, and the damage does.
			var warded := 0
			for other in own_side(f):
				if not _buff_lands(f, other, "ward"):
					continue
				Effects.stack(other, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:" + f.content_id, 1)
				warded += 1
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "hallows"), "result": Templates.say("log.sprites_gain_one", {"count": warded, "status": str(Effects.status_name("ward"))})}))
		"prime":
			# A stoker (28 October, the Peak's by lean): Primed, its value in stacks, on every other
			# foe on the field at once, as a rally's Empowered lands; each foe's next moves that
			# strike spend a stack each, their blows leaving Ablating 1 (15 November).
			var primed := 0
			for other in own_side(f):
				if other != f and _buff_lands(f, other, "primed"):
					Effects.stack(other, Effects.STATUS["primed"], Effects.SKIRMISH, "foe:" + f.content_id, maxi(1, value))
					primed += 1
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "stokes"), "result": Templates.say("log.sprites_gain", {"count": primed, "n": maxi(1, value), "status": str(Effects.status_name("primed"))})}))
		"regenerate":
			# Regenerating on itself (28 October, the Marsh's by lean), its value in stacks: a point
			# a stack at each of its actions, after its ticks, a stack fading each (15 November).
			Effects.stack(f, Effects.STATUS["regenerating"], Effects.SKIRMISH, "foe:" + f.content_id, maxi(1, value))
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "knits"), "result": Templates.say("log.status_count", {"status": str(Effects.status_name("regenerating")), "n": Effects.stacks_of(f, "regenerating")})}))
		"dispel":
			# A hero's or a boss's Purge N (17 October; numbered 2 November): no blow, every buff N
			# stacks down, the stores kept. A Ward turns it away; it lays no debuff, so a Rage does not.
			if not _move_turned(f, t, a, "purges", false):
				_purge(t, f, maxi(1, value))
			_debuff_hit(f, t)
		"scorch_all":
			var names: Array[String] = []
			for ms in targetable_mechs(f):
				if _move_turned(f, ms, a, "erupts"):
					continue
				if _fire_on(ms, "scorched", maxi(1, value), f):
					names.append(ms.unit.display_name)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "erupts"), "result": Templates.say("log.these_gain", {"names": ", ".join(names), "count": names.size(), "n": maxi(1, value), "status": str(Effects.status_name("scorched"))}) if not names.is_empty() else Templates.say("log.none_gains", {"status": str(Effects.status_name("scorched"))})}))
			_debuff_hit_all(f)
		"corrupt_all":
			var hit_names: Array[String] = []
			for ms in targetable_mechs(f):
				if _move_turned(f, ms, a, "unravels"):
					continue
				if ms.face_index >= 0:
					Effects.corrupt_entry(ms.unit, ms.face_index, "foe:" + f.content_id, maxi(1, value))
					hit_names.append(ms.unit.display_name)
			log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, "unravels"), "result": Templates.say("log.showing_gains", {"names": ", ".join(hit_names), "status": str(Effects.status_name("corrupted"))}) if not hit_names.is_empty() else Templates.say("log.none_gains", {"status": str(Effects.status_name("corrupted"))})}))
			_debuff_hit_all(f)
		_:
			log.append(Templates.say("log.uses", {"name": f.display_name, "move": _move_name(f, a, "acts")}))


## What turns a Sprite's act away from a machine, the one question for every act on one (a blow's
## riders at its Resolve, every move's own, a purge, a take, a swallow, and the forecast's
## reads of them): its Ward, whatever the act (the rules, Ward: "no rider a foe lays lands on this
## machine ..., from a blow or from a move of its own"; "On either side a Ward turns the whole thing
## and stands"), or, a debuff, what makes it immune to them all (Effects.debuff_proof: the Nemesis's
## Rage, Ryan, 23 November: "Immune to all debuffs", and the Wild Boar's Juggernaut under Unstoppable
## I, 3 December), a swallow's Swallowing among them; a `debuff` false is an act that lays none (a
## purge, a take). "" for nothing.
static func turned_by(ms: MechState, debuff := true) -> String:
	if Effects.has(ms.unit, "ward"):
		return str(Effects.status_name("ward"))
	return Effects.debuff_proof(ms.unit) if debuff else ""


## Whether a Sprite's move is turned away from this machine (turned_by), told in the move's words
## when it is.
func _move_turned(f: Foe, ms: MechState, a: Dictionary, verb: String, debuff := true) -> bool:
	var by := turned_by(ms, debuff)
	if by.is_empty():
		return false
	log.append(Templates.say("log.move", {"name": f.display_name, "move": _move_name(f, a, verb), "result": Templates.say("log.turned_away", {"target": ms.unit.display_name, "by": by})}))
	return true


## The one a Reraise on an ally picks, as the round opens (26 November): a live foe on the field
## the caster reaches (own_side), other than itself, not readied already and able to get back up
## (one gone whole cannot), and not another revive's pick (`covered`: two revivers never pick the
## same ally); a party member before the rest of its own, the heaviest hitter first (Foe.threat),
## then the order they stand. Null when there is none.
func _unready_ally(caster: Foe, covered: Array = []) -> Foe:
	var best: Foe = null
	for o in own_side(caster):
		if o == caster or o.stays_down or Effects.has(o, "risen") or covered.has(o):
			continue
		if best == null or (o.hero and not best.hero) or (o.hero == best.hero and o.threat() > best.threat()):
			best = o
	return best


## A machine's unspent die rolled again in place (the Reheat Uplink's roll, 30 October): never
## onto the entry showing, a stepping die stepping, as a team reroll does; the round preview's
## copy keeps its entry, a roll never promised.
func _roll_again(ms: MechState) -> void:
	if previewing:
		return
	_reroll_die(ms)


## The machine acts again: the die rolls for free, never onto the entry just spent (a copy of it
## may come up); a folded die among its live entries, so a Changeover's roll, Instant as it is, takes
## this path and lands among the Carriage it swapped to. Instant's roll (`itself`) is a true roll over
## every live entry, itself included. A stepping die steps, as a reroll steps it, unless the roll is
## Rapid's or Instant's own (`keyword`), which rolls it as any die (the Cassowary's, Ryan, 18 December:
## "rapid or instant does a fully random roll. Every other type of roll or face swap just steps in
## order"): the Reveille Horn's, the Immelmann Booster's and Workhorse II's act again step it.
func _act_again(ms: MechState, itself := false, keyword := false) -> void:
	if previewing:
		ms.assigned = false   # it acts again; the copy's die keeps its entry, a roll never promised
		return
	_rolled(ms)
	var live := Effects.live_entries(ms.unit, ms.die)
	var steps := Effects.steps_die(ms.unit) and not keyword
	var only := -1 if steps else _only_landing(ms, live, itself)
	if steps:
		ms.face_index = _step(ms)
	elif only >= 0:
		ms.face_index = only   # a roll that can land only one way draws nothing, so the undo takes the spend back
	elif itself:
		ms.face_index = ms.die.roll_among(rng, live)
	else:
		ms.face_index = ms.die.reroll_among(rng, live, ms.face_index)
	ms.assigned = false


## The one entry a die rolling again can land on, or -1 where the roll has a choice (Ryan, 24
## November, of the Nemesis's Rage: "It's instant, but since its the only face, it probably should
## be allowed to Undo"): an Instant roll among one live entry (a raging machine's fists), or a
## Rapid reroll with one other entry to go to. A roll with no choice is no draw: the stream is left
## alone, so the spend stays on the undo (assign).
static func _only_landing(ms: MechState, live: Array, itself: bool) -> int:
	var pool: Array = live.duplicate() if not live.is_empty() else range(ms.die.faces.size())
	if not itself:
		pool = pool.filter(func(i) -> bool: return int(i) != ms.face_index)
		if pool.is_empty():
			return ms.face_index   # nowhere else to go: it stays, as the reroll rule leaves it
	return int(pool[0]) if pool.size() == 1 else -1


## The entries a one-of-each machine's die may flip to once `spent` is out (Effects.one_of_each,
## the Swift's Quick-turn Avionics Relay): its lit entries of the other kind, equipment for
## a weapon and weapons for equipment, each read as the machine has it; once the other kind has
## been spent this round it is on cooldown, so there is none. None on a machine without the
## rule, for a Rapid or Instant spend (it acts again by its own rule), or for a spend that is
## neither kind (a shield, a vent, a blank).
func turn_entries(ms: MechState, spent: Face) -> Array[int]:
	var out: Array[int] = []
	if ms == null or spent == null or not ms.alive() or not Effects.one_of_each(ms.unit) or spent.acts_again():
		return out
	var kind := _turn_kind(ms, spent)
	if kind == 0:
		return out
	for at in range(ms.die.faces.size()):
		if not Effects.is_entry_disabled(ms.unit, at) and _turn_kind(ms, ms.die.faces[at]) == 3 - kind:
			out.append(at)
	return out


## An entry's kind for the turn: 1 a weapon, 2 equipment (a buff or a debuff), 0 neither.
func _turn_kind(ms: MechState, f: Face) -> int:
	var as_fired := entry_in_use(ms, f)
	if as_fired == null:
		return 0
	return 1 if as_fired.is_weapon() else (2 if as_fired.is_equipment() else 0)


## The one entry a one-of-each machine's die turns to once the entry showing is spent, as the
## die would show it; null when its second action is spent, when it has none to turn to, or
## when several stand and the turn is a draw among them. The die's passive box shows it.
func turn_face(ms: MechState) -> Face:
	if ms == null or ms.assigned or ms.face() == null:
		return null
	var entries := turn_entries(ms, spend_face(ms))
	return shown_face(ms, ms.die.faces[entries[0]]) if entries.size() == 1 else null


## Its place on the die, from 0; -1 with turn_face's null.
func turn_index(ms: MechState) -> int:
	if ms == null or ms.assigned or ms.face() == null:
		return -1
	var entries := turn_entries(ms, spend_face(ms))
	return entries[0] if entries.size() == 1 else -1


## Turn a die to one of `entries` and give its machine the turn back: the one, with no draw (so
## the undo reaches past it), or a draw among several. A preview's copy takes the first, a
## stand-in of the right kind and never a promise.
func _turn_die(ms: MechState, entries: Array[int]) -> void:
	ms.assigned = false
	if previewing or entries.size() == 1:
		ms.face_index = entries[0]
		return
	_rolled(ms)
	ms.face_index = entries[rng.randi_range(0, entries.size() - 1)]


# ---------------------------------------------------------------- the Musk Ox's

## What this gun costs its machine in ammo now (the Musk Ox's Desublimation Forge, Ryan's go of
## 21 October): the whole magazine for the salvo, at least its gate (magazine_min: under it the
## salvo cannot fire); the forge's price for any other
## weapon; nothing on a machine that forges nothing, or for anything but a weapon.
func ammo_price_of(ms: MechState, f: Face) -> int:
	if ms == null or ms.ammo_max <= 0 or f == null or not f.is_attack():
		return 0
	if f.spends_magazine:
		return maxi(maxi(1, f.magazine_min), ms.ammo)   # the whole magazine, and never under its gate: short of it the gun is dry
	return Effects.ammo_price(ms.unit, f)


## Can the magazine pay for this entry (a dry gun cannot be spent)?
func can_fire(ms: MechState, f: Face) -> bool:
	var price := ammo_price_of(ms, f)
	return price <= 0 or ms.ammo >= price


## The first entry with a condition on its play (Ryan, 26 October, the shield cost: "if you don't
## have the shield, the face cannot be played"): true while the machine's shield
## is short of the entry's shield cost. Every target list reads it, so the die has
## nowhere to land, the screen's drag finds no target, the bot passes it over and END TURN
## pulses; the die shows the cost struck through (Face.short, shown_face). The pattern for any
## conditional entry to come.
func shield_short(ms: MechState, f: Face) -> bool:
	return f != null and f.shield_cost > 0 and ms.unit.shield < f.shield_cost


## The second: an entry that spends a count of its machine's for what it grants (Face.spends, the
## Quintessence Tap's Essence) cannot be played while the machine holds none of it.
func spend_short(ms: MechState, f: Face) -> bool:
	if f != null and f.empties_hopper and Effects.stacks_of(ms.unit, "hopper") <= 0:
		return true   # the Bullion Fragmenter with no Ore: a dead entry (Ryan, 20 November)
	return f != null and not f.spends.is_empty() and Effects.stacks_of(ms.unit, f.spends) <= 0


## Whether its machine cannot pay an entry's price now, whichever it prints: every target list
## and the die's shown entry read this, so each conditional entry behaves as the first did.
func cannot_pay(ms: MechState, f: Face) -> bool:
	return shield_short(ms, f) or spend_short(ms, f)


## What an entry that spends a count would take from its machine now: what it holds, up to the
## entry's most; its most when the machine holds none (the die prints that, struck).
func spend_take(ms: MechState, f: Face) -> int:
	if f == null or f.spends.is_empty():
		return 0
	var held := Effects.stacks_of(ms.unit, f.spends)
	return mini(held, f.spends_up_to) if held > 0 else f.spends_up_to


## Ammo into the magazine, up to its size.
func _reload(ms: MechState, n: int, why: String) -> void:
	if ms.ammo_max <= 0 or n <= 0:
		return
	var add := mini(n, ms.ammo_max - ms.ammo)
	if add <= 0:
		return
	ms.ammo += add
	if not why.is_empty():
		log.append(Templates.say("log.reload", {"name": ms.unit.display_name, "n": add, "cause": why, "have": ms.ammo, "max": ms.ammo_max}))


## What a piece spent on a machine does beside its kind: a printed heat lands on its spender (the Musk Ox's quick
## reload, Rapid with heat its limiter); and a forging machine reloads, what the entry says (the
## quick reload, which the Forge counts as no vent), else the Forge's own for a vent or a shield
## it spends on itself.
func _machine_spend_after(ms: MechState, f: Face, target) -> void:
	if f.heat > 0 and ms.alive():
		_add_heat(ms, f.heat, ms.face_index)
	if ms.ammo_max <= 0:
		return
	if f.reloads_ammo > 0:
		_reload(ms, f.reloads_ammo, Templates.say("log.reload_quick"))
		return
	var on_self: bool = not f.reaches_all and (not (target is MechState) or target == ms)
	var rule := Effects.forge_rule(ms.unit)
	if on_self:
		# A vent reloads its number, a shield its own; an entry both at once reloads once, the
		# greater (Ryan, 8 November: "Once, take the greater number").
		var by_vent := int(rule.get("vent", 0)) if f.cools_machine() else 0
		var by_shield := int(rule.get("shield", 0)) if f.shields_machine() else 0
		if by_vent > 0 or by_shield > 0:
			_reload(ms, maxi(by_vent, by_shield), Templates.say("log.reload_vent") if by_vent >= by_shield else Templates.say("log.reload_shield"))


## The Nob's rage (3 November; its own from the fight's start since 8 November): every Buff or
## Debuff any machine uses, equipment by the kit words and never the engine's shield and vent kinds
## (Ryan, 1 December), stacks Enraged on each live foe on the field that rages, by its rage, a point of attack a stack for the rest of the fight
## (Effects.foe_attack_bonus reads it into every blow and every intent); a weapon, a blank or an
## Integrated shield or vent feeds nothing. The feed is the round's own grant, stacked, so a Purge clears what has gathered and
## the rage goes on.
func _feed_rage(ms: MechState, f: Face) -> void:
	for foe in field_foes():
		if foe.alive() and foe.rage > 0:
			Effects.stack(foe, Effects.STATUS["enraged"], Effects.SKIRMISH, "foe:" + foe.content_id, foe.rage)
			log.append(Templates.say("log.feeds_rage", {"name": ms.unit.display_name, "component": entry_word(ms.unit, f), "target": foe.display_name, "status": str(Effects.status_name("enraged")), "n": Effects.foe_attack_bonus(foe)}))


## Every raging foe's feed on one more non-weapon spend, for the bot: the rage of each live
## foe on the field, summed.
func rage_on_field() -> int:
	var n := 0
	for foe in field_foes():
		if foe.alive():
			n += foe.rage
	return n


# ---------------------------------------------------------------- the Swallowtail's

## The Phased trial's grant (phase_at_once): Phased now, until the round ends, and every foe
## whose pick it was and that can no longer reach it (reaches: every one that is not Phased)
## draws its pick again from the machines in its reach, as the round's opening draws one, so
## its intent moves under the player's eyes. A Phased foe keeps its pick. A swallower is a foe
## as any (Ryan, 27 November: "If phased takes effect immediately, the swallow target should
## change like any other attack"): its swallow is taken on its new pick, under its own guard
## (_swallow: never the last machine in its reach).
func _phase_at_once(w: MechState, src: String) -> void:
	Effects.grant_for_rounds(w.unit, Effects.STATUS["phased"], src, round)
	log.append(Templates.say("log.phased_round", {"name": w.unit.display_name, "status": str(Effects.status_name("phased"))}))
	for foe in field_foes():
		if foe.alive() and foe.target == w and foe.aims_at_one() and is_out(w, foe):
			foe.target = _pick_mech_target(foe)
			_drawn_onto(foe.target)


## Phased lands (Ryan, 15 November: granted "at the end of this round", "with the caveat that
## you have to survive the current round"): as the enemy's turn ends, every machine that waits
## for it and still stands is Phased through the next round's end, acting all the same, in
## reach of what is Phased and of nothing else (reaches). A machine wrecked this turn never
## phases; a Purge that took the wait took the Phased with it. The foes announce the next round
## with it Phased already, so no pick moves under the player. The wait is a status its machine
## carries, so it lands on one Phased already as on any, carrying its Phased through the round
## after; who may lay it there is the grant's question (machine_targets_for).
func _land_phases() -> void:
	for ms in live_mechs():
		if paused(ms) or not Effects.remove(ms.unit, "phasing"):
			continue   # a Swallowed machine's wait pauses with the rest, and lands at the end of the round it is back in
		Effects.grant_for_rounds(ms.unit, Effects.STATUS[Effects.landing_of("phasing")], "buff", round + 1)
		log.append(Templates.say("log.phased_next", {"name": ms.unit.display_name, "status": str(Effects.status_name("phased"))}))
	# A foe that waits for it (a step of its move, `phase`) fades the same way, if it still
	# stands, and never the last foe standing: a fight has a foe to end on.
	for f in field_foes():
		if not Effects.remove(f, "phasing") or not f.alive():
			continue
		var others := 0
		for o in field_foes():
			if o != f and o.alive():
				others += 1
		if others == 0:
			log.append(Templates.say("log.fade_last", {"name": f.display_name}))
			continue
		Effects.grant_for_rounds(f, Effects.STATUS[Effects.landing_of("phasing")], "foe:" + f.content_id, round + 1)
		log.append(Templates.say("log.fades", {"name": f.display_name}))


# ---------------------------------------------------------------- the Giant Sloth's lights

## The slots the lights may aim at (the Giant Sloth's gun at two Charges, Ryan, 30 November: "I had
## intended the pattern to be slots"): every slot of the enemy's formation, a Sprite's or an empty one,
## the front rank first, each left to right.
func light_aims() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in [0, 1]:
		for c in range(columns):
			out.append(Vector2i(r, c))
	return out


## The wave that holds a slot (Ryan, 30 November: "a wave of front-back-front-back across columns, or
## back-front-back-front, depending where its aimed"): one slot a column, its rank turning each column,
## so every slot whose rank and column add to the aimed slot's parity; the front rank's first, then the
## back's, each left to right, the order its lights burst in (a Mine's: the rules' strike order).
func light_wave(aim: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var parity := (aim.x + aim.y) % 2
	for r in [0, 1]:
		for c in range(columns):
			if (r + c) % 2 == parity:
				out.append(Vector2i(r, c))
	return out


## The Sprites one light's burst meets (Ryan, 30 November: "The blasts should have Spread+Penetrate"),
## each once, in the strike order: its slot's own, a twin slot's pair both, then its Spread's slots
## beside it in its rank, left then right, then its Penetrate's other rank of its column (a massive
## Sprite fills its column, so a light meets it once); every Sprite standing as the burst begins, one
## out of the battery `by`'s reach passed by (out_of_reach: Aloft, or Phased where the battery is not),
## its slot's own too. {foes, shapes: each foe's shape, AREA_ALL in the light's slot for the piece's own
## number, AREA_ROW and AREA_COLUMN round it (_area_slots, a strike's geometry)}: the resolver and the
## bot read the same map.
func light_reach(f: Face, slot: Vector2i, by: MechState = null) -> Dictionary:
	var foes: Array[Foe] = []
	var shapes := {}
	var at: Array = [[slot, AREA_ALL]]
	at.append_array(_area_slots(f, slot))
	for pair in at:
		var s: Vector2i = pair[0]
		for foe in slot_foes(s.x, s.y):
			if foe.alive() and not foes.has(foe) and not out_of_reach(foe, by):
				foes.append(foe)
				shapes[foe] = int(pair[1])
	return {"foes": foes, "shapes": shapes}


## The lights laid (Ryan, 30 November: "It fires all 4 cannons at full power, which create a series
## of glowing lights in a pattern over the enemy ranks ... At the end of the round, the lights
## explode"): a light on each slot of the wave holding the slot aimed at (light_wave), its hits waiting
## for the round's end (_burst_lights). The salvo is launched as it fires (Ryan, 1 December: "the salvo
## is launched at that point"), so its record carries the form it fired and its machine as it stood,
## every modifier it carried (his "I'd use the burst bonuses as fired"). The use pays its heat now
## through its machine's pipeline, and what the pipeline vents off it, as a weapon's spend does; and
## what a weapon's use takes goes with the shot (the primers, Spun Up, what waits on the next
## weapon), the burst bringing what they gave it.
func _lay_lights(use: Use) -> void:
	var ms := use.ms
	var f := use.entry
	var raw := use.printed
	var slots := light_wave(use.target)
	var fired: Array = []
	for m in ms.unit.modifiers:
		fired.append(SaveGame._modifier_dict(m).duplicate(true))
	lights.append({"mech": use.index, "slots": slots, "face": raw.to_dict(), "component": raw.component, "fixed": raw.fixed, "tags": raw.tags.duplicate(), "fired": fired, "base_times": use.base_times})
	var paid := hit_number(ms, f, f.power, null, {}, 0, f.heat)
	if int(paid["vent"]) > 0:
		ms.heat = maxi(0, ms.heat - int(paid["vent"]))
	_add_heat(ms, int(paid["heat"]), use.at)
	_spend_primers(ms)
	_spend_with_weapon(ms, f)
	log.append(Templates.say("log.lights_laid", {"name": ms.unit.display_name, "n": slots.size()}))


## The lights burst as the round ends (Ryan, 30 November: "At the end of the round, the lights explode,
## each dealing area damage"), each use's in the order laid and each one use's hits (_hit over its lit
## slots): every light its number on its slot with the piece's Spread and Penetrate round it, no hit
## Targeted, every hit the weapon's, so what they lay lands at the use's one Resolve after all of them
## (his Aftershock on each Sprite hit), its machine read as it fired (_as_fired); then its death check,
## what its hits cash (Cryo's cooling; its heat was paid as it fired: Pays.FREE) and what its kills
## bring. The salvo was launched as it fired, so it bursts whatever has become of its machine since,
## wrecked or Swallowed (Ryan, 1 December: "wrecked they should still go off - the salvo is launched at
## that point").
func _burst_lights() -> void:
	var laid := lights
	lights = []
	light_bursts = []
	for rec in laid:
		var i := int(rec.get("mech", -1))
		if i < 0 or i >= mechs.size():
			continue
		var ms := mechs[i]
		var slots: Array[Vector2i] = []
		for s in rec.get("slots", []):
			slots.append(s if s is Vector2i else Vector2i(int(s[0]), int(s[1])))
		var raw := Face.from_dict(rec.get("face", {}))
		raw.component = str(rec.get("component", ""))
		raw.fixed = bool(rec.get("fixed", false))
		for t in rec.get("tags", []):
			raw.tags.append(str(t))
		var kept_blows := spend_blows
		var kept_acts := last_acts
		spend_blows = []
		last_acts = []
		var kills_before := team_kills
		_holding_returns = true
		_killer = ms
		log.append(Templates.say("log.lights_burst", {"name": ms.unit.display_name}))
		var held := _as_fired(ms, rec.get("fired", []))
		var f := entry_in_use(ms, raw, null)   # the form as it fired, its machine's grants with it
		_base_now = float(rec.get("base_times", 1.0))   # the Commit double it fired with
		var h := _hit(ms, f, null, slots)
		_base_now = 1.0
		_as_now(ms, held)
		_finish_hits(i, ms, f, null, h, Pays.FREE)
		_kills_bring(ms, f, team_kills - kills_before)
		_holding_returns = false
		_killer = null
		_release_returns()
		light_bursts.append({"mech": i, "component": raw.component, "slots": slots, "blows": spend_blows, "acts": last_acts})
		spend_blows = kept_blows
		last_acts = kept_acts


## A machine read as it stood when its lights fired (Ryan, 1 December: "I'd use the burst bonuses as
## fired"): every modifier it carried then (`fired`, as SaveGame writes them) stands in for its own,
## so its buffs, debuffs, passives and modules are those of the shot; each Sprite still meets them with
## its own reads as it stands. Returns [what it carries now, each stood-in modifier's stacks as fired],
## for _as_now to put back.
func _as_fired(ms: MechState, fired: Array) -> Array:
	var live := ms.unit.modifiers
	var then: Array = []
	var stacks := {}
	for d in fired:
		var m := SaveGame._modifier_from(d)
		stacks[m] = m.stacks
		then.append(m)
	ms.unit.modifiers = then
	return [live, stacks]


## The machine as it stands again after a burst read it as it fired (_as_fired), with what the burst
## laid on it meanwhile (the heat its hits give, a passive's grant on a blow blocked): a status new to
## the record joins it, and stacks the burst added to one it held join what it holds now.
func _as_now(ms: MechState, held: Array) -> void:
	var then := ms.unit.modifiers
	var stacks: Dictionary = held[1]
	ms.unit.modifiers = held[0]
	for m in then:
		if not stacks.has(m):
			ms.unit.modifiers.append(m)
		elif m.stacks > int(stacks[m]) and Effects.STATUS.has(m.id):
			Effects.stack(ms.unit, Effects.STATUS[m.id], m.scope, m.source, m.stacks - int(stacks[m]))


# ---------------------------------------------------------------- a swallow and what a foe takes (30 October)

## The machines in the fight a swallow could leave behind: alive, neither Swallowed nor waiting on a
## swallow, whoever may reach them. A swallow needs two, so it never takes the last machine in the
## fight (Floraison's, 30 October; Ryan, 30 November: "last in the fight should be last in the fight,
## not last in reach"), whether or not the swallower reaches the other.
func swallow_room() -> int:
	var n := 0
	for ms in live_mechs():
		if not is_swallowed(ms) and not Effects.has(ms.unit, "swallowing"):
			n += 1
	return n


## The machines a swallow of `by`'s may take: alive, in the fight and within its reach
## (targetable_mechs), none a swallow waits on already.
func swallowable(by = null) -> Array[MechState]:
	var out: Array[MechState] = []
	for ms in targetable_mechs(by):
		if not Effects.has(ms.unit, "swallowing"):
			out.append(ms)   # one a swallow waits on is taken already (it lands as the round ends)
	return out


## The foes a merge would take in now (the King Gel's, 30 October): every other live foe on the
## field of the kinds its move names that the merger reaches (own_side).
func mergeable(f: Foe, a: Dictionary) -> Array[Foe]:
	var kinds := Foe.kinds_named(a)
	var out: Array[Foe] = []
	for o in own_side(f):
		if o != f and kinds.has(o.content_id):
			out.append(o)
	return out


## A merge (the King Gel's, 30 October): every foe of the move's kinds on the field is taken into
## the merger, leaving its slot with no fall (no last act, no split, no kill of the team's, a twin
## keeping the slot alone); the merger regrows the HP they had left and gains the move's value in
## Empowered for each, its own, halving as its turn ends like any, so thinning them first is the
## answer.
func _merge(f: Foe, a: Dictionary) -> void:
	var regrown := 0
	var taken := 0
	for o in mergeable(f, a):
		regrown += o.hp
		# Its Mine goes in with it (Ryan's lean of 9 November: a foe taken in never falls), joining
		# the merger's, so the merger's fall blows them all.
		var carried := mine_of(o)
		if not carried.is_empty():
			Effects.remove(o, "mine")
			log.append(Templates.say("log.takes_mine", {"name": f.display_name, "other": o.display_name}))
			var lays := Lays.new()   # a mark the team laid, landing on the merger as any Mine does (_lay)
			lays.payload = carried["riders"]
			_lay(f, "mine", int(carried["damage"]), lays)
			_close_lays(lays)
		_lift_out(o)
		taken += 1
	var before := f.hp
	f.hp = mini(f.hp_max, f.hp + regrown)
	var lift := maxi(1, int(a.get("value", 1))) * taken
	if lift > 0:
		# Its own Empowered, gained in its own turn like a rallier's share of its rally: it
		# halves as that turn ends, so half reaches its next blow.
		Effects.stack(f, Effects.STATUS["overcharged"], Effects.SKIRMISH, "foe:" + f.content_id, lift)
	var merged := {"name": f.display_name, "move": _move_name(f, a, "merges"), "taken": taken, "hp": f.hp - before, "lift": lift, "status": str(Effects.status_name("overcharged"))}
	log.append(Templates.say("log.move", {"name": f.display_name, "move": merged["move"], "result": Templates.say("log.merges_lift" if lift > 0 else "log.merges", merged)}))
	_refresh_kin()


## A foe leaves the field without falling (taken into another, 30 October): its slot clears, a
## twin keeping it alone, a massive foe out of both ranks; it stands nowhere after and acts no more.
func _lift_out(o: Foe) -> void:
	if o.rank >= 0 and o.column >= 0 and o.column < columns:
		var at := Vector2i(o.rank, o.column)
		var c := _slot_contents(at)
		if c[0] == o:
			_set_contents(at, [c[1], null])
		elif c[1] == o:
			_set_contents(at, [c[0], null])
		for r in [0, 1]:
			if foe_at(r, o.column) == o:
				_set_slot(Vector2i(r, o.column), null)
	o.rank = -1
	o.hp = 0
	o.stays_down = true
	o.target = null


## The source a swallow's status carries: the swallower by its pack and type, so its fall finds
## the machine it holds after a save, with no references kept.
static func swallow_source(f: Foe) -> String:
	return "swallow:%d:%s" % [f.pack_id, f.content_id]


## A foe's swallow on its machine (Floraison's, 30 October, the slate's signature: "swallows a
## machine, out of the fight for a few rounds"): Swallowed for `rounds` rounds, out of the
## fight, where it cannot act, take damage or be targeted, until its rounds run out or its
## swallower falls. A Ward turns it away; it never takes the last machine able to act, nor one
## beyond its reach.
func _swallow(f: Foe, t: MechState, rounds: int) -> void:
	var what := str(f.action.get("name", "swallows"))
	if _move_turned(f, t, f.action, "swallows"):
		return   # Swallowing is a debuff (the rules, Swallowed): what turns one away turns it
	if is_out(t, f) or Effects.has(t.unit, "swallowing") or swallow_room() < 2:
		log.append(Templates.say("log.move", {"name": f.display_name, "move": what, "result": Templates.say("log.nothing_to_take")}))
		return
	# Round End: gains Swallowed (Ryan, 22 November: "Round end, swallow it?"): the machine stays
	# in the fight, hittable, until the round ends (_land_swallows).
	Effects.stack(t.unit, Effects.STATUS["swallowing"], Effects.SKIRMISH, swallow_source(f), rounds)
	log.append(Templates.say("log.move", {"name": f.display_name, "move": what, "result": Templates.say("log.swallows", {"target": t.unit.display_name, "n": rounds, "status": ContentDB.load_default().term_name("swallowed"), "name": f.display_name})}))


## The swallows on their way land as the round ends, after its count (Swallowed, a timer): each
## machine waiting is Swallowed for the swallow's rounds, out of the fight from the next round,
## and the foes on it look elsewhere. The wait is a status its machine carries, so it lands on
## one Phased by then as on any (reaches: what a unit carries is its own): Phased granted as
## the round ends lands after the swallow is taken, and the swallow closes on it (Ryan, 27
## November, of that reading: "your take sounds right"). Granted at once it fades before any
## swallow is taken, and its swallower picks again (_phase_at_once).
func _land_swallows() -> void:
	for ms in mechs:
		var due: Array = ms.unit.modifiers.filter(func(m) -> bool: return m.id == "swallowing")
		if due.is_empty():
			continue
		Effects.remove(ms.unit, "swallowing")
		if not ms.alive() or is_swallowed(ms):
			continue
		# The last machine in the fight is never taken, asked again as the swallow lands: a machine
		# wrecked since the swallower's move leaves the one it took the last, and the swallow lapses.
		if swallow_room() < 2:
			log.append(Templates.say("log.swallow_last", {"name": ms.unit.display_name, "status": str(Effects.status_name("swallowed"))}))
			continue
		# A quarter of its swallower's HP lost from here lets it go ("since the start of the effect":
		# Ryan, 23 November); a second machine taken while it holds one joins the first's count, so
		# the release its chip promised never moves back (the review of 2 November).
		for foe in field_foes():
			if swallow_source(foe) == due[0].source and swallowed_by(foe) == null:
				foe.swallow_mark = foe.hp
		Effects.lay_timer(ms.unit, Effects.STATUS[Effects.landing_of("swallowing")], due[0].source, due[0].stacks)
		ms.assigned = true
		for foe in field_foes():
			if foe.alive() and foe.target == ms:
				foe.target = _repick(foe)
				_drawn_onto(foe.target)
		log.append(Templates.say("log.status_now", {"name": ms.unit.display_name, "status": ContentDB.load_default().term_name("swallowed"), "n": due[0].stacks}))


## The HP a swallower lets its machine go at: a quarter of its HP below its HP as it swallowed
## (Ryan, 31 October, agreeing Claude's lean: a damage threshold, Clair Obscur's stagger in its
## smallest form; a quarter is a round of the team's focus, a third as long as waiting).
static func swallow_release_at(f: Foe) -> int:
	return f.swallow_mark - ceili(f.hp_max / 4.0)


## The damage still to deal a swallower before it lets its machine go: its chip's number, never
## more than it has left (a swallower already under a quarter lets go only as it falls).
static func swallow_left(f: Foe) -> int:
	return clampi(f.hp - swallow_release_at(f), 0, maxi(0, f.hp))


## The machine a foe holds swallowed, or null.
func swallowed_by(f: Foe) -> MechState:
	var src := swallow_source(f)
	for ms in mechs:
		for m in Effects.live(ms.unit):
			if (m.id == "swallowed" or m.id == "swallowing") and m.source == src:
				return ms
	return null


## The HP a gold foe's rage breaks at: a quarter of its HP below its HP as it went gold (the
## swallow's release, the same stagger in its smallest form; 4 November).
static func golden_break_at(f: Foe) -> int:
	return f.golden_mark - ceili(f.hp_max / 4.0)


## The damage still to deal a gold foe before its rage breaks: its chip's number, never more
## than it has left.
static func golden_left(f: Foe) -> int:
	return clampi(f.hp - golden_break_at(f), 0, maxi(0, f.hp))


## Turn End: gains Golden (22 November): a foe that went gold this turn is Golden as the turn
## ends, after its tick, so the count it shows is whole.
func _gold_lands(f: Foe) -> void:
	if not _gold_due.has(f):
		return
	var rounds := int(_gold_due[f])
	_gold_due.erase(f)
	Effects.lay_timer(f, Effects.STATUS["golden"], "golden", rounds)
	f.golden_mark = f.hp
	log.append(Templates.say("log.golden", {"name": f.display_name, "status": str(Effects.status_name("golden")), "n": rounds, "left": golden_left(f), "suppressed": str(Effects.status_name("suppressed"))}))


## The rounds a gold foe's rage has left, this one counted: its Golden's count, 0 while it is calm.
func golden_rounds_left(f: Foe) -> int:
	return Effects.stacks_of(f, "golden")


## A gold foe that has lost a quarter of its HP since it went gold gains Suppressed (4 November,
## Ryan's read of Rajang: the rage is "broken by a bold player with great timing"; a Suppress like
## any since 23 November: "Otherwise you can chain a stagger into a suppress and the boss rolls
## over"), read once a rage. One that lands ends the rage (_suppress); a Numbed stack soaks it,
## and the gold runs its clock. One whose rage ran out on its clock is calm.
func _break_golden() -> void:
	for f in field_foes():
		if f.golden_mark < 0 or not f.alive():
			continue
		if not Effects.has(f, "golden"):
			f.golden_mark = -1
		elif f.hp <= golden_break_at(f):
			_stagger(f, "reels")


func _stagger(f: Foe, why: String) -> void:
	f.golden_mark = -1   # the quarter is read once a rage
	log.append(Templates.say("log.reels", {"name": f.display_name, "status": str(Effects.status_name("golden"))}))
	var stun := Lays.new()   # a Suppress like any (the rules, Golden): laid as every mark is (_lay)
	_lay(f, "suppressed", 1, stun)
	_close_lays(stun)


## A swallower that has lost a quarter of its HP since it swallowed lets its machine go at
## once, and loses nothing else (a lost action on top would be a stun, the stun row's care);
## a swallower whose machine came back on its own clock holds nothing (31 October).
func _release_staggered() -> void:
	for f in field_foes():
		if f.swallow_mark < 0 or not f.alive():
			continue
		if swallowed_by(f) == null:
			f.swallow_mark = -1
		elif f.hp <= swallow_release_at(f):
			f.swallow_mark = -1
			_release_swallowed(f, "reels")


## A swallower down, or reeling from a quarter of its HP lost, lets go of what it holds, at
## once (30 and 31 October).
func _release_swallowed(f: Foe, why: String = "falls") -> void:
	var src := swallow_source(f)
	for ms in mechs:
		var keep: Array = []
		var freed := false
		for m in ms.unit.modifiers:
			if (m.id == "swallowed" or m.id == "swallowing") and m.source == src:
				freed = true
				continue
			keep.append(m)
		if freed:
			ms.unit.modifiers = keep
			if state == State.ASSIGN and not _foes_turn:
				ms.assigned = false   # let go in the player's turn, it acts this round
				_turn_opens(ms)       # on the roll it was owed: its die stood down as the round opened
			log.append(Templates.say("log.lets_go_reels" if why == "reels" else "log.lets_go_defeated", {"name": f.display_name, "target": ms.unit.display_name}))


## The number an entry a foe takes swings for (the `appropriate` step, Gilgamesh's): a weapon's
## printed blow, anything else 1, the fake.
static func stolen_number(face: Face) -> int:
	if face == null or not face.is_weapon():
		return 1
	return maxi(1, face.power)


## A die rolled, `ms`'s: every machine that musters gains a sliver, whichever die rolled (the
## Swallowtail's Muster, Ryan's go of 21 October), and the machine whose die it is its passives on its
## own roll (on_rolled: the Giant Sloth's Power, Ryan, 29 November: "every time its die rolls ... it
## gains Power").
func _rolled(ms: MechState) -> void:
	for other in live_mechs():
		_muster(other, 1)
	if ms != null and ms.alive():
		_fired(ms, Effects.fire(ms.unit, "on_rolled"), "as its die rolls")


## Points on a machine's Muster, up to its cap (a store, which nothing a foe does takes); a charge
## filled is told.
func _muster(ms: MechState, points: int) -> void:
	var rule := Effects.muster_rule(ms.unit)
	if rule.is_empty() or points <= 0 or not ms.alive():
		return
	var per := maxi(1, int(rule.get("value", 30)))
	var cap := maxi(1, int(rule.get("cap", 3))) * per
	var have := 0
	for m in ms.unit.modifiers:
		if m.id == "muster":
			have += m.stacks
	var add := mini(points, cap - have)
	if add <= 0:
		return
	Effects.stack(ms.unit, Effects.STATUS["muster"], Effects.SKIRMISH, "muster", add)
	if (have + add) / per > have / per:
		log.append(Templates.say("log.muster_ready", {"name": ms.unit.display_name, "status": str(Effects.status_name("muster")), "n": (have + add) / per}))


# ---------------------------------------------------------------- the Mine

## A Mine's riders (Ryan, 9 November: "mines combine into one large hit with all keywords
## combined"; "the mine should take the entire result of the spend, then apply it"): {stacks,
## status id -> the stacks of it the spends fired at the foe; dispel, its Purge; chain, its arc
## number; keywords, the flags once each}. The numbered ones add up across every spend that fed it.
const MINE_NUMBERED := ["dispel", "chain"]
## The keywords a Mine carries once each: a stun or a mark it lays (Suppress, Shock, Expose) and
## Disrupt; a rule written on one piece (ignores armour, a web, a swap, a spill) stays with the
## piece, so a Mine's blast always meets armour and webs nothing. Ryan, 9 November: "Area
## modifiers, targeting rules (sweep), and hit counts are ignored. Anything that ties it back to
## the firer is ignored, like lure": Spread and Penetrate are area, Rapid the spend's own, Lure
## the firer's; the hits count in the stacks they fired, never in the Mine's damage.
const MINE_FLAGS := [Face.Keyword.SHOCK, Face.Keyword.SUPPRESS, Face.Keyword.EXPOSE, Face.Keyword.DISRUPT]


## The Mine a foe carries (the Lammergeier's Reverberant Payload, Ryan, 9 November): {damage, the
## status's stacks; riders, as mine_riders_merged gives them}. Empty when it carries none.
static func mine_of(foe: Foe) -> Dictionary:
	var dmg := Effects.stacks_of(foe, "mine")
	if dmg <= 0:
		return {}
	var riders := {}
	for m in foe.modifiers:
		if m.id == "mine" and not m.effects.is_empty() and m.effects[0] is Dictionary:
			riders = mine_riders_merged(riders, m.effects[0])
	return {"damage": dmg, "riders": mine_riders_merged(riders, {})}


## An entry's riders as a Mine would carry them, read off the entry as printed, its every strike's
## stacks and numbers counted: the bot's estimate before the spend. A spend's own Mine takes what
## its hits fired at the target (Hits.mine), deepened, doubled and gated as they were.
static func mine_riders(f: Face) -> Dictionary:
	var hits := maxi(1, f.strikes)
	var stacks := {}
	for k in [Face.Keyword.ABLATE, Face.Keyword.CRYO, Face.Keyword.BRITTLE, Face.Keyword.SAP, Face.Keyword.VOLATILE_GAS]:
		if f.has(k):
			var n := maxi(0, int(f.get(str(Face.NUMBER_FIELDS[k])))) * hits
			if n > 0:
				stacks[str(Face.KEYWORD_STATUS[k])] = n
	var kws: Array = []
	for k in MINE_FLAGS:
		if f.has(k):
			kws.append(str(Face.KEYWORD_NAMES[k]))
	return {"stacks": stacks, "dispel": maxi(1, f.dispel) * hits if f.has(Face.Keyword.DISPEL) else 0,
		"chain": maxi(0, f.chain) * hits if f.has(Face.Keyword.CHAIN) and not f.is_debuff() else 0, "keywords": kws}


## Two Mines' riders as one: each status's stacks and the numbered ones added, the flags once each,
## in a fixed order. A fresh dictionary, neither one changed, since a preview's copy shares its
## fight's.
static func mine_riders_merged(a: Dictionary, b: Dictionary) -> Dictionary:
	var stacks := {}
	for src in [a.get("stacks", {}), b.get("stacks", {})]:
		if src is Dictionary:
			for sid in (src as Dictionary).keys():
				var n := int(src[sid])
				if n > 0:
					stacks[str(sid)] = int(stacks.get(str(sid), 0)) + n
	var out := {"stacks": stacks}
	for key in MINE_NUMBERED:
		out[key] = int(a.get(key, 0)) + int(b.get(key, 0))
	var kws: Array = []
	for k in MINE_FLAGS:
		var name := str(Face.KEYWORD_NAMES[k])
		if Array(a.get("keywords", [])).has(name) or Array(b.get("keywords", [])).has(name):
			kws.append(name)
	out["keywords"] = kws
	return out


## A Mine's words, for the log and the chip's readout: its damage, then its riders, each stack by
## the keyword that lays it where one does ("Mine 6: Ablate 4, Brittle 3, Vitriol 2, Shock").
static func mine_text(mine: Dictionary) -> String:
	var bits: Array[String] = []
	var r: Dictionary = mine.get("riders", {})
	var by_status := {}
	for k in Face.KEYWORD_STATUS.keys():
		by_status[str(Face.KEYWORD_STATUS[k])] = k
	var stacks: Dictionary = r.get("stacks", {})
	var ids: Array = stacks.keys()
	ids.sort()
	for sid in ids:
		var n := int(stacks[sid])
		if n <= 0:
			continue
		var word := Face.keyword_label(int(by_status[sid])).capitalize() if by_status.has(sid) else str(Effects.status_name(sid))
		bits.append(Templates.say("log.status_count", {"status": word, "n": n}))
	for key in MINE_NUMBERED:
		var n := int(r.get(key, 0))
		if n > 0:
			bits.append(Templates.say("log.status_count", {"status": Face.keyword_label(Face.keyword_from_name(key)).capitalize(), "n": n}))
	for name in r.get("keywords", []):
		bits.append(Face.keyword_label(Face.keyword_from_name(str(name))).capitalize())
	var head := Templates.say("chip.mine", {"n": int(mine.get("damage", 0))})
	return head if bits.is_empty() else Templates.say("chip.mine_carries", {"mine": head, "list": ", ".join(bits)})


## The Mine a spend leaves on its target (the Reverberant Payload, Ryan, 9 November: "Enemies
## targeted by the lammergeier's weapons and equipment get a mine on hit"; "One mine per spend";
## "the mine is laid as a rider, so ... applied before the death check"): the machine's flat damage
## and the spend's riders join the Mine the foe carries, one Mine a foe, a reach over every foe's on
## the foe the die was dropped on. Its riders are what the spend's hits fired at the target
## (`riders`, Hits.mine: "the mine should take the entire result of the spend, then apply it",
## Ryan, 9 November), every hit's stacks as its machine laid them and a gated keyword where its
## gate held; its damage stays flat. A Ward turns it away.
func _lay_mine(ms: MechState, target: Foe, riders: Dictionary, through_ward: bool) -> void:
	var n := Effects.mine_damage(ms.unit)
	if n <= 0 or target == null or target.rank < 0:
		return
	var lays := Lays.new()
	lays.through_ward = through_ward   # a rider of the use (his: "the mine is laid as a rider"), through a Ward where its piece ignores one
	lays.payload = mine_riders_merged(riders, {})
	_lay(target, "mine", n, lays)
	if lays.landed != null:
		mine_tally["laid"] += 1
		log.append(Templates.say("log.leaves_mine", {"name": ms.unit.display_name, "target": target.display_name, "mine": mine_text(mine_of(target))}))
	_close_lays(lays)


## `n` damage and `riders` joining the Mine a foe carries, or its first: _lay's landing of a Mine,
## which has asked the Ward.
func _add_mine(foe: Foe, n: int, riders: Dictionary, through_ward := false) -> Effects.Modifier:
	var had := mine_of(foe)
	var m := Effects.stack(foe, Effects.STATUS["mine"], Effects.SKIRMISH, "mine", maxi(0, n), Effects.DECAY_OWN, -1, through_ward)
	if m == null:
		return null
	m.effects = [mine_riders_merged(had.get("riders", {}), riders)]   # a fresh array: the preview's copy shares the fight's
	return m


## The live foes a Mine's blast at a slot meets (Ryan, 9 November: "On death, the mine explodes,
## dealing its damage and keywords in an area, I would probably go for Splash as the shape to
## start"): the slot's own (the foe the drone detonates, or a fallen half's twin), the foes beside it
## in its rank and the other rank of its column, a twin slot's pair both; a massive foe's blast its
## rank's neighbours alone, its column being its own. `by` is the foe that carried the Mine,
## whose blast it is (reaches: what a status does is its carrier's): a Phased carrier's meets
## every foe it would, Phased or not, and any other's passes a Phased foe by, a twin in its
## own slot too. Unsaid, as a carrier that is not Phased reads it.
func mine_reach(rank: int, col: int, massive: bool, by: Foe = null) -> Array[Foe]:
	var out: Array[Foe] = []
	var at: Array[Vector2i] = [Vector2i(rank, col)]
	var row := 0 if massive else rank
	for c in [col - 1, col + 1]:
		if c >= 0 and c < columns:
			at.append(Vector2i(row, c))
	if not massive:
		at.append(Vector2i(1 - rank, col))
	for slot in at:
		for foe in slot_foes(slot.x, slot.y):
			# The slot's own foe carries the Mine, and what a foe carries is its own, Aloft or
			# Phased; a neighbour Aloft is passed over, and so is a Phased foe its carrier
			# cannot reach.
			if foe.alive() and not out.has(foe) and reaches(by, foe) and (slot == at[0] or not Effects.has(foe, "aloft")):
				out.append(foe)
	return out


## A Mine blowing at a slot (Ryan, 9 November): one plain blow of its damage on every foe its reach
## meets (mine_reach), each through its own reads (its Brittle, a Barrier, what it takes; aimed at
## nobody, so a Shock neither doubles it nor is spent) and its armour, and
## Chain's number on every other Shocked foe on the field; then its riders on each foe it met,
## felled or not, as a hit's land: every status's stacks it carries (Ablating, Cryo, Brittle, a
## passive's Vitriol), Purge, Suppress and a web, then Shock and Expose, and Disrupt in the
## player's turn alone, the foes' moves being under way in theirs.
## Nothing ties it to the machine that laid it: no modifier, no deepening, no Cryo cashed. Its
## blows are the "mine" kind for the screen, a beat after what the spend has landed. `where` names
## the foe it blew on, and `by` is that foe, whose blast it is: its blows, its Chain and its riders
## land on what that foe reaches (mine_reach), whoever laid the Mine and whoever set it off.
func _blow_mine(mine: Dictionary, rank: int, col: int, massive: bool, where: String, by: Foe = null) -> void:
	var dmg := int(mine.get("damage", 0))
	var r: Dictionary = mine.get("riders", {})
	var kws: Array = r.get("keywords", [])
	var met := mine_reach(rank, col, massive, by)
	var chain := int(r.get("chain", 0))
	mine_tally["blasts"] += 1
	log.append(Templates.say("log.mine_blows", {"where": where, "mine": mine_text(mine)}))
	var beat := _next_beat()
	for foe in met:
		_mine_blow(foe, dmg, beat, "hits")
	# Its Chain once the blast has landed (Ryan, 24 November: "Resolve: All Sprites with Shock,
	# Static, or Sonic Needle lose {N} HP"): the ping on every foe that conducts, a foe it met
	# among them, before its riders land, so no rider of the Mine rides it (_chain_ping).
	if chain > 0:
		_chain_ping(Templates.say("log.the_mine"), chain, beat if not _enemy_acting else 0, by)
	var all: Array[Foe] = met   # the foes its riders land on: the blast's
	var lays := Lays.new()
	for foe in all:
		_land_banked(foe, r, lays)
	if kws.has("disrupt") and not _enemy_acting and not _round_over:   # in the player's turn alone: past it every Sprite has its move under way or made
		_disrupt(all)
	_close_lays(lays)


## A Mine's banked riders on a Sprite its blast meets, in the order a use's land (RIDER_ORDER), each
## through _lay: what the passives laid, then each keyword's status, the stun and Purge in their
## places. The web and a pin are their pieces' own and no Mine carries them.
func _land_banked(foe: Foe, banked: Dictionary, lays: Lays) -> void:
	var stacks: Dictionary = banked.get("stacks", {})
	var kws: Array = banked.get("keywords", [])
	var keyed := {}   # status -> its keyword's place in the order
	for k in Face.KEYWORD_STATUS.keys():
		keyed[Face.KEYWORD_STATUS[k]] = Face.KEYWORD_NAMES[k]
	for rider in RIDER_ORDER:
		match rider:
			"lays":
				var ids: Array = stacks.keys().filter(func(sid) -> bool: return not keyed.has(str(sid)))
				ids.sort()
				for sid in ids:
					_lay(foe, str(sid), int(stacks[sid]), lays)
			"dispel":
				if int(banked.get("dispel", 0)) > 0:
					_purge_foe(Templates.say("log.the_mine"), foe, int(banked["dispel"]), lays)
			"web", "pin":
				pass
			_:
				var sid: String = Face.KEYWORD_STATUS[Face.keyword_from_name(rider)]
				if stacks.has(sid):
					_lay(foe, sid, int(stacks[sid]), lays)
				elif kws.has(rider):
					_lay(foe, sid, 1, lays)


## One blow of a Mine's blast on a foe: through its Brittle, a Barrier and its armour, aimed at
## nobody (so no Shock is read or spent), for the screen a "mine" blow of the beat.
func _mine_blow(foe: Foe, blow: int, beat: int, verb: String) -> void:
	var hp_before := foe.hp
	var taken := _land_plain(foe, blow, beat, "mine")   # its riders land all the same
	mine_tally["damage"] += clampi(taken, 0, maxi(0, hp_before))
	log.append(Templates.say("log.hit", {"by": Templates.say("log.the_mine"), "target": foe.display_name, "n": blow, "result": Templates.say("log.hp_loss", {"n": taken})}))


## The beat after every blow the spend under way has landed, for a blast to land on its own.
func _next_beat() -> int:
	var beat := 0
	for b in spend_blows:
		beat = maxi(beat, int(b["strike"]) + 1)
	return beat


## The Lorentz Contractor (the Lammergeier's, Ryan, 9 November: "moves all mines to a single target,
## and Exposes that target"): in the rider phase, every Mine the field's other live foes carry joins
## the target's, their damage added and their riders as one, after the spend's own Mine joined it;
## the Expose is its keyword, so the Mine it gathers carries Expose too ("The Expose rider will
## effectively create an AoE expose mine, which we can try and see if it's dangerous"). A Ward on
## the target turns the gather away and the Mines stay where they were. Its machine takes each
## Mine off its foe, so a Mine on a Phased foe it cannot reach stays where it is (reaches).
func _gather_mines(ms: MechState, target: Foe, through_ward: bool) -> void:
	var from: Array[Foe] = []
	for foe in field_foes():
		if foe != target and foe.alive() and reaches(ms, foe) and not mine_of(foe).is_empty():
			from.append(foe)
	if from.is_empty():
		log.append(Templates.say("log.gathers_none", {"name": ms.unit.display_name}))
		return
	if Effects.turns_mark(target, "mine", through_ward):
		log.append(Templates.say("log.ward_turns_mines", {"target": target.display_name, "status": str(Effects.status_name("ward"))}))
		return   # asked first, so the Mines stay where they were
	var total := 0
	var riders := {}
	for foe in from:
		var m := mine_of(foe)
		total += int(m["damage"])
		riders = mine_riders_merged(riders, m["riders"])
		Effects.remove(foe, "mine")
	var lays := Lays.new()
	lays.through_ward = through_ward
	lays.payload = riders
	_lay(target, "mine", total, lays)
	_close_lays(lays)
	mine_tally["gathered"] += from.size()
	log.append(Templates.say("log.gathers", {"name": ms.unit.display_name, "n": from.size(), "target": target.display_name, "mine": mine_text(mine_of(target))}))


## The Syrinx Drone (the Lammergeier's, Ryan, 9 November: "Deals a small amount of damage and
## detonates a foe's combined mine immediately ... The small chip damage makes it add a stack first.
## Try without a cooldown first"): in the rider phase, after the spend's own Mine joined the
## target's, the target's Mine blows now on the target and every foe round it (_blow_mine) and is
## spent, so a target the drone fells blows nothing more at the death check. The blast is the
## Mine's foe's, as at its fall: it reaches what that foe reaches, not what the drone's machine does.
func _detonate(ms: MechState, target: Foe) -> void:
	var mine := mine_of(target)
	if mine.is_empty():
		log.append(Templates.say("log.no_mine", {"name": ms.unit.display_name, "target": target.display_name}))
		return
	Effects.remove(target, "mine")
	mine_tally["detonated"] += 1
	log.append(Templates.say("log.detonates", {"name": ms.unit.display_name, "target": target.display_name}))
	_blow_mine(mine, 0 if target.is_massive() else target.rank, target.column, target.is_massive(), target.display_name, target)


# ---------------------------------------------------------------- what a spend sets off: the tallies, the triggers, the primers, a piece's own grants and forms

## One attack's share of the reach tally (the runner's; the game never reads it).
func _tally_reach(reach: int, dealt: int, aimed_back: bool, heat: int) -> void:
	var k := str(Face.REACH_NAMES.get(reach, reach))
	var t: Dictionary = reach_tally.get(k, {"spends": 0, "damage": 0, "back": 0, "heat": 0})
	t["spends"] += 1
	if aimed_back:
		t["back"] += 1
	t["damage"] += dealt
	t["heat"] += heat
	reach_tally[k] = t


## Hull lost, to a blow, a bite or an overheat (Ryan, 10 October: taking hull damage is any of
## them): the on_hull_damage passives fire (the Nemesis's Crucible, a shield raised, heat
## shed, a buff stacked).
func _hull_damaged(ms: MechState) -> void:
	var parts := _apply(ms, Effects.hull_damaged(ms.unit))
	if not parts.is_empty():
		_log_change(ms.unit.display_name, ", ".join(parts), Templates.say("log.hull_damaged"))
	# What halves on hull damage (Ricochet: Ryan, 11 November, "Lose half stacks of Ricochet on any
	# hull damage"), at each blow, bite or overheat that takes hull.
	var halved := Effects.halve_on_hull_damage(ms.unit)
	if not halved.is_empty():
		_log_change(ms.unit.display_name, ", ".join(halved), Templates.say("log.hull_damaged"))


## The blows of a spend that a foe's armour or Barrier took whole (the Nemesis's rage, Ryan, 11
## November, per blow): the on_blocked passives fire once a blow, one log line for the spend.
func _blows_blocked(ms: MechState, n: int) -> void:
	var parts: Array[String] = []
	for i in range(n):
		for p in _apply(ms, Effects.blow_blocked(ms.unit)):
			if not parts.has(p):
				parts.append(p)
	if not parts.is_empty():
		_log_change(ms.unit.display_name, ", ".join(parts), Templates.say("log.blocked_whole", {"n": n}))


## The primers (Ryan, 2 November; keywords since 3 November; Primed the third since 15 November):
## Charged, Supercooled and Primed ride the weapons a machine fires as Shock, as Cryo and as
## Ablate, one more a strike (Effects.effective_face), and a weapon fired or laid spends a stack
## of each: a Rapid's second fire is a second fire, a salvo one, the Giant Sloth's lights one as they
## fire and none as they burst, and equipment spends nothing.
func _spend_primers(ms: MechState) -> void:
	for id in ["charged", "supercooled", "primed"]:
		if Effects.stacks_of(ms.unit, id) <= 0:
			continue
		Effects.spend_stacks(ms.unit, id, 1)
		log.append(Templates.say("log.spent_on_fire", {"name": ms.unit.display_name, "status": str(Effects.status_name(id)), "left": Effects.stacks_of(ms.unit, id)}))


## What a spend at a foe lays on its own machine (Face.self_statuses as its machine's branches make
## it: the Hardlight Pulse's Hardened Light, the Defence direction's Ward, the Striker's Charged;
## Ryan, 18 November): each status its stacks, or its stacks for every foe the spend reached when it
## says per_foe (a Spread's neighbours among them), up to its cap, on the clock its definition
## names. A machine's Regenerating is the status in a machine's words (shield). Bought by a die
## entry, so a foe's Purge takes it.
func _self_grants(ms: MechState, f: Face, reached: int) -> void:
	for g in f.self_statuses:
		var id := str(g.get("status", ""))
		if not Effects.STATUS.has(id):
			continue
		# A set for every foe the spend reached, beside the flat stacks a `plus` says (the Beam
		# Pavise's "Gain 1 Armoured, plus 1 Armoured for every foe struck").
		var each := bool(g.get("per_foe", false))
		var n := maxi(1, int(g.get("stacks", 1))) * (maxi(0, reached) if each else 1) + (maxi(0, int(g.get("plus", 0))) if each else 0)
		var cap := int(g.get("cap", 0))
		if cap > 0:
			n = mini(n, maxi(0, cap - Effects.stacks_of(ms.unit, id)))   # up to its cap (Hardened Light's 3, 4 or 5)
		if n <= 0:
			continue
		var def: Dictionary = Effects.regenerating_mech() if id == "regenerating" else Effects.STATUS[id]
		Effects.stack(ms.unit, def, Effects.status_scope(def), "buff:" + f.component, n)
		log.append(Templates.say("log.status_now", {"name": ms.unit.display_name, "status": Effects.status_name(id), "n": Effects.stacks_of(ms.unit, id)}))


## The offhand takes up its form at `at` in the cycle (the Macaque's, Ryan, 19 November): its chip
## and its riders, the form's own (Effects.hold_form). A machine with no offhand takes nothing.
func _take_up_form(ms: MechState, at: int) -> void:
	var forms := Effects.offhand_forms(ms.unit)
	if forms.is_empty():
		ms.offhand = -1
		return
	ms.offhand = posmod(at, forms.size())
	Effects.hold_form(ms.unit, forms[ms.offhand])


## The offhand turns to its next form, the first after the last (Ryan, 19 November: "It cycles after
## a spend"): after every weapon and equipment the machine spends at a foe, so the next one rides it.
func _turn_offhand(ms: MechState) -> void:
	if ms.offhand < 0:
		return
	_take_up_form(ms, ms.offhand + 1)
	log.append(Templates.say("log.offhand", {"name": ms.unit.display_name, "form": Effects.held_form(ms.unit)}))


# ---------------------------------------------------------------- the marks and the stun: the needles, a strike's return, the spill, the Paradox, Lure and Disrupt

## The machine whose Sonic Needles lay this status (Effects.needle_rule: the echidna's, Ryan, 20
## November), the first in the team's order still in the fight; null when none does, and the
## status lands as any rider's. A Swallowed machine's rule waits with it; a Phased one's holds,
## since it acts on everybody.
func needler_of(sid: String) -> MechState:
	for ms in mechs:
		if ms.alive() and not is_swallowed(ms) and str(Effects.needle_rule(ms.unit).get("status", "")) == sid:
			return ms
	return null


## Needles landing on a foe (Ryan, 20 November: "Striking a foe, or getting struck by one, grants
## that foe a stack of Sonic Needle"): a stack at a time, each the needle its machine's rule makes
## (Effects.needle_spec), and the stack that brings the foe to the rule's count fires the bolt
## (_needle_bolt) before the next lands, so two stacks on a foe at two fire it once and leave one
## (two under a bolt that leaves a stack). A foe's Ward turns them away as any mark (_lay, which has
## asked it). A felled foe takes them as a rider lands on it, and its bolt fires all the same (no
## trigger goes unfired). Each needle is noted for the screen as it lands (_show_needle).
func _lay_needles(ms: MechState, foe: Foe, n: int, lays: Lays) -> int:
	var rule := Effects.needle_rule(ms.unit)
	var sid := str(rule["status"])
	var spec := Effects.needle_spec(rule)
	var laid := 0
	for i in range(n):
		if Effects.stack(foe, spec, Effects.SKIRMISH, "mech", 1, Effects.DECAY_OWN, -1, lays.through_ward) == null:
			return laid
		laid += 1
		var shown := _show_needle(ms, foe, sid, lays.answers)
		if Effects.stacks_of(foe, sid) >= int(rule["at"]):
			var pinged := _needle_bolt(ms, foe, rule)
			shown["left"] = Effects.stacks_of(foe, sid)
			shown["bolt"] = pinged
	return laid


## A needle landing, for the screen to fly from its machine's spines (Ryan, 2 December: "is there a
## way to actually incorporate the spines into when it applies Sonic Needle"): in a spend, or a
## light's burst, a "needle" blow of its own beat after everything the use has landed, which takes
## nothing; in the foes' turn, the needle a struck machine answers a blow with (`answers`, the blow's
## seq), a record in turn_needles. Returns the record, to note the bolt it fires; a scratch one where
## nothing plays it (a needle the round's end lays).
func _show_needle(ms: MechState, foe: Foe, sid: String, answers: int) -> Dictionary:
	var rec := {"foe": foe, "status": sid, "after": Effects.stacks_of(foe, sid), "left": -1}
	if _killer != null and not _enemy_acting:
		rec.merge({"strike": _next_beat(), "taken": 0, "hp": foe.hp, "kind": "needle", "weapon": false, "by": mechs.find(ms)})
		spend_blows.append(rec)
	elif _enemy_acting and answers >= 0:
		rec.merge({"mech": mechs.find(ms), "seq": answers, "bolt": []})
		turn_needles.append(rec)
	return rec


## The bolt the needles bring (Ryan, 20 November: "On 3 stacks, the Echidna fires Chain 2, then
## consume all stacks on this foe"; his answer that day: "targeted at nothing. So the foe that hit 3
## stacks and procced it would take 2 by definition"): Chain's ping of its number on every
## conductor on the field, the foe it fires from among them while it stands (_chain_ping: HP lost
## flat, no hit, so no rider, no needle, no Shock doubled or spent); then the rule takes that
## foe's stacks, every one, or down to a step's count (Chaos's, Ryan, 21 November: "reduce stacks
## to 1"). In a spend, its blows
## land a beat after the spend's for the screen; what it fells falls at the death check that follows,
## the spend's, or in the foes' turn the one after the action whose blow brought it (a striker it
## fells strikes no more: _strike). The bolt is the Echidna's, since it fires it (Ryan, 27
## November, of whose it is while a unit is Phased: "worded in the Echidna passive as "the
## echidna fires" so that should be the source"): from a Phased Echidna it pings every conductor,
## and from one that is not it passes the Phased ones by, whatever the foe it fires in. Its pings
## are "bolt" blows for the screen, a beat after the needle that fired it, each saying whose bristle
## fired it and what it left in the foe it fired in. Returns the pings (_chain_ping's), for the
## foes' turn's record of the needle (turn_needles).
func _needle_bolt(ms: MechState, foe: Foe, rule: Dictionary) -> Array:
	var sid := str(rule["status"])
	var chain := int(rule.get("chain", 0))
	log.append(Templates.say("log.needles", {"name": ms.unit.display_name, "target": foe.display_name, "chain": ContentDB.load_default().term_name("chain"), "n": chain}))
	var noted := spend_blows.size()
	var pinged := _chain_ping(ms.unit.display_name, chain, _next_beat() if not _enemy_acting else 0, ms, "bolt")   # the foes' turn records no blow on a foe
	var keeps := int(rule.get("keeps", 0))
	if keeps <= 0:
		Effects.remove(foe, sid)
	else:
		Effects.spend_stacks(foe, sid, maxi(0, Effects.stacks_of(foe, sid) - keeps))
	for k in range(noted, spend_blows.size()):
		spend_blows[k].merge({"by": mechs.find(ms), "status": sid, "from": foe, "left": Effects.stacks_of(foe, sid)})
	return pinged


## A foe's debuff move landing on a machine (the rules: "a move that would deal none is a debuff, a
## rider-only hit"): a hit, so the machine's When Hit answers it (_struck_by: the Echidna's needle,
## the Nemesis's heat), a Ward or a Rage turning its debuff away or not, as a blow's riders turned
## away leave its hit. Once a machine a move, whichever of its steps lands there (the Shriek's Sapped
## is its every-Frame step). A step of a blow's move (a Commit's Purge, Collect's take) is no hit
## of its own: the blow is the move's hit.
func _debuff_hit(f: Foe, t: MechState) -> void:
	if Foe.kind_of(f.action) != "debuff" or t == null or _move_hits.has(t) or not t.alive() or is_out(t, f):
		return
	_move_hits.append(t)
	_struck_by(t, f, _move_seq)


## A debuff move at every machine (scorch_all, brittle_all, sap_all, corrupt_all) hits each it
## reaches, left to right (_debuff_hit).
func _debuff_hit_all(f: Foe) -> void:
	for ms in targetable_mechs(f):
		if not f.alive():
			return
		_debuff_hit(f, ms)


## A foe's hit landing on a machine (on_struck), whatever the hit dealt (his of 15 October: "I
## thought mitigation would be ok"): the heat the machine's passives give it for the hit (the
## Nemesis's Crucible Capacitor, Ryan, 24 November: "simplify the nemesis to just When Hit: gain 1
## heat"), a striker already down included; then what they lay on a living striker, a hit's worth
## (the echidna's needle, Ryan, 20 November: "getting struck by one, grants that foe a stack"),
## told and gained as a spend's riders are. A wreck the hit made gains and lays nothing. What
## it lays, it lands on its striker, so a machine that is not Phased lays nothing on a Phased
## one (reaches; his to keep, Ryan, 28 November, of this reading, the ninth of the list of the
## 27th: "Yes those 9 and 10 are correct"); what it gains is its own.
func _struck_by(ms: MechState, f: Foe, answers: int = -2) -> void:
	if not ms.alive() or is_swallowed(ms):
		return
	var parts := _apply(ms, Effects.fire(ms.unit, "on_struck"))
	if not parts.is_empty():
		_log_change(ms.unit.display_name, ", ".join(parts), Templates.say("log.when_hit"))
	if not f.alive() or not reaches(ms, f):
		return
	var lays := Effects.struck_lays(ms.unit)
	if lays.is_empty():
		return
	var marks := Lays.new()
	marks.by = "%s, struck," % ms.unit.display_name
	if answers >= -1:
		marks.answers = answers   # a debuff move's hit (_debuff_hit): its move, as the screen's replay names it
	else:
		marks.answers = int(turn_events[turn_events.size() - 1].get("seq", -1)) if not turn_events.is_empty() else -1   # the blow just landed (_strike), which the screen's replay lands first
	for pair in lays:
		_lay(f, str(pair[0]), int(pair[1]), marks)
	_close_lays(marks)


## Spillover: `amount` of a blow, past the kill of the front-rank `foe`, carries into the foe
## behind it in the column as plain damage, a blow of the hit's landing as every blow does
## (_land_blow: the weapon's damage, so a Barrier takes it, then its armour); it
## counts as the spend's kill where it fells one and carries no keyword of the blow, and, aimed at nobody, it
## neither doubles on a Shock nor spends one (29 October). A foe behind
## that the blow already reaches (a penetrate) takes the strike itself, never a spill too, and
## one already fallen takes nothing: nothing stands behind the back rank, so the damage is lost.
## `strike`: the strike it spills from, for the blow it records. `whole`: a later strike's whole
## number, a weapon's, which lands as its blow even at 0 (its Brittle added); a kill's excess of 0
## carries nothing.
func _spill(ms: MechState, f: Face, foe: Foe, amount: int, hit: Array[Foe], strike: int, whole: bool = false) -> void:
	var behind: Foe = back[foe.column] if foe.column >= 0 and foe.column < columns else null
	if (amount <= 0 and not whole) or behind == null or not behind.alive() or hit.has(behind) or out_of_reach(behind, ms):
		return
	var behind_taken := _land_plain(behind, amount, strike, "spill")
	log.append(Templates.say("log.spills", {"name": ms.unit.display_name, "n": behind_taken, "target": behind.display_name}))


## Stacks this machine is applying, deepened by its on_stack passives (the Stingray's
## Exothermic Suite: a stack for each `per_heat` of heat carried, the content's number, on
## every stack it applies, to a foe, an ally or itself). Numbed is never deepened: it is exempt from every interaction (Ryan,
## 2 October), and Effects.extra_stacks says so.
func _stacks_from(ms: MechState, status_id: String, n: int) -> int:
	if n <= 0:
		return n
	var extra := Effects.extra_stacks(ms.unit, status_id, ms.heat)
	if extra > 0:
		log.append(Templates.say("log.runs_hot", {"name": ms.unit.display_name, "n": extra, "status": str(Effects.status_name(status_id))}))
	return n + extra


## Suppress: the foe loses its next action (this round's, or the next round's when it has
## already acted this turn or the round is ending). The stun's own landing, reached through _lay
## alone, which has asked the Ward (a Ward turns the stun away as it turns any mark, Ryan,
## 2 November). A Numbed foe (Ryan, 2 November, in place of the roll of 26 September): the stun
## strips a stack and lands nothing, so a foe with Numbed N takes N+1 stuns in a round to stun
## again; the foe gains its stun resist in stacks as it recovers, after its turn's decay, and
## a stack goes as each turn of its own ends (_enemy_turn), so the chip counts the rounds until one stun
## lands. A foe already suppressed gains nothing more: Suppressed never stacks and never
## carries (Ryan, 17 October: "Suppressed is suppressed - they lose their next action. It does
## not stack, it does not carry"), so a Paradox tripping on a suppressed foe is wasted, its
## meter spent.
func _suppress(foe: Foe, through_ward := false) -> bool:
	# A foe that has already acted this turn loses its next action instead of one it has taken,
	# and so does one that stepped up mid-round (a split's half), the round's turn being over;
	# and while the round ends (_round_over: a web's burst, the gas, a Paradox either trips) every
	# foe loses its next.
	var next := _round_over or _acted.has(foe) or foe.fresh
	if foe.immune_to("suppress"):
		log.append(Templates.say("log.immune", {"name": foe.display_name, "status": str(Effects.status_name("suppressed"))}))
		return false   # its own Ability (Foe.immune): nothing gained, and nothing for the Paradox
	if suppressed_through(foe, round + 1 if next else round):
		log.append(Templates.say("log.already", {"name": foe.display_name, "status": str(Effects.status_name("suppressed"))}))
		return false
	var numbed := Effects.stacks_of(foe, "numbed")
	if numbed > 0:
		Effects.spend_stacks(foe, "numbed", 1)
		log.append(Templates.say("log.numbed_strip", {"name": foe.display_name, "status": str(Effects.status_name("numbed")), "left": numbed - 1, "suppressed": str(Effects.status_name("suppressed"))}))
		return false
	if Effects.grant_for_rounds(foe, Effects.STATUS["suppressed"], "mech", round + 1 if next else round, through_ward) == null:
		return false
	if Effects.has(foe, "golden"):
		# A stun breaks a golden rage (4 November, Ryan's read: it "transforms back after a time
		# or getting staggered"), the Suppress already its lost action.
		Effects.remove(foe, "golden")
		foe.golden_mark = -1
		log.append(Templates.say("log.golden_breaks", {"name": foe.display_name, "status": str(Effects.status_name("golden")), "suppressed": str(Effects.status_name("suppressed"))}))
	return true


## The Suppressed that cost a foe this round's turn, gone as that turn ends; one laid for its
## next action (on a foe that had acted, or one that stepped up this round) stays for it.
func _spend_suppress(f: Foe) -> void:
	f.modifiers = f.modifiers.filter(func(m) -> bool: return not (m.id == "suppressed" and m.scope == Effects.ROUNDS and m.expires_round <= round))


## Is the foe's action of round `r` already lost to a Suppressed it carries? The fight's own read as a
## stun lands (lay_gain, the web's burst), and the bot's of what a web bursting as the round ends would stun (Policy.web_stuns).
func suppressed_through(foe: Foe, r: int) -> bool:
	for m in Effects.live(foe):
		if m.id == "suppressed" and (m.expires_round < 0 or m.expires_round >= r):
			return true
	return false


## The count that knocks a foe out through Paradox: the lowest any live machine runs, or 0 when
## no machine runs the meter (the screen's chips read it).
func paradox_count() -> int:
	var at := 0
	for ms in live_mechs():
		var t: int = Effects.paradox(ms.unit)[1]
		if t > 0 and (at == 0 or t < at):
			at = t
	return at


## A mark a foe's Ward turned away (28 October), noted once a spend.
static func _note_turned(turned: Dictionary, foe: Foe, status_id: String) -> void:
	var ids: Array = turned.get(foe, [])
	if not ids.has(status_id):
		ids.append(status_id)
	turned[foe] = ids


## One line a foe for the marks its Ward turned away in a spend (28 October).
func _tell_turned(turned: Dictionary) -> void:
	for foe in turned.keys():
		var names: Array[String] = []
		for id in turned[foe]:
			names.append(str(Effects.status_name(id)))
		log.append(Templates.say("log.ward_turns", {"name": foe.display_name, "status": str(Effects.status_name("ward")), "list": ", ".join(names)}))


## A Sprite has just gained a status from a source, as the source closes (an application: _close_lays
## calls this once a status a Sprite, `n` what the source gained it): every live machine's on_foe_status
## passive answers. The Baboon's Pocket Paradox, a meter since 10 October (Ryan, 30 November: "When any
## Sprite gains one or more stacks of a Debuff other than Paradox or Suppressed, that Sprite gains 1
## Paradox"; "based on the timing of status application in resolve, even a multi hit weapon should only
## grant one paradox per status, not per hit"): a debuff a source gained it feeds it one Paradox however
## many hits or stacks brought it, deepened like any status its machine applies, and at its count the
## Sprite is Suppressed and the Paradox clears. Neither Paradox nor
## Suppressed feeds it, from any source, so the trip never feeds itself. Numbed is a buff a Purge
## lowers and nothing else touches (2 November). A felled Sprite's gains count too.
func _foe_gained_status(foe: Foe, status_id: String, n: int = 1) -> void:
	if not feeds_paradox(status_id) or n <= 0:
		return   # a felled foe's gains count too: a trigger never goes unfired for a death checked last (3 November)
	for ms in live_mechs():
		var meter := Effects.paradox(ms.unit)
		if meter[1] <= 0 or not reaches(ms, foe):
			continue   # the meter's machine lays the Paradox: none on a Phased foe it cannot reach
		var lays := Lays.new()   # laid as any mark (_lay): a Ward turns it away, and at its count it trips (_lay_paradox)
		var laid := _lay(foe, "paradox", _stacks_from(ms, "paradox", meter[0]), lays)
		_close_lays(lays)
		if laid > 0 and not Effects.has(foe, "paradox"):
			return   # it tripped: the gain is spent


## Whether a status gained feeds the Pocket Paradox (Ryan, 30 November: "a Debuff other than Paradox or
## Suppressed"): a debuff but those two; never Numbed, a buff.
static func feeds_paradox(status_id: String) -> bool:
	return not (status_id in ["paradox", "suppressed"]) and Effects.status_kind(status_id) == "debuff"


## Lure (decided 2 October, in place of taunt and beacon): every foe this entry reached turns
## on the spender for the round, intents and all. No status and no chip: the arrow changing
## is the record. A lured foe whose move has no target (a blow at every machine included)
## keeps doing it, and the log says so. A pick turns only where its foe may target the spender
## (is_out): a Phased machine's Lure turns the Phased foes it reaches and no other, whose
## picks stand.
func _lure(ms: MechState, foes: Array) -> void:
	var turned: Array[String] = []
	var idle: Array[String] = []
	var blind: Array[String] = []
	for foe in foes:
		match keyword_turned(ms, null, Face.Keyword.LURE, foe):
			"fresh":
				continue   # one that stepped up mid-round has had its round: nothing to turn
			"idle":
				idle.append(foe.display_name)   # a move at every machine or at nobody holds no pick
			"blind":
				blind.append(foe.display_name)   # it cannot target the spender, so its pick stands
			_:
				if foe.target != ms:
					foe.target = ms
					turned.append(foe.display_name)
					_turned_by_use += 1
	if not turned.is_empty():
		log.append(Templates.say("log.lures", {"name": ms.unit.display_name, "list": ", ".join(turned)}))
		_drawn_onto(ms, turned.size())   # Warden I: an Armoured for each Sprite turned
	if not idle.is_empty():
		log.append(Templates.say("log.lured_idle", {"list": ", ".join(idle), "n": idle.size()}))
	if not blind.is_empty():
		log.append(Templates.say("log.lured_blind", {"list": ", ".join(blind), "name": ms.unit.display_name}))


## Warden I (the White Rhino's, Ryan, 16 December: "When any Sprite changes its intended target to the
## White Rhino, the Rhino gains 1 Armoured"; "That way the commander power unambiguously works as well"):
## a Sprite's pick moving onto this machine, by any cause, gives it the step's Armoured, a Sprite at a
## time: a Lure's turn, Decoy's, and a pick drawn again because its machine fell, was Swallowed or
## Phased, or a Disrupt left it none, the strike's own among them. The pick a Sprite announces as the
## round opens is no change (the session's reading), and a pick already on it changes nothing. Armoured
## on a Frame lasts until its side's next turn starts, so it stands through the blows it drew. `times`,
## the Sprites one Lure turned together, told in one line.
func _drawn_onto(to, times := 1) -> void:
	var ms := to as MechState
	if ms == null or not ms.alive() or times <= 0:
		return
	var n := Effects.drawn_armour(ms.unit) * times
	if n <= 0:
		return
	var bm := Effects.grant_buff(ms.unit, "braced", n, "drawn", round)
	if bm != null:
		log.append(Templates.say("log.gains", {"target": ms.unit.display_name, "n": n, "status": bm.name}))


## Disrupt (decided 2 October): the foe does its other move instead, this round, the new
## intent shown at once. Deterministic: the next move in its list that its conditions allow,
## so a boss with three moves steps through its pattern; a foe with nothing else open is not
## moved. The new move keeps the pick while the machine stands.
func _disrupt(foes: Array) -> void:
	for foe in foes:
		match keyword_turned(null, null, Face.Keyword.DISRUPT, foe):
			"fresh":
				continue
			"committed":
				# A follow-up announced a round ahead holds (Ryan, 2 November: "cannot be Disrupted"):
				# the move that named it was the window, and a Suppress still takes it.
				log.append(Templates.say("log.committed", {"name": foe.display_name, "move": str(foe.action.get("name", ""))}))
				continue
			"immune":
				# Its own Ability (Foe.immune): a move no Disrupt turns, the fight's own (the Obsidian
				# Tyrant's Firestorm, the Ruby Colossus's Ultima); a Suppress still holds it a round.
				log.append(Templates.say("log.immune_disrupt", {"name": foe.display_name, "move": str(foe.action.get("name", ""))}))
				continue
		var next := disrupt_next(foe)
		if next.is_empty():
			log.append(Templates.say("log.disrupted_idle", {"name": foe.display_name}))
			continue
		var was := str(foe.action.get("name", ""))
		var aimed: bool = foe.aims_at_one()   # the move it leaves held a pick, its intent, shown
		foe.action = next   # a Countdown it runs is untouched: at 0, its move waits a round
		foe.last_special = "" if foe.attacks() else str(foe.action.get("id", ""))
		foe.ally_pick = _pick_ally(foe, _casters_ahead(foe))   # its new move draws its own pick among its own, the player's shift
		# Its pick holds (Ryan, 26 October: the intent moves on a Disrupt "only if the disrupt would
		# result in an invalid target"): a new one when the machine is gone or beyond its reach, or
		# when the move it leaves aimed at no one machine (a brace, a blow at every machine) and so
		# held no pick; and none at all when the move it turns to is aimed at no one machine.
		var t := foe.target as MechState
		if not foe.aims_at_one():
			foe.target = null
		elif t == null or not t.alive() or is_out(t, foe) or not aimed:
			foe.target = _repick(foe)
			if foe.target != t:
				_drawn_onto(foe.target)
		log.append(Templates.say("log.disrupted", {"name": foe.display_name, "move": str(next.get("name", "")), "was": was}))


## The move a disrupt turns this foe to: the next in its pattern, the first legal move after its
## current one, wrapping; empty when it has nothing else open. The spend and the bot read it here.
func disrupt_next(foe: Foe) -> Dictionary:
	var others: Array = []
	for a in legal_actions(foe):
		if a != foe.action:
			others.append(a)
	if others.is_empty():
		return {}
	var start: int = foe.actions.find(foe.action)
	var next: Dictionary = others[0]
	for k in range(1, foe.actions.size() + 1):
		var cand: Dictionary = foe.actions[(start + k) % foe.actions.size()]
		if others.has(cand):
			next = cand
			break
	return next


# ---------------------------------------------------------------- the gauges: a cleanse, shield, heat and the overheat's burn

## The cleanse keyword on a shield or vent component: whoever it was spent on loses every
## cleansable status (a foe's jam, Corrupted, Ablating, Scorched), and the log says which.
func _cleanse_with(ms: MechState, who: MechState, f: Face) -> void:
	if not f.has(Face.Keyword.CLEANSE):
		return
	var gone := Effects.cleanse(who.unit)
	if gone.is_empty():
		log.append(Templates.say("log.cleanse_none", {"name": ms.unit.display_name, "target": who.unit.display_name}))
	else:
		log.append(Templates.say("log.cleanses", {"name": ms.unit.display_name, "target": who.unit.display_name, "list": ", ".join(gone)}))


## A corrupted entry's bite against a shield and a hull: shield first, whole, then hull,
## never armoured. Shared by the real bite and the forecast.
static func _bite(shield: int, hull: int, amount: int) -> Dictionary:
	var absorbed := mini(shield, amount)
	return {"shield": shield - absorbed, "hull": hull - (amount - absorbed)}


## Heat only climbs here, past the maximum too. What stands past it burns as the player's turn
## ends (Ryan, 22 September: every burn lands at once, never as a spike when a component is
## spent), so a machine run hot can still be vented before it burns; its shield breaks the moment
## the gauge first passes the maximum (_overheat; Ryan, 9 December: "change overheat to blow the
## shield immediately on gain"), before anything answers the gain. Gaining heat then fires the
## on_heat_gain passives (which may raise shield, never heat).
func _add_heat(ms: MechState, amount: int, entry: int = -1, own: bool = false) -> void:
	if amount > 0:
		# The heat a use's own entry lays is a step of the use (spend_steps), and so is the shield
		# gaining it stands up, after it; `own` marks a use's heat that names no entry (the
		# Incinerator's, with the spend's first hit).
		var stepped := _using and (entry >= 0 or own)
		var heating := _gauges(ms)
		if entry >= 0 and ms.heat <= ms.heat_max and ms.heat + amount > ms.heat_max:
			ms.hot_entry = entry   # a spend took the gauge past its maximum: the overheat's what-ifs land on it
		ms.heat += amount
		_overheat(ms, ms.hot_entry)
		if stepped:
			_spend_step(ms, "heat", amount, heating)
		var gaining := _gauges(ms)
		_fired(ms, Effects.fire(ms.unit, "on_heat_gain", amount), Templates.say("log.on_heat"))
		if stepped and ms.unit.shield > int(gaining[0]):
			var hook := Effects.source_name(ms.unit, "on_heat_gain", "shield_per_heat")
			if hook.is_empty():
				hook = Effects.source_name(ms.unit, "on_heat_gain", "add_shield")
			_spend_step(ms, "heat_gain", ms.unit.shield - int(gaining[0]), gaining, hook)


## The overheat (Ryan, 9 December: "We need to make it clear that overheating is going to kill the
## shield ... change overheat to blow the shield immediately on gain"; until then it came as the
## turn ended, a machine that went past its maximum and vented back under before END TURN keeping
## its shield): the first time since its last reboot that a machine's heat stands past its
## maximum, its shield breaks at once, whatever heated it and whenever (its own spend, the heat a
## pull or a pass lands on it, a hit's heat in the enemy's turn, its turn's start, the seal's heat
## as the turn ends), and what an overheat sets off fires, on the entry whose spend took it there
## (`culprit`). Once between reboots, whatever its shield stood at. Its burn stays the turn's end's
## (_burn_stacks). A Swallowed machine has it the turn it is back, as its burn waits (_burn_stacks
## reads the gauge again then), and a wreck has none.
func _overheat(ms: MechState, culprit: int = -1) -> void:
	if ms.overheated or ms.heat <= ms.heat_max or paused(ms) or not ms.alive():
		return
	ms.overheated = true
	var at := mechs.find(ms)
	var broke := ms.unit.shield > 0
	if broke:
		log.append(Templates.say("log.overheat_breaks", {"name": ms.unit.display_name, "status": ContentDB.load_default().term_name("broken")}))
		ms.unit.shield = 0
		if _blow_event.size() == 2 and int(_blow_event[1]) == at and int(_blow_event[0]) < turn_events.size():
			var ev: Dictionary = turn_events[int(_blow_event[0])]
			ev["shield"] = 0
			ev["broke_shield"] = true   # the blow's heat broke it: the replay shatters it on the blow's beat
	overheat_log.append({"mech": at, "broke": broke})
	_note_break(ms)
	_overheat_marks(ms, culprit)


## Shield gained from any source, capped at the maximum; gaining any fires the on_shield_gain
## passives (which may shed heat, never raise shield). Returns what stood up.
func _gain_shield(ms: MechState, amount: int) -> int:
	if amount <= 0:
		return 0
	_note_break(ms)
	if ms.shield_broken:
		return 0   # a broken shield gains none by any method until its machine reboots: no regen, no passive, no entry raises it
	var gained := ms.unit.recharge_shield(amount)
	if gained > 0:
		_fired(ms, Effects.fire(ms.unit, "on_shield_gain", gained), Templates.say("log.on_shield"))
	return gained


## A shield component spent on an ally fires the spender's on_shield_granted passives on
## that ally (the Phase Conjugator's Armoured): heat the ally sheds, statuses it gains. Fires
## on the spend, whatever the shield gained.
func _shield_granted(ms: MechState, who: MechState, amount: int) -> void:
	var r := Effects.shield_granted(ms.unit, who.unit, amount)
	var parts: Array[String] = []
	var vented := mini(who.heat, int(r["vent"]))
	if vented > 0:
		who.heat -= vented
		parts.append(Templates.say("log.heat_loss", {"n": vented}))
	for name in r["statuses"]:
		parts.append(str(name))
	if not parts.is_empty():
		_log_change(who.unit.display_name, ", ".join(parts), Templates.say("log.whose", {"name": ms.unit.display_name, "piece": Templates.say("log.escort")}))


## The Puffin's pull (on_buff_granted's pull_heat; Ryan, 11 November: "Using an equipment on an
## ally moves some of its heat to the Puffin"; 19 November, "I think 4 for the Puffin"): a piece of
## equipment spent on an ally takes up to the passive's number of that ally's heat, the stacks past
## its maximum first (heat is one gauge), onto the spender, through the heat path, so a passive
## on heat gained answers it and the spender may pass its own maximum. Fires on the spend, whatever
## the equipment did.
func _pull_heat(ms: MechState, who: MechState) -> void:
	var r := Effects.fire(ms.unit, "on_buff_granted", 0, who.unit)
	var pulled := mini(who.heat, int(r["pull"]))
	if pulled <= 0:
		return
	who.heat -= pulled
	_add_heat(ms, pulled, ms.face_index)
	log.append(Templates.say("log.takes_heat", {"name": ms.unit.display_name, "n": pulled, "target": who.unit.display_name}))
	_rage_cooled(who)   # a raging ally its pull takes to nothing reboots now (the Nemesis's Rage: "regardless of how it got there")


## The Puffin's dump (Face.passes_heat; Ryan, 11 November: "A locked piece can transfer the
## Puffins heat to another unit along with a buff based on heat moved", "just allies"; 5 December:
## "Move Heat from the Puffin to the target until the target has 75% heat (rounded down)", 7
## December at 60%): as much of its machine's heat, its overheat first, as takes the ally to its
## share of its own maximum (heat_passed), through the heat path (the ally's on_heat_gain answers
## it: the Storm Petrel's shield); the rest stays on the machine. Returns the stacks it grants: one
## for every heat_per_stack passed, rounded down.
func _pass_heat(ms: MechState, who: MechState, f: Face) -> int:
	var passed := heat_passed(ms, who, f)
	if passed <= 0:
		return 0
	ms.heat -= passed
	log.append(Templates.say("log.passes_heat", {"name": ms.unit.display_name, "n": passed, "target": who.unit.display_name}))
	_add_heat(who, passed)
	return passed / maxi(1, f.heat_per_stack)


## The Heatsink's split (the Overdrive Injector over every other Frame; Ryan, 5 December: "fully dump
## the Puffin to all other allies evenly", 7 December: "An 18 heat Puffin gives each ally 6 heat and 3
## empowered"): its machine's heat split evenly over every other Frame the use reaches, rounded down,
## each share up to what takes that Frame to its share of its own maximum (heat_room); what no share
## carries, the remainder and what a Frame could not take, stays on the machine. Returns each
## Frame's stacks, by the Frame: one for every heat_per_stack it took, rounded down.
func _pass_heat_all(ms: MechState, whom: Array[MechState], f: Face) -> Dictionary:
	var out := {}
	var takers: Array[MechState] = []
	for w in whom:
		if w != ms and w.alive():
			takers.append(w)
	if takers.is_empty() or ms.heat <= 0:
		return out
	var share := ms.heat / takers.size()
	for w in takers:
		var n := mini(share, heat_room(w, f))
		if n <= 0:
			continue
		ms.heat -= n
		log.append(Templates.say("log.passes_heat", {"name": ms.unit.display_name, "n": n, "target": w.unit.display_name}))
		_add_heat(w, n)
		out[w] = n / maxi(1, f.heat_per_stack)
	return out


## The heat the Puffin's dump would move onto one ally now (Face.passes_heat): as much of its
## machine's heat as takes the ally to the dump's share of its maximum, nothing to an ally already
## there or to the machine itself. The spend's, the die's and the bot's one reading.
func heat_passed(ms: MechState, who: MechState, f: Face) -> int:
	if f == null or not f.passes_heat or who == null or who == ms:
		return 0
	return mini(maxi(0, ms.heat), heat_room(who, f))


## What a Frame can take of a dump before it stands at the dump's share of its own maximum
## (Face.pass_to_pct, rounded down): nothing once it is there or past it.
static func heat_room(who: MechState, f: Face) -> int:
	return maxi(0, who.heat_max * f.pass_to_pct / 100 - who.heat)


## What the dump would pass and grant now, for the die (shown_face) and its readout, before a target
## is picked: to one ally, the most any Frame it may land on could take and its stacks; over every
## other Frame, the heat its even split moves in all and the most stacks any one Frame takes.
func pass_preview(ms: MechState, f: Face) -> Dictionary:
	var out := {"heat": 0, "stacks": 0}
	if f == null or not f.passes_heat or ms.heat <= 0:
		return out
	var per := maxi(1, f.heat_per_stack)
	var others: Array[MechState] = []
	for w in machine_targets_for(ms, f):
		if w != ms and w.alive():
			others.append(w)
	if others.is_empty():
		return out
	if f.reaches_all:
		var share := ms.heat / others.size()
		for w in others:
			var n := mini(share, heat_room(w, f))
			out["heat"] = int(out["heat"]) + n
			out["stacks"] = maxi(int(out["stacks"]), n / per)
		return out
	for w in others:
		out["heat"] = maxi(int(out["heat"]), heat_passed(ms, w, f))
	out["stacks"] = int(out["heat"]) / per
	return out


## Apply what a trigger's passives gave a machine: shield up (which is a shield gain of its
## own), heat off, and a log line naming it when anything happened.
func _fired(ms: MechState, result: Dictionary, when: String) -> void:
	var parts := _apply(ms, result)
	if not parts.is_empty():
		_log_change(ms.unit.display_name, ", ".join(parts), when)


## The log's account of what a unit lost (Ryan, 1 December: "-1 Shield, -2 Hull"): each pool
## that moved in its template's words, joined; "" when nothing moved.
static func said_losses(shield: int, hull: int, hp: int = 0) -> String:
	var parts: Array[String] = []
	if shield > 0:
		parts.append(Templates.say("log.shield_loss", {"n": shield}))
	if hull > 0:
		parts.append(Templates.say("log.hull_loss", {"n": hull}))
	if hp > 0:
		parts.append(Templates.say("log.hp_loss", {"n": hp}))
	return ", ".join(parts)


## What a hit on a Frame did, as blow_on reads it (Ryan, 1 December: "-1 Shield, -2 Hull
## (armour)"): its Shield's and its Hull's losses, the Armour's share said, or what blocked it whole.
static func said_hit(r: Dictionary) -> String:
	if bool(r["barred"]):
		return Templates.say("log.blocked", {"cause": str(Effects.status_name("barrier"))})
	var said := said_losses(int(r["absorbed"]), int(r["through"]))
	if int(r["through"]) == 0 and not bool(r["blocked"]):
		var held := Templates.say("log.blocked", {"cause": Templates.say("log.armour")})   # the Armour held what the Shield left
		return held if said.is_empty() else ", ".join([said, held])
	if int(r["armoured"]) > 0:
		return Templates.say("log.cause", {"result": said, "cause": Templates.say("log.armour")})
	return said


## Swap a folded die's Carriages (the Clydesdale's Omni-Functional Carriage Racks, Ryan, 2 December:
## "Only 1 Carriage is active at a time. Carriage swaps persist between Skirmishes"): the other
## Carriage active, Changed Over counting it, then what a swap gives its machine (on_carriage_swap:
## Workhorse I's Armoured toward Bravo and Empowered toward Alpha). The Changeover's use and Workhorse
## II's swap both come here; a die that does not fold swaps nothing.
func _swap_carriages(ms: MechState) -> void:
	if Effects.folds_die(ms.unit) <= 0:
		return
	var bravo := Effects.turn_die(ms.unit)
	log.append(Templates.say("log.carriage_bravo" if bravo else "log.carriage_alpha", {"name": ms.unit.display_name}))
	_fired(ms, Effects.fire(ms.unit, "on_carriage_swap"), Templates.say("log.on_swap"))


## A die entry as the log names it: the form in use where its piece has named forms, else its
## component's name (a live effect's rename where one gives it), and its compact line where no
## component makes it (a blank, an entry a test makes).
static func entry_word(u, face: Face) -> String:
	if face == null:
		return ""
	if not face.form_name.is_empty():
		return face.form_name   # the form in use (the Giant Sloth's shots by their Charges)
	var renamed := Effects.entry_name(u, face)
	if not renamed.is_empty():
		return renamed
	if not face.component.is_empty():
		return ContentDB.load_default().component_name(face.component)
	return face.describe()


## A line of what happened to a unit, and why (Ryan, 1 December: "Honey Badger: -1 Shield
## (Ablate)", "Honey Badger: +1 Ore").
func _log_change(name: String, result: String, cause: String = "") -> void:
	if result.is_empty():
		return
	log.append(Templates.say("log.change_bare", {"name": name, "result": result}) if cause.is_empty() else Templates.say("log.change", {"name": name, "result": result, "cause": cause}))


## A Sprite move's name as the log says it: its own, or the Last Gasp's term while a fall's act
## resolves (Ryan, 1 December: "Mandragora's Last Gasp: Honey Badger gains 2 Brittle").
func _move_name(f: Foe, a: Dictionary, fallback: String) -> String:
	if f != null and f == _last_gasp:
		return ContentDB.load_default().term_name("last_act")
	return str(a.get("name", fallback))


## What a trigger's passives gave a machine, applied where the gauges live; returns the
## pieces for the log line.
func _apply(ms: MechState, result: Dictionary) -> Array[String]:
	var parts: Array[String] = []
	var gained := _gain_shield(ms, int(result["shield"]))
	if gained > 0:
		parts.append(Templates.say("log.shield_gain", {"n": gained}))
	var vented := mini(ms.heat, int(result["vent"]))
	if vented > 0:
		ms.heat -= vented
		parts.append(Templates.say("log.heat_loss", {"n": vented}))
	var heated := int(result.get("heat", 0))
	if heated > 0 and ms.alive():
		_add_heat(ms, heated)   # the heat a blow lays on it (the Nemesis's Crucible Capacitor), through the heat path
		parts.append(Templates.say("log.heat_gain", {"n": heated}))
	var rolls := int(result.get("rerolls", 0))
	if rolls > 0:
		rerolls_left += rolls   # the team's, this round's like any other (the Clydesdale's Versatile II)
		parts.append(Templates.say("log.reroll_gain", {"n": rolls}))
	for name in result["statuses"]:
		parts.append(str(name))
	var cleansed: Array = result.get("cleansed", [])
	if not cleansed.is_empty():
		parts.append(Templates.say("log.cleansed", {"list": ", ".join(cleansed)}))   # what a cleanse on itself took (Unstoppable I's, as Juggernaut is gained)
	return parts


## The end of the player's turn: every machine past its maximum burns (overheat_scale a point,
## a runner's what-if), and the gauge stays where it stands.
func _burn_overheated() -> void:
	for ms in live_mechs():
		var over := ms.heat - ms.heat_max
		if over > 0:
			_burn_stacks(ms, over)


## A machine's burn as the player's turn ends (Ryan, 13 November: "the overheat
## damage stacks, damages the hull every turn for the total stacks, and keeps building until the
## player is essentially forced to reboot, or die"): the heat a machine carries past its maximum
## stays, and every point of it burns hull, every turn it stands there. Its overheat, the shield's
## break, came as the gauge first passed the maximum (_overheat). A machine giving this turn to a
## reboot has vented as its shield dropped (reboot_mech; Ryan, 17 November), so it carries nothing
## to burn, and no rule spares it: what lands on it after burns like any. A Swallowed machine does
## not burn: it cannot reboot, so the burn would ask it for a choice it has not got, and what it
## carries past its maximum stays and burns the turn it is back, its overheat then if it has not
## had one. A Phased machine burns and overheats as any other: its heat is its own.
func _burn_stacks(ms: MechState, over: int) -> void:
	if paused(ms):
		return
	var log_from := overheat_log.size()   # an overheat here (one back from a pause) breaks its shield on the burn's step
	_overheat(ms, ms.hot_entry)   # one back from a pause has the overheat it waited for; any other had it as its heat passed the maximum
	var burn := burn_for(ms, over)
	if burn <= 0:
		# A share rounded down to nothing: no Hull is lost, so nothing says or hears that it was. An
		# overheat this step brought keeps the step, for the shield it broke.
		if overheat_log.size() > log_from:
			_end_step(ms, "burn", "overheated", 0, -1, log_from, {"over": over})
		return
	ms.unit.hull -= burn
	_log_change(ms.unit.display_name, Templates.say("log.hull_loss", {"n": burn}), Templates.say("log.status_count", {"status": ContentDB.load_default().term_name("overheated"), "n": over}))
	if ms.alive():
		_hull_damaged(ms)   # the burn is hull damage like any other, each turn it burns
	_end_step(ms, "burn", "overheated", burn, -1, log_from, {"over": over})


## The hull `over` points past a machine's maximum burn as its turn ends: overheat_scale a point,
## at the share a rule leaves of it (Effects.burn_share: the Heatsink's half; Ryan, 7 December:
## "Overheat is burn half rounded down, break shield, yes"), rounded down. The burn's, the
## forecast's and the bot's one reading.
static func burn_for(ms: MechState, over: int) -> int:
	return maxi(0, over) * overheat_scale * Effects.burn_share(ms.unit) / 100


## A shield at nothing is broken (Ryan, 13 November: "the unit
## cannot gain shield by any method"), whatever took it there: a foe's blow, the overheat, its
## machine's reboot, or a shield spend or cost of its own ("you can break yourself"). Noted
## wherever a shield falls, and again before any gain, so nothing raises it until the reboot's
## recovery. One break between reboots: a broken shield cannot break again.
func _note_break(ms: MechState) -> void:
	if ms.shield_broken or ms.unit.shield > 0 or ms.unit.shield_max <= 0:
		return
	ms.shield_broken = true
	if not ms.rebooting:
		log.append(Templates.say("log.shield_broken", {"name": ms.unit.display_name, "status": ContentDB.load_default().term_name("broken")}))
	_goes_with_shield(ms)


## What lasts until a shield breaks goes, every stack, as it does and at a reboot's drop (Hardened
## Light: Ryan, 18 November, "The reboot breaks it yes. When it breaks, it loses all of them").
func _goes_with_shield(ms: MechState) -> void:
	for name in Effects.clear_on_break(ms.unit):
		log.append(Templates.say("log.goes_with_shield", {"name": ms.unit.display_name, "status": name}))


# ---------------------------------------------------------------- the reboot

## Whether machine `mech_index` may give its turn to a reboot now (Ryan, 13
## November: "they have had to 'spent nothing' to smash the Reboot button"): on the player's
## turn, alive and in the fight, its die unspent and nothing spent by it this turn, whatever
## would let it act more than once (Rapid, Instant, a second thing a round, a grant), so no
## machine plays a Rapid piece before its reboot. A die showing nothing lit is no spend: a machine
## whose whole die is dark may reboot, the very moment to (Ryan, 18 November). The one exception is
## a one-of-each machine (the Swift's Quick-turn Avionics Relay; the same day: "Gaming the
## reboot is the Needletail's niche"): with one spend made at most, a Rapid or Instant spend none
## of them, it may reboot whatever its die shows, a die left with nothing lit to flip to included
## ("That would be the exact time a player would want to reboot"); after both, never.
func can_reboot(mech_index: int) -> bool:
	if state != State.ASSIGN or mech_index < 0 or mech_index >= mechs.size():
		return false
	var ms := mechs[mech_index]
	if not ms.alive() or is_swallowed(ms) or ms.rebooting:
		return false   # a Phased machine may, bare to the foes that reach it alone
	if Effects.raging(ms.unit) or (not Effects.rage_piece(ms.unit).is_empty() and ms.heat >= ms.heat_max):
		return false   # a raging machine reboots only as its heat reaches nothing, and one that would rage never reboots by choice at its maximum (the Nemesis's Rage; Ryan, 23 November: "Nemesis never reboots voluntarily at max heat, yes")
	if Effects.has(ms.unit, "burrowed"):
		return false   # a burrower under stays under until it spends its drill (the Mole's): its die is the Drill alone
	if Effects.one_of_each(ms.unit):
		return ms.spends <= 1
	return not ms.assigned and ms.spends == 0


## The reboot: the machine gives its whole turn, or the rest of it after one action (the
## Swift's, can_reboot). At once its shield goes to nothing and its
## heat with it, what stood past the maximum too (Ryan, 17 November, of the heat that stayed on
## the gauge until the recovery: "it didn't make sense to have that overheat hanging around and
## not hurting the mech"; "Maybe the heat gets shunted when the shield gets taken down?"), and it
## is free to overheat again. It stands bare through the enemy's turn, and as the next round
## opens its shield is whole (_recover). Heat laid on it after the vent stays: one vent, at the
## drop. A sealed machine opens. No pass, no entry spent and no shield gain, so nothing that reads
## one fires. The undo takes it back like a spend. A machine whose REBOOT brings a piece up in its
## place (the Whip Scorpion's Death Ray, whose own rule reboots it once spent) brings that piece up
## instead, or stands it down (_toggle_reboot_piece). False when it may not (can_reboot).
func reboot_mech(mech_index: int) -> bool:
	if mech_index >= 0 and mech_index < mechs.size() and not Effects.reboot_piece(mechs[mech_index].unit).is_empty():
		return _toggle_reboot_piece(mech_index)
	if not can_reboot(mech_index):
		return false
	var snap := SaveGame.snapshot_skirmish(self) if keeps_undo and not previewing else {}
	last_acts.clear()
	spend_blows.clear()
	spend_steps.clear()
	var ms := mechs[mech_index]
	if Effects.burrows(ms.unit):
		_burrow(ms)
		if not snap.is_empty():
			history.append(snap)
		return true
	_reboot_now(ms)
	if not snap.is_empty():
		history.append(snap)
	return true


## The reboot itself, by a die dropped on REBOOT (reboot_mech) or by a rule that reboots a machine
## now (an entry's own once it is spent, the Heliographic Death Ray's; the Nemesis's Rage at no heat): its shield to
## nothing and its heat with it, what stood past the maximum too, a sealed shell open and every jam
## lit, bare through the enemy's turn and whole as the next round opens (_recover). `why` names a
## rule's reboot in the log.
func _reboot_now(ms: MechState, why: String = "") -> void:
	ms.rebooting = true
	ms.assigned = true
	ms.ray_from = -1
	var dropped := ms.unit.shield
	ms.unit.shield = 0
	_note_break(ms)
	_goes_with_shield(ms)   # off a shield broken already too, whose machine may have gained some since
	# A reboot opens a sealed machine (Ryan, 17 November: "Polar bear unseals when rebooting.
	# It's a good change because you're never accidentally stuck sealed, and a weaponless build
	# is possible if you wanted it for some reason"): the shell and its armour go at the drop,
	# so the seal's clock adds nothing this turn and every seal ends on one soft turn.
	if Effects.is_sealed(ms.unit):
		Effects.remove(ms.unit, "sealed")
		log.append(Templates.say("log.opens_reboot", {"name": ms.unit.display_name, "status": str(Effects.status_name("sealed"))}))
	# Every entry a foe jammed lights (Ryan, 19 November: "Lets change Jammed to lasting until
	# Reboot"): a jam waits for its machine's reboot, and the drop is that reboot.
	var lit := Effects.clear_waiting_jams(ms.unit)
	if lit > 0:
		log.append(Templates.say("log.reboot_jams", {"name": ms.unit.display_name, "n": lit, "status": ContentDB.load_default().term_name("jammed")}))
	# And every corrupted entry heals (Ryan, 23 November: "Corrupted should heal on reboot, just
	# like jammed").
	var healed := Effects.clear_corruption(ms.unit)
	if healed > 0:
		log.append(Templates.say("log.reboot_corrupted", {"name": ms.unit.display_name, "n": healed, "status": str(Effects.status_name("corrupted"))}))
	var vented := ms.heat
	ms.heat = 0
	ms.overheated = false
	var how := "log.reboots_cause" if not why.is_empty() else ("log.reboots_after" if ms.spends > 0 else "log.reboots")
	log.append(Templates.say(how, {"name": ms.unit.display_name, "cause": why}))


## The reboot of a machine whose REBOOT brings a piece up in its place (the Whip Scorpion's
## Heliographic Death Ray, Ryan, 23 November: "Selecting reboot equips the Heliographic Death Ray
## instead of rebooting. Holding the death ray changes reboot to 'Cancel,' and cancelling returns the
## die to what it was before"): its die dropped on REBOOT brings the piece up in place of the entry it
## showed, while it may reboot (it has spent nothing this turn); dropped there again, the entry it
## showed comes back. Spent, the piece fires and its own rule reboots the machine (_resolve, the
## entry's `reboots`). False when neither may happen.
func _toggle_reboot_piece(mech_index: int) -> bool:
	var ms := mechs[mech_index]
	var piece := Effects.reboot_piece(ms.unit)
	if ms.ray_from >= 0:
		if state != State.ASSIGN or ms.assigned:
			return false
		ms.face_index = ms.ray_from
		ms.ray_from = -1
		log.append(Templates.say("log.stands_down", {"name": ms.unit.display_name, "piece": _piece_name(ms, piece)}))
		return true
	if not can_reboot(mech_index) or ms.held_entry >= 0:
		return false   # a die a commander's lock keeps shows its entry until the next round: no piece comes up on it
	var at := reboot_piece_at(ms)
	if at < 0:
		return false
	ms.ray_from = ms.face_index
	ms.face_index = at
	log.append(Templates.say("log.brings_up", {"name": ms.unit.display_name, "piece": _piece_name(ms, piece)}))
	return true


## Where a machine's reboot piece sits on its die, lit (the Whip Scorpion's Death Ray); -1 for none.
static func reboot_piece_at(ms: MechState) -> int:
	var piece := Effects.reboot_piece(ms.unit) if ms != null else ""
	if piece.is_empty():
		return -1
	for k in range(ms.die.faces.size()):
		if ms.die.faces[k].component == piece and not Effects.is_entry_disabled(ms.unit, k):
			return k
	return -1


# ---------------------------------------------------------------- a piece's own store or form: a charge, a rage, a burrow

## What the entry at `at` of a machine's die is called, for a line that names an entry (a commander's
## lock kept or let go): its component's name, a step's name for it, or an empty entry's word.
func entry_name(ms: MechState, at: int) -> String:
	if ms == null or at < 0 or at >= ms.die.faces.size():
		return ""
	var face: Face = ms.die.faces[at]
	if face.kind == Face.Kind.BLANK or face.component.is_empty():
		return Templates.say("entry.empty")
	var renamed := Effects.entry_name(ms.unit, face)
	return renamed if not renamed.is_empty() else _piece_name(ms, face.component)


## A component's name for the log: the form a branch's step remakes it as (the Obliterator's
## Heliographic Doom Ray), else its name in the content the fight was built from, else its id.
func _piece_name(ms: MechState, piece: String) -> String:
	var formed := Effects.form_name(ms.unit, piece) if ms != null else ""
	if not formed.is_empty():
		return formed
	return str(piece_names.get(piece, piece.replace("_", " ")))


## The Nemesis's Rage opens (Ryan, 23 November: "When the Nemesis starts its turn with heat at or
## over max, it gains the unpurgable status Rage: Remove all debuffs on self. Immune to all debuffs.
## The only component available is Knuckles of Fury"): a machine with a rage form that opens its
## turn at its heat maximum or past it rages, every cleansable status it carries lifted, before its
## die rolls, so the roll lands on its rage piece. A machine already raging rages on.
func _rage_opens(ms: MechState) -> void:
	if ms.rebooting or not ms.alive() or Effects.raging(ms.unit) or Effects.rage_piece(ms.unit).is_empty() or ms.heat < ms.heat_max:
		return
	Effects.stack(ms.unit, Effects.STATUS["rage"], Effects.SKIRMISH, "rage", 1)
	var gone := Effects.cleanse(ms.unit)
	log.append(Templates.say("log.rages_cleanse", {"name": ms.unit.display_name, "status": str(Effects.status_name("rage")), "list": ", ".join(gone)}) if not gone.is_empty() else Templates.say("log.gains_one", {"target": ms.unit.display_name, "status": str(Effects.status_name("rage"))}))


## The Nemesis's Rage spent (Ryan, 23 November: "Rage ends when the Nemesis' heat reaches zero, at
## which point it immediately reboots, regardless of how it got there"): a raging machine at no heat,
## by its Knuckles, a granted cooling or an ally's pull, lets its Rage go and reboots now, whatever
## it has spent this turn. True when it did.
func _rage_cooled(ms: MechState) -> bool:
	if not ms.alive() or ms.heat > 0 or not Effects.raging(ms.unit):
		return false
	Effects.remove(ms.unit, "rage")
	if not ms.rebooting:
		_reboot_now(ms, Templates.say("log.reboot_rage", {"status": str(Effects.status_name("rage"))}))
	return true


## The burrow, a burrower's reboot (the Mole's; Ryan, 16 November: "Instead of Reboot, it Burrows";
## "only on a nothing spend"): its whole turn, on a turn it has spent nothing (can_reboot). Its
## shield is never emptied ("it just doesn't explode its own shield when it does"); what stands
## past its heat's maximum vents at once, as a reboot's does since 17 November, so nothing burns at
## its END TURN and it is free to overheat again; a foe's jams light, the reboot's drop. It gains a
## no Momentum ("Burrow does not bank. But it does gain the 1 Armour", Ryan, 24 November), and its
## drill comes home from its foe, its Momentum left where it ended up ("Yes it brings the drill
## back and momentum stays where it ended up"). Burrowed, its armour Burrowed's own from this turn,
## its die rolls the Drill alone (Effects.live_entries), and each turn under opens with Burrowed's
## flat shield, cooling and Momentum (_burrowed_turn).
func _burrow(ms: MechState) -> void:
	ms.assigned = true
	var vented := ms.overheat_stacks()
	if vented > 0:
		ms.heat = ms.heat_max
	ms.overheated = false
	var lit := Effects.clear_waiting_jams(ms.unit)
	Effects.clear_corruption(ms.unit)   # the reboot's drop heals corruption as it lights a jam
	var back := _recall_drill(ms)
	Effects.stack(ms.unit, Effects.STATUS["burrowed"], Effects.SKIRMISH, "burrow", 1)
	var bits: Array[String] = [Templates.say("term.count", {"term": str(Effects.status_name("momentum")), "n": Effects.stacks_of(ms.unit, "momentum")})]
	if back:
		bits.append(Templates.say("log.burrow_drill_home"))
	if vented > 0:
		bits.append(Templates.say("log.burrow_vent", {"n": vented}))
	if lit > 0:
		bits.append(Templates.say("log.burrow_jams", {"n": lit, "status": ContentDB.load_default().term_name("jammed")}))
	log.append(Templates.say("log.burrows", {"name": ms.unit.display_name, "list": ", ".join(bits)}))


## The drill a burrower takes back as it burrows: its Drill Out let go, and its drill's mark taken
## off the foe it is in, its Momentum untouched. True when it took a mark off a foe.
func _recall_drill(ms: MechState) -> bool:
	Effects.remove(ms.unit, "drill_out")
	var source := drill_source(ms)
	var back := false
	for f in field_foes():
		if not f.alive():
			continue
		var keep: Array = []
		for m in f.modifiers:
			if Effects.DRILL_STATUSES.has(m.id) and m.source == source:
				back = true
				continue
			keep.append(m)
		f.modifiers = keep
	return back


## The source a burrower's drill marks its foe with, its own machine's: the recall finds its own.
static func drill_source(ms: MechState) -> String:
	return "drill:%d" % ms.unit.id


## A turn under, as it opens (the Mole's; Ryan, 16 November: "burrowed clears broken and overheated
## at the start of each turn while burrowed, just like reboot would"; 24 November: "When burrowed,
## it gains 50% shield regen, 50% cooling, and 50% Momentum generation", "50% of the final numbers,
## but represented as flat numbers"): Broken and Overheated cleared and the one overheat between
## reboots free again; Burrowed's shield back on it and its cooling off its heat, so a blow taken
## under is mended as any missing shield is; a foe's jams lit, as a reboot's drop lights them
## ("mechanically exactly like using Reboot every turn"); and Burrowed's Momentum, up to Momentum's cap.
func _burrowed_turn(ms: MechState) -> void:
	ms.shield_broken = false
	ms.overheated = false
	if ms.heat > ms.heat_max:
		ms.heat = ms.heat_max
	var before := ms.unit.shield
	ms.unit.shield = mini(ms.unit.shield_max, ms.unit.shield + Effects.burrowed_number("shield"))
	var cool := mini(ms.heat, Effects.burrowed_number("cool"))
	ms.heat -= cool
	Effects.clear_waiting_jams(ms.unit)
	Effects.clear_corruption(ms.unit)
	var cap := maxi(1, Effects.store_cap(ms.unit, "momentum"))
	var gain := mini(cap - Effects.stacks_of(ms.unit, "momentum"), Effects.burrowed_number("momentum"))
	if gain > 0:
		Effects.stack(ms.unit, Effects.STATUS["momentum"], Effects.SKIRMISH, "burrow", gain)
	log.append(Templates.say("log.burrowed", {"name": ms.unit.display_name, "shield": ms.unit.shield - before, "heat": cool, "status": str(Effects.status_name("momentum")), "n": Effects.stacks_of(ms.unit, "momentum")}))


## A reboot's recovery, as the round after it opens: the shield whole, and the machine free to
## break again. Its heat went as its shield dropped; what landed on it since is its own.
func _recover(ms: MechState) -> void:
	ms.rebooting = false
	ms.shield_broken = false
	ms.unit.shield = ms.unit.shield_max
	log.append(Templates.say("log.back", {"name": ms.unit.display_name, "n": ms.unit.shield}))


# ---------------------------------------------------------------- a blow on a machine and what it sets off

## The overheat's what-if (Ryan, 30 October), on the component whose spend took the gauge past
## its maximum this turn and left it there (`idx`, MechState.hot_entry): none when a status's
## heat did, or when a vent brought the gauge back under before a status took it over again.
## The overheat Corrupts it.
func _overheat_marks(ms: MechState, idx: int) -> void:
	if idx < 0 or idx >= ms.die.faces.size() or not ms.alive():
		return
	if overheat_corrupt > 0 and ms.die.faces[idx].kind != Face.Kind.BLANK:
		Effects.corrupt_entry(ms.unit, idx, "overheat", overheat_corrupt)
		log.append(Templates.say("log.entry_count_cause", {"target": ms.unit.display_name, "component": entry_word(ms.unit, ms.die.faces[idx]), "status": str(Effects.status_name("corrupted")), "n": Effects.corrupt_stacks(ms.unit, idx), "cause": ContentDB.load_default().term_name("overheated")}))


## One blow. The honest shield (Ryan, 14 October; built 21 October): the shield absorbs its
## number and the excess reaches the hull. A blow that reaches the hull loses the chassis's
## armour first, so small hits bounce off a heavy machine. A Barrier takes the next blow whole. A shield sized to a telegraphed blow, or a Barrier, is
## the counterplay; no blow of a foe's passes the shield or the armour (breach, 22 October to 15
## November: its first job was to pass a shield that mended, and nothing mends).
func _damage_mech(ms: MechState, amount: int, source: Foe) -> void:
	_blow_event = []   # the blow before it has done its work
	if is_out(ms, source):
		return   # no blow lands on a machine beyond its striker's reach: a Swallowed one, or a Phased one where the striker is not (its ticks and its overheat are its own, and land elsewhere)
	# Buffs and debuffs on damage taken, before shield and armour, the striker read for its
	# statuses; a Barrier takes the next blow that deals anything, whole, and is spent, a blow of
	# nothing leaving it standing (Shocked's mirror): blow_on, the forecast's arithmetic too.
	var r := blow_on(ms, amount, source, ms.unit.shield, Effects.has(ms.unit, "barrier"))
	var brought := int(r["amount"])   # the blow as it arrives, for the round preview's incoming
	var barred := bool(r["barred"])
	if barred:
		Effects.remove(ms.unit, "barrier")
	_buckle(ms, r)
	var had_shield := ms.unit.shield > 0
	ms.unit.shield = r["shield"]
	ms.unit.hull -= r["through"]
	var rk := "back" if source != null and source.rank == 1 else "front"
	taken_by_rank[rk] = int(taken_by_rank.get(rk, 0)) + int(r["absorbed"]) + int(r["through"])
	sponsorship["guarded"] = int(sponsorship["guarded"]) + int(r["absorbed"]) + int(r["armoured"])
	# The mech's gauges after the blow ride along, so a replay can step them down blow by blow.
	turn_events.append({"foe": source, "mech": mechs.find(ms), "amount": brought, "absorbed": r["absorbed"], "through": r["through"],
		"blocked": r["blocked"], "barred": barred, "broke_shield": had_shield and ms.unit.shield == 0,
		"shield": ms.unit.shield, "hull": ms.unit.hull, "seq": _seq,
		"name": str(source.action.get("name", "")) if source != null else "", "boss": source != null and source.boss,
		"all": source != null and source.hits_all()})
	_blow_event = [turn_events.size() - 1, mechs.find(ms)]   # what the blow sets off on it, till its striker's next blow or the turn's end (_overheat)
	_seq += 1
	log.append(Templates.say("log.hit", {"by": source.display_name, "target": ms.unit.display_name, "n": brought, "result": said_hit(r)}))
	_note_break(ms)   # a shield a blow takes to nothing is broken, told after the hit that broke it
	if int(r["through"]) > 0:
		_hull_damaged(ms)


## Buckler Up (the Beam Buckler's, Ryan, 19 November: "half of all damage blocked by this machine
## this round"; 29 November: "Buckler up should proc on all forms of damage prevention, whatever
## that might be"): what a blow's reductions kept off it (`r` is blow_on's), the whole blow a
## Barrier took, and what its armour took off what passed the shield, never its shield's soak ("I
## don't think people reading would consider shield to be damage prevention"), a stack of Parry a 2
## of it, rounded down the blow ("For every 2 damage prevented"), standing for its next weapon.
func _buckle(ms: MechState, r: Dictionary) -> void:
	if not Effects.has(ms.unit, "buckler_up"):
		return
	var kept := int(r.get("reduced", 0)) + (int(r["amount"]) if bool(r["barred"]) else 0) + int(r["armoured"])
	var gained := int(kept / 2.0)
	if gained > 0:
		Effects.stack(ms.unit, Effects.STATUS["parry"], Effects.SKIRMISH, "buckler_up", gained)
		log.append(Templates.say("log.parries", {"name": ms.unit.display_name, "n": kept, "status": str(Effects.status_name("parry")), "left": Effects.stacks_of(ms.unit, "parry")}))


## A doom's strike on its machine (_doom_mechs): a hit of `amount` through its reductions, its
## Barrier, its shield and its armour as any hit, with no striker to read, Phased or not, the doom
## being its own; Buckler Up counts it, and Hull Damaged answers it.
func _doom_hit(ms: MechState, amount: int, id: String) -> void:
	var r := blow_on(ms, amount, null, ms.unit.shield, Effects.has(ms.unit, "barrier"))
	if bool(r["barred"]):
		Effects.remove(ms.unit, "barrier")
	_buckle(ms, r)
	ms.unit.shield = r["shield"]
	ms.unit.hull -= r["through"]
	_note_break(ms)
	var said := said_hit(r)
	log.append(Templates.say("log.hit", {"by": str(Effects.status_name(id)), "target": ms.unit.display_name, "n": int(r["amount"]), "result": said}))
	if int(r["through"]) > 0:
		_hull_damaged(ms)


## The arithmetic of one blow against a shield and armour, shared by the real hit
## and the forecast. The honest shield (Ryan, 14 October): a shield absorbs its number and the
## excess passes to the hull.
## Returns shield after, absorbed, through (to hull), armoured (taken off by armour), blocked
## (the shield took the whole blow) and broke (the blow took a standing shield to nothing).
static func _blow(shield: int, armour: int, amount: int) -> Dictionary:
	var absorbed := mini(maxi(0, shield), maxi(0, amount))
	var through := maxi(0, amount) - absorbed
	var broke := shield > 0 and absorbed >= shield
	# Armour comes off every blow that reaches the hull, a shield's overflow included. A blow
	# on the shield costs it its full damage: shield is not armoured.
	var armoured := mini(armour, through) if through > 0 else 0
	through -= armoured
	return {"shield": shield - absorbed, "absorbed": absorbed, "through": through, "armoured": armoured, "blocked": absorbed > 0 and through + armoured == 0, "broke": broke}


# ---------------------------------------------------------------- whom a foe's move picks

## Whom a foe strikes (Ryan, 17 November, after Slice and Dice: "random, don't overkill, and a
## spattering of 'target highest HP' and 'target lowest HP'"), for a move aimed at one machine:
## any machine, drawn level, unless the move carries a word for whom it goes for (Foe.AIMS): the
## strongest or the weakest by hull and shield together, the hottest by heat, the most buffed
## by stacks of buffs. Each is the most or the least of one thing the screen shows, a tie
## drawn level, so a field that is level picks anyone and no word falls back on another. No
## pick lands on a machine in `avoid`, which the blows already drawn this round would wreck,
## while another stands. The pick is a commitment: a foe whose target shields up or vents its
## heat still swings at it. A pick made again mid-round is _repick's, and draws nothing.
func _pick_mech_target(f: Foe, avoid: Array = []) -> MechState:
	var live := targetable_mechs(f)   # the machines it reaches: a foe that is not Phased never picks a Phased one, and a Phased foe picks among them all
	if live.is_empty():
		return null
	# Never over-commit: a machine the blows already drawn would wreck is passed over while
	# another stands.
	var open: Array[MechState] = []
	for ms in live:
		if not avoid.has(ms):
			open.append(ms)
	if not open.is_empty():
		live = open
	# An Exposed machine draws every targeted intent as the round opens, whatever the move's
	# word, until the blows already drawn would wreck it; from there the rest pick as they would
	# (Ryan, 15 November: "keep the logic where enemies don't try and overkill. That helps keep
	# it fair. So the whole field targets up until predicted death, then the rest pick intent
	# targets as normal"). No draw is made for it.
	var marked := exposed_mech(f)
	if marked != null and open.has(marked):
		return marked
	var word := f.aim_of()
	if word.is_empty():
		return live[rng.randi_range(0, live.size() - 1)]
	var most: Array[MechState] = []
	var top := 0
	for ms in live:
		var n := _aim_measure(word, ms)
		if most.is_empty() or n > top:
			top = n
			most = [ms]
		elif n == top:
			most.append(ms)
	return most[rng.randi_range(0, most.size() - 1)]


## What a move's word reads on a machine, the most of it picked: its hull and shield together
## (the strongest; the least of them the weakest), its heat (the hottest), its stacks of buffs
## (the most buffed, never stores).
func _aim_measure(word: String, ms: MechState) -> int:
	match word:
		"strongest":
			return ms.unit.hull + ms.unit.shield
		"weakest":
			return -(ms.unit.hull + ms.unit.shield)
		"hottest":
			return ms.heat
		"buffed":
			return Effects.buff_stacks(ms.unit)
	return 0


## A pick made again mid-round (its machine fell before it acts or went beyond its reach, a
## Disrupted foe's gone): the next machine in line, left to right, that stands within the foe's
## reach (targetable_mechs), whatever the
## move's word (Ryan, 26 October: Slice and Dice's rule, "it just targets the next ally in line",
## which the player can tell without the preview, and an aim breaking it would be "more
## unpredictable info"; it retires a draw from a stream of the fight's own, randomness the player
## could see only through the preview).
func _repick(f: Foe) -> MechState:
	var live := targetable_mechs(f)   # in field order, left to right
	return null if live.is_empty() else live[0]


# ---------------------------------------------------------------- the death check

func _clear_dead() -> void:
	_release_drones()
	_fall_with_cores()
	_clear_dead_slots()
	_release_staggered()
	_break_golden()
	_refresh_kin()
	_refresh_guards()


# ---------------------------------------------------------------- a boss in parts

## The boss in parts (Ryan, 15 October: parts that regrow, or stand for a while, until the core
## is killed, so the player chooses what to focus): a core's parts are the foes of its pack
## whose type it names, on the field. Found by pack and type, so a save needs no references.
func parts_of(core: Foe) -> Array[Foe]:
	var out: Array[Foe] = []
	if not core.has_parts():
		return out
	for f in field_foes():
		if f != core and f.alive() and f.pack_id == core.pack_id and core.part_ids.has(f.content_id):
			out.append(f)
	return out


## How many of a core's parts are down (30 October, the Obsidian Tyrant's rider): its parts less
## those standing, a part growing back counted down until it stands.
func parts_down(core: Foe) -> int:
	if not core.has_parts():
		return 0
	return maxi(0, core.part_ids.size() - parts_of(core).size())


## Every core's guard as its parts stand now: Guarded while all its parts stand ("all"), or
## while any does ("any"), lifted the moment that stops being true, so a part killed by one
## die opens the core to the next.
func _refresh_guards() -> void:
	for core in field_foes():
		if not core.alive() or not core.has_parts():
			continue
		_schedule_regrowth(core)
		if core.guard.is_empty():
			continue
		var standing := parts_of(core).size()
		var guarded := standing > 0 and (core.guard == "any" or standing >= core.part_ids.size())
		if guarded and not Effects.has(core, "guarded"):
			Effects.stack(core, Effects.STATUS["guarded"], Effects.SKIRMISH, "parts", 1)
		elif not guarded and Effects.has(core, "guarded"):
			Effects.remove(core, "guarded")
			log.append(Templates.say("log.guard_falls", {"name": core.display_name, "status": str(Effects.status_name("guarded"))}))


## A part down, while the core stands, is on its way back when the core regrows its parts.
func _schedule_regrowth(core: Foe) -> void:
	if core.regrow_parts <= 0:
		return
	var present: Dictionary = {}
	for f in parts_of(core):
		present[f.content_id] = int(present.get(f.content_id, 0)) + 1
	for d in core.regrow_due:
		present[str(d[0])] = int(present.get(str(d[0]), 0)) + 1
	for pid in core.part_ids:
		if int(present.get(pid, 0)) > 0:
			present[pid] = int(present[pid]) - 1
		else:
			core.regrow_due.append([pid, round + core.regrow_parts])


## At the round's end, the parts due back regrow where they fell: each in the slot its corpse
## holds (Ryan, 7 November: "a boss regrowing is the same thing as the gel"), else the nearest
## free slot of its rank by its core; with no room it waits for the next round's end.
func _regrow_parts() -> void:
	if not foe_factory.is_valid():
		return
	for core in field_foes():
		if not core.alive() or core.regrow_due.is_empty():
			continue
		var keep: Array = []
		for d in core.regrow_due:
			if int(d[1]) > round:
				keep.append(d)
				continue
			var n := _called_up(str(d[0]), core, true)
			if n == null:
				continue
			var at := _corpse_slot(core, str(d[0]))
			if at.x >= 0:
				corpses.erase(at)
				n.fresh = true
				_place(n, at.x, at.y)
				log.append(Templates.say("log.regrows_there", {"name": core.display_name, "part": n.display_name}))
			elif _step_up(n, core.column):
				log.append(Templates.say("log.regrows", {"name": core.display_name, "part": n.display_name}))
			else:
				keep.append(d)   # no room yet: it waits for a slot to open
		core.regrow_due = keep


## The slot a core's fallen part of `part_id` holds, (-1, -1) for none.
func _corpse_slot(core: Foe, part_id: String) -> Vector2i:
	for at in corpses.keys():
		var c: Foe = corpses[at]
		if c.content_id == part_id and c.pack_id == core.pack_id:
			return at
	return Vector2i(-1, -1)


## Whether a fallen foe is a part its standing core will regrow: it holds its slot as a corpse.
func _regrows(f: Foe) -> bool:
	for core in field_foes():
		if core != f and core.alive() and core.regrow_parts > 0 and core.pack_id == f.pack_id and core.part_ids.has(f.content_id):
			return true
	return false


## A foe's fall (a last act, 15 October, the Gargantuan King's Meteor): what it does the moment
## it falls, before anything else, so the player readies first and kills after, and even the
## last foe's lands, since damage sticks for the battle. A short list of steps as a move is (16
## November, on Ryan's mark of 15 November: "foes who, say buff others on death, or debuff on
## death, which makes kill sequencing more interesting in normal formations"): its blow, if it
## strikes, then each effect by that effect's own rules, as a move's are (Ryan, 16 November:
## "Death effects should be dictated by the effect, same as moves"). What it aims at one
## machine lands on the machine that made the kill, its curse ("if the effect is a curse, then
## it should apply to the killer, and the dodge is ablating it") and its single blow alike
## (17 November, of the Dread Knight's Death Throes: "yes, hit its killer, if it has one"; the
## blow followed the foe's own pick until then, which no arrow shows on a round the foe aims at
## nobody): the one whose spend or burst of lights is under way (_killer), and on nobody when no
## machine made it, a tick's kill, a Mine blowing in the enemy's turn or the foe's own burst,
## nor when the killer is wrecked or beyond the fallen foe's reach by then (is_out: a Phased
## machine that fells a foe that is not Phased takes neither its curse nor its blow, and one
## that fells a Phased foe takes both); a Ward on it turns the curse and the blow's riders. A
## blow at every machine lands on each machine the foe reaches. What the fall lays on its own
## side reaches the foes still standing that it reaches (own_side), never itself.
func _last_act(f: Foe) -> void:
	var fall := f.fall()
	if fall.is_empty():
		return
	f.action = fall
	f.pending = {}
	f.charge = 0
	var gasp := ContentDB.load_default().term_name("last_act")
	if Foe.is_attack_action(fall) or Foe.effects_of(fall).is_empty():
		log.append(Templates.say("log.last_gasp", {"name": f.display_name, "term": gasp, "move": str(fall.get("name", ""))}))
	var struck: Array[int] = []
	var gauges: Array = []   # each struck machine's [shield, hull] as the act met it
	var cursed := _killer if _killer != null and _killer.alive() and not is_out(_killer, f) else null   # the machine that made the kill, in the fight still and within its reach
	if Foe.is_attack_action(fall):
		if f.hits_all():
			for m in targetable_mechs(f):
				struck.append(mechs.find(m))
				gauges.append([m.unit.shield, m.unit.hull])
				_strike(f, m)
		elif cursed != null:
			struck.append(mechs.find(cursed))
			gauges.append([cursed.unit.shield, cursed.unit.hull])
			_strike(f, cursed)
		else:
			log.append(Templates.say("log.last_gasp_nobody", {"name": f.display_name, "term": gasp}))
	var did: Array = []
	_last_gasp = f   # its lines name the term in place of the move (_move_name)
	for st in Foe.effects_of(fall):
		_foe_acts(f, cursed, st)   # an effect aimed at nobody reads no machine at all
		did.append(str(st.get("effect", "")))
	_last_gasp = null
	last_acts.append({"foe": f, "name": str(fall.get("name", "")), "mechs": struck, "gauges": gauges, "effects": did,
		"cursed": mechs.find(cursed) if cursed != null else -1})


## A core that falls for good takes its parts with it.
func _fall_with_cores() -> void:
	for core in field_foes():
		if core.alive() or not core.has_parts() or (Effects.has(core, "risen") and not core.stays_down):
			continue
		var parts := parts_of(core)
		for f in parts:
			f.hp = 0
			f.stays_down = true
		core.regrow_due = []
		for at in corpses.keys():
			var c: Foe = corpses[at]
			if c.pack_id == core.pack_id and core.part_ids.has(c.content_id):
				corpses.erase(at)   # its parts never regrow now: their slots are only empty
		if not parts.is_empty():
			log.append(Templates.say("log.falls_with_parts", {"name": core.display_name}))


## A blow the spend under way landed on `foe`, for the screen (spend_blows); `weapon` false for
## equipment's hit, which deals nothing of its own.
func _note_blow(foe: Foe, strike: int, taken: int, kind: String, weapon: bool = true) -> void:
	spend_blows.append({"foe": foe, "strike": strike, "taken": maxi(0, taken), "hp": foe.hp, "kind": kind, "weapon": weapon})


## The death check's slots (_clear_dead): every felled foe cleared (_clear_fallen); then the Mines
## of those that fell (Ryan, 9 November: "the explosion should occur after the death check
## regardless of revive or split"), each blowing once the slots are clear, in strike order, front
## left to right then the back, a foe a blast fells checked at once and its own Mine blowing in
## turn; then, outside a spend, what the falls bring back stands.
func _clear_dead_slots() -> void:
	_clear_fallen()
	while not _blasts.is_empty():
		var due := _blasts
		_blasts = []
		due.sort_custom(func(a, b) -> bool: return int(a["rank"]) < int(b["rank"]) or (int(a["rank"]) == int(b["rank"]) and int(a["col"]) < int(b["col"])))
		for b in due:
			_blow_mine(b["mine"], int(b["rank"]), int(b["col"]), bool(b["massive"]), str(b["where"]), b["by"])
		_fall_with_cores()
		_clear_fallen()
	if not _holding_returns:
		_release_returns()


## Every felled foe on the field cleared from its slot, its kill counted, its swallowed machine let
## go, its last act landed and its return or its corpse noted; its Mine taken off it to blow
## (_blasts). A twin slot's survivor keeps the slot alone.
func _clear_fallen() -> void:
	# The kills first, every felled foe judged against the field as the death check finds it, so a
	# core cleared before its part below still names it (is_part).
	var fell := 0
	for f in field_foes():
		if not f.alive() and f.rank >= 0 and is_kill(f):
			_count_kill(f)
			fell += 1
	_foes_fell(fell)
	for col in range(columns):
		for rank in [front, back]:
			var key := Vector2i(0 if is_same(rank, front) else 1, col)
			var members: Array = [rank[col], twins.get(key, null)]
			var cleared := false
			for f in members:
				if f == null or f.alive():
					continue
				cleared = true
				if f.rank >= 0:
					var mine := mine_of(f)
					if not mine.is_empty():
						Effects.remove(f, "mine")   # it blows once the slots are clear; whatever gets back up starts clean
						_blasts.append({"mine": mine, "rank": 0 if f.is_massive() or is_same(rank, front) else 1, "col": col, "massive": f.is_massive(), "where": f.display_name, "by": f})   # its blast is its own: it reaches what the fallen foe reached (mine_reach)
					_release_swallowed(f)   # a swallower down lets its machine go, whatever comes next
					# A foe that readied itself to get back up does so once, whole, in its own slot,
					# unless it went whole (a Bomb's burst): once its slot is clear, or, a kill of a
					# spend's, once the spend is done (_release_returns).
					if Effects.has(f, "risen") and not f.stays_down:
						_risers.append([f, 0 if is_same(rank, front) or f.is_massive() else 1, col])
					else:
						log.append(Templates.say("log.defeated", {"name": f.display_name}))
						_last_act(f)
						if not f.on_death.is_empty() and f.on_death.has("summon"):
							_splitters.append([f, 0 if is_same(rank, front) else 1, col])
						elif _regrows(f):
							corpses[Vector2i(0 if is_same(rank, front) else 1, col)] = f   # it holds its slot until its core regrows it there
				f.rank = -1
			if cleared:
				# A twin slot's survivor keeps it alone; with none it is a plain empty slot.
				var standing: Array = members.filter(func(x) -> bool: return x != null and x.alive())
				rank[col] = standing[0] if not standing.is_empty() else null
				twins.erase(key)


## What a kill brings back (Ryan, 7 November, the order of a spend: "hit(s) - riders per hit -
## check death - end spend - revive/split"): every foe getting back up and every split's
## arrivals, once the spend that felled them is done, so nothing the spend does meets them;
## outside a spend (a foe's own tick) the moment its slot is clear and the Mines of the falls have
## blown. A foe getting back up does so once, whole, in the slot it fell from (Ryan, 26 October:
## "just like the gel splitting. It makes clearing that column harder"), its round over; then a
## split steps up (the Gel's halves, in its place).
func _release_returns() -> void:
	if _risers.is_empty() and _splitters.is_empty():
		return
	var risen := _risers
	var splits := _splitters
	_risers = []
	_splitters = []
	for rs in risen:
		var back_up: Foe = rs[0]
		Effects.remove(back_up, "risen")
		back_up.hp = back_up.hp_max
		back_up.target = null
		back_up.modifiers.clear()
		log.append(Templates.say("log.gets_up", {"name": back_up.display_name}))
		returned.append({"foe": back_up, "how": "rises"})
		back_up.fresh = true
		var held := foe_at(rs[1], rs[2])
		if held != null and held != back_up:
			# Its other half kept the slot: it stands again beside it, the pair whole.
			_set_contents(Vector2i(rs[1], rs[2]), [held, back_up])
			continue
		_place(back_up, rs[1], rs[2])
	for sp in splits:
		var before := field_foes().size()
		_split(sp[0], sp[1], sp[2])
		if field_foes().size() > before:
			returned.append({"foe": sp[0], "how": "splits"})
	_refresh_kin()
	_refresh_guards()


## The first deployment with no layout (begin). Ranks hold: a front foe only ever stands in the
## front, a back foe only in the back, so the question "how is that ghoul hitting me from the back
## row" never comes up. A massive foe needs a whole empty column and takes both slots. The empty
## slots fill left to right, front rank first, each taking the first foe dealt of its rank (the
## heaviest hitters first: begin's order); what finds no slot is never in the fight.
func _first_deployment() -> void:
	for col in range(columns):
		if front[col] == null and back[col] == null:
			var i := _dealt_index_massive()
			if i >= 0:
				_place(dealt.pop_at(i), 0, col)
	var slots: Array = []
	for col in range(columns):
		if front[col] == null:
			slots.append([0, col])
		if back[col] == null:
			slots.append([1, col])
	for slot in slots:
		var want_back: bool = slot[0] == 1
		for i in range(dealt.size()):
			if not dealt[i].is_massive() and dealt[i].prefers_back == want_back:
				_place(dealt.pop_at(i), slot[0], slot[1])
				break
	_refresh_kin()


## The first deployment by a layout (the long wall brief, section 6): each cell, front then back,
## left to right, takes the first foe dealt of the kind it names, a massive one filling its
## column; a cell that names none, or whose kind has none left, stands empty. The pack holds what
## its layout places (Battlefield.recount_by_layout), so none is left over; one that is (a foe the
## layout cannot stand) is never in the fight (begin).
func _deploy_layout() -> void:
	for cell in range(mini(layout.size(), 8)):
		var fid := str(layout[cell])
		var rank := 0 if cell < 4 else 1
		var col := cell % 4
		if fid.is_empty() or col >= columns or foe_at(rank, col) != null:
			continue
		for i in range(dealt.size()):
			var f: Foe = dealt[i]
			if f.content_id != fid:
				continue
			if f.is_massive() and (rank != 0 or back[col] != null):
				break
			dealt.remove_at(i)
			_place(f, rank, col)
			break
	_refresh_kin()


func _dealt_index_massive() -> int:
	for i in range(dealt.size()):
		if dealt[i].is_massive():
			return i
	return -1


## A foe stood in a slot, the one placing for the first deployment, a layout, a split's half, a
## summon and a foe getting back up (_step_up, _release_returns): its rank and column, the slot's
## reference, and a massive foe's both slots of its column.
func _place(f: Foe, rank: int, col: int) -> void:
	f.rank = rank
	f.column = col
	if rank == 0:
		front[col] = f
	else:
		back[col] = f
	if f.is_massive():
		back[col] = f


## The fight is decided the moment it is: every machine wrecked, or every foe fallen (there is no
## withdrawal: the long wall brief 3.5, Ryan, 6 November, "what if there's just NO withdrawal?").
func _check_outcome() -> void:
	if live_mechs().is_empty():
		outcome = Outcome.DEFEAT
		_finish()
	elif field_foes().is_empty():
		outcome = Outcome.VICTORY
		_finish()


## Damaged components are NOT restored here: they are repaired in the hangar. Skirmish-long
## and timed effects end.
func _finish() -> void:
	state = State.DONE
	for ms in mechs:
		Effects.end_skirmish(ms.unit)
