class_name Face
extends RefCounted

## One entry of a die (the player sees no polyhedron, so shown text never says "face"; Face is the
## engine's name). Reads as: primary icon (kind and reach), a number (power), a list of keywords
## and a heat cost.
##
## A face is one flat number and involves no roll (rolled ranges gone since 2 November, Ryan:
## decided in play testing; the basics deal 3 for 4 heat). There are no crits (10 October):
## chances live on riders, never on the damage (bible section 5).
##
## One Face stands in three stages, told apart by three lists under RULE_PARTS (30
## November): the printed entry, content's and the die's, whose fields to_dict writes
## and from_dict reads; the entry in use (Effects.effective_face), the printed entry or a copy of
## it carrying what the machine's passives make of it, with EFFECTIVE_ONLY's fields beside; and
## the entry as shown (Skirmish.shown_face), the entry in use or a copy with SHOWN_ONLY's, the
## die's reading of a price or a count now. tests/test_face.gd holds every field to its stage,
## to the duplicate and to the dictionary, so a field added by hand to one list and not another
## fails the build.

enum Kind { ATTACK, SHIELD, VENT, BLANK, BUFF }   # ATTACK is a weapon and a debuff alike; SHIELD and VENT are kinds no die deals since the refit pass, run for the Integrated pieces that are one (the rules' No recovery on the die)
## Two reaches since 10 October (Ryan): Close, a worse Direct by design, is removed and melee
## is a tag. Direct was line of sight until 9 October.
enum Reach { NONE, DIRECT, INDIRECT, EVERY_FOE }   # Every Foe (4 November), below; Sweep, a rank picked and walked, went on 12 November
## Execute and Steady are retired (10 October): a threshold doubling is a hard sum hidden in
## a keyword, and a rolled weapon dealing its average is simply a flat one.
## Three rules that were keywords are rules written on their one piece since 15 November
## (Ryan's marks: "unique text, not a keyworded rider"), each a field below and its own mark on the die:
## the Web Bomb's web (`webs`, 18 October: the foe hit wears the Web Bomb's mark, and as the
## round ends the web bursts into a Suppress on it and the foe beside it, each for its next
## turn, Skirmish._burst_webs); the Combat Translocator's swap (`swaps`, Ryan's go of 19 October: the
## spend takes a second target, another foe or an empty slot, and the two trade places); and
## the Overrun Gearing's spill (`spills`, a module's, on the effective entry alone: damage past
## a kill in the front rank carries into the foe behind).
## Brittle (Ryan's go, 19 October; built 21 October; Flak until 15 November): Wainwright &
## Sutler's on-hit, a numbered keyword like Ablate and Cryo; each foe hit gains that many stacks
## of Brittle.
## Area by shape, numbered (Ryan, 28 October; the half retired): Spread N (id `cleave`) the
## foes beside the target in its rank, Penetrate N the other rank of its column, each foe past
## the target taking N as its blow's number. A piece may carry both (the plus round its target);
## Splash, the two at one number under one word, was cut on 15 November (Ryan: "It might be a
## more interesting game with only the other area shapes, with a few select pieces carrying both
## spread and penetrate together").
## Chain N (Ryan, 28 October; the kill and repeat and the ping retired; its random charge of
## 29 October retired 3 November for the Charged primer): Shock's other payoff, every other
## Shocked foe on the field taking N as its blow's number, wherever it stands and whatever the
## gun's reach, plain, no strike being aimed at it, so its Shock stands. A weapon's alone.
## Every Foe and Every Ally are targeting modes (Ryan, 4 November: "Silence should not narrow
## targeting modes, that's why I'm switching them to targeting modes"; keywords from 2 November):
## Every Foe a reach (dropped on any foe, it lands on every foe in the fight: a debuff's riders,
## the Shift Whistle's lure-all's among them, a weapon's number whole on each, the two gated
## specials' since 12 November); Every Ally and Every Other Ally `targets` (a shield's or a buff's: the whole
## team, its own machine among them, or every machine but its own, the Mooring Screens'; Ryan:
## "the difference is whether the center one is lit or not, its two modes"). `reaches_all` reads
## any of them.
enum Keyword { NONE, CLEAVE, PENETRATE, ABLATE, SUPPRESS, CHAIN, RAPID, CLEANSE, LURE, DISRUPT, SHOCK, CRYO, BRITTLE, EXPOSE, DISPEL, INSTANT, SAP, VOLATILE_GAS, AFTERSHOCK }
## Whom a component may be spent on (Ryan, 26 September): an attack (a weapon or a debuff)
## targets foes; a buff (a shield and a vent alike, the Integrated kinds) targets self and allies by default, and content may
## narrow one to self only or allies only, so the design space stays open; Every Ally and Every
## Other Ally (4 November), targeting modes, land on the whole team or every machine but its own.
enum Target { SELF_ALLY, SELF, ALLY, FOE, EVERY_ALLY, EVERY_OTHER_ALLY }

const KIND_NAMES := {
	Kind.ATTACK: "attack", Kind.SHIELD: "shield", Kind.VENT: "vent", Kind.BLANK: "blank", Kind.BUFF: "buff",
}
const REACH_NAMES := {
	Reach.NONE: "none", Reach.DIRECT: "direct", Reach.INDIRECT: "indirect", Reach.EVERY_FOE: "every_foe",
}
const KEYWORD_NAMES := {
	Keyword.NONE: "", Keyword.CLEAVE: "cleave", Keyword.PENETRATE: "penetrate", Keyword.ABLATE: "ablate",
	Keyword.SUPPRESS: "suppress",
	Keyword.CHAIN: "chain", Keyword.RAPID: "rapid", Keyword.CLEANSE: "cleanse",
	Keyword.LURE: "lure", Keyword.DISRUPT: "disrupt",
	Keyword.SHOCK: "shock",
	Keyword.CRYO: "cryo", Keyword.BRITTLE: "brittle",
	Keyword.EXPOSE: "expose",
	Keyword.DISPEL: "dispel", Keyword.INSTANT: "instant", Keyword.SAP: "sap",
	Keyword.VOLATILE_GAS: "volatile_gas",
	Keyword.AFTERSHOCK: "aftershock",
}
## What the player reads where it differs from the content id (the vocabulary's name).
## Purge (28 October) is one id on both sides, dispel.
## The status each foe hit gains from a keyword that lays one: the die's hold lists such a
## keyword as what the spend applies on hit, after its heat (Ryan, 25 October).
const KEYWORD_STATUS := {
	Keyword.ABLATE: "ablating", Keyword.CRYO: "cryoed", Keyword.BRITTLE: "brittled", Keyword.SHOCK: "shocked",
	Keyword.SUPPRESS: "suppressed", Keyword.EXPOSE: "exposure", Keyword.SAP: "sapped",
	Keyword.VOLATILE_GAS: "gassed",
	Keyword.AFTERSHOCK: "aftershocked",
}
## The keywords that carry a number, each in the field of its name on the entry: the stacks a
## rider lays (Ablate, Cryo, Brittle), the blow an area keyword deals each foe past the target
## (Spread, Penetrate; Ryan, 28 October) or the blow Chain deals each conductor (Chain,
## 28 October).
const NUMBER_FIELDS := {
	Keyword.ABLATE: "ablate", Keyword.CRYO: "cryo", Keyword.BRITTLE: "brittle",
	Keyword.CLEAVE: "cleave", Keyword.PENETRATE: "penetrate",
	Keyword.CHAIN: "chain", Keyword.DISPEL: "dispel", Keyword.SAP: "sap",
	Keyword.VOLATILE_GAS: "volatile_gas",
	Keyword.AFTERSHOCK: "aftershock",
}
## The area keywords (Ryan, 11 and 12 October; numbered 28 October; two since Splash's cut).
const AREA_KEYWORDS := [Keyword.CLEAVE, Keyword.PENETRATE]
const TARGET_NAMES := {
	Target.SELF_ALLY: "self_ally", Target.SELF: "self", Target.ALLY: "ally", Target.FOE: "foe", Target.EVERY_ALLY: "every_ally", Target.EVERY_OTHER_ALLY: "every_other_ally",
}
## Keywords that ride on a shield or vent component (spent on a machine, not a foe); every
## other keyword is an attack's, except the few that ride on anything. The validator holds
## content to this. Lure and disrupt (2 October) are attack keywords: they ride on any
## entry aimed at a foe, a weapon or equipment, whatever else it does.
## Shock (9 October) is an attack keyword too: every foe the blows reach and leave alive is
## Shocked.
const SUPPORT_KEYWORDS := [Keyword.CLEANSE]
## Keywords about the spend itself, not its target, so any kind of component may carry
## them: rapid (on a vent or a shield too since 9 October, the Wake Diffuser first) gives the
## machine its turn back whatever the component did, and instant (Ryan, 12 November) gives it
## back on a roll that may land on itself. Volatile rode here until 26 October, when it became
## a cost printed beside the heat (`volatile`, below), a keyword no longer.
const ANY_KEYWORDS := [Keyword.RAPID, Keyword.INSTANT]
## The keywords that give the machine its turn back once the entry is spent: Rapid's free reroll,
## never onto the entry just spent and the entry dark for the rest of the round (its own
## switch-off, never printed), and Instant's, a roll that may land on itself and darkens nothing
## (Ryan, 12 November: "rapid gets its innate cooldown zero back without the explicit display, and
## the rapid no cooldown pieces change to a new keyword: Instant (reroll after use, can land on
## itself)"). One entry carries one of them at most; the validator holds content to it.
const ACT_AGAIN_KEYWORDS := [Keyword.RAPID, Keyword.INSTANT]


static func keyword_label(k: int) -> String:
	return ContentDB.load_default().term_name(KEYWORD_NAMES[k])   # the vocabulary's name (Spread, Purge, Exposed), as a Sprite move's keywords read theirs

