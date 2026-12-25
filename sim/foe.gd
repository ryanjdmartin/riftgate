class_name Foe
extends RefCounted

## One enemy inside a skirmish. A pack on the battlefield unpacks into several of these.
##
## A foe has a base attack number, the player's quick read of how hard it hits, and a list
## of attack actions that scale it: {id, name, factor, strikes, weight, keywords, text}.
## Each round it picks one by weight before the player acts, so the intent shown is exact.
##
## Targeting (Ryan, 17 November, after Slice and Dice: "random, don't overkill, and a
## spattering of 'target highest HP' and 'target lowest HP'"): machines do not taunt, and a move
## aimed at one machine picks any of them as the round opens, unless the move carries a word for
## whom it goes for (`aim`: the strongest, the weakest, the hottest). The word is the attack's:
## a foe has no aim of its own. The skirmish makes the pick (`Skirmish._pick_mech_target`), shown
## before the player acts; the foes never over-commit to a machine already doomed, and a move
## at every machine or at nobody draws no pick at all.
## A move may carry a `when`, the condition that lets the foe pick it this round, and a
## special never fires twice running (`last_special`). A blow may carry `swarm`: so much more
## per other foe of its type on the field (`kin`, kept by the skirmish), the ghoul's threat.
## Damage is base attack, plus its Empowered and its swarm, times the action's factor (damage_of);
## strikes are separate blows; keywords are tags on the blow (scorch: stacks of Scorched on the
## machine it hits).

var display_name: String = "foe"
var content_id: String = ""      # id in content/foes.json, for the codex
var hp: int = 30
var hp_max: int = 30
var attack: int = 10             # base attack: the number the player reads as "how hard it hits"
var armour: int = 0              # flat off every blow that lands on it (content; 2 October: the one enemy mitigation besides recovery)
var armour_step: int = 0         # armour more a tier above one, a boss whose kit is armour (content `armour_step`; Ryan, 31 October)
var prefers_back: bool = false   # ranged types hold the back rank and never step up
var pack_id: int = 0            # which battlefield pack this foe came from
var size: int = 1                # 2 = massive: fills both slots of a column
var elite: bool = false          # leads an elite composition (content `elite`): a mini-boss, resisting a stun as one
var resist: int = -1             # its stun resist (Ryan, 2 November): the Numbed it recovers from a stun with; content's, or by its size (stun_resist)
var actions: Array = []          # implemented attack actions; at least the basic one

# Live state.
var rank: int = -1               # 0 front, 1 back, -1 in reserve
var column: int = -1
var target: RefCounted = null    # Skirmish.MechState, its pick, drawn as intents are telegraphed for a move aimed at one machine; null for any other move (intends)
var ally_pick: Foe = null        # the one of its own this round's move lands on (ALLY_PICKED: a heal, a cleanse, a revive), drawn as the round opens; null for a move that picks none (Skirmish._pick_ally)
var freed: bool = false          # Suppressed, and a cleanse picked on it lands before it acts this round, so it acts and shows its intent (Skirmish._refresh_freed); the player's turn's read alone
var action: Dictionary = {}      # this round's chosen action
var modifiers: Array = []        # statuses on this foe (ablating, suppressed, numbed...): Effects.Modifier list
var recorder = null              # the round preview's copy alone (Skirmish.preview_round): an Array every grant and stack this foe gains is noted in (Effects._record); null in any fight that plays
var recovering: bool = false     # lost its action to a stun this turn: its stun resist lands as Numbed as that turn ends
var die = null                   # foes have no die; the pipeline asks, so the field exists
var stays_down: bool = false     # gone whole (a Bomb's burst): a foe that would get back up does not (Execute retired 10 October)
var last_special: String = ""    # the special it announced last round, so none fires twice running
var kin: int = 0                 # other live foes of its type on the field, for a swarm blow; the skirmish keeps it
var hero: bool = false           # one of the party: a hero (content `hero`, human-sized, a domain's final, dealt from its bench) or its promoted form at the finale (content `promotes`)
var commands: bool = false       # a commander of its boss unit (the faction's boss, a final's hero, one of the finale's line), marked as the unit unpacks: the unit stands while one does
var escorts: bool = false        # the wildlife beside a boss unit's commanders (a final's), marked as the unit unpacks: the unit's strength counts them
var joined: bool = false         # it joined its pack in the fight (a Gel's half, a summon, a part): never one of the pack's own, whatever its type, so a pack never grows by what it called up (30 October)
var boss: bool = false           # a domain's boss (content: a faction's `boss`), whatever its size: big is an attribute of any tier (15 October)
var on_death: Dictionary = {}    # {"summon": foe id, "count": n}: destroyed, it splits, that many of the named foe stepping up in its place at once (the Gel)
var fresh: bool = false          # stepped up mid-round (a split's half): its round is over, so it shows no intent and acts from the next round
var pending: Dictionary = {}     # the move its Countdown counts toward (`countdown` on the move; Skirmish._tick_countdown), {} with none running
var charge: int = 0              # its Countdown's stacks: one goes each Round Start, and at 0 the pending move is its move that round
var part_ids: Array = []         # a core's parts (content `parts`): the foes of its pack that stand beside it
var guard: String = ""          # a core takes no damage while "all" its parts stand, or while "any" does
var regrow_parts: int = 0        # rounds after a part falls before it grows back, while the core stands (0: never)
var regrow_due: Array = []       # [part id, round it returns] for each part on its way back
var next_move: String = ""       # the follow-up it announces next round: the move its last move names in `then` (30 October)
var committed: bool = false      # its action this round is the follow-up it announced, which no Disrupt turns (Ryan, 2 November)
var grudge: int = 0              # foes the team has killed this fight, for a blow that grows with them (`per_kill`); the skirmish keeps it
var spent_once: Array = []       # the moves marked `once` it has used this fight (30 October: the Vampire Lord readies its rise once)
var swallow_mark: int = -1       # its HP as it swallowed a machine, -1 holding none: a quarter of its HP lost since lets it go (31 October)
var wanders: bool = false        # an elite any domain's Fracture may send, drawn by chance (Gilgamesh, 31 October and 2 November)
var rage: int = 0                # what every piece of equipment any machine uses (a buff or a debuff) adds to its blows while it stands, its own from the fight's start (content's `rage`: the Goblin Nob, 3 November; innate since 8 November)
var golden_mark: int = -1        # its HP as it went gold (golden, 4 November: the Thunder Ape), -1 while calm: a quarter of its HP lost since breaks the rage
var immune: Dictionary = {}      # what of the team's never lands on it (content's `immune`; Ryan, 15 November: "not as a blanket for all bosses, but for ones who need it for their fight to actually do something"): "suppress" or "disrupt" (IMMUNITIES), each true, always, or the id of a move of its own, while that move is its move
var drains: bool = false         # every blow of its own regrows it by what the blow took from the hull (content's `drains`: the Vampire Lord's, an Ability on the unit since 16 November, Ryan: "This should be moved to an ability on the unit since it's on every attack. Like the Nob"; a rider on its blows until then)
var strikes_when_buffed: bool = false   # it strikes only with a buff on it or one coming, and with none does anything but strike (content's `strikes_when_buffed`: the goblins', Ryan, 20 November: "goblins only attack when they have any buff, or are predicted to get one"), an Ability on its chip

