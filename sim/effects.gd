class_name Effects
extends RefCounted

## The one pipeline for everything that changes a mech's numbers or a component's
## properties: the chassis passive, component passives, battle-long rewards, skirmish-long
## buffs and debuffs, and effects timed to a round. Decided with Ryan, 18 September.
##
## Nothing is ever written to a stat or a component. Every read asks this pipeline, so an
## effect that is gone (its scope ended, its round passed, it was suppressed) simply stops
## answering, and the answer always has a source.
##
## A Modifier is a passive (the content shape: id, name, description, effects) with a
## lifetime (scope) and a source. Scopes, shortest-lived first:
##   ROUNDS    gone after the end of `expires_round` (a debuff "until end of next round")
##   SKIRMISH  gone when the skirmish ends (a buff "for this fight")
##   BATTLE    gone when the battle ends (a skirmish reward)
##   LOADOUT   the chassis passive and every fitted component's passive; until refitted
##
## Order of operations, the same for every query:
##   0. suppression: shortest scope to longest, a live modifier's `suppress` effect turns off
##      every modifier whose id or tag it names; a suppressed modifier suppresses nothing
##   1. gate: a modifier takes part only if it is live, not suppressed, its trigger fires now
##      (static: always; on_attack: any attack; on_struck: a foe's hit landing on it, a blow or a debuff move), and its
##      `when` holds
##   2. adds, every source summed
##   3. multiplies, every source multiplied
##   4. floors and caps (min_damage; a stat never below zero)
##   5. overrides (set_reach): the shortest-lived source wins, then the latest granted
## In an attack the number comes first, from the skirmish (what the firer prints into it: Vents
## all's heat, the shield a cannon fires); then this pipeline (attack): the entry's own multiplies
## of the printed number (a finish, a double), the adds (Empowered, the zap, a coating's bite), the
## multiplies (a heat scale, a full store) and the floor; then the foe's own reads, flat (its
## missing hull, the stacks a consumer eats: Skirmish.hit_number); and last what the foe takes
## of it (damage_taken: Brittle's add, Shocked's double, a Barrier, its armour).
##
## Stacking. A modifier has stacks (one by default). Granting the same id in the same scope
## again adds stacks instead of a second copy; an add is worth its value per stack, a
## multiply is applied once per stack. A timed grant (ROUNDS) adds its stacks only to one
## that ends the same round, and is otherwise a modifier of its own, so each grant's stacks
## go when its own rounds run out (Ryan, 16 October: "Timed stacks should decay based on when
## they started. Not stack and refresh."); every reader sums a status across its modifiers.
## A status with tick decay ticks at its owner's turn:
## its tick effects apply per stack (tick_hp), then it loses one stack and is
## gone at zero. A machine's Ablating and Scorched tick at the end of its turn instead (turn
## decay, 13 October): Ablating's points land before the overheat and a stack goes; Scorched
## goes whole.

const LOADOUT := 0
const BATTLE := 1
const SKIRMISH := 2
const ROUNDS := 3

## What the content may ask for, by trigger. The validator refuses anything else.
const SUPPORTED_EFFECTS := {
	"on_attack": ["multiply_damage", "add_damage", "min_damage", "multiply_heat", "add_heat", "lay_status", "multiply_stacks", "multiply_printed", "split_strikes", "hit_heat", "lure_enforced"],   # lure_enforced: the White Rhino's Drone (Ryan, 14 December), a weapon's or a debuff's Resolve Luring each Sprite hit that carries Enforced
	"on_struck": ["lay_status", "gain_heat"],   # a foe's hit landing on this machine, whatever it dealt: what it lays on the striker (the echidna's Sonic Needles, 20 November), the heat it gains (the Nemesis's Crucible Capacitor, 24 November)
	"static": ["set_reach", "add_stat", "multiply_stat", "add_damage_taken", "multiply_damage_taken", "suppress", "grant_keyword", "ignore_armour", "spillover", "hold_all", "free_reroll", "one_of_each", "add_attack", "never_hunted", "extra_action", "hull_per_spend", "seal_form", "step_die", "fold_die", "rewrite_weapon", "rage_form", "heat_scale", "hot_hits", "reboot_piece", "mine_on_spend", "muster", "carry", "forge", "bank_rerolls", "fill_hopper", "hopper_max", "hopper_plate", "commit_double", "ignore_barrier", "rapid_on_kill", "fill_on_kill", "count_status", "piece_form", "hold_status", "self_status", "shield_zap", "add_power", "offhand", "side_strike", "strike_again", "buff_status", "burrow", "momentum", "needles", "immune", "pierce_armour", "bare_bonus", "shape_switch", "alone_strikes", "carry_last", "multiply_attack", "drone_attach", "enforced_shuts_buffs", "enforced_lingers", "drawn_armour", "rapid_on_lure", "module_slot", "swap_and_act", "juggernaut_form", "armoured_carry", "armour_damage", "penetrate_suppress", "burn_share"],
	"on_hull_damage": ["stack_status", "add_shield", "vent_heat", "gain_heat"],
	"on_blocked": ["stack_status", "gain_heat"],
	"on_turn_start": ["gain_heat", "gain_rerolls"],   # as this machine's turn starts (the Whip Scorpion's Obliterator, Ryan, 24 November: "Turn Start: Gain 1 heat"; the Clydesdale's Versatile II, 2 December: "Turn Start: Gain 1 Reroll", the team's)
	"on_carriage_swap": ["stack_status"],   # this machine's folded die swapping its Carriages, whatever swaps them (the Clydesdale's Workhorse I, Ryan, 2 December)
	"on_juggernaut": ["cleanse_self"],   # this machine gaining Juggernaut, a Barrier or Armoured landing on it while it had neither (the Wild Boar's Unstoppable I, Ryan, 3 December: "When gained, Cleanse self")
	"on_skirmish_start": ["add_shield", "vent_heat", "stack_status"],
	"on_shield_gain": ["vent_heat", "stack_status"],
	"on_shield_granted": ["vent_heat", "stack_status"],
	"on_buff_granted": ["pull_heat"],   # equipment this machine spends on an ally, once for each ally it lands on (the Puffin's pull, 19 November)
	"on_buffed": ["stack_status"],   # a buff this machine gains, whatever lays it, once a grant whatever its stacks (the Giant Sloth's Power, Ryan, 30 November: "Commits a die can change to \"Buffed:\"")
	"on_rolled": ["stack_status"],   # this machine's own die rolling, any roll of it (the Giant Sloth's Power, Ryan, 29 November: "every time its die rolls ... it gains Power")
	"on_heat_gain": ["add_shield", "shield_per_heat", "stack_status"],
	"status": ["tick_hp", "tick_hp_share", "skip_action", "disable_entry", "corrupt_entry", "regrow"],
	"on_foe_status": ["paradox"],
	"on_stack": ["add_stacks"],
	"on_damage": ["stack_status", "add_shield", "vent_heat"],
	"on_kill": ["stack_status", "add_shield", "vent_heat", "refill_shield"],
	"on_use": ["stack_status", "gain_rerolls"],   # a use of a component, once its hits are done (Resolve), on the piece the effect's `entry` names where it names one (the Cassowary's Quickdraw I, Ryan, 18 December: "Negentropy Spinner Gains: Resolve: Gain 1 reroll", the team's)
	"on_round_kill": ["stack_status"],   # the end of a round in which an attack of this machine's own killed, once however many fell (the Ammit's flare, Ryan, 16 November)
	"on_foe_killed": ["stack_status", "add_shield"],   # every kill in this machine's fight, whoever made it, once for each foe (the Ammit's Essence, 12 November; the Buzzard's carrion, 18 November)
}
## A pull with no most (pull_heat's `all`: the Puffin's Heatsink, Ryan, 5 December: "Puffin grabs
## ALL of an ally's heat"): more than any gauge holds, so the pull takes the whole of it.
const PULL_ALL := 1 << 20

const DECAY_NONE := 0    # lives until its scope ends
const DECAY_TICK := 1    # loses a stack as its carrier's turn ends, gone at zero: a foe's stacks at the end of its own action (Ablating, Vitriol, Regenerating), since 16 November; at its start until then
const DECAY_ROUND := 2   # gone as its side's next turn begins, every stack at once (Armoured: Ryan, 15 November, "The common \"end\" state between both sides is \"start of their next turn.\""): a machine's as the round opens, a foe's as the enemy's turn opens (turn_opens, both)
const DECAY_TURN := 3    # ticks at the end of its owner's turn and loses a stack there, not at the round's end (a machine's Ablating, 13 October)
const DECAY_TURN_ALL := 4    # lasts until the end of its owner's turn, every stack going there at once (a machine's Scorched, 13 October: it never piles up)
const DECAY_HALF := 5    # halves, rounded down, gone at zero (Empowered, 18 October: a halving rule has no duration): a buff as its carrier's turn ends, where it has worked (Empowered: a machine's at END TURN, a foe's as its own action ends: halve_buffs); a debuff as its carrier's turn starts, where the other side's blows have used it (Brittle: turn_opens)
const DECAY_AFTER_TURN := 6    # gone after its owner's next turn, every stack at once: a foe's at the end of its next action, a machine's at the end of the player's turn (Sapped, 11 November)
const DECAY_START := 7   # a timer that loses a stack as its carrier's turn starts, gone at zero (Exposed 2: Ryan, 22 November, stacks as the timer)
const DECAY_BREAK := 8   # lasts until its machine's shield breaks, every stack going then, a reboot's drop included (Hardened Light: Ryan, 18 November, "The reboot breaks it yes. When it breaks, it loses all of them"); no turn and no round touches it (clear_on_break)
const DECAY_ROUND_END := 9   # a timer that loses a stack as the round ends, gone at zero (Swallowed: Ryan, 22 November, "Round end, swallow it?")
const DECAY_OWN := -1    # the clock the status's own definition names (status_decay): what every grant takes unless its caller says otherwise

## The tag a cleanse clears (decided 25 September): what a foe did to a machine, never what
## the machine did to itself (a component's own cooldown, the price a Rapid piece pays).
const CLEANSABLE := "cleansable"