# Enum-typed members are declared as int: GDScript 4 reports a spurious "Face.Kind vs Kind"
# type mismatch when a class_name script is loaded from a headless -s runner.
var kind: int = Kind.ATTACK
var reach: int = Reach.DIRECT
var power: int = 20
var keywords: Array[int] = []
var heat: int = 0
var strikes: int = 1          # blows per use: a rapid-fire weapon lands many small hits (each lands its riders on its own)
var ablate: int = 0             # an attack with Ablate: the stacks of Ablating each blow leaves (Ryan, 18 October: a numbered keyword, never read off the damage)
var cryo: int = 0             # an attack with Cryo: the stacks of Cryo each foe it reaches gains (the Cryo Flinger, 20 October; a numbered keyword like Ablate)
var sap: int = 0              # an attack with Sap: the stacks of Sapped each foe hit gains (the Baboon's Redshift Emitter, 11 November; numbered like Brittle)
var volatile_gas: int = 0     # an attack with Volatile Gas: the stacks of it each Sprite hit gains, each turning into a random debuff as the round ends (the Cottonmouth's Volatile Gas Canister, Ryan, 27 November; numbered like Sap)
var aftershock: int = 0       # an attack with Aftershock: the stacks of it each Sprite hit gains a hit (the Giant Sloth's lights, Ryan, 30 November: "its a normal rider"; numbered like Sap)
var suppress_enforced: bool = false   # an attack whose target gains Suppressed as it resolves where it carries Enforced (the White Rhino's Magnetic Inversion Field, Ryan, 14 December: "If the target has Enforced, it gains Suppressed")
var reboots: bool = false     # spent, its machine reboots at once, its use done (the Heliographic Death Ray's, Ryan, 23 November: "The death ray does it's thing when used, then the Scorpion reboots"; the piece's own rule since 7 December, where the passive granted it)
var disrupts_attackers: bool = false   # a buff: every foe aiming at the machine it lands on is Disrupted (the Baboon's Retrocausal Shroud, 11 November)
var brittle: int = 0             # an attack with Brittle: the stacks of Brittle each foe hit gains (the Flakshot Repeater, 21 October; numbered like Ablate)
var cleave: int = 0           # an attack with Spread: the number each foe beside its target in its rank takes as its blow's (Ryan, 28 October: Spread N, the half retired)
var penetrate: int = 0        # an attack with Penetrate: the number the other rank of its target's column takes (Penetrate N)
var chain: int = 0            # an attack with Chain: the number every other Shocked foe on the field takes as its blow's (Chain N, 28 October)
var dispel: int = 0           # an attack or equipment with Purge: the stacks every buff of each foe it reaches loses (Purge N, 2 November)
var shield_cost: int = 0      # a cost (Ryan, 26 October): the shield a spend takes from its owner first; short of it the entry cannot be played
var short: bool = false       # shown only: its machine cannot pay the entry's price now, a shield cost or the count it spends (Skirmish.shown_face), struck through on the die like a dry gun
var form_name: String = ""    # a form's own name, printed, its entry's title while it is the form in use (the Giant Sloth's shots by their Charges, Ryan, 2 December: "Gamma burst is salvo, tritium slug for the concussion, neutron flash for the basic"): the piece's own at no Charge, each level's at its Charges
var overdrive: int = 0        # the effective entry only, never printed: a weapon as its machine carries Maximum Overdrive, the Ablate its use lays on its target at Resolve, every stack at once (the Puffin's Overdrive Injector in its Afterburner form; Ryan, 7 December), its machine losing them all with the use (Skirmish._spend_with_weapon)
var renamed: String = ""      # the effective entry only, never printed: the name a branch's step gives its piece (the Macaque's Aile Booster as its Blitzer or its Assaulter; Effects.entry_name), the readout's and the codex's in place of the component's
var volatile: int = 0         # a cost (Ryan, 26 October, a keyword with a chip until then): the hull a spend bites its owner, past shield and armour, before the component acts; it may wreck it (a numbered keyword since the stock pass's engine, 22 October; a constant of 10 before)
var gates: Dictionary = {}    # an attack: keyword name -> the condition it lands under, read against each foe at the spend before its own riders (the Suppression Battery's Suppress on a foe carrying Brittle; the stock pass's engine, 22 October)
var printed: Face = null      # an entry in use (Skirmish.entry_in_use, Effects.effective_face): the printed entry it was made from, which a second reading starts from; null on a printed entry
var extra_lines: Array = []   # the effective entry only, a merge's (the Cottonmouth's Spitter I): a further line of a keyword it carries, under a condition its own line lacks, each {keyword, number, gate}; a keyword lands where any of its lines would (Effects.gate_holds)
var keyword_from: Dictionary = {}   # the effective entry only, never printed: whence a keyword its machine gave it or raised came, keyword -> "ability" or "buff" (Effects.source_of), the colour its chip on the die wears (Ryan, 9 December: "So Primed would add a green ablate to a component, or colour an existing ablate green since its adding to it"); a keyword the piece prints has none
var rule_from: Dictionary = {}      # the effective entry only, never printed: the same for its rules, a rule's kind (rule_kinds) -> its source
var holds: String = ""        # an attack: the status its target keeps through this round's end, its halving skipped (the Hollow-point Harpoon's pin on Brittle)
var consumes: String = ""     # an attack: the status it consumes on its target, every stack, a point more a stack before the multiplies (the Backdraft Charge's Ablating, 22 October)...
var per_consumed: int = 1     # ...the damage a stack consumed adds
var ignores_armour: bool = false   # an attack: its blows take nothing off for a foe's armour, a rule written on the piece (Ryan, 15 November: "Ignores armour can be an explicitly written out property", where the Breach keyword stood on our side)
var ignores_ward: bool = false     # an attack: a foe's Ward turns none of its marks away (the Inertia Drill's, Ryan, 24 November: "Ignores Armour, Ward, and Barrier")
var ignores_barrier: bool = false  # an attack: a foe's Barrier takes none of its blows (the Inertia Drill's, the same day)
var swaps: bool = false   # an attack: the spend takes a second target, another foe or an empty slot, and the two trade places; a rule written on the piece, no keyword (the Combat Translocator's; Ryan, 15 November: "Can be unique text, not a keyworded rider")
var lights: bool = false  # an attack: its use lays its lights over the enemy's slots, one a column in the wave that holds the slot aimed at, and each bursts as the round ends, its number on its slot with the piece's Spread and Penetrate round it, every hit the use's (the Giant Sloth's gun at two Charges, Ryan, 30 November: "a series of glowing lights in a pattern over the enemy ranks ... At the end of the round, the lights explode"; Skirmish._lay_lights)
var webs: bool = false    # an attack: each foe hit wears the piece's web, which bursts as the round ends into a Suppress on it and the foe beside it, each for its next turn (the Web Bomb's; Ryan, 15 November: "It's a unique effect, and the debuff can be renamed \"web bomb.\"")
var pierces: int = 0      # the effective entry only, never printed: the armour each of its weapon's hits takes off a foe's before it counts (Caustic Coating's, a stack a point: the Cottonmouth's Stalker I, Ryan, 28 November; Foe.armour_for)
var bare_bonus: int = 0   # the effective entry only, never printed: what each of its weapon's hits adds where a pierce leaves the foe no armour (Caustic Coating's 2; Effects.attack)
var spills: bool = false  # the effective entry only, never printed: damage past a kill in the front rank carries into the foe behind (the Overrun Gearing's, a module's; Ryan, 15 November: "As a module only effect, this does not need to be a keyword"; Effects.grants_spill)
var self_ablate: int = 0        # an attack: spending it sets its own machine Ablating, this many stacks (the Stoker's, the stock pass's landing, 22 October; a price in its own shield since Ablate, 15 November)
var self_vent: int = 0          # an attack: spending it cools its own machine this much, once the spend's heat has landed (the Nemesis's Knuckles of Fury, Ryan, 23 November: "It deals damage and cools the Nemesis by 3")
var during: String = ""         # any entry: a status whose holding on its own machine gives the entry during_keywords (the Knuckles of Fury's Instant during Rage, Ryan, 23 November: "When in Rage, it has Instant"; its line his of 24 November, "During Rage, gain Instant.", gameplay text since 17 December: "that was never the intention. it should be in gameplay text")
var during_keywords: Array[int] = []   # what the entry gains while `during` holds on its machine (Effects.effective_face)
var component: String = ""    # the component this entry is (content id); "" for an empty hardpoint
var fixed: bool = false       # built into the chassis (no hardpoint); false means this entry is a hardpoint
var disabled: bool = false    # a stand-in for an entry a status has switched off: blank for now, the real one is untouched
var targets: int = Target.SELF_ALLY   # an entry spent on a machine (a buff; an Integrated shield or vent alike): whom it may be spent on; an attack is always FOE
var buff_status: String = ""  # a buff: the engine status it grants (Effects.STATUS id), with...
var buff_stacks: int = 1      # ...this many stacks...
var buff_rounds: int = 1      # ...through the end of this many rounds (1: this round)
var front_status: String = "" # a buff: the foe status it lays on the foe in front of the machine it lands on (the Photosphere Lance's Weakened), with...
var front_stacks: int = 0     # ...this many stacks
var vents_all: bool = false   # an attack that fires the machine's whole heat: the gauge is empty after the shot...
var power_per_heat: int = 0   # ...and each `per_heat` heat it fired adds this to the blow (the Heliographic Death Ray; the Buzzard's cannon first, 28 September)
var per_heat: int = 10        # ...the heat a step of power_per_heat stands for (the stock pass, 22 October: a field, 10 until the content landing)
var spends_shield: bool = false   # an attack that fires its machine's whole shield, leaving it at nothing, broken (the Shield-burner Cannon since 18 November: Ryan, "the cannon fires its whole field")...
var power_per_shield: int = 0   # ...and each `per_shield` shield it fired adds this to the blow, as power_per_heat does for heat
var per_shield: int = 2       # ...the shield a step of power_per_shield stands for
var power_per_missing: int = 0   # an attack: added for every per_missing HP its target is missing (10 October; flat, shown on the hover)...
var per_missing: int = 20     # ...the HP a step of power_per_missing stands for (the stock pass, 22 October: a field, 20 until the content landing)
var finisher: int = 0         # an attack: its number times this against a foe at half its HP or less, read as the hit judges the foe (the Kite's Pinion Driver, 11 November: the Coriolis's slope as one step); 0 for none
# The Quintessence Tap's (the Ammit's, Ryan, 12 November: "Consume up to 5 souls, granting 1 Empowered per soul"; "No Empowered decays this round. And I mean none, not ally or enemy"):
var spends: String = ""       # a buff: the status of its own machine it spends for its stacks, a stack granted a stack spent (its Essence); with none to spend the entry cannot be played
var spends_up_to: int = 0     # ...the most it spends, and so the most it grants (five); buff_stacks holds it as built, and what it would take now on the die as shown (Skirmish.shown_face)
# The Puffin's dump (Ryan, 11 November: "A locked piece can transfer the Puffins heat to another unit along with a buff based on heat moved"; "just allies"):
var passes_heat: bool = false  # a buff on an ally: its machine's heat, its overheat with it, passes onto the ally it is spent on, or split evenly over every other Frame where it targets them all (the Puffin's Heatsink)...
var heat_per_stack: int = 0    # ...and the ally gains a stack of its status for every this many heat passed, rounded down (2); buff_stacks holds what it would grant now on the die as shown (Skirmish.shown_face)...
var pass_to_pct: int = 0       # ...until the ally carries this share of its own maximum, in percent, rounded down, what it cannot take staying on the machine (60; Ryan, 5 December: "until the target has 75% heat", 7 December: "I'd rather lower the percentage, say 50 or 60%")
var holds_all: String = ""    # any entry: once it is spent, no unit's stacks of this status run down at this round's end, either side's (Skirmish.round_holds)
var advances_by: String = ""  # a buff on a stepping die: the store whose stacks it moves the cylinder by, at least 1, in place of its own roll (the Cassowary's Negentropy Spinner, Ryan, 26 November: "Advance components a number of places equal to current Sustained Recoil")
var advance_now: int = -1     # shown only: the places it would move now, and...
var advance_onto: String = "" # ...the component it would land on (Skirmish.shown_face), for its readout's line; -1 and "" off a fight
var cools_now: int = -1       # shown only: the heat a use would take off its own machine now (Skirmish.use_cooling: the Knuckles of Fury's Lose 3 at the heat it carries, the Heliographic Death Ray's all), at its foot in the cooling's blue; -1 off a fight
var empties_hopper: bool = false   # an attack: spent, it empties its machine's hopper and strikes once for every Ore it empties, a dead entry while the hopper is empty; it puts no Ore in (the Bullion Fragmenter, Ryan, 20 November)
var braces: int = 0           # any entry: spending it Armours its owner, this many stacks, until its side's next turn begins (the Breaching Plow, 12 October)
var cooldown: int = -1        # any entry: the rounds it sits out once spent, after the round of the spend (Ryan, 14 October; counted so since 12 November: "change the count so 1 is how I intended"), printed on it; -1 or 0, none (Rapid's own switch-off is the keyword's, never printed)
var team_rerolls: int = 0     # equipment: spending it gives the team this many rerolls this round, at once and past the round's two (the Reveille Horn, the Immelmann Booster; Ryan, 15 November, in the place of the Rallied buff: "This doesn't need to be a temporary buff or a keyword")
var turns_die: bool = false   # a buff on itself that swaps a folded die's Carriages and gives the turn back, its roll landing among the Carriage it swapped to and never on itself (the Clydesdale's Changeover: Ryan, 11 November; Instant since 2 December, its roll leaving it out since 9 December)
## Reaches every foe in the fight (an attack: the Shift Whistle's lure-all), or the whole team or every machine but its own (a shield or a buff: the
## Swallowtail's Mooring Screens the latter): its targeting mode, Every Foe, Every Ally or Every
## Other Ally (4 November). Setting it on
## gives the entry the mode that reaches all it may be spent on (any foe; itself and its allies the
## whole team, its allies every other ally); off, the one target it may be dropped on.
var reaches_all: bool:
	get:
		return reach == Reach.EVERY_FOE or targets == Target.EVERY_ALLY or targets == Target.EVERY_OTHER_ALLY
	set(on):
		if kind == Kind.ATTACK:
			if on:
				reach = Reach.EVERY_FOE
			elif reach == Reach.EVERY_FOE:
				reach = Reach.INDIRECT
		elif kind != Kind.BLANK:
			if on and targets == Target.SELF_ALLY:
				targets = Target.EVERY_ALLY
			elif on and targets == Target.ALLY:
				targets = Target.EVERY_OTHER_ALLY
			elif not on and targets == Target.EVERY_ALLY:
				targets = Target.SELF_ALLY
			elif not on and targets == Target.EVERY_OTHER_ALLY:
				targets = Target.ALLY