## What a foe may be immune to, an Ability said on its chip (immune_to).
const IMMUNITIES := ["suppress", "disrupt"]


## Is it immune to this (IMMUNITIES) right now: always, or while the move its immunity names is
## its move this round (the Obsidian Tyrant's Firestorm, the Ruby Colossus's Ultima)?
func immune_to(what: String) -> bool:
	if not immune.has(what):
		return false
	var held = immune[what]
	if held is bool:
		return held
	return str(action.get("id", "")) == str(held)


## The words a move aimed at one machine may carry for whom it goes for (`aim`): the most or the
## least of one thing the screen shows, a tie drawn at random, so a field that is level picks
## anyone and no word needs a fallback. A move that names none picks any machine. Hull and
## shield together are the strongest's and the weakest's measure, as the map's hunts read them.
## How its target line says each is its template, aim.<word> (content/templates.json).
const AIMS := ["strongest", "weakest", "hottest", "buffed"]
## The conditions a move may carry (`when`, one word or a list meaning any); the codex says each
## by its template, when.<word>. The skirmish reads them (`Skirmish._when_holds`).
const WHENS := ["below_half", "missing_hull", "back_behind", "others_on_field", "ally_hurt", "machine_buffed", "ally_unready", "ally_marked", "part_fallen", "calm"]


func ablate_stacks() -> int:
	return Effects.stacks_of(self, "ablating")


func is_suppressed() -> bool:
	return Effects.tick_preview(self)["skip"]


## Its stun resist (Ryan, 2 November): the stacks of Numbed it gains as it recovers from a stun,
## each a round until one stun lands again; content's `resist`, else by its size.
const RESIST_DEFAULT := 1   # the stun resist by kind (Ryan, 3 November: "1 small, 2 massive, 3 for elites and bosses")
const RESIST_MASSIVE := 2
const RESIST_BOSS := 3      # an elite's, a hero's, a boss's and a commander's (a final's hero, the finale's line)
func stun_resist() -> int:
	if resist >= 0:
		return resist
	if boss or hero or elite or commands:
		return RESIST_BOSS
	return RESIST_MASSIVE if is_massive() else RESIST_DEFAULT


static func make(name: String, hp_value: int, attack_value: int, back: bool = false) -> Foe:
	var f := Foe.new()
	f.display_name = name
	f.hp = hp_value
	f.hp_max = hp_value
	f.attack = attack_value
	f.prefers_back = back
	f.actions = [basic_action()]
	f.action = f.actions[0]
	return f


static func basic_action() -> Dictionary:
	return {"id": "attack", "name": "Attack", "factor": 1.0, "strikes": 1, "weight": 1, "keywords": [], "text": ""}


func alive() -> bool:
	return hp > 0


func is_massive() -> bool:
	return size >= 2