## The engine's own statuses, granted by keywords and foe attacks. Names are placeholders
## for Ryan's vocabulary; ids are what the engine keys on.
## A status may name how a second grant of it lands, "stacking" (Ryan, 17 October: renewal
## without stacking must be supported, "a pretty common thing for a powerful or non-number-
## related buff to do"): "add", the default, stacks it, a timed grant keeping its own end;
## "renew" keeps one grant, its end the later and its count the larger, so on an untimed
## one-stack status (Shocked, Guarded) a second grant changes nothing (Ryan, 17 October:
## never stacking and renewing are one state, parted only by a timer).
## A status may be a "timer" (Ryan, 22 November: "could we just switch them to Stacks and use
## that as the timer?"): its stacks are the turns or rounds it has left, counted down on its clock
## (its "decay"), never its strength, so an effect it carries counts once whatever its stacks
## (weight); its "stacks" is the count a plain grant lays (Exposed 2), any count working, and a
## second grant renews to the larger count. Its chip says its count at one too (is_counted).
## A status may be "single": one stack whoever grants it and however deep the grant, so no
## passive that deepens a stack counts it past one (the Barrier, Ryan, 10 November: "Barrier
## probably shouldn't be stackable. The stingray stacks it due to its passive": its Exothermic
## Suite had it read x2 at five heat, though it only ever took one blow).
## Every status names its clock ("decay": status_decay), and every grant of it runs on that clock
## unless the caller says otherwise (stack's DECAY_OWN); since 30 November, before which call sites
## named a clock each and three entries (the Mine, the Paradox, Guarded) named none while the engine
## never faded them. Its "tags" say what it is to its unit (buff, ability, store; a
## debuff when it says none: status_kind), what a machine's cleanse clears (cleansable), and which
## lists it joins, each derived under the table and never kept by hand: `mark`, a mark the team lays
## on a Sprite (TEAM_MARKS); `grantable`, a buff a component may grant (MECH_STATUSES); `drill`, the
## Inertia Drill's forms (DRILL_STATUSES); `doom`, a foe's dooms (DOOMS).
const STATUS := {
	# Ablating on a foe (Ryan, 15 November: Ablate, his word, in Burn's place; "evokes eating
	# though armour to me"). A damage point a stack since 18 October (in the spirit of flattening
	# the numbers; 5 before), the stacks the Ablate keyword's own number.
	"ablating": {"id": "ablating", "decay": "tick",
		"tags": ["dot", "mark"], "effects": [{"trigger": "status", "effect": "tick_hp", "value": 1}]},
	# The Nemesis's Rage (Ryan, 23 November: "When the Nemesis starts its turn with heat at or over
	# max, it gains the unpurgable status Rage: Remove all debuffs on self. Immune to all debuffs.
	# The only component available is Knuckles of Fury"; "Rage ends when the Nemesis' heat reaches
	# zero, at which point it immediately reboots, regardless of how it got there"): its own
	# mechanic, an ability nothing strips, laid and lifted by the engine (Skirmish._rage_opens,
	# _rage_cooled) on a machine whose passive has a rage form (rage_piece). While it stands the
	# machine is immune to every cleansable status (immune_to) and its die rolls only among its rage
	# piece's entries (live_entries); what the piece gains in it is the piece's own rule (Face.during:
	# the Knuckles of Fury's "During Rage, gain Instant.").
	"rage": {"id": "rage", "decay": "none", "stacking": "renew", "single": true,
		"tags": ["ability"], "effects": [{"trigger": "static", "effect": "immune", "value": "debuffs"}]},
	# Ablating on a machine, the same rule on the other body (Ryan, 15 November: "hits shield
	# first, I think. Pretty deadly otherwise. Bypasses armour when damaging hull"; "Tick of ablate
	# ignores barrier yes"): a point a stack at the end of the player's turn, before the overheat,
	# so the player has a turn to cleanse what the foes laid; the shield first, then the hull past
	# armour; then a stack fades (Skirmish._ablate_mechs). It took the place of Burning as heat (13
	# October), which the reboot left with one answer where its row asked for two. Scorched is
	# the foes' tax on heat: every weapon and equipment aimed at a foe runs hotter until the
	# turn's end, when every stack goes, so it never piles up under several scorchers, and a hold,
	# a buff or a cool weapon plays round it.
	"ablating_mech": {"id": "ablating_mech", "decay": "turn",
		"tags": ["dot", CLEANSABLE], "effects": [{"trigger": "status", "effect": "tick_hp", "value": 1}]},
	"scorched": {"id": "scorched", "decay": "turn_all",
		"tags": [CLEANSABLE], "effects": [{"trigger": "on_attack", "effect": "add_heat", "value": 1}]},
	"suppressed": {"id": "suppressed", "stacking": "renew", "decay": "tick",
		"tags": ["mark"], "effects": [{"trigger": "status", "effect": "skip_action", "value": 1}]},
	# Numbed (Ryan, 2 November, in place of the ten per cent a stack of 10 October): a foe buff, the
	# rounds until one stun lands. A stun on a Numbed foe strips a stack and lands nothing; the foe
	# gains its stun resist in stacks as it recovers from a stun, after the round's decay, and a
	# stack goes at the end of each round (Skirmish._enemy_turn). A Purge strips it like any buff.
	"numbed": {"id": "numbed", "decay": "none",
		"tags": ["buff"], "effects": []},
	# The Baboon's Pocket Paradox as a meter (Ryan, 10 October): a status like any other, and
	# it never decays; at the machine's count the foe is Suppressed and the Paradox clears.
	# Its count is its own (Ryan, 27 November, his A: a payoff stays on its status, its number with
	# it; the standard's rule 24), where it was the Baboon's passive's value: at `count` stacks every
	# stack goes and it is Suppressed. The Baboon's Pocket Paradox lays the stacks (rule 37).
	"paradox": {"id": "paradox", "count": 5, "decay": "none",
		"laid_by": "paradox", "tags": ["mark"], "effects": []},
	# The funnel-web's acid (Ryan's go, 18 October; Vitriol his word): a share of the foe's
	# current hull a stack as its turn ends, past armour, after Ablating's flat tick, rounded down
	# and never the last hit point, then a stack fades (Ablating's shape, stacking add): it
	# opens on a boss, finishes no foe and so sets off no last act. Its passive lays it a stack
	# per hit on a foe showing no intent on it (lay_status on on_attack, when target_no_intent).
	"vitriol": {"id": "vitriol", "decay": "tick",
		"tags": ["dot", "mark"], "effects": [{"trigger": "status", "effect": "tick_hp_share", "value": 10}]},
	# The funnel-web's web (18 October): the mark its Web Bomb leaves, named for the piece since
	# 15 November (Ryan: "the debuff can be renamed \"web bomb.\""; the id is the engine's). The
	# skirmish bursts it as the round ends (Skirmish._burst_webs; at the end of the foe's own
	# action until 16 November): a Suppress on it and on the foe beside it, each for its next
	# turn, each for itself. One web on a foe, however often it is webbed.
	"webbed": {"id": "webbed", "stacking": "renew", "decay": "none",
		"tags": ["web", "mark"], "effects": []},
	# The machines' buffs (29 September): what buff equipment grants. Names are placeholders
	# for Ryan. Flat since 2 October (the damage scale: a tenth of a blow of 10 to 20 is nothing
	# to read). A damage point a stack since 18 October (Ryan: the count is the bonus, read at a
	# glance), and it halves as its carrier's turn ends, rounded down, whatever granted it
	# (a machine's at END TURN since 16 November, Ryan: "Empowered should decay at the end of
	# turn, clearly, not end of round"; at the round's end until then, where a stack gained in
	# the enemy's turn halved away before its machine could spend it): a
	# source feeding so many stacks a round settles near twice that, where a stack fading a
	# round climbed without limit ("stacking to the moon and fueling massive ramp strategies").
	# No machine keeps it: the Ammit's Tap held every stack for the battle until its rework (12
	# November), and that keep left the engine with it. Its battle-long part is its Essence, below,
	# and what they grant is this, halving like any.
	# One status on both sides (Ryan, 1 December: "Fold the Empowered"; the foes' own id, kindled,
	# folded into this one): a machine's hits read its on_attack add, a foe's blows its static
	# add_attack (foe_attack_bonus), as Sapped carries both for both sides. On a foe it is a rally's
	# (13 October), landing the moment the rally does on every foe on the field, its rallier too since
	# 15 November (Ryan, 26 October: "howl is more clear if it gives kindled for the next action,
	# which could be the turn its granted"): a foe acting after the rallier hits harder this turn,
	# and one that has acted carries half to the next, halving as the foes' turn ends as a
	# machine's does at its own turn's end (4 and 16 November); no move spends it and a Suppress
	# takes none of it. The intents read a rally on its way (Skirmish.incoming_rally), so no foe
	# strikes above the number it showed: a point a stack on every strike of its move, on the move's
	# own number (Foe.damage_of; 18 November), one damage formula for the whole game (Ryan, 26
	# October). Each grant is its rally's value; the stacks add.
	"overcharged": {"id": "overcharged", "decay": "half",
		"tags": ["buff", "grantable", "rally"], "effects": [{"trigger": "on_attack", "effect": "add_damage", "value": 1}, {"trigger": "static", "effect": "add_attack", "value": 1}]},
	# Armoured (Braced until 18 October; the engine id stays) is temporary armour (2 October):
	# flat off every blow, the same word and icon as the chassis stat, never a percentage, and
	# a point a stack since 18 October (Ryan: both sides say Armoured, and the count is the
	# armour). It lasts one turn from any source (Ryan, 12 October: a defensive buff that
	# lingered, a stack fading a round, would stack into a wall; armour is the dearest stat
	# there is), every stack going at once at its owner's turn: a machine's at the round's
	# end, a foe's at its next action. A foe's brace grants it too (Ryan, 16 October: a
	# keyword or an effect and the buff it creates share a name), its value its stacks.
	"braced": {"id": "braced", "decay": "round",
		"tags": ["buff", "grantable"], "effects": [{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 1}]},
	# Hardened Light, the Storm Petrel's shield armour (Ryan, 18 November: "no innate shield
	# armour. The Pulse grants one Hardened Light at tier 1. Hardened Light only decays when the
	# shield breaks, and has a cap of 3 stacks"; "The reboot breaks it yes. When it breaks, it loses
	# all of them"): a point off every blow a stack while its shield stands, every stack going when
	# the shield breaks, a reboot's drop among the breaks. The cap is the grant's (Skirmish._self_grants),
	# its machine's branches raising it. Shield armour, never armour: an Expose leaves it ("It's the
	# only tank not weak to Expose"); a Purge takes stacks as any buff's, a bar of its own the move
	# if that proves too threatening (his word of the same day).
	"hardened": {"id": "hardened", "decay": "break",
		"tags": ["buff"], "effects": [{"trigger": "static", "effect": "add_damage_taken", "value": -1, "when": "shield_up"}]},
	# Primed, the third primer since 15 November (Ryan's mark: "give it the same format as cryo
	# ... use a stack on firing"; "Primed - agreed, how many Ablate stacks does each Primed stack
	# apply? Just one, like supercooled?"; one): the primers below have its rule, and a foe's is
	# the same. Until then every blow left a stack of Ablating a
	# stack of Primed, for the round on a machine and for one move on a foe.
	"primed": {"id": "primed", "decay": "none", "spent_by": "weapon",
		"tags": ["buff", "grantable"], "effects": []},
	# Maximum Overdrive (Ryan, 7 December: "Injector buff: Maximum Overdrive. Let's still try per two";
	# his ask of 5 December, "another new buff that gives Ablate on next hit (since Primed isn't
	# actually that impactful, requiring multiple turns if the stack count was large)"): the Overdrive
	# Injector's grant in its Afterburner form. It waits for a weapon as the primers do, no clock
	# running it down, and that weapon's use lays every stack as Ablate on its target at Resolve, once
	# whatever its hits (Face.overdrive, effective_face), its machine losing them all with the use
	# (Skirmish._spend_with_weapon); equipment leaves it standing.
	"max_overdrive": {"id": "max_overdrive", "decay": "none", "spent_by": "weapon",
		"tags": ["buff", "grantable"], "effects": []},
	# A core whose parts stand takes nothing (the boss in parts, 15 October): the skirmish grants
	# and lifts it as its parts fall and grow back, so every number reads it, the die's too.
	"guarded": {"id": "guarded", "stacking": "renew", "decay": "none",
		"tags": ["ability", "guard"], "effects": [{"trigger": "static", "effect": "multiply_damage_taken", "value": 0}]},
	# Shocked (Ryan, 29 October): only a weapon's strike aimed at the foe reads it (aimed_only), so a
	# blow that merely reaches it, an area's, a Chain's arc or a spill, neither doubles nor spends it.
	"shocked": {"id": "shocked", "stacking": "renew", "decay": "none",
		"tags": ["shock", "conducts", "mark"], "effects": [{"trigger": "static", "effect": "multiply_damage_taken", "value": 2, "aimed_only": true}]},
	# Exposed (the Kestrel session, 20 and 21 October; built 21 October), the debuff: the foe
	# stands in Direct reach of every machine as if its column's front were empty, and its
	# armour counts for nothing, its own and any Armoured (Foe.armour_total), through the next
	# round, refreshed and never added. The formation's exposed back rank is reach only, and the
	# id is "exposure" since "exposed" names that formation word and the foes' default aim.
	# Pinned (the Hollow-point Harpoon's, Ryan, 11 November): a status of its own, holding the
	# foe's Brittle from its next halving and spent by it (16 November: "the next time it would
	# decay, it doesn't"; a status for the round until then), and gone as its turn ends where it
	# held nothing (19 November: "It should get spent when the next decay happens, or the end of
	# the target's turn where it has none"). HOLDERS names the holder of each status a piece may
	# hold, so a like one for Ablating is a row there and a status here.
	"pinned": {"id": "pinned", "stacking": "renew", "decay": "after_turn",
		"tags": ["pin", "mark"], "effects": [{"trigger": "static", "effect": "hold_status", "value": "brittled"}]},
	# Ablating's pin, Seared (Ryan, 11 November: "Might as well code it in since the Mastema will
	# want it as a fitted piece, if nothing else"; its name his, 15 November: "Rename 'Seared.'"):
	# its Ablating takes its points and loses no stack as its turn ends, and the pin goes there
	# either way, by the same rule as Pinned's. No piece lays it yet.
	"seared": {"id": "seared", "stacking": "renew", "decay": "after_turn",
		"tags": ["pin", "mark"], "effects": [{"trigger": "static", "effect": "hold_status", "value": "ablating"}]},
	"exposure": {"id": "exposure", "stacking": "renew", "decay": "turn_start", "timer": true, "stacks": 2,
		"tags": ["expose", "mark"], "effects": []},
	# Exposed on a machine (Ryan, 15 November, the vocabulary pass's fourth and fifth rounds;
	# built 16 November), from a foe's Expose: the armour half is the foe's rule whole, "all
	# armour of all kinds", its own, any Armoured and what a kit grants by a condition, read as
	# nothing through the stat itself, so armour gained while it stands is gained and does
	# nothing until the mark ends; the shield, and a reduction that is no armour, are untouched.
	# The second half is the skirmish's: as the next round opens every targeted intent turns on
	# the machine until the blows already drawn would wreck it (Skirmish._pick_mech_target). It
	# lands in the enemy's turn and stands through the round after, refreshed and never added;
	# an ally's Cleanse gives the armour back and leaves the intents where they turned.
	"exposure_mech": {"id": "exposure_mech", "stacking": "renew", "decay": "turn_start", "timer": true, "stacks": 2,
		"tags": ["expose", "cleansable"], "effects": [{"trigger": "static", "effect": "multiply_stat", "stat": "armour", "value": 0}]},
	# The Mine (the Lammergeier's Reverberant Payload, Ryan, 9 November: "the lammergeier basically
	# converts all hits to AoE hits, at the cost of a delay until Death"): a spend of its weapons and
	# equipment aimed at a foe leaves a Mine on it, flat damage and the spend's keywords, one Mine a
	# foe however many spends fed it ("the single big hit first ... the chip shows the damage instead
	# of the stacks, with the tooltip showing the riders"). Its stacks are its damage; its riders ride
	# in its one effect (Skirmish.mine_riders). When the foe falls, getting back up or splitting
	# included, the Mine blows on every foe round its slot (Skirmish._blow_mine). A mark the team
	# laid, so a Ward turns it away, a foe's cleanse takes it and the Paradox counts it.
	"mine": {"id": "mine", "decay": "none",
		"stacks_damage": true, "tags": ["mine", "mark"], "effects": []},   # its stacks are its damage, never a count (counts_once)
	# The Swift's second action spent (the Quick-turn Avionics Relay as Ryan settled it on 11
	# November: two things a round, a weapon and an equipment): its die has turned once this
	# round. A marker, never a chip: the die shows the turn it still has in its passive box.
	# The Swallowtail's (Ryan's go, 21 October; built that day). The Muster: a store of points,
	# every die's roll a point and a kill by its own guns more, a charge every so many (the
	# passive's muster rule), spent by its locked pieces' charged forms; never decays, and a
	# store is a resource, so no Purge touches it (Ryan, 21 October).
	# Phased (Ryan, 19 November: "Phased: Cannot be targeted, damaged, or affected in any way by
	# non-phased units"; 15 November: "all sources of Phased should say "at the end of this
	# round, grant Phased.""), on a machine or a foe: only a Phased unit reaches it, whichever
	# side it stands on, and it reaches everybody (reaches, the one question every path asks).
	# What it carries is its own and acts on it in full, its heat and its own entry's costs
	# among it. It carries no effect of its own: the skirmish reads the status. What a source
	# lays is the wait for it (phasing), on a unit that must stand through the round first
	# ("you have to survive the current round"); the skirmish lands it as the round ends
	# (Skirmish._land_phases).
	"muster": {"id": "muster", "decay": "none",
		"tags": ["store"], "effects": []},
	# Power (the Giant Sloth's; Ryan, 29 November: "every time its die rolls ... it gains Power
	# (resource). Enough power grants it a Charge. It can hold two Charges, represented by two
	# separate segments on its resource bar"): a store its passive fills, its numbers its own (the
	# standard's rule 24): the Power a Charge (`step`) and the most it holds (`cap`, two Charges),
	# his pick of 1 December on the sim's ballpark ("lets go with 2 a buff and 5 for a charge").
	# Its gun goes out as the form of the Charges it holds (Face.level_form), spending every one,
	# the Power toward the next kept (his reading of 30 November). A store, so no Purge touches it.
	"power": {"id": "power", "decay": "none", "step": 5, "cap": 10,
		"tags": ["store"], "effects": []},
	"phased": {"id": "phased", "stacking": "renew", "decay": "none",
		"tags": ["buff", "grantable"], "effects": []},
	"phasing": {"id": "phasing", "stacking": "renew", "single": true, "decay": "none", "lands_as": "phased",
		"tags": ["buff"], "effects": []},
	# Enforced (the White Rhino's Askari Enforcement Drone; Ryan, 14 December: "While the drone remains
	# attached, that Sprite gains Enforced"; "Enforced: Attacks Gain: Hit: -1 damage dealt", at 2 on his
	# "I'm ok with Enforced going to 2"): where its machine's Enforcer is attached, a status on a Sprite
	# whose source names that machine (Skirmish.drone_source), one a machine, never stacking under
	# another machine's. Its blows deal 2 less, an add before the multiplies as Sapped's are. The
	# Drone's own aura, an Ability and no debuff (his "it's an aura being applied by the drone ... It
	# could be tagged as ability?"), so no Ward turns it, no cleanse lifts it and no Paradox counts
	# it: the Drone skips a Warded Sprite as it picks (Skirmish._attach_drone), and it goes as the
	# Enforcer leaves (a round start's pick elsewhere, its Frame's wreck). A timer: under Peacekeeper II
	# (Ryan, 16 December: "it gains Enforced 2 instead ... Round end: Reduce Enforced by 1") its stacks
	# are its clock, so its 2 is 2 at any count (Effects.weight); the base kit's single stack never runs.
	"enforced": {"id": "enforced", "decay": "none", "stacking": "renew", "timer": true,
		"tags": ["ability"], "effects": [{"trigger": "static", "effect": "add_attack", "value": -2}]},
	# Swallowed (a foe's swallow, Floraison's, 30 October): out of the fight, which nothing
	# reaches, laid by a foe and timed by its move, ended early by its swallower's fall; out of
	# play too, so everything it carries pauses where a Phased machine's acts on it
	# (Skirmish.paused, 16 November).
	# The dooms a foe lays on a machine (Ryan, 29 November: "Both deaths knell and omen, to me,
	# sound like statuses that the boss would apply to a target"; "apply a debuff that ticks down at
	# the end of the target's turn. Two stacks, leaves you two turns to deal with it, maybe risking a
	# reboot, and on the end of turn 2 it strikes with an animation, then the enemies take their
	# turns"): a stack goes as its machine's turn ends, and the last one strikes it, a hit of the
	# doom's own number (`blow`, a status's numbers being its own), before the foes' turn
	# (Skirmish._doom_mechs). Its caster's fall leaves it standing: a status laid is its carrier's. A
	# Cleanse lifts it (the rules, Knell and Omen: "a Cleanse lifts it"), so a Rage turns it too.
	"knell": {"id": "knell", "decay": "none", "blow": 18,
		"tags": ["debuff", CLEANSABLE, "doom"], "effects": []},
	"omen": {"id": "omen", "decay": "none", "blow": 12,
		"tags": ["debuff", CLEANSABLE, "doom"], "effects": []},
	# The Pilgrim's walk (Ryan, 29 November: "Tonberry I think is more of a countdown to UNLOCK it's
	# stab move. After which it can stab as much as it wants"): a foe with a move locked behind it
	# (`unlocks_after` on the move) carries its count from the fight's start, a stack going at the
	# Resolve of each move it makes, so a stun holds it; at none the move unlocks and is the only
	# move it makes after (Skirmish.legal_actions).
	"approach": {"id": "approach", "decay": "none", "counted": true,
		"tags": ["ability"], "effects": []},
	"swallowed": {"id": "swallowed", "stacking": "renew", "decay": "round_end", "timer": true,
		"tags": ["debuff"], "effects": []},
	# The swallow on its way (Ryan, 22 November: "Round end, swallow it?"): the machine stays in
	# the fight, hittable, until the round ends, then gains Swallowed at this status's stacks
	# (Skirmish._land_swallows), after that round's own count. Its source is its swallower's.
	# A wait names what it lands as (`lands_as`, Phasing's Phased too), the one place its landing
	# and the round preview's chip read it (landing_of).
	"swallowing": {"id": "swallowing", "name": "Swallowing", "stacking": "renew", "decay": "none", "counted": true, "lands_as": "swallowed",
		"tags": ["debuff"], "effects": []},
	# The primers (Ryan, 2 November; Primed, above, the third since 15 November): a stack a weapon
	# fired, each lending its rider to that fire as a keyword (effective_face), landing after the
	# blows as the keyword does. A use spends them (`spent_by`), so a grant lasts until its
	# stacks are fired, across rounds, and a buff grants one stacks and no rounds.
	"charged": {"id": "charged", "decay": "none", "spent_by": "weapon",
		"tags": ["buff", "grantable"], "effects": []},
	"supercooled": {"id": "supercooled", "decay": "none", "spent_by": "weapon",
		"tags": ["buff", "grantable"], "effects": []},
	# What a foe's defend, buff and debuff actions leave (30 September), besides the Armoured of
	# its brace (above): Empowered from a rally, the one status both sides carry (overcharged,
	# above); Risen is a charge spent by a death.
	# Enraged (3 November, the Goblin Nob's): a stack for every Buff or Debuff any Frame uses, equipment
	# by the kit words and never the Integrated shield and vent kinds (Ryan, 1 December: "officialize
	# it as equipment"), while the foe stands and rages (Foe.rage, its own from the fight's start
	# since 8 November), a point of attack a stack for the rest of the fight, never spent by a
	# move, so the chip climbs as the player plays safe; a Purge lowers the stacks, a buff's, and
	# the rage goes on, the Nob's ability (its chip on a solid tile, never purged: 8 November).
	"enraged": {"id": "enraged", "decay": "none",
		"tags": ["buff", "rally"], "effects": [{"trigger": "static", "effect": "add_attack", "value": 1}]},
	# Golden (4 November, Ryan's read of Rajang: the golden rage "is a mode, not an attack ... a
	# cycle that forces the player into a cycle of attack and defense, broken by a bold player
	# with great timing"): a timed grant, its blows harder and a point of plate for the rounds its
	# move says; a quarter of its HP lost since it went gold, or a Suppress, breaks it and it
	# staggers (Skirmish._break_golden, _stagger). An ability, never a buff (Ryan, 8 November:
	# "Golden rage should be an ability chip too"), so no Purge strips it. Its add is the move's
	# numbers its own, whatever move laid it (Ryan, 23 November); one rage at a time (renew), the next once it is calm. A timer (22
	# November): its stacks are the turns it has left, a stack going as its turn ends (a foe's
	# tick), laid as the turn it went gold ends, after that turn's tick (Skirmish._foe_turn_ends).
	"golden": {"id": "golden", "stacking": "renew", "timer": true, "decay": "tick",
		"tags": ["ability"], "effects": [{"trigger": "static", "effect": "add_attack", "value": 2}, {"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 1}]},
	"risen": {"id": "risen", "stacking": "renew", "decay": "none",
		"tags": ["buff", "revive"], "effects": []},
	# Appropriated (Gilgamesh's; Ryan's mark of 15 November on the steal: "It grants Jammed on the
	# target, and Gilgamesh gains Appropriated with the value"): what a foe took off a machine,
	# the number its borrowed swing lands, a point a stack, and the swing spends it (a move whose
	# `power` names it: Foe.power_status). His Ability, a count on his own chip (Ryan, 16
	# November, of the purgeable buff a session had read from "gains Appropriated": "I think
	# Appropriated is a balance read. Maybe make it his ability, a number that fluctuates
	# depending on what he's currently holding"), so no Purge reaches it.
	# One hold at a time: what it takes next replaces what it held. The steal's own field on the
	# foe until 16 November.
	# Aloft (the Roc's climb; Ryan, 16 November: "the stoop can make it untargetable, yes. I don't
	# think I'd call it phased though, it should still take damage from its riders, unlike phased.
	# So it's different, should be a different buff, could be unique to the Roc for now if nothing
	# else has that shape"): worn while the Rocs' Stoop gathered, and granted by nothing since the
	# wind-ups went (29 November; its term planned). No die may be dropped on it and nothing a
	# spend lands with no aim reaches it (17 November: "the roc doesn't get splashed while
	# aloft"); what it carries still wears at it (Skirmish.out_of_reach). The name is a working
	# one, his to change.
	"aloft": {"id": "aloft", "decay": "none", "stacking": "renew",
		"tags": ["buff"], "effects": []},
	"appropriated": {"id": "appropriated", "decay": "none", "stacking": "renew", "counted": true,
		"tags": ["ability"], "effects": []},
	# The Honey Badger's hopper (Ryan, 11 October; its Ore since 20 November): the Ore every foe
	# its weapons damage puts in, which the Bullion Fragmenter empties for a strike an Ore. A store
	# on the machine with no effect of its own (the weapon that empties it reads it, and what the
	# Ore is worth is the Ore chip's armour, _plate); it lasts the skirmish, never decays, and
	# nothing cleanses it.
	"hopper": {"id": "hopper", "decay": "none",
		"tags": ["store"], "effects": []},
	# What the Ore is worth (Ryan, 20 November: "represented as an Ore ability chip"): armour, a
	# point a stack, an Ability no Purge touches, its stacks set from the Ore held (_plate).
	"ore_plate": {"id": "ore_plate", "decay": "none", "counted": true,
		"tags": ["ability"], "effects": [{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 1}]},
	# The Polar Bear's seal (Ryan's go, 20 October; the form-changing tank of his 15 October
	# framework): a shield it spends on itself seals it, a vent or a weapon opens it.
	# One chip while sealed, renewing, never stacking (Ryan: the granted armour is tied to the
	# mode), its numbers its own, whatever passive lets a machine seal (Ryan, 23 November:
	# "Polar bear should go on the status not the passive"): its armour, and `seal_heat`, what it
	# runs hotter at the end of each turn (Skirmish). Its own cooling stops; an ally's vent still
	# cools it (Ryan, 20 October: allowed).
	# The Clydesdale's batteries (Ryan, 11 November: "One half at a time ... The active half should
	# persist between skirmishes"): its die folds in two, its Carriages (the engine's batteries),
	# one active and one stowed. This ability is always on the machine, its count the Carriage
	# active, 1 for Alpha and 2 for Bravo (Ryan, 2 December: "The ability should always be present,
	# showing which of the sets is active"), its chip wearing A or B (Terms.STACK_GLYPHS). Held for
	# the battle (fold_die), never a buff, so nothing purges it; the model holds the form of the same
	# name, Bravo raised, at 2 (form_at).
	"changed_over": {"id": "changed_over", "decay": "none", "stacking": "renew", "form_at": 2,
		"tags": ["ability", "form"], "effects": []},
	"sealed": {"id": "sealed", "decay": "none", "stacking": "renew", "seal_heat": 3,
		"tags": ["ability", "form"], "effects": [{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 3}]},
	# The Mole's burrow (Ryan, 16 November: "Instead of Reboot, it Burrows. While burrowed, it gains
	# a unpurgable buff called 'Burrowed' that grants 1 Armour ... and all its die faces change to
	# its locked piece, the Inertia Drill, and it remains burrowed until it uses it"; his kit of the
	# same day): an ability by his rule of 8 November (an unpurgeable buff is labelled an Ability,
	# so no Purge takes it), its armour 1, held from the burrow's own turn (24 November: "Burrow
	# does not bank. But it does gain the 1 Armour"). Its die rolls the Drill alone while it holds
	# (live_entries), and the model holds the form of the same name. Each turn under opens with its
	# flat shield, cooling and Momentum (his of 24 November: "50% shield regen, 50% cooling, and 50%
	# Momentum generation", "50% of the final numbers, but represented as flat numbers"), the
	# status's own numbers and never the passive's that grants it (Ryan, 24 November: "Move the
	# effects on the mole's passive to the status chip"). It goes as the Drill is fired.
	"burrowed": {"id": "burrowed", "decay": "none", "stacking": "renew",
		"shield": 3, "cool": 6, "momentum": 5,
		"tags": ["ability", "form"], "effects": [{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 1}]},
	# The Mole's Momentum (Ryan, 24 November: "Momentum is a Resource. It goes to 10 (subject to
	# tuning)"): a store, its cap its own (store_cap, a burrower's), so nothing purges it. Each turn
	# under adds the rule's share; every use that hits a foe its drill is in adds 1; the drill in a
	# foe drains it as that foe's turn starts, and comes home when it runs out. A burrow that takes
	# the drill home leaves it where it ended up.
	"momentum": {"id": "momentum", "decay": "none", "cap": 10,
		"tags": ["store"], "effects": []},
	# The Drill in its foe (Ryan, 16 November: "Consumes all Conserved Momentum and grants a stack
	# of Applied Momentum for each one. Applied Momentum decays 1 at the start of the target's
	# turn"; his set the same day, "Base: Flat 2 damage blow a turn"): a mark the team lays, so a
	# Ward turns it away and a foe's cleanse takes it, as with the Mine, and a felled foe takes it
	# with it. As the foes' turn starts, before their side's opening, it strikes its foe with a
	# plain blow (Skirmish._drill_ticks: the foe's Brittle adds and its armour and its Barrier take
	# it, no Shock read) and lays what its machine's branch adds, then a stack goes. Its modifier
	# carries the tick its machine had as it drilled (momentum_of), so the tick needs no machine.
	# The Sonic Needle (the echidna's, Ryan, 20 November: "Sonic Needle - Conducts Chain. On 3 stacks,
	# the Echidna fires Chain 2, then consume all stacks on this foe"): laid a stack a strike of its
	# machine's and a stack a blow the foe lands on it (Skirmish._lay_needles), a conductor of Chain
	# while it stands (tagged conducts, as Shocked is), and at its rule's count the bolt
	# (Skirmish._needle_bolt). Its text and, with the Spiker's sap, Sapped's two effects come from
	# the rule that lays it (needle_spec); it lasts until a bolt spends it.
	# Its count and its bolt's Chain are its own (27 November, his A), where they were the Echidna's
	# passive's: at `at` stacks the Echidna fires Chain `chain` (the bolt the Echidna's, 27 November).
	"sonic_needle": {"id": "sonic_needle", "decay": "none", "at": 3, "chain": 2,
		"laid_by": "needles", "tags": ["conducts", "mark"], "effects": []},   # laid_by: the passive effect whose machine it is (a Volatile Gas becomes one only while that machine is in the fight)
	# The drill in its foe, and its branches' forms (Ryan, 24 November): a mark that never stacks,
	# laid as the Inertia Drill resolves. As its foe's turn starts it lays its `tick`'s statuses
	# (Brittle and the Pinned that holds it; the Glacial Mole's Cryo and Frozen, the Magma Mole's
	# Ablate and the Seared that holds it), lands its plain blow, then drains its Mole's Momentum,
	# and at none it goes and the drill comes home (Skirmish._drill_ticks). Every use that hits its
	# foe gives its Mole a Momentum ("Resolve: The Mole gains 1 Momentum", area hits included:
	# Skirmish._drilled_hits). Each status's numbers are its own.
	"applied_momentum": {"id": "applied_momentum", "decay": "none", "stacking": "renew",
		"tags": ["mark", "drill"], "effects": [], "tick": {"blow": 1, "drain": 5, "lays": {"brittled": 1, "pinned": 1}}},
	"frozen_momentum": {"id": "frozen_momentum", "decay": "none", "stacking": "renew",
		"tags": ["mark", "drill"], "effects": [], "tick": {"blow": 1, "drain": 5, "lays": {"brittled": 2, "cryoed": 1, "pinned": 1, "frozen": 1}}},
	"heated_momentum": {"id": "heated_momentum", "decay": "none", "stacking": "renew",
		"tags": ["mark", "drill"], "effects": [], "tick": {"blow": 0, "drain": 5, "lays": {"brittled": 1, "ablating": 2, "pinned": 1, "seared": 1}}},
	# Frozen (the Glacial Mole's, Ryan, 24 November: "When any amount of Cryo would be consumed,
	# consume 1 Numbed instead, if any, then remove Frozen"; "It gets the cooling. It is preserved
	# regardless of numbed existing"): the next Cryo cash on its foe cools its hitter as ever and
	# leaves the Cryo, a Numbed spent if it has one, and Frozen goes.
	"frozen": {"id": "frozen", "decay": "none", "stacking": "renew",
		"tags": ["mark"], "effects": []},
	# The drill out of its bore (Ryan, 18 November: "Does the drill stay out after firing, and
	# return only on burrow?"; 16 November, "It returns to the Mole when it burrows"): held from
	# the Drill's spend to the next burrow, its foe felled or not; the model holds the form of the
	# same name, the bore empty.
	"drill_out": {"id": "drill_out", "decay": "none", "stacking": "renew",
		"tags": ["ability", "form"], "effects": []},
	# Cryo (Ryan, 20 October: the Polar Bear's Cryo Flinger, the debuff called Cryo too, marked
	# for reuse as the healthier way to cool an ally): a foe mark that pays in cooling. Any
	# machine's hit on it with a weapon spends every stack and cools the hitter so much a stack,
	# the cool_hitter number here (Skirmish.cryo_cool; a field since the stock pass's engine, 22
	# October). It never fades on its own: the canister sticks.
	"cryoed": {"id": "cryoed", "decay": "none",
		"tags": ["mark"], "effects": [{"trigger": "status", "effect": "cool_hitter", "value": 1}]},
	# Aftershock (the Giant Sloth's lights; Ryan, 30 November: "Aftershock (Debuff): / When Hit: Take
	# another hit equal to 2 damage per stack of Aftershock. / Turn End: Remove Aftershock", its event
	# his of the same day: "hit by weapon works, i want it to synergize with other hit effects"): every
	# hit a weapon lands on its carrier brings another, its value a stack, a hit no use makes
	# (Skirmish._aftershock: the Sprite's Brittle, a Barrier and its Armour meet it, and nothing a
	# weapon's hit sets off), every stack gone as its carrier's next turn ends (Sapped's clock).
	"aftershocked": {"id": "aftershocked", "decay": "after_turn",
		"tags": ["mark"], "effects": [{"trigger": "status", "effect": "aftershock", "value": 2}]},
	# Corrupted (the foes' Corrupt, 25 September): the definition each entry's own status is built
	# from (corrupt_entry, one an entry), and the bite a stack takes from its owner each time the
	# entry is spent, shield first (Skirmish.corrupt_bite; a field since the stock pass's engine,
	# 22 October). Cleansable.
	"corrupted": {"id": "corrupted", "decay": "none",
		"tags": [CLEANSABLE], "effects": [{"trigger": "status", "effect": "corrupt_bite", "value": 3}]},
	# Sapped (Ryan, 11 November: "Deals 1 less damage per stack with attacks"; "Weaken can apply to
	# both sides"; "Weaken can change till after it's next turn then, instead of round end. Let's
	# use Sapped"): a machine's attacks through its pipeline's add (never below nothing), a foe's
	# blow through its attack's; every stack goes after its owner's next turn (after_turn): a
	# foe's at the end of its next action, a machine's at the end of the player's turn.
	# Juggernaut (the Wild Boar's ability, Ryan, 3 December: "While the Boar has Barrier or Armoured, it
	# has Juggernaut"; "Juggernaut (ability): Weapons gain: Ignores Armour"): never laid, held while
	# its machine carries a Barrier or Armoured beside a passive that names it (juggernaut_form), so it
	# is read live (juggernaut) and its rule takes part whenever it holds (_taking_part). An ability:
	# no Purge touches it, though one that takes the Barrier or the Armoured ends it.
	"juggernaut": {"id": "juggernaut", "decay": "none", "stacking": "renew", "single": true,
		"tags": ["ability"], "effects": [{"trigger": "static", "effect": "ignore_armour", "value": 1, "weapon_only": true}]},
	# Volatile Gas (the Cottonmouth's Volatile Gas Canister, Ryan, 27 November: "Round End: Transform
	# into another random debuff"): each stack turns into a stack of a debuff drawn from `becomes`, the
	# team's, each as likely, as the round ends (Skirmish._transform_gas, which holds the conditions:
	# his "if a non stacked debuff exists on a unit already (like shock), don't choose that one.
	# Otherwise, everything is fair game and stacks", and "it's fair to include conditional statuses
	# if the condition is met"). Never decays of itself; a team mark, so a Ward turns it away and a
	# Sprite's cleanse lifts it.
	"gassed": {"id": "gassed", "decay": "none",
		"becomes": ["ablating", "brittled", "cryoed", "sapped", "shocked", "exposure", "suppressed", "vitriol", "pinned", "seared", "sonic_needle", "paradox"],
		"tags": ["mark"], "effects": []},
	"sapped": {"id": "sapped", "decay": "after_turn",
		"tags": ["sap", CLEANSABLE, "mark"], "effects": [{"trigger": "on_attack", "effect": "add_damage", "value": -1}, {"trigger": "static", "effect": "add_attack", "value": -1}]},
	# Brittle, one state on either body (Ryan, 15 November: "Crushed and flak - agreed, brittle";
	# his mark on the crush: "We could consider making this one symmetrical and folding it into
	# Flak as well, changing the name so it works on both sides"): a point more on every blow its
	# carrier takes a stack, halving at the end of each round, rounded down. Flak on a foe until
	# then (Ryan's go, 19 October; built 21 October: Wainwright & Sutler's on-hit) and Crushed on
	# a machine (4 November, the World Eater's pin: Monster Hunter's Defense Down by archetype,
	# Ryan: "something we don't have"), which stood whole through the next round.
	# On a foe ("brittled"), laid by the Brittle keyword's number: every blow of a weapon the foe takes deals a point more a stack, a
	# strike of 0 included (Ryan, 25 October: "Flak and overcharge exist in part to get past
	# armour"), an add before the multiplies (a Shocked foe takes a strike aimed at it plus Brittle, doubled) and
	# before its armour comes off (the bible's armour row); equipment's blow stays nothing
	# (damage_taken). The stacks halve at the end of each round, rounded down (Empowered's
	# clock: Skirmish.end_round halves a foe's), so a piece feeding three a round settles near
	# six and a boss never ramps. The clock is this entry's decay, read where Brittle is laid, by
	# the bot and by the hold (stacks_next_round), so the stock pass's loop can read a stack a
	# round against it (Ryan's question, 22 October).
	"brittled": {"id": "brittled", "decay": "half",
		"tags": ["brittle", "mark"], "effects": [{"trigger": "static", "effect": "add_damage_taken", "value": 1}]},
	# On a machine ("brittled_mech"), laid by a foe's Brittle rider, its number a blow: the same
	# point a stack on every blow it takes, the shield taking the extra first as it takes any
	# blow, and the same clock, a machine's halving statuses going with its Empowered as the
	# round ends (tick). So it stands whole for the foes still to strike this turn and half for
	# the next: a Brittle 1 is the pack's this turn and gone by the next. An ally's Cleanse
	# lifts it; a Ward turns the rider away as it turns any.
	"brittled_mech": {"id": "brittled_mech", "decay": "half",
		"tags": [CLEANSABLE], "effects": [{"trigger": "static", "effect": "add_damage_taken", "value": 1}]},
	# The Cassowary's Spun Up (Ryan's go, 19 October; built 21 October; +1 a stack since 26 November:
	# "Spun up needs to go to 1 at base"): the Negentropy Spinner's buff, its number a stack on the
	# next weapon the machine spends, stacking, carried between turns until then (`spent_by`: the
	# skirmish lifts every stack after a weapon's spend, equipment leaving them, since it only adds
	# damage: Ryan, 26 October; a buff grants it with no rounds).
	# Caustic Coating (the Cottonmouth's Stalker I, Ryan, 28 November: "Weapons Gain: Hit: Ignore 1 armour
	# per stack. Then, if no armour remains, +2 damage"): a buff its machine gains as a weapon's use
	# switches the drum's shape, lasting the skirmish (his: "Caustic Coating lasts the skirmish because no
	# duration is defined"), a Purge taking stacks as from any buff. Its pierce is a point a stack on
	# every hit of its weapons, an area's included; its bonus once (Face.pierces, Face.bare_bonus).
	"caustic_coating": {"id": "caustic_coating", "decay": "none",
		"tags": ["buff"], "effects": [{"trigger": "static", "effect": "pierce_armour", "value": 1, "weapon_only": true}, {"trigger": "static", "effect": "bare_bonus", "value": 2, "weapon_only": true}]},
	# Ricochet (the Skua's, Ryan, 12 November: "After firing a weapon, it hits the primary target 1
	# more time per stack, dealing 1 damage each time and applying all effects other than area
	# keywords"; 11 November: "Lose half stacks of Ricochet on any hull damage"): a buff that lasts
	# the fight (`lasts`: a buff component grants it stacks and no rounds), read by the hit
	# (Skirmish._hit) and halved, rounded down, whenever its machine's hull is damaged
	# (`halves_on`, Skirmish._hull_damaged).
	"ricochet": {"id": "ricochet", "decay": "none", "lasts": "fight", "halves_on": "hull_damage",
		"tags": ["buff", "grantable"], "effects": []},
	# The Cassowary's Spun Up (Ryan, 18 December: "I'm applying Spun Up's name to the old recoil meter,
	# and removing Spun Up as it was. So it only consumes at 6, and only for the double"): a store every
	# roll of its die fills a stack (its Syntropy Cylinder's Roll line, on_rolled), up to the most its
	# passive's double names, and a weapon committed while it is full empties it whole to double its
	# base damage (commit_double, read by Skirmish._commit). It lasts the skirmish, never decays and
	# nothing cleanses it; the screen draws it as a bar of its cap's cells, glowing and pulsing whole
	# while full.
	"spun_up": {"id": "spun_up", "decay": "none", "glows_full": true,
		"tags": ["store"], "effects": []},
	# The block as a buff (Ryan, 14 October, the honest shield's upside; built 21 October), one
	# machine at a time. A Barrier is Shocked's mirror on the machines' side: the next blow a
	# foe lands on it deals nothing, its riders landing, and a blow of
	# nothing leaves it standing (Skirmish._damage_mech spends it). A Ward turns away every rider
	# a foe's blows lay on it that round; the
	# damage lands. Neither stacks, and both go as their carrier's next turn starts (16 November,
	# his four places; a machine's at the round's end and a foe's at END TURN until then, neither
	# a blow apart). A foe's (28 October), from its own specials, is the
	# same status: its Barrier pops on a weapon's blow alone, and its Ward turns the team's marks (TEAM_MARKS, turns_mark), and a stun and a Purge (2 November).
	"barrier": {"id": "barrier", "stacking": "renew", "single": true, "decay": "round",
		"tags": ["buff", "grantable"], "effects": []},
	# Regenerating (28 October; one clock on both sides since 15 November, Ryan's mark: "These
	# are structured as 'Regen 1 per stack' and I'd give all sources either a fixed duration, say
	# 2 or 3 turns, or have it decay one stack at a time"; "Regenerating - agreed"): a point a
	# stack as its unit's turn comes round, then a stack fades, Ablating's clock turned round, so
	# Regenerating 3 gives 3, 2 and 1 and grants add their stacks. A foe's is hit points as its
	# turn ends, after its Ablating and Vitriol have ticked, so an Ablate is a race and never a
	# wall (regrowth() below; the Marsh's by lean). A machine's is shield as its turn ends, after
	# its Ablating the same (regenerating_mech; built 30 October for the Storm Petrel's lock, which
	# no longer grants it, and kept on Ryan's word of 17 November with no piece granting it yet:
	# "put machine regeneration back, that will literally be added in this session probably").
	# Until 15 November a foe's was its value at each of three actions. A buff a Purge lowers, on
	# either side.
	"regenerating": {"id": "regenerating", "decay": "tick",
		"tags": ["buff"], "effects": [{"trigger": "status", "effect": "regrow", "value": 1}]},
	# Coolant (the commander's team cooling: Ryan's list of 3 December, "Team wide passive cooling for a
	# couple rounds", and his word of 4 December, "The team Regen and cooling are worth testing, I think.
	# The numbers would need to be tight"): a machine's Regenerating in Heat, a point of Heat lost a stack as its turn ends, after
	# its Ablating and its Regenerating and before the overheat burns, then a stack fades (Skirmish
	# _ablate_mechs), so Coolant 2 takes 2 and then 1. A sealed machine's stops, as its cooling does
	# (the Polar Bear's Lockdown), its stack fading all the same. A buff a Purge lowers. The name is a
	# working one, his to change.
	"coolant": {"id": "coolant", "decay": "turn",
		"tags": ["buff"], "effects": [{"trigger": "status", "effect": "cool_tick", "value": 1}]},
	"ward": {"id": "ward", "stacking": "renew", "decay": "round",
		"tags": ["buff", "grantable"], "effects": []},
	# The Ammit's Essence (Ryan, 12 November, its rework: "Kills grant one Soul"; "Souls granted by
	# any kill"; "The souls last the battle"; "I wasn't going to cap it, as part of the fantasy"):
	# a count its passive banks, one for every foe that falls in its fight, kept from fight to
	# fight through the battle (its `scope`) with no cap. Uncapped, it is no store (a store is a
	# capped resource with a bar): it is the machine's Ability, a chip with its count (`counted`:
	# the chip says it at one too), so no Purge or Cleanse touches it.
	# Its flares read it (stack_status's `per_stack` and `stack_step`) and its Quintessence Tap spends it
	# (Face.spends).
	# Essence is its name since 15 November (Ryan: "Rename souls to Essence"; Souls until then).
	"essence": {"id": "essence", "decay": "none", "scope": "battle", "counted": true, "step": 5,
		"tags": ["ability"], "effects": []},
	# The Quintessence Tap's hold (Ryan, 12 November: "No Empowered decays this round. And I mean
	# none, not ally or enemy"), a buff on the machine that spent it since 15 November ("This is
	# not pinned empowered, this is an Ammit specific buff. I would give it to the Ammit only, even
	# though it affects the whole battlefield"; "the no-decay state which is represented as a buff
	# on the Ammit called Essence Flare"): while a live machine carries it as the round's statuses
	# run down, no unit's Empowered halves, either side's, what stood and what came later in the
	# round alike (Skirmish.field_holds). A buff like any: a Purge takes it, and the hold with it.
	# Pinned Empowered, a chip on every unit holding Empowered and a rule of the round's, was its
	# form from 12 to 15 November.
	"essence_flare": {"id": "essence_flare", "stacking": "renew", "single": true, "decay": "none",
		"tags": ["buff"], "effects": [{"trigger": "static", "effect": "hold_all", "value": "overcharged"}]},
	# The Macaque's offhand (Ryan, 19 November: "Only its offhand swaps"; "It cycles after a
	# spend"; "remove the manual weapon cycle"): the form its offhand holds, the machine's own Ability,
	# named by no term since 2 December (the passive's text names each form, a tap on a form's name
	# its tip; the die shows the form on each weapon). The fight opens on its passive's first form,
	# the form rides the machine's weapons alone, and every weapon used turns it to the next (2
	# December: "weapon only", so a debuff keeps the form up; Skirmish._turn_offhand). A form is
	# content's, an `offhand` effect on the passive with its name, its line and its riders
	# (hold_form): this entry is the shape every held form takes.
	"offhand": {"id": "offhand", "decay": "none", "stacking": "renew",
		"tags": ["ability", "form"], "effects": []},
	# The Aile Booster's buffs (Ryan, 19 November: "Rapid. Next weapon strike gains Indirect reach";
	# "Next weapon strike -> Next weapon fired. Applies to the whole spend"; "Booster's buff is the
	# booster's name, as per the other one-off buffs caused by locked pieces. 'Aile Boost,' 'Aile
	# Blitz,' 'Aile Assault.'"): the piece's and its two branches' (the Blitzer's and the
	# Assaulter's, each granted in the Boost's place: buff_status), each waiting on the next weapon
	# its machine fires and lifted by it, equipment leaving it standing (spent_by: weapon).
	# That weapon reaches as Indirect for every strike of its spend; the Blitz's blows ignore armour
	# too. The Assaulter's Empowered is its piece's own grant beside the buff (self_status).
	"aile_boost": {"id": "aile_boost", "decay": "none", "spent_by": "weapon", "single": true, "stacking": "renew",
		"tags": ["buff", "grantable"], "effects": [{"trigger": "static", "effect": "set_reach", "value": "indirect", "when": "weapon"}]},
	"aile_blitz": {"id": "aile_blitz", "decay": "none", "spent_by": "weapon", "single": true, "stacking": "renew",
		"tags": ["buff", "grantable"], "effects": [{"trigger": "static", "effect": "set_reach", "value": "indirect", "when": "weapon"}, {"trigger": "static", "effect": "ignore_armour", "value": 1}]},
	"aile_assault": {"id": "aile_assault", "decay": "none", "spent_by": "weapon", "single": true, "stacking": "renew",
		"tags": ["buff", "grantable"], "effects": [{"trigger": "static", "effect": "set_reach", "value": "indirect", "when": "weapon"}]},
	# The Beam Buckler's guard and its return (Ryan, 19 November: "The first weapon fired next turn
	# gains bonus damage equal to half of all damage blocked by this machine this round (rounded
	# down)"; what is blocked, his answer the same day: what a Barrier and armour keep off a blow,
	# never what its shield soaks). Two statuses, two names, every count a stack (29 November:
	# "Everything should be a stack"; "Let's go with 'Buckler Up' and Parry"). Buckler Up, through
	# the round it is gained: each foe's blow on its machine gains it a stack of Parry a 2 damage its
	# Barrier and its armour keep off that blow, rounded down a blow (his, the same day: "the numbers
	# change was both meant as a slight nerf, and cleanup for gameplay clarity and expectations"),
	# and it goes as its machine's next turn starts. Parry, the stacks: every hit of the next weapon
	# its machine fires deals a point a stack more, that weapon lifting them, and they go as its
	# turn ends if none fires.
	"buckler_up": {"id": "buckler_up", "decay": "round", "single": true, "stacking": "renew",
		"tags": ["buff"], "effects": []},
	"parry": {"id": "parry", "decay": "after_turn", "spent_by": "weapon", "counted": true,
		"tags": ["buff"], "effects": [{"trigger": "on_attack", "effect": "add_damage", "value": 1, "when": "weapon"}]},
}


## A status's shown name: the vocabulary's, the one home of every name a screen or the log shows
## (Ryan, 1 December: the cleanup pass, so one rename in content moves every screen), a Frame's
## twin of a Sprite's status (`ablating_mech`, `brittled_mech`, `exposure_mech`) by its Sprite
## twin's entry; the engine's own where content names none (Swallowing), then `unknown`, then the id.
static func status_name(id: String, unknown = null) -> String:
	var voc: Dictionary = ContentDB.load_default().vocabulary
	var key := id if voc.has(id) else id.trim_suffix("_mech")
	if voc.has(key):
		return str(voc[key].get("name", id))
	if STATUS.has(id) and STATUS[id].has("name"):
		return str(STATUS[id]["name"])   # the engine's own (it called itself here until 2 December, a stack overflow the suite's error check could not catch)
	return id if unknown == null else str(unknown)
## Every status tagged `tag`, in the table's order: the lists below, each a membership the table
## itself names, so a new status joins one by its tag and never by a list edit.
static func _tagged(tag: String) -> Array:
	var out: Array = []
	for id in STATUS.keys():
		if (STATUS[id].get("tags", []) as Array).has(tag):
			out.append(id)
	return out


## The marks the team lays on a Sprite (`mark`): what a Ward turns away (turns_mark) and a Sprite's
## cleanse takes (clear_marks), the stun among them (Ryan, 26 November: "Change the cleanse to remove
## suppress"), what a piece may name as what it lays, consumes or reads on a Sprite (the validator),
## and what "a Sprite carrying any debuff" means (carries_status: never Numbed, never its own buffs).
static var TEAM_MARKS: Array = _tagged("mark")
## The statuses a buff component may grant (`grantable`): the machines' own (Armoured is a Sprite's
## too, from its brace), never one only a Sprite carries; the primers among them, Charged and
## Supercooled with Primed (a leftover of 7 November: the engine ran both and the validator
## refused a buff that granted them).
static var MECH_STATUSES: Array = _tagged("grantable")
## The drill's forms a burrower's Inertia Drill lays (`drill`: the Mole's and its branches'), each
## carrying its tick.
static var DRILL_STATUSES: Array = _tagged("drill")
## The dooms a foe lays on a machine (`doom`), each striking as its last stack goes (29 November).
static var DOOMS: Array = _tagged("doom")


## Is this id one of the engine's statuses: an id in STATUS, or a die entry's Corrupted or
## Disabled (corrupted_<n>, disabled_<n>, one an entry)? A status is a chip in the fight
## whatever its scope (Ryan, 16 October: the Ammit is Empowered, "so anything that
## interacts with overcharged needs it displayed"); a passive, a module's rule or a battle
## reward is none.
static func is_status(id: String) -> bool:
	if STATUS.has(id):
		return true
	for head in ["corrupted_", "disabled_"]:
		if id.begins_with(head) and id.substr(head.length()).is_valid_int():
			return true
	return false


## Empowered at a rally's own value: the status above with the move's value in place of the
## default, so the Howl's 5 is 5 and the chip says so.

## What a foe's gold adds to its blows: its live Golden grant's add, 0 while it is calm.
static func golden_value(f) -> int:
	for m in live(f):
		if m.id == "golden":
			for eff in m.effects:
				if str(eff.get("effect", "")) == "add_attack":
					return int(eff.get("value", 0))
	return 0


## What a unit regrows as its turn ends: a point for every stack of Regenerating it carries (the
## status's own number a stack), a foe's HP and a machine's shield, read before the tick that
## fades one.
static func regrowth(u) -> int:
	var n := 0
	for m in live(u):
		if m.id == "regenerating":
			for eff in m.effects:
				if str(eff.get("effect", "")) == "regrow":
					n += int(eff.get("value", 0)) * maxi(0, m.stacks)
	return n


## What a machine's Coolant takes off its Heat as its turn ends: a point for every stack (the
## status's own number a stack), read before the tick that fades one; nothing while it is sealed,
## its cooling stopped (the Polar Bear's Lockdown).
static func coolant(u) -> int:
	if is_sealed(u):
		return 0
	var n := 0
	for m in live(u):
		if m.id == "coolant":
			for eff in m.effects:
				if str(eff.get("effect", "")) == "cool_tick":
					n += int(eff.get("value", 0)) * maxi(0, m.stacks)
	return n


## What Regenerating at so many stacks regrows before it runs out, a point a stack and a stack
## fading a turn: the stacks and every count under them (3 gives 3, 2 and 1).
static func regen_total(stacks: int) -> int:
	var n := maxi(0, stacks)
	return n * (n + 1) / 2


## Does a Ward turn this away (the rules, Ward: "no mark the team lays lands on it (...), nor a
## stun, nor a Purge"; "On either side a Ward turns the whole thing and stands")? A foe under a
## Ward takes none of the team's marks (TEAM_MARKS, the stun among them), each asked here and nowhere
## else as it lands (Skirmish._lay, the one path every mark takes), and the bot asks it so too; a
## Purge lays no status and asks the Ward as it lands (Skirmish._purge_foe). `through_ward`: its
## source ignores Ward (Face.ignores_ward: none of its marks is turned). A mark id only ever lands on
## a foe, so a machine's Ward is never asked.
static func turns_mark(u, id: String, through_ward := false) -> bool:
	return not through_ward and TEAM_MARKS.has(id) and has(u, "ward")


## Phased's rule, the one question (Ryan, 19 November: "Phased: Cannot be targeted, damaged, or
## affected in any way by non-phased units"): can `by` reach `whom`, a machine's Unit or a foe
## each, on either side? Yes when `whom` is not Phased, when `by` is Phased too, or when they
## are one unit, which always reaches itself. An effect's source is the unit that lands it now,
## so what a status does is its carrier's (the readings he confirmed, 27 November): a Phased
## unit's own statuses reach it, and a Mine or a web on a foe reaches what that foe reaches.
## Nothing in a fight is without a unit as its source; asked with none, a Phased unit is out of
## its reach.
## Skirmish.reaches asks it of a machine in the fight; every list of whom a spend or a move
## lands on is read through it.
static func reaches(by, whom) -> bool:
	if whom == null:
		return false
	if by == whom:
		return true
	if has(whom, "phased") and not (by != null and has(by, "phased")):
		return false
	return true


## Phased's half of reaches alone: what the skirmish's screen draws a foe away by
## (Skirmish.drawn_away). One rule with reaches since the White Rhino's field left the game (14
## December), kept apart so the screen's question stays its own.
static func phase_reaches(by, whom) -> bool:
	if whom == null:
		return false
	if by == whom:
		return true
	return not (has(whom, "phased") and not (by != null and has(by, "phased")))


## Does this machine carry a Drone (the White Rhino's Askari Enforcement Drone, its passive's
## drone_attach: Ryan, 14 December, "Round start: The drone attaches to the Sprite with the highest
## damage intent this round")? The round's start attaches it (Skirmish._attach_drones), and the
## skirmish's screen flies an Enforcer for each one that does (EnforcerLayer).
static func flies_drone(u) -> bool:
	return drone_rule(u) != null


## The rule that carries a machine's drone (drone_attach: the White Rhino's Askari Enforcement Drone),
## or null: its name is what the drone's chips say (docked on its machine, deployed on its Sprite).
static func drone_rule(u) -> Modifier:
	if u == null:
		return null
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("effect", "")) == "drone_attach":
				return m
	return null


## Does this use Lure each Sprite it hits that carries Enforced (lure_enforced, on_attack: the White
## Rhino's Drone, Ryan, 14 December: "Weapons and Debuffs gain: Resolve: If any sprite hit has
## Enforced, Lure it")? A weapon's or a debuff's use, an area's every hit included; never a buff.
static func lures_enforced(u, face: Face, target = null) -> bool:
	if face == null or not face.is_attack():
		return false
	return any_of(u, "on_attack", "lure_enforced", face, target)


## Peacekeeper I (the White Rhino's, Ryan, 16 December: "Enforced gains: This Sprite is unaffected by
## Buffs from its allies"): does the Enforced this machine's Drone lays shut out every Buff another
## Sprite would lay on its carrier (Skirmish.buffs_reach)?
static func enforced_shuts_buffs(u) -> bool:
	return any_of(u, "static", "enforced_shuts_buffs")


## Peacekeeper II (the White Rhino's, Ryan, 16 December: "When the Enforcer attaches to a Sprite, it
## gains Enforced 2 instead. Enforced gains: Round end: Reduce Enforced by 1"): the stacks its Drone's
## Enforced lands at, re-upped each round start the Drone stays ("Yes it should re-up to 2 if it stays
## put"), running down a stack as each round ends and staying on a Sprite the Drone leaves until they
## run out ("The spirit of the change is to allow 2 Enforced targets at once"); 0 without the step,
## its Enforced then one stack that goes when the Drone leaves.
static func enforced_lingers(u) -> int:
	return maxi(0, int(first_of(u, "static", "enforced_lingers").get("value", 0)))


## Warden I (the White Rhino's, Ryan, 16 December: "When any Sprite changes its intended target to the
## White Rhino, the Rhino gains 1 Armoured"): the Armoured each such change gives this machine, 0
## without the step (Skirmish._drawn_onto).
static func drawn_armour(u) -> int:
	return maxi(0, int(first_of(u, "static", "drawn_armour").get("value", 0)))


## Warden II (the White Rhino's, Ryan, 16 December: "Weapons and Debuffs gain: Resolve: If any Sprite
## was Lured, this gains Rapid"): is a weapon's or a debuff's use of this machine's that turned a
## Sprite's intended target onto it Rapid (Skirmish._rapid_by_lure)? Lured means turned (his "Sure"
## of 16 December): a Lure on a Sprite already aimed at it, or one whose move holds no pick, turns none.
static func rapid_on_lure(u, face: Face) -> bool:
	if face == null or not face.is_attack():
		return false
	return any_of(u, "static", "rapid_on_lure")


## The armour one stack of Armoured adds (its add_stat): one, since 18 October.
static func braced_armour() -> int:
	for eff in STATUS["braced"]["effects"]:
		if str(eff.get("effect", "")) == "add_stat" and str(eff.get("stat", "")) == "armour":
			return int(eff.get("value", 0))
	return 0


## The stacks of Armoured a foe's brace of `value` armour grants (16 October): the value over a
## stack's armour, which is the value itself since a stack is a point (18 October).
static func brace_stacks(value: int) -> int:
	return int(maxi(0, value) / maxi(1, braced_armour()))


## The status that holds each status a piece may hold on its target (Face.holds).
const HOLDERS := {"brittled": "pinned", "ablating": "seared"}
## The buff a machine gains when it spends an entry that holds a status on every unit this round
## (Face.holds_all: the Quintessence Tap's hold on Empowered is Essence Flare), by the status the
## entry names. The buff's own effect is the hold (hold_all), so the rule lives on the buff.
const ROUND_HOLDERS := {"overcharged": "essence_flare"}
## target_status: the foe struck carries any mark the team lays (TEAM_MARKS; Numbed and its own buffs never count).
## target_no_intent (the funnel-web's Ambush, 18 October): the foe struck shows no intent on this
## machine, as the HUD draws its arrow (Foe.intent_on): aimed at another machine, Suppressed, or
## on a special that acts on nobody in particular; a gathering countdown and a blow at every
## machine count as aimed. Read at the spend before its own riders, each foe reached alone.
## attacker_status (the Prairie Dog's fight half, 21 October): the foe whose blow this machine
## is taking carries the status the effect's `status` names (any of the team's marks when it names
## none). Read by damage_taken alone, which is handed the striker; every other static query
## has no striker, so the condition never holds there. A status the engine lacks never holds.
## target_unhurt (the Kite's opener, 11 November): the foe the blow is aimed at stands at its full
## HP. Read as the hit judges the foe, as the die is spent, never between its strikes (the spend
## hands the HP it judged in `ctx`; a forecast reads the foe's own). Its lock's finish is the
## entry's own rule (Face.finisher), as a reach's is its `entry` and a tag's its piece: the reach
## and tag conditions no piece ever read went on 30 November.
## shield_up (the Storm Petrel's plate, built 30 October): the machine's own shield stands, read
## on the shield as it is before the blow (damage_taken's `shield` when a forecast walks its blows).
## sealed (the Polar Bear's Lockdown, 9 November): the machine wears its seal (is_sealed), so a
## grant holds only in the sealed form; with an `entry` beside it (any effect may carry one: a
## component id) it holds on that piece's entries alone.
## weapon (the Macaque's Aile Booster, Ryan, 19 November: "Next weapon fired gains Indirect
## reach"): the entry is a weapon, so a status that waits on the next weapon fired reaches none of
## the machine's equipment while it stands.
## first_blow (the Parry's return, Ryan, 19 November: "Can we change it to 'next strike'
## instead?"): the blow is its spend's first by the strike order, its first strike's on its target
## (the skirmish says so in `ctx`), so an add on the next strike lands on that blow alone and on
## none of its area's; a forecast of the entry's number reads it as no first blow.
## commit_full (the Cassowary's Deadeye I, 18 December): the store the machine's Commit double reads
## stands at its most (commit_full), read as the use is committed, before the double empties it.
const SUPPORTED_WHEN := ["target_status", "commit_full", "target_no_intent", "attacker_status", "target_rank", "target_unhurt", "shield_up", "sealed", "weapon", "first_blow", "carriage", "juggernaut"]
## Stats a static effect may change: the mech's base numbers by these names.
const STATS := ["hull", "shield", "heat", "armour", "move", "cooling", "shield_regen"]

static var _seq := 0


class Modifier:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	var description: String = ""
	var source: String = ""        # "chassis", a component id, "reward", "foe:<id>"...
	var component: String = ""     # the fitted component this came from, or ""
	var scope: int = LOADOUT
	var expires_round: int = -1    # ROUNDS only: gone after the end of this round
	var tags: Array[String] = []
	var effects: Array = []        # [{trigger, effect, value, (when), (stat)}]
	var seq: int = 0               # grant order, for override ties
	var stacks: int = 1
	var decay: int = DECAY_NONE

	func matches(key: String) -> bool:
		return id == key or tags.has(key)


## A description's {value} filled from the number its first effect carries (the stock pass,
## 22 October: a status's numbers are fields the loops move, so its text reads them, never a
## copy). A text without the mark is returned as it stands.
static func filled(text: String, effects) -> String:
	if not text.contains("{value}") or not (effects is Array):
		return text
	for eff in effects:
		if eff is Dictionary and (eff.get("value") is int or eff.get("value") is float):
			return text.replace("{value}", str(int(eff["value"])))
	return text


## A modifier from a content passive. A draft ("status": "planned") or an empty passive
## grants nothing.
static func make(passive: Dictionary, scope: int, source: String, component: String = "") -> Modifier:
	if passive.is_empty() or str(passive.get("status", "implemented")) != "implemented":
		return null
	var m := Modifier.new()
	m.id = str(passive.get("id", source))
	m.name = str(passive.get("name", status_name(m.id) if STATUS.has(m.id) else ""))   # a status's name is the vocabulary's
	m.description = filled(str(passive.get("description", "")), passive.get("effects", []))
	m.source = source
	m.component = component
	m.scope = scope
	for t in passive.get("tags", []):
		m.tags.append(str(t))
	m.effects = passive.get("effects", [])
	return m


static func grant(u, m: Modifier) -> Modifier:
	if m == null:
		return null
	_seq += 1
	m.seq = _seq
	u.modifiers.append(m)
	_record(u, m, m.stacks)
	return m


## What a play lands (Ryan, 26 October: "All incoming chips should appear as pulsing opacity
## versions"): every grant and every stack added to a unit or foe that carries a recorder, noted
## in it as [the unit or foe, the modifier, the stacks, the status's stacks on it as they land].
## Skirmish.preview_round gives one to its copy's machines and foes, so only the copy's play is
## noted and the recorder goes with the copy.
static func _record(u, m: Modifier, n: int) -> void:
	if n > 0 and u.recorder != null:
		u.recorder.append([u, m, n, stacks_of(u, m.id)])


## The status a wait lands as (its `lands_as`: Swallowing's Swallowed, Phasing's Phased, as the
## round ends), or the status itself.
static func landing_of(status_id: String) -> String:
	return str(STATUS.get(status_id, {}).get("lands_as", status_id))


## A modifier's copy, its effects and tags shared with the passive it was made from (read, never
## written: Modifier's note), its stacks its own.
static func copy_of(m: Modifier) -> Modifier:
	var c := Modifier.new()
	c.id = m.id
	c.name = m.name
	c.description = m.description
	c.source = m.source
	c.component = m.component
	c.scope = m.scope
	c.expires_round = m.expires_round
	c.tags = m.tags
	c.effects = m.effects
	c.seq = m.seq
	c.stacks = m.stacks
	c.decay = m.decay
	return c


## A unit's modifiers as they stand once the round preview's grants land (Skirmish.preview_round's
## `coming`: {status id: {"stacks", "modifier", "at", ...}}): its own, and a copy of each grant at the
## stacks it gains, a status one stack whoever grants it gaining none where it stands already; a
## wait whose landing is coming goes, as the round's end takes it. A status the play changed before
## its grants landed (its "at": a doom's last stack struck as the turn ended) stands at the count
## they landed at in place of its own. The unit is untouched: the screen reads its chips from the
## set with the unit's own put back (SkirmishScreen._joined).
static func landed(u, coming: Dictionary) -> Array:
	var out: Array = []
	for m in u.modifiers:
		var lands := landing_of(m.id)
		if lands != m.id and coming.has(lands):
			continue
		if coming.has(m.id) and (coming[m.id] as Dictionary).has("at"):
			continue   # what stood of it as its grants landed is their count ("at")
		out.append(m)
	for id in coming:
		var c: Dictionary = coming[id]
		var src = c.get("modifier")
		var n := int(c.get("at", c.get("stacks", 0)))
		if src == null or n <= 0 or (is_single(str(id)) and has(u, str(id)) and not c.has("at")):
			continue
		var m := copy_of(src)
		m.stacks = n
		out.append(m)
	return out


## A timed effect: gone after the end of `round`.
static func grant_for_rounds(u, passive: Dictionary, source: String, round: int, through_ward := false) -> Modifier:
	if turns_mark(u, str(passive.get("id", "")), through_ward) or immune_to(u, passive):
		return null   # a foe's Ward turns the team's mark away (28 October); a raging machine takes no debuff
	var held := _held(u, passive, ROUNDS, 1, round)
	if held != null:
		return _buffed(u, held, source)
	var m := make(passive, ROUNDS, source)
	if m != null:
		m.expires_round = round
	return _buffed(u, grant(u, m), source)


## A timer laid (the STATUS note above): `n` stacks, its own count when none is given, on the
## clock its definition names, renewing to the larger count.
static func lay_timer(u, passive: Dictionary, source: String, n: int = -1) -> Modifier:
	return stack(u, passive, SKIRMISH, source, n if n > 0 else maxi(1, int(passive.get("stacks", 1))))


## Is this status a timer, its stacks a count of turns or rounds and never its strength?
static func is_timer(status_id: String) -> bool:
	return bool(STATUS.get(status_id, {}).get("timer", false))


## Does a mark count one when gained, whatever its stacks (the Paradox's "a debuff that never stacks
## one": Shocked, Exposed, a Suppress, a pin)? One that never stacks (renews, or one stack whoever
## grants it), a timer, whose stacks are its clock, and a Mine, whose stacks are its damage.
static func counts_once(status_id: String) -> bool:
	var def: Dictionary = STATUS.get(status_id, {})
	return status_stacking(def) == "renew" or is_single(status_id) or is_timer(status_id) or bool(def.get("stacks_damage", false))


## What a modifier's effects count for: its stacks, but a timer's once (its stacks are its clock).
static func weight(m) -> int:
	return 1 if is_timer(m.id) else m.stacks


## How a second grant of a status lands: "add" or "renew" (the STATUS note above).
static func status_stacking(def: Dictionary) -> String:
	return str(def.get("stacking", "add"))


## Whether a status is one stack whoever grants it (its "single": the STATUS note above).
static func is_single(status_id: String) -> bool:
	return bool(STATUS.get(status_id, {}).get("single", false))


## The grant a second one of `passive` renews, or null when the status adds (and the caller
## grants as usual). A renewal takes the later end of two timed grants and the larger count,
## never a second stack.
static func _held(u, passive: Dictionary, scope: int, n: int, expires_round: int) -> Modifier:
	if status_stacking(passive) != "renew":
		return null
	var id := str(passive.get("id", ""))
	for m in u.modifiers:
		if m.id != id:
			continue
		if m.scope == ROUNDS and scope == ROUNDS:
			m.expires_round = maxi(m.expires_round, expires_round)
		var gain: int = n - m.stacks
		m.stacks = maxi(m.stacks, n)
		_record(u, m, gain)
		return m
	return null


## Add stacks of a status. The same id in the same scope stacks up instead of doubling;
## a fresh one is granted with `n` stacks. Tick-decaying statuses lose a stack per tick, a
## halving one half of them. A timed one (ROUNDS) stacks up only with one ending the same
## round (a brace beside a buff of Armoured); a grant ending another round is its own
## modifier, so a later grant never lengthens an earlier one's stacks (16 October). A status
## that renews (its "stacking") is one grant however often it is granted. Whatever granted a
## stack, it is a stack (Ryan, 8 November: "A stack is a stack, doesn't matter where it came
## from"). Its clock is the status's own (DECAY_OWN: what its definition names, status_decay)
## unless the caller names one; no call site of the engine's does.
static func stack(u, passive: Dictionary, scope: int, source: String, n: int = 1, decay: int = DECAY_OWN, expires_round: int = -1, through_ward := false) -> Modifier:
	if decay == DECAY_OWN:
		decay = status_decay(passive)
	if turns_mark(u, str(passive.get("id", "")), through_ward) or immune_to(u, passive):
		return null   # a foe's Ward turns the team's mark away (28 October), unless its source ignores Ward (the Inertia Drill's); a raging machine takes no debuff
	if bool(passive.get("single", false)):
		n = mini(n, 1)   # one stack whoever grants it (the STATUS note above)
	var held := _held(u, passive, scope, n, expires_round)
	if held != null:
		return _buffed(u, held, source)
	var id := str(passive.get("id", ""))
	for m in u.modifiers:
		if m.id == id and m.scope == scope and (scope != ROUNDS or m.expires_round == expires_round):
			m.stacks += n
			_record(u, m, n)
			return _buffed(u, m, source)
	if n <= 0:
		return null   # no stack, no status: a grant of none never stands as one at nothing (the King Gel's Empowered ×0, 23 November)
	var m := make(passive, scope, source)
	if m == null:
		return null
	m.stacks = n
	m.decay = decay
	m.expires_round = expires_round
	return _buffed(u, grant(u, m), source)


## The source the bot's forecasts grant under (Policy: a buff tried on a machine and taken off again),
## which no Buffed passive reads.
const WHAT_IF := "what-if"
static var _buffing := false

## A buff a machine has gained (the Giant Sloth's Buffed, Ryan, 30 November: "Commits a die can
## change to \"Buffed:\""; every buff it gains, whatever lays it: an ally's piece, a grant over the
## squad, its own buff spent on itself, a module's or a passive's grant): its on_buffed passives fire
## once a grant, whatever its stacks, a renewal's included. A Sprite's is none, and so is a what-if
## (WHAT_IF). Nothing they grant fires them again (a store is what they fill, never a buff, and the
## gate holds whatever a passive asks). Returns the grant, as its caller does.
static func _buffed(u, m: Modifier, source: String) -> Modifier:
	if m == null or _buffing or u is Foe or source == WHAT_IF or status_kind(m.id) != "buff":
		return m
	_buffing = true
	fire(u, "on_buffed")
	_buffing = false
	return m


## Every live stack of a status, across scopes and grants: a buff's Empowered for the round
## and devour's for the skirmish, or a timed buff spent in two rounds, are one status to the
## machine.
static func stacks_of(u, id: String) -> int:
	var n := 0
	for m in live(u):
		if m.id == id:
			n += m.stacks
	return n


static func has(u, id: String) -> bool:
	return stacks_of(u, id) > 0


## Spend up to `n` stacks of a status, shortest-lived first (the hopper's loads, fired a few a
## shot): the shortest scope, and among timed grants the one ending soonest; a copy spent to
## nothing goes. Returns how many were spent.
static func spend_stacks(u, id: String, n: int) -> int:
	var spent := 0
	var order: Array = []
	for m in u.modifiers:
		if m.id == id:
			order.append(m)
	order.sort_custom(func(a, b) -> bool: return a.scope > b.scope or (a.scope == b.scope and a.expires_round < b.expires_round))
	for m in order:
		if spent >= n:
			break
		var take := mini(m.stacks, n - spent)
		m.stacks -= take
		spent += take
	u.modifiers = u.modifiers.filter(func(m) -> bool: return m.id != id or m.stacks > 0)
	return spent


## Drop every copy of a status, whatever its scope or grant: a spent one-shot (Shocked, once
## the blow it doubled has landed). Returns whether anything went.
static func remove(u, id: String) -> bool:
	var keep: Array = []
	var gone := false
	for m in u.modifiers:
		if m.id == id:
			gone = true
		else:
			keep.append(m)
	u.modifiers = keep
	return gone


## What a status effect amounts to right now across live statuses: {hp, skip, share}. hp is a
## per stack sum (a foe's hit points; a machine's shield and then its hull, Ablating's on either
## body); skip is any skip_action;
## share is the part of hp that is a share of the owner's current hull (tick_hp_share:
## Vitriol, 18 October), read after the flat ticks (after Ablating), the whole share rounded
## down and never the last hit point, so it opens on a boss and finishes no foe.
## `at_turn_end` asks the statuses that tick at the end of the owner's turn (turn decay, a
## machine's Ablating and Scorched), and only those; otherwise every other. What the ticks take
## goes through what the unit takes, its multiplies alone (Guarded's nothing: Ryan, 8 November, a
## guarded core takes no tick "by definition"), never a weapon's adds (Brittle) nor an aimed strike's
## (Shocked).
static func tick_preview(u, at_turn_end: bool = false) -> Dictionary:
	var out := {"hp": 0, "skip": false, "share": 0}
	var pct := 0
	for pair in _taking_part(u, "status", null):
		var eff: Dictionary = pair[0]
		var m: Modifier = pair[1]
		if ends_with_turn(m) != at_turn_end:
			continue
		var v := int(eff.get("value", 0)) * weight(m)
		match str(eff.get("effect", "")):
			"tick_hp":
				out["hp"] += v
			"tick_hp_share":
				pct += v
			"skip_action":
				out["skip"] = true
	var taken := ticks_taken(u)
	out["hp"] = int(roundf(int(out["hp"]) * taken))
	if pct > 0:
		var hp_now = u.get("hp")   # a foe's hull; a machine carries no share tick, and has no hp
		var left := (int(hp_now) if hp_now != null else 0) - int(out["hp"])
		if left > 1:
			out["share"] = mini(left - 1, int(roundf(floorf(float(left) * float(pct) / 100.0) * taken)))
			out["hp"] += int(out["share"])
	return out


## What a unit takes of its ticks, a factor: the multiplies on what it takes that any blow reads
## (Guarded's nothing), never an aimed strike's alone (Shocked's double).
static func ticks_taken(u) -> float:
	var mult := 1.0
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) == "multiply_damage_taken" and not bool(eff.get("aimed_only", false)):
			mult *= pow(float(eff.get("value", 1)), weight(pair[1]))
	return mult


## The value one stack of a status carries by an effect's name ("tick_hp_share" for the share
## Vitriol eats a stack, "cool_hitter" for Cryo's cooling, "corrupt_bite" for Corrupted's
## bite): the engine, the chips and the bot read it here, never hardcoded.
static func status_value(status_id: String, effect: String) -> int:
	var n := 0
	for eff in STATUS.get(status_id, {}).get("effects", []):
		if str(eff.get("trigger", "")) == "status" and str(eff.get("effect", "")) == effect:
			n += int(eff.get("value", 0))
	return n


## Does this modifier end with its owner's turn rather than the round (turn decay, either kind)?
static func ends_with_turn(m) -> bool:
	return m.decay == DECAY_TURN or m.decay == DECAY_TURN_ALL


## The clock a status names in its definition ("tick", "none", "round", "turn", "turn_all", "half",
## "after_turn", "turn_start", "break", "round_end"): a stack a tick when it names none (a synthetic
## passive's); every entry of STATUS names one (test_statuses holds it).
static func status_decay(def: Dictionary) -> int:
	return {"tick": DECAY_TICK, "none": DECAY_NONE, "round": DECAY_ROUND, "turn": DECAY_TURN, "turn_all": DECAY_TURN_ALL, "half": DECAY_HALF, "after_turn": DECAY_AFTER_TURN, "turn_start": DECAY_START, "break": DECAY_BREAK, "round_end": DECAY_ROUND_END}.get(str(def.get("decay", "")), DECAY_TICK)


## What a foe's status keeps into the next round on the clock its definition names (the bot's
## look a round on, the hold's line): half, rounded down, on a halving clock; a stack less on a
## stack a turn (a foe's fade as its own turn ends); nothing on a turn-start's; all of it on none.
static func stacks_next_round(def: Dictionary, n: int) -> int:
	match status_decay(def):
		DECAY_HALF:
			return int(n / 2.0)
		DECAY_TICK, DECAY_TURN, DECAY_START, DECAY_ROUND_END:
			return maxi(0, n - 1)
		DECAY_ROUND, DECAY_TURN_ALL, DECAY_AFTER_TURN:
			return 0
	return n


## Does the status run down to zero on its own clock (halving each tick), rather than end
## with a timer? Ryan, 18 October: "Things either decrease to zero, or are timed, not both",
## so a buff component granting such a status grants stacks and no rounds (grant_buff). Only
## a status that names its decay counts: one that names none ticks a stack when a passive
## grants it and is timed when a buff component does, as before.
static func decays_to_zero(def: Dictionary) -> bool:
	return str(def.get("decay", "")) == "half"


## The four places a status decays, ticks or falls off (Ryan, 16 November: "I see four places
## things should decay, tick, or fall off"): its carrier's turn start, its turn end, the round's
## end, and when it is spent. A machine's turn is the player's: it starts as the round opens and
## ends at END TURN. A foe's turn starts as the foes' turn opens, since what one foe lays on
## another must outlast that other's own action that round (a guard on every foe would fall off
## the foes still to act before the player ever met it), and ends as its own action does.

## A machine's turn ends (END TURN): its turn statuses tick, Ablating's points for the caller to
## take before the overheat, then every stack that fades a turn loses one (Ablating,
## Regenerating, whose regrowth the caller reads first: regrowth), Scorched and Sapped go whole,
## and the empty ones go. A Phased machine's tick as any other's: what it carries is its own.
## A Swallowed machine is never asked: everything on it pauses.
static func turn_tick(u) -> Dictionary:
	var out := tick_preview(u, true)
	var keep: Array = []
	for m in u.modifiers:
		if m.decay == DECAY_TURN_ALL or m.decay == DECAY_AFTER_TURN:
			continue
		if m.decay == DECAY_TURN or m.decay == DECAY_TICK:   # a stack a turn, whichever way it was granted: a status that names no clock fades here on a machine as it does at a foe's turn's end
			m.stacks -= 1
			if m.stacks <= 0:
				continue
		keep.append(m)
	u.modifiers = keep
	return out


## A foe's turn ends, its own action done or lost: apply this tick (the caller subtracts hp,
## and reads the regrowth first), then every stack that fades a turn loses one and the empty
## ones go (Ablating, Vitriol, Regenerating). A pin on one is spent in its place: "the next
## time it would decay, it doesn't" (Ryan, 16 November; Seared holds Ablating's fade, its
## points still taken). `round_end` is a machine's call instead, as the round ends: its
## once-a-round notes go, and nothing else of its is on this clock.
static func tick(u, round_end: bool = false) -> Dictionary:
	var out := tick_preview(u)
	var held: Array = []
	if not round_end:
		for m in u.modifiers.duplicate():   # a pin spent leaves the list as it is read
			if m.decay == DECAY_TICK and not held.has(m.id) and spend_hold(u, m.id):
				held.append(m.id)
	var keep: Array = []
	for m in u.modifiers:
		if m.decay == DECAY_ROUND and round_end and m.tags.has(ONCE):
			continue   # a once-a-round gate's own note goes with the round
		if m.decay == DECAY_TICK and not round_end and not held.has(m.id):
			m.stacks -= 1
			if m.stacks <= 0:
				continue
		keep.append(m)
	u.modifiers = keep
	return out


## A unit's turn starts (Ryan, 15 November: "The common "end" state between both sides is
## "start of their next turn""; 16 November, his four places): what lasts until then goes, every
## stack at once (Armoured, a Barrier, a Ward); a debuff that halves does, the other side's
## blows having used it (Brittle), unless a pin holds it, which is spent in its place; and a
## timer counted at a turn start loses a stack (Exposed). A machine's as the round opens, before the foes announce; a
## foe's as the foes' turn opens, before the first of them acts.
static func turn_opens(u, round: int = -1) -> void:
	var held: Array = []
	for m in u.modifiers.duplicate():
		if m.decay == DECAY_HALF and not m.tags.has("buff") and not held.has(m.id) and spend_hold(u, m.id):
			held.append(m.id)
	# Armoured kept to a share of itself in place of going (armoured_carry, static: the Wild Boar's
	# Unbreakable I, Ryan, 3 December: "Turn Start: Armoured is reduced by 2/3 (rounded down) instead
	# of removed"): every stack a third, rounded down, its `value` the divisor.
	var carry := 0 if u is Foe else maxi(0, int(first_of(u, "static", "armoured_carry").get("value", 0)))
	var armoured := 0
	var keep: Array = []
	for m in u.modifiers:
		if m.decay == DECAY_ROUND and not m.tags.has(ONCE):
			if carry > 1 and m.id == "braced":
				armoured += m.stacks
			continue
		if m.decay == DECAY_START:
			m.stacks -= 1   # a timer a stack a turn start (Exposed)
			if m.stacks <= 0:
				continue
		if m.decay == DECAY_HALF and not m.tags.has("buff") and not held.has(m.id):
			# Rounded down, so it reaches zero on its own (one stack halves to none). Its grants
			# are one modifier, whatever granted each stack (stack), so it halves as one number.
			m.stacks = int(m.stacks / 2.0)
			if m.stacks <= 0:
				continue
		keep.append(m)
	u.modifiers = keep
	if carry > 1 and armoured / carry > 0:
		var kept := make(STATUS["braced"], SKIRMISH, "carry")
		if kept != null:
			kept.stacks = armoured / carry
			kept.decay = status_decay(STATUS["braced"])
			grant(u, kept)


## A unit's turn ends: the buffs it carries that halve do, rounded down, and the empty ones go
## (Empowered; Ryan, 16 November: "Empowered should decay at the end of turn, clearly, not end
## of round"), each but what the field holds this round (Essence Flare). A machine's at END
## TURN; a foe's as its own action ends, so a rally stands whole on the next blow of a foe that
## had already acted when it landed.
static func halve_buffs(u, held: Array = []) -> void:
	var keep: Array = []
	for m in u.modifiers:
		if m.decay == DECAY_HALF and m.tags.has("buff") and not held.has(m.id):
			m.stacks = int(m.stacks / 2.0)
			if m.stacks <= 0:
				continue
		keep.append(m)
	u.modifiers = keep


## A machine's turn ends: every dark entry whose rounds are done lights again, a cooldown's, a
## jam's and Rapid's own switch-off alike (16 November: with Jammed, at its turn's end). The
## die is not read between here and the round's end, so nothing moves in play.
static func entries_relight(u, round: int) -> void:
	var keep: Array = []
	for m in u.modifiers:
		if m.scope == ROUNDS and m.expires_round <= round and m.effects.any(func(eff) -> bool: return str(eff.get("effect", "")) == "disable_entry"):
			continue
		keep.append(m)
	u.modifiers = keep


## The pin on `u` that holds `status_id` from decaying, spent: "the next time it would decay,
## it doesn't" (Ryan, 16 November; the pin's own status for a round until then). True when one
## held it, and that pin is gone. Pinned holds Brittle's halving; Seared holds Ablating's fade.
static func spend_hold(u, status_id: String) -> bool:
	for m in u.modifiers:
		for eff in m.effects:
			if str(eff.get("trigger", "")) == "static" and str(eff.get("effect", "")) == "hold_status" and str(eff.get("value", "")) == status_id:
				u.modifiers.erase(m)
				return true
	return false


## Does a pin on `u` hold `status_id` from its next decay (the chip's lock, the bot's look a
## round on)?
static func holds(u, status_id: String) -> bool:
	for pair in _taking_part(u, "static", null):
		if str(pair[0].get("effect", "")) == "hold_status" and str(pair[0].get("value", "")) == status_id:
			return true
	return false


## The statuses `u` holds from decaying on every unit in its fight right now, either side's (a
## live hold_all: Essence Flare's hold on Empowered), each with every status that reads as it does
## (named_like: a machine's Empowered and a foe's).
static func holds_all(u) -> Array:
	var out: Array = []
	for pair in _taking_part(u, "static", null):
		if str(pair[0].get("effect", "")) != "hold_all":
			continue
		for id in named_like(str(pair[0].get("value", ""))):
			if not out.has(id):
				out.append(id)
	return out


## Every status that reads as `status_id` does on its chip, itself first: Empowered is one
## status on both sides, `overcharged` (one word since 3 November, one id since 1 December), so a
## rule that says "Empowered" names it on either (the Quintessence Tap's hold: Ryan, 12 November, "none, not ally or
## enemy").
static func named_like(status_id: String) -> Array:
	var out: Array = [status_id]
	var name := str(status_name(status_id, ""))
	if name.is_empty():
		return out
	for id in STATUS.keys():
		if id != status_id and str(status_name(id, "")) == name:
			out.append(id)
	return out


## The scope a status's own definition names: "battle", kept from fight to fight until the battle
## ends (the Ammit's Essence); the skirmish when it names none.
static func status_scope(def: Dictionary) -> int:
	return BATTLE if str(def.get("scope", "")) == "battle" else SKIRMISH


## Whether a status is a count its chip always says, at one too (the Ammit's Essence), where a
## buff's chip says its stacks from two.
static func is_counted(status_id: String) -> bool:
	return bool(STATUS.get(status_id, {}).get("counted", false)) or is_timer(status_id)


## The end of a foe's action (Sapped, 11 November): what lasts until after its next turn goes.
static func foe_turn_end(u) -> void:
	u.modifiers = u.modifiers.filter(func(m) -> bool: return m.decay != DECAY_AFTER_TURN)


static func supports(trigger: String, effect: String) -> bool:
	return SUPPORTED_EFFECTS.has(trigger) and SUPPORTED_EFFECTS[trigger].has(effect)


static func supports_when(when: String) -> bool:
	return when.is_empty() or SUPPORTED_WHEN.has(when)


# ---------------------------------------------------------------- lifetimes

static func end_round(u, round: int) -> void:
	var keep: Array = []
	for m in u.modifiers:
		if m.scope == ROUNDS and m.expires_round <= round:
			continue
		if m.decay == DECAY_ROUND_END:
			m.stacks -= 1   # a timer a stack a round's end (Swallowed)
			if m.stacks <= 0:
				continue
		keep.append(m)
	u.modifiers = keep


## The round's end for a unit whose clocks are stopped but one (a Swallowed machine: Ryan, 16
## November, "Swallowed it's out of play so everything should pause"). While the one status
## that runs (`running`: the swallow, a timer counting rounds) loses a stack, every other timed
## thing the unit carries moves a round later, a cooldown and a jam among them, so a round sat
## out is never counted against it. On its last stack it goes, nothing moves and false comes
## back: the unit is back before this round's end is read, which reads it like any other. True
## while the unit is still paused.
static func pause_round(u, round: int, running: String) -> bool:
	if stacks_of(u, running) <= 1:
		remove(u, running)
		return false   # its last round: it is back before this round's end is read, which reads it as any other
	for m in u.modifiers:
		if m.id == running:
			m.stacks -= 1
		elif m.scope == ROUNDS:
			m.expires_round += 1
	return true


static func end_skirmish(u) -> void:
	var keep: Array = []
	for m in u.modifiers:
		if m.scope != ROUNDS and m.scope != SKIRMISH:
			keep.append(m)
	u.modifiers = keep


static func end_battle(u) -> void:
	var keep: Array = []
	for m in u.modifiers:
		if m.scope == LOADOUT:
			keep.append(m)
	u.modifiers = keep


# ---------------------------------------------------------------- the gate

## Live modifiers after suppression, shortest scope first, latest granted first within a
## scope: the order overrides are resolved in.
static func live(u) -> Array:
	var all: Array = u.modifiers.duplicate()
	all.sort_custom(func(a, b) -> bool: return a.scope > b.scope or (a.scope == b.scope and a.seq > b.seq))
	var off := {}
	for m in all:
		if off.has(m):
			continue
		for eff in m.effects:
			if str(eff.get("trigger", "")) == "static" and str(eff.get("effect", "")) == "suppress":
				var key := str(eff.get("value", ""))
				for other in all:
					if other != m and other.matches(key):
						off[other] = true
	var out: Array = []
	for m in all:
		if not off.has(m):
			out.append(m)
	return out


## Whether a trigger fires in the query asking: the caller asks on_attack only on an attack and
## on_struck only on a blow landing, so a known trigger always fires here.
static func _fires(trigger: String) -> bool:
	return SUPPORTED_EFFECTS.has(trigger)


## Does an effect's `when` hold for the component in hand?
## `target` is the foe an attack is aimed at, for conditions on it; null outside an attack.
## `ctx` carries what a what-if reads in place of the unit's own: the shield a forecast's blow
## meets ("shield"), for shield_up.
static func _holds(u, eff: Dictionary, face: Face, target = null, ctx: Dictionary = {}) -> bool:
	# An effect scoped to one of its machine's pieces (`entry`, a component id: the Polar Bear's
	# Lockdown granting its Cryo Flinger Spread while sealed, Ryan, 9 November) holds on that
	# piece's entries alone, never on a stat or another entry.
	var entry := str(eff.get("entry", ""))
	if not entry.is_empty() and (face == null or face.component != entry):
		return false
	if bool(eff.get("weapon_only", false)) and (face == null or not face.is_weapon()):
		return false   # the machine's weapons alone (the Prairie Dog's Flakker step: "The first strike")
	match str(eff.get("when", "")):
		"":
			return true
		"juggernaut":
			return juggernaut(u)   # while the machine holds Juggernaut (the Wild Boar's branches: "Juggernaut gains")
		"carriage":
			return carriage_up(u) == int(eff.get("carriage", 1))   # the Carriage active, 1 Alpha and 2 Bravo (the Clydesdale's Workhorse I, read after its swap)
		"sealed":
			# The machine's form (the Polar Bear's seal): its Sealed chip stands.
			return is_sealed(u)
		"weapon":
			return face != null and face.is_weapon()
		"first_blow":
			return bool(ctx.get("first_blow", false))
		"shield_up":
			# The machine's own shield stands (the Storm Petrel's plate, 30 October): the shield
			# the blow meets, before it lands.
			var own = ctx.get("shield", u.get("shield"))
			return own != null and int(own) > 0
		"target_status":
			# Any status the team put on it, or the one named, at least so many stacks (a gate's:
			# the Suppression Battery's on Brittle, the Backdraft Charge's on 2 Ablating; 22 October).
			if target == null or target.get("modifiers") == null:
				return false
			var want := str(eff.get("status", ""))
			if want.is_empty():
				return carries_status(target)
			return stacks_of(target, want) >= maxi(1, int(eff.get("stacks", 1)))
		"target_no_intent":
			return target != null and target.has_method("intent_on") and not target.intent_on(u)
		"target_unhurt":
			# The foe stands at its full HP as its hit judged it (the Kite's opener, 11 November).
			return target != null and target.get("hp_max") != null and int(ctx.get("hp", target.hp)) >= int(target.hp_max)
		"attacker_status":
			return target != null and target.get("modifiers") != null and carries_status(target, str(eff.get("status", "")))
		"target_rank":
			# The rank the spend is aimed at (the Cottonmouth's drum, 19 October): front or back;
			# nothing without a target in hand, so the keyword it grants waits for the aim. A
			# reach named beside it reads the spend's too (the Ram Frame and the Artillery
			# Rangefinder, mirrors: Direct at the front, Indirect at the back; Ryan, 22 October),
			# on an attack's own effects only, never a static one the reach itself reads.
			if target == null or target.get("rank") == null or int(target.get("rank")) != (1 if str(eff.get("rank", "front")) == "back" else 0):
				return false
			var need := str(eff.get("reach", ""))
			return need.is_empty() or (face != null and effective_reach(u, face) == Face.reach_from_name(need))
		"commit_full":
			# The store the machine's Commit double reads stands full (the Cassowary's Deadeye I, Ryan, 18
			# December: "Commit: If Spun Up is 6, double base damage before modifiers, ignore Armour, and
			# ignore Barrier"), read as the use is committed, before the double empties it.
			return u.get("modifiers") != null and commit_full(u)
	return false


## Every effect taking part in a query: [effect dictionary, modifier], gated as above.
static func _taking_part(u, trigger: String, face: Face, target = null, ctx: Dictionary = {}) -> Array:
	var out: Array = []
	# An effect that names a `slot` gives way to a later grant in the same slot (an upgrade's step
	# replacing its passive's number or form: the Buzzard's Sustain, Ryan, 18 November, "the death
	# gives 2 shield regen instead of the flat boost"): the latest granted stands alone.
	var slotted := {}
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("trigger", "")) != trigger or not _fires(trigger):
				continue
			var name := str(eff.get("effect", ""))
			if not _holds(u, eff, face, target, ctx):
				continue
			if trigger == "static" and str(eff.get("once", "")) == "round" and _once_marked(u, m, eff):
				continue   # held once a round, and taken already this one (mark_once)
			var slot := str(eff.get("slot", ""))
			if not slot.is_empty():
				if slotted.has(slot):
					var at: int = slotted[slot]
					if (out[at][1] as Modifier).seq < m.seq:
						out[at] = [eff, m]
					continue
				slotted[slot] = out.size()
			out.append([eff, m])
	# Juggernaut's own rule (its status's effects: Ignores Armour on its weapons), never laid, takes
	# part while its machine holds it (juggernaut).
	if trigger == "static" and juggernaut(u):
		for eff in STATUS["juggernaut"]["effects"]:
			if _holds(u, eff, face, target, ctx):
				out.append([eff, _juggernaut_mod()])
	return out