var gathers_mines: bool = false   # an attack: every Mine on the field's other foes joins its target's (the Lammergeier's Lorentz Contractor, Ryan, 9 November)
var detonates: bool = false   # an attack: its target's Mine blows now, on it and every foe round it, after the spend's own Mine joined it (the Lammergeier's Syrinx Drone, Ryan, 9 November)
# The Swallowtail's locked pieces (Ryan's go, 21 October; built that day):
var vents: int = 0            # a shield: the heat it also takes off the machine it shields, first (the Sutler's Hoist)
var fills_shield: bool = false   # a shield: it fills the machine's shield to its maximum (the Hoist's charged form)
var cools_all: bool = false   # a shield: it takes the machine's heat to nothing first (the Hoist's charged form)
var not_acted: bool = false   # a buff reaching every ally: only those yet to act this round gain it (the Mooring Screens' Phased)
var act_again: bool = false   # a buff on an ally whose die is spent: it rolls again and the ally acts again (the Reveille Horn's charged form)
var charged: Dictionary = {}  # a locked piece's charged form, what a muster buys (read by charged_form)
var levels: Array = []        # a locked piece's forms by the Charges of its store, each a whole entry as content writes one, the first at one Charge, the piece itself at none (the Giant Sloth's gun, Ryan, 30 November: "Each charge level fundamentally changes the gun and consumes all charge"; level_form)...
var level_store: String = ""  # ...and the store whose Charges pick the form (an Effects.STATUS store with a step: the battery's Power)
# The Musk Ox's (Ryan's go, 21 October; built that day):
var ammo_per_foe_hit: int = 0 # an attack: ammo back to its forging machine for every foe its blows reach (the Shrapnel Recuperator)
var spends_magazine: bool = false   # an attack: the whole magazine its price (the Unrestricted Expenditure)
var magazine_min: int = 0     # with spends_magazine: the ammo the magazine must hold for it to fire (Ryan, 12 November: "needing 8 heat/ammo to fire their specials"); 0 for any
var split: int = 1            # the effective entry only, never printed: each roll serves this many strikes at its number divided among them, rounded down (the Skua's Split-cycle Breech; Effects.split_of)
var reloads_ammo: int = 0     # a vent: ammo it adds to its forging machine as it is spent (the quick reload; the Forge counts it as no vent)
var ammo: int = 0             # shown only: what a forging machine's gun costs it in ammo now (Skirmish.shown_face), its heat slot's place on the die
var dry: bool = false         # shown only: the magazine cannot pay that price, so the gun cannot be spent
# What a spend at a foe lays on its own machine: each {status, stacks, per_foe, cap}, a machine
# buff, its stacks once or once for every foe the spend reached, up to the cap it names (0 for
# none). Printed on a piece (the Hardlight Pulse's Hardened Light 1, up to 3: Ryan, 18 November)
# and taken further on the entry as spent by an upgrade's branch (Effects.self_grants).
var self_statuses: Array = []
# The Giant Petrel's locked pieces (Ryan's go, 21 October; built 30 October):
var action_price: int = 0     # a buff: on an ally whose die is spent, the team's rerolls it pays, and the ally's die rolls again, never onto the entry it showed, and it acts again (the Immelmann Booster); on itself, its status
var rolls_target: bool = false   # a buff: the die of the machine it lands on rolls again, never onto the entry showing; nothing on a spent die (the Reheat Uplink)
var kill_rerolls: int = 0     # an attack: if its spend kills, the team gains this many rerolls this round, banked if unspent (the Spindrift Salvo)
var tags: Array[String] = []  # its component's tags (10 October): build flavour that never carries a rule; a passive may read one


## `kws` may be a single Keyword or an Array of them.
static func attack(pwr: int, rch: int = Reach.DIRECT, kws = [], ht: int = 0) -> Face:
	var f := Face.new()
	f.kind = Kind.ATTACK
	f.targets = Target.FOE
	f.reach = rch
	f.power = pwr
	f.heat = ht
	if kws is Array:
		for k in kws:
			f.add_keyword(k)
	else:
		f.add_keyword(kws)
	return f


static func shield(pwr: int) -> Face:
	var f := Face.new()
	f.kind = Kind.SHIELD
	f.reach = Reach.NONE
	f.power = pwr
	return f


static func vent(pwr: int) -> Face:
	var f := Face.new()
	f.kind = Kind.VENT
	f.reach = Reach.NONE
	f.power = pwr
	return f


## A buff (decided 29 September): equipment that grants `status` to the machine it is spent
## on, `stacks` deep, through the end of `rounds` rounds. The status names what it does.
static func buff(status: String, stacks: int = 1, rounds: int = 1) -> Face:
	var f := Face.new()
	f.kind = Kind.BUFF
	f.reach = Reach.NONE
	f.power = 0
	f.buff_status = status
	f.buff_stacks = maxi(1, stacks)
	f.buff_rounds = maxi(1, rounds)
	return f


static func blank() -> Face:
	var f := Face.new()
	f.kind = Kind.BLANK
	f.reach = Reach.NONE
	f.power = 0
	return f


## What the die shows while an entry is disabled: blank, but still that component's slot.
static func disabled_stand_in(original: Face) -> Face:
	var f := blank()
	f.disabled = true
	f.component = original.component
	f.fixed = original.fixed
	return f


## A hardpoint with nothing in it: an entry on the die that does nothing when it comes up.
static func empty_slot() -> Face:
	return blank()


static func keyword_from_name(name: String) -> int:
	for k in KEYWORD_NAMES.keys():
		if KEYWORD_NAMES[k] == name:
			return k
	return -1


static func kind_from_name(name: String) -> int:
	for k in KIND_NAMES.keys():
		if KIND_NAMES[k] == name:
			return k
	return -1


static func reach_from_name(name: String) -> int:
	for r in REACH_NAMES.keys():
		if REACH_NAMES[r] == name:
			return r
	return -1


static func target_from_name(name: String) -> int:
	for t in TARGET_NAMES.keys():
		if TARGET_NAMES[t] == name:
			return t
	return -1