## Armour right now: the foe's own plus what a defend left on it (a braced Spawn), read
## through the pipeline like a machine's.
func armour_total() -> int:
	if Effects.has(self, "exposure"):
		return 0   # Exposed: its armour counts for nothing, its own and any Armoured
	return maxi(0, armour + Effects.foe_armour_bonus(self))


## The armour a blow of this entry meets: none for a piece that ignores armour, a rule written
## on it (Ryan, 15 November, where the Breach keyword stood), else the armour standing less what
## its hits pierce (Caustic Coating's, a stack a point: Face.pierces). A spill is plain damage and
## meets it.
func armour_for(f: Face) -> int:
	if f != null and f.ignores_armour:
		return 0
	return maxi(0, armour_total() - (f.pierces if f != null else 0))


func on_field() -> bool:
	return rank >= 0


## Pick this round's action by weight from the moves given. One move needs no roll.
func choose_from(legal: Array, rng: RandomNumberGenerator) -> void:
	if legal.is_empty():
		action = basic_action() if actions.is_empty() else actions[0]
		return
	if legal.size() == 1:
		action = legal[0]
		return
	var total := 0
	for a in legal:
		total += maxi(1, int(a.get("weight", 1)))
	var pick := rng.randi_range(1, total)
	for a in legal:
		pick -= maxi(1, int(a.get("weight", 1)))
		if pick <= 0:
			action = a
			return
	action = legal[legal.size() - 1]


## The word a move's pick follows (AIMS), or "" for a move that picks any machine.
func aim_of(a: Dictionary = action) -> String:
	return str(a.get("aim", ""))


## The conditions on a move, as a list (content writes one word or a list meaning any).
static func whens_of(a: Dictionary) -> Array:
	var w = a.get("when", [])
	if w is String:
		return [] if str(w).is_empty() else [str(w)]
	return Array(w) if w is Array else []


## What one blow of an action does: the move's number (base_damage_of: the foe's attack at the
## move's factor, rounded to the nearest whole number, what the codex shows), plus every add, a
## point on each strike: what its statuses add (a rally's Empowered, a rage, a Sapped's less),
## `extra` (the rallies the skirmish sees on their way to it, Skirmish.foe_blow), its swarm and
## its grudge (`per_kill`, a point a foe the team has killed this fight: the Pilgrim's Karma, 30
## October). The machines' formula on the foes' side (Ryan, 26 October: "One formula means one
## damage formula followed by the whole game"; 18 November, of an add the move's factor scaled:
## "Should work the same as the machines do"): a move's number is its own, as a weapon's printed
## number is, and no add is scaled by the factor. A defend, buff or debuff action deals nothing.
func damage_of(a: Dictionary, extra: int = 0) -> int:
	if not is_attack_action(a):
		return 0
	# A swarm blow grows with the foe's kin on the field: the ghoul's threat is its numbers.
	var swarm := int(a.get("swarm", 0)) * kin
	var grudged := int(a.get("per_kill", 0)) * grudge
	var blow := base_damage_of(a) + Effects.foe_attack_bonus(self) + extra + swarm + grudged
	return maxi(0, floori(blow * Effects.foe_attack_scale(self)))   # never below nothing (a Sapped or an Enforced foe's); a multiply after the adds, rounded down


## The number a move's blow starts from: the foe's attack, or for a move whose `power` names a
## status of its own (a borrowed swing's Appropriated, what it took: 30 October, a status since
## 16 November) that status's stacks, nothing while it holds none.
func base_number(a: Dictionary) -> int:
	var held := power_status(a)
	if not held.is_empty():
		return Effects.stacks_of(self, held)
	return attack


## The foe kinds a move names in `foe` (one id or a list): the kinds a merge takes in, the one
## a summon calls.
static func kinds_named(a: Dictionary) -> Array:
	var k = a.get("foe", [])
	if k is Array:
		return Array(k).map(func(x) -> String: return str(x))
	return [] if str(k).is_empty() else [str(k)]


## Does any move of its own take a machine's piece (a step that appropriates: Gilgamesh's
## Collect)? Its Ability chip stands from the fight's start, its number what it holds.
func takes() -> bool:
	for a in actions:
		if does(a, "appropriate"):
			return true
	return false


## The status of its own a move's blow takes its number from, and spends as it swings (`power`:
## a borrowed swing's Appropriated); "" for a move that swings its foe's own attack.
static func power_status(a: Dictionary) -> String:
	return str(a.get("power", ""))


## A move's steps in order (Ryan, 16 November, on the proposal that a move be a short list of
## steps where it was one effect: "Yes, go with the steps if you think that's best"): the move
## itself, its first step as a move has always been written, a blow with its riders or one
## special, then what it does also (`also`), each a special's effect with the fields it reads.
## So a spell may strike and curse, or mend one foe and call another. One blow a move. A blow
## may say what it does before it lands (`before`, Ryan, 18 November, of the Pilgrim's knife:
## "should the knife attack purge before hitting"): each a special's effect on the move's own
## pick, in order, and the blow after them. A foe's Purge is a step of a move and never a
## rider, so this is the move's own order and no exception to the riders' (they land after
## the hits, on either side).
static func steps_of(a: Dictionary) -> Array:
	var out: Array = before_of(a)
	out.append(a)
	for st in a.get("also", []):
		out.append(st)
	return out