static var _jug: Modifier = null


## The modifier Juggernaut's own rule takes part under, made once from its status (it is never laid).
static func _juggernaut_mod() -> Modifier:
	if _jug == null:
		_jug = make(STATUS["juggernaut"], SKIRMISH, "juggernaut")
		_jug.stacks = 1
	return _jug


## Does this machine hold Juggernaut (the Wild Boar's, Ryan, 3 December: "While the Boar has Barrier
## or Armoured, it has Juggernaut")? A passive that names it (juggernaut_form) and a Barrier or
## Armoured standing on it, read off its modifiers directly so no query asks itself.
static func juggernaut(u) -> bool:
	if u == null or u is Foe or u.get("modifiers") == null:
		return false
	var covered := false
	var form := false
	for m in u.modifiers:
		if m.stacks > 0 and (m.id == "barrier" or m.id == "braced"):
			covered = true
		for eff in m.effects:
			if str(eff.get("effect", "")) == "juggernaut_form":
				form = true
	return covered and form


# ---------------------------------------------------------------- the readers' four shapes

## Most of what the engine asks of a unit's passives and statuses is one effect kind, read one way
## over every effect that takes part (_taking_part: live, its trigger firing, its `when` holding
## for the entry and the target in hand): summed, the largest, whether any, or the first rule's own
## fields. The readers below each name what they are for and take one of these shapes, so a new
## rule is a line and never another loop (30 November). `where`
## holds a reader to the effects whose fields match it ({"value": status_id}, {"stat": "armour"}).
## Every value a sum counts is read a stack (weight: a timer's once), or once whatever the stacks
## (`by_stacks` false).
static func sum_of(u, trigger: String, effect: String, face: Face = null, target = null, by_stacks: bool = true, where: Dictionary = {}) -> int:
	var n := 0
	for pair in _taking_part(u, trigger, face, target):
		if str(pair[0].get("effect", "")) == effect and _matches(pair[0], where):
			n += int(pair[0].get("value", 0)) * (weight(pair[1]) if by_stacks else 1)
	return n