## Build from content JSON: {"kind": "attack", "reach": "direct", "power": 20,
## "keywords": ["cleave"], "heat": 10}. Unknown names are ignored here; the
## content validator reports them.
static func from_dict(d: Dictionary) -> Face:
	var f := Face.new()
	var k := kind_from_name(str(d.get("kind", "attack")))
	f.kind = k if k >= 0 else Kind.ATTACK
	var r := reach_from_name(str(d.get("reach", "direct" if f.kind == Kind.ATTACK else "none")))
	f.reach = r if r >= 0 else Reach.NONE
	f.power = int(d.get("power", 0))
	f.heat = int(d.get("heat", 0))
	f.strikes = maxi(1, int(d.get("strikes", 1)))
	if f.kind == Kind.ATTACK:
		f.targets = Target.FOE
	else:
		var t := target_from_name(str(d.get("targets", "self_ally")))
		f.targets = t if t >= 0 and t != Target.FOE else Target.SELF_ALLY
	if f.kind == Kind.BUFF:
		f.buff_status = str(d.get("status", ""))
		f.buff_stacks = maxi(1, int(d.get("stacks", 1)))
		f.buff_rounds = maxi(1, int(d.get("rounds", 1)))
		f.disrupts_attackers = bool(d.get("disrupts_attackers", false))
		var front = d.get("in_front", {})
		if front is Dictionary and not front.is_empty():
			f.front_status = str(front.get("status", ""))
			f.front_stacks = maxi(1, int(front.get("stacks", 1)))
		# A buff that spends a count of its machine's for its stacks (the Quintessence Tap): the most it
		# spends is the most it grants, and a save's `stacks` beside it says no more than that.
		f.spends = str(d.get("spends", ""))
		if not f.spends.is_empty():
			f.spends_up_to = maxi(1, int(d.get("spends_up_to", 1)))
			f.buff_stacks = f.spends_up_to
		# A buff that passes its machine's heat for its stacks (the Puffin's dump): as built it grants
		# none, its stacks what the heat passed makes, and a save's `stacks` beside it says what it showed.
		f.passes_heat = bool(d.get("passes_heat", false))
		if f.passes_heat:
			f.heat_per_stack = maxi(1, int(d.get("heat_per_stack", 1)))
			f.pass_to_pct = clampi(int(d.get("pass_to_pct", 100)), 1, 100)
			f.buff_stacks = maxi(0, int(d.get("stacks", 0)))
	f.holds_all = str(d.get("holds_all", ""))
	f.reboots = d.get("reboots", false) is bool and d.get("reboots", false)
	if f.kind == Kind.ATTACK:
		f.vents_all = bool(d.get("vents_all", false))
		f.power_per_heat = maxi(0, int(d.get("power_per_heat", 0))) if f.vents_all else 0
		f.per_heat = maxi(1, int(d.get("per_heat", 10)))
		f.spends_shield = bool(d.get("spends_shield", false))
		f.power_per_shield = maxi(0, int(d.get("power_per_shield", 0))) if f.spends_shield else 0
		f.per_shield = maxi(1, int(d.get("per_shield", 2)))
		f.power_per_missing = maxi(0, int(d.get("power_per_missing", 0)))
		f.per_missing = maxi(1, int(d.get("per_missing", 20)))
		f.finisher = maxi(0, int(d.get("finisher", 0)))
		f.ablate = maxi(0, int(d.get("ablate", 0)))   # add_keyword gives an Ablate entry one stack when it says none
		f.cryo = maxi(0, int(d.get("cryo", 0)))
		f.brittle = maxi(0, int(d.get("brittle", 0)))
		f.sap = maxi(0, int(d.get("sap", 0)))
		f.volatile_gas = maxi(0, int(d.get("volatile_gas", 0)))
		f.aftershock = maxi(0, int(d.get("aftershock", 0)))
		f.suppress_enforced = d.get("suppress_enforced", false) is bool and d.get("suppress_enforced", false)
		f.cleave = maxi(0, int(d.get("cleave", 0)))   # add_keyword gives an area keyword a number of one when it says none
		f.penetrate = maxi(0, int(d.get("penetrate", 0)))
		f.chain = maxi(0, int(d.get("chain", 0)))   # add_keyword gives Chain a number of one when it says none
		f.dispel = maxi(0, int(d.get("dispel", 0)))   # Purge N (2 November); one when it says none
		var g = d.get("gates", {})
		f.gates = (g as Dictionary).duplicate(true) if g is Dictionary else {}
		f.consumes = str(d.get("consumes", ""))
		f.holds = str(d.get("holds", ""))
		f.per_consumed = maxi(1, int(d.get("per_consumed", 1)))
		f.self_ablate = maxi(0, int(d.get("self_ablate", 0)))
		f.self_vent = maxi(0, int(d.get("self_vent", 0)))
		f.ignores_armour = d.get("ignores_armour", false) is bool and d.get("ignores_armour", false)
		f.ignores_ward = d.get("ignores_ward", false) is bool and d.get("ignores_ward", false)
		f.ignores_barrier = d.get("ignores_barrier", false) is bool and d.get("ignores_barrier", false)
		f.swaps = d.get("swaps", false) is bool and d.get("swaps", false)
		f.webs = d.get("webs", false) is bool and d.get("webs", false)
		f.lights = d.get("lights", false) is bool and d.get("lights", false)
		f.empties_hopper = d.get("empties_hopper", false) is bool and d.get("empties_hopper", false)
	f.form_name = str(d.get("form_name", ""))
	f.braces = maxi(0, int(d.get("braces", 0)))
	f.volatile = maxi(0, int(d.get("volatile", 0)))
	f.shield_cost = maxi(0, int(d.get("shield_cost", 0)))
	f.cooldown = maxi(0, int(d["cooldown"])) if d.has("cooldown") else -1
	f.turns_die = bool(d.get("turns_die", false)) and f.kind == Kind.BUFF
	f.advances_by = str(d.get("advances_by", "")) if f.kind == Kind.BUFF else ""
	f.team_rerolls = maxi(0, int(d.get("team_rerolls", 0))) if f.kind == Kind.BUFF else 0
	f.gathers_mines = bool(d.get("gathers_mines", false)) and f.kind == Kind.ATTACK
	f.detonates = bool(d.get("detonates", false)) and f.kind == Kind.ATTACK
	f.vents = maxi(0, int(d.get("vents", 0))) if f.kind == Kind.SHIELD and not (d.get("vents") is String) else 0
	f.fills_shield = bool(d.get("fills_shield", false)) and f.kind == Kind.SHIELD
	f.cools_all = bool(d.get("cools_all", false)) and f.kind == Kind.SHIELD
	f.not_acted = bool(d.get("not_acted", false)) and f.kind == Kind.BUFF
	f.act_again = bool(d.get("act_again", false)) and f.kind == Kind.BUFF
	var cd = d.get("charged", {})
	f.charged = (cd as Dictionary).duplicate(true) if cd is Dictionary else {}
	var lv = d.get("levels", [])
	f.levels = (lv as Array).duplicate(true) if lv is Array else []
	f.level_store = str(d.get("level_store", ""))
	f.ammo_per_foe_hit = maxi(0, int(d.get("ammo_per_foe_hit", 0))) if f.kind == Kind.ATTACK else 0
	f.spends_magazine = bool(d.get("spends_magazine", false)) and f.kind == Kind.ATTACK
	f.magazine_min = maxi(0, int(d.get("magazine_min", 0))) if f.spends_magazine else 0
	f.reloads_ammo = maxi(0, int(d.get("reloads_ammo", 0))) if f.kind != Kind.ATTACK and f.kind != Kind.BLANK else 0
	var deal = d.get("ally_action", {})
	f.action_price = maxi(0, int((deal as Dictionary).get("rerolls", 0))) if f.kind == Kind.BUFF and deal is Dictionary else 0
	var dur = d.get("during", {})
	if dur is Dictionary and not str(dur.get("status", "")).is_empty():
		f.during = str(dur["status"])
		for name in dur.get("keywords", []):
			var gained := keyword_from_name(str(name))
			if gained > Keyword.NONE and not f.during_keywords.has(gained):
				f.during_keywords.append(gained)
	f.rolls_target = bool(d.get("rolls_target", false)) and f.kind == Kind.BUFF
	f.kill_rerolls = maxi(0, int(d.get("kill_rerolls", 0))) if f.kind == Kind.ATTACK else 0
	if f.kind == Kind.ATTACK and d.get("self_statuses", null) is Array:
		for g in d["self_statuses"]:
			if g is Dictionary and not str(g.get("status", "")).is_empty():
				f.self_statuses.append({"status": str(g["status"]), "stacks": maxi(1, int(g.get("stacks", 1))), "per_foe": bool(g.get("per_foe", false)), "cap": maxi(0, int(g.get("cap", 0)))})
	for name in d.get("keywords", []):
		var kw := keyword_from_name(str(name))
		if kw > 0:
			f.add_keyword(kw)
	return f


func to_dict() -> Dictionary:
	var names: Array[String] = []
	for k in keywords:
		names.append(KEYWORD_NAMES[k])
	var d := {
		"kind": KIND_NAMES[kind], "reach": REACH_NAMES[reach], "power": power,
		"keywords": names, "heat": heat,
	}
	if strikes > 1:
		d["strikes"] = strikes
	if kind != Kind.ATTACK and targets != Target.SELF_ALLY:
		d["targets"] = TARGET_NAMES[targets]
	if kind == Kind.BUFF:
		d["status"] = buff_status
		d["stacks"] = buff_stacks
		d["rounds"] = buff_rounds
		if not front_status.is_empty():
			d["in_front"] = {"status": front_status, "stacks": front_stacks}
		if not spends.is_empty():
			d["spends"] = spends
			d["spends_up_to"] = spends_up_to
		if passes_heat:
			d["passes_heat"] = true
			d["heat_per_stack"] = heat_per_stack
			d["pass_to_pct"] = pass_to_pct
	if not holds_all.is_empty():
		d["holds_all"] = holds_all
	if reboots:
		d["reboots"] = true
	if vents_all:
		d["vents_all"] = true
		if power_per_heat > 0:
			d["power_per_heat"] = power_per_heat
			d["per_heat"] = per_heat
	if spends_shield:
		d["spends_shield"] = true
		if power_per_shield > 0:
			d["power_per_shield"] = power_per_shield
			d["per_shield"] = per_shield
	if power_per_missing > 0:
		d["power_per_missing"] = power_per_missing
		d["per_missing"] = per_missing
	if finisher > 1:
		d["finisher"] = finisher
	if ablate > 0 and has(Keyword.ABLATE):
		d["ablate"] = ablate
	if cryo > 0 and has(Keyword.CRYO):
		d["cryo"] = cryo
	if brittle > 0 and has(Keyword.BRITTLE):
		d["brittle"] = brittle
	if sap > 0 and has(Keyword.SAP):
		d["sap"] = sap
	if volatile_gas > 0 and has(Keyword.VOLATILE_GAS):
		d["volatile_gas"] = volatile_gas
	if aftershock > 0 and has(Keyword.AFTERSHOCK):
		d["aftershock"] = aftershock
	if suppress_enforced:
		d["suppress_enforced"] = true
	if disrupts_attackers:
		d["disrupts_attackers"] = true
	if not is_debuff():
		for kw in AREA_KEYWORDS:
			if has(kw) and number_of(kw) > 0:
				d[NUMBER_FIELDS[kw]] = number_of(kw)   # a debuff's area deals nothing, so it prints no number
		if has(Keyword.CHAIN) and chain > 0:
			d["chain"] = chain
	if has(Keyword.DISPEL) and dispel > 0:
		d["dispel"] = dispel
	if volatile > 0:
		d["volatile"] = volatile
	if shield_cost > 0:
		d["shield_cost"] = shield_cost
	if not gates.is_empty():
		d["gates"] = gates.duplicate(true)
	if not holds.is_empty():
		d["holds"] = holds
	if not consumes.is_empty():
		d["consumes"] = consumes
		d["per_consumed"] = per_consumed
	if self_ablate > 0:
		d["self_ablate"] = self_ablate
	if self_vent > 0:
		d["self_vent"] = self_vent
	if ignores_armour:
		d["ignores_armour"] = true
	if ignores_ward:
		d["ignores_ward"] = true
	if ignores_barrier:
		d["ignores_barrier"] = true
	if swaps:
		d["swaps"] = true
	if webs:
		d["webs"] = true
	if lights:
		d["lights"] = true
	if not form_name.is_empty():
		d["form_name"] = form_name
	if empties_hopper:
		d["empties_hopper"] = true
	if braces > 0:
		d["braces"] = braces
	if cooldown >= 0:
		d["cooldown"] = cooldown
	if turns_die:
		d["turns_die"] = true
	if not advances_by.is_empty():
		d["advances_by"] = advances_by
	if team_rerolls > 0:
		d["team_rerolls"] = team_rerolls
	if gathers_mines:
		d["gathers_mines"] = true
	if detonates:
		d["detonates"] = true
	if vents > 0:
		d["vents"] = vents
	if fills_shield:
		d["fills_shield"] = true
	if cools_all:
		d["cools_all"] = true
	if not_acted:
		d["not_acted"] = true
	if act_again:
		d["act_again"] = true
	if not charged.is_empty():
		d["charged"] = charged.duplicate(true)
	if not levels.is_empty():
		d["levels"] = levels.duplicate(true)
	if not level_store.is_empty():
		d["level_store"] = level_store
	if ammo_per_foe_hit > 0:
		d["ammo_per_foe_hit"] = ammo_per_foe_hit
	if spends_magazine:
		d["spends_magazine"] = true
	if magazine_min > 0:
		d["magazine_min"] = magazine_min
	if reloads_ammo > 0:
		d["reloads_ammo"] = reloads_ammo
	if action_price > 0:
		d["ally_action"] = {"rerolls": action_price}
	if not during.is_empty():
		var gains: Array[String] = []
		for k in during_keywords:
			gains.append(KEYWORD_NAMES[k])
		d["during"] = {"status": during, "keywords": gains}
	if rolls_target:
		d["rolls_target"] = true
	if kill_rerolls > 0:
		d["kill_rerolls"] = kill_rerolls
	if not self_statuses.is_empty():
		d["self_statuses"] = self_statuses.duplicate(true)
	return d