## What a blow does before it lands, in order (`before`); nothing for a move with none.
static func before_of(a: Dictionary) -> Array:
	var out: Array = []
	for st in a.get("before", []):
		out.append(st)
	return out


## Every step of a move beside the move itself: what its blow does before it lands, then what
## the move does also.
static func extra_steps(a: Dictionary) -> Array:
	var out: Array = before_of(a)
	for st in a.get("also", []):
		out.append(st)
	return out


## The steps of a move that are effects: its first when the move is a special, and every step
## after it.
static func effects_of(a: Dictionary) -> Array:
	var out: Array = []
	for st in steps_of(a):
		if not str(st.get("effect", "")).is_empty():
			out.append(st)
	return out


## Does any step of the move do `effect`?
static func does(a: Dictionary, effect: String) -> bool:
	for st in effects_of(a):
		if str(st.get("effect", "")) == effect:
			return true
	return false


## The kind an effect belongs to (ACTION_EFFECTS), for a step that names its effect alone; ""
## for a word no kind knows.
static func effect_kind(effect: String) -> String:
	for k in ACTION_EFFECTS.keys():
		if (ACTION_EFFECTS[k] as Array).has(effect):
			return str(k)
	return ""


## The moves another of its moves names in `then` (30 October): a follow-up comes only the round
## after the move that names it lands, never by the roll.
static func follow_ups(list: Array) -> Array:
	var out: Array = []
	for a in list:
		var t := str(a.get("then", ""))
		if not t.is_empty() and not out.has(t):
			out.append(t)
	return out


## One blow of an action at the foe's own numbers, the move's number: its attack times the
## move's factor, with no kin and no rally (the codex's number, what every add lands on, and
## what the hold reads a live blow against).
func base_damage_of(a: Dictionary) -> int:
	if not is_attack_action(a):
		return 0
	return int(roundf(base_number(a) * float(a.get("factor", 1.0))))


## The action's kind: attack by default (the basic action), or defend, buff, debuff.
static func kind_of(a: Dictionary) -> String:
	return str(a.get("kind", "attack"))


static func is_attack_action(a: Dictionary) -> bool:
	return kind_of(a) == "attack"


## Is this round's chosen action a blow at a machine? A climb lands none (climbing).
func attacks() -> bool:
	return is_attack_action(action) and not climbing()


## Does the move climb (content `aloft`: the Rocs' Stoop, the Lancer's Jump; Ryan, 29 November:
## "Jump and the climb should both grant aloft and then hit the next turn ... they're different
## because the unit isn't just sitting there trying to get killed while it charges up")? Used on
## the ground its foe gains Aloft and it lands nothing; the next turn, Aloft, it hits, and its foe
## comes down (Aloft's After Hit).
static func climbs(a: Dictionary) -> bool:
	return bool(a.get("aloft", false))


## Is this round's use of its move the climb: a move that climbs, its foe on the ground?
func climbing() -> bool:
	return climbs(action) and not Effects.has(self, "aloft")


## The stacks a Countdown toward this move starts at (`countdown`; Ryan, 29 November: "Round
## Start: Reduce stacks by 1. At 0: The Obsidian Tyrant uses Firestorm this round"): the move
## comes by its count alone, never by the roll, while its foe acts as ever (Skirmish._tick_countdown).
## 0 for a move with no count.
static func countdown_of(a: Dictionary) -> int:
	return maxi(0, int(a.get("countdown", 0)))


## The word for a fall with no name of its own: its term's, content's (Last Gasp, 28 November).
static func _fall_word() -> String:
	return str(ContentDB.load_default().vocabulary.get("last_act", {}).get("name", ""))


## A last act as an attack action (content `on_death.blow`, 15 October: the Gargantuan King's Meteor),
## shaped like any move so the blow reads through the same rules, with what it does also.
static func death_blow_from(b: Dictionary) -> Dictionary:
	var out := {"id": "last_act", "name": str(b.get("name", _fall_word())), "kind": "attack", "factor": float(b.get("factor", 1.0)),
		"strikes": maxi(1, int(b.get("strikes", 1))), "weight": 1, "keywords": Array(b.get("keywords", [])), "text": str(b.get("text", ""))}
	for k in NUMBERED_RIDERS:
		if b.has(k):
			out[k] = int(b[k])   # the stacks the rider lays a blow
	_also_onto(out, b)
	return out


## A fall that is one special in a blow's place (content `on_death.act`, 16 November), shaped
## like any special, with what it does also.
static func fall_act_from(a: Dictionary) -> Dictionary:
	var effect := str(a.get("effect", ""))
	var out := {"id": "last_act", "name": str(a.get("name", _fall_word())), "kind": effect_kind(effect), "effect": effect,
		"value": int(a.get("value", 0)), "weight": 1, "text": str(a.get("text", ""))}
	for k in ["count", "rounds"]:
		if a.has(k):
			out[k] = int(a[k])
	_also_onto(out, a)
	return out