## The largest value any live effect of this kind carries, `floor` for none (and an effect that
## carries no value).
static func most_of(u, trigger: String, effect: String, face: Face = null, target = null, floor: int = 0) -> int:
	var n := floor
	for pair in _taking_part(u, trigger, face, target):
		if str(pair[0].get("effect", "")) == effect:
			n = maxi(n, int(pair[0].get("value", floor)))
	return n


## Whether any live effect of this kind takes part.
static func any_of(u, trigger: String, effect: String, face: Face = null, target = null, where: Dictionary = {}) -> bool:
	for pair in _taking_part(u, trigger, face, target):
		if str(pair[0].get("effect", "")) == effect and _matches(pair[0], where):
			return true
	return false


## The name of the piece that carries the first live effect of this kind (a module's, a
## passive's), for the log's cause; "" for none.
static func source_name(u, trigger: String, effect: String) -> String:
	for pair in _taking_part(u, trigger, null):
		if str(pair[0].get("effect", "")) == effect:
			return str(pair[1].name)
	return ""


## The first live effect of this kind, the rule itself with its fields (a forge's magazine, a
## burrow's piece); {} for none.
static func first_of(u, trigger: String, effect: String, face: Face = null, target = null) -> Dictionary:
	for pair in _taking_part(u, trigger, face, target):
		if str(pair[0].get("effect", "")) == effect:
			return pair[0]
	return {}


## Does an effect carry every field `where` names at its value: a number as a number (a save's
## float beside the engine's int), anything else as text.
static func _matches(eff: Dictionary, where: Dictionary) -> bool:
	for k in where:
		if not eff.has(k):
			return false
		var got = eff[k]
		var want = where[k]
		if (got is int or got is float) and (want is int or want is float):
			if int(got) != int(want):
				return false
		elif str(got) != str(want):
			return false
	return true


# ---------------------------------------------------------------- queries

## A mech stat: its base, plus every add, times every multiplier, never below zero. `upto`
## is the longest-lived scope that takes part, ROUNDS by default (everything live); the
## codex asks with BATTLE (Ryan, 26 September: the codex is the machine's base state with
## its battle rewards, never its combat effects).
static func stat(u, name: String, upto: int = ROUNDS) -> int:
	var base: float = float(u.base.get(name, 0))
	var add := 0.0
	var mult := 1.0
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		var n: int = weight(pair[1])
		if str(eff.get("stat", "")) != name or pair[1].scope > upto:
			continue
		match str(eff.get("effect", "")):
			"add_stat":
				add += float(eff.get("value", 0)) * n
			"multiply_stat":
				mult *= pow(float(eff.get("value", 1)), n)
	return maxi(0, int(roundf((base + add) * mult)))


## What moves a stat off its base, source by source, in the order `stat` reads them: each {"id": the
## source's (a status's id, for its mark), "name", "add": what it adds, "mult": what it multiplies by},
## a status's grants together (two Armoured grants one source). Every live source past `after`'s
## scope (the loadout's and the battle's are the codex's number, so a readout's chain reads from
## stat(u, name, BATTLE) and lists the fight's alone; Ryan, 9 December: "{net total} ({base} +
## {modifiers with icons...})"; "If the unit has an Armoured buff, then the line should show on the
## tap (not codex) with the total number"). -1 lists every source.
static func stat_sources(u, name: String, after: int = -1) -> Array:
	var out: Array = []
	var at := {}
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("stat", "")) != name or pair[1].scope <= after:
			continue
		var m: Modifier = pair[1]
		var n: int = weight(m)
		if not at.has(m.id):
			at[m.id] = out.size()
			out.append({"id": m.id, "name": m.name, "add": 0, "mult": 1.0})
		var row: Dictionary = out[at[m.id]]
		match str(eff.get("effect", "")):
			"add_stat":
				row["add"] = int(row["add"]) + int(roundf(float(eff.get("value", 0)) * n))
			"multiply_stat":
				row["mult"] = float(row["mult"]) * pow(float(eff.get("value", 1)), n)
	return out.filter(func(r: Dictionary) -> bool: return int(r["add"]) != 0 or float(r["mult"]) != 1.0)


## How many times over an entry spent at a foe hits (split_strikes, on_attack; the Skua's
## Split-cycle Breech from 25 October to 11 November, a module of that name since the 12th; Ryan, 7 November:
## "Doubles the number of hits ... for Weapons and Equipment. Base weapon damage is halved (rounded
## down, minimum 1)"): an entry hits that many times as often, and each hit's base, the number and what the entry prints from its firer, is
## divided by it, rounded down and never below one (Skirmish.split_share); every buff, passive and
## foe's condition counts on each hit after it ("the spirit of buffs and riders is they happen
## after"). A debuff deals nothing to divide and hits as often all the same, its riders landing on
## each hit (Ryan, 25 October: "Debuff should fire twice regardless of damage. That's kind of the
## whole point"). 1 for anything spent on a machine, which hits nothing.
static func split_of(u, face: Face) -> int:
	if face == null or not face.is_attack():
		return 1
	return most_of(u, "on_attack", "split_strikes", face, null, 1)


## An attack after the roll and the keyword rules: adds, then multiplies, then floors, on
## damage and on heat, with the vent the effects add. `target` is the foe the
## blow is aimed at, for conditions on it (null when only the heat is asked). Returns
## {damage, heat, vent}.
static func attack(u, face: Face, dmg: int, heat: int, target = null, ctx: Dictionary = {}) -> Dictionary:
	var d_add := 0.0
	var d_mult := 1.0
	var d_floor := 0
	var h_add := 0.0
	var h_mult := 1.0
	var p_mult := 1.0   # a multiply on the entry's own number alone, before the adds (the Kite's double: the printed number, buffs once)
	var vent := 0
	# The entry's own finish (the Kite's Pinion Driver, 11 November): its number multiplied against a
	# foe at half its HP or less, on the printed number as a passive's double is, the buffs once
	# after it; the HP the hit judged, as a passive's condition on it is.
	# A Ricochet's hit (ctx `plain`) is the machine's, never the entry's: no finish of its own.
	if face != null and not bool(ctx.get("plain", false)) and face.finishes(target, int(ctx.get("hp", -1))):
		p_mult *= float(face.finisher)
	var parts: Array = _taking_part(u, "on_attack", face, target, ctx)
	for pair in parts:
		var eff: Dictionary = pair[0]
		var v: float = float(eff.get("value", 0))
		var n: int = weight(pair[1])
		# `per_stack` scales an effect by the machine's stacks of a status (no attack effect in
		# content uses it since the Nemesis's Crucible became rage, 12 October); none of the
		# status, no effect. `stack_step` counts it in steps of that many stacks (stack_steps).
		if eff.has("per_stack"):
			n *= stack_steps(u, eff)
		# `per_target` scales it by the stacks of a status the foe it is aimed at carries (the
		# echidna's Chaos, Ryan, 20 November: "Attacks by the Echidna on foes deal +1 damage per stack
		# of Sonic Needle"): every blow the pipeline reads on a foe, an area's among them (a Chain's arc
		# carries no buff of the machine's since 21 November, and never comes here).
		if eff.has("per_target"):
			n *= stacks_of(target, str(eff["per_target"])) if target != null and target.get("modifiers") != null else 0
		match str(eff.get("effect", "")):
			"add_damage":
				d_add += v * n
			"multiply_damage":
				d_mult *= pow(v, n)
			"multiply_printed":
				p_mult *= pow(v, n)
			"min_damage":
				d_floor = maxi(d_floor, int(v))
			"add_heat":
				h_add += v * n
			"multiply_heat":
				h_mult *= pow(v, n)
			"vent_heat":
				vent += int(v) * n
	# The Buzzard's zap, paid for this spend (Skirmish._pay_zap): a flat add beside Empowered's (Ryan,
	# 18 November: "Put the bonus damage where Empowered goes in the damage calculation").
	d_add += float(ctx.get("zap", 0))
	# The machine's Armour on every hit of its weapons, an area's included, while a rule says so
	# (armour_damage, static, its `when` honoured: the Wild Boar's Unbreakable II, Ryan, 3 December:
	# "Juggernaut gains: Weapons gain damage equal to total Armour"); a Ricochet's hit is the Frame's.
	if face != null and face.is_weapon() and not (u is Foe) and not bool(ctx.get("plain", false)) and any_of(u, "static", "armour_damage", face, target):
		d_add += float(stat(u, "armour"))
	# Caustic Coating's bite (the Cottonmouth's Stalker I, Ryan, 28 November: "Hit: Ignore 1 armour per
	# stack. Then, if no armour remains, +2 damage"): an add on every hit of a coated weapon, an area's
	# included, on a foe its pierce leaves no armour; a Ricochet's hit carries nothing of the weapon.
	if face != null and face.bare_bonus > 0 and target is Foe and not bool(ctx.get("plain", false)) and (target as Foe).armour_for(face) == 0:
		d_add += float(face.bare_bonus)
	# The Whip Scorpion's heat scale (Ryan, 23 November: "Deals -50% damage at zero heat to +100% damage
	# at max heat, scaling linearly"), a multiply after every add (Skirmish.firer_ctx).
	d_mult *= float(ctx.get("heat_scale", 1.0))
	# A blow of a use its Commit doubled (commit_double: the Cassowary's Syntropy Cylinder, Ryan, 18
	# December: "Commit: If Spun Up is 6, double base damage before modifiers"), a multiply on the
	# blow's own number before every add, as the Kite's finish is (Skirmish._commit lays it on the use);
	# a Ricochet's hit is the Frame's, no base damage of the weapon's.
	if not bool(ctx.get("plain", false)):
		p_mult *= float(ctx.get("base_times", 1.0))
	var out_dmg := maxi(d_floor, int(roundf((float(dmg) * p_mult + d_add) * d_mult)))
	var out_heat := maxi(0, int(roundf((heat + h_add) * h_mult)))
	if face != null and face.is_debuff():
		# A debuff deals nothing under any effect (Ryan's die grammar, 20 and 21 October): no
		# flat add (Empowered, Spun Up), no multiply, no floor;
		# its heat runs as a weapon's and its keywords are its whole effect. Read on the entry as
		# spent, so a debuff the Cottonmouth's drum fires is its shot, a gun.
		out_dmg = 0
	return {"damage": out_dmg, "heat": out_heat, "vent": vent}