func add_keyword(kw: int) -> void:
	if kw > Keyword.NONE and not keywords.has(kw):
		keywords.append(kw)
	if kw == Keyword.ABLATE and ablate <= 0:
		ablate = 1   # an Ablate entry says its stacks; one when nothing says (a synthetic entry, an old save)
	if kw == Keyword.CRYO and cryo <= 0:
		cryo = 1
	if kw == Keyword.BRITTLE and brittle <= 0:
		brittle = 1
	if kw == Keyword.SAP and sap <= 0:
		sap = 1
	if kw == Keyword.VOLATILE_GAS and volatile_gas <= 0:
		volatile_gas = 1
	if kw == Keyword.AFTERSHOCK and aftershock <= 0:
		aftershock = 1
	if kw == Keyword.DISPEL and dispel <= 0:
		dispel = 1   # Purge says its number; one when nothing says
	if (AREA_KEYWORDS.has(kw) or kw == Keyword.CHAIN) and int(get(NUMBER_FIELDS[kw])) <= 0:
		set(NUMBER_FIELDS[kw], 1)   # an area keyword or Chain says its number; one when nothing says (a synthetic entry, an old save)


func has(kw: int) -> bool:
	return keywords.has(kw)


## The rules an entry prints beside its keywords, each a field (each its own mark on the die,
## DieFaceView.rule_mark: has_unique_rule reads them, with a gate, a finish past one and the two below). A spill is the effective entry's alone and
## a charged form is what a muster buys, so neither is merged.
const RULE_FIELDS := ["vents_all", "spends_shield", "power_per_missing", "finisher", "consumes", "holds",
	"front_status", "disrupts_attackers", "self_ablate", "self_vent", "ignores_armour", "ignores_ward",
	"ignores_barrier", "swaps", "webs", "lights", "empties_hopper", "braces", "turns_die", "advances_by", "team_rerolls",
	"gathers_mines", "detonates", "fills_shield", "cools_all", "act_again", "ammo_per_foe_hit", "spends_magazine",
	"self_statuses", "action_price", "rolls_target", "kill_rerolls", "spends", "holds_all", "passes_heat",
	"suppress_enforced", "reboots", "during"]
## A rule read with more than its own field: its count, what a match adds, and its terms, what two
## lines of it must share to be one. Any other rule is a flag, a count or a named status alone.
const RULE_PARTS := {
	"vents_all": {"count": "power_per_heat", "terms": ["per_heat"]},
	"spends_shield": {"count": "power_per_shield", "terms": ["per_shield"]},
	"power_per_missing": {"count": "power_per_missing", "terms": ["per_missing"]},
	"consumes": {"count": "per_consumed", "terms": ["consumes"]},
	"front_status": {"count": "front_stacks", "terms": ["front_status"]},
	"spends": {"count": "spends_up_to", "terms": ["spends"]},
	"passes_heat": {"count": "", "terms": ["heat_per_stack", "pass_to_pct"]},
	"spends_magazine": {"count": "", "terms": ["magazine_min"]},
	"during": {"count": "", "terms": ["during_keywords"]},
}
## The entry's stages, by their fields (the header above): the entry in use alone carries these,
## never printed, never saved (the printed entry it was made from, a merge's further lines, whence
## what its machine gave it came, Caustic Coating's pierce and bite, a module's spill, a split's
## count, a step's name for the piece and the Maximum Overdrive its machine carries)...
const EFFECTIVE_ONLY := ["printed", "extra_lines", "keyword_from", "rule_from", "pierces", "bare_bonus", "spills", "split", "renamed", "overdrive"]
## ...the entry as shown alone these (a price its machine cannot pay, a forging gun's ammo and
## whether it is dry, a stepping die's move now, the heat a use would take off its machine now)...
const SHOWN_ONLY := ["short", "ammo", "dry", "advance_now", "advance_onto", "cools_now"]
## ...and these are the die's slot, the loader's and the engine's, no part of the entry's own
## dictionary (its component, an Integrated piece, a stand-in for a dark entry, the component's
## tags). Every other field is printed: to_dict writes it and from_dict reads it.
const SLOT_FIELDS := ["component", "fixed", "disabled", "tags"]


## Whether a field holds nothing: false, nought, an empty name or an empty list.
static func _blank(v) -> bool:
	match typeof(v):
		TYPE_BOOL:
			return not v
		TYPE_INT, TYPE_FLOAT:
			return v == 0
		TYPE_STRING, TYPE_STRING_NAME, TYPE_ARRAY, TYPE_DICTIONARY:
			return v.is_empty()
	return v == null


## Every keyword line the entry carries: one a keyword, at its number and under its gate ({} where it
## always lands), then each further line a merge appended (extra_lines, marked `extra`).
func keyword_lines() -> Array:
	var out: Array = []
	for k in keywords:
		out.append({"keyword": k, "number": number_of(k), "gate": gates.get(KEYWORD_NAMES[k], {})})
	for l in extra_lines:
		out.append((l as Dictionary).merged({"extra": true}))
	return out


## Another entry appended to this one, anything that matches merged (the Cottonmouth's Spitter I; Ryan,
## 29 November: "take the previous one, and append it to the new one, and merge anything that's a
## match"): each of its keyword lines one with this one's of that keyword under the same condition,
## its number added ("add, not replace"), and a line of its own under another ("If one has ablate,
## and the other has ablate with a condition, those should not get merged"); each rule it prints one
## with this one's under the same terms, its count added.
func merge_from(other: Face) -> void:
	for line in other.keyword_lines():
		_append_line(int(line["keyword"]), int(line["number"]), line["gate"])
	for field in RULE_FIELDS:
		var theirs = other.get(field)
		if _blank(theirs):
			continue
		var parts: Dictionary = RULE_PARTS.get(field, {})
		var count: String = parts.get("count", field if theirs is int else "")
		var terms: Array = parts.get("terms", [field] if theirs is String else [])
		if _blank(get(field)):
			for part in [field, count] + terms:
				if not part.is_empty():
					var v = other.get(part)
					set(part, v.duplicate(true) if v is Array else v)
		elif theirs is Array:
			_append_listed(field, theirs)
		elif terms.all(func(t: String) -> bool: return get(t) == other.get(t)) and not count.is_empty():
			set(count, int(get(count)) + int(other.get(count)))
		# a flag is its own match; the same rule under other terms has one field to stand in, so this
		# one's stands (no two pieces that can meet print one so)


## One keyword line onto this entry: its number added to the line of that keyword under the same
## condition, or a line of its own.
func _append_line(kw: int, n: int, gate: Dictionary) -> void:
	var gname: String = KEYWORD_NAMES[kw]
	if not has(kw):
		add_keyword(kw)
		set_number(kw, n)
		if not gate.is_empty():
			gates[gname] = gate.duplicate(true)
		return
	if gates.get(gname, {}) == gate:
		set_number(kw, number_of(kw) + n)
		return
	for l in extra_lines:
		if int(l["keyword"]) == kw and l["gate"] == gate:
			l["number"] = int(l["number"]) + n
			return
	extra_lines.append({"keyword": kw, "number": n, "gate": gate.duplicate(true)})


## A listed rule's entries appended (what a spend lays on its own machine), each one matching an
## entry here in all but its stacks adding its stacks to it.
func _append_listed(field: String, theirs: Array) -> void:
	var mine: Array = (get(field) as Array).duplicate(true)
	for x in theirs:
		var joined := false
		if x is Dictionary:
			for y in mine:
				if y is Dictionary and y.merged({"stacks": 0}, true) == (x as Dictionary).merged({"stacks": 0}, true):
					y["stacks"] = int(y.get("stacks", 0)) + int(x.get("stacks", 0))
					joined = true
					break
		if not joined:
			mine.append(x.duplicate(true) if x is Dictionary else x)
	set(field, mine)


## Takes a keyword off, its number and its gate with it (no area rides a reach over every foe:
## Effects.effective_face).
func remove_keyword(kw: int) -> void:
	keywords.erase(kw)
	var field: String = NUMBER_FIELDS.get(kw, "")
	if not field.is_empty():
		set(field, 0)
	gates.erase(KEYWORD_NAMES.get(kw, ""))
	extra_lines = extra_lines.filter(func(l: Dictionary) -> bool: return int(l["keyword"]) != kw)


## The number a numbered keyword carries here (Ablate's stacks, Spread's blow), 0 for a keyword
## it does not carry or one with no number.
func number_of(kw: int) -> int:
	var field: String = NUMBER_FIELDS.get(kw, "")
	return int(get(field)) if not field.is_empty() and has(kw) else 0


## Sets a numbered keyword's number, never below nothing.
func set_number(kw: int, n: int) -> void:
	var field: String = NUMBER_FIELDS.get(kw, "")
	if not field.is_empty():
		set(field, maxi(0, n))