## A move's further steps as the engine reads them (content's `also`, or a save's): each names
## its effect and carries the fields that effect reads, speaking under the move's name.
static func also_from(raw, move_name: String) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for st in raw:
		if not (st is Dictionary):
			continue
		var effect := str(st.get("effect", ""))
		var step := {"name": move_name, "effect": effect, "kind": effect_kind(effect), "value": int(st.get("value", 0))}
		if st.has("foe"):
			step["foe"] = kinds_named(st) if st["foe"] is Array else str(st["foe"])
		for k in ["count", "rounds"]:
			if st.has(k):
				step[k] = int(st[k])
		out.append(step)
	return out


static func _also_onto(move: Dictionary, raw: Dictionary) -> void:
	var also := also_from(raw.get("also", null), str(move.get("name", "")))
	if not also.is_empty():
		move["also"] = also


## What a fall may do beside its blow (16 November): what lands on the foes still standing and
## on the team. Never what its own body would carry (it is gone), never a summon (a split is
## the fall's own, standing once its slot is clear), never a swallow, never a purge (decided 28
## October: a fall lands in the player's turn and would hold through the whole enemy turn
## after) and never an Expose, which is announced, one machine at a time.
const FALL_EFFECTS := ["heal", "brace_all", "cleanse", "revive_once_ally", "rally", "prime", "ward_all",
	"ablate", "jam", "brittle", "brittle_all", "scorch_all", "corrupt_all", "unready_all"]


## Its fall, if it has one: what it does the moment it falls. A last act was one blow (15
## October); it is a short list of steps as a move is (16 November, on Ryan's mark of 15
## November: "foes who, say buff others on death, or debuff on death, which makes kill
## sequencing more interesting in normal formations"): a blow with its riders (`blow`) or one
## special (`act`), then what it does also. Empty for a foe with none.
func fall() -> Dictionary:
	for key in ["blow", "act"]:
		var m = on_death.get(key, null)
		if m is Dictionary:
			return m
	return {}


## Its last act's blow, if its fall strikes: the blow it lands the moment it falls.
func last_act() -> Dictionary:
	var b = on_death.get("blow", null)
	return b if b is Dictionary else {}


## Is it a core with parts (the boss in parts, 15 October)?
func has_parts() -> bool:
	return not part_ids.is_empty()


## Is a Countdown running on it (Skirmish._tick_countdown)?
func counting() -> bool:
	return not pending.is_empty()


## Is this round's move the one its Countdown reached 0 for? A stun holds it a round and never
## cancels it: the count stands at 0 until the move is used.
func uses_count() -> bool:
	return counting() and charge <= 0 and str(action.get("id", "")) == str(pending.get("id", ""))


func damage() -> int:
	return damage_of(action)


func strikes() -> int:
	return maxi(1, int(action.get("strikes", 1)))