## An incoming blow before shield and armour see it: adds, then multiplies, never below zero.
## A blow of nothing (a lure, a web, a probe) stays nothing: an add on what a blow deals
## (Brittle's point a stack) never turns no blow into one. A `weapon` blow, a weapon's, takes every
## add whatever it deals, a strike of 0 included (Ryan, 25 October: "Flak and overcharge exist
## in part to get past armour"). An effect marked aimed_only (Shocked's double) is read only on a
## weapon's strike `aimed` at the unit, never on a blow that only reaches it (29 October).
## `shield`, when given, is the shield the blow meets in a forecast's walk, which a plate that
## stands with the shield reads (shield_up); the unit's own otherwise.
static func damage_taken(u, amount: int, source = null, weapon: bool = false, aimed: bool = true, shield: int = -1) -> int:
	if amount <= 0 and not weapon:
		return 0
	var add := 0.0
	var mult := 1.0
	for pair in _taking_part(u, "static", null, source, {"shield": shield} if shield >= 0 else {}):
		var eff: Dictionary = pair[0]
		if bool(eff.get("aimed_only", false)) and not (aimed and weapon):
			continue   # Shocked (29 October): read by a weapon's strike aimed at the unit, nothing else
		var n: int = weight(pair[1])
		if weapon and source != null and source.get("modifiers") != null:
			n *= status_weight(source, (pair[1] as Modifier).id)   # its striker counts the status more (the Prairie Dog's Harrier: Brittle twice)
		match str(eff.get("effect", "")):
			"add_damage_taken":
				add += float(eff.get("value", 0)) * n
			"multiply_damage_taken":
				mult *= pow(float(eff.get("value", 1)), n)
	return maxi(0, int(roundf((amount + add) * mult)))


## The statuses on unit `u` that a blow's landing reads (Ryan, 9 December, of the die held over a
## Sprite: "when hovering a Sprite with buffs or debuffs that affect incoming damage, like armour,
## brittle, shock, etc, those should pulse"; "dragging over a sprite should 100% show barrier and
## shocked"): each whose modifier adds to or multiplies the damage it takes (a Shocked double only
## for a weapon's strike `aimed` at it), each that gives it armour unless the blow `ignores_armour`,
## and its Barrier unless the blow `ignores_barrier`. By status id, once each.
static func taken_reads(u, weapon: bool = true, aimed: bool = true, ignores_armour: bool = false, ignores_barrier: bool = false) -> Array[String]:
	var out: Array[String] = []
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		var m: Modifier = pair[1]
		var takes := str(eff.get("effect", "")) in ["add_damage_taken", "multiply_damage_taken"]
		if takes and bool(eff.get("aimed_only", false)) and not (aimed and weapon):
			takes = false
		var arms := str(eff.get("stat", "")) == "armour" and not ignores_armour
		if (takes or arms) and is_status(m.id) and not out.has(m.id):
			out.append(m.id)
	if not ignores_barrier and weapon and has(u, "barrier") and not out.has("barrier"):
		out.append("barrier")
	return out


## What the reductions a unit carries keep off a blow of `amount` (Ryan, 29 November, of Buckler
## Up: "all forms of damage prevention, whatever that might be"): the blow with only the increases
## it takes (Brittle, Shocked's double) less the blow with all of them (Hardened Light, a passive's
## lower damage received), never below 0, read as damage_taken reads them. The shield's soak is no
## prevention ("I don't think people reading would consider shield to be damage prevention"), nor
## is armour, which the blow meets after; a caller adds what a Barrier and armour keep off.
static func damage_reduced(u, amount: int, source = null, weapon: bool = false, aimed: bool = true, shield: int = -1) -> int:
	if amount <= 0 and not weapon:
		return 0
	var add := 0.0
	var mult := 1.0
	var add_up := 0.0
	var mult_up := 1.0
	for pair in _taking_part(u, "static", null, source, {"shield": shield} if shield >= 0 else {}):
		var eff: Dictionary = pair[0]
		if bool(eff.get("aimed_only", false)) and not (aimed and weapon):
			continue
		var n: int = weight(pair[1])
		if weapon and source != null and source.get("modifiers") != null:
			n *= status_weight(source, (pair[1] as Modifier).id)
		match str(eff.get("effect", "")):
			"add_damage_taken":
				var v := float(eff.get("value", 0)) * n
				add += v
				if v > 0.0:
					add_up += v
			"multiply_damage_taken":
				var m := pow(float(eff.get("value", 1)), n)
				mult *= m
				if m > 1.0:
					mult_up *= m
	var up := maxi(0, int(roundf((amount + add_up) * mult_up)))
	var all := maxi(0, int(roundf((amount + add) * mult)))
	return maxi(0, up - all)


## How many times this unit's weapon strikes count each stack of `status_id` on what they hit
## (count_status, static: the Prairie Dog's Harrier step, Ryan, 20 November: "This machine's
## weapon strikes count Brittle twice"): the most a live effect says, 1 when none does.
static func status_weight(u, status_id: String) -> int:
	var n := 1
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) == "count_status" and str(eff.get("value", "")) == status_id:
			n = maxi(n, int(eff.get("times", 1)))
	return n


## The effects a spend takes that hold once a round (`once`: "round"; the Honey Badger's Claw Instant the
## first time each turn, the Prairie Dog's first weapon strike on a Brittle foe Rapid, Ryan, 20
## November), read as the spend is aimed, before it lays anything; `face` is the entry as
## rewritten, `target` the foe it is aimed at. mark_once spends them for the round.
static func once_taken(u, face: Face, target = null) -> Array:
	var out: Array = []
	for pair in _taking_part(u, "static", face, target):
		if str(pair[0].get("once", "")) == "round" and str(pair[0].get("effect", "")) != "swap_and_act":
			out.append(pair)   # Workhorse II's swap is taken at a use's end, by the first use it fits (swap_and_act)
	return out


static func mark_once(u, taken: Array) -> void:
	for pair in taken:
		_once(u, pair[1], pair[0])


## Has this static effect of modifier `m` been taken this round (_once's mark stands)?
static func _once_marked(u, m, eff: Dictionary) -> bool:
	var mark := "once:%s:%s:%d" % [str(m.id), str(eff.get("trigger", "")), (m.effects as Array).find(eff)]
	for held in u.modifiers:
		if held.id == mark:
			return true
	return false


## A component's reach as it is right now: its own, unless a live set_reach holds. Static
## reach rules are read against the component itself (never against effective reach, which
## would loop), so they may key on the component (rolled, a tag) but not on reach. The first
## live modifier in override order (shortest scope, latest granted) wins.
static func effective_reach(u, face: Face) -> int:
	if face == null:
		return Face.Reach.NONE
	face = rewritten(u, face)
	if face.reach == Face.Reach.EVERY_FOE:
		return face.reach   # Every Foe is a targeting mode of its own (Ryan, 4 November): no passive turns it into Direct or Indirect
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("trigger", "")) != "static" or str(eff.get("effect", "")) != "set_reach":
				continue
			if str(eff.get("when", "")).begins_with("reach_"):
				continue
			if _holds(u, eff, face):
				var r := Face.reach_from_name(str(eff.get("value", "")))
				if r >= 0:
					return r
	return face.reach


## Keywords a live passive grants this component beyond its own (grant_keyword, static, its
## `when` honoured). An
## attack keyword lands on attacks only, a support keyword on a shield, vent or buff only, a spend
## keyword on anything; a keyword the component already carries is not granted twice.
static func granted_keywords(u, face: Face, target = null) -> Array[int]:
	var out: Array[int] = []
	if face == null or face.kind == Face.Kind.BLANK:
		return out
	for pair in _taking_part(u, "static", face, target):
		if str(pair[0].get("effect", "")) != "grant_keyword":
			continue
		var kw := Face.keyword_from_name(str(pair[0].get("value", "")))
		if kw <= 0 or face.has(kw) or out.has(kw):
			continue
		var fits := Face.ANY_KEYWORDS.has(kw) or (face.is_attack() != Face.SUPPORT_KEYWORDS.has(kw))
		if fits:
			out.append(kw)
	return out


## The numbers a live passive's grants give a numbered keyword on this component (`number` on a
## grant_keyword: the Cottonmouth's drum, Spread 1 at the front rank and Penetrate 1 at the back;
## Ryan, 28 October), keyword -> number, its `when` honoured as the grant's: the grant's number
## sets the component's own unless the grant `adds` (added_numbers): a branch's later step
## stating a keyword anew at its new number (the Hardlight Pulse's Chain 2, then 3). The drum's
## shots never meet it: the rewrite drops a piece's own Spread and Penetrate first (_rewrite), so
## its shape is always the grant's alone. A grant with no number gives none (an area keyword it adds then says one, as a
## synthetic entry does), and changes nothing on a keyword the component already carries.
static func granted_numbers(u, face: Face, target = null) -> Dictionary:
	var out := {}
	if face == null or face.kind == Face.Kind.BLANK:
		return out
	for pair in _taking_part(u, "static", face, target):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "grant_keyword" or not eff.has("number") or bool(eff.get("adds", false)):
			continue
		var kw := Face.keyword_from_name(str(eff.get("value", "")))
		if kw <= 0 or not Face.NUMBER_FIELDS.has(kw):
			continue
		out[kw] = maxi(int(out.get(kw, 0)), maxi(0, int(eff["number"])))
	return out


## The numbers a live grant adds to a numbered keyword's own (`adds` beside `number` on a
## grant_keyword: the Macaque's Beam Bazooka, Ryan, 19 November, "Each strike gains Spread 2 and
## Penetrate 2"; "Two spreads on the same weapon would combine"), keyword -> what every such grant
## adds, summed: a Spread 1 gun under it is a Spread 3, one with none a Spread 2. A grant that
## replaces (the drum's shape) is granted_numbers'.
static func added_numbers(u, face: Face, target = null) -> Dictionary:
	var out := {}
	if face == null or face.kind == Face.Kind.BLANK:
		return out
	for pair in _taking_part(u, "static", face, target):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "grant_keyword" or not bool(eff.get("adds", false)) or not eff.has("number"):
			continue
		var kw := Face.keyword_from_name(str(eff.get("value", "")))
		if kw <= 0 or not Face.NUMBER_FIELDS.has(kw):
			continue
		var fits := Face.ANY_KEYWORDS.has(kw) or (face.is_attack() != Face.SUPPORT_KEYWORDS.has(kw))
		if fits:
			out[kw] = int(out.get(kw, 0)) + maxi(0, int(eff["number"])) * weight(pair[1])
	return out


## The offhand's forms (the Macaque's, Ryan, 19 November): its passive's `offhand` effects, in
## their order, each later grant in a slot standing in the place of the one it replaces (a branch's
## step: the Beam Saber in the Beam Sword's), so the cycle keeps its order whatever is upgraded.
## Each is {name, description, riders}: what its chip says and the effects it carries.
static func offhand_forms(u) -> Array:
	var mods: Array = live(u)
	mods.sort_custom(func(a, b) -> bool: return a.seq < b.seq)   # in grant order: the passive's forms set the cycle, a step's take their slots
	var out: Array = []
	var at := {}
	for m in mods:
		for eff in m.effects:
			if str(eff.get("trigger", "")) != "static" or str(eff.get("effect", "")) != "offhand" or not _holds(u, eff, null):
				continue
			var slot := str(eff.get("slot", ""))
			if not slot.is_empty() and at.has(slot):
				out[int(at[slot])] = eff   # the later grant in the slot, in its place
				continue
			if not slot.is_empty():
				at[slot] = out.size()
			out.append(eff)
	return out


## The machine's offhand takes `form` up (one of offhand_forms): an Ability under the form's name
## and line, on no chip, carrying the form's riders as its own effects, which the pipeline reads as
## it reads any status's (side_strike, strike_again, self_status, grant_keyword), until the next
## form takes its place, each held to the machine's weapons (weapon_only; Ryan, 2 December: "I
## think weapon only"). A fight's: it goes when the fight ends.
static func hold_form(u, form: Dictionary) -> Modifier:
	var def: Dictionary = STATUS["offhand"]
	u.modifiers = u.modifiers.filter(func(m) -> bool: return m.id != "offhand")
	var riders: Array = []
	for r in (form.get("riders", []) if form.get("riders") is Array else []):
		if r is Dictionary:
			var held: Dictionary = (r as Dictionary).duplicate(true)
			held["weapon_only"] = true
			riders.append(held)
	var m := make({"id": "offhand", "name": str(form.get("name", status_name("offhand"))), "description": str(form.get("description", "")),
		"tags": def["tags"], "effects": riders}, SKIRMISH, "offhand:" + str(form.get("slot", form.get("id", ""))))
	if m == null:
		return null
	m.decay = DECAY_NONE
	return grant(u, m)


## The offhand's form up now: its name (the log's), "" for a machine with none.
static func held_form(u) -> String:
	for m in live(u):
		if m.id == "offhand":
			return m.name
	return ""


## The offhand's form up now as the player reads it on a weapon, [its name, its line]; empty for none.
static func held_form_line(u) -> Array:
	for m in live(u):
		if m.id == "offhand":
			return [m.name, m.description]
	return []


## The slot of the offhand's form up now (rifle, sword, shield: the place in its cycle a branch's
## form takes over), "" for none: what its model's held armament keys on (MechRig.holds_form).
static func held_slot(u) -> String:
	for m in live(u):
		if m.id == "offhand":
			return m.source.trim_prefix("offhand:")
	return ""


## The riders of the offhand's form up now, its effects in their order (side_strike, strike_again,
## self_status, grant_keyword): what the die's passive box shows the form giving. Empty for none.
static func held_riders(u) -> Array:
	for m in live(u):
		if m.id == "offhand":
			return m.effects.duplicate()
	return []


## What the rifle adds to every strike of an entry aimed at a foe (side_strike, static: the line
## frame's Beam Rifle, Ryan, 19 November: "Each strike also strikes the foe to the right for 2"):
## the number the foe to the right of its target takes, its own blow beside any area's ("Two spreads
## on the same weapon would combine, but the rifle buff is a different form"), summed over every
## live grant; 0 for none.
static func side_strike(u, face: Face, target = null) -> int:
	if face == null or not face.is_attack():
		return 0
	var n := 0
	for pair in _taking_part(u, "static", face, target):
		if str(pair[0].get("effect", "")) == "side_strike":
			n += maxi(0, int(pair[0].get("value", 0))) * weight(pair[1])
	return n


## What the sword adds after every strike of an entry aimed at a foe (strike_again, static: the line
## frame's Beam Sword, Ryan, 19 November: "After each strike, hit the target again for half of the
## strike's damage (rounded down)"; its Beam Saber's "for full damage"): the share of the strike's
## blow, in percent, its hit again carries, the most any live grant says; 0 for none.
static func strike_again(u, face: Face, target = null) -> int:
	if face == null or not face.is_attack():
		return 0
	var n := 0
	for pair in _taking_part(u, "static", face, target):
		if str(pair[0].get("effect", "")) == "strike_again":
			n = maxi(n, int(pair[0].get("value", 0)))
	return n


## The branch's steps taken on this piece (Ryan, 19 November, of an upgrade shown on the die: "I
## agree on the chevron"): every step a machine has picked with an effect scoped to the piece by
## `entry`, each once however many of its effects name it; a step on the passive alone is on no
## piece. The die and the codex draw a chevron for each beside the entry's place.
static func steps_on(u, face: Face) -> int:
	if face == null or face.component.is_empty() or face.kind == Face.Kind.BLANK:
		return 0   # an empty hardpoint or a dark entry's blank shows none
	var n := 0
	for m in u.modifiers:
		if m.source != "branch":
			continue
		for eff in m.effects:
			if eff is Dictionary and str(eff.get("entry", "")) == face.component:
				n += 1
				break
	return n


## The piece as its branch's steps make it, for the codex, which shows every piece at its own
## numbers: what the steps turn it into, its name (entry_name) and the status a buff grants in its
## own's place (buff_rewrite), and nothing a passive, a module or a fight adds. The piece itself
## when no step turns it into another.
static func upgraded_face(u, face: Face) -> Face:
	var named := entry_name(u, face)
	var buff_to := buff_rewrite(u, face)
	var formed := piece_form(u, face)   # a step that remakes the piece whole (the Prairie Dog's Disperser)
	if named.is_empty() and buff_to.is_empty() and formed == face:
		return face
	var c := formed.duplicate_face() if formed != face else face.duplicate_face()
	c.renamed = named
	if not buff_to.is_empty():
		c.buff_status = buff_to
	return c


## The name a live effect gives this piece (`name` on an effect scoped to it by `entry`: the line
## frame's Aile Booster as the Aile Blitzer or the Aile Assaulter, Ryan, 19 November: "I intended
## the gundam to change its equipment names for the booster and the offhand"; "the upgrade
## decisions should be represented on the die somehow"): the latest grant's, "" for its own.
static func entry_name(u, face: Face) -> String:
	if face == null or face.component.is_empty():
		return ""
	var out := ""
	var seq := -1
	for pair in _taking_part(u, "static", face):
		var eff: Dictionary = pair[0]
		if eff.has("name") and str(eff.get("entry", "")) == face.component and (pair[1] as Modifier).seq > seq:
			seq = (pair[1] as Modifier).seq
			out = str(eff["name"])
	return out


## The status a buff entry grants as its machine's live effects make it (buff_status, static, scoped
## to its piece by `entry`: the Aile Booster's branches, the Blitzer's Aile Blitz and the
## Assaulter's Aile Assault in the Aile Boost's place, Ryan, 19 November): the latest grant's, ""
## for the piece's own.
static func buff_rewrite(u, face: Face) -> String:
	if face == null or face.kind != Face.Kind.BUFF:
		return ""
	var out := ""
	var seq := -1
	for pair in _taking_part(u, "static", face):
		if str(pair[0].get("effect", "")) == "buff_status" and (pair[1] as Modifier).seq > seq:
			seq = (pair[1] as Modifier).seq
			out = str(pair[0].get("value", ""))
	return out if STATUS.has(out) else ""


## What a spend of this entry lays on its own machine, as [{status, stacks, per_foe, cap, (plus)},
## ...]: what the piece prints (Face.self_statuses: the Hardlight Pulse's Hardened Light, 18
## November) and what a live effect adds to it (self_status, static, scoped to its piece by
## `entry`, its `when` honoured: the Storm Petrel's branches; on every weapon and equipment it aims
## at a foe when it names no piece, the Macaque's offhand on its weapons alone: its Beam Shield's
## Armoured 2). Each
## status once: its stacks the most any grant says, a stack set for every foe the spend reached if
## any says per_foe, beside the flat stacks any `plus` says (the Beam Pavise's "Gain 1 Armoured,
## plus 1 Armoured for every foe struck"), and its cap the highest any names (0 for none), so a
## direction's step takes the piece's own grant further (Ryan, 18 November: "max stacks raised to
## 4"; "grants 1 Hardened Light per target hit instead of a flat 1. Max stacks raised to 5"). An
## attack's, or a buff's where an effect names its piece (the Aile Assaulter's Empowered, 19
## November: "Gain 1 Empowered"); the skirmish lays them once the spend is done (Skirmish._self_grants).
static func self_grants(u, face: Face, target = null) -> Array:
	var out: Array = []
	if face == null or face.kind == Face.Kind.BLANK:
		return out
	var attack := face.is_attack()
	var at := {}
	var grants: Array = []
	if attack:
		for g in face.self_statuses:
			grants.append(g)
	for pair in _taking_part(u, "static", face, target):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "self_status" or (not attack and str(eff.get("entry", "")).is_empty()):
			continue   # a rider on what it aims at foes rides no buff; a buff's own lay names its piece
		grants.append({"status": str(eff.get("status", "")), "stacks": int(eff.get("value", 1)), "per_foe": bool(eff.get("per_foe", false)), "cap": int(eff.get("cap", 0)), "plus": int(eff.get("plus", 0))})
	for g in grants:
		var id := str(g.get("status", ""))
		if not STATUS.has(id):
			continue
		var n := maxi(1, int(g.get("stacks", 1)))
		var each := bool(g.get("per_foe", false))
		var cap := maxi(0, int(g.get("cap", 0)))
		var plus := maxi(0, int(g.get("plus", 0)))
		if at.has(id):
			var have: Dictionary = out[int(at[id])]
			have["stacks"] = maxi(int(have["stacks"]), n)
			have["per_foe"] = bool(have["per_foe"]) or each
			have["cap"] = maxi(int(have["cap"]), cap)
			if plus > int(have.get("plus", 0)):
				have["plus"] = plus
		else:
			at[id] = out.size()
			var grant := {"status": id, "stacks": n, "per_foe": each, "cap": cap}
			if plus > 0:
				grant["plus"] = plus
			out.append(grant)
	return out


## A machine's shield breaks (Skirmish._note_break: a blow, the overheat, a shield cost, the
## reboot's drop): every status held until then goes whole (DECAY_BREAK: Hardened Light). The
## names of what went, for the log.
static func clear_on_break(u) -> Array[String]:
	var gone: Array[String] = []
	var keep: Array = []
	for m in u.modifiers:
		if m.decay == DECAY_BREAK:
			if not gone.has(m.name):
				gone.append(m.name)
			continue
		keep.append(m)
	u.modifiers = keep
	return gone


## The statuses this machine's live passives lay on one foe its blow reaches (lay_status on
## on_attack, its `when` read against that foe: the funnel-web's Ambush, 18 October), as
## [[status id, stacks a hit, damaging, stacks a hit while Overheated, once a spend], ...]: its
## `overheated` in place of `stacks` where the machine stands past its heat maximum as the rider
## lands (the Whip Scorpion's Incinerator, 24 November: "If Overheated, apply 2 Ablate Instead"),
## 0 where it names none; and whether it lays once a spend, on each Sprite's first hit (`once`
## "spend": the Incinerator's, the same day, "Resolve: Gain 1 heat and apply 1 Ablate. If
## Overheated, apply 3 Ablate instead"; "It should apply to everything hit, not just the target"). The skirmish asks once a foe at the spend,
## before any strike's riders land, and lays them on every strike that
## reaches the foe, one the spend fells too (the spend's order), a blow of nothing included,
## unless the effect asks for a weapon's hit (`damaging`, which its passive's text says: the
## Ambush's Vitriol, Ryan, 25 October); the bot asks the same. Nothing for a foe the condition
## rules out.
static func laid_statuses(u, face: Face, target) -> Array:
	var out: Array = []
	if face == null or not face.is_attack() or target == null:
		return out
	for pair in _taking_part(u, "on_attack", face, target):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "lay_status":
			continue
		var id := str(eff.get("value", ""))
		if not STATUS.has(id):
			continue
		out.append([id, maxi(1, int(eff.get("stacks", 1))) * int(pair[1].stacks), bool(eff.get("damaging", false)), maxi(0, int(eff.get("overheated", 0))) * int(pair[1].stacks), str(eff.get("once", "")) == "spend"])
	return out


## The heat each hit of this entry gives its machine (hit_heat on on_attack: the Whip Scorpion's
## Incinerator, Ryan, 24 November: "Resolve: For each hit, gain 1 heat and apply 1 Ablate"): its
## `value`, every Sprite hit, a debuff's and an area's included, Chain's ping none (no hit). `once_a_spend`
## asks for those that give it once a spend instead, with the spend's first hit (`once` "spend").
static func hit_heat(u, face: Face, target = null, once_a_spend: bool = false) -> int:
	var n := 0
	if face == null or not face.is_attack():
		return n
	for pair in _taking_part(u, "on_attack", face, target):
		if str(pair[0].get("effect", "")) == "hit_heat" and (str(pair[0].get("once", "")) == "spend") == once_a_spend:
			n += maxi(0, int(pair[0].get("value", 0))) * weight(pair[1])
	return n


## What this machine lays on a foe whose blow lands on it (on_struck lay_status: the echidna's
## Sonic Needles, Ryan, 20 November: "getting struck by one, grants that foe a stack"), as [status
## id, stacks] pairs: a blow's worth, whatever the blow dealt.
static func struck_lays(u) -> Array:
	var out: Array = []
	for pair in _taking_part(u, "on_struck", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "lay_status":
			continue
		var id := str(eff.get("value", ""))
		if STATUS.has(id):
			out.append([id, maxi(1, int(eff.get("stacks", 1))) * int(pair[1].stacks)])
	return out


## A machine's Sonic Needles as its live effects make them (needles, static: the echidna's, Ryan,
## 20 November): the status they lay, the stacks that bring the bolt (`at`), the bolt's Chain
## (`chain`) and the stacks a bolt leaves on its foe (`keeps`, none when absent or 0), each the
## latest grant's that names it (a step's: Chaos's, Ryan, 21 November, "reduce stacks to 1"); and
## `sap`, every grant's added (Spiker's "Affected unit deals -1 damage per stack with attacks").
## Empty for a machine that carries none.
static func needle_rule(u) -> Dictionary:
	var parts: Array = []
	for pair in _taking_part(u, "static", null):
		if str(pair[0].get("effect", "")) == "needles":
			parts.append(pair)
	if parts.is_empty():
		return {}
	parts.sort_custom(func(a, b) -> bool: return (a[1] as Modifier).seq < (b[1] as Modifier).seq)
	var out := {"at": 3, "chain": 0, "keeps": 0, "sap": 0}
	for pair in parts:
		var eff: Dictionary = pair[0]
		for k in ["status", "at", "chain", "keeps"]:
			if eff.has(k):
				out[k] = eff[k]
		out["sap"] = int(out["sap"]) + int(eff.get("sap", 0))
	if not STATUS.has(str(out.get("status", ""))):
		return {}
	# The count and the bolt's Chain are the needle status's own (27 November, his A).
	var own: Dictionary = STATUS[str(out["status"])]
	out["at"] = maxi(1, int(own.get("at", out["at"])))
	out["chain"] = int(own.get("chain", out["chain"]))
	return out


## The needle a rule lays (needle_rule), as the rule makes it: the status it names, and with a
## sap (the Spiker's second step) Sapped's two effects at that number a stack, so the foe's
## attacks deal less for every needle in it. What the needle says is its term's tip.
static func needle_spec(rule: Dictionary) -> Dictionary:
	var sid := str(rule.get("status", ""))
	if not STATUS.has(sid):
		return {}
	var spec: Dictionary = STATUS[sid].duplicate(true)
	var sap := int(rule.get("sap", 0))
	if sap > 0:
		spec["effects"] = [{"trigger": "on_attack", "effect": "add_damage", "value": -sap}, {"trigger": "static", "effect": "add_attack", "value": -sap}]
	return spec


## Does this foe conduct Chain: does it carry a status the engine tags conducts (Shocked, since 28
## October; a Sonic Needle, 20 November)? Read on the table, so a status restored from a save
## conducts as a fresh one does.
static func conducts(u) -> bool:
	return conducts_but(u, "")


## Does this foe conduct Chain by a status other than `but` (a Chain spend's own target, whose Shock
## the weapon's strike spends before the arcs: a needle in it still conducts)?
static func conducts_but(u, but: String) -> bool:
	for m in live(u):
		if m.stacks > 0 and m.id != but and (STATUS.get(m.id, {}).get("tags", []) as Array).has("conducts"):
			return true
	return false


## Does any live passive of this machine read a foe's intent on it (a `when` of
## target_no_intent)? The screen's predator sense shows for such a machine alone. With `face`,
## only a rule that entry's hit sets off: one that asks for a weapon's hit (`damaging`, the
## Ambush's Vitriol) passes a debuff by.
static func reads_intent(u, face: Face = null) -> bool:
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("when", "")) == "target_no_intent" and (face == null or face.is_weapon() or not bool(eff.get("damaging", false))):
				return true
	return false