## Area by shape (Ryan, 11 and 12 October; numbered 28 October): the row, the foes beside the
## target in its rank, is Spread's; the column, the other rank of its column, Penetrate's.
func reaches_row() -> bool:
	return has(Keyword.CLEAVE)


func reaches_column() -> bool:
	return has(Keyword.PENETRATE)


func has_area() -> bool:
	return reaches_row() or reaches_column()


## The number a foe the row reaches takes as its blow's: Spread's.
func row_number() -> int:
	return number_of(Keyword.CLEAVE)


## The number the column's foe takes: Penetrate's.
func column_number() -> int:
	return number_of(Keyword.PENETRATE)


## The rounds this entry sits out once spent, after the round of the spend (the cooldown row:
## Ryan, 14 October, counted so since 12 November): what it prints, a cost the die shows by its
## clock; none when it prints none. Rapid's own switch-off, dark for the rest of the round, is
## the keyword's and never counted here (Ryan, 12 November: "rapid gets its innate cooldown zero
## back without the explicit display").
func cooldown_rounds() -> int:
	return maxi(cooldown, 0)


## Does spending this entry give its machine its turn back (Rapid or Instant)?
func acts_again() -> bool:
	return has(Keyword.RAPID) or has(Keyword.INSTANT)


## A rule printed on the entry rather than a keyword (bible section 6: the die marks each by its
## kind, rule_kinds), any field of RULE_FIELDS, so a rule is also one Spitter I carries
## (merge_from), or a gate, a keyword's line under a condition (one that a merge appends among
## them): Vents all, the missing-hull bonus, the hopper, the brace, a count it spends for its stacks
## or a status it holds on every unit (the Quintessence Tap's), the heat it passes (the Puffin's
## dump). A roll that may land on itself is Instant's, a keyword since 12 November, never a rule. A
## cooldown is a cost the die prints with its clock, a reload the ammo the die prints with its shells
## (Ryan, 2 November), and a shield's cooling the number under its steam (3 November), so none of
## them is.
func has_unique_rule() -> bool:
	return not rule_kinds().is_empty()


## Whether the entry prints a cooldown: one round or more.
func printed_cooldown() -> bool:
	return cooldown > 0


func is_attack() -> bool:
	return kind == Kind.ATTACK


## Does the entry shield the machine it lands on: a shield. A shield that cools is a shield and a
## vent at once (Ryan, 8 November: "The venting shield is both types at once"); a vent that also
## shielded left with the Wake Diffuser, its last piece (19 November).
func shields_machine() -> bool:
	return kind == Kind.SHIELD


## Does the entry cool the machine it lands on: a vent (the quick reload's, which cools nothing,
## is a vent all the same), or a shield that cools too (the Sutler's Hoist)?
func cools_machine() -> bool:
	return kind == Kind.VENT or (kind == Kind.SHIELD and (vents > 0 or cools_all))


## A weapon (Ryan, 26 October): an attack that deals damage, spent on a foe within its reach.
## Its hits are what "hitting a foe with a weapon" reads, a blow of 0 included.
func is_weapon() -> bool:
	return kind == Kind.ATTACK and not is_debuff()


## A debuff (Ryan, 20 and 21 October, the die's kinds): equipment aimed at a foe, dealing no
## damage (26 October: a weapon deals damage; a buff or a debuff is equipment), the setters and
## the swap, whatever its keywords. It prints no number and deals none under any effect
## (Effects.attack holds it at nothing), its heat paid as a weapon's and its keywords its whole
## effect; the die draws its reach frame with the status mark inside. A gun whose blow is
## nothing here (its 5 against armour 5) is no debuff: it prints "0".
func is_debuff() -> bool:
	return kind == Kind.ATTACK and power <= 0 and not vents_all and not spends_shield and not empties_hopper and power_per_missing <= 0


## Equipment (Ryan, 26 October: "the label for all 4 forms of buff and debuff faces"): a buff,
## spent on a machine, or a debuff, spent on a foe; it deals no damage.
func is_equipment() -> bool:
	return kind == Kind.BUFF or is_debuff()


## Spent on a machine (itself, an ally, or either, as it says): a buff, or an Integrated shield or vent,
## the kinds no die deals (the rules' No recovery on the die).
func on_machines() -> bool:
	return kind == Kind.SHIELD or kind == Kind.VENT or kind == Kind.BUFF


func can_target_self() -> bool:
	return on_machines() and (targets == Target.SELF_ALLY or targets == Target.SELF or targets == Target.EVERY_ALLY)


func can_target_ally() -> bool:
	return on_machines() and (targets == Target.SELF_ALLY or targets == Target.ALLY or targets == Target.EVERY_ALLY or targets == Target.EVERY_OTHER_ALLY)


## What this blow adds against `target` for the hull it is missing (power_per_missing), read
## as the die is spent: a known number, so the face is still flat. Nothing without a target.
func missing_bonus(target) -> int:
	if power_per_missing <= 0 or target == null:
		return 0
	return power_per_missing * int(maxi(0, int(target.hp_max) - int(target.hp)) / maxi(1, per_missing))


## Does this entry's finish hold against `target` (finisher: its number multiplied against a foe
## at half its HP or less)? `hp` is the HP its hit judged the foe at, the foe's own when none is
## given (a forecast, the die held over it).
func finishes(target, hp: int = -1) -> bool:
	if finisher <= 1 or target == null or target.get("hp_max") == null:
		return false
	return (hp if hp >= 0 else int(target.hp)) * 2 <= int(target.hp_max)


## What this blow adds against `target` for the stacks it consumes (the Backdraft Charge's
## Ablating, 22 October): a point a stack, per_consumed each, read as the die is spent and
## added before the multiplies; nothing without a target or a status to eat.
func consume_bonus(target) -> int:
	if consumes.is_empty() or target == null:
		return 0
	return per_consumed * Effects.stacks_of(target, consumes)


func duplicate_face() -> Face:
	var f := Face.new()
	f.kind = kind
	f.reach = reach
	f.power = power
	f.heat = heat
	f.strikes = strikes
	f.component = component
	f.fixed = fixed
	f.disabled = disabled
	f.targets = targets
	f.buff_status = buff_status
	f.buff_stacks = buff_stacks
	f.buff_rounds = buff_rounds
	f.front_status = front_status
	f.front_stacks = front_stacks
	f.vents_all = vents_all
	f.spends_shield = spends_shield
	f.power_per_shield = power_per_shield
	f.per_shield = per_shield
	f.power_per_heat = power_per_heat
	f.per_heat = per_heat
	f.power_per_missing = power_per_missing
	f.per_missing = per_missing
	f.finisher = finisher
	f.spends = spends
	f.spends_up_to = spends_up_to
	f.passes_heat = passes_heat
	f.heat_per_stack = heat_per_stack
	f.pass_to_pct = pass_to_pct
	f.overdrive = overdrive
	f.holds_all = holds_all
	f.reboots = reboots
	f.ablate = ablate
	f.cryo = cryo
	f.brittle = brittle
	f.sap = sap
	f.volatile_gas = volatile_gas
	f.aftershock = aftershock
	f.suppress_enforced = suppress_enforced
	f.disrupts_attackers = disrupts_attackers
	f.cleave = cleave
	f.penetrate = penetrate
	f.chain = chain
	f.dispel = dispel
	f.volatile = volatile
	f.shield_cost = shield_cost
	f.short = short
	f.renamed = renamed
	f.form_name = form_name
	f.gates = gates.duplicate(true)
	f.extra_lines = extra_lines.duplicate(true)
	f.keyword_from = keyword_from.duplicate()
	f.rule_from = rule_from.duplicate()
	f.printed = printed
	f.consumes = consumes
	f.holds = holds
	f.per_consumed = per_consumed
	f.self_ablate = self_ablate
	f.self_vent = self_vent
	f.during = during
	f.during_keywords = during_keywords.duplicate()
	f.ignores_armour = ignores_armour
	f.ignores_ward = ignores_ward
	f.ignores_barrier = ignores_barrier
	f.swaps = swaps
	f.webs = webs
	f.lights = lights
	f.spills = spills
	f.pierces = pierces
	f.bare_bonus = bare_bonus
	f.empties_hopper = empties_hopper
	f.braces = braces
	f.cooldown = cooldown
	f.turns_die = turns_die
	f.advances_by = advances_by
	f.advance_now = advance_now
	f.advance_onto = advance_onto
	f.cools_now = cools_now
	f.team_rerolls = team_rerolls
	f.gathers_mines = gathers_mines
	f.detonates = detonates
	f.vents = vents
	f.fills_shield = fills_shield
	f.cools_all = cools_all
	f.not_acted = not_acted
	f.act_again = act_again
	f.charged = charged.duplicate(true)
	f.levels = levels.duplicate(true)
	f.level_store = level_store
	f.ammo_per_foe_hit = ammo_per_foe_hit
	f.spends_magazine = spends_magazine
	f.magazine_min = magazine_min
	f.split = split
	f.reloads_ammo = reloads_ammo
	f.ammo = ammo
	f.dry = dry
	f.self_statuses = self_statuses.duplicate(true)
	f.action_price = action_price
	f.rolls_target = rolls_target
	f.kill_rerolls = kill_rerolls
	f.tags = tags.duplicate()
	for k in keywords:
		f.keywords.append(k)
	return f


## The entry's charged form, what a muster buys (the Swallowtail's locked pieces, Ryan's go of
## 21 October): the plain entry as its `charged` draft rewrites it, a status reaching every ally
## (the Screens' Phased on those yet to act), keywords added (the Flare's Suppress), the full
## reset (the Hoist: the shield filled, the heat to nothing, a cleanse) or an ally acting again
## (the Horn); null for an entry with none.
func charged_form() -> Face:
	if charged.is_empty():
		return null
	var c := duplicate_face()
	c.charged = {}
	if charged.has("status"):
		c.kind = Kind.BUFF
		c.reach = Reach.NONE
		c.buff_status = str(charged["status"])
		c.buff_stacks = maxi(1, int(charged.get("stacks", 1)))
		c.buff_rounds = maxi(1, int(charged.get("rounds", 1)))
		c.power = 0
		c.vents = 0
		c.reaches_all = bool(charged.get("reaches_all", reaches_all))
		c.not_acted = bool(charged.get("not_acted", false))
	if str(charged.get("act_again", "")) == "ally":
		c.kind = Kind.BUFF
		c.buff_status = ""
		c.team_rerolls = 0   # the charged form is the act-again alone
		c.act_again = true
		c.targets = Target.ALLY
	if str(charged.get("shield", "")) == "full":
		c.fills_shield = true
	if str(charged.get("vents", "")) == "all":
		c.cools_all = true
		c.vents = 0
	if bool(charged.get("cleanse", false)):
		c.add_keyword(Keyword.CLEANSE)
	for name in charged.get("keywords", []):
		var kw := keyword_from_name(str(name))
		if kw > 0:
			c.add_keyword(kw)
	return c