## What a defend, buff or debuff action does (built 30 September; the ten planned actions in
## content/foes.json). Each carries `effect` and, where it needs one, `value`, `foe`, `count`.
##   defend  brace: Armoured, the move's `value` in stacks of armour +1 (Effects.brace_stacks),
##           every stack going as the foes' next turn opens (Burrow; one word and one icon for both
##           sides, Ryan, 16 October: an effect and the buff it creates share a name)
##           recover: regains `value` hit points, itself (the treants' Recover; "regrow" until
##           15 November, Ryan: "it can just be named Heal, or Recover if it's self-only")
##           heal: its pick, the most hurt of its own as the round opens, itself included,
##           regains `value` (Cure; "regrow_ally" until then; ally_pick)
##           brace_all: Armoured, `value` stacks, on every foe in the fight, on the same clock
##           (Protect, 15 October): until the foes' next turn opens
##           brace_beside: Armoured, `value` stacks, on itself and every foe beside it in its rank
##           (Skirmish.foes_beside), on the same clock (the goblins' Shield Wall, 20 November:
##           "I said neighbors, not all"), so walls side by side add
##           cleanse: every mark the team laid, its stun among them (Effects.TEAM_MARKS), off its pick,
##           the most-marked of its own as the round opens, itself included (Hallow, 28 October:
##           the Marsh's lever; ally_pick); never Numbed, never a buff
##           barrier: a Barrier on itself, the next weapon blow it takes dealing nothing, until
##           popped or the end of the player's next turn (28 October)
##           regenerate: Regenerating `value` on itself, a point a stack as its turn ends, after
##           its ticks, then a stack goes (28 October)
##           phase: it fades as the round ends, Phased through the round after: only a Phased
##           unit reaches it, of the team's or of its own side, what it carries acts on it and
##           it acts on everybody all the same (Skirmish.reaches); never while it is the last
##           foe standing, and never a foe Phased already, so none is out two rounds running
##           (Ryan, 15 November: "I think we give this to the foes too"; the Spectre's and the
##           Wraith's, a step after their Hex Bolt, 17 November)
##   buff    revive_once: it gets back up once the next time it falls, whole, in its own slot
##           (Reraise); Suppress and Disrupt answer the telegraphed move, kill order the rest
##           revive_once_ally: its pick, one of its own as the round opens, never itself, not yet
##           readied, comes back once the next time it falls (Reraise, the promoted Cleric's, 16
##           October; ally_pick): a party member first, the heaviest hitter among them, then the
##           rest of its own the same way
##           summon: `count` foes of `foe` take empty slots of their rank at once, the nearest
##           its column, their round over; a call for several stands as many as fit, and a
##           summoner with room for none never picks it (Raise; Skirmish.legal_actions)
##           rally: every foe on the field, itself too, is Empowered `value`, at once (Kindle)
##           prime: Primed `value` on every other foe on the field, its next move's blows each
##           leaving that much Ablating on the machine they hit (28 October)
##           ward_all: a Ward on every foe on the field, itself included: no mark the team lays
##           lands, a stun among them, until the end of the player's next turn (28 October)
##           golden: Golden for `rounds` turns, 1 to 5, its numbers Golden's own, laid as this
##           turn ends (the Thunder Ape's; Skirmish._gold_lands)
##   debuff  drain_rerolls: the team has `value` fewer rerolls next round (Roar)
##           ablate: its target gains `value` stacks of Ablating, a point a stack off its shield
##           and then its hull as the player's turn ends (Stoke; Burning as heat until 15 November)
##           jam: its target's showing entry is Jammed, switched off until its machine reboots
##           (Hush; "disable" until 15 November, Ryan: "Rename to Jammed")
##           brittle: its target gains `value` stacks of Brittle, a point more on every blow a foe
##           lands on it a stack, halving as its turn starts (the Mandragora's scream on its
##           killer, Ryan, 19 November: "Mandragora can be brittle on killer for t1")
##           brittle_all: every machine gains `value` stacks of Brittle (the higher roots' scream:
##           "it's higher variations can brittle the whole team"; nobody in particular)
##           sap_all: every machine gains `value` stacks of Sapped, its attacks a point lower a
##           stack through its next turn (the Fell Rider's Shriek, Ryan, 20 November: "Fell
##           rider shriek probably wants Sap on there, thematically"; nobody in particular)
##           scorch_all: every machine gains `value` stacks of Scorched, its weapons and debuffs
##           running hotter (Eruption; nobody in particular)
##           corrupt_all: every machine's showing entry is corrupted (Unravel; nobody in particular)
##           dispel: its target loses `value` stacks of every buff it carries (Purge)
##           doom: its target gains `value` stacks of the `doom` named (Knell or Omen, Effects.DOOMS),
##           which strikes as the last goes
##           expose: its target is Exposed through the round after (Ryan, 15 November): its
##           armour counts for nothing, and as that round opens every targeted intent turns on
##           it until the blows drawn would wreck it. Also a rider a blow may carry (`expose`
##           among its keywords). One out at a time: no foe announces one while another's is
##           out or a machine stands Exposed (Skirmish.legal_actions)
##           swallow: its target is Swallowed for `value` rounds, out of the fight until they run
##           out or the swallower falls; never the last machine able to act (Floraison's, 30
##           October: hard control on the team, answered before it lands by a Ward, a Lure, a
##           Suppress or a Disrupt, and after by the kill)
##   buff    merge: every other foe on the field of the kinds its `foe` names (one id or a list)
##           is taken into it, gone without a fall: it regrows the HP they had left and its next
##           move hits `value` harder for each (the King Gel's, 30 October: thin the Gels first)
##           appropriate: it gains Appropriated, the number of the entry its target's die shows,
##           a weapon's printed blow and 1 for anything else, the fake; what it held before is
##           replaced. A Ward on the machine turns it away. Appropriated is the foe's own
##           Ability, a count no Purge reaches. Gilgamesh's own rule, a step of his
##           Collect after the blow that jams the entry (Ryan's mark of 15 November: "It grants
##           Jammed on the target, and Gilgamesh gains Appropriated with the value")
##           unready_all: every other foe standing loses the readiness to rise this foe's kind
##           gave it, what a foe readied for itself staying its own (the Lich's fall, Ryan's
##           yes of 17 November: "Killed, every foe it readied loses its readiness to rise");
##           a fall's by sense, the one fall that pays the team
## Each lands on what its foe reaches (Skirmish.reaches): one on its own side passes a Phased
## foe by, and one on a machine or on every machine a Phased machine, unless the foe that makes
## the move is Phased too (Skirmish.own_side, targetable_mechs).
## A move may do more than one of these: its first step is the move as written, and `also`
## lists what it does after, each an effect from these lists with its own fields (steps_of).
## A cleanse that follows a heal in one move lands on the foe the heal mended (the Cleric's
## Cure, one patient: Skirmish._foe_acts).
const ACTION_EFFECTS := {
	"defend": ["brace", "recover", "heal", "brace_all", "brace_beside", "cleanse", "barrier", "regenerate", "phase"],
	"buff": ["revive_once", "revive_once_ally", "summon", "rally", "prime", "ward_all", "merge", "golden", "appropriate"],
	"debuff": ["drain_rerolls", "ablate", "jam", "brittle", "brittle_all", "sap_all", "scorch_all", "corrupt_all", "dispel", "swallow", "expose", "unready_all", "doom"],
}