## The component as it is right now for this machine: its own entry, unless a live passive
## changes its reach or grants it a keyword, in
## which case a copy carrying all of it. What the resolver spends, the bot weighs and the
## screen draws; the die keeps the real one. `carried`, the piece its use carries in (rewritten).
static func effective_face(u, face: Face, target = null, carried: Face = null) -> Face:
	if face == null:
		return null
	if face.printed != null:
		face = face.printed   # an entry already made effective starts again from its printed self (Face.printed)
	var own := piece_form(u, face)   # the piece as it prints itself, or as its step remakes it: what its chips wear as their own
	var base := rewritten(u, face, carried)
	var r := effective_reach(u, face)
	var granted := granted_keywords(u, base, target)
	if not base.during.is_empty() and has(u, base.during):
		for kw in base.during_keywords:
			if not base.has(kw) and not granted.has(kw):
				granted.append(kw)   # what the piece gains while its machine carries a status, its own rule (Face.during: the Knuckles of Fury's Instant during Rage)
	var numbers := granted_numbers(u, base, target)
	# A numbered grant on a keyword the entry already carries sets its number (a step's Chain 3 over its Chain 2).
	var raised := {}
	for kw in numbers.keys():
		if base.has(kw) and int(numbers[kw]) != base.number_of(kw):
			raised[kw] = numbers[kw]
	var split := split_of(u, base) if base.split <= 1 else 1   # never twice: an entry already split stays as it is
	# The primers (Ryan, 2 November; as keywords since 3 November: "a multi-hit weapon with Shock
	# would apply it after both hits ... Cryo should work the same way, resulting in 2
	# applications"): while the machine carries Charged its weapons fire with Shock, while it
	# carries Supercooled with Cryo and while it carries Primed with Ablate (15 November), one
	# more a strike on each foe hit; the skirmish spends a stack of each a weapon fired
	# (Skirmish._spend_primers). Equipment carries none of them.
	var primed_shock := base.is_weapon() and stacks_of(u, "charged") > 0 and not base.has(Face.Keyword.SHOCK)
	var primed_cryo := base.is_weapon() and stacks_of(u, "supercooled") > 0
	var primed_ablate := base.is_weapon() and stacks_of(u, "primed") > 0
	var overdrive := stacks_of(u, "max_overdrive") if base.is_weapon() else 0   # Maximum Overdrive: every stack as Ablate on the use's target, once (Ryan, 7 December)
	# A weapon's blows ignoring armour by a state its machine carries (the Wild Boar's Juggernaut
	# Drive, a written rule since 15 November, no keyword): a weapon alone.
	var unarmours := base.is_weapon() and not base.ignores_armour and grants_ignore_armour(u, base, target)
	var unbarriers := base.is_weapon() and not base.ignores_barrier and grants_ignore_barrier(u, base, target)   # past a Barrier by a state its machine carries (the Cassowary's Deadeye I)
	# Damage past a kill spilling behind by a rule its machine wears (the Overrun Gearing's, a
	# module's; a written rule since 15 November, no keyword): every entry aimed at a foe.
	var spills := base.is_attack() and not base.spills and grants_spill(u, base, target)
	# What its spend lays on its own machine, by an upgrade's branch (self_status: the Storm
	# Petrel's lure, 17 November), the copy's to carry, never the die's.
	var grants := self_grants(u, base, target)
	var regranted := grants != base.self_statuses   # a branch takes the piece's own grant further, or adds one
	var more := power_added(u, base, target)   # a branch's raise of the piece's own number (the Buzzard's Burst)
	var added := added_numbers(u, base, target)   # a grant adding to a numbered keyword's own (the Beam Bazooka's Spread 2 on a Spread gun)
	var buff_to := buff_rewrite(u, base)   # a branch's status in the piece's own's place (the Aile Booster's Blitzer)
	var named := entry_name(u, base)   # the name a branch's step gives the piece (the Aile Blitzer)
	# A weapon that empties the hopper strikes once for every Ore it holds (the Bullion Fragmenter).
	var ore := stacks_of(u, "hopper") if base.empties_hopper else -1
	# Caustic Coating (the Cottonmouth's Stalker I, Ryan, 28 November): the armour its weapon's hits
	# pierce, a point a stack, and what each adds where none is left (Foe.armour_for, Effects.attack).
	var pierced := armour_pierced(u, base, target)
	var bare := bare_bonus_of(u, base, target)
	# A reach over every foe carries no area (the rules' Every Foe): the drum's shape and a piece's
	# own Spread and Penetrate fall away when a passive turns its shots on every foe (Spitter II).
	var unshaped := r == Face.Reach.EVERY_FOE and (base.has_area() or granted.has(Face.Keyword.CLEAVE) or granted.has(Face.Keyword.PENETRATE))
	if base == face and r == face.reach and granted.is_empty() and raised.is_empty() and split <= 1 and not primed_shock and not primed_cryo and not primed_ablate and overdrive <= 0 and not unarmours and not unbarriers and not spills and not regranted and more == 0 and added.is_empty() and buff_to.is_empty() and named.is_empty() and ore < 0 and pierced == 0 and bare == 0 and not unshaped:
		return face
	var c := base.duplicate_face() if base == face else base
	_mark_sources(u, c, own, base, granted, raised, added, target)
	c.reach = r
	for kw in granted:
		c.add_keyword(kw)
		if numbers.has(kw):
			c.set_number(kw, int(numbers[kw]))   # the grant's own number (the drum's Spread 1)
	for kw in raised.keys():
		c.set_number(kw, int(raised[kw]))
	for kw in added.keys():
		var had := int(numbers.get(kw, base.number_of(kw)))   # its own, or what a replacing grant sets it to; nothing on a keyword it lacks
		c.add_keyword(kw)
		c.set_number(kw, had + int(added[kw]))
	if not buff_to.is_empty():
		c.buff_status = buff_to
	if not named.is_empty():
		c.renamed = named
	if primed_shock:
		c.add_keyword(Face.Keyword.SHOCK)
		c.keyword_from[Face.Keyword.SHOCK] = "buff"   # a primer is a buff: its keyword's chip green, a printed one it adds to turned green too
	if primed_cryo:
		var frosted := c.has(Face.Keyword.CRYO)   # one more a strike on a Cryo gun; Cryo 1 on any other
		c.add_keyword(Face.Keyword.CRYO)
		c.cryo = c.cryo + 1 if frosted else maxi(1, c.cryo)
		c.keyword_from[Face.Keyword.CRYO] = "buff"
	if primed_ablate:
		var lit := c.has(Face.Keyword.ABLATE)   # one more a strike on an Ablate gun; Ablate 1 on any other
		c.add_keyword(Face.Keyword.ABLATE)
		c.ablate = c.ablate + 1 if lit else maxi(1, c.ablate)
		c.keyword_from[Face.Keyword.ABLATE] = "buff"
	if overdrive > 0:
		c.overdrive = overdrive
	if split > 1:
		c.strikes = maxi(1, c.strikes) * split
		c.split = split
	if unarmours:
		c.ignores_armour = true
		c.rule_from["ignores_armour"] = effect_source(u, "ignore_armour", base, target)
	if unbarriers:
		c.ignores_barrier = true
		c.rule_from["ignores_barrier"] = effect_source(u, "ignore_barrier", base, target)
	if spills:
		c.spills = true
		c.rule_from["spills"] = effect_source(u, "spillover", base, target)
	if regranted:
		c.self_statuses = grants
		c.rule_from["self_statuses"] = effect_source(u, "self_status", base, target)   # a branch taking the piece's own grant further, or adding one
	if more != 0:
		c.power = maxi(0, c.power + more)
	if ore >= 0:
		c.strikes = maxi(1, ore) * (c.split if c.split > 1 else 1)
	if pierced > 0:
		c.pierces = pierced
	if bare > 0:
		c.bare_bonus = bare
	if unshaped:
		c.remove_keyword(Face.Keyword.CLEAVE)
		c.remove_keyword(Face.Keyword.PENETRATE)
	c.printed = face
	return c


## Whence a modifier's change to an entry comes, as the die's chips wear it (Ryan, 9 December: "So
## Primed would add a green ablate to a component, or colour an existing ablate green since its
## adding to it"): a buff's "buff", a debuff's "debuff", anything else "ability" (a passive, a
## module, an upgrade's step, an offhand's form, a state its machine is in).
static func source_of(m) -> String:
	var k := status_kind(str(m.id))
	return k if k == "buff" or k == "debuff" else "ability"


## The source of the live effect named `effect` that holds for this entry (source_of), the first in
## the order live() resolves them; "ability" where none is found (Juggernaut's own rule, a state its
## machine is in).
static func effect_source(u, effect: String, face: Face, target = null) -> String:
	for pair in _taking_part(u, "static", face, target):
		if str(pair[0].get("effect", "")) == effect:
			return source_of(pair[1])
	return "ability"


## What the entry in use `c` carries that its piece `own` does not print, by its source (Face.keyword_from,
## Face.rule_from): a keyword a grant adds or numbers, by its grant's source; one a merge carries in
## or a state adds (a carried piece's, Spitter I's; Rage's Instant), the machine's own; a rule the
## same. The primers are the caller's, laid after (green, over any other).
static func _mark_sources(u, c: Face, own: Face, base: Face, granted: Array, raised: Dictionary, added: Dictionary, target) -> void:
	var by := {}
	for pair in _taking_part(u, "static", base, target):
		if str(pair[0].get("effect", "")) != "grant_keyword":
			continue
		var kw := Face.keyword_from_name(str(pair[0].get("value", "")))
		if kw > 0 and not by.has(kw):
			by[kw] = source_of(pair[1])
	for kw in base.keywords:
		if own == null or not own.has(kw):
			c.keyword_from[kw] = by.get(kw, "ability")   # a carried piece's keyword: the passive that carries it in
	for line in base.extra_lines:
		c.keyword_from[int(line.get("keyword", 0))] = "ability"   # a merge's further line of a keyword it carries: the keyword added to
	for kw in granted:
		c.keyword_from[kw] = by.get(kw, "ability")   # Rage's Instant, a state's: the machine's own
	for kw in raised.keys():
		c.keyword_from[kw] = by.get(kw, "ability")
	for kw in added.keys():
		c.keyword_from[kw] = by.get(kw, "ability")
	var printed: Array[String] = own.rule_kinds() if own != null else []
	for k in base.rule_kinds():
		if not printed.has(k):
			c.rule_from[k] = "ability"   # a rule a merge carries in (Spitter I's)


## Does a live effect carry the machine's last used component into its use (carry_last, static: the
## Cottonmouth's Spitter I, Ryan, 28 November; Skirmish.carried_from)?
static func carries_last(u) -> bool:
	return any_of(u, "static", "carry_last")


## The strikes a weapon's use makes where only its target would be hit (alone_strikes, static: the
## Cottonmouth's Stalker II, Ryan, 28 November, "fire as 3x3 instead"), the largest grant's; 0 for none.
static func alone_strikes(u, face: Face, target = null) -> int:
	return most_of(u, "static", "alone_strikes", face, target)


## What a use whose shape is the other of the last use's gains its machine (shape_switch, static: the
## Cottonmouth's Stalker I, Ryan, 28 November, "gain 1 Caustic Coating"), as [status id, stacks].
static func shape_switch_grants(u) -> Array:
	var out: Array = []
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) == "shape_switch":
			out.append([str(eff.get("value", "")), maxi(1, int(eff.get("stacks", 1))) * weight(pair[1])])
	return out


## The armour a weapon's hits pierce (pierce_armour, static: Caustic Coating's, the Cottonmouth's
## Stalker I, Ryan, 28 November: "Ignore 1 armour per stack"), a point a stack, its `when` honoured.
static func armour_pierced(u, face: Face, target = null) -> int:
	if face == null or not face.is_weapon():
		return 0
	var n := 0
	for pair in _taking_part(u, "static", face, target):
		if str(pair[0].get("effect", "")) == "pierce_armour":
			n += maxi(0, int(pair[0].get("value", 0))) * weight(pair[1])
	return n


## What each hit of a weapon adds on a foe its pierce leaves no armour (bare_bonus, static: Caustic
## Coating's "Then, if no armour remains, +2 damage"), once whatever the stacks: the largest grant's.
static func bare_bonus_of(u, face: Face, target = null) -> int:
	if face == null or not face.is_weapon():
		return 0
	return most_of(u, "static", "bare_bonus", face, target)


## What a live effect adds to a weapon's own printed number (add_power, static, scoped to its piece
## by `entry`: the Buzzard's Burst branch, Ryan, 18 November, "better base damage"): its base before
## any buff, so the foes its area reaches take their shape's printed number as ever.
static func power_added(u, face: Face, target = null) -> int:
	if face == null or not face.is_weapon():
		return 0
	return sum_of(u, "static", "add_power", face, target)


## Does this weapon's Penetrate Suppress the Sprite it reaches (penetrate_suppress, static: the Wild
## Boar's Unstoppable II, Ryan, 3 December: "Weapons gain: Suppress targets hit with Penetrate"; his
## of the same day, "only the target hit with the penetrate portion, yes, so only the back rank guy")?
static func penetrate_stuns(u, face: Face, target = null) -> bool:
	return face != null and face.is_weapon() and any_of(u, "static", "penetrate_suppress", face, target)


## Does a live effect make this weapon's blows ignore armour (ignore_armour, static, its `when`
## honoured: the Wild Boar's Juggernaut, its ability's own rule)?
static func grants_ignore_armour(u, face: Face, target = null) -> bool:
	return any_of(u, "static", "ignore_armour", face, target)


## Does a live effect make this weapon's blows pass a Barrier (ignore_barrier, static, its `when`
## honoured: the Cassowary's Deadeye I, "Ignore Armour and Barrier")?
static func grants_ignore_barrier(u, face: Face, target = null) -> bool:
	return any_of(u, "static", "ignore_barrier", face, target)


## Does a live effect make this entry's damage past a kill spill into the foe behind (spillover,
## static, its `when` honoured: the Overrun Gearing's)?
static func grants_spill(u, face: Face, target = null) -> bool:
	return any_of(u, "static", "spillover", face, target)


## An entry spent at a foe as a live rewrite fires it (the Cottonmouth's Adaptive Munitions Drum,
## Ryan's go of 19 October): every weapon and debuff leaves as the drum's shot, its number flat, its reach and its heat
## the rewrite's, one blow, its tag added, and its keywords, rules and other tags kept but its own
## Spread and Penetrate (the drum's shape is the shot's whole). Any other entry, or none, is the
## face itself. Read first, under every other passive's change. `carried` is the piece a use
## carries in (Spitter I's, Skirmish.carried_from): a weapon or a debuff, appended as its form to a
## use that fires as a weapon, every match merged (Face.merge_from), before the drum makes it the shot.
static func rewritten(u, face: Face, carried: Face = null) -> Face:
	face = piece_form(u, face)
	if face == null or not face.is_attack():
		return face
	var shot := _drum(u, face)
	# Spitter I's carry ("Weapons Gain: If the last used component was a weapon or debuff, and had a
	# different name than this component, add its keywords and unique effects to this one"): onto a
	# use that fires as a weapon, the drum's shot of a debuff among them, merged in before the drum
	# makes it the shot.
	var from := piece_form(u, carried)
	if from != null and from.is_attack() and shot.is_weapon():
		face = face.duplicate_face()
		face.merge_from(from)
		shot = _drum(u, face)
	return shot


## The entry as a live rewrite fires it (rewrite_weapon, the drum's), or the entry itself. Read alone,
## never through every static effect's gate: a reach condition asks the reach, and the reach asks
## this (so a rewrite never keys on reach, as set_reach never does).
static func _drum(u, face: Face) -> Face:
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("trigger", "")) != "static" or str(eff.get("effect", "")) != "rewrite_weapon":
				continue
			if str(eff.get("when", "")).begins_with("reach_") or not _holds(u, eff, face):
				continue
			return _rewrite(face, eff)
	return face


## The piece as a branch's step remakes it whole (piece_form, static, scoped to its piece by
## `entry`, its new entry in `face`: the Prairie Dog's Flakshot Spreader as its Disperser or its
## Repeater, Ryan, 20 November), the latest grant's; the piece itself when none holds. The die
## keeps the piece as printed; the entry as spent, read and shown is the form.
static func piece_form(u, face: Face) -> Face:
	if face == null or face.component.is_empty() or face.kind == Face.Kind.BLANK:
		return face
	var best: Dictionary = {}
	var seq := -1
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("trigger", "")) != "static" or str(eff.get("effect", "")) != "piece_form" or str(eff.get("entry", "")) != face.component:
				continue
			if eff.get("face") is Dictionary and m.seq > seq:
				seq = m.seq
				best = eff["face"]
	if best.is_empty():
		return face
	var c := Face.from_dict(best)
	c.component = face.component
	c.fixed = face.fixed
	c.tags = face.tags.duplicate()
	return c


## The name a branch's step gives the piece it remakes (piece_form's `name`, the latest grant's: the
## Obliterator's Heliographic Doom Ray), "" where none does.
static func form_name(u, piece: String) -> String:
	var best := ""
	var seq := -1
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("trigger", "")) == "static" and str(eff.get("effect", "")) == "piece_form" and str(eff.get("entry", "")) == piece and m.seq > seq:
				seq = m.seq
				best = str(eff.get("name", ""))
	return best


## The drum's shot from a weapon or a debuff and the rewrite that fires it.
static func _rewrite(face: Face, eff: Dictionary) -> Face:
	var c := face.duplicate_face()
	c.power = maxi(0, int(eff.get("value", c.power)))
	var rr := Face.reach_from_name(str(eff.get("reach", "")))
	if rr > 0:
		c.reach = rr
	c.heat = maxi(0, int(eff.get("heat", c.heat)))
	c.strikes = 1
	# The drum's shape is the shot's whole (Ryan, 28 October: "it forces the weapon into its own shape";
	# 29 November: "the drum should always be ignoring those"): a piece's own Spread and Penetrate fall
	# away, and the drum's grants lay its shape by the rank aimed at.
	c.remove_keyword(Face.Keyword.CLEAVE)
	c.remove_keyword(Face.Keyword.PENETRATE)
	var tag := str(eff.get("tag", ""))
	if not tag.is_empty() and not c.tags.has(tag):
		c.tags.append(tag)
	return c


## Does a gated keyword land on this foe (the stock pass's engine, 22 October)? A keyword with
## no gate always does; a gated one (the face's `gates`, keyword name to condition) where the
## condition holds on the foe, read through the effects' conditions with the foe in hand; one with
## further lines (a merge's, Face.extra_lines) where any of its lines would. The spend reads it
## before its own riders, so a gate never opens on what the same spend lays.
static func gate_holds(u, f: Face, kw: int, foe) -> bool:
	return f == null or not f.has(kw) or landing_face(u, f, foe).has(kw)


## The entry as its keywords land on this foe: itself where none carries a condition; else a copy,
## each keyword at the sum of its lines whose condition holds there (its own line and a merge's
## further ones, Face.keyword_lines), gone where none does, and no condition left on it. The hit
## judges it once, before it lands (Skirmish._judge), so a use never opens its own gate.
static func landing_face(u, f: Face, foe) -> Face:
	if f == null or (f.gates.is_empty() and f.extra_lines.is_empty()):
		return f
	var sums := {}
	for line in f.keyword_lines():
		var k := int(line["keyword"])
		if (line["gate"] as Dictionary).is_empty() or _holds(u, line["gate"], f, foe):
			sums[k] = int(sums.get(k, 0)) + int(line["number"])
	var c := f.duplicate_face()
	for k in f.keywords:
		if not sums.has(k):
			c.remove_keyword(k)
		elif Face.NUMBER_FIELDS.has(k):
			c.set_number(k, int(sums[k]))
	c.gates = {}
	c.extra_lines = []
	return c


## A gate in words, for the hold's line ("on a foe carrying Brittle").
static func gate_text(g) -> String:
	if not (g is Dictionary):
		return ""
	match str(g.get("when", "")):
		"target_status":
			var st := str(g.get("status", ""))
			if st.is_empty():
				return Templates.say("gate.any_status")
			return Templates.say("gate.status", {"status": str(status_name(st)), "n": maxi(1, int(g.get("stacks", 1)))})
		"target_rank":
			var rank := str(g.get("rank", "front"))
			return Templates.say("gate.rank", {"rank": Templates.say("rank." + rank) if Templates.has("rank." + rank) else rank})
		"target_no_intent":
			return Templates.say("gate.no_intent")
	return str(g.get("when", ""))


## Does a foe carry a status the team put on it (TEAM_MARKS)? Numbed and its own buffs
## never count.
static func carries_status(f, which: String = "") -> bool:
	for m in live(f):
		if (which.is_empty() and TEAM_MARKS.has(m.id)) or (not which.is_empty() and m.id == which):
			return true
	return false


## The Paradox meter a machine runs (the Baboon's Pocket Paradox, a meter since 10 October,
## Ryan): [stacks of Paradox a foe gains each time it gains another status, the count that
## knocks it out], or [0, 0] for none. Several effects add their stacks; the count is Paradox's
## own (its status's `count`, 27 November: a status's numbers are its own).
static func paradox(u) -> Array[int]:
	var adds := 0
	for pair in _taking_part(u, "on_foe_status", null):
		if str(pair[0].get("effect", "")) == "paradox":
			adds += int(pair[1].stacks)
	if adds <= 0:
		return [0, 0] as Array[int]
	return [adds, maxi(1, int(STATUS["paradox"].get("count", 5)))] as Array[int]   # the count is Paradox's own (27 November)


## Stacks a status this machine applies gains from its passives (add_stacks on on_stack;
## the Stingray's Exothermic Suite, 2 October): `value` per stack of the passive, times
## the machine's heat over `per_heat` when the effect carries one. It reads any stack the
## machine applies, on a foe, an ally or itself (an ablate, a buff, a devour), never Numbed,
## which is exempt from every interaction but suppress and its own decay (Ryan, 2 October:
## a touchable stun resist is where other games' combat loops broke).
static func extra_stacks(u, status_id: String, heat: int) -> int:
	if status_id == "numbed" or is_single(status_id):
		return 0   # Numbed is exempt from every interaction; a single status has no second stack to gain
	var n := 0
	for pair in _taking_part(u, "on_stack", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "add_stacks":
			continue
		var v: int = int(eff.get("value", 0)) * weight(pair[1])
		var per := int(eff.get("per_heat", 0))
		n += v * int(maxi(0, heat) / per) if per > 0 else v
	return maxi(0, n)


## What a foe's blows are multiplied by from its statuses (multiply_attack, static: no status in the
## table carries one now, though a save may), each status once, so a timer's clock never compounds it;
## Foe.damage_of rounds the blow down after its adds.
static func foe_attack_scale(f) -> float:
	var k := 1.0
	for pair in _taking_part(f, "static", null):
		if str(pair[0].get("effect", "")) == "multiply_attack":
			k *= float(pair[0].get("value", 1.0))
	return k


## What a foe's blows gain from its statuses (add_attack, static; a Empowered foe), per stack.
static func foe_attack_bonus(f) -> int:
	return sum_of(f, "static", "add_attack")


## What a foe's armour gains from its statuses (add_stat armour, static; a braced foe), per
## stack. A foe has no base dictionary, so this is its half of `stat`.
static func foe_armour_bonus(f) -> int:
	return sum_of(f, "static", "add_stat", null, null, true, {"stat": "armour"})


## The form a machine seals into (seal_form, static; the Polar Bear's Lockdown, 20 October):
## {"armour": the armour Sealed grants, "heat": what it runs hotter at the end of each turn}, the
## status's own numbers (23 November), when a live passive lets the machine seal, else empty.
static func seal_form(u) -> Dictionary:
	if not any_of(u, "static", "seal_form"):
		return {}
	return {"armour": status_value_static("sealed", "add_stat"), "heat": int(STATUS["sealed"].get("seal_heat", 0))}


## The value a status's static effect of this name carries (Sealed's armour).
static func status_value_static(status_id: String, effect: String) -> int:
	for eff in STATUS.get(status_id, {}).get("effects", []):
		if str(eff.get("trigger", "")) == "static" and str(eff.get("effect", "")) == effect:
			return int(eff.get("value", 0))
	return 0


## The Buzzard's zap (shield_zap, static; Ryan, 11 November: "spend X shield and add it to the
## attack", "Automatically paid"; 18 November: "Put the bonus damage where Empowered goes in the
## damage calculation"): what each weapon it fires at a foe pays in shield, `cost`, and adds to its
## every blow, `value`, as {cost, damage}, or {} for an entry that pays none: equipment, and a gun
## that fires the whole shield (the Shield-burner Cannon, which leaves nothing to pay). A later grant
## in the same slot replaces the passive's (its Sustain branch's 3); otherwise the most of each.
static func zap_of(u, face: Face) -> Dictionary:
	if face == null or not face.is_weapon() or face.spends_shield:
		return {}
	var cost := 0
	var damage := 0
	for pair in _taking_part(u, "static", face):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) == "shield_zap":
			cost = maxi(cost, int(eff.get("cost", 0)))
			damage = maxi(damage, int(eff.get("value", 0)) * weight(pair[1]))
	return {"cost": cost, "damage": damage} if cost > 0 and damage > 0 else {}


static func is_sealed(u) -> bool:
	for m in u.modifiers:
		if m.id == "sealed" and m.stacks > 0:
			return true
	return false


## Whether no hunter ever picks this machine as its prey (never_hunted, static; the Prairie
## Dog's, bible section 7, the cars).
static func never_hunted(u) -> bool:
	return any_of(u, "static", "never_hunted")


## Actions a turn on the battlefield this machine has past the one every machine has
## (extra_action, static; the Dingo's second, bible section 7, the cars): a move and a fight
## opened, twice. Never a second spend in a skirmish: inside a fight it acts once a round, like
## any machine (Ryan, 13 November: "Dingo doesn't act twice"; his line for it, "May move and act
## twice during each turn of the map phase").
static func extra_actions(u) -> int:
	return maxi(0, sum_of(u, "static", "extra_action"))


## The machine has just lost hull to a blow, a bite or its own overheat: every on_hull_damage
## passive fires (the Nemesis's Crucible). Returns the names of the
## statuses granted, for the log; shield and vent from it are the caller's to apply.
static func hull_damaged(u) -> Dictionary:
	return fire(u, "on_hull_damage")


## A blow of the machine's weapon on a foe that the foe's armour or Barrier took whole (on_blocked;
## the Nemesis's rage, Ryan, 11 November: "getting its attacks completely blocked gives 2 rage",
## per blow: "every foe hit needs sufficient armour, or multiple barriers, to farm rage from every
## hit"): fired once a blow.
static func blow_blocked(u) -> Dictionary:
	return fire(u, "on_blocked")


## An event on a machine (on_skirmish_start as the fight begins, on_shield_gain and
## on_heat_gain as the gauges move, on_hull_damage on a hit): every
## passive on that trigger fires. `amount` is what the event carried (the shield or heat
## gained). Returns {shield, vent, statuses}: shield to gain and heat to shed,
## for the caller to apply where the gauges live, and the names of the statuses granted
## (stack_status: its `stacks`, one by default, for the skirmish or the scope the status names,
## decaying as the status says, never past its `cap` when it names one, a store's), on `onto`
## when it is given (the ally an on_shield_granted passive shields) and on the machine itself
## otherwise. A stack_status may count its grant off another status the machine carries
## (`per_stack`, in steps of `stack_step`: the Ammit's flare, an Empowered for every five Essence,
## nothing under five). How often a trigger fires is the trigger's own and never an effect's
## option: a kill's once an attack that killed, however many fell; a foe killed's once for each
## foe that falls, its caller firing it a foe at a time (a flag that chose between the two stood
## for a day, legal on one trigger only; Ryan, 12 November: "Makes no sense").
## Nothing here can fire itself: a shield gained here grants no more shield, heat shed here
## grants no heat. `face` is the entry a use's trigger (on_use) fires for, so an effect scoped to a
## piece (`entry`) fires for that piece's uses alone; null for any other trigger.
static func fire(u, trigger: String, amount: int = 0, onto = null, face: Face = null) -> Dictionary:
	var out := {"shield": 0, "vent": 0, "pull": 0, "heat": 0, "rerolls": 0, "statuses": [] as Array[String], "cleansed": [] as Array[String]}
	for pair in _taking_part(u, trigger, face):
		var eff: Dictionary = pair[0]
		# An effect that fires once a round (its `once`: "round"; the Skua's stack of Ricochet for
		# damaging a foe, Ryan, 11 November: "once per turn"): a mark on the unit says it has,
		# gone at the round's tick (_once).
		if str(eff.get("once", "")) == "round" and not _once(u, pair[1], eff):
			continue
		var v: int = int(eff.get("value", 0)) * weight(pair[1])
		match str(eff.get("effect", "")):
			"add_shield":
				out["shield"] += v
			"shield_per_heat":
				# Shield for every point of heat gained (the Storm Petrel's Hardlight Generator since 17
				# November, Ryan: "gaining shield when it gains heat is a really solid hook"; "I did mean
				# any source"): the trigger's amount, the points the gauge just climbed.
				out["shield"] += v * maxi(0, amount)
			"refill_shield":
				# The shield back whole (the Kite's kill, Ryan, 11 November: "kills recharge it's
				# shield completely"): what it is short of its maximum, no more.
				out["shield"] += maxi(0, int(u.shield_max) - int(u.shield))
			"vent_heat":
				out["vent"] += v
			"cleanse_self":
				# Cleanse on itself (the Wild Boar's Unstoppable I, Ryan, 3 December: "When gained, Cleanse
				# self"): every Debuff a Sprite laid, gone; their names for the caller's line.
				for gone in cleanse(u):
					if not (out["cleansed"] as Array).has(gone):
						(out["cleansed"] as Array).append(gone)
			"gain_rerolls":
				# Rerolls for the team (the Clydesdale's Versatile II, Ryan, 2 December: "Turn Start: Gain 1
				# Reroll"; the Cassowary's Quickdraw I on its Negentropy Spinner's Resolve, 18 December), the
				# round's like any other, for the caller to add.
				out["rerolls"] += v
			"gain_heat":
				# Heat for a blow (the Nemesis's Crucible Capacitor since 23 November, Ryan: "change rage
				# into simply generating heat, using the same rules as rage generation"): what the
				# caller lays on the machine through the heat path.
				out["heat"] += v
			"pull_heat":
				# The Puffin's pull (Ryan, 11 November: "Using an equipment on an ally moves some of its
				# heat to the Puffin"; 5 December, "it moves 6 instead"): the most of the ally's heat it
				# takes onto itself, for the caller to move; the whole of it where the effect says all
				# (the Puffin's Heatsink, 5 December).
				if bool(eff.get("all", false)):
					out["pull"] = PULL_ALL
				elif int(out["pull"]) < PULL_ALL:
					out["pull"] += v
			"stack_status":
				var id := str(eff.get("value", ""))
				if STATUS.has(id):
					var who = u if onto == null else onto
					var n := maxi(1, int(eff.get("stacks", 1))) * int(pair[1].stacks)
					# Counted off a status the machine itself carries (the Ammit's flare, 12 November):
					# its stacks for every `stack_step` of `per_stack` held, rounded down.
					if eff.has("per_stack"):
						n *= stack_steps(u, eff)
					# A store's cap (the Nemesis's rage, five; Ryan, 22 October): it banks no more. An
					# effect that names none fills up to the most its store holds (the Cassowary's Roll
					# line to its Spun Up's six).
					if int(eff.get("cap", 0)) > 0:
						n = mini(n, int(eff["cap"]) - banked(who, id))
					elif (STATUS[id].get("tags", []) as Array).has("store") and store_cap(who, id) > 0:
						n = mini(n, store_cap(who, id) - banked(who, id))
					if n > 0:
						# A machine's Regenerating is the status in a machine's words, shield (the Buzzard's
						# Sustain, 18 November); a foe's is hit points.
						var def: Dictionary = regenerating_mech() if id == "regenerating" and not (who is Foe) else STATUS[id]
						var m := stack(who, def, status_scope(def), "passive:" + str(pair[1].id), n)
						if m != null and not (out["statuses"] as Array).has(m.name):
							(out["statuses"] as Array).append(m.name)
	return out


## The steps an effect scaled by a status is worth right now (`per_stack`, with `stack_step` the
## stacks a step takes, one when it says none): how many whole steps of the status the machine
## carries. The Ammit's flare is a stack of Empowered a step of five Essence.
static func stack_steps(u, eff: Dictionary) -> int:
	return int(stacks_of(u, str(eff.get("per_stack", ""))) / step_of(eff))


## The step an effect scaled by a status counts it in: the status's own `step` where it has one
## (Essence's five, 27 November: a status's numbers are its own), else the effect's `stack_step`,
## else 1.
static func step_of(eff: Dictionary) -> int:
	var own = STATUS.get(str(eff.get("per_stack", "")), {}).get("step", null)
	return maxi(1, int(own) if own != null else int(eff.get("stack_step", 1)))