## The piece's form at `charges` Charges of its store (the Giant Sloth's gun, Ryan, 30 November: "One
## integrated gun. Charge has 2 or 3 levels ... Each charge level fundamentally changes the gun"): the
## piece itself at none, else its level of that many Charges, the last where it holds more, a whole entry
## standing in its slot (its component, Integrated, its tags), with no forms of its own.
func level_form(charges: int) -> Face:
	if levels.is_empty() or charges <= 0:
		return self
	var c := Face.from_dict(levels[mini(charges, levels.size()) - 1])
	c.component = component
	c.fixed = fixed
	c.tags = tags.duplicate()
	return c


## The most Charges a form of the piece asks: its levels' count, nought for a piece with none.
func top_level() -> int:
	return levels.size()


## The musters a charged spend costs (one unless the draft says more).
func muster_price() -> int:
	return maxi(1, int(charged.get("muster", 1)))


## What a charged spend costs: musters (each its rule's points). A charged form drew on another
## store, a status's stacks, until the Nemesis's rage left it on 23 November.
func charge_price() -> int:
	return muster_price()


## The entry's costs past heat as its text says them (Ryan, 26 October: Volatile a cost like
## heat, and a cost may be shield): the hull a spend bites, the shield it takes first.
func cost_text() -> String:
	return (" " + Templates.say("entry.hull_cost", {"n": volatile}) if volatile > 0 else "") + (" " + Templates.say("entry.shield_cost", {"n": shield_cost}) if shield_cost > 0 else "")


## The rules an entry prints past its number, its reach, whom it is spent on and its keywords,
## one phrase each in describe()'s own words (a test holds every phrase to describe()), each as
## [its kind, its line]: the die's hold lists them a line each, last (Ryan, 25 October: "unique
## effects last"), each by its kind's mark (a RULE_FIELDS name, "charged" or "levels";
## DieFaceView.rule_mark; Ryan, 9 December, of the one star every rule wore: "I think it's worth
## trying to replace all stars"). A reload with no vent of its own is that vent's number, and a
## shield's cooling a number the die prints beside its shield's (3 November), so neither is a rule.
func rule_lines() -> Array:
	var out: Array = []
	if kind == Kind.BLANK:
		return out
	if kind == Kind.ATTACK:
		if vents_all:
			out.append(["vents_all", Templates.say("rule.vents_all_per_heat", {"n": power_per_heat, "per": per_heat}) if power_per_heat > 0 else Templates.say("rule.vents_all")])
		if spends_shield:
			out.append(["spends_shield", Templates.say("rule.fires_shield_per_shield", {"n": power_per_shield, "per": per_shield}) if power_per_shield > 0 else Templates.say("rule.fires_shield")])   # its term's name, so the readout links it
		if power_per_missing > 0:
			out.append(["power_per_missing", Templates.say("rule.per_missing", {"n": power_per_missing, "per": per_missing})])
		if finisher > 1:
			out.append(["finisher", Templates.say("rule.finisher", {"n": finisher})])
		if not consumes.is_empty():
			out.append(["consumes", Templates.say("rule.consumes", {"status": status_name(consumes), "n": per_consumed})])
		if not holds.is_empty():
			out.append(["holds", Templates.say("rule.holds", {"status": status_name(holds)})])
		if ignores_armour:
			out.append(["ignores_armour", Templates.say("rule.ignores_armour")])
		if ignores_ward:
			out.append(["ignores_ward", Templates.say("rule.ignores_ward")])
		if ignores_barrier:
			out.append(["ignores_barrier", Templates.say("rule.ignores_barrier")])
		if swaps:
			out.append(["swaps", Templates.say("rule.second_target")])   # whom it takes up beside the target, then what it does (the Combat Translocator's)
			out.append(["swaps", Templates.say("rule.swaps")])
		if webs:
			out.append(["webs", Templates.say("rule.webs", {"status": status_name("webbed")})])
		if lights:
			out.append(["lights", Templates.say("rule.lights")])   # where its lights stand, then what each does as the round ends (the Giant Sloth's gun at two Charges)
			out.append(["lights", Templates.say("rule.lights_burst")])
		if suppress_enforced:
			out.append(["suppress_enforced", Templates.say("rule.suppress_enforced", {"status": status_name("enforced"), "stun": status_name("suppressed")})])
		if self_ablate > 0:
			out.append(["self_ablate", Templates.say("rule.self_ablate", {"status": status_name("ablating_mech"), "n": self_ablate})])
		if self_vent > 0:
			out.append(["self_vent", Templates.say("rule.self_vent", {"n": self_vent})])
		if empties_hopper:
			out.append(["empties_hopper", Templates.say("rule.empties_hopper")])
	elif cools_all:
		out.append(["cools_all", Templates.say("rule.cools_all")])
	if braces > 0:
		out.append(["braces", Templates.say("rule.braces", {"n": braces})])
	if kind == Kind.ATTACK:
		if gathers_mines:
			out.append(["gathers_mines", Templates.say("rule.gathers_mines")])
		if detonates:
			out.append(["detonates", Templates.say("rule.detonates")])
		if spends_magazine:
			out.append(["spends_magazine", Templates.say("rule.empties_magazine_min", {"n": magazine_min}) if magazine_min > 1 else Templates.say("rule.empties_magazine")])
		if ammo_per_foe_hit > 0:
			out.append(["ammo_per_foe_hit", Templates.say("rule.ammo_per_foe_hit", {"n": ammo_per_foe_hit})])
		if kill_rerolls > 0:
			out.append(["kill_rerolls", Templates.say("rule.kill_rerolls", {"n": kill_rerolls})])
		if not self_statuses.is_empty():
			for t in _self_texts():
				out.append(["self_statuses", t])
	else:
		if not advances_by.is_empty():
			out.append(["advances_by", advance_text()])
		if not turner_roll_text().is_empty():
			out.append(["turns_die", turner_roll_text()])
		if team_rerolls > 0:
			out.append(["team_rerolls", team_rerolls_text()])
		if action_price > 0:
			out.append(["action_price", Templates.say("rule.action_price", {"n": action_price})])
		if rolls_target:
			out.append(["rolls_target", Templates.say("rule.rolls_target")])
		if not front_status.is_empty():
			out.append(["front_status", front_text()])
		if disrupts_attackers:
			out.append(["disrupts_attackers", Templates.say("rule.disrupts")])
		if not spends.is_empty():
			out.append(["spends", _spends_text()])
		if passes_heat:
			for t in passes_lines():
				out.append(["passes_heat", t])
	if not holds_all.is_empty():
		out.append(["holds_all", _holds_all_text()])
	if reboots:
		out.append(["reboots", Templates.say("rule.reboots")])   # the reboot ends the use: its last line
	if not during.is_empty():
		out.append(["during", during_text()])   # what holds while its machine carries a status, after the use's own lines
	if not charged.is_empty():
		out.append(["charged", Templates.say("rule.charged", {"cost": charge_cost_text(), "form": charged_form().describe()})])
	for n in range(1, levels.size() + 1):
		out.append(["levels", Templates.say("rule.level", {"n": n, "form": level_form(n).describe()})])   # each form by its Charges, last (the Giant Sloth's gun)
	return out


## The rules' lines alone, in their order (rule_lines).
func rule_phrases() -> Array[String]:
	var out: Array[String] = []
	for l in rule_lines():
		out.append(str(l[1]))
	return out


## The kinds of rule the entry carries, once each, in its readout's order (rule_lines), then any whose
## line its readout writes otherwise (a charged form's act again or full shield, the piece's own form
## of a reload) and, on the entry in use, what its machine writes on it (a module's spill, a merge's
## further lines). An entry with any carries a rule of its own (has_unique_rule).
func rule_kinds() -> Array[String]:
	var out: Array[String] = []
	if kind == Kind.BLANK:
		return out
	for l in rule_lines():
		if not out.has(str(l[0])):
			out.append(str(l[0]))
	for field in RULE_FIELDS:
		if not out.has(field) and not _blank(get(field)) and not (field == "finisher" and finisher <= 1):
			out.append(field)
	for k in ["gates", "spills", "extra_lines", "charged", "levels"]:
		if not out.has(k) and not _blank(get(k)):
			out.append(k)
	return out


## The Changeover's roll (Ryan, 9 December: "Clydesdale switchover shouldn't be able to roll
## switchover"): an Instant piece that swaps its die's Carriages never lands back on itself, said
## beside Instant's own tip, which says the die may. Empty for any other entry (a Rapid turner's
## roll never lands on it by Rapid's own rule).
func turner_roll_text() -> String:
	return Templates.say("rule.turns_die_roll") if turns_die and has(Keyword.INSTANT) else ""


## What the entry gains while its machine carries a status (during), as its line says it: "During
## Rage, gain Instant." (Ryan's line of 24 November on the Knuckles of Fury; the text standard opens
## what holds while a machine carries a status with "During X,").
func during_text() -> String:
	var gains := PackedStringArray()
	for k in during_keywords:
		gains.append(keyword_word(k))
	return Templates.say("rule.during", {"status": status_name(during), "keywords": " and ".join(gains)})


## The reroll a team grant gives (the Reveille Horn's, the Immelmann Booster's), on itself alone
## where the piece also buys an ally's turn: the Booster does one or the other by its target, never
## both (Ryan, 17 December: "I thought it was coded as either gain a reroll or spend to act again,
## but the text implies both happen?").
func team_rerolls_text() -> String:
	return Templates.say("rule.team_rerolls_self" if action_price > 0 else "rule.team_rerolls", {"n": team_rerolls})


## The Negentropy Spinner's rule: by its store's count, at least 1, and in a fight the places it
## would move now and the component it lands on (Skirmish.shown_face).
func advance_text() -> String:
	if advance_now >= 0 and not advance_onto.is_empty():
		return Templates.say("rule.advances_by", {"status": status_name(advances_by), "n": advance_now, "component": advance_onto})
	return Templates.say("rule.advances_by_plain", {"status": status_name(advances_by)})


## A status's name as the engine's table holds it (the vocabulary's word), so a rename follows.
static func status_name(id: String) -> String:
	return str(Effects.status_name(id))


## What an entry lays on the foe in front of the machine it lands on, as its text says it (the
## Photosphere Lance's).
func front_text() -> String:
	return Templates.say("rule.front_status", {"status": status_name(front_status), "n": front_stacks})