## Foe effects that act on nobody in particular, so a lure has nothing to turn and no machine
## is shown intent (the ambush read below). A heal, a cleanse and a revive pick one of the foe's
## own instead (ALLY_PICKED, ally_pick), drawn as the round opens.
## The steps that land on every machine the foe reaches, with no pick (a scream, an eruption): a
## debuff move doing one hits each (Skirmish._debuff_hit_all).
const MACHINE_AREA_EFFECTS := ["brittle_all", "sap_all", "scorch_all", "corrupt_all"]


## Does this round's move hit `u` with no blow: a debuff move aimed at it, or one with a step at every
## machine it reaches (Skirmish._debuff_hit)? A stunned foe's does not; whether `u` is out of the
## fight (Swallowed) is the caller's.
func debuff_hits(u) -> bool:
	if u == null or kind_of(action) != "debuff" or not shows_intent() or not Effects.reaches(self, u):
		return false
	if intent_on(u):
		return true
	for st in effects_of(action):
		if MACHINE_AREA_EFFECTS.has(str(st.get("effect", ""))):
			return true
	return false


const UNTARGETED_EFFECTS := ["brace", "recover", "heal", "brace_all", "brace_beside", "cleanse", "barrier", "regenerate", "revive_once", "revive_once_ally", "summon", "rally", "prime", "ward_all", "drain_rerolls", "brittle_all", "sap_all", "scorch_all", "corrupt_all", "merge", "golden", "unready_all", "phase"]


## The steps that land on one of the foe's own, picked as the round opens (Ryan, 26 November:
## "Intents pick their target at round start"): a heal's patient, a cleanse's, a revive's. A move
## has one pick among its own, drawn by its first such step's rule, and every such step after it
## lands on the same foe (the Cleric's Cure: "Cure heals 4, then cleanses the same foe").
const ALLY_PICKED := ["heal", "cleanse", "revive_once_ally"]


## The effect whose rule draws a move's pick among its own (ALLY_PICKED), "" when none of its
## steps lands on one of its own.
static func ally_effect(a: Dictionary) -> String:
	for st in effects_of(a):
		var e := str(st.get("effect", ""))
		if ALLY_PICKED.has(e):
			return e
	return ""


## The value of a move's first step with this effect (a heal's points), 0 when it has none.
static func step_value(a: Dictionary, effect: String) -> int:
	for st in effects_of(a):
		if str(st.get("effect", "")) == effect:
			return int(st.get("value", 0))
	return 0


## Does this round's move act on nobody in particular (one of UNTARGETED_EFFECTS, none of them
## landing on every machine)? It draws no pick: no arrow, no intent on anyone.
func acts_on_nobody() -> bool:
	return climbing() or (not lands_on_one(action) and not is_attack_action(action) and not lands_on_every(action))


## Is a move aimed at one machine: a blow that is no blow at every machine, or a special with
## a step that lands on its pick? Only such a move draws a pick, and only such a move may carry
## a word for whom it goes for.
static func lands_on_one(a: Dictionary) -> bool:
	if is_attack_action(a):
		return not Array(a.get("keywords", [])).has("all")
	for st in effects_of(a):
		if not UNTARGETED_EFFECTS.has(str(st.get("effect", ""))):
			return true   # one step of it lands on its pick: the move is aimed
	return false


## Does a move with no blow land on every machine the foe reaches, with no pick: none of its steps
## lands on a pick (lands_on_one) and one lands on every machine (MACHINE_AREA_EFFECTS: the Fell
## Rider's Shriek, its drain the team's and its Sap on every Frame)? It reaches every machine as a
## blow at every machine does (reaches_every_machine): its card wears the Every Frame mark and its
## line runs to each (Ryan, 20 December: "it should draw to everything, just like an attack all does").
static func lands_on_every(a: Dictionary) -> bool:
	if is_attack_action(a) or lands_on_one(a):
		return false
	for st in effects_of(a):
		if MACHINE_AREA_EFFECTS.has(str(st.get("effect", ""))):
			return true
	return false


## Is this round's move aimed at one machine (lands_on_one)? Its pick is its `target`.
func aims_at_one() -> bool:
	return lands_on_one(action) and not climbing()   # a climb draws no pick: the pick is the dive's, the next turn


## Does it show a move this round: alive, on its own round (one that stepped up mid-round has
## had its), and with a machine to land it on when it is aimed at one? A move at every machine
## or at nobody holds no pick and is an intent all the same. The screen's and the bot's read of
## "is there anything to show"; whether a Suppress has taken it is the caller's.
func intends() -> bool:
	if not alive() or fresh or action.is_empty():
		return false
	return target != null or not aims_at_one()


## Does this foe show its intent this round: it intends, and no stun takes its action, or a
## cleanse picked on it lifts the stun before it acts (freed; Ryan, 26 November: "a stunned sprite
## shows no intent line, but on cleanse it does show").
func shows_intent() -> bool:
	return intends() and not stays_stunned()