## What this machine's passives would grant it of `status_id` on `trigger` as it stands, a count
## read and nothing granted: the stacks a flare is worth now (the Ammit's, off its Essence), for the
## die, the bot and the codex: one firing of the trigger.
static func would_stack(u, trigger: String, status_id: String) -> int:
	var total := 0
	for pair in _taking_part(u, trigger, null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "stack_status" or str(eff.get("value", "")) != status_id:
			continue
		var n := maxi(1, int(eff.get("stacks", 1))) * int(pair[1].stacks)
		if eff.has("per_stack"):
			n *= stack_steps(u, eff)
		total += maxi(0, n)
	return total


## The counts this machine's passives bank as foes fall in its fight (on_foe_killed's
## stack_status: the Ammit's Essence), by status id: what a debug switch fills and a pose shows.
static func kill_counts(u) -> Array:
	var out: Array = []
	for pair in _taking_part(u, "on_foe_killed", null):
		var id := str(pair[0].get("value", ""))
		if str(pair[0].get("effect", "")) == "stack_status" and STATUS.has(id) and not out.has(id):
			out.append(id)
	return out


## The once-a-round gate of a fired effect: true the first time `eff` of modifier `m` fires on
## `u` this round, and false after, until the round's tick lifts the mark it leaves (a modifier
## tagged ONCE, the round's decay: the engine's own note, never described, shown or stripped).
const ONCE := "once"
static func _once(u, m, eff: Dictionary) -> bool:
	var mark := "once:%s:%s:%d" % [str(m.id), str(eff.get("trigger", "")), (m.effects as Array).find(eff)]
	for held in u.modifiers:
		if held.id == mark:
			return false
	var note := Modifier.new()
	note.id = mark
	note.source = "gate"
	note.scope = SKIRMISH
	note.decay = DECAY_ROUND
	note.tags.append(ONCE)
	grant(u, note)
	return true


## A unit's hull was damaged: every status that halves on it halves, rounded down, and goes at
## none (its `halves_on`: "hull_damage"; Ricochet, Ryan, 11 November: "Lose half stacks of
## Ricochet on any hull damage"), each halving at each blow that takes hull. Returns what it
## touched with what is left ("Ricochet 2", "Ricochet gone"), for the log.
static func halve_on_hull_damage(u) -> Array[String]:
	var told: Array[String] = []
	var left := {}
	var keep: Array = []
	for m in u.modifiers:
		if str(STATUS.get(m.id, {}).get("halves_on", "")) != "hull_damage":
			keep.append(m)
			continue
		m.stacks = int(m.stacks / 2.0)
		left[m.name] = int(left.get(m.name, 0)) + maxi(0, m.stacks)
		if m.stacks > 0:
			keep.append(m)
	u.modifiers = keep
	for name in left.keys():
		told.append(Templates.say("log.status_count", {"status": name, "n": int(left[name])}) if int(left[name]) > 0 else Templates.say("log.status_gone", {"status": name}))
	return told


## Every stack of a status the machine carries: what a cap counts.
static func banked(u, id: String) -> int:
	var n := 0
	for m in u.modifiers:
		if m.id == id:
			n += m.stacks
	return n


## The most stacks of a store a live passive lets this machine bank (stack_status's cap, any
## trigger; the Nemesis's rage, five, Ryan, 22 October), 0 when nothing caps it: the boxes of
## its bar under the heat. The hopper's is its fill's cap and every raise of it a live effect
## grants (hopper_max, summed: the Honey Badger's branches, Ryan, 20 November, "Ore max +1",
## worded "+" so it is cumulative).
static func store_cap(u, id: String) -> int:
	if id == "hopper":
		var cap := 0
		var more := 0
		for m in live(u):
			for eff in m.effects:
				if str(eff.get("effect", "")) == "fill_hopper" and int(eff.get("cap", 0)) > 0:
					cap = maxi(cap, int(eff["cap"]))
				elif str(eff.get("effect", "")) == "hopper_max":
					more += int(eff.get("value", 0)) * weight(m)
		return cap + more if cap > 0 else 0
	if id == "momentum":
		return int(STATUS["momentum"].get("cap", 0)) if burrows(u) else 0   # the Mole's Momentum, up to its own cap
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("effect", "")) == "stack_status" and str(eff.get("value", "")) == id and int(eff.get("cap", 0)) > 0:
				return int(eff["cap"])
			if str(eff.get("effect", "")) == "stack_status" and str(eff.get("value", "")) == id and int(STATUS.get(id, {}).get("cap", 0)) > 0:
				return int(STATUS[id]["cap"])   # the store's own, where a passive fills it (Power's two Charges: a status's numbers are its own)
			if str(eff.get("effect", "")) == "commit_double" and str(eff.get("value", "")) == id and int(eff.get("cap", 0)) > 0:
				return int(eff["cap"])   # the store a weapon's Commit doubles off (the Cassowary's Spun Up)
	return 0


## The Ore each foe its weapons damage puts in this machine's hopper (fill_hopper, static: the
## Honey Badger's Ore Hopper, Ryan, 20 November: "Any weapon, only on Damage, not just strike"),
## 0 when nothing fills it. A weapon that empties the hopper puts none in.
static func hopper_fill(u) -> int:
	return sum_of(u, "static", "fill_hopper")


## The armour `loads` of Ore in this machine's hopper are worth (hopper_plate, static: `value` once
## it holds `at`, and `past` more for every Ore past `at`; the Ore Hopper's 1 at 3, its Miner step's
## 1 more for each past 3, Ryan, 20 November), the Ore it holds when none is given; 0 when nothing
## plates it. A step that names the passive's slot stands in its place.
static func hopper_plate(u, loads: int = -1) -> int:
	var held := stacks_of(u, "hopper") if loads < 0 else loads
	var n := 0
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "hopper_plate":
			continue
		var at := maxi(1, int(eff.get("at", 1)))
		if held >= at:
			n += (int(eff.get("value", 0)) + int(eff.get("past", 0)) * (held - at)) * weight(pair[1])
	return n


## Ore into the hopper, never past its cap, and its armour moved with it (_plate). Returns how
## much went in.
static func add_loads(u, n: int) -> int:
	var cap := store_cap(u, "hopper")
	if cap > 0:
		n = mini(n, cap - banked(u, "hopper"))
	if n <= 0:
		return 0
	stack(u, STATUS["hopper"], SKIRMISH, "mech", n)
	_plate(u)
	return n


## The hopper emptied (the Bullion Fragmenter), its armour going with the Ore. Returns how much.
static func spend_loads(u, n: int) -> int:
	var spent := spend_stacks(u, "hopper", n)
	_plate(u)
	return spent


## What the Ore is worth is armour, an Ability of the machine's (Ryan, 20 November: "It's no longer
## cleansable, represented as an Ore ability chip"; in place of the Armoured the hopper granted
## from 10 November): the Ore chip, its stacks the armour, set the moment the Ore moves, so it
## lands as the Ore that earns it lands and goes as the hopper empties. No Purge touches it.
static func _plate(u) -> void:
	var want := hopper_plate(u)
	for m in u.modifiers:
		if m.id == "ore_plate":
			m.stacks = want
			break
	u.modifiers = u.modifiers.filter(func(m) -> bool: return not (m.id == "ore_plate" and m.stacks <= 0))
	if want > 0 and stacks_of(u, "ore_plate") <= 0:
		var m := make(STATUS["ore_plate"], SKIRMISH, "store:hopper")
		if m != null:
			m.stacks = want
			m.decay = status_decay(STATUS["ore_plate"])
			grant(u, m)


## Free rerolls of this machine's own die each round, on top of the team's (free_reroll,
## static; the Trim Tabs module's, the Clydesdale's Battery Director's until its batteries).
static func free_rerolls(u) -> int:
	return maxi(0, sum_of(u, "static", "free_reroll"))


## A machine's Regenerating, the one rule on either body: a point a stack as its turn ends, after
## its Ablating, then a stack fades (16 November, his four places); its stacks fade a turn at a
## time on a machine. Shield where a foe's is hit points, a shield gain like any other, so a
## broken shield takes none. Stacked, never timed: grants add. The Buzzard's Sustain grants it.
static func regenerating_mech() -> Dictionary:
	var d: Dictionary = STATUS["regenerating"].duplicate(true)
	d["decay"] = "turn"
	return d


## The shield a point of heat gained stands up on this machine (shield_per_heat, on_heat_gain; the
## Storm Petrel's Hardlight Generator since 17 November): the bot's and the die's read of the hook.
static func shield_per_heat(u) -> int:
	return maxi(0, sum_of(u, "on_heat_gain", "shield_per_heat"))


## The most of the team's unspent rerolls this machine banks at the round's end (bank_rerolls,
## static, its value the cap; the Giant Petrel's Maverick's Playbook, Ryan's go of 21 October,
## built 30 October); 0 for a machine that banks none.
static func bank_cap(u) -> int:
	return most_of(u, "static", "bank_rerolls")


## What this machine's passives do to an ally it shields (on_shield_granted; the Puffin's
## escort passive, 5 October): heat the ally sheds and statuses it gains, for the caller to
## apply on the ally. Fires on the spend, whatever the shield gained, so a shield die on a
## topped-up ally still does its other work. Never on itself: the trigger is for allies.
static func shield_granted(u, ally, amount: int) -> Dictionary:
	return fire(u, "on_shield_granted", amount, ally)


## The most of an ally's heat a piece of equipment this machine spends on it takes onto this
## machine (on_buff_granted's pull_heat; the Puffin's, 19 November), for the bot and the readout to
## read before the spend: the fire is the spend's own (Skirmish._pull_heat). 0 for a machine that
## pulls none.
static func granted_pull(u) -> int:
	if any_of(u, "on_buff_granted", "pull_heat", null, null, {"all": true}):
		return PULL_ALL
	return maxi(0, sum_of(u, "on_buff_granted", "pull_heat"))


## The share of its overheat's burn a machine takes, in percent (burn_share, static: the Puffin's heat
## pump, Ryan, 7 December: "Overheat is burn half rounded down, break shield, yes"): the lowest any
## live effect says, 100 for none; the burn its points make times this, rounded down. Its shield
## breaks on its overheat all the same.
static func burn_share(u) -> int:
	var n := 100
	for pair in _taking_part(u, "static", null):
		if str(pair[0].get("effect", "")) == "burn_share":
			n = mini(n, maxi(1, int(pair[0].get("value", 100))))
	return n


## The heat an ally this machine shields would shed (on_shield_granted vent_heat), for the
## bot to weigh a shield spend on an ally by.
static func granted_vent(u) -> int:
	return maxi(0, sum_of(u, "on_shield_granted", "vent_heat"))


## Hull this machine pays for every component it spends (hull_per_spend, static; the
## Tithe Coupling), like a volatile bite: shield and armour never see it.
static func hull_per_spend(u) -> int:
	return maxi(0, sum_of(u, "static", "hull_per_spend"))


## How many hardpoints a battery of this machine's folded die holds (fold_die, static; the
## Clydesdale's, Ryan, 11 November): its die is two batteries of that many, one up at a time; 0
## for a die that does not fold.
static func folds_die(u) -> int:
	return maxi(0, int(first_of(u, "static", "fold_die").get("value", 0)))


## The burrow a machine takes in its reboot's place (burrow, static; the Mole's, Ryan, 16
## November: "Instead of Reboot, it Burrows"): {piece: the locked piece its die rolls alone while
## Burrowed and never above ground (the Inertia Drill)}; empty for a machine that reboots. The
## numbers are the statuses' own (24 November): Burrowed's armour and what each turn under opens
## with (burrowed_number), Momentum's cap (store_cap).
static func burrow_rule(u) -> Dictionary:
	return first_of(u, "static", "burrow")


static func burrows(u) -> bool:
	return not burrow_rule(u).is_empty()


## What each turn under opens with, Burrowed's own number (`shield`, the shield it regains; `cool`,
## the heat it sheds; `momentum`, the Momentum it gains): flat, whatever grants it.
static func burrowed_number(key: String) -> int:
	return maxi(0, int(STATUS["burrowed"].get(key, 0)))


## What the drill lays in its foe, as its machine stands now, `face` its drill's entry
## (momentum_of): {status: the drill status it lays, blow: the plain blow it lands as the foe's turn
## starts, drain: the Momentum it drains then, lays: {status id: stacks} it lays first}. Applied
## Momentum, or the form a live step of its branches names (momentum, static, scoped to the piece:
## the Glacial Mole's Frozen Momentum, the Magma Mole's Heated Momentum; Ryan, 24 November), its
## numbers the status's own tick; a step's `blow` takes the blow's place and its `lays` add.
static func momentum_of(u, face: Face) -> Dictionary:
	var sid := "applied_momentum"
	var extra := {}
	var blow := -1
	for pair in _taking_part(u, "static", face):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) != "momentum":
			continue
		if DRILL_STATUSES.has(str(eff.get("status", ""))):
			sid = str(eff["status"])
		if eff.has("blow"):
			blow = int(eff["blow"])
		var more = eff.get("lays", {})
		if more is Dictionary:
			for id in more:
				extra[str(id)] = int(extra.get(str(id), 0)) + int(more[id])
	var tick: Dictionary = STATUS[sid].get("tick", {})
	var lays := {}
	for id in (tick.get("lays", {}) as Dictionary):
		lays[str(id)] = int(tick["lays"][id])
	for id in extra:
		lays[id] = int(lays.get(id, 0)) + int(extra[id])
	return {"status": sid, "blow": maxi(0, blow if blow >= 0 else int(tick.get("blow", 0))), "drain": maxi(0, int(tick.get("drain", 0))), "lays": lays}


## The entries a die rolls among: a burrower's (the Mole's) its burrow piece alone while Burrowed
## and every other entry above ground (Ryan, 17 November: "the drill isn't accessible while
## unburrowed so it doesn't add to the face count"; 16 November, "all its die faces change to its
## locked piece"); a raging machine's rage piece alone (the Nemesis's Knuckles of Fury,
## rage_piece); never the piece its REBOOT brings up (the Whip Scorpion's Death Ray, reboot_piece),
## which comes up only so; a folded die's fixed pieces, up on either battery,
## and the Carriage active (carriage_up). Empty for a die
## none of these reaches, which rolls among all of them.
static func live_entries(u, die) -> Array:
	if die == null:
		return []
	var piece := str(burrow_rule(u).get("piece", ""))
	if piece != "":
		var under := has(u, "burrowed")
		var out: Array = []
		for i in range(die.faces.size()):
			if (die.faces[i].component == piece) == under:
				out.append(i)
		if not out.is_empty():
			return out
	var rp := rage_piece(u) if raging(u) else ""
	if not rp.is_empty():
		var rage: Array = []
		for i in range(die.faces.size()):
			if die.faces[i].component == rp:
				rage.append(i)
		if not rage.is_empty():
			return rage
	var off := reboot_piece(u)
	if not off.is_empty():
		var on: Array = []
		var folded := _folded_entries(u, die)
		for i in range(die.faces.size()):
			if die.faces[i].component != off and (folded.is_empty() or folded.has(i)):
				on.append(i)
		return on
	return _folded_entries(u, die)


## A folded die's live entries (live_entries), empty for a die that does not fold.
static func _folded_entries(u, die) -> Array:
	var h := folds_die(u)
	if h <= 0 or die == null:
		return []
	var second := carriage_up(u) == 2
	var out: Array = []
	var k := 0
	for i in range(die.faces.size()):
		if die.faces[i].fixed:
			out.append(i)
			continue
		if k < 2 * h and (k >= h) == second:
			out.append(i)
		k += 1
	return out


## The entries a folded die's stowed battery holds (the codex dims them); empty for a die that
## does not fold.
static func stowed_entries(u, die) -> Array:
	var live := live_entries(u, die)
	if live.is_empty():
		return []
	var out: Array = []
	for i in range(die.faces.size()):
		if not live.has(i):
			out.append(i)
	return out


## The Carriage a folded die has active (the Clydesdale's Omni-Functional Carriage Racks; the
## engine's batteries): 1 for Alpha, its first four hardpoints, and 2 for Bravo, its last four.
## Changed Over's count, 1 until a swap first turns it in a battle, and for a die that does not fold.
static func carriage_up(u) -> int:
	return 2 if stacks_of(u, "changed_over") >= 2 else 1


## Lay a folded die's Changed Over as a fight opens (Skirmish.begin), on the Carriage the battle
## left active, so its chip always says which is; nothing on a die that does not fold.
static func lay_carriage(u) -> void:
	if folds_die(u) > 0 and not has(u, "changed_over"):
		_set_carriage(u, 1)


## Swap a folded die's Carriages (Skirmish._swap_carriages: the Changeover's use, Workhorse II's),
## Changed Over counting the Carriage active for the battle. True when Bravo is active after.
static func turn_die(u) -> bool:
	var up := 3 - carriage_up(u)
	_set_carriage(u, up)
	return up == 2


static func _set_carriage(u, n: int) -> void:
	remove(u, "changed_over")
	stack(u, STATUS["changed_over"], BATTLE, "changeover", n)


## The once-a-round swap a machine's use carries while it is untaken this round (swap_and_act,
## static, once a round: the Clydesdale's Workhorse II, Ryan, 2 December: "The first non-Rapid,
## non-Instant component used each round gains: Resolve: Swap Carriages. The Clydesdale may act
## again this turn"), as [effect, modifier] pairs for mark_once; empty once taken, or for a
## machine that carries none.
static func swap_and_act(u) -> Array:
	return _taking_part(u, "static", null).filter(func(pair) -> bool: return str(pair[0].get("effect", "")) == "swap_and_act")


## Whether a unit holds the form of a status's name on its model (MechRig.holds_form): while it
## carries the status, at the count its definition names for the form where it names one
## (form_at: the Clydesdale's Changed Over raises its second battery at 2).
static func holds_form(u, id: String) -> bool:
	return stacks_of(u, id) >= maxi(1, int(STATUS.get(id, {}).get("form_at", 1)))


## Does this machine's die step instead of rolling (the Cassowary's Syntropy Cylinder, Ryan, 18
## December: "Roll: Gain 1 Spun Up. Unless Rapid or Instant, move instead to the next component in slot
## order")? Every roll of it steps but Rapid's and Instant's, which roll it as any die rolls
## (Skirmish._act_again).
static func steps_die(u) -> bool:
	return any_of(u, "static", "step_die")


## The double this machine's weapons take at Commit (commit_double, static: the Cassowary's Syntropy
## Cylinder, Ryan, 18 December: "Weapons Gain: Commit: If Spun Up is 6, double base damage before
## modifiers. Then, remove all Spun Up"): {status, cap, times}, the first live one's; empty when none.
## A weapon committed while the store holds its cap multiplies the number of every blow of its use by
## `times`, before every modifier, and empties the store whole (Skirmish._commit).
static func commit_double(u) -> Dictionary:
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) == "commit_double" and STATUS.has(str(eff.get("value", ""))) and int(eff.get("cap", 0)) > 0:
			return {"status": str(eff["value"]), "cap": int(eff["cap"]), "times": float(eff.get("times", 2))}
	return {}


## Whether a weapon committed now takes this machine's Commit double (commit_double): its store is full.
static func commit_full(u) -> bool:
	var c := commit_double(u)
	return not c.is_empty() and stacks_of(u, str(c["status"])) >= int(c["cap"])


## Does a weapon's use whose target fell gain Rapid at its Resolve (rapid_on_kill, static: the
## Cassowary's Quickdraw II, Ryan, 18 December: "Weapons Gain: Resolve: If the target Sprite was
## defeated, gain Rapid")? The target alone counts, never a Sprite an area or a spill felled (his:
## "It's not kill any sprite, it's kill the target that was targeted").
static func rapid_on_kill(u, face: Face) -> bool:
	return face != null and face.is_weapon() and any_of(u, "static", "rapid_on_kill", face)


## The store a weapon's use whose target fell fills to its most at its Resolve (fill_on_kill, static:
## the Cassowary's Deadeye II, Ryan, 18 December: "Weapons Gain: Resolve: If the target Sprite was
## defeated, fill Spun Up to maximum"), its id; "" when none does. The target alone counts, as
## rapid_on_kill's.
static func fills_on_kill(u, face: Face) -> String:
	if face == null or not face.is_weapon():
		return ""
	for pair in _taking_part(u, "static", face):
		if str(pair[0].get("effect", "")) == "fill_on_kill" and STATUS.has(str(pair[0].get("value", ""))):
			return str(pair[0]["value"])
	return ""


## What the stacks a spend at a foe lays are multiplied by, through
## the on_attack multiply_stacks effects that hold for it: 1 when none does.
static func stack_multiplier(u, face: Face, target = null) -> int:
	var mult := 1
	for pair in _taking_part(u, "on_attack", face, target):
		if str(pair[0].get("effect", "")) == "multiply_stacks":
			mult *= int(pow(maxf(1.0, float(pair[0].get("value", 1))), weight(pair[1])))
	return mult


## Is this modifier one a purge reaches: a buff (a kept Empowered
## too), never a store (Ryan, 21 October: a store is a capped resource, as heat and the
## magazine are, so the rage, the hopper and the Muster stay), a passive, a module's rule or a
## count?
static func purgeable(m) -> bool:
	return m.scope != LOADOUT and m.tags.has("buff")


## Is this status an ability (Ryan, 8 November): a unit's own mechanic, shown as its chip on a
## solid tile, never a buff or a debuff, so nothing that strips buffs or marks reaches it (the
## Polar Bear's seal, a core's guard, a golden rage).
static func is_ability(status_id: String) -> bool:
	return (STATUS.get(status_id, {}).get("tags", []) as Array).has("ability")


## What a status is to its unit, the one table its label reads (Ryan, 9 November: "Buffs and
## debuffs, or positive and negative status, whatever the terminology, need to be clearly labeled
## as such, so that it's clear what gets purged"): "buff" (a Purge takes N stacks of it: purgeable),
## "debuff" (laid by the other side to hinder it: a mark the team lays on a foe, a foe's rider on a
## machine, each component's Disabled and Corrupted), "ability" (the unit's own mechanic, which
## nothing strips), "store" (a capped resource, and a count a rule reads), or "" for one that is
## none of them: a marker no chip shows. The chip and the readout line wear the label; the
## keywords list files the term under it.
static func status_kind(status_id: String) -> String:
	if status_id.begins_with("disabled") or status_id.begins_with("corrupted"):
		return "debuff"
	if not STATUS.has(status_id):
		return ""
	var tags: Array = STATUS[status_id].get("tags", [])
	if tags.has("ability"):
		return "ability"
	if tags.has("buff"):
		return "buff"
	if tags.has("store") or tags.has("count"):
		return "store"
	return "debuff"


## A Purge N, on either side (28 October; Ryan, 2 November: "lower everything by N"; 8 November:
## "A stack is a stack, doesn't matter where it came from"): every buff the unit carries loses N
## stacks across its grants, in the order they were granted, gone at none, an unstackable one a
## stack of one. An ability is no buff (the unit's own mechanic, its chip on a solid tile: Ryan, 8
## November, "It's not a Buff, it's not a Debuff, it's labelled as an Ability, so it doesn't get
## purged"), and a store is no buff. Returns what it touched, once each, with what it left
## ("Armoured 1", "Barrier gone").
static func purge(u, n: int = 1) -> Array[String]:
	var touched: Array[String] = []
	var left := {}
	var keep: Array = []
	for m in u.modifiers:
		if not purgeable(m):
			keep.append(m)
			continue
		var take: int = mini(m.stacks, int(left.get(m.id, maxi(1, n))))
		left[m.id] = int(left.get(m.id, maxi(1, n))) - take
		if take <= 0:
			keep.append(m)
			continue
		m.stacks -= take
		if not touched.has(m.id):
			touched.append(m.id)
		if m.stacks > 0:
			keep.append(m)
	u.modifiers = keep
	var out: Array[String] = []
	for id in touched:
		var name := str(status_name(id))
		var stacks := stacks_of(u, id)
		out.append(Templates.say("log.status_gone", {"status": name}) if stacks <= 0 else Templates.say("log.status_count", {"status": name, "n": stacks}))
	return out


## How many of the team's marks a foe carries (TEAM_MARKS, the stun among them: Ryan, 26 November,
## "Change the cleanse to remove suppress, I never approved that", so a cleanser who acts before a
## stunned ally frees it to act), each status one mark: whom a cleanser picks. Numbed is a buff and
## stays, and so does Guarded.
static func team_marks(u) -> int:
	var n := 0
	for id in TEAM_MARKS:
		if has(u, id):
			n += 1
	return n


## A foe's cleanse: every mark the team laid on it goes, its stun among them. Returns the names that
## went, in the table's order.
static func clear_marks(u) -> Array[String]:
	var gone: Array[String] = []
	for id in TEAM_MARKS:
		if has(u, id):
			remove(u, id)
			gone.append(str(status_name(id)))
	return gone


## The stacks of buffs a purge can reach on a unit: what a foe that aims at the buffed reads,
## and what a purger's condition asks (28 October).
static func buff_stacks(u) -> int:
	var n := 0
	for m in u.modifiers:
		if purgeable(m):
			n += maxi(1, m.stacks)
	return n


## The heat a foe's hit lays on this machine as it lands, for the forecast: gain_heat on on_struck,
## whatever the hit dealt (the Nemesis's Crucible Capacitor, Ryan, 24 November: "simplify the
## nemesis to just When Hit: gain 1 heat"), and on on_hull_damage for a hit that takes hull (its
## Berserker's "Hull Damaged: Gain 1 heat"): what a passive answering the hit would give.
static func blow_heat(u, hull_hit: bool) -> int:
	return heat_on(u, "on_struck") + (heat_on(u, "on_hull_damage") if hull_hit else 0)


## The heat this machine's passives give it when `trigger` fires (gain_heat), as `fire` lays it:
## a hit's (on_struck), hull lost to anything (on_hull_damage), a blow of its own blocked whole
## (on_blocked).
static func heat_on(u, trigger: String) -> int:
	return sum_of(u, trigger, "gain_heat")


## Is this machine raging (the Nemesis's Rage, 23 November)?
static func raging(u) -> bool:
	return has(u, "rage")


## Does this status land on nothing here: one a machine's immunity names (immune, static: the Glacial
## Mole's Brittle, the Magma Mole's Ablate; Ryan, 24 November: "Passive gains: Immune to Brittle"),
## the status or its machine's form of it; or, where it names "debuffs", every cleansable one, what a
## Sprite does to a machine (the Nemesis's Rage; the Wild Boar's Juggernaut under Unstoppable I,
## Ryan, 3 December: "While active, the Boar is immune to all Debuffs").
static func immune_to(u, passive: Dictionary) -> bool:
	if u == null or u is Foe:
		return false
	var id := str(passive.get("id", ""))
	var cleansable := (passive.get("tags", []) as Array).has(CLEANSABLE)
	for pair in _taking_part(u, "static", null):
		var eff: Dictionary = pair[0]
		if str(eff.get("effect", "")) == "immune":
			var v := str(eff.get("value", ""))
			if v == "debuffs" and cleansable:
				return true
			if v != "" and (id == v or id == v + "_mech"):
				return true
	return false


## The piece a machine's Rage leaves it (rage_form, static: the Nemesis's Knuckles of Fury, Ryan,
## 23 November: "The only component available is Knuckles of Fury"), a component id; "" for a
## machine with no rage form.
static func rage_piece(u) -> String:
	return str(first_of(u, "static", "rage_form").get("piece", ""))


## The heat scale on a machine's damage (heat_scale, static: the Whip Scorpion's, Ryan, 23
## November: "Deals -50% damage at zero heat to +100% damage at max heat, scaling linearly";
## held past the maximum, his of the same day: "Hold"): its multiple at `heat` of `heat_max`,
## `cold` percent at no heat to `hot` percent at the maximum. 1 for a machine with none.
static func heat_damage_multiple(u, heat: int, heat_max: int) -> float:
	var eff := first_of(u, "static", "heat_scale")
	if eff.is_empty():
		return 1.0
	var k := clampf(float(heat) / float(maxi(1, heat_max)), 0.0, 1.0)
	return lerpf(float(eff.get("cold", 100)), float(eff.get("hot", 100)), k) / 100.0


## What a hit on this machine is multiplied by at `heat` of `heat_max` (hot_hits, static: the Whip
## Scorpion's, Ryan, 23 November: "When over 50% heat, damage recieved from hits is doubled"; all
## its damage from 24 November, its hits alone again the same day, his option 1, so a branch that
## rides Overheated pays the plain burn): its `value` while its heat stands over half its maximum, 1
## otherwise or with none. A foe's hit reads it; its burn, a tick, a bite and a price in hull do not.
static func hot_hits(u, heat: int, heat_max: int) -> int:
	if heat * 2 <= heat_max:
		return 1
	return most_of(u, "static", "hot_hits", null, null, 1)


## The piece a machine's REBOOT brings up in its place (reboot_piece, static: the Whip Scorpion's
## Heliographic Death Ray, Ryan, 23 November: "The death ray is not on the die normally. Reboot is
## replaced with 'Death Ray' when holding its die"), a component id, and the word the REBOOT control
## wears for it; "" for none. The reboot after its fire is the piece's own rule (Face.reboots).
static func reboot_piece(u) -> String:
	return str(first_of(u, "static", "reboot_piece").get("piece", ""))


static func reboot_label(u) -> String:
	return str(first_of(u, "static", "reboot_piece").get("label", ""))


## The kinds a piece is on this machine, in the engine's words (Ryan, 26 October: "Face type is
## either Weapon, Shield, Vent, or Equipment"): its own (equipment a buff or a debuff, a blank
## none). One kind a piece today: the hybrid he allowed ("Hybrid cases can exist. Such as the
## steam vents") was the vent that blasted, a weapon too, which left with the Whip Scorpion's
## rework; a passive that makes a piece a second kind adds it here. `_u` is the machine it is on.
static func kinds_of(_u, f: Face) -> Array[String]:
	var out: Array[String] = []
	if f == null:
		return out
	match f.kind:
		Face.Kind.ATTACK:
			out.append("weapon" if f.is_weapon() else "equipment")
		Face.Kind.SHIELD:
			out.append("shield")
		Face.Kind.VENT:
			out.append("vent")
		Face.Kind.BUFF:
			out.append("equipment")
	return out