## What a spend at a foe lays on its own machine, a line a grant in the standard's words (rules 16
## and 24): "Resolve: The Storm Petrel gains 1 Hardened Light, up to 3.", "Resolve: The Storm Petrel
## gains Ward." The status's name is the vocabulary's (Effects.status_name), so a rename follows.
func _self_texts() -> Array[String]:
	var out: Array[String] = []
	for g in self_statuses:
		var id := str(g.get("status", ""))
		var def: Dictionary = Effects.STATUS.get(id, {})
		var name := Effects.status_name(id, id.capitalize())
		var one := Effects.status_stacking(def) == "renew"   # a Ward is one, whatever lays it: no number
		var cap := int(g.get("cap", 0))
		var per_foe := bool(g.get("per_foe", false))
		var said := name if one else Templates.say("term.stacks", {"term": name, "n": int(g.get("stacks", 1))})
		var which := "rule.self_status"
		if per_foe and cap > 0:
			which = "rule.self_status_per_foe_cap"
		elif per_foe:
			which = "rule.self_status_per_foe"
		elif cap > 0:
			which = "rule.self_status_cap"
		out.append(Templates.say(which, {"status": said, "cap": cap}))
	return out


## The Quintessence Tap's two rules as the entry's text says them (Ryan, 12 November): the count it
## spends for its stacks, the most it takes and a stack a one; and the status no unit's clock runs
## down this round, either side's.
func _spends_text() -> String:
	return Templates.say("rule.spends", {"n": spends_up_to, "spent": status_name(spends), "status": status_name(buff_status)})


## The Puffin's dump as the entry's text says it (Ryan's lines of 5 December, in the standard's form):
## the heat it moves and how far, the stacks that makes, and that it sets off no pull, naming the
## passive that pulls on the Frame it is built into (ContentDB.pull_passive_name), a line a fact.
func passes_lines() -> Array[String]:
	var out: Array[String] = []
	if targets == Target.EVERY_OTHER_ALLY:
		out.append(Templates.say("rule.passes_heat_all"))
		out.append(Templates.say("rule.passes_heat_cap_all", {"pct": pass_to_pct}))
		out.append(Templates.say("rule.passes_heat_gains_all", {"status": status_name(buff_status), "per": heat_per_stack}))
	else:
		out.append(Templates.say("rule.passes_heat", {"pct": pass_to_pct}))
		out.append(Templates.say("rule.passes_heat_gains", {"status": status_name(buff_status), "per": heat_per_stack}))
	var pull := ContentDB.load_default().pull_passive_name(component)
	if not pull.is_empty():
		out.append(Templates.say("rule.passes_heat_unpulled", {"passive": pull}))
	return out


func _holds_all_text() -> String:
	var held := status_name(holds_all)
	var flare := str(Effects.status_name(str(Effects.ROUND_HOLDERS.get(holds_all, "")), ""))
	return Templates.say("rule.holds_all", {"status": held}) if flare.is_empty() else Templates.say("rule.holds_all_flare", {"flare": flare, "status": held})


## A printed cooldown as the entry's text says it, " cooldown 2"; nothing for an entry with none.
func cooldown_text() -> String:
	return " " + Templates.say("entry.cooldown", {"n": cooldown}) if printed_cooldown() else ""


func number_text() -> String:
	if kind == Kind.BLANK or is_debuff():
		return ""
	if kind == Kind.BUFF:
		return "" if buff_status.is_empty() else str(buff_stacks)   # its stacks a plain number, "×" only times (the text standard's rule 16); a buff that grants nothing (the Changeover) has no stacks to say
	if power <= 0 and reloads_ammo > 0:
		return "+%d" % reloads_ammo   # a reload (the Musk Ox's quick reload): the ammo it adds
	if split > 1:
		# A split entry (the Skua's): a strike's share of the number, rounded down.
		# A strike's share, rounded down and never below one while the number is one or more
		# (Skirmish.split_share; Ryan, 27 October).
		return str(maxi(1, power / split) if power > 0 else 0)
	return str(power)


func describe() -> String:
	var s := ""
	# Its rules, each a line of the standard as the readout stars it (rule_phrases), run on after
	# the head and set off by a dot, so a line's label and capital stay its own.
	var rules: Array[String] = []
	var tail := ""   # its cooldown, its heat, its costs and whom it is limited to: after the head, or after the rules where they are the whole of what it does
	match kind:
		Kind.BLANK:
			return Templates.say("entry.disabled") if disabled else Templates.say("entry.empty")
		Kind.SHIELD, Kind.VENT, Kind.BUFF:
			if kind == Kind.BUFF and act_again:
				rules.append(Templates.say("rule.act_again"))
			elif kind == Kind.BUFF and turns_die:
				rules.append(Templates.say("rule.turns_die"))   # the Changeover's: a buff that grants nothing, its turn its whole effect
				if not turner_roll_text().is_empty():
					rules.append(turner_roll_text())
			elif kind == Kind.BUFF and team_rerolls > 0:
				rules.append(team_rerolls_text())   # the Horn's and the Booster's: no status, the reroll its whole effect
			elif kind == Kind.BUFF and not spends.is_empty():
				rules.append(_spends_text())   # the Quintessence Tap's: what it grants is what it consumes, said once
			elif kind == Kind.BUFF and passes_heat:
				rules.append_array(passes_lines())   # the Puffin's dump: what the heat it passes makes is all it does, so its rules lead
			elif kind == Kind.BUFF and buff_status.is_empty():
				s = ""   # a buff that grants nothing (the Retrocausal Shroud): its keywords and its rule say what it does
			elif kind == Kind.BUFF:
				s = Templates.say("entry.grants", {"status": status_name(buff_status), "n": buff_stacks})
				if buff_rounds > 1:
					s += " " + Templates.say("count.rounds", {"n": buff_rounds})
			elif fills_shield:
				s = Templates.say("entry.fills_shield")
			else:
				s = Templates.say("entry.shield" if kind == Kind.SHIELD else "entry.vent", {"n": power})
			if reloads_ammo > 0:
				s += " " + Templates.say("entry.reloads", {"n": reloads_ammo})
			if vents > 0:
				s += " " + Templates.say("entry.cools", {"n": vents})
			if cools_all:
				rules.append(Templates.say("rule.cools_all"))
			if targets == Target.EVERY_ALLY:
				s += " " + Templates.say("entry.every_ally_unready" if not_acted else "entry.every_ally")   # its targeting mode, where its keyword stood
			elif targets == Target.EVERY_OTHER_ALLY:
				s += " " + Templates.say("entry.every_other_ally_unready" if not_acted else "entry.every_other_ally")
			for k in keywords:
				s += " " + keyword_word(k)
			if not advances_by.is_empty():
				rules.append(advance_text())   # the Negentropy Spinner's move, by its count
			if action_price > 0:
				rules.append(Templates.say("rule.action_price", {"n": action_price}))   # the Immelmann Booster's ally use, after what it does on itself
			if rolls_target:
				rules.append(Templates.say("rule.rolls_target"))   # the Reheat Uplink's roll on the machine it lands on
			if not front_status.is_empty():
				rules.append(front_text())   # the Photosphere Lance's: the foe in front of the machine it lands on
			if disrupts_attackers:
				rules.append(Templates.say("rule.disrupts"))   # the Retrocausal Shroud's: the foes aiming at the machine it lands on
			if braces > 0:
				rules.append(Templates.say("rule.braces", {"n": braces}))
			if not holds_all.is_empty():
				rules.append(_holds_all_text())
			if reboots:
				rules.append(Templates.say("rule.reboots"))
			if not during.is_empty():
				rules.append(during_text())
			tail = cooldown_text() + cost_text()
			if targets == Target.SELF:
				tail += " " + Templates.say("entry.self_only")
			elif targets == Target.ALLY and not reaches_all and not act_again:
				tail += " " + Templates.say("entry.allies_only")
		_:
			# Direct is the default and goes unsaid; only Indirect and Every Sprite are called out. A
			# debuff has no number to say, so its reach and keywords are its whole head.
			s = " ".join(PackedStringArray([reach_word(reach), number_text()])).strip_edges()
			if strikes > 1:
				s += " " + Templates.say("count.strikes", {"n": strikes})
			for line in keyword_lines():
				# A numbered keyword with its number: the stacks each hit leaves (Ablate, Cryo, Brittle,
				# Sap, Volatile Gas, Aftershock), Purge N's stacks off each buff (the audit's thirteenth bug, 8
				# November), what each Sprite past the target or each conductor takes (area by shape and
				# Chain; a debuff's deals nothing). Each line of it, under its own condition.
				var k := int(line["keyword"])
				var n := -1
				if k in [Keyword.ABLATE, Keyword.CRYO, Keyword.BRITTLE, Keyword.SAP, Keyword.VOLATILE_GAS, Keyword.AFTERSHOCK]:
					n = int(line["number"])
				elif k == Keyword.DISPEL:
					n = maxi(1, int(line["number"]))
				if (AREA_KEYWORDS.has(k) or k == Keyword.CHAIN) and not is_debuff():
					n = int(line["number"])
				s += " " + (Templates.say("term.count", {"term": keyword_word(k), "n": n}) if n >= 0 else keyword_word(k))
				if not (line["gate"] as Dictionary).is_empty():
					s += " " + Templates.say("entry.gated", {"gate": Effects.gate_text(line["gate"])})   # a gated keyword says where it lands
			tail = cooldown_text()
			if heat > 0:
				tail += " " + Templates.say("entry.heat", {"n": heat})
			tail += cost_text()
			if spills:
				rules.append(Templates.say("rule.spills"))
			rules.append_array(rule_phrases())   # the attack's rules as the readout stars them, in its order
	if not charged.is_empty() and kind != Kind.ATTACK:
		rules.append(Templates.say("rule.charged", {"cost": charge_cost_text(), "form": charged_form().describe()}))
	var head := s.strip_edges()
	var after := tail.strip_edges()
	if head.is_empty() and not rules.is_empty():
		# What it does is its rules alone (the Quintessence Tap, the Changeover): they lead.
		return " · ".join(PackedStringArray(rules)) + (" · " + after if not after.is_empty() else "")
	var said := (head + " " + after).strip_edges()
	for r in rules:
		said = r if said.is_empty() else said + " · " + r
	return said


## A keyword as the compact line writes it: its term's name with its capitals, so it reads as the
## die's chip does (Lure, Spread, Purge; the text standard's rules 15 and 19).
static func keyword_word(k: int) -> String:
	return keyword_label(k).capitalize()


## A reach as the compact line writes it, the vocabulary's word (Indirect, Every Sprite: the target
## line's word, rule 2); Direct unsaid, the default.
static func reach_word(r: int) -> String:
	if r == Reach.DIRECT or r == Reach.NONE:
		return ""
	return ContentDB.load_default().term_name(str(REACH_NAMES[r]))


## What a charged spend costs, as the entry prints it: "1 Muster" (or "N Musters"; cost.musters).
func charge_cost_text() -> String:
	return Templates.say("cost.musters", {"n": muster_price()})