## Does a stun take this round's action from it: Suppressed, and no cleanse picked on it lifts the
## stun before it acts (freed). What the intents and the bot read; the fight itself reads the stun.
func stays_stunned() -> bool:
	return is_suppressed() and not freed


## Does this foe show intent on a machine (the funnel-web's ambush read, 18 October, as the
## HUD draws the arrows): alive, not suppressed or freed of its stun (shows_intent), and its
## arrow on it, its pick or a move at every machine (a blow, or a move with no blow that lands on
## each: Ryan, 20 December, "it should draw to everything, just like an attack all does"). A foe on a
## special that acts on nobody in particular shows intent on no machine, whatever its pick, and no
## foe shows any on a machine it cannot reach (Effects.reaches: a Phased machine, where the foe is
## not Phased), a move at every machine passing that one by. `u` is the machine's Unit.
func intent_on(u) -> bool:
	if u == null or not shows_intent() or not Effects.reaches(self, u):
		return false
	if reaches_every_machine():
		return true
	return target != null and aims_at_one() and target.get("unit") == u


## Tags an attack action may carry. Anything true or false about a blow is a tag here, never
## a field of its own.
## scorch: a stack of Scorched on the machine it hits, its
## weapons and debuffs running hotter for the turn (the foes' one tax on heat); ablate: a stack of
## Ablating, a point a stack off the shield and then the hull, past armour and a Barrier, as the
## player's turn ends (Ryan, 15 November: one rule on both sides, in Burning's place).
## jam: the entry the target's die shows is Jammed, switched off until its machine reboots. corrupt:
## a stack of Corrupted on that entry, for the skirmish: it bites its owner every time it is
## spent. self_destruct: the blow spends the striker: it dies after it, whole, and never gets
## back up (the Bomb). all: the blow lands on every machine in the fight, each strike on each
## machine, so no aim or lure moves it (Ryan, 15 October: no foe struck more than one
## machine, the storms' three blows included; the content follows in a foe kit refresh).
## A steal is no rider since 16 November (Ryan's mark: "Doesn't need to be it's own rider"):
## Gilgamesh's Collect is a blow that jams and a step of its own, `appropriate`. A drain is no
## rider since the same day: it is the Vampire Lord's own Ability, on every blow (`drains`).
## Destroy, which broke the entry a machine's die showed, is a planned draft since 4 December (Ryan:
## "cut destroy from the code and send to planned"). A purge is a special, never a rider (28
## October: a rider on a hitter's blow is a tax with no decision), so it is no attack keyword; the
## validator refuses it on a blow.
const ATTACK_KEYWORDS := ["scorch", "ablate", "jam", "corrupt", "brittle", "self_destruct", "all", "expose"]
## The specials that may never ride a blow (28 October).
const SPECIALS_ONLY := ["dispel"]
## The riders that lay stacks, each a number on the move beside its keyword (24 October, as the
## player's Ablate N: Scorch 2 lays two stacks a blow).
const NUMBERED_RIDERS := ["scorch", "ablate", "corrupt", "brittle"]


## Does this move lay Exposed on the machine it lands on: a move of its own (`expose`), or a
## blow that carries the rider?
static func exposes(a: Dictionary) -> bool:
	if does(a, "expose"):
		return true   # its own move, or a step of one
	return is_attack_action(a) and Array(a.get("keywords", [])).has("expose")


func has_keyword(a: Dictionary, k: String) -> bool:
	return a.get("keywords", []).has(k)


## The stacks a numbered rider lays a blow: the move's number, one where it names none (a move
## built in a test; content always says it).
func rider(a: Dictionary, k: String) -> int:
	return maxi(1, int(a.get(k, 1)))


## Is this round's move a blow at every machine (`all`)?
func hits_all() -> bool:
	return attacks() and has_keyword(action, "all")


## Does its move reach every machine: a blow at every machine (`all`), or a move with no blow that
## lands on each (lands_on_every)? The screen's read for the arrows and the hold, and the intent's
## (intent_on), where the engine's own is hits_all for a blow and the step's own for the rest.
func reaches_every_machine() -> bool:
	if is_attack_action(action):
		return has_keyword(action, "all")
	return lands_on_every(action)


## The move's text with {damage} and {value} filled in, so "Jaw Rend for {damage}" and
## "Regrows {value} HP" read as numbers: the damage as this foe deals the move, or `damage` where
## the reader shows another (the codex's own number, EntryReadout).
func text_of(a: Dictionary, damage: int = -1) -> String:
	return str(a.get("text", "")).replace("{damage}", str(damage_of(a) if damage < 0 else damage)).replace("{value}", str(int(a.get("value", 0))))


## How much this foe can threaten in a turn, for deployment order: the heaviest hitters stand
## left, where they strike first, so the player sees the big blow coming from the jump.
func threat() -> int:
	var best := 0
	for a in actions:
		best = maxi(best, damage_of(a) * maxi(1, int(a.get("strikes", 1))))
	return best