## Switch one die entry off until the end of `until_round`: the entry shows dark, the
## component itself is untouched. Applied to the target's showing entry by a foe's jam
## (through the mech's next turn; the status it leaves reads Jammed, Disabled until 15 November)
## and by a spent entry's own cooldown (`source` "cooldown": the
## rest of the round of the spend and the rounds it prints after it; Rapid's own switch-off, the
## rest of the round alone). A foe's jam can be cleansed; a cooldown cannot (it is the
## piece's price, and a cleanse that lifted a Rapid piece's would start an infinite turn).
## The round a foe's jam names as its end: never reached, so only its machine's reboot lights it
## (Ryan, 19 November: "Lets change Jammed to lasting until Reboot, that closes the cockatrice
## hole"), or a Cleanse. A cooldown keeps its rounds.
const JAM_REBOOT := 1 << 29
## What dark_rounds says of an entry a jam holds until the reboot: no count, the die's foot showing
## the reboot's mark in its place.
const DARK_REBOOT := 99


## The foes' jams on `u`, each waiting for its reboot: how many entries they hold dark.
static func jams_waiting(u) -> int:
	var n := 0
	for m in u.modifiers:
		if m.scope == ROUNDS and m.expires_round >= JAM_REBOOT and m.source.begins_with("foe:") \
				and m.effects.any(func(eff) -> bool: return str(eff.get("effect", "")) == "disable_entry"):
			n += 1
	return n


## Light every entry a foe's jam holds dark (the reboot's drop): how many.
static func clear_waiting_jams(u) -> int:
	var keep: Array = []
	var n := 0
	for m in u.modifiers:
		if m.scope == ROUNDS and m.expires_round >= JAM_REBOOT and m.source.begins_with("foe:") \
				and m.effects.any(func(eff) -> bool: return str(eff.get("effect", "")) == "disable_entry"):
			n += 1
			continue
		keep.append(m)
	u.modifiers = keep
	return n


## Heal every corrupted entry (the reboot's drop; Ryan, 23 November: "Corrupted should heal on
## reboot, just like jammed"): how many entries it cleared.
static func clear_corruption(u) -> int:
	var before: int = u.modifiers.size()
	u.modifiers = u.modifiers.filter(func(m) -> bool: return not m.effects.any(func(eff) -> bool: return str(eff.get("effect", "")) == "corrupt_entry"))
	return before - u.modifiers.size()


static func disable_entry(u, index: int, source: String, until_round: int) -> Modifier:
	var cooldown := source == "cooldown"
	var status := {"id": "disabled_%d" % index, "name": status_name("cooldown") if cooldown else status_name("jammed"),
		"tags": [] if cooldown else [CLEANSABLE],
		"effects": [{"trigger": "status", "effect": "disable_entry", "value": index}]}
	return grant_for_rounds(u, status, source, until_round)


## The machine's muster rule (static muster, the Swallowtail's Muster Deck, 21 October): its
## points a charge (`value`), its cap in charges (`cap`), the points a kill by its own guns
## gives (`kill`); empty for a machine that musters nothing.
static func muster_rule(u) -> Dictionary:
	return first_of(u, "static", "muster")


## The machine's forge rule (static forge, the Musk Ox's Desublimation Forge, 21 October): its
## magazine's size (`value`), the load it opens each fight with (`start`), the round's trickle
## (`per_round`), the heat an ammo stands for (`per_heat`), and what a vent (`vent`) and a shield
## (`shield`) it spends on itself reload; empty for a machine that forges nothing.
static func forge_rule(u) -> Dictionary:
	return first_of(u, "static", "forge")


## The heat a weapon's or a debuff's spend would make that a foe's debuff adds (Scorched's extra, a
## cleansable status's add_heat): the part a forge leaves on the heat bar.
static func debuff_heat(u, face: Face) -> int:
	var add := 0
	for pair in _taking_part(u, "on_attack", face):
		var m: Modifier = pair[1]
		if str(pair[0].get("effect", "")) == "add_heat" and m.tags.has(CLEANSABLE):
			add += int(pair[0].get("value", 0)) * weight(m)
	return add


## What a weapon costs a forging machine in ammo (the Musk Ox's, 21 October): 1 for every
## `per_heat` of the heat the gun's own spend would make through the pipeline, a foe's debuff's
## extra aside, rounded up, at least 1 (a gun of no heat pays 1); 0 for anything else, a debuff
## included, and on any machine that forges nothing.
static func ammo_price(u, face: Face) -> int:
	var rule := forge_rule(u)
	if rule.is_empty() or face == null or not face.is_attack() or face.is_debuff():
		return 0
	var own := maxi(0, int(attack(u, face, 0, face.heat)["heat"]) - debuff_heat(u, face))
	return maxi(1, ceili(float(own) / float(maxi(1, int(rule.get("per_heat", 10))))))


## Does this machine carry its neighbours when it moves on the map (static carry, the Swallowtail's
## Muster Deck, 21 October)?
static func carries(u) -> bool:
	return any_of(u, "static", "carry")


## The whole Charges a machine's store holds (Power's: a Charge its step), what picks its
## piece's form (Face.level_form); nought for a store it has none of.
static func charges_of(u, store: String) -> int:
	return stacks_of(u, store) / maxi(1, int(STATUS.get(store, {}).get("step", 1)))


## The charges the machine's Muster holds right now (a store, which nothing a foe does takes).
static func muster_charges(u) -> int:
	var rule := muster_rule(u)
	if rule.is_empty():
		return 0
	return stacks_of(u, "muster") / maxi(1, int(rule.get("value", 30)))


## Does a kill of its own recharge this machine's shield whole (on_kill refill_shield, the Kite's
## Disabled Weapon Regulators since 11 November)? The bot's read of a kill's worth.
static func refills_on_kill(u) -> bool:
	return any_of(u, "on_kill", "refill_shield")


## Does the machine act twice a round, once with a weapon and once with equipment (static
## one_of_each, the Swift's Quick-turn Avionics Relay; Ryan, 11 November: "using two things a
## round is very Kestrel and deserves a chassis")? Rewritten on 18 November (Ryan: "just to
## send the 'unlit' kinds onto cooldown. There's no special cases or states then"): spending a
## weapon sends every weapon on its die onto cooldown for the round, equipment the same, and its
## die flips to a lit entry of the other kind (Skirmish.turn_entries); a Rapid or Instant spend
## sends nothing but itself (Ryan: "rapid does not consume any of the spends"). While its die is
## in play it may reboot (Skirmish.can_reboot). The machine's own rule and no keyword.
static func one_of_each(u) -> bool:
	return any_of(u, "static", "one_of_each")


## The damage of the Mine this machine leaves on a foe with every spend of its weapons and
## equipment aimed at one (static mine_on_spend, the Lammergeier's Reverberant Payload, Ryan, 9
## November: "One mine per spend ... N flat damage (plain, not modified by lammergeier modifiers)"),
## every live source's value added; 0 for a machine that leaves none.
static func mine_damage(u) -> int:
	var n := 0
	for pair in _taking_part(u, "static", null):
		if str(pair[0].get("effect", "")) == "mine_on_spend":
			n += maxi(0, int(pair[0].get("value", 0)))
	return n


## The rounds an entry stays dark, this one included: the latest end of whatever switched it
## off (a cooldown) less `round`, plus one; DARK_REBOOT for one a foe's jam holds, which waits
## for the reboot; 0 for a lit entry. The die shows it on the dark entry (the cooldown row: dark
## with the rounds left, or the reboot's mark).
static func dark_rounds(u, index: int, round: int) -> int:
	var until := -1
	for m in live(u):
		if m.scope != ROUNDS:
			continue
		for eff in m.effects:
			if str(eff.get("effect", "")) == "disable_entry" and int(eff.get("value", -1)) == index:
				until = maxi(until, m.expires_round)
	if until >= JAM_REBOOT:
		return DARK_REBOOT
	return maxi(0, until - round + 1) if until >= 0 else 0


static func is_entry_disabled(u, index: int) -> bool:
	return any_of(u, "status", "disable_entry", null, null, {"value": index})


## Is the entry switched off by something a cleanse clears (a foe's disable), rather than by
## its own cooldown, which keeps a Rapid turn finite and no cleanse touches?
static func cleansable_disable(u, index: int) -> bool:
	for m in live(u):
		if not m.tags.has(CLEANSABLE):
			continue
		for eff in m.effects:
			if str(eff.get("effect", "")) == "disable_entry" and int(eff.get("value", -1)) == index:
				return true
	return false


## Does the status last the fight once granted (its `lasts`: "fight"; Ricochet), so a buff
## component grants it stacks and no rounds, as one a use spends?
static func lasts_the_fight(def: Dictionary) -> bool:
	return str(def.get("lasts", "")) == "fight"


## A buff component's grant (29 September): `stacks` of a machine status through the end of
## `until_round`. A grant ending the same round as one already there stacks onto it; one
## ending another round is its own, and each goes when its own rounds run out (16 October).
## A status that decays to zero on its own (Empowered, halving) takes no rounds: the grant
## carries the status's decay and lasts the skirmish or until it runs out (18 October).
static func grant_buff(u, status_id: String, stacks: int, source: String, until_round: int) -> Modifier:
	if not STATUS.has(status_id):
		return null
	return grant_def(u, STATUS[status_id], stacks, source, until_round)


## The grant itself, by the status's own definition: its clock decides how it is held (the
## three cases below), whichever status it is.
static func grant_def(u, def: Dictionary, stacks: int, source: String, until_round: int) -> Modifier:
	# One that ends as its side's next turn begins (Armoured) is held until then, whoever grants
	# it and whatever round the grant names: its end is the turn's opening, no round's.
	# ... or until its machine's shield breaks (Hardened Light), or runs down to nothing on its own
	# clock (Empowered, halving): the status's own, for the skirmish.
	if status_decay(def) == DECAY_ROUND or status_decay(def) == DECAY_BREAK or decays_to_zero(def):
		return stack(u, def, SKIRMISH, source, stacks)
	# One a use spends (Spun Up, spent whole by the next weapon; a primer, a stack a weapon
	# fired) lasts until then, across turns; one that lasts the fight (Ricochet) until the fight
	# ends or its own rule takes it: its own clock again, none.
	if def.has("spent_by") or lasts_the_fight(def):
		return stack(u, def, SKIRMISH, source, stacks)
	# Any other is timed: through the end of `until_round`, no clock of its own running.
	return stack(u, def, ROUNDS, source, stacks, DECAY_NONE, until_round)


## Corrupt one die entry for the skirmish (the corrupt foe keyword, 25 September): every
## time the entry is spent it bites its owner, per stack. The component itself is untouched;
## the same entry corrupted again stacks up. Cleansable.
static func corrupt_entry(u, index: int, source: String, n: int = 1) -> Modifier:
	var def: Dictionary = STATUS["corrupted"]
	var status := {"id": "corrupted_%d" % index, "name": status_name("corrupted"), "decay": def["decay"],
		"tags": (def["tags"] as Array).duplicate(), "effects": [{"trigger": "status", "effect": "corrupt_entry", "value": index}]}
	return stack(u, status, SKIRMISH, source, n)


static func corrupt_stacks(u, index: int) -> int:
	var n := 0
	for pair in _taking_part(u, "status", null):
		if str(pair[0].get("effect", "")) == "corrupt_entry" and int(pair[0].get("value", -1)) == index:
			n += pair[1].stacks
	return n


## Clear every cleansable status on a unit (the cleanse keyword, 25 September). Returns the
## names of what went, once each, for the log; empty when there was nothing to clear.
static func cleanse(u) -> Array[String]:
	var gone: Array[String] = []
	var keep: Array = []
	for m in u.modifiers:
		if m.tags.has(CLEANSABLE):
			if not gone.has(m.name):
				gone.append(m.name)
		else:
			keep.append(m)
	u.modifiers = keep
	return gone


## One effect in plain words, the way the die screen prints it: what it does, and when.
static func effect_text(eff: Dictionary) -> String:
	var v = eff.get("value", 0)
	var vs := str(v) if not (v is float) else (str(v) if v != floorf(v) else str(int(v)))
	var signed := vs if vs.begins_with("-") else "+" + vs   # an add reads with its sign, never "+-5"
	var body := ""
	match str(eff.get("effect", "")):
		"multiply_damage": body = "damage ×%s" % vs
		"multiply_printed": body = "the printed number ×%s, before any buff" % vs
		"split_strikes": body = "hits twice, its base weapon damage halved, rounded down, never below one" if vs == "2" else "hits ×%s, its base weapon damage divided by %s, rounded down, never below one" % [vs, vs]
		"module_slot": body = "%s more module slot%s" % [vs, "" if vs == "1" else "s"]
		"swap_and_act": body = "its first use each round that is neither Rapid nor Instant swaps its Carriages, and it acts again"
		"gain_rerolls": body = "the team gains %s reroll%s" % [vs, "" if vs == "1" else "s"]
		"one_of_each": body = "acts twice a round, once with a weapon and once with equipment: after its first spend the die turns to an entry of the other kind"
		"mine_on_spend": body = "every weapon and equipment it aims at a foe leaves a Mine of %s on it with the spend's keywords, one Mine a foe however many spends feed it; when the foe falls the Mine blows on every foe round its slot" % vs
		"carry": body = "the machines beside it on the map travel with it when it moves"
		"forge": body = "its weapons spend ammo instead of heating it, 1 for every %d heat, its magazine %s, opening at %d and gaining %d a round" % [int(eff.get("per_heat", 10)), vs, int(eff.get("start", 0)), int(eff.get("per_round", 0))]
		"muster": body = "every die that rolls fills its Muster a point, %s a charge, a kill by its own guns %d more, up to %d charges" % [vs, int(eff.get("kill", 0)), int(eff.get("cap", 3))]
		"fill_hopper": body = "damaging a foe grants %s, up to %d" % ["one Ore" if vs == "1" else vs + " Ore", int(eff.get("cap", 0))]
		"hopper_max": body = "Ore max +%s" % vs
		"hopper_plate":
			body = "at %d Ore, armour +%s" % [int(eff.get("at", 1)), vs]
			if int(eff.get("past", 0)) > 0:
				body += ", and +%d for each Ore past %d" % [int(eff["past"]), int(eff.get("at", 1))]
		"add_damage": body = "damage %s" % signed
		"min_damage": body = "damage at least %s" % vs
		"multiply_heat": body = "heat ×%s" % vs
		"add_heat": body = "heat %s" % signed
		"lay_status":
			var n := int(eff.get("stacks", 1))
			if str(eff.get("trigger", "")) == "on_struck":
				body = "lays %s on the striker, %s a hit" % [str(status_name(str(v))), "a stack" if n <= 1 else "%d stacks" % n]
			else:
				body = "lays %s on each foe %s, %s a hit" % [str(status_name(str(v))), "a weapon hits" if bool(eff.get("damaging", false)) else "hit", "a stack" if n <= 1 else "%d stacks" % n]
				if int(eff.get("overheated", 0)) > 0:
					body += ", %d past its heat maximum" % int(eff["overheated"])
		"vent_heat": body = "sheds %s heat" % vs
		"set_reach": body = "reach becomes %s" % vs
		"add_stat": body = "%s +%s" % [str(eff.get("stat", "")), vs]
		"multiply_stat": body = "%s ×%s" % [str(eff.get("stat", "")), vs]
		"add_damage_taken": body = "damage taken %s" % signed
		"multiply_damage_taken": body = "damage taken ×%s" % vs
		"suppress": body = "turns off %s" % vs
		"spillover": body = Templates.say("rule.spills")
		"grant_keyword":
			var kw := Face.keyword_from_name(str(v))
			body = "gains %s" % (Face.keyword_label(kw) if kw > 0 else str(v))
			if eff.has("number"):
				body += " %d" % int(eff["number"])   # a numbered grant says its number (the drum's Spread 1)
		"self_status":
			var sn := str(status_name(str(eff.get("status", ""))))
			body = "spent on a foe, lays %s %s on its own machine%s%s" % [sn, vs, " for each foe it reaches" if bool(eff.get("per_foe", false)) else "", (", up to %d" % int(eff["cap"])) if int(eff.get("cap", 0)) > 0 else ""]
		"seal_form": body = "equipment it uses on itself grants Sealed; a weapon it fires removes it"
		"stack_status":
			var nm := str(status_name(str(v)))
			var k := maxi(1, int(eff.get("stacks", 1)))
			body = ("gains a stack of %s" % nm) if k == 1 else ("gains %s ×%d" % [nm, k])
			if int(eff.get("cap", 0)) > 0:
				body += ", up to %d" % int(eff["cap"])
		"add_attack": body = "attack %s" % signed
		"never_hunted": body = "no hunter ever picks it as its prey"
		"extra_action": body = "may move and act %s during each turn of the map phase" % ("twice" if int(v) == 1 else "%d times" % (int(v) + 1))
		"hull_per_spend": body = "every component it spends costs %s hull" % vs
		"step_die": body = "each fight opens its die on a random entry, and every roll but Rapid's and Instant's steps it to the next in order"
		"fold_die": body = "its die is two Carriages of %s hardpoints, Alpha and Bravo, one active at a time beside its Integrated pieces; a swap stays from fight to fight, and a battle opens on Alpha" % vs
		"rewrite_weapon": body = "every weapon and equipment it aims at a foe fires as one %s %s blow, heat %s, its keywords and rules kept" % [str(eff.get("reach", "direct")), vs, str(eff.get("heat", 0))]
		"rage_form": body = "starting its turn at its heat maximum or past it, it rages: its debuffs lifted and none lands on it, its %s all its die shows; at no heat it reboots at once" % str(eff.get("piece", "")).replace("_", " ")
		"heat_scale": body = "its damage ×%s at no heat to ×%s at its heat maximum, by its heat" % [str(float(eff.get("cold", 100)) / 100.0), str(float(eff.get("hot", 100)) / 100.0)]
		"hot_hits": body = "past half its heat maximum, a hit on it ×%s" % vs
		"reboot_piece": body = "its reboot brings up its %s in its place" % str(eff.get("piece", "")).replace("_", " ")
		"gain_heat": body = "+%s heat" % vs
		"hit_heat": body = "+%s heat for each hit" % vs
		"drone_attach": body = "as each round starts, its Enforcer attaches to the Sprite with the highest damage intent, which carries Enforced while it is there"
		"lure_enforced": body = "every weapon and debuff it uses Lures each Sprite hit that carries Enforced"
		"enforced_shuts_buffs": body = "the Sprites its Enforced is on take no Buff from another Sprite"
		"enforced_lingers": body = "its Enforced lands at %s stacks, back to %s each round start its Enforcer stays, a stack going as each round ends, and stays on a Sprite its Enforcer leaves until they run out" % [vs, vs]
		"drawn_armour": body = "each Sprite that turns its move on it gives it %s %s" % [vs, str(status_name("braced"))]
		"rapid_on_lure": body = "a weapon or debuff it uses that turns a Sprite on it is Rapid"
		"multiply_attack": body = "its blows ×%s, rounded down" % vs
		"burrow": body = "it burrows in its reboot's place: Burrowed, armour +%d, its die rolls its %s alone, and each turn under regains %d shield, cools %d and gains %d Momentum, up to %d" % [status_value_static("burrowed", "add_stat"), str(eff.get("piece", "")).replace("_", " "), burrowed_number("shield"), burrowed_number("cool"), burrowed_number("momentum"), int(STATUS["momentum"].get("cap", 0))]
		"immune": body = "immune to %s" % str(status_name(str(eff.get("value", ""))))
		"momentum":
			var parts: Array[String] = []
			if DRILL_STATUSES.has(str(eff.get("status", ""))):
				parts.append("it lays %s" % str(status_name(str(eff["status"]))))
			if eff.has("blow"):
				parts.append("its blow %d" % int(eff["blow"]) if int(eff["blow"]) > 0 else "no blow")
			var more = eff.get("lays", {})
			if more is Dictionary:
				for id in more:
					parts.append("%s %d" % [str(status_name(str(id))), int(more[id])])
			body = "the drill's turn in its foe: " + ", ".join(parts)
		"needles":
			var parts: Array[String] = []
			var nm := str(status_name(str(eff.get("status", "")), "its needle"))
			if eff.has("at") or eff.has("chain"):
				parts.append("%s conducts Chain, and at %d stacks fires Chain %d on every conductor, that foe included" % [nm, int(eff.get("at", 3)), int(eff.get("chain", 0))])
			if eff.has("keeps"):
				var kp := int(eff["keeps"])
				parts.append("the bolt leaves %s" % ("no stack" if kp <= 0 else ("a stack" if kp == 1 else "%d stacks" % kp)))
			elif eff.has("at"):
				parts.append("then every stack on that foe goes")
			if int(eff.get("sap", 0)) > 0:
				parts.append("a foe's attacks deal %d less damage a needle" % int(eff["sap"]))
			body = ", ".join(parts)
		"juggernaut_form": body = "while it carries a Barrier or Armoured it holds Juggernaut, its weapons ignoring armour"
		"armoured_carry": body = "its Armoured keeps a share of 1 in %s, rounded down, as its turn starts, in place of going" % vs
		"armour_damage": body = "its weapons deal its armour more on every hit"
		"penetrate_suppress": body = "its weapons' Penetrate Suppresses each foe it reaches"
		"cleanse_self": body = "it is cleansed of every debuff a foe laid"
		"hold_status": body = "its %s does not decay" % str(status_name(str(v), v))
		"hold_all": body = "no %s decays this round, any unit's" % str(status_name(str(v), v))
		"ignore_armour": body = "its weapons ignore armour"
		"ignore_barrier": body = "its weapons ignore Barrier"
		"commit_double": body = "a weapon committed at %d %s deals ×%s base damage before modifiers, then every stack goes" % [int(eff.get("cap", 0)), str(status_name(str(eff.get("value", "")), vs)), str(eff.get("times", 2))]
		"rapid_on_kill": body = "a weapon use that defeats its target gains Rapid"
		"fill_on_kill": body = "a weapon use that defeats its target fills its %s to its most" % str(status_name(str(eff.get("value", "")), vs))
		"multiply_stacks": body = "the stacks it lays ×%s" % vs
		"free_reroll": body = "%s free reroll%s of this die a round" % [vs, "" if int(v) == 1 else "s"]
		"shield_zap": body = "each weapon it fires pays %d shield, when it holds that much, for +%s on its every blow" % [int(eff.get("cost", 0)), vs]
		"add_power": body = "its own number +%s" % vs
		"pull_heat": body = "takes all of its heat onto this machine" if bool(eff.get("all", false)) else "takes up to %s of its heat onto this machine" % vs
		"burn_share": body = "its overheat burns %s%% of its points, rounded down" % vs
		"add_shield": body = "+%s shield" % vs
		"shield_per_heat": body = "+%s shield for each point" % vs
		"refill_shield": body = "its shield recharges whole"
		"tick_hp": body = "%s damage per stack each turn" % vs
		"tick_hp_share": body = "loses %s%% of its current HP per stack each turn" % vs
		"skip_action": body = "skips its action"
		"disable_entry": body = "die entry %s switched off" % str(int(v) + 1)
		"corrupt_entry": body = "die entry %s bites its owner when spent" % str(int(v) + 1)
		"corrupt_bite": body = "bites its owner %s a stack when its entry is spent" % vs
		"cool_hitter": body = "a weapon's hit on it cools the hitter %s heat a stack" % vs
		"aftershock": body = "a weapon's hit on it brings another hit of %s a stack" % vs
		"paradox":
			body = "a foe gains a Paradox stack each time it gains a debuff other than Paradox or Suppressed, however many stacks; at %d or more every stack is consumed and it is Suppressed" % int(STATUS["paradox"].get("count", 5))   # Paradox's own count (27 November); an application a stack (Ryan, 30 November)
		"add_stacks":
			body = "every stack this machine applies is %s deeper" % vs
			if int(eff.get("per_heat", 0)) > 0:
				body += " for every %s heat it carries" % str(int(eff["per_heat"]))
		_: body = str(eff.get("effect", ""))
	if eff.has("per_stack"):
		var of := str(status_name(str(eff["per_stack"])))
		var step := step_of(eff)
		body += (" per stack of %s" % of) if step == 1 else (" for every %d %s it holds" % [step, of])
	if eff.has("per_target"):
		body += " per stack of %s on the foe" % str(status_name(str(eff["per_target"])))
	var lead := ""
	match str(eff.get("trigger", "")):
		"on_struck": lead = "on a foe's hit landing on it: "
		"on_hull_damage": lead = "on losing hull: "
		"on_turn_start": lead = "as its turn starts: "
		"on_carriage_swap": lead = "as its Carriages swap: "
		"on_blocked": lead = "on each blow of its weapons a foe's armour or Barrier takes whole: "
		"on_juggernaut": lead = "as it gains Juggernaut: "
		"on_skirmish_start": lead = "as the fight begins: "
		"on_shield_gain": lead = "on gaining shield: "
		"on_shield_granted": lead = "an ally this machine shields: "
		"on_buff_granted": lead = "an ally this machine spends equipment on: "
		"on_buffed": lead = "as it gains a buff: "
		"on_rolled": lead = "as its die rolls: "
		"on_heat_gain": lead = "on gaining heat: "
		"on_kill": lead = "after an attack that killed: "
		"on_round_kill": lead = "at the end of a round in which it killed: "
		"on_foe_killed": lead = "for each foe that falls in its fight: "
		"on_damage": lead = "after a spend of its weapons that damaged a foe: "
	match str(eff.get("when", "")):
		"target_status":
			# The status named, where one is (the Polar Bear's Lockdown: foes carrying Cryo), else any.
			var want := str(eff.get("status", ""))
			lead += ("foes carrying %s: " % str(status_name(want))) if STATUS.has(want) else "foes carrying a status: "
		"target_no_intent": lead += "foes showing no intent on this machine: "
		"target_unhurt": lead += "unhurt foes: "
		"attacker_status":
			var st := str(eff.get("status", ""))
			lead += "blows from foes carrying %s: " % (str(status_name(st)) if STATUS.has(st) else (st.capitalize() if not st.is_empty() else "a status"))
		"sealed": lead += "while sealed: "
		"juggernaut": lead += "while it holds Juggernaut: "
		"carriage": lead += "to Bravo: " if int(eff.get("carriage", 1)) == 2 else "to Alpha: "
		"commit_full": lead += "with its Commit double's store full: "
		"target_rank":
			var by := str(eff.get("reach", ""))
			lead += ("%s blows aimed at the %s rank: " % [by, str(eff.get("rank", "front"))]) if not by.is_empty() else ("aimed at the %s rank: " % str(eff.get("rank", "front")))
	if str(eff.get("when", "")).begins_with("tag_"):
		lead += "pieces tagged %s: " % str(eff["when"]).substr(4)
	if str(eff.get("once", "")) == "round":
		body += ", once a round"
	return lead + body


## The effects that apply to this component right now, as short tags with their source. A
## component's own passive is named first (the codex has its description), on any kind of
## entry. No screen lists them since the die's hold highlights a moved number instead (Ryan,
## 26 October); the tests read which passive reaches which entry through it.
static func explain(u, face: Face) -> Array[String]:
	var out: Array[String] = []
	if face == null:
		return out
	for m in live(u):
		if m.scope == LOADOUT and not m.component.is_empty() and m.component == face.component:
			out.append("passive: %s" % m.name)
	if not face.is_attack():
		return out
	# A status granted again in a later round is a second modifier of one status (16 October):
	# its effects are listed once.
	var listed := {}
	for m in live(u):
		if STATUS.has(m.id):
			if listed.has(m.id):
				continue
			listed[m.id] = true
		for eff in m.effects:
			var trig := str(eff.get("trigger", ""))
			var name := str(eff.get("effect", ""))
			if trig == "static" and name == "set_reach":
				if not str(eff.get("when", "")).begins_with("reach_") and _holds(u, eff, face) and effective_reach(u, face) == Face.reach_from_name(str(eff.get("value", ""))) and effective_reach(u, face) != face.reach:
					out.append("%s (%s)" % [effect_text(eff), m.name])
			elif trig == "static" and name == "grant_keyword":
				var kw := Face.keyword_from_name(str(eff.get("value", "")))
				if kw > 0 and not face.has(kw) and granted_keywords(u, face).has(kw):
					out.append("%s (%s)" % [effect_text(eff), m.name])
			elif trig == "static" and name == "spillover":
				# A rule written out (the Gearing's spill) reads the passive's own line, the
				# star's text: the player learns no keyword for it.
				if face.is_attack() and grants_spill(u, face):
					out.append("%s (%s)" % [written_out(m, eff), m.name])
			elif trig == "on_attack":
				# A condition on the target is shown as a rule (its lead says when), since
				# the row has no target in hand.
				var w := str(eff.get("when", ""))
				var on_target := w in ["target_status", "target_no_intent", "target_rank", "target_unhurt"]
				if w == "target_rank" and not str(eff.get("reach", "")).is_empty():
					on_target = effective_reach(u, face) == Face.reach_from_name(str(eff["reach"]))   # the Ram Frame's read: Direct entries only
				if on_target or _holds(u, eff, face):
					out.append("%s (%s)" % [effect_text(eff), m.name])
	return out


## The rules a live passive writes on this entry (the Gearing's spill): the passive's own line
## each, the text of the star the die draws for it, as the hold prints it.
static func written_rules(u, face: Face) -> Array[String]:
	var out: Array[String] = []
	if face == null or not face.is_attack() or not grants_spill(u, face):
		return out
	for m in live(u):
		for eff in m.effects:
			if str(eff.get("trigger", "")) != "static" or str(eff.get("effect", "")) != "spillover":
				continue
			var line := written_out(m, eff)
			if not out.has(line):
				out.append(line)
	return out


## The line a rule written out reads, the star's text: a module's rule (its `line`, the text's
## own, never the stat lines the module's description leads with), else the granting passive's
## description, else the effect's own words.
static func written_out(m, eff: Dictionary) -> String:
	var line := str(eff.get("line", m.description))
	return line if not line.is_empty() else effect_text(eff)


## Every live modifier as [name, description, source, scope, stacks, id]: the codex lists
## the loadout and battle ones, the hold popup the skirmish and round ones. One row a
## modifier, so a status granted in two rounds is two rows; the chips sum them by id.
static func describe(u) -> Array:
	var out: Array = []
	for m in live(u):
		if m.tags.has(ONCE):
			continue   # a once-a-round gate's mark: the engine's own note
		out.append([m.name, m.description, m.source, m.scope, m.stacks, m.id, m.component])
	return out
