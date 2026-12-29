# Riftgate: the rules

The game's rules as they stand, in the present tense. This file says **what** is true; the
design bible (`docs/design-bible.html`) says **why**. A rule that changes is edited here in
place, in the same commit as its bible row; there is no history in this file (git has it).
Every number is a placeholder. "(not built)" marks a decided rule the code does not run yet.
The content lives in `content/*.json` (each file's `_about` explains its fields) and its
words in `docs/vocabulary.md`.

## The game

A campaign is one roguelike run of battles at five cities. A battle is the defence of a city's
wall: a hex field wide along the wall and shallow from the rift to it, the horde coming at the
wall, won by killing the boss that powers the rift. Machines fight packs in skirmishes: dice
fights against one pack at a time (a hunter's catch included). The depth lives in the skirmish.

## Machines

- **Chassis**: hull, shield, heat maximum, armour, move, size class, one way of moving, hardpoints, Integrated components, module
  slots (two, and one more for each a branch's step adds: the Clydesdale's Versatile) and one passive. Twenty-eight chassis from five makers
  (`content/chassis.json`), one of them dealt by nothing yet (a chassis whose entry says
  `"status": "planned"`): the Swallowtail, back in design until its session hands it back. A
  run has four squad slots and starts with three machines.
- **The die**: one entry per component, Integrated components first, then one per hardpoint in
  order. Each entry shows its place, from I, as a grey Roman numeral: top left on the die,
  beside its name in its readout, and down the codex. A piece a branch has upgraded wears a
  chevron under its place for each step taken on it, on the die and down the codex; a step on
  the passive alone marks no piece. An empty hardpoint is a blank entry; nothing fills it. A full
  machine is reliable. A folded die (the Clydesdale's, below) rolls among some of
  its entries alone.
- **Components** come in four kinds, as the die's main mark shows them: a **weapon** deals
  damage and is spent on a foe in its reach; **equipment** is a buff or a debuff and deals
  none, a buff spent on a machine and a debuff on a foe in its reach; a **shield** and a
  **vent** are spent on a machine. A shield, a vent or a buff goes to itself and allies by
  default, or self only, or allies only, as the mark under its main mark shows: three connected
  hexes, the middle its own machine, the two beside it its allies, a filled one a machine it may
  be spent on (all three for either), as a weapon's reach is the line of fire under its sight.
  **Every Frame** and **Every Other Frame** (a shield's or a buff's, never a vent's) are targeting
  modes of their own: the entry lands on the whole team, its own machine among them, or on every
  machine but its own, each taking all of it. They and Every Sprite (Reach, below) are targeting
  modes, never keywords. A passive may make a piece count as
  a second kind on its machine (none does now): the die's readout shows the kind on the
  machine, the codex the piece as built. A rule over the pieces a machine aims at foes reads every weapon
  and equipment aimed at a foe, so a buff, a shield and a vent stay out of it. A
  component has a number (or none), heat, strikes, up to three authored keywords, and may
  carry a passive. An **Integrated** component is built into its chassis, uses no hardpoint, is
  never a loose piece (never found, built, bought or sold) and has no tier.
- **Hits**: a rule reads one of three: damaging a foe with a weapon (its blow dealt
  something); hitting a foe with a weapon (any blow of a weapon, a blow of 0 included); hitting
  a foe with a weapon or equipment (anything spent on it, a debuff included).
- **One number**: a weapon is one number with no roll, however many things feed it (heat
  fired, missing hull, buffs, armour); nothing on a die rolls but the die. A weapon's heat is
  its own number, set by its niche like its reach. There are no crits and no weapon classes.
- **Tags** (Ballistic, Missile, Beam, Plasma, Flame, Arc, Blade, Melee: the working set, and
  the only tags a component may wear) are build flavour, shown on its readout's last line and
  beside its name in its codex row. A tag carries no rule of its own; a module or passive may
  read one. Every weapon and debuff wears its tags by its fantasy, a shield, a vent and a buff none, but five locked ones the stock
  pass's table did not reach (the Pinion Driver, the Lorentz Contractor, the Syrinx Drone,
  the Fovea Designator, the Hardlight Pulse), and only `melee` is read today: a blow
  lunges on screen when its weapon is melee and nothing about it crosses the field (no class
  built to fire, and no Ballistic, Missile or Beam); any other fires as a gun, a shotgun tagged melee and
  ballistic among them. A machine's gun shows its shot crossing the field, from its muzzle to
  what it fires at: a tracer for a direct shot, a lobbed arc for an indirect one, a beam held
  through the blow for a laser (the Beam tag). A foe's blow shows none.
  Melee means short range, a shotgun included, never only a blade.
- **Modules** sit inside the machine and are never spent: stat lines up or down (hull,
  shield, heat maximum, armour, move, cooling, shield regen) and at most one rule, tier 1
  to 3, run as one passive nothing on the die can remove. The same module twice stacks.
  Fitted in a Frame's kit in the main menu and the Gauntlet's hangar (not in the campaign yet). Catalogue:
  `content/modules.json`.
- **Tiers and basics**: every component that is not Integrated carries its tier, one to three, and
  a chassis stocks components up to its own tier at tiers one and two, a tier three to tier two,
  so a tier-three component is only ever found or bought. A **basic** is a piece with a flag, what
  comes off the assembly line: the campaign's hangar builds it for salvage, and a basic is never a
  find. A tier-one chassis may stock found tier-one pieces beside its basics. Every other piece
  is one item, found, offered or bought; a bought chassis brings one copy of each component it
  stocks. An Integrated component has no tier; the Arsenal (the capital's
  maker) makes no basics and fields no tier-one chassis, though its tier-one components exist
  and its tier-two chassis stock them. The basic kit is twelve pieces, three a maker's
  (the Arsenal's none). Minerva's: the Rivet Gun, Direct, 3 for 4 heat, the vanilla; the
  Slugthrower, Direct, 5 for 5 heat on a cooldown of 2, the one weapon that pays a cooldown; the
  Tomography Laser, equipment, Direct at one Sprite, a Lure and 1 Armoured on its machine for 1
  heat. Kestrel's: the Laser Carbine, Direct and warm, 4 for 5; the Airburst Rocket, Indirect, 2
  with Spread 1 for 5; the Vulcan Beam, Direct, 2 with Penetrate 2 for 4. Wainwright & Sutler's:
  the Twin Autoguns, Direct, 2 twice for 5; the Scattershot Coilgun, Direct, 1 with Spread 1 for
  3; the Ankle Mortar, Indirect, 3 for 5 (a point of heat over Direct). Aphelion's: the Halo
  Projector, a Barrier on itself or an ally, cooldown 1; the Positron Refractor, Indirect, 1
  three times for 5; the Microbot Swarm, a Cleanse and 1 Armoured on itself or an ally, no heat
  and no cooldown. A basic holds a shape (Spread, Penetrate, a split, a cooldown) and never a
  rider, which is a find's. Every tier-one stock die is dealt from the twelve.
- **A machine's tier**: one to three. A machine arrives at its chassis's tier, as stocked, and is
  bought up a tier at a time between battles (the campaign's hangar, for salvage; the
  Gauntlet's, at no price), a tier opening as the Convergence reaches that tier's rifts. An
  upgrade lifts the whole machine and carries its branch's pick as the choice where its chassis
  has branches. The lift is a passive of its own on the machine, a tier at a time, never a write
  to a stat or a piece: its stat lines rise, and its plate in the codex says its tier. A locked
  piece's number does not rise with the tier: it grows by the branch's steps or by the kit beside
  it, and a piece that needs a number of its own a tier is a call for its chassis. Every chassis
  takes one standard lift for now (`tier_lift` in `content/chassis.json`), and a chassis's own
  `tier_lift` adds its stat lines to it a tier at a time (the White Rhino's armour, 1 a tier). A
  machine keeps its tier and its picks, a wreck included.
- **Branches** (an upgrade's picks; a Frame's kit in the main menu fields them too): a chassis of tier one or two may carry two directions,
  each a step a pick, as deep as its machine picks, a tier one twice and a tier two once. A
  machine's first pick takes a direction's first step and its second the same direction's
  deeper step or the other's first, so a tier one ends specialized or mixed. A step tweaks the
  machine's Integrated components or its passive, as many as it needs, or adds a module slot, never a stat: its effects ride the
  machine as a passive of their own, each scoped to its piece where it names one, so the die keeps the piece as
  printed and the entry as spent carries the tweak. A step on the passive takes over the effect it names in place: an effect that names a
  slot gives way to a later grant in the same slot, so the step's number or form replaces the
  passive's own rather than adding to it. The codex says each step taken on its piece's row,
  or under the passive, its direction's name and numeral over it (DEFENCE I). The Storm Petrel's are
  the first, on its Hardlight Pulse: Defence, a Ward on itself and its Hardened Light held up to
  4, then Spread with a stack for each foe hit, up to 5; Striker, Chain 2 and Charged 1 on
  itself, then Chain 3 and Charged 2. The Buzzard's, a tier two's single pick: Sustain, on its
  passive, its zap adding 3 for the same 2 shield and every foe that falls laying Regenerating 2
  on it in place of the 2 shield; Burst, on its Shield-burner Cannon, Spread 2 and Penetrate 2 and
  its own number 2 higher. The Nemesis's, a tier two's, each on its passive and its Knuckles of
  Fury: Breaker, 2 heat for each blow of its own weapons a foe's armour or Barrier takes whole,
  each foe's and each strike's (a corpse's and a debuff's never), and Brittle 1 on the Knuckles;
  Berserker, 1 heat for hull lost to anything (a blow, a bite of its own, a tick, an overheat), so
  a blow that wounds heats it 2, and Ablate 1 on the Knuckles. A keyword a step grants its rage
  piece is on the piece its Rage leaves the die. The Whip Scorpion's, a tier two's: Obliterator, a
  heat as each of its turns starts (Turn Start, after a reboot's recovery and before its die
  rolls) and its Heliographic Death Ray remade as the Heliographic Doom Ray (a hull cost of 1,
  Direct, 2 and a point for every 2 heat it fires, Spread 2, Penetrate 2, Ignores Armour), REBOOT
  reading DOOM RAY with its die in hand; the heat it fires lands on every hit of the shot, as the
  blow's order lays what an entry prints from its firer, so the whole shot lands on each Sprite
  it reaches; Incinerator, on its passive, once a use: a heat with its first hit, then Ablate 1
  on each Sprite it hit (an area's and equipment's included, Chain's ping no hit), or 3 where it
  stands past its heat maximum by then, so the use that takes it past lays 3 on each; the Death
  Ray vents before it hits, so it lays 1. The Macaque's, a tier one's, each touch its offhand's forms (a form
  a step names takes its slot's place in the cycle) and its second steps its Aile Booster too:
  Duelist, the Beam Sword's slot holding the Beam Saber, then the shield's the Beam Buckler and the
  Booster granting Aile Blitz; Valkyrie, the rifle's slot holding the Beam Bazooka, then the shield's
  the Beam Pavise and the Booster granting Aile Assault with 1 Empowered. A step may name the piece
  it upgrades, and the die's readout and the codex call the piece so (the Aile Blitzer, the Aile
  Assaulter), the die keeping the piece as printed. A step may remake a piece whole, its entry
  as spent, read and shown the new one under the step's name, the die keeping it as printed;
  a grant may hold once a round, the first spend that takes it spending it until the next round
  opens; and a step may have its machine's weapon strikes count a status more. The Honey
  Badger's, a tier one's: Miner, its Chainsaw Claw gaining Penetrate 2, Ore max +1 and a point of
  armour for each Ore past three, then Brittle 2 on the Claw, its first spend each turn Instant
  (two uses a turn, the second if the die finds it again) and Ore max +2; Smelter, its Bullion
  Fragmenter gaining Spread 2 and Ore max +1, then Ablate 1 and Ore max +3. The Prairie Dog's,
  a tier one's: Flakker, the first strike of its weapons on a Brittle foe each turn Rapid, then
  its Flakshot Spreader remade as the Flakshot Disperser (Indirect, Brittle 4, Spread,
  Penetrate); Harrier, its weapon strikes counting Brittle twice, then the Spreader remade as the
  Flakshot Repeater (Direct, 1 three times, Brittle 1, Spread 1). Neither form keeps the
  Spreader's cooldown. The Cassowary's, a tier one's: Quickdraw, its Negentropy Spinner's use
  gaining the team a reroll at its Resolve, then a weapon use whose target Sprite was defeated
  gaining Rapid at its Resolve; Deadeye, the weapon its Spun Up doubles also ignoring Armour and
  Barrier, read as the use is committed, then a weapon use whose target Sprite was defeated filling
  Spun Up to its most at its Resolve, its Commit having emptied it. A kill there is the target's
  alone: the other Sprites an area fells count none. The Echidna's, a tier one's: Spiker, its Supersonic Spike Tether as the
  Hypersonic Spike Tether, Instant at a heat more, then its Sonic Needles taking a point a stack
  off the attacks of the foe they are in; Chaos, its needles' bolt leaving its foe one stack in
  place of none, then its weapons dealing 1 more to a foe for each stack of Sonic Needle in it.
  The Cottonmouth's, a tier two's, each on its drum: Stalker, a weapon's use whose shape is the
  other of its last use's (the drum's, by the rank aimed at: Spread at the front, Penetrate at the
  back) gaining a stack of Caustic Coating as it resolves, a use with no shape before it (a buff,
  the skirmish's first) gaining none. Spitter, always on: the last component it
  used this skirmish, a weapon or a debuff, appended to each use of another name that fires as a
  weapon (every piece it aims at a foe leaves the drum as a weapon's shot), before the drum makes it
  the shot, every match merged: its keywords, Rapid and Instant among
  them, each line joining the use's line of that keyword under the same condition, its number
  added, and standing as a line of its own under another (the keyword lands where any of its lines
  would), and the rules it prints (each its own mark on the die), each joining the use's under the same terms,
  its count added. A Spread or Penetrate carried falls away with the use's own (the drum, below).
  A buff carries nothing. The last
  component used is the machine's for the skirmish, a reboot leaving it as it was.
  The Clydesdale's, a tier one's: Workhorse, a swap toward Bravo granting it 1 Armoured and one
  toward Alpha 1 Empowered, then its first use each round that is neither Rapid nor Instant
  swapping the Carriages as it resolves and giving it the turn back, its die rolling by the reroll
  rule among the Carriage it swapped to (a Rapid or Instant use leaves it for the next use, and the
  turn back is no reboot, which still wants a turn that spent nothing); Versatile, a module slot
  more, then another and a reroll for the team as each of its turns starts.
  The Wild Boar's, a tier one's: Unstoppable, Juggernaut cleansing it as it is gained and making it
  immune to every Debuff while it holds, a swallow among them, then its weapons' Penetrate Suppressing each Sprite it
  reaches, the target never; Unbreakable, its Armoured kept to a third, rounded down, as its turn
  starts in place of going, then its weapons dealing its whole Armour more on every hit while it
  holds Juggernaut.
  The Mole's, a tier two's single pick: the Glacial Mole and the Magma Mole, each its drill's
  form and an immunity (its drill, below). The White Rhino's, a tier one's: Peacekeeper, on its
  Drone: its Enforced keeps off every Buff another Sprite would lay on its carrier (Armoured,
  Empowered, Undying, Ward, Primed), read as each would land, a Sprite's own still landing on
  itself, a heal and a cleanse, which are no Buff, landing, and what the Sprite carried before
  staying; then its Enforced lands at 2 stacks, its clock, back to 2 each round start its Enforcer
  stays on its Sprite, a stack going as each round ends, and it stays on a Sprite its Enforcer leaves,
  or on its Sprite when its machine is wrecked or Swallowed, until the stacks run out, so two Sprites carry it for
  a round; a Sprite the Enforcer comes back to is at 2 again, never more. Warden, on its turns: each
  Sprite whose intended target changes onto the Rhino, by any cause (a Lure, the commander's Decoy, a
  pick drawn again because its Frame fell, was Swallowed or Phased, a Disrupt that left it none, the
  strike's own), gives it 1 Armoured, never the pick a Sprite announces as the round opens nor one
  already on it; then a weapon's or a debuff's use whose Lure turned a Sprite onto it is Rapid from
  its Resolve, so its die rolls again for free and the component goes dark for the round. The Puffin's, a tier two's single pick, each on its Overdrive
  Injector: Heatsink, its pull taking all of an ally's heat in place of up to 6, its overheat's burn
  halved, rounded down, its shield breaking as ever, and the Injector aimed at every other Frame,
  splitting its heat evenly over them (Passes heat, below); Afterburner, the Injector granting
  Maximum Overdrive in place of Empowered, a stack for every 2 heat passed. A direction may be back in design, a planned draft:
  kept in content, its depth and its steps' effects unchecked against the engine, and never
  offered.
- **No recovery on the die**: a component is a weapon or equipment. No stock die holds a
  shield or a vent and no slottable one is dealt: no chassis regains shield or cools by
  itself, both gauges come back by a reboot (The reboot, below), and the decision heat leaves
  is the hold or the reboot (fire the cold entry, keep the hot one, or give the turn and come
  back cold and whole). The slottable shields and vents of tiers zero
  and one are retired; the three of tier two are kept in content as drafts nothing deals (no
  shelf, no loot, no basic) until a kit wants one; the engine still runs both kinds, for the
  Integrated components that are one (the Musk Ox's Quick Reload, the Sutler's Hoist) and the machines
  back in design. No piece grants a cooling or a shield regen today; the engine keeps both, the
  reboot's rulings on a granted one standing (The reboot, below).
- **Damage states**: none. Nothing destroys a component: Destroy, the rider that broke the entry
  a machine's die showed, is a planned draft, and a boss's ability may yet do it.

## The skirmish

### Formation
- Foes stand in two ranks of four columns, front and back. A massive foe (size 2) fills a
  whole column, both its slots, and counts as front rank for reach: always in reach, never
  exposing its column, nothing behind it. A back-rank area at its
  column meets it as one in the front does, and a blow meets it once however many of its slots
  it reaches, so its own column adds nothing to a Penetrate aimed at it.
- A pack is what its fight's slots hold: nothing waits behind the formation and nothing steps in
  once the fight begins. Every composition fits its slots (Content conventions) and every fight
  holds one pack, a boss's with its escort, so no fight is given more than its slots hold.
- At the start, a pack stands as its composition's grid has it; a boss's fight and a final,
  which carry no grid, take their ranks heaviest hitters first from the left (its heaviest
  move's damage times strikes; ties in arrival order).
- The squad stands in four spots across the floor, one under each of the foes' columns: a squad
  of three from the left, a squad of one or two in the middle spots, the outer ones empty; a
  wrecked machine keeps its spot. A machine faces the column of its spot, and the foe in front of
  it is that column's front rank, then its back; with neither standing, the next column left,
  then right, then two left, two right. The Photosphere Lance lays its Sapped there.
- A pack is its composition's grid (Content conventions): the count the map shows is the count the
  grid holds. Its fight, holding it alone, stands its foes as the grid has them: each cell, front
  then back, left to right, a foe of its kind, a massive one filling its column; a cell that
  names none stands empty.

### The round
1. Rerolls reset to two (less any a foe drained). The machines' turn starts: a
   machine's Armoured, its Barrier and its Ward go, its Brittle halves, and its Exposed loses a
   stack (When a status ends, below). A machine that gave its last turn to a
   reboot recovers: its heat nothing, its shield whole. Every machine sheds what cooling it is
   granted, then regains what shield regen it is granted, up to its maximum (a module's, a
   passive's or a status's: a chassis has neither of its own; a shield gain like any). Every die rolls,
   but one a commander's power locked in (The commander's powers, below); entries are equally
   likely.
2. Every foe picks its move, then its target; both show, exact, before the player acts, its
   intent plate under it: the move's kind, its blow's number and strikes, and each rider by its
   mark, a numbered one with its stacks. A blow's number is one strike's blow as it leaves the
   foe, the rallies on their way to it this round counted (Empowered, below), whatever it meets;
   its hits past one stand after it, the strikes mark and their count, and a blow at every Frame
   reads the one blow. What its blows will take off a Frame's shield and hull as they land this
   round, each meeting what the blows before it left (a shield the first took, armour on what
   passes the shield, a Barrier taking one whole), stands over that Frame's gauges through the
   player's turn, where its line ends, a number a Frame it lands on (The intent lines, below); a
   climb's blow, which lands in a round to come, carries none. A move with no blow wears the mark of what it lays as a
   rider's (the Half-Gel's Engulf, Ablate 1), a doom the mark of the doom it names (the Reaper's
   Death's Knell, Knell 2), its number on that mark and none beside its kind's where the mark
   carries it: the stacks it lays, one where the move names none, as the fight lays them. A drain
   wears REROLL's mark with the rerolls it takes ("-1", as REROLL's note says it), a blow's step as
   a move's own. A move with no blow that draws no pick and lands on every Frame wears the Every
   Frame mark first, as a blow at every Frame does.
3. The player's turn: spend, lock, reroll and use the commander's powers in any order. Each
   spend resolves fully before the next. UNDO takes back the last spend or reroll, in the order
   made, back to the last roll, its floor: the round's roll, a reroll that draws, a spend that
   draws inside itself (Rapid's or Instant's reroll), or a power that draws (below); a stepping die's step draws nothing,
   so it is taken back like a spend, and so does a roll that can land only one way (an Instant
   roll among one entry, a raging Nemesis's fists; a Rapid reroll with one other entry to go to). The trail shows a bar at every roll, every line of it at
   full strength, and UNDO's badge says how many spends it reaches; UNDO opens once a spend's
   last blow has played. END TURN sits bottom-left and UNDO bottom-right, the intent eye past it
   at the row's end, and UNDO reads on or off by its edge, a heavy solid one or a faint dashed one.
   END TURN pulses once no die has anywhere to be spent, rerolls aside. A machine that has spent nothing this turn may
   give the turn to a reboot, its die dragged onto REBOOT between the two (The reboot, below).
4. END TURN, the machines' turn's end: a machine's Ablate takes a point a stack, its shield
   first and then its hull past armour, and loses a stack; its Regenerating then pays a point
   of shield a stack and loses one, and its Coolant takes a point of heat a stack and loses one;
   its Scorched and its Sapped go;
   then heat over a machine's maximum burns hull one for one (half, rounded down, where a rule
   halves it: the Puffin's Heatsink) and stays on the gauge, burning
   again every turn it stands there (its shield broke as the heat first passed the maximum:
   Heat, below); then each machine's Empowered halves, and a dark entry
   whose rounds are done lights again (a cooldown). A rebooting machine has vented as
   its shield dropped, so it carries nothing to burn, and no rule spares it. A Swallowed
   machine neither burns nor overheats, its heat staying for the turn it is back, and
   everything it carries waits; a Phased machine burns and ticks as any other, what it carries
   being its own. A machine the tick, the burn or a doom wrecks is lost on its own turn, before the enemy acts.
   On screen the turn's end plays a step a beat in that order, before the enemy acts, a pause
   before each machine's first and nothing lighting the machine: the status's chip flares with
   the stacks the step takes off it, each gauge the step moves steps to what it leaves with the
   number it moved rising off it, a broken shield shattering and a blow on the hull flashing; a
   doom's stack going is a short beat on its chip, and its strike is named on the plaque first,
   as a foe's named move is. What moves no gauge (Scorched and Sapped going, Empowered halving,
   a dark entry lighting) has no beat: it shows as the replay ends.
5. The enemy's turn (below). It starts with every foe's Armoured, Barrier and Ward going, its
   Brittle halving and its Exposed losing a stack; each foe's own turn then
   ends with its ticks and its Golden losing a stack, its action done or lost.
6. The round's end: round-timed effects end (Phased and the wait for it, Essence Flare), a
   Swallowed machine's Swallowed loses a stack, then a swallow taken this round lands as
   Swallowed, a web on a foe bursts (the Web Bomb, below), the Giant Sloth's lights burst (the
   lights, below), a Peacekeeper's Enforced loses a stack (Branches, above), and a machine whose
   own attack killed in the round fires what its passive grants for it (the Ammit's flare).
   Nothing else ticks or halves here.
7. A part due to grow back does, in its corpse's slot (below). Next round. The header's tag
   says the round, and a new one plays on it as it opens: the tag swells white and settles, two
   rings go out from it and a sweep runs the bar's foot. The fight's first round and a resumed
   fight's open on none.

The fight ends the moment it is decided, mid-turn too: victory when no foe stands, defeat when
every machine is wrecked. There is no round limit.

### When a status ends
A status decays, ticks or falls off in one of four places. A machine's turn is the player's
turn: it starts as the round opens and ends at END TURN. A foe's turn starts as the foes' turn
opens, after END TURN and before the first of them acts, and ends as its own action does,
landed, lost to a stun or skipped.
- **Its turn starts**: Armoured, a Barrier and a Ward go, every stack; Brittle halves, rounded
  down; Exposed loses a stack.
- **Its turn ends**: Ablate and Vitriol take their points and lose a stack; Regenerating
  pays after them and loses one; Empowered halves, rounded down; Scorched, Sapped and Aftershock go; a
  cooldown whose rounds are done lights again; Suppressed is spent with the turn it
  cost; Numbed loses a stack, or lands on a foe that lost this turn to a stun; Golden loses a
  stack, and a foe that went gold this turn gains it after.
- **The round ends**: Phased is granted or lost, Essence Flare goes, Swallowed loses a
  stack and a swallow taken this round lands after, a web bursts, the lights burst, a
  Peacekeeper's Enforced loses a stack, and last Volatile Gas turns
  into what it draws. A stun laid as the round ends costs the foe its next turn.
- **It is spent**: the primers by a weapon fired, Maximum Overdrive, the Aile buffs and a Parry
  by the next weapon, Spun Up whole by the weapon its six double, Shocked and Cryo by the weapon's hit that cashes them,
  Undying by its fall, a Mine by its foe's fall, a pin by the decay it stops, and a foe's jam by
  its machine's reboot.
What works in the other side's turn ends as its own turn starts, and what works in its own
turn ends with it. So a stack gained outside its carrier's turn stands whole for its next
one, and a chip always shows what the next blows will meet. On a Phased machine every clock
runs and what it carries acts on it; on a Swallowed one none runs but the swallow's.
Exposed, Golden and Swallowed are timers: their stacks are the turns or rounds they have left,
counted down where they decay, gone at none, and never their strength (Golden 3 hits no harder
than Golden 1). A timer laid where it counts down lands after that count, so its number is
whole. A second one renews to the larger count, never adds.

### Dice
- **Rerolls**: two a round for the team, never banked (Maverick's Playbook, the Giant
  Petrel's passive, below, the one exception). A reroll of one die alone spends that machine's
  own free reroll first, where it has one left (the Trim Tabs module: one a round, on top of
  the team's). A reroll rerolls every unlocked,
  unspent die, before or after attacking, and lands on any other entry, never the one
  showing; a copy of it may come up, at the odds its copies give it. Every roll inside the round
  follows the same rule (Rapid's free reroll, the Booster, the Uplink, the
  Reveille Horn), but Instant's, kept on purpose and shown on the die by its keyword: it rolls as
  the round's opening roll does, itself included (on the Cassowary's stepping die too, where every
  other roll steps). Double-tap a die to lock it, and again to unlock it; spending
  unlocks it; locks clear each round. A hold shows the whole die, its loadout, every entry as
  the fight has it: its live numbers (Empowered, Sapped and every other source counted) and its
  state, a corrupted entry's stacks at its tile's top corner and a dark one's mark at the bottom, a
  cooldown's clock with its rounds or a jam's reboot mark, the one showing in brackets and no other
  dimmed for it.
- **A folded die** (the Clydesdale's Omni-Functional Carriage Racks): its hardpoints are two
  Carriages of four, Alpha its first four and Bravo its last four, one active at a time (the
  engine's batteries), and every roll and reroll lands among the Carriage active and its Integrated
  pieces, the Changeover live on both. The Changeover (Instant, used on itself) swaps the
  Carriages, and Instant's roll lands among the Carriage it swapped to, never on the Changeover, so
  only another roll (a team reroll, the next round's, Workhorse's turn back) brings it round to be
  used again. Whatever swaps them (the Changeover, a branch's step), a swap sets off what a
  swap gives its machine. Its Ability, Changed Over, is always on it from a fight's first round, its
  count the Carriage active (1 for Alpha, 2 for Bravo) and its chip wearing A or B with no number,
  kept from fight to fight through the battle and gone as the battle ends, so a battle opens on
  Alpha. The codex dims the Carriage stowed; on the model the Carriage stowed is sunk in the hull
  under shut trapdoors, the active one on the deck, and each Carriage's components take its own
  mounts in order, so one that shows nowhere leaves its own Carriage's mount bare.
- **A stepping die** (the Cassowary's Syntropy Cylinder): each fight opens on a random entry, and
  every other roll steps it to the next entry in order: the round's roll, a team reroll, and an act
  again another piece gives it (the Reveille Horn's, the Immelmann Booster's, Workhorse's); a lock
  holds it, and Retask and Call set it as they set any die, Retask a roll of it and Call none (The
  commander's powers). A Rapid or Instant roll is a true roll, as on any die: Rapid's lands on any other entry,
  never the one spent, and Instant's anywhere, itself included. The die shows its next entry in its
  passive box, its mark and the number it will show, and while a Rapid or Instant entry is held over
  a target it may be spent on, the reroll's mark in its place; its readout and codex show its
  entries as a cylinder, in order (the one showing lit and an arrow to the next, in the readout).
- **Spun Up** (the Cassowary's store): every roll of the machine's die gains a stack, whatever
  rolls it (the fight's first roll, the round's, a reroll, Rapid's and Instant's, an act again, a
  Retask), up to six. A weapon committed at six deals double its base damage, every blow
  of its use (each strike, an area's every hit), before every modifier, and every stack goes; a
  Ricochet's hit is the Frame's and is not doubled, and equipment committed at six spends none. The
  die and the readout show the weapon's number doubled while it is full. It shows as six cells under
  the heat bar, as a store's are, the whole bar glowing and pulsing while full; it lasts the
  skirmish, never decays, and no Cleanse or Purge takes it.
- **The Quick-turn Avionics Relay** (the Swift's passive): each round it acts twice,
  once with a weapon and once with equipment (a buff or a debuff), in either order. Spending a
  weapon sends every weapon on its die onto cooldown for the rest of the round, and spending
  equipment its equipment; then, while a lit entry of the other kind stands, its die flips to
  one and it acts again. One entry to flip to is no draw: the die shows it in its passive box
  beforehand, and an undo reaches past the flip; several are a draw among them. With none lit
  its die is done, and a spend that is neither kind (a blank) ends it. Its rolls and rerolls
  land anywhere on the die, a dark entry doing nothing, as any die's. A Rapid or Instant spend
  sends nothing onto cooldown but what its own rule darkens (Rapid its entry), so its kind
  stays lit and it acts again by its own rule, none of its spends. With one spend made at most
  it may reboot (The reboot, below), whatever its die shows, a die left with nothing lit to
  flip to included, its reboot turn keeping what it spent, and the vent takes that heat with
  the rest; with both spent it may not. It is the machine's own rule and no keyword.
- **Maverick's Playbook** (the Giant Petrel's passive): the team's rerolls unspent as the
  player's turn ends are banked, up to three, and come back at the next round's start beside
  its two, spent like any reroll; a roar's cost comes off the whole. It banks while the
  Giant Petrel fights: wrecked by the next round's start, it carries nothing.
- **Spending**: aim a die at a target, its crosshair dragged from the die (the die stays in its
  tray, showing what it will deal there) and let go there: a weapon or a debuff onto a foe in reach, a shield, a
  vent or a buff onto a machine it may reach. Each die is spent once a round (Rapid and Instant excepted). A blank does
  nothing; an unspent die is lost. On screen a spend's hits and shots land one at a time, a beat
  apart, every one of them: each foe a hit reaches flashes, its gauge steps down to what the blow
  left and the blow's number rises off it, a hit on a foe an earlier one felled landing on it all
  the same; a foe the spend kills stands until the death check, after the spend's last
  blow, and a last act lands its damage on the machines as it is named. The machine fires once a
  strike, never for what lands after its strikes (Chain's ping, a Mine's blast, a Sonic Needle and
  its bolt). Each Sonic Needle the spend lays goes into its Sprite on a beat of its own after the
  hits, quick on another needle's heels, as the Echidna's next spine bead flares: it is drawn on
  the Sprite alone, nothing crossing the field, and the Sprite does not flinch, its chip stepping
  as the needle goes in. The bolt its third fires leaves the whole bristle for every conductor a
  beat after it; in the enemy's turn's replay, the needle a struck Echidna answers a blow with goes
  in a beat after the blow lands, or after a debuff move's name, its bolt after it, and a Sprite the bolt fells falls there.
  The spend's own steps on its machine land a beat each in the order the engine takes them, its
  gauges held where they stood as the die was let go until each lands: its price before it turns
  to fire (a shield cost, a corrupted entry's bite, a Volatile's hull), and after its hits and any
  last act its heat, then a shield the heat stands up. On each the cause flares (Corrupted's chip
  for its bite; the Overheated chip as the heat first passes the maximum, the shield shattering
  there; what has no chip of its own, a passive or a printed Volatile, its name rising off the
  machine) and each gauge the step moves steps with the number it moved rising off it; nothing
  lights the machine. The undo opens once the last has landed. A new spend or the turn's end
  lands whatever is still waiting at once.
- **On a machine**: a shield adds its number up to the target's maximum; a vent removes its
  number in heat; a shield that cools spends two halves on one machine (the Sutler's Hoist:
  the cooling first, then the shield); a buff grants its status, so many stacks, through so many rounds, or with
  no rounds when the status runs down on its own (Empowered), waits for the weapon that spends
  it (a primer, Maximum Overdrive) or lasts the fight (Ricochet).
- **Passes heat** (a rule on a piece of equipment: the Puffin's Overdrive Injector): spent on an
  ally, it moves its machine's heat onto that ally, its overheat first, until the ally holds the
  share of its own maximum printed on it, rounded down (60%), through the heat path (what the ally
  does with heat gained answers it: the Storm Petrel's shield), and grants its status a stack for
  every step of heat printed on it, rounded down (Empowered 1 for every 2). What the ally cannot
  take stays on its machine, and an ally at its share or past it takes none, so it never takes an
  ally past its maximum. Aimed at every other Frame (the Puffin's Heatsink), it splits its
  machine's heat evenly over them, rounded down, each share held to that Frame's share of its
  maximum, each Frame a stack for every step it takes; what no share carries stays. It pulls
  none. The die shows the stacks it would grant now (the most one ally could take, or the most any
  Frame takes of the split) and the heat beside them.
- **A debuff** is equipment aimed at a foe (a setter, a swap), spent on a foe in reach as a
  weapon is: its keywords are its whole effect, no effect adds damage to it (Empowered, Spun
  Up), no primer rides it, and its heat is paid as a weapon's. A debuff's entry is read as it is
  spent: the Cottonmouth's drum fires every weapon and equipment it aims at a foe as its shot of
  4, so a debuff through the drum is a weapon.
- **The die's face**: the kinds are Direct, Indirect, Equipment, Shield, Vent and the blank, and
  every entry reads one way. One main mark at the top says what it is and holds what it
  delivers: a weapon's sight holds a strike's blow, its strikes past one beside it by the
  strikes mark and their count, and held over a foe what the spend will take off it, the mark
  dropped (The die shows the number, below); equipment's gear
  holds what it grants or lays and no number (a buff's status with its stacks beside it, a
  debuff's first keyword that does something to a foe in content's order, or the mark of a rule
  of its own; a reach, an area, Rapid and Instant stay on the edge, which never shows a thing twice); a
  shield its number in the shield's colour; a vent its number in heat's colour; a shield that
  cools (the Sutler's Hoist) both numbers in one mark; a reload
  (the Musk Ox's Quick Reload) its shells and the ammo it loads. Whom it reaches stands under
  the mark, the targeting slot: a line of fire, straight for Direct and lobbed for Indirect;
  for Every Sprite the enemy's formation, both ranks lit, in square brackets; three
  hex cells for an entry spent on a machine, the middle its own, a lit one a machine it may be
  spent on, and for Every Frame and Every Other Frame the three cells under one low arch, the middle
  lit for the whole team and dark for every other ally. Its costs run along the foot (Costs, below), and its keywords
  and its rules down the edge, a rule by a mark of its own (a status's where it names one: the
  pin that holds what it holds, what it lays in front of its target or grants its own machine,
  and the buff its machine gains for a round's hold, the Quintessence Tap's Essence Flare; Ablate
  on itself, a brace and a web keep marks of their own), but
  a rule that is a condition, which wears no chip (the glow, below), a vent of all its heat on a
  piece that also reboots (the reboot's mark says it), and a cooling of its own machine, which is
  printed at its foot (Costs, below), each
  chip in the colour of what put it there: what the piece prints its own colour in a box (a
  keyword its term's, a rule that lays, grants, holds or consumes a status that status's, the
  debuff's red for Pinned, Sapped, Ablate on itself and a web and the buff's green for Essence
  Flare and a brace's Armoured, any other rule the ink), what a buff adds or raises the buff's green (Primed's
  Ablate, a printed Ablate it adds to turned green as well), what a Sprite did the debuff's red
  (a corruption), and what its machine's passive, form or module adds the Ability's white in the
  Ability's hexagon (a granted Rapid, the Polar Bear's seal). A die glows, a heavy second frame
  outside its own and a halo past it, breathing, in the HUD colour, while a condition on its entry
  is met: an if-then that enhances or changes it being true, whatever wrote it (the piece, its
  machine's passive, a branch's step, a module). In the tray it glows by what its machine holds (a
  Muster that will be paid, a Charge held, a full Spun Up, the shield a zap needs,
  Juggernaut); held over a Sprite, by what the blow finds
  there too (half its HP for a finisher, HP missing for a bonus a step of it, a status a bonus or
  a gate names, its Max HP for an opener, no intent on the machine, the rank a bonus names, a kill
  for a reroll, a refill or a spill with a Sprite behind); held over a Frame, by what it does
  there (another Frame whose die is used, the team holding the price, for a piece that buys it a
  turn). The whole die's view glows each entry's
  tile the same way, by what its machine holds. A rule that is always on never glows (Ignores
  Armour, Empowered, a primer, a bonus one of whose two ranks always holds), nor one that is what
  the piece does (a vent of all its heat, a spend of its shield), nor a form with a mark of its
  own (Sealed, Rage). A condition's reminder is the readout's alone: the finisher, Missing HP, the
  Muster's form, the levels, a reroll on a kill, a gate, what a blow consumes and the spill wear no
  chip on the die, and their lines stand in the hold's readout with their marks. One whose
  condition changes what the piece does holds its gear while it holds, in place of what the piece
  does otherwise: the Immelmann Booster's gear holds its act again while an ally's turn is for sale,
  in the tray and held over the ally it buys, and the reroll it gains held over itself or while
  none is. What the machine's passive adds sits in its passive box at the foot of the
  edge, never joined to the blow: the strikes a Ricochet adds after each shot (the Skua's), a
  stepping die's next entry by its mark and the
  number it will show, or the reroll's mark while a Rapid or Instant entry is held over a target
  (the Cassowary's), the shield a zap will pay by the shield's mark ("-2",
  the Buzzard's), the offhand's form riding a weapon by its slot's mark and what it gives (the
  Macaque's: The offhand, below). The readout says each on a line of its own, headed by
  the same box. A dark entry does nothing, and the die shows its own face dimmed under a veil of
  stripes, a plate on its foot with the clock and its turns left (a cooldown, Rapid's own
  switch-off) or the reboot's mark, the stripes heavier and in Jammed's debuff red (a foe's jam). How each
  mark is drawn is `tools/die_sheet.gd`'s sheet and `game/ui/glyphs.gd`; why, the bible's
  section 6.

### The commander's powers
- **The powers**: the squad brings two powers to every skirmish, the battle's and the
  Gauntlet's alike (`content/commander.json`'s `slots`), chosen at the campaign's briefing
  before DEPLOY (every power open) and on the main menu for a quick battle, an instant skirmish
  or a Gauntlet; content's first two when nobody has chosen. A power is used in the player's turn, then goes dark
  as a component's cooldown does (Cooldown, above): the rest of the round it is used and its
  cooldown's rounds after it. Every power is up again as each skirmish opens, whatever it did in
  the last. No power deals damage, none is dealt as a reward, and none is saved: a cooldown is
  its one price. Its names, cooldowns and values are content's; what it may do is an effect the
  engine runs (`sim/commander.gd`). A draft the engine cannot run yet (a Resource bar's fill) is
  kept in content and never offered.
- **Aimed at a machine yet to act** (its die unused this round, no reboot piece up, no lock on it):
  - **Retask**: its die rolls again, onto another entry of the other kind from the one showing,
    Weapon to Non-Weapon or back, as the Swift's die turns; with several, the roll picks one (a
    copy of the component showing may come up, as on a reroll). Not from a blank, which is no
    kind, nor on a die with nothing of the other kind to turn to.
  - **Call** (Direct Order): its die is set to the entry the player chooses, a copy of the
    component showing left out.
  Retask and Call land among the entries a roll could land on now, never the one showing, a
  blank or a dark one, and set the die there, a stepping die's too, never a step. A Retask is a roll
  of its die, one place to land or several, so whatever reads a roll answers (the Giant Sloth's
  Power, a Muster, the Cassowary's Spun Up); a Call is a set and no roll, so nothing that reads one
  answers.
- **Aimed at any machine in the fight**:
  - **Lock** (Lock In): its die is locked into next round, used or not, before its use or after.
    This round nothing turns it but its own rules: REROLL passes it by, no Retask or Call is aimed
    at it, and no reboot piece comes up on it; it is spent as ever, may be given to a reboot (its
    machine spending nothing), and a spent one may act again, the rally's roll its own. The next
    round opens on the entry it was locked into with no roll, so nothing that reads a roll answers,
    and the screen's own lock holds it there until the player lifts it. A dark entry that lights as
    this turn ends may be locked into the next; a blank and an entry dark through the next round are
    not. A lock its entry cannot keep lets go, the log saying so, and the die rolls: as it is used,
    when the entry's own cooldown darkens it past this round; as the round opens, when the entry is
    dark (a jam laid in the enemy's turn) or could not come up (a burrow, a rage).
  - **Shield fill** (Shield Boost): its shield is restored to its maximum, a shield gain like
    any. Not on a Broken shield (it gains none until the reboot), a full one or a rebooting
    machine.
  - **Heat dump** (Coolant Dump): its heat goes to nothing, Overheated's stacks with it. Its
    shield, a Broken shield and the one overheat between reboots stay for the reboot. A raging
    machine taken to no heat reboots (Rage, under Statuses).
  - **Barrier and Ward** (Safeguard): it gains Barrier and Ward, each on its own clock. Not on a
    machine carrying both.
  - **Primers** (Special Munitions): it gains the power's value of Charged, Primed and Supercooled
    each, spent as its weapons fire.
  - **Phase** (Phase Shift): it gains Phasing, and is Phased as the round ends, as from every
    source of it. Not on a machine waiting on it already.
- **Aimed at every machine in the fight**, dropped on any of them (a Swallowed one is out of the
  fight):
  - **Team cleanse** (Decontaminate): every machine is cleansed, as the Cleanse keyword cleanses.
    Not with nothing to remove.
  - **Team regen** (Shield Relay): every machine gains the power's value of Regenerating. Not when
    no shield could take any (every one Broken and none rebooting).
  - **Team cooling** (Cold Front): every machine gains the power's value of Coolant (Statuses).
- **Aimed at a foe on the field**, one Aloft out of reach:
  - **Expose** (Paint Target): it gains the power's value of Exposed.
  - **Pin and sear** (Pin Down): it gains Pinned and Seared.
  - **Lure** (Decoy): aimed at a foe and then at a machine, the foe's target turns to that
    machine, as a Lure's pick does: not a foe on that machine already, one fresh on the field, one
    whose move aims at every machine or at none, one that cannot target that machine, one the
    machine cannot reach (the turn is the machine's, as its own Lure's would be: a Phased foe turns
    onto a Phased machine alone), nor a Suppressed one, which makes no move this round.
  A mark goes on by the one path every mark takes, so a Ward turns it away; a foe that would gain
  nothing of the power (each mark turned away, or held already: a timer at its count, a pin at
  all) is no target.
- **Aimed at every foe on the field**, dropped on any of them (one Aloft out of reach):
  - **Rank flip** (Feint): the front and back ranks trade places for the machines' turn. Each
    column's two slots trade what they hold, a twin slot's pair together and a corpse with its
    slot, and every foe keeps its pick and its move. A column a massive foe fills stays as it
    stands, and so does one holding a foe Aloft, the foe in its column staying with it, the log
    saying so. As the machines' turn ends, before anything else of its end, the columns traded
    trade back, whatever their slots then hold: a foe killed in the turn leaves its slot empty and
    a corpse laid since goes with its slot, so the foes act from where they stood. A light stays
    over its slot, whatever stands in it then. Not with nothing to trade.
- **Aimed at nobody**: **Rerolls** (Recalibrate): the team gains the power's value in rerolls
  this round.
- The commander is no unit on the field, so Phased shuts no power out: a power reaches a Phased
  machine or foe as any (Phased bars what a unit that is not Phased does), but for a Lure's turn,
  which is its machine's. A foe Aloft is out of reach, as of every die.
- A power that would change nothing is refused, so no cooldown is spent on it.
- UNDO takes a power back like a spend, its cooldown with it, unless it drew: a Retask with more
  than one place to land is a roll, UNDO's floor.
- On the screen the powers sit in their slots on the row the log stood on, at its two ends with
  REROLL between them, each slot as tall as REROLL and wearing the mark of what it does, its name
  beside the mark and its cooldown at its right; the log is behind LOG, in the header beside MENU.
  A tap uses a power aimed at nobody while it may be used; otherwise a tap reads a power. A drag
  aims the others, the one way to use them: at a die or a machine, any machine for one over the
  whole team, a foe for one aimed at a foe, any foe for one over the whole field, what it may land
  on lit; a hold reads any power. Call opens its chooser as it lands, the whole die with the
  entries it cannot choose dimmed. A Lure dropped on its foe waits as a Swap's second target does:
  its aim pinned on the foe, the machines it may turn the foe on lit, a tap on one landing it and a
  tap on nothing putting it back. A dark power is striped and dash-edged with its rounds left in a
  plate in its cooldown's place. A die locked in wears a second, heavier set of brackets and LOCKED
  IN under its face, used or not, its readout naming the component it keeps; a double-tap on it reads it.
  A rank flip draws the field with the ranks traded, and END TURN draws them back before the
  enemy's turn plays.
- No policy spends a power, and the balance and campaign runners bring none.

### Reach
- **Direct** reaches the front rank, a back-rank foe whose column's front slot is empty, and
  any foe carrying Exposed.
- **Indirect** reaches any foe, at no cost to its firer: area belongs to the keywords (the Howitzer
  and the Musk Ox's Shrapnel Recuperator carry Spread 1 and Penetrate 1 together; which other
  explosives carry which is open).
- **Every Sprite** reaches any foe and lands on every foe in the fight, front rank and back, and
  targets the field: a debuff's effects on each, a weapon's strike on each for its whole
  number, every foe through its own Brittle and armour. No hit of it is aimed at a foe, the one
  the die was dropped on included, so it doubles and spends no Shocked, its Chain pings every conductor as it resolves, it
  feeds no Mine and a next strike's add finds no strike of it; with no target no Ricochet
  follows it, and no area keyword rides it. It is
  a targeting mode of its own: no passive turns it into Direct or Indirect. One gated special carries it, the Musk Ox's
  salvo, and one debuff, the Shift Whistle's lure (Minerva, tier
  three). A
  weapon reaches wide by Spread or Penetrate, or lands on every foe.
- Chain's ping reads no reach: every foe on the field that conducts (a Shocked foe, or one
  carrying a Sonic Needle) loses its HP, front or back, whatever the gun's reach.
- A kill clears its slot at its spend's death check, so a hole in the front opens that
  column's back to Direct; what a kill brings back (a foe getting back up, a Gel's halves)
  stands once the spend is done (A spend's order, below), and otherwise the hole stays open:
  nothing steps into it after but a split's half, a summon, a part that grows back or a
  swap's foe.

### A blow
Every foe a strike reaches takes a blow of its own, read in one order:
1. The number: on the foe the strike is aimed at, the weapon's number; on every other
   foe its area reaches, the number of the shape it stands in (Spread's beside the target,
   Penetrate's in the other rank of its column). Then what the entry prints from its firer:
   what heat fired adds (Vents all), what shield fired adds (Fires the shield). Chain's ping
   is no blow and takes none of these steps: HP lost, flat, as the use resolves (Chain N, under
   Player keywords).
2. The attacker's modifiers, on every blow of the strike: adds, then multiplies, then floors, a
   condition on the foe read on that foe (a status it carries, its rank). A zap's add is one of
   the adds, beside Empowered's (Passives, below).
3. The foe's own, flat first: what the entry reads off it (the hull it is missing on every
   blow, the stacks a consumer eats on it on its first blow) and its Brittle; then its multiplies
   (Shocked doubles a weapon's strike aimed at it, never a blow that only reaches it); then its
   armour comes off. A weapon's blow takes them whatever it deals, a 0 included; a debuff's
   blow stays nothing. Its riders land on every foe struck, after its
   weapon's hits (below).
- **The strike order**: a strike's blows are resolved in one order, the target's first, then
  Spread's left and then its right, then Penetrate's other rank, a twin slot's other half with
  its pair, then the Beam Rifle's foe to the right; Chain's ping comes after them all, as the use
  resolves. It is the calculation's
  alone: the screen shows a strike's blows landing together, on its beat.
- **Riders land after the hits**: each hit's Cryo and Brittle gather on its own foe and land
  once its weapon's hits are done, an application a hit, so no hit of a single-target weapon
  cashes or feeds on what the weapon lays (a ×2 Cryo 1 leaves Cryo 2 and cools nothing; a ×3
  Brittle 1 lands 5, 5 and 5 and leaves Brittle 3). Every rider lands so, each hit's in turn and
  in one order: a passive's lays (Vitriol, the needles), Ablate, Suppressed, the Web Bomb's web,
  Cryo, Sapped, Brittle, Volatile Gas, Aftershock, a pin, Purge, Shocked and Exposed, a primer's rider among them.
  Then Disrupt and Lure, which turn moves and lay no mark. Every mark the team lays on a foe, a
  rider or any other (a Mine and its blast, the drill, a burst web, the gas, what a machine struck
  lays on its striker, a lay on the foe in front, the Paradox and the stun it trips, a golden
  rage's break), lands the same way: a Ward turns it away, a stun and a Purge alike, unless the
  piece that lays it ignores Ward (none of its use's marks is turned); a foe immune to the stun
  takes none; and each mark the source gained the foe counts once for the Paradox as the source is done. A foe's move is a use with the same
  events: its riders land on a machine once its hits there are done (its Resolve), a stack a hit
  of what it lays, while its drain stays each hit's own.
- **A spend's order**: a weapon (an area's and a reach over every foe included) lands its hits
  on its target, then every hit's riders, then the death check; then the spend ends, then what
  its kills bring back. Everything a hit does lands before the death check, on a foe it fells
  too (its riders, a Mine, Shocked, Exposed, a Lure's turn, a swap, a gather, a detonation),
  so the preview shows the chips beside the skull and no trigger goes unfired; a spend that asks
  whether it killed (a kill trigger, the Spindrift Salvo's rerolls) reads its own death check. The death check
  clears a kill's slot; a foe getting back up and a split's arrivals stand only once the spend
  is done, in the slot their unit died in, wherever a swap moved it, so nothing the spend does meets them, and the preview shows a foe that will get back
  up or split with its return's chip in the skull's place. What a foe's tick fells comes back
  at once, once the Mines its falls set off have blown. The enemy's turn is sequenced as it
  happens: a foe strikes whole and its ticks come as its turn ends, so a foe its Ablate will
  fell strikes first, and its blow is counted; a wreck takes no more strikes. Its death check
  runs as each foe's action is done, and again on a foe its tick fells, so its last act lands,
  its parts fall, its machine is let go and its return stands before the next foe moves; and
  it ends the moment the fight is decided, the foes after the blow that wrecks the last machine
  doing nothing, their ticks included.
- **A kill**: a foe the death check clears that stays down. A foe getting back up and a split
  are none (a split's halves are kills of their own), nor a part, felled alone or taken with
  its core, since a core and its parts are one unit and only the core's fall counts, nor a
  Bomb's burst or a foe a merge takes in. Every kill trigger, the grudge and the battle's
  count of kills read it; menace reads the pack, not the kill (the battlefield's Menace).
- Every blow of a strike is read before any of them lands. A foe's own reads (the hull it is
  missing, the stacks it carries) are taken as its hit judges them,
  as the die is spent, before any strike lands.
- **A Mine** (the Lammergeier's Reverberant Payload, its passive): every weapon and equipment it
  aims at a foe leaves a Mine on that foe as a rider, before the death check, one a spend
  whatever its strikes (a reach over every foe's on the foe the die is dropped on): the passive's
  flat damage, 2, plain, and the spend's whole result on that foe, joining any Mine the foe
  carries, one Mine a foe: every status's stacks the hits aimed at it fired (each hit's, as its
  machine deepened and doubled them, a primer's rider and a passive's lays among them,
  a condition read as the die was spent), its Purge and Chain at every hit's number, the rest
  once each (Shocked, Suppressed, Exposed, Disrupt), a gated keyword where its gate held.
  The numbered ones add up across the spends that feed it. Spread and Penetrate, Rapid, Instant
  and Lure stay with the spend, as does a rule written on one piece (ignores armour, a swap, a
  web, a spill behind), and what a hit reads off its foe for
  damage (missing hull, a consumer's stacks) means nothing to a flat Mine; each foe its blast
  meets takes it with its own defences (a Ward, its Numbed). When the foe falls, one
  that gets back up or splits included, a tick's fall and a part's too, the Mine blows once the
  death check has cleared the slots and before what the falls bring back stands: one blow of
  its damage on every foe round its slot (the slot's other half, the foes beside it in its rank
  and the other rank of its column; a massive foe's, the front-rank foes in the columns either
  side), each through its own Brittle, a Barrier and its armour, aimed at nobody
  so Shocked neither doubles it nor is spent; then Chain's ping, its number off the HP of every foe
  on the field that conducts, a foe the blast met among them, no rider riding it; then its
  riders on each foe it met, felled or not, in the order a hit's land (Riders land after the
  hits), Disrupt only in the player's turn. Several Mines due at one death check
  blow in strike order, front left to right, then the back, and a blast that fells a mined foe
  blows that one's Mine in turn. A blast set off in a spend is part of it, so what its falls
  bring back stands once the spend is done. A Mine moves with its foe (a swap) and goes into a
  merger with the foe a merge takes in; it is a mark the team laid, so a Ward turns it away, a
  foe's cleanse takes it and the Paradox counts it. Its chip shows its damage, its readout its
  keywords.
- Strikes are separate blows; each lands the number and carries the keywords. Heat is paid once a spend.
  A split weapon (the Split-cycle Breech, a module) hits twice as often, each hit's base (its number and what it prints from its firer) halved
  before the attacker's modifiers, rounded down and never below one (a number of nothing stays
  nothing); every modifier and the foe's own reads then count on each hit. A machine carrying
  Ricochet strikes again after each shot (Ricochet, below).
- **The die shows the number** its next strike will deal after every modifier, its strikes past
  one by the strikes mark; a debuff shows none, and a gun whose blow is nothing here shows 0. Held
  over a foe it may strike, it shows what the spend will take off that foe as it lands, the
  strikes mark dropped, on the die and never on the tether, which the thumb covers: its missing
  hull, conditions on it, its Brittle, its armour off, a Shocked double, a Barrier taking a blow
  whole, a consumer's stacks on the first hit, a charged hit, and past a kill the whole of it; the
  foe's chips the blow reads pulse while it is held there. Its heat is the heat the spend will add,
  every modifier in (a Scorched machine's weapons run hotter).
- **Tapping a die** opens its readout, the entry showing alone, its marks as text, each line headed
  by the mark on the die it says, in the colour and the frame the die gives it (the main icon, its
  targeting mark on its target, the strikes mark on its hits, a keyword's chip, a rule's mark,
  equipment's status chip, each cost's mark, the lock, a corruption): its place and name,
  what holds on it (on cooldown with its turns left, a foe's switch-off, corruption), its
  codex, then a line a mark: its kind by its name with its number as the die prints it, and
  where the fight moves the number off the piece's own, that number and the change in a bracket
  ("Attack 4 (3 +1)"; Buff or Debuff, the words a Sprite's move says), its hits past one the line
  under it ("2 hits", the words opening the Strikes tip), its heat, its target, what a buff grants,
  whom first ("The target gains 2 Empowered"), then its keywords as their chips read (how it
  lands, Volatile, what it applies, "Ablate 2", a gate after it, Rapid or Instant), its own rules
  and a written-out grant's line last, then its tags. A number the live sources moved off the
  component's own is coloured, green where the change is good for its unit and red where it
  is bad (more heat, a smaller blow), always relative to the unit and never the player, with
  its arrow on it, the way it moved: each number on its own, so a smaller blow and an extra
  hit each say so. No source is listed. A tap on it again closes it, and it
  is one readout with the units' (below): a tap on another die or a unit moves it. A die's tap
  lands once the double-tap window (0.15 s, from the tap's release to a second touch) has passed
  with no second touch, the die lit from the touch until it does, so a double-tap, which locks,
  never flashes the readout open; the die is the one place a tap waits: every other tap lands as
  the finger lets go. A tap that lands as the enemy's turn replays, or under a codex, opens
  nothing. The whole die as the fight has it is the die's hold; as it stands between fights, the
  codex's (hold the machine). **The keywords list**, in the pause menu and the main menu's CODEX, gives every reach, keyword, rule and status the dice and chips print, and the keywords
  a foe's move carries (Every Frame, Countdown, Last Gasp and the rest), with its codex line. Wherever shown text names one of those terms (the holds, the readouts, the codex, the
  list itself), it reads bold in its colour with its icon before it, and a tap on it opens its
  entry beside the word, where its own terms open theirs; a tap anywhere else closes it. A term
  wears one colour on the die, on its chip and in text, its chip's role (the chips, below): a
  status its kind's, a buff's green, a debuff's red or an Ability's white; a keyword or
  a move's rider the colour of the status it lays; the intent's violet for what turns a
  foe's move (Lure, Disrupt) and for the move's own words (Every Frame, Every Sprite,
  Countdown, Self-Destruct); heat's orange for Overheated, the shield's blue for a price in
  shield, the hull's colour for a price in hull, and ink for a shape, a reach, a rule or a
  keyword that lays nothing (Chain, Purge, Cleanse); never the HUD colour, which marks game
  state, no role's: the free-reroll and Rebooting chips, a die's lock mark, the aim's crosshair
  and tether and the gate's bar on the battle's top bar wear it, the word Rebooting in text the
  ink. On the die, a chip its piece does not print wears the colour of what put it there
  instead (The die's face, above).
  A piece that changes its machine's form wears that form's chip: on the Polar Bear, a buff it
  may spend on itself the seal's while its shell is open, and a weapon the opening's while it is
  sealed; the sealed machine wears a shell round it, a burst as it seals or opens.
- **Tapping a machine or a foe** opens its readout, the way a die's shows an entry, and
  tapping it again closes it; one readout is open at a time, a tap on another unit or a die
  moves it, a tap on nothing or ending the turn closes it, and a hold opens its codex; a tap on an
  open readout, a term's aside, reaches nothing under it. It follows the fight
  while open, translucent over the arrows it draws, a machine's resting on its gauges. It
  shows its name;
  its gauges with their numbers (a machine's shield, hull and heat, and its magazine if it
  has one; a foe's HP), a maximum something moved off its own coloured with its arrow, and what
  the round's forecast leaves each at, pulsing on its bar as the field's gauge pulses and its
  change bracketed after the numbers, green for the unit's gain and red for its loss with its
  arrow ("Shield 6/6 (-4▼)"; heat's rise a loss), held where the field's gauge is held; its armour
  where it stands above nothing: the total, and where the fight moves it off the codex's number,
  coloured with its arrow and then that number and each of the fight's sources in a bracket, the
  source's change in green or red and its mark after it, a tap on the mark its tip ("Armour 3 (1
  +2 [Armoured])");
  its cooling where it is granted any; no attack (a foe's moves say what it hits for); every
  chip on it by its name and count, framed as the field frames it (a status's box, an Ability's
  hexagon, a coming chip's dashed pulse, Death's solid tile) with no word before the name, the
  colour and the frame saying what it is to its unit, a chip the round's forecast moves saying
  what is coming on the same line ("Brittle 2 (+1 incoming)", one the unit lacks "(incoming)", a
  rally "from" its ralliers), what it does a tap on its term away, and the round's warning of a
  wreck; then a foe's intent, the plate under the foe its chip, a line a mark: its move's name,
  its blow as its plate reads it, a strike's, with the move's own number and what moved it in a
  bracket ("Attack 6 (5 +1)"), its hits past one the line under it as a die's are ("2 hits", the
  strikes mark at its head in the plate's colour, the move's other lines at the edge), when it
  lands, its riders and its rule, a line an effect (a plain blow has none past these), and last
  the machine it is aimed at by name with its move's word after it ("Skua, the hottest Frame"); a move on one of its own names its
  pick, a Last Gasp at one Frame names its killer, and a move that draws no pick and lands on every
  Frame says Every Frame, a blow or not (the Fell Rider's Shriek, its Sap on every Frame and its
  drain the team's). The colours are the
  unit's, so a foe hitting harder is green and up. A suppressed foe shows no intent, unless a
  cleanse picked on it comes first in the order they strike, which frees it: it shows its intent.
- **The codex** (hold a machine or a foe, on the map or in a fight) is the unit between fights, never a combat
  effect: its numbers, each its chassis's or its kind's own with the change its loadout and
  the battle make in a bracket beside it, the change green up or red down with its arrow
  ("20 (+18▲)"), its armour only where it stands above nothing and a foe's no attack; its passive
  and the steps taken on it;
  its active effects, what else it carries between fights (a module, a battle's reward, a
  status the battle keeps), each named with its source; then its die in one column, each
  component a row (its tile, its name, its type as its icon shows it, Weapon, Shield, Vent, or
  Equipment for a buff or a debuff, and its tags, then the readout's marks joined into three
  lines: its number, hits, heat and target; its keywords; its own rules; then its passive and the
  steps taken on it), at the component's own numbers; a foe's moves the same way, at its own
  numbers, its last act last; then its lore and its quote, neither of which says a rule: what a
  piece does is its own lines' (what it gains during a status among them). Every title stands on a line of its
  own over the text it heads: a passive's name, a step's direction and numeral, an active
  effect's name and source.
- **Every gauge wears its scale**, on the field and in the readouts: a tick a point, every fifth
  long, the fives alone where the ones would stand closer than four design pixels (the tens past
  that); a tick inside the fill is cut in the ground's dark, past it drawn in the bar's colour.
- **The intent lines** run from under the middle of a foe's plate to the top of the gauges of
  each Frame its move lands on, one a Frame (every Frame a move at every Frame reaches, a blow or
  a move with no blow alike, none to a Swallowed one; the Frame it strikes once its own falls first;
  the Frame a lure in hand would turn it to), and each
  carries at its end what the foe's blows take off that Frame's shield and hull as the round
  forecast plays them (below), each blow meeting what the blows before it left. That number
  stands on a plate of its own over the Frame's gauges and shows through the player's turn,
  its line drawn or not. A Frame's numbers stand in a row of up to four, each left to right as
  its foe stands, so its place says whose it is with no line drawn, a lone one at the middle;
  past four, a row a rank, the back rank's over the front's, a rank past four (a twin slot's
  pair counts two) running on in a row over it. A line in the bottom row ends on the gauges'
  top under its number, a line higher up in its own. The lines show when asked for: the eye
  button shows them all, an open readout its unit's, and the die in hand every line it changes,
  unasked, the changed number pulsing; a weapon or a debuff held over a Sprite it may be spent on
  shows every line of that Sprite's (the one standing in the slot a light is aimed at too), its
  line to the pick of a move on one of its own with them. A line whose blows land nothing there carries no number
  (a move with no blow, the pick a falling Frame leaves, a climb's, whose blow lands in a round to
  come) and takes a place in the row only while it is drawn.
- **The gauges forecast the round**: everything the rest of the round will do as it stands,
  played on a copy of the fight with every rule as it runs: the end of the player's turn (what
  Ablate takes, the burns and the overheats), the enemy's turn with each foe's move as announced (a heal, a brace, a
  rally, the ticks as its turn ends and a death they bring, the last act it sets off,
  a self-destruct) and
  the round's end, a web's burst with it. The die in hand counts only over somewhere it may be spent, as it would be
  spent there. A gain its spend brings that the round then takes back shows as both: hatched up to the
  height the spend raises the gauge, the loss pulsing down from there to where the round leaves it (the
  Storm Petrel's shield from its spend's heat, the foes' blows taking it). A foe whose machine falls before it acts strikes the next machine in line: its
  arrow stays on its pick, and a second, dashed, goes to the machine its blow lands on.
  Nothing a roll decides
  is promised: a strike at a random foe among several is left out (a lone foe takes it). A foe's gauge shows the HP the round will
  leave it, a heal hatched as a machine's gain is, and a foe the round kills wears
  Death's chip, the skull, its intent kept. Every status the round will land, on a machine or a foe,
  wears a preview chip: the status's own glyph and colour, pulsing in opacity on a dashed
  edge, at the number it will show once landed, beside the skull when one is its cause;
  one its unit wears no chip for wears none coming either.
  A status the unit wears already is that chip, showing its new number (a Brittle with one more
  coming shows 2, a needle its count toward the bolt); what a wait lands (Swallowing's Swallowed,
  Phasing's Phased) is that landing's one chip; a renewal changes nothing the chip shows. The
  skull pulses the same way, a prediction like any other. The overheat is the
  Overheated chip itself: its count as the turn ends is the hull it burns, so where the round
  raises it the chip shows the raised count coming, as any status's, and no chip of its own says
  the burn. Where an overheat the round brings will break a standing shield (the die in hand's
  heat, a hit's in the enemy's turn), Broken pulses coming beside it; a foe's blow that will break
  the shield shows on the gauge alone. A foe's intent reads the die in hand the same way: every change
  the spend would make to its plate shows on it, pulsing on the same clock until the die moves off:
  its number (a Sap on it), its hits, its marks and the move it makes in place of the one it shows
  (a Disrupt's switch); a turn the spend's stun takes strikes the plate through corner to corner.
  Every line the spend changes, where its blows land or what they take there (Armoured on the
  Frame it strikes, a Sap on the foe), is drawn unasked, its number pulsing. A Lure in hand shows its turn before it is spent: the foes it
  would turn draw dashed arrows to its machine, those on it already solid, and the gauges read
  the round as the lure would leave it (a machine's heat a blow taken included).
- Every number inside a fight is single digits or low tens: a blow 1 to 6, big guns to 10, one
  capstone 12; an amp a point a stack; foe HP 2 to 7 for rank and file at tier one and to 16 at
  tier three, a lone flanker 9 to 14 at tier one, 14 to 20 massive at tier one and to 56 at tier three, 16
  to 24 heroes, an elite 16 to 70, the slate's bosses 40 to 72 at tier one, a part of one
  8 to 18; a foe's heaviest blow 1 to 6 at tier one (the rank and file's
  mostly 3 or 4) and to 10 at tier three, a massive
  foe's 4 to 10, a hero's 4 to 16, an elite's 4 to 23 and the slate's bosses' 5 to 21, tier one's sized
  against the reboot and tiers two and three's against the shield that refilled before it, the foes'
  line's to size again (at tier one no action of theirs takes the lightest tier-one machine
  from full: any one action's blows on one machine come to less than its shield and
  hull together); machine hull 20 to 52 by size (the
  Kite's paper hull 12, its row's one-off), shield 6 to 16 (tier one the low end, 6 to 12, since a level lifts it), base armour 0 to 2 by role, timed armour to 4 or 5; heat
  1 to 20 (1 to 30 if the pricing needs it; a weapon 3 to 11 today, a basic gun 3 to 5), the maxima
  10 to 14 (the Musk Ox's 8, the Puffin's 18), a vent 3 to
  8 (the Entropy Condenser's 10 the capstone, paid in hull). The scales are magnitudes,
  not steps: any whole number may be used, and content sits a little past them where its
  loops moved it (the promoted forms' 32 to 48, a hero's finisher, a
  multiple of its blow, to 16). A move is a count of hexes, 1 to 6 (the machines' 2 to 6, the foes' 1 to 4).
  The content's numbers are set by hand in the content, on these scales (the stock pass's loops,
  `docs/measurements.md`, the first of them); placeholders until play.

### Player keywords
- **Spread N** (id `cleave`): also hits the foes beside the target in its rank, each taking N
  where the target takes the number (a blow, above).
- **Penetrate N**: also hits the other rank of the target's column, which takes N.
- A piece may carry both, the plus round the target (the Howitzer's and the Shrapnel
  Recuperator's, each at 1); no third word names the pair. A weapon's area keyword carries its number; a debuff's carries
  none, its effects reaching those foes and its blow nothing.
- **Ignores armour** (a rule written on the piece, no keyword): the weapon's blows take nothing
  off for the foe's armour, its own or Armoured; a Barrier still takes the blow. The Overclocked
  Railgun prints it, and the Ammit's Soulcutter Talons, four strikes of 1 that armour would
  otherwise take whole; the Wild Boar's weapons fire with it while it holds Juggernaut (below).
  A Mine never carries it.
- **Ablate** (with a number): each foe hit gains that many stacks of Ablate (Ablate 3: three
  stacks). The same word on a foe's blow, on the machine it hits.
- **Cryo** (with a number): every foe the entry reaches gains that many stacks of Cryo a
  strike, laid once its hit's strikes are done, so a hit never cashes its own frost. Any
  machine's hit with a weapon on a foe carrying Cryo spends every stack and cools the hitter 1
  a stack, after the spend's own heat lands; equipment spends none.
- **Suppressed**: each foe hit is Suppressed; on a Numbed foe the stun strips a stack and lands
  nothing; a Ward turns it away; one already suppressed for that action gains nothing more; a
  cleanse picked on the foe that comes first lifts it, so the foe acts and shows its intent; and
  a foe immune to it (An immunity, under Foes) takes none.
- **Shocked**: every foe the hit reaches is Shocked after its blow, the ones it fells included, so
  a hit never spends its own Shocked.
- **Chain N**: as the use resolves, every foe on the field that conducts (a Shocked foe, or one
  carrying a Sonic Needle) loses N HP, front or back, whatever the reach, once a use however many
  strikes it has. It is read after every hit of the use and before its riders land, so its own
  target loses it too while it still conducts (a weapon's strike aimed at it spends Shocked first,
  so a Shocked target is out, but a needle stays, and equipment spends no Shocked), and Shocked or a
  needle the use lays conducts none of it. It is HP lost, no hit and no blow: no add or multiply of
  the machine's, no rule of the piece's, no rider, no heat; no armour, Brittle or Barrier reads it,
  it does not use or consume Shocked, it spreads nowhere and cashes no Cryo, and a rule that counts
  hits or the foes a spend damaged does not count it (the Honey Badger's Ore, the Mole's Momentum).
  A Guarded foe loses none, and a Phased one only where the machine that fired is Phased too. A kill
  by it is still its machine's (the kill rules read it). It stacks
  with an area: a conductor Spread or Penetrate reaches takes the area's blow, with its riders, and
  loses the HP besides.
- **Lure**: every foe reached turns on the spender for the round, a felled one too. A move at
  every machine or at nobody holds no pick, so it has nothing to turn.
- **Exposed** (the Swift's Fovea Designator, the Swallowtail's Spotting Flare, the Lammergeier's Lorentz Contractor): every foe reached
  gains Exposed 2, a felled one too, so it stands through the next round; a second Exposed
  renews it to 2, never adds.
- **Disrupt**: every foe reached takes the next move in its list that its
  conditions allow, keeping its pick while the machine stands and is in the fight; the next
  machine in line otherwise, and when the move it leaves held no pick (a brace, a blow at
  every machine); and no pick at all when the move it turns to is aimed at no one machine.
  A follow-up once announced is not turned, nor a move its foe is immune through (An
  immunity, under Foes). A Countdown the foe runs is untouched: the Disrupt turns the round's
  move alone.
  Disrupt resolves before Lure. The Baboon's
  Retrocausal Shroud, spent on itself or an ally, Cleanses it and gives Disrupt to every foe
  showing intent on it, its pick or a move at every machine: they change their move, not their
  pick.
- **Purge N** (id `dispel`, the foes' word too; Aphelion's Null Field Emitter, Purge 2): every
  foe the entry reaches loses N stacks of every buff it carries (Armoured, Empowered, Enraged,
  Undying, Primed, Barrier, Regenerating, Numbed; an unstackable buff is one stack; its
  Abilities, a core's guard and a golden rage among them, are no buffs and stay), after
  the blow and with the riders, a debuff's included, so a foe the blow kills stays down and a
  Barrier the blow pops is gone already; a Ward turns it away and stands; a Mine's purges every
  foe its blast meets.
- **Rapid** (any component): the die rerolls free onto any other entry, a copy of the same
  component included (a folded die among its live entries; a stepping die too, where every other
  roll steps), and the machine acts again, so
  copies of one Rapid component chain. The entry spent stays dark for the rest of the round,
  Rapid's own cooldown, never printed, so each copy acts once a round; no cleanse lifts it.
  A Rapid vent is never below tier three (the one is the Musk Ox's quick reload, locked on a
  tier three, which cools nothing), and a Rapid shield never below tier two (the Laminar
  Deflector's two).
- **Instant** (any component): the die rolls again free, as the round's opening roll does,
  itself included, so the same entry may show again and be spent again, and the machine acts
  again; on a stepping die too, where every other roll steps. Nothing goes dark, so an Instant
  component always carries a limiter: a cooldown, heat or a cost. A piece Instant only while its
  machine rages has its machine's heat (the Nemesis's Knuckles of Fury, below). A piece that only swaps its folded
  die's Carriages (the Clydesdale's Changeover) needs none either: its use deals and grants nothing,
  and its roll never lands back on it, so only another roll brings it round. An entry is Rapid or
  Instant, never both.
- **Cooldown** (a printed property on specific pieces; a passive's grant of one is not built), a cost printed
  along the entry's foot by its clock: once spent, the entry is dark for the rest of the round
  and for that many rounds after it, shown on the die with the rounds left, this one included;
  the die may land on it, and a dark entry does nothing. No cleanse lifts it.
- **Finisher** (the Kite's Pinion Driver, ×2): against a foe at half its HP or less the
  weapon's printed number is multiplied, before its buffs as a passive's double is. The foe's
  HP is read once a hit, as the hit begins, so every strike of
  the hit is multiplied or none is: a strike that takes the foe to half does nothing for the
  strikes after it.
- **Rules written on one piece** are that piece's own text and no keyword: the die wears a
  mark of its own for each and its readout says the rule (a keyword is a word several pieces share). Three
  were keywords until they were each found on one piece alone.
- **The Web Bomb's web** (the funnel-web's): the foe hit wears the Web Bomb's mark, one web
  however often it is webbed; as the round ends the web bursts, Suppressing it and the
  foe beside it, each for its next turn (the Web Bomb, below). No Mine carries it.
- **The swap** (the Dingo's Combat Translocator): the spend takes two targets, a foe and then
  another foe or an empty slot, and they trade places; no damage; a massive foe does not move.
  What the entry carries beside the swap lands on both foes named (the Translocator's Shocked: both
  come out Shocked), and such an entry may name a massive foe as either target: two targets
  always, nothing moves, and the rider lands on both all the same. A swap that carries nothing
  else has no use for a massive foe.
  A swap lands in the rider phase, before the death check, like every rider: one whose spend
  fells its first target moves the corpse, which dies in the slot it was moved to and gets back
  up or splits there. A Mine moves with its foe.
  A foe keeps its pick and its move, from the rank it now stands in (a back foe pulled into the
  front stands exposed to Direct fire). On the screen: aim the die at the first target and
  let go; the crosshair stays pinned there and the second targets light; tap one to spend it; a tap or a double-tap on the die reads it; drag from the die
  again to aim anew or set it back. A tap on the ground sets it back too,
  once no readout is open: the first such tap closes the open readout.
- **The lights** (the Giant Sloth's Palladium Hammers at two Charges): the use aims at a slot, a foe's
  or an empty one, and lights every slot of the wave that holds it, one a column, front-back-front-back
  or back-front-back-front; it pays its heat as it fires and hits nothing then, and what a weapon's
  use spends goes with the shot (the primers, Maximum Overdrive, the Aile buffs, a Parry, the Spun
  Up its double takes).
  As the round ends, after the webs burst, the lights burst in strike order (the front rank left to
  right, then the back), all of them one use of its weapon: each lands the weapon's number on every
  foe in its slot and its Spread and Penetrate on the slots round it, a foe met once a light (a
  massive foe fills its column), one out of the battery's reach passed by (Aloft, or Phased where it
  is not) in its own slot too. No hit is Targeted; every hit brings what the use's hits bring, the
  weapon's rules and its riders and the battery's buffs, debuffs, passives and modules as they stood
  when it fired, each foe meeting them with its own reads as it stands then; the riders land at its
  one Resolve after every light, so no light feeds on what another lays; then its death check, its
  kills the battery's, and what its hits cash (a Cryo cools it); it pays no heat then. A light is its
  slot's, whatever stands there as the round ends, and a slot a kill emptied still bursts round
  itself. The salvo is launched as it fires, so its lights burst whatever becomes of the battery,
  wrecked or Swallowed. On the screen each light stands over its slot from the shot until it bursts
  as the enemy's turn's replay ends, and the die in hand held over a slot shows the wave it would light.
- **Sapped** (with a number; the Baboon's Redshift Emitter, beside a Purge 1): each foe hit gains
  that many stacks of Sapped a strike, laid once the strikes are done.
- **Aftershock** (with a number; the Giant Sloth's lights, Aftershock 1): each foe hit gains that
  many stacks of Aftershock a hit, a light's own slot's included, laid once the hits are done.
- **Volatile Gas** (with a number; the Cottonmouth's Integrated Volatile Gas Canister): each foe
  hit gains that many stacks of Volatile Gas a strike, laid once the strikes are done. The
  Canister is equipment, so the Cottonmouth's drum fires it as its shot (4, Indirect, heat 3,
  Spread 2 at the front, Penetrate 2 at the back), the gas on every foe the shot hits.
- **Brittle** (with a number, the same on either side; Wainwright & Sutler's on-hit on ours):
  each foe hit gains that many stacks of Brittle a strike (Brittle 2: two stacks), laid once
  the strikes are done, so no strike of the spend feeds on what it lays. A foe's blow that
  carries it leaves its number on the machine it hits.
- **A pin** (the Dingo's Hollow-point Harpoon): its target is Pinned, a status of its own:
  the next time its Brittle would halve, what the spend lays and what stood there, it does
  not, and the pin is spent; it halves again the time after. A pin with nothing to hold goes as
  its foe's turn ends.
  A Ward turns it away. Ablate has a pin of its own, Seared: the next time the foe's Ablate
  would lose a stack it takes its points and loses none (the Magma Mole's drill lays it, and Volatile Gas may). Each wears the
  lock on the status it holds. Empowered has no
  pin: what holds it is a buff on the Ammit, Essence Flare (the Quintessence Tap, below).
- **Costs** are printed along the entry's foot with its heat, each a mark and a number with no
  word and no sign (the heat's thermometer, the shield's, the hull's machine body, a forging
  gun's shells, the cooldown's clock), never a keyword and never a chip: a
  **hull cost** (Volatile 3: spending it costs its owner 3 hull, past shield and armour,
  before it acts, and a machine it leaves at nothing is wrecked, a Phased machine as any other;
  the Umbra Inducer costs 3) and a **shield cost** (taken first from the shield as it stands; no piece
  dealt prints one). An entry whose shield cost the
  shield cannot pay cannot be played: the die shows the cost struck through, it has nowhere
  to land, and END TURN pulses as if the die were spent. It is the first entry with a
  condition on its play, and the pattern for any to come; the second is a **count it spends**
  (the Quintessence Tap's Essence, by its mark, the number what it would take now), unplayable and
  struck the same way while its machine holds none. A piece that cools its own machine prints,
  beside its heat, the heat its use would take off now, by coolant's mark with its number in the
  cooling's blue, lighter than the shield's, a nought included: as much of its count as the gauge
  holds once the use's own heat has landed (the Knuckles of Fury's 3), or the whole gauge for a gun
  that vents it all (the Heliographic Death Ray's); off a fight, the count it prints. It is a mark,
  not a cost, since nothing is paid.
- **Cleanse** (on a buff or a shield: the Retrocausal Shroud, the Sutler's Hoist
  Charged): the machine it lands on loses Ablate, Scorched, Brittle, Sapped, Exposed, Knell, Omen, a
  foe's Jammed and Corrupted (never a cooldown).
- No shield passes its maximum: a shield granted to a full machine is lost.

Component properties, printed on the entry rather than learned as keywords (each with its own
mark; a condition's is in the readout, and an ally use's price that is met marks the gear): **Vents all** fires the whole heat gauge into the shot, adding its
bonus per step of heat fired, the step printed on the entry (the Heliographic Death Ray: +1 per
2), then its own heat lands. **Fires the shield** fires the whole shield into the shot, adding
its bonus per step of shield fired, the step printed on the entry (the Shield-burner Cannon: +1
per 2), and leaves the shield at nothing, Broken until the reboot (Shields, below), so no zap
rides it; a broken shield adds nothing. **Missing HP** adds its bonus for every
step of HP the foe struck is missing, each foe its own, on each blow after the attacker's
modifiers (so a split weapon's two strikes each add it), both numbers on the entry (the
Coriolis Accelerator: +1 per 5). **Gated**: a keyword printed with a condition on the foe (Suppressed on a foe carrying
Brittle, or on a foe carrying two Ablate or more) lands only on a foe that meets it, judged as its
hit is (as the die is spent) and before the hit's own riders, so a hit
never opens its own gate; the die
held over a foe strikes the chip where it will not land; a Mine its spend leaves carries the
keyword only where the gate held. Suppressed alone carries a gate. **Consumes**: the first blow on each foe it strikes eats every stack of the status
the entry names on that foe and deals it a point more a stack eaten, after the attacker's
modifiers and before the foe's own, so an area consumer spikes only the foes carrying the status; the die over the foe
showing the number with the stacks in; one blow on each foe (no strikes past one); a Mine eats
nothing. The Suppression Battery's Suppressed is
gated on Brittle, and the Backdraft Charge consumes Ablate, its Suppressed gated at two.
**Its own Ablate** (the Stoker's, its rule in line and no term): spending it gives its own Frame
the Ablate it prints, after the blow; the round preview with the die in hand counts the first tick, off its shield as the turn ends.
**Empties the hopper** (the Honey Badger's Bullion Fragmenter): spent, it empties its machine's
hopper and strikes once for every Ore it empties, the armour the Ore stood for going with it; it
puts no Ore in, and with none in the hopper it is a dead entry, nowhere to land. **Braces**:
spending it Armours its owner, the stacks it says, an armour point each, until its side's
next turn begins (the Shift Whistle and the Tomography Laser print 1, the Echidna's Supersonic Spike
Tether 2). **The Quintessence Tap** (the Ammit's, equipment spent on
itself, cooldown 3): it consumes the Ammit's Essence, as much as it holds up to 5, and grants a
stack of Empowered for each, the die showing what it would take now; and its machine gains
Essence Flare, a buff, until the round's end. While a live machine carries Essence Flare no
Empowered halves that round, on any unit: a machine's as the player's turn ends, a foe's as
its own turn does, what each holds and what it gains before then, and it halves again the
round after. The buff is on the Ammit alone and no other unit wears anything for it, so a Ward
turns nothing away and nothing counts it as a mark; it is a buff like any, so a Purge that
takes it ends the hold, and a carrier wrecked before the round's end holds nothing. With no
Essence it cannot be played (Costs, above). **The gather** (the
Lammergeier's Lorentz Contractor, a debuff with Exposed): every Mine the field's other foes carry
joins its target's, their damage added and their keywords as one, in the rider phase after the
spend's own Mine joined it; a Ward on the target turns the gather away, the Mines staying where
they lay. **The detonation** (the Lammergeier's Syrinx Drone, a weapon of 1, no cooldown): in
the rider phase, after the spend's own Mine joined its target's, the target's Mine blows now on
it and every foe round its slot as a fall's does (A Mine, above), and is spent, so a target the
drone fells blows nothing more; its strike spends Shocked on the target, never the Mine. **The Immelmann Booster** (the Giant Petrel's, Rapid):
spent on itself, the team gains a reroll (A granted reroll, below); spent on an ally whose die is spent, which
it may land on only while the team holds the price, three rerolls are paid, banked or fresh,
and the ally's die rolls again by Rapid's path, never onto the entry it showed, and it acts
again, while the Booster's own Rapid gives the Petrel its turn back. **The Spindrift Salvo** (the
Giant Petrel's): a spend of it that kills gives the team two rerolls this round, once however
many fell, banked if unspent. **The Reheat Uplink** (the Giant Petrel's, allies only): the ally
gains Empowered 2 and its die rolls again, never onto the entry showing; a spent die rolls
nothing. **On itself** (the Storm Petrel's Hardlight Pulse, a lure, and its branches): spent on
a foe, its own machine gains the status it says, after the spend's hits and its primers, so a
fire never spends a Charged it has just laid; a stack set for every foe the spend reached where
it says so, a foe its Spread reaches among them, beside any flat stacks it names; never past the
most it names, the highest of the piece's own and its branches'. A buff may lay a status on its
own spender beside its grant where its piece says so (the Aile Assaulter's Empowered); a Barrier
laid this way is gained as any other is. **The offhand** (the Macaque's passive): its offhand
holds one form of a cycle at a time, the Beam Rifle, the Beam Sword or the Beam Shield, which no
Purge touches, and every fight opens on the first. The form is a rider on every weapon the
machine uses, and every weapon used turns it to the next, the first after the last, a Rapid
spend's second shot riding the form after; equipment (a buff or a debuff), a reboot or a blank
carries no form and turns nothing, so a debuff keeps the form up. The die shows the form on each
weapon it rides in its passive box, in the Ability's colour: its slot's mark (a rifle, a sword, a
shield) and what it gives, the blow the rifle lands to the right and the sword's hit again by
their numbers (over a foe in hand, what the foe takes; the rifle's nothing over a foe with none to
its right), a status it lays on the machine by its mark and stacks (a set for every Sprite reached
counted over the foe in hand, for one without), a keyword it adds by its mark and number. The held
die's readout names the form and says its line, headed by the same box; no chip on the machine shows it and no term names the offhand: the passive's text names
each form, a tap on a form's name (wherever text names it) opens its line, and the model holds
the form up. The rifle: each strike also lands a blow of 2 on the foe to the right of
the target in its rank (a twin's right half beside its left, nothing at the rank's end or past an
empty slot), its own blow beside any area's, so a Spread's neighbour there takes both, each through
its armour; it reaches the foe without being aimed at it (no Shocked read), and carries the entry's
riders. The sword: after each strike, a hit again on the target, a strike of its own: its number
half the strike's own, rounded down (the Beam Saber's the whole of it), then the firer's pipeline
and the entry's reads of the foe as any later strike's, so a 4 strikes as a 4 and a 2 and a 2 ×2
as 2, 1, 2 and 1, and what buffs one strike never reaches the other; the entry's riders land with
it. A Ricochet's hits come after the spend's strikes and set off neither. The shield: once the spend is done, Armoured 2 on its machine. Upgraded
forms: the Beam Buckler grants Barrier, Ward and Buckler Up (below); the Beam Bazooka gives each strike
Spread 2 and Penetrate 2, added to any the weapon carries; the Beam Pavise grants 1 Armoured and 1
more for every foe the spend struck, its area's included. **The Aile Booster** (the Macaque's,
Rapid, on itself, heat 1): it grants Aile Boost; its Duelist II makes it the Aile Blitzer,
granting Aile Blitz, and its Valkyrie II the Aile Assaulter, granting Aile Assault (Buffs, below). **The spill** (the Overrun Gearing's, a Minerva module, on
every weapon its machine fires): damage past the kill of a front-rank foe
carries into the foe behind it as plain damage, the killing strike's excess and every later
strike of the spend whole, aimed at nobody, so Shocked behind neither doubles it nor is
spent, and as a hit no use makes, its number alone, no bonus of its machine's riding it; it is the
module's own rule and no keyword, so no weapon wears a chip for it: the die's readout reads
the module's line, the spill's mark at its head in the Ability's hexagon.
**The Juggernaut Drive** (the Wild Boar's): every weapon it fires is Direct and gains Penetrate 2, added to any the weapon carries, and
while it has a Barrier or Armoured it holds Juggernaut (Buffs, below), its weapons ignoring
armour, Penetrate's hits among them. Its Breaching Plow is a Rapid buff on itself, Armoured 2, so
it can take Juggernaut and strike in one turn; an ally's Barrier or Armoured gives it too.

### Buffs, debuffs and resistance
A **store** is a capped resource a machine fills and spends (the Muster, the Giant Sloth's Power,
the hopper, the Cassowary's Spun Up; the Musk Ox's magazine works the same way), its own kind
and never a buff: each shows as a row under the heat in the heat bar's shape, by how it fills:
one that comes in whole units (the hopper's loads, the magazine's ammo, Spun Up) as separate
cells, each with its own border and a hairline of ground between them, the lit ones filled; one that
fills by degrees (the Muster, Power) as a meter
with a notch a charge, a dragged charged piece's price pending on it; and no Purge touches it, its
filling or its use. An **Ability** is a
unit's own mechanic, the rule it plays by, and never a buff or a debuff, so no Purge
or Cleanse touches it; its chip is a pointy-top hexagon edged in the Ability's white, its mark in it, the unit's right-most
chip, and its hold line names it an Ability and says what goes on. A foe's: the Goblin
Nob's Enrage, a core's guard (Guarded), a Gel's split, a last act, a golden rage while it
lasts. A machine's: the Polar Bear's seal (its form), the Nemesis's Rage and the Ammit's Essence
(a count with no cap, so no store: its chip says the number). What an
ability, a passive or a store grants beyond itself is a buff like any (the Nob's gathered
Enraged, a module's Empowered or Armoured): a
stack is a stack, whatever granted it.

Every status on a unit says what it is, wherever it shows: a **buff**, which a Purge reaches,
wears the buff's green on its chip, its mark and its edge, and its hold line begins "Buff"; a
**debuff**, laid by the other side, wears the debuff's red, and its line begins "Debuff";
an Ability its hexagon, edged in the Ability's white, and "Ability". A foe's intent wears the
intent's violet, its plate, the words of its moves and its lines alike, each line leaving from
under the middle of its plate, and Death, the skull a preview shows on a unit it will fell, the pure red. A term's tip heads a
status by what it is, and the keywords list files the statuses under BUFFS, DEBUFFS and
ABILITIES. A chip shows its stacks as a plain number, none for a single stack, a timer's and a
count's at one too, and its line names it with them, "Brittle 2"; "×" only ever means times (a
weapon's hits, a multiplier).

On a machine:
- **Empowered** (buff): +1 damage a stack, so the count is the bonus. As its turn ends
  (END TURN) it halves, rounded down, whatever granted it, until it is gone, so what a machine
  gains in the enemy's turn it carries whole into its next; a buff component
  grants it stacks and no rounds. While a machine carries Essence Flare it does not halve, on any
  unit (the Quintessence Tap, above).
- **Essence Flare** (buff, the Quintessence Tap's, on the machine that spent it): no Empowered
  halves this round, any unit's, a machine's at END TURN or a foe's as its own turn ends. Until
  the round's end; one stack, renewed.
- **Essence** (Ability, the Ammit's Quintessence Reactor): 1 for every foe that falls in a fight
  the Ammit stands in, whoever or whatever fells it (its own blow, an ally's, an Ablate tick, a
  Mine's blast: a kill as the death check counts it, so a foe getting back up, a split and a
  part bank none), with no cap, kept from fight to fight through the battle and gone as the
  battle ends. The Essence flares as each fight opens, and at the end of a round in which an
  attack of the Ammit's own killed (its weapon's blow, Chain's ping, a spill), once a round however
  many fell and however many of its attacks felled them: it gains a stack
  of Empowered for every 5 Essence it holds, nothing under 5, and none is spent by it. The
  round's kills are banked by then, so the flare reads the count with all of them in; an Ammit
  wrecked before the round ends flares nothing. What a flare grants is Empowered like any: it
  stands whole through the Ammit's next turn, halves as that turn ends, and a Purge takes
  it. Its Quintessence Tap consumes Essence.
  An Ability, so no Purge or Cleanse touches it; its chip says the count, and the
  codex lists it among what the battle keeps.
- **Armoured** (buff, on either side): armour +1 a stack, every stack at once, whatever
  granted it, so the count is the armour, until its side's next turn begins: a machine's
  (from a buff or a brace) stands through the enemy's turn and goes as the next
  round opens, before the foes announce, and a foe's (from its brace or another's) stands
  through the player's turn and goes as the foes' next turn opens, before the first of them
  acts. It takes no rounds: no grant holds it longer.
- **Hardened Light** (a machine's buff; the Storm Petrel's Hardlight Pulse): while its shield
  stands, every blow on it loses 1 a stack, a damage-taken effect read on the shield the blow
  meets, so it takes nothing off a blow on bare hull, a tick or a burn, and Exposed leaves it.
  It stays until the shield breaks, whatever breaks it, a reboot's drop included, and then every
  stack goes. A grant stops at the most its machine holds: 3, and 4 and then 5 in the Storm
  Petrel's Defence branch. A Purge takes stacks as any buff's.
- **Phased** (buff): cannot be targeted, damaged or affected in any way by a unit that is not
  Phased, until the end of the round, and it acts. Granted as the round ends: a source lays
  the wait for it (Phasing, a buff, a chip on a dashed edge), on a machine that has acted or
  not, and as the enemy's turn ends every machine that waits and still stands is Phased
  through the next round's end; one wrecked first never phases, and a foe's Purge takes the
  wait as any buff. While it stands, only what is Phased reaches it. No foe that is not Phased
  picks the machine, such a foe's blow or special at every machine passes it by, and so does a
  fall's curse on its killer. No ally spends on it, and no grant over the squad lands on it,
  unless its source is Phased too; a second grant while it stands carries it through the round
  after only from itself or from a Phased ally. A Phased foe reaches it as it reaches any
  machine: picks it, hits it, purges it, and its blow at every machine lands on it. What it
  carries is its own and acts on it in full: its Ablate takes its points, its Scorched and
  Sapped act, its Regenerating pays, and every clock runs. Its own heat burns it as ever, and
  a bite of its own entry lands: a hull cost (Volatile), a passive's hull price on a spend, a
  corrupted entry's. It spends its die on any foe, Phased or not, on itself, or on a Phased
  ally, and it may reboot. Its Lure turns the pick of a foe that can reach it and no other.
  A status is its carrier's whoever laid it, so what was on its way lands: granted as the
  round ends, it is not Phased yet while the foes act, so a swallow aimed at it is taken and
  closes on it as the round ends, though no foe that is not Phased starts one on a machine
  Phased already. A hold on the field (Essence Flare) holds nothing on a unit its holder
  cannot reach. Under the trial that grants it at once, the foes that can no longer reach it
  pick again as it fades, a swallower as any other: its swallow is taken on the machine its
  pick moves to, or on none where that is the last machine in the fight. A Phased foe keeps its pick.
  On a foe (the Spectre's and the Wraith's, a step after their Hex Bolt, or a move of a foe's
  own): the wait is laid as the move lands and the foe fades as that round ends, if it still
  stands, so the round its move is announced is the window. Through the next round only a
  Phased machine reaches it: no other machine's die is dropped on it, and nothing such a
  machine aims elsewhere reaches it, an area, a bounce, a Chain's arc, a needle's bolt (the
  Echidna's, which fires it, whatever foe it fires in), a lay on the foe in front (which
  passes to the next foe it reaches), a needle struck back, or the blast of a Mine or the
  burst of a web on a foe that is not Phased. What it carries is its own and acts on it in
  full: a Mine or a web on it, whose blast and burst reach what the foe itself reaches, and
  the drill's mark with its blow. It
  acts all the same, on every machine, Phased or not, and it is back as that round ends. Its
  own side reaches it no more than ours reaches a Phased machine: a rally's Empowered or a
  mend passes it by unless its source is Phased. Two guards: the last foe standing does not
  fade, so a fight has a foe to end on, and a foe Phased already gains no wait, so none is out
  two rounds running, and its intent wears Phased's mark only on a round the fade would land.
- **The Enforcer** (the White Rhino's Drone, its passive, the Askari Enforcement Drone): as each
  round starts, once every Sprite has announced its move and its pick, it attaches to the Sprite
  whose move this round deals the most in all: its blow as its intent shows it, times its strikes,
  times the Frames it lands on for a blow at every Frame, read without this machine's own Enforced
  (so it never leaves a Sprite for what its own Enforced takes off it). It passes by a Sprite
  carrying Ward (the log says so) and one its machine cannot reach (Phased's rule); a Sprite that is
  stunned, or whose move lands no blow, intends none. On a tie with the Sprite it is on it stays,
  and on any other tie it takes the first in the strike order; with no Sprite intending damage it
  stays where it is. The Sprite it is on carries Enforced (below), one a machine, until it moves on,
  its Sprite falls (it docks until the next round starts) or its machine is wrecked (it leaves with
  the wreck). Its machine Swallowed, it stays on its Sprite and moves nowhere until its machine is
  back, an Enforced on a clock (Peacekeeper's second step) running out on its stacks meanwhile. Its
  machine's weapons and debuffs gain a Resolve: each Sprite the use hit that carries
  Enforced, any machine's, and stands is Lured, as the Lure keyword lands (a Sprite that stepped up
  this round, a move with no pick and a Sprite that cannot target the machine turn nothing), the
  use's own Lure counting once. The Magnetic Inversion Field, its Integrated piece, is a debuff
  (Indirect, Lure, Sap 2, Cooldown 1, Heat 3) whose Resolve gives its target Suppressed where the
  target carries Enforced, after its hits and riders, as any Suppress lands (an immunity, a Ward and
  a Numbed stack each stop it), so a stun that lands spends the field's Sapped with the turn it
  costs. Its machine's Peacekeeper steps keep other Sprites' Buffs off its Enforced Sprite and give
  its Enforced 2 stacks that run down, and its Warden steps Armour it for each Sprite turned onto it
  and make a use that Lures one Rapid (Branches, above). On the screen the drone flies from its machine's bay to its Sprite and
  rings it, and sparks across as a Suppress it brings lands; the field's shot is a beam of light from
  the machine's prongs, an arm from each joining ahead of it and one beam on to the Sprite, a ring
  round the Sprite as it arrives, held a beat and let go. Its chip says where the drone is: docked,
  its machine wears it as an Ability by its passive's name ("Askari Enforcement Drone: Docked."); out,
  its Sprite wears Enforced and its machine none; under Peacekeeper II the chip counts its stacks,
  at one too, on a Sprite its Enforcer has left as well, and its tip says what the steps give it.
  The passive itself wears no chip: a chassis's passive is its codex's.
- **Enforced** (an Ability, the Enforcer's): every blow of its Sprite deals 2 less, read with its
  other additions; one a machine, so a Sprite two Enforcers are on carries two. As an Ability no Ward
  turns it, no Cleanse lifts it and no Paradox counts it. It goes when its Enforcer leaves, but
  under Peacekeeper II (Branches, above) its stacks are its clock, never its strength, and it goes
  as they run out.
- **Swallowed** (debuff, from a foe's swallow): the swallow lands as the round it is taken
  in ends, after that round's count, the machine in the fight and hittable until then (its
  chip the wait, the count to come); then Swallowed at the swallow's rounds, a stack going as
  each round ends: out of the fight (it
  cannot act, take damage or be targeted, a foe's intent on it re-picks, and a blow or a special
  at every machine passes it by), its die standing down as each round opens, until its stacks
  run out, its swallower falls, or its
  swallower has lost a quarter of its maximum HP since the swallow (its chip counting the damage
  still to deal, never more than the swallower has left, and a notch on its HP bar where it
  lets go; a second machine taken while it holds
  one joins that count, and the quarter lets both go); either lets it go at once, and in the
  player's turn it acts that round, its die rolling as it is let go. The swallower loses nothing else. Nothing cleanses it.
  Out of play, so everything it carries waits where a Phased machine's ticks: no stack fades,
  halves or pays (its Ablate, Scorched, Sapped, Empowered, Brittle and Regenerating stand as
  they were), nothing of its own cools, regenerates or fires, a buff of its own holds nothing
  on the field (Essence Flare), it neither burns nor overheats,
  and no timed status on it runs out: each, a dark entry's rounds among them, moves a round
  later for every round's end it sits out, so the rounds it sat out never came for it. Only the
  swallow's own rounds run. Let go as they run out or sooner, it goes on from where it stood; a
  kill of its own in the round it was taken is read as the round it is let go in ends.
  Two things are no clock and reach it all the same: an event of its fight (a foe felled banks
  an Ammit's Essence), and a reboot it had begun, which recovers as the next round opens.
- **Power** (store, the Giant Sloth's): its Cold Fusion Accumulator gains a Power each time its own die
  rolls (the round's roll, a reroll it takes part in, a Rapid or Instant roll, an ally's piece that
  rolls it) and two each time it gains a buff, whatever lays it (an ally's equipment, a grant over the
  squad, its own buff on itself, a module's or a passive's grant), once a grant whatever its stacks;
  every five Power is a Charge, two Charges at most, the rest lost. It starts each fight empty and
  never decays. It shows as a meter under the heat, a notch a Charge. Its Palladium Hammers go out as the
  form of the Charges it holds, unasked: at none the Neutron Flash, a Penetrate shot; at one the
  Tritium Slug, Disrupt and Sap; at two the Gamma Burst, the lights. Every use spends every Charge
  it holds, the Power toward the next kept, and the die shows the form that will go out, by its
  name, glowing while a Charge is held.
- **Muster** (store, the Swallowtail's): its charges. Every die that rolls fills
  it a sliver, thirty rolls a charge, a kill by its own guns five rolls' worth, up to three
  charges; it starts each fight empty and never decays. It shows as a smooth bar under the
  heat, a segment a charge. Each of its locked
  pieces has a plain form and a charged one that spends a muster. With a charge up, a locked
  piece goes out charged, unasked, and its die shows the charged form, glowing;
  when the charged form has nowhere to land (Phased once any ally has acted, the act again
  with no ally spent), the plain form goes out and the charge waits. The
  Mooring Screens shield every ally but the carrier (Every Other Frame), or queue Phased on every ally, only
  while none has acted this round, so it is never a selective protection;
  the Spotting Flare lays Exposed on a foe, or Exposed and Suppressed; the Sutler's Hoist cools an ally
  2 and then shields it, or fills its shield, cools it to nothing and cleanses it; the Reveille
  Horn gives the team a reroll, or rolls a spent ally's die again, never onto the entry it
  spent, so it acts again.
- **A granted reroll** is no buff and no chip: a piece that grants one (the Reveille Horn, the
  Immelmann Booster) gives it to the team at once, past the round's two and with none left
  alike, and unspent it goes as the round's own do. While the die in hand would grant one the
  REROLL button pulses, lit even when it cannot be pressed, and its badge shows the count and
  the gain ("×1+1").
- **A drained reroll** is no status and no keyword: the move that takes one says so in its own
  text, and the REROLL button wears it. While a drain is announced the button says what the
  next round stands to lose under its count ("NEXT -1": the drains still coming, summed, never
  more than a round gives) and rings close in on its edge, since the loss can still be stopped;
  a drain that will not land (its foe destroyed or Suppressed, its move changed) leaves the
  note. As each lands in the enemy's turn the button flashes, and the rings stop with the
  last. The round a drain shortened wears what it took ("DRAINED -1") for as long as it lasts.
  A drain is a move's alone: no fall takes a reroll.
- **Charged** (buff): while it lasts the machine's weapons fire with Shocked, shown on the die
  and landing as the keyword does, after the blows; a weapon fired spends a stack (a Rapid's
  or an Instant's second fire is a second fire, a salvo one; equipment carries it not and spends
  nothing); a Mine the fire leaves carries Shocked.
- **Supercooled** (buff): the same with Cryo 1, a stack a strike on each foe hit, one more
  than its own on a gun that carries Cryo, laid after the hits.
- **Primed** (buff, on either side): the third primer, the same with Ablate 1, a stack of
  Ablate a strike on each foe hit, one more than its own on a gun that carries Ablate. The
  three wait for a weapon, across rounds: no clock runs them down. A foe's, from a stoker's
  priming, its value in stacks: each blow of a move that strikes leaves Ablate 1 on the
  machine it hits, and that move spends a stack; a special, or a move lost to a stun, spends
  none; stokings add their stacks; and a machine's Ward turns its Ablate away as it does an
  ablate.
- **Maximum Overdrive** (buff, the Puffin's Afterburner): the next weapon the machine uses lays
  every stack as Ablate on its target, once whatever its hits, at the use's Resolve with its other
  riders, and takes every stack; a Sprite its area reaches takes none, a kill wastes it, equipment
  and a debuff leave them standing; carried between turns until a weapon takes it.
- **Ricochet** (buff, the Skua's): after a weapon fires, it hits its target again for 1, once a
  stack, once all its own strikes are done. Each is the machine's hit, never the weapon's: its
  number 1 in place of the entry's, the firer's modifiers on it (Empowered adds, and the zap),
  the foe's Brittle, then the foe's own armour and Barrier, so a point of plate stops every one
  and an Exposed foe's plate stops none. It is aimed at the target, so Shocked still standing
  doubles it. Nothing of the weapon rides it: no rider, no passive's lay, no area, no spill and
  nothing into a Mine, none of the entry's own damage rules (its finish, what it reads off the
  foe), and none of its Ignores Armour or Barrier. Chain's ping is the weapon's own, and a weapon
  over every foe has no target for one to hit. The stacks are read as the spend begins, so one
  the spend earns strikes nothing of it. Equipment strikes nothing again. Whenever the
  machine's hull is damaged (a blow, a bite or an overheat) half its stacks go, rounded down, so
  a lone stack is lost; a blow its shield takes whole costs none. It lasts the fight, with no
  cap, and a Purge takes it as any buff. The die shows the strikes its weapon will get in its
  passive box ("+3").
- **Regenerating** (buff, on either side): a point a stack as its carrier's turn ends, after
  its Ablate, then a stack fades, so Regenerating 3 gives 3, 2 and 1, the first as the turn
  it was gained in ends; a second grant adds its stacks. A foe's, from its own special, its
  value in stacks: HP as each of its turns ends, after its Ablate and Vitriol have ticked (a
  suppressed foe's included), so a foe its tick kills regrows nothing. A machine's (the Buzzard's
  Sustain lays it as foes fall): shield at END TURN, before the foes strike, up to its maximum; a broken
  shield takes none and the stack fades all the same. A buff, so an enemy's purge takes it, a
  stack a point of the purge.
- **Coolant** (buff, a machine's): Regenerating's twin in heat. A point of heat a stack as its
  machine's turn ends, after its Ablate and its Regenerating and before the burn reads the gauge,
  then a stack fades, so Coolant 2 takes 2 and then 1; a second grant adds its stacks. A sealed
  machine's stops, as its cooling does, the stack fading all the same; a raging machine it takes
  to no heat reboots (Rage). The heat forecast counts it. A buff, so an enemy's purge takes it.
  The commander's Cold Front lays it (The commander's powers).
- **Barrier** (buff): the next blow a foe lands on this machine deals no damage; its riders
  land, and a blow of nothing leaves it standing. One at a time and one
  stack whoever grants it (a passive that deepens the stacks its machine applies leaves it at
  one, and a Purge of one takes it whole); until its next turn starts. No piece grants it to every
  ally at once, and every component that grants one carries a cooldown of 1, so it sits out the
  round after its spend: the Halo Projector and the Blast Door, self or ally. The Macaque's Beam
  Buckler, an offhand and no component, grants one by its turn in the cycle.
  A foe's, from its own special: the next blow that would deal it damage deals none (a weapon's,
  a Mine's blast, a drill's tick), the blow's riders landing and Shocked it carried spent;
  equipment and a blow of nothing pop nothing; until it pops or its next turn starts.
- **Ward** (buff): no rider a foe lays lands on this machine this round, from a blow or from a
  move of its own (ablate, scorch, jam, corrupt, purge); a blow's damage lands. Until its next turn starts. The Decoherence
  Veil grants it, self or ally. A foe's, from a special that wards every foe on the field: no debuff
  the team lays lands on it, a stun and a Mine among them, but from a piece that ignores Ward, nor
  does a Purge, so a turned mark feeds no Paradox; the damage
  lands; until its next turn starts. On either side a Ward turns the whole thing
  and stands.
- **Rage** (Ability, the Nemesis's): its Crucible Capacitor heats it 1 for each foe's blow that
  lands on it, whatever the blow dealt, one its shield, its armour or its own Barrier takes whole
  included, and one from a striker already down, and 1 for each debuff move that lands on it (on
  struck, below); a tick, a bite and a burn are no blow. Its
  branches heat it for more (Branches, above). A turn it opens at its heat maximum or past it, it
  gains Rage, before its die rolls. Gaining it cleanses it, once (what a Cleanse lifts), and while
  it rages it is immune to every Debuff, none landing on it, a foe's riders and its moves that lay
  one turned away with a line in the log, a swallow among them; a purge and a take lay none, and
  land as on any machine; its die rolls
  among its Knuckles of Fury alone, no reroll moving it, and they gain Instant during Rage, a rule
  of their own, so it swings again, each swing cooling it 3. When its heat reaches nothing, by its swings, a cooling it is
  granted or an ally's pull, its Rage ends and it reboots at once, whatever it has spent, and
  acts no more that turn. Ending the turn leaves it raging, its die still the fists, and what
  stands past its maximum burns as any machine's. It never reboots by choice while it rages, nor
  at its heat maximum or past it. No Purge touches it. Out of the Rage the Knuckles are one entry
  of its die, a plain swing that cools it 3.
- **Ore** (store, the Honey Badger's hopper): its Ore Hopper puts one Ore in for each foe a spend
  of its weapons damages, after the blow, up to its most (three, and every raise a step grants
  added to it); a weapon that empties the hopper puts none in, and a Mine's blast fills none. It
  lasts the skirmish, never decays, nothing cleanses it, and it shows as a row under the heat, in
  the heat bar's shape, a cell an Ore. What the Ore is worth is armour, the **Ore** chip, an
  Ability: a point once it holds three (a step adds a point for each Ore past three), set the
  moment the Ore moves, so it lands with the Ore that earns it and goes as the hopper empties;
  no Purge touches it.
- **Sealed** (Ability, the Polar Bear's form): equipment it spends on itself (a buff dropped on
  itself) seals it. Sealed's numbers are the status's own, whatever passive lets a machine seal:
  armour +3, any cooling it is granted stopped (a chassis has none of its own), 3 heat more at
  the end of each turn before the burn. While it is Sealed, its Lockdown gives its Cryo
  Flinger Spread (one foe open, its rank's three sealed);
  a weapon it fires opens it, and so does a reboot: the shell and its armour go as the die
  drops, so the seal's clock adds nothing that turn and it stands bare and open through the
  enemy's. Equipment on an ally and a debuff (the Flinger's lure) leave the
  form as it is, so the sealed shell lures and stays shut; an ally's buff on it seals nothing.
  An overheat leaves it sealed. One seal, however often it seals.
  Its Lockdown also lands its weapons 1 harder on a foe carrying Cryo, open or sealed, read as
  each strike lands: the strike that meets the stacks takes the 1 and its hit spends them, so a
  later strike of the same spend lands plain.
- **Ablate** (debuff, from a foe's ablate; a foe's Ablate below is the same rule on the
  other body): a point a stack as its turn ends, at END TURN, before the burn, off the
  shield first and then off the hull past armour, then a stack fades. A tick is no blow: a
  Barrier neither stops it nor is spent on it, and nothing that reads a blow fires; a shield
  it takes to nothing is broken, and what it takes from the hull is hull damage for every
  passive that reads it. The player has the turn to cleanse what the foes laid. Cleansable.
- **Scorched** (debuff, from a foe's scorch): every weapon and equipment the machine aims at a
  foe runs 1 hotter a stack, until its turn ends, when every stack goes, so it never piles up.
  Cleansable.
- **Jammed** (debuff, a foe's jam): the entry comes up blank until the machine reboots, the
  reboot's drop lighting it, or a Cleanse lifts it; no clock ends it, and its veil carries the
  reboot's mark in place of a count. A cooldown is no debuff and no chip: the spend's own price,
  its clock on the entry's foot (Costs, above).
- **Knell** and **Omen** (debuffs, the Reaper's and the Augur's dooms): a foe's move lays 2 on a
  machine; a stack goes as its turn ends, and the last strikes it as that turn ends, before the
  foes' turn, a hit of the doom's own number through its Barrier, shield and armour, shown with the
  turn's end. Its caster's fall leaves it standing; a Cleanse lifts it; a Ward turns it away as it
  is laid.
- **Corrupted** (debuff): each spend of the entry bites its owner 3 a stack, shield first,
  no armour off it; it lasts until the machine reboots, the reboot's drop healing every
  corrupted entry as it lights a jam, or a Cleanse lifts it. The machine wears one Corrupted chip,
  every entry's stacks together; the die's double-tap marks each entry's own.
- **Brittle** (debuff, from a foe's Brittle rider: the World Eater's pin; a foe's Brittle below
  is the same rule on the other body): every blow the machine takes deals a point more a
  stack, the shield taking the extra first as it takes any blow, and the stacks halve as its
  turn starts, rounded down. So it stands whole for the foes still to strike that turn
  and half for the next, and a Brittle 1 is gone by then. A Ward turns the rider away.
  Cleansable.
- **Exposed** (debuff, from a foe's Exposed keyword; a foe's Exposed below is the armour rule on the
  other body): Exposed 2, a stack going as each of its turns starts, so, laid in the foes'
  turn, it stands through the round after; its armour counts for nothing, its own, any
  Armoured and what a kit grants. Armour it gains meanwhile is gained and
  does nothing until the mark ends; its shield, and a reduction that is no armour, are
  untouched. As that round opens every foe's targeted move turns on it, whatever the move's
  word, in the order they strike, until the blows already drawn would wreck it; from there the
  rest pick as they would. A move at every machine or at none is unmoved, and a Phased machine draws the moves of the foes that
  reach it, the Phased ones, and no others. Everything after is as ever: a Lure pulls a blow off it, and a foe that picks
  again mid-round takes the next machine in line. Renewed to its count, never added. Cleansable: a
  Cleanse gives the armour back and leaves the intents where they turned.
- **A foe's purge** is Purge N, the rule ours runs: N stacks off every buff the machine carries,
  for good, whatever granted it (a stack is a stack); its Abilities and its stores stay (the
  Ammit's Essence among them, never the Empowered it grants); a Ward turns it away.

On a foe:
- **Ablate** (debuff): 1 damage a stack as its turn ends, past armour, then a
  stack fades, so a burning foe strikes before it burns, and one its Ablate fells has
  acted. It never stops healing.
- **Suppressed** (debuff): it loses its next action: this round's, or the next round's when
  it has already acted this turn. It never stacks and never carries: a second suppress on a
  foe already suppressed, a Paradox's included, does nothing. As the turn it lost ends it gains
  its stun resist in Numbed.
- **Shocked** (debuff): when a weapon's strike aimed at it lands, the blow deals double and the
  shock is spent. A strike is aimed at the player's pick alone, and a weapon over every foe aims at
  none. A blow that
  only reaches it (an area's, one over every foe, a spill, a Mine's blast) neither doubles nor
  spends it, nor does Chain's ping, and equipment leaves it standing; it never stacks.
  It conducts Chain.
- **Sonic Needle** (debuff, the Echidna's): a stack for each use of the Echidna's weapons and
  equipment that reaches the foe, one however many strikes the use has, an area's neighbours
  included and Chain's ping never, and a stack for every blow the foe lands on the Echidna,
  whatever the blow dealt; a blow that wrecks it lays none. It conducts Chain. The stacks land one at a time, and the one that brings the foe
  to 3 fires the bolt before the next lands: the Echidna fires Chain 2, aimed at nothing, so every
  foe on the field that conducts loses 2 HP, that foe included while it stands, as Chain's ping
  does (no rider and no needle, Shocked neither doubled nor spent, no armour, Brittle or Barrier
  reading it); then every stack on that foe is consumed. A Guarded foe loses none of it, and, the bolt
  being the Echidna's, a Phased one only where the Echidna is Phased too. A foe the
  strike fells takes its riders as any does, and its bolt fires on the others all the same; a
  foe whose own blow brings its bolt and fells it strikes no more that turn. A foe's cleanse
  takes the needles, a Ward turns them away, and they last until a bolt spends them. With no
  Echidna in the fight they land as any status and fire nothing.
- **Exposed** (debuff): it stands in Direct reach of every machine as if its
  column's front were empty, and its armour counts for nothing, its own and any Armoured.
  Exposed 2, a stack going as each of its turns starts, so, laid in the player's turn, it
  stands through the player's next; renewed to its count, never added.
- **Mine** (debuff, the Lammergeier's): its damage, the spends that fed it added, and their
  keywords, one Mine a foe; when the foe falls it blows on every foe round its slot (A Mine,
  under A blow). It lasts the skirmish, until its foe falls, a foe's cleanse takes it or the Syrinx
  Drone detonates it.
- **Paradox** (debuff, while the Baboon fights): the Baboon lays it, its Pocket Paradox the
  source, a stack each time the foe gains a debuff other than Paradox or Suppressed, however many
  stacks it gains: a source's landing of a debuff is one, and a use's riders land together at its
  Resolve, so a use gives one for each debuff it gains the foe however many hits brought it, a hit
  carrying two debuffs two; a Ward turning the lay gives none, and a mark it carries already, which
  it gains nothing of, gives none (Shocked again, a timer renewed); a buff none. No Suppressed feeds it, the Suppressed keyword's, a web's, a golden rage's break and the
  one a Paradox causes alike. At Paradox's own count, five or more, every
  stack is consumed and it is Suppressed
  (a stun like any other: a Numbed foe strips a stack instead, a Warded one turns it, and a foe
  already suppressed gains nothing), the stacks spent either way. It never decays.
- **Vitriol** (debuff): as its turn ends it loses 10% of its current HP a stack, past armour,
  after Ablate on what it leaves, the whole share rounded down and never the last hit point,
  then a stack fades; it never finishes a foe. The funnel-web's Ambush lays it, a stack per
  weapon hit, as its text says; a web or a lure lays none.
- **The Web Bomb** (debuff, the mark its piece leaves): as the round ends the web bursts: it is
  Suppressed, losing its next turn,
  and so is the foe beside it in its rank, its right-hand neighbour, or with none standing
  there its left-hand one. Every foe acts in the round the web is laid, so it stops nothing
  already announced: it is a double stun a round ahead. Each stun is like any other, each for
  itself. Every foe's turn has ended by the burst, so it meets the Numbed the foe ends the
  round with: a stack on it strips and nothing is stunned, and a foe the team stunned this
  round has just gained its Numbed, so the web strips a stack of that. A foe already
  Suppressed for its next turn gains nothing; a Ward turns the stun away; the web feeds the
  Paradox as it lands, and the burst, a Suppressed, feeds none. A foe felled before the round ends takes its web
  with it, and a foe's cleanse may lift it first. Its chip points at the neighbour the burst
  catches.
- **Cryo** (debuff): a weapon's hit on it spends every stack and cools the hitter 1 a stack;
  equipment spends none. It never fades on its own.
- **Brittle** (debuff): every blow of a weapon it takes deals a point more a stack, before its
  multiplies and its armour (a Shocked foe takes a strike aimed at it plus Brittle, doubled); a
  debuff's blow stays nothing. The stacks halve as its turn starts, rounded down: once the
  player's turn is over, so what a Mine's blast lays in the enemy's turn stands whole for the next.
- **Sapped** (debuff, on either side): its attacks deal 1 less a stack, an add before the
  multiplies, never below nothing: a foe's blow, its intent showing it, or a machine's weapon.
  Every stack goes after its next turn: a foe's at the end of its next action, a machine's at the
  end of the player's turn. A foe's Ward turns it away; a Cleanse clears it from a machine.
- **Aftershock** (debuff, the Giant Sloth's lights'): every hit a weapon lands on its foe brings
  another, 2 a stack, after the weapon's: a hit no use makes, meeting the foe's Brittle, a Barrier and
  its armour and never Targeted, so it sets off no Aftershock, Shock or Cryo of its own. A Barrier
  that eats the weapon's hit leaves the Aftershock to land; a Ricochet's hit is the Frame's and brings
  none, and equipment brings none. Every stack goes as its next turn ends. A foe's Ward turns it away.
- **Volatile Gas** (debuff, the Cottonmouth's): as the round ends, after everything else the
  round's end does, each stack turns into one stack of another debuff the team lays, drawn at
  random among those the foe may take now, each as likely, a stack drawing once the one before
  has landed: Ablate, Brittle, Cryo, Sapped, Shocked, Exposed, Suppressed or Vitriol; Pinned on a
  foe carrying Brittle and Seared on one carrying Ablate; a Sonic Needle while the Echidna fights
  and reaches the foe (a stack of its, the bolt at its count); a Paradox while a machine with the
  Paradox meter does (a stack of its meter). Never one the foe carries that does not stack
  (Shocked, Exposed, a pin; Suppressed on a foe already to lose its next turn), nor one it is
  immune to; a stack with nothing left to draw is lost. What it becomes lands as the team's mark
  does: a Ward turns it away, Suppressed costs the foe its next turn (a Numbed foe strips a stack
  instead), and each but a Suppressed counts as a debuff gained for the Paradox, as the gas itself does. It never
  decays of itself; a foe's cleanse takes it and a Ward turns it away. The round's preview shows
  it as it stands, drawing nothing.
- **Caustic Coating** (buff, the Cottonmouth's Stalker): every hit of its weapons, an area's
  included, takes a point of armour a stack off the foe's before it counts; a hit that leaves the
  foe no armour, an unarmoured foe's at one stack, deals 2 more, an add before the foe's own reads.
  It lasts the skirmish; a Purge takes stacks as from any buff.
- **Juggernaut** (Ability, the Wild Boar's): held while it has a Barrier or Armoured, never laid;
  its weapons ignore armour, every hit of them. No Purge touches it, but a Purge that takes the
  Barrier or the Armoured ends it. It is gained as a use lays a Barrier or Armoured on it while it
  had neither, the Boar's Plow or an ally's piece, and what gaining it sets off lands at that use's
  Resolve (Unstoppable I's cleanse); one carried through its turn's start was never lost.
- **Aile Boost**, **Aile Blitz**, **Aile Assault** (buffs, the Macaque's Aile Booster and its
  branches'): one at a time, carried between turns until the next weapon its machine fires, which
  reaches as Indirect for every strike of its spend and lifts it, equipment reaching as its own and
  leaving it standing. Aile Blitz's weapon ignores armour too.
- **Buckler Up** (buff, the Macaque's Beam Buckler): through the round it is gained, each foe's
  blow on its machine gains it a stack of Parry for every 2 damage kept off that blow, by whatever
  prevents it, rounded down a blow: what a lower damage received keeps off (Hardened Light), the
  whole blow a Barrier negates, what armour takes off what passes the shield; never what the
  shield soaks. It goes as its machine's next turn starts.
- **Parry** (buff, from Buckler Up): every hit of the next weapon its machine fires deals a point
  more a stack, its area's hits too. That weapon lifts it, equipment leaving it, and it goes as
  its machine's turn ends if no weapon fires. The die shows it in the weapon's passive box, never
  in its number.
- **Empowered** (buff, Rally): lands on every foe on the field the moment the rally does, its
  rallier too, the rally's value in stacks, and every blow the foe lands hits a point harder a stack, each
  strike of its move, as a machine's weapon does. It halves as its own turn ends, its action done, rounded down,
  as a machine's does at the player's, and skips the halving while a machine carries Essence Flare, as a machine's
  does: no move spends it, and a special or Suppressed takes none of it. A foe acting after the
  rallier hits harder this turn and carries half on; one that has acted has had this turn's
  halving, so its next blow has the whole rally; the rallier's own share halves at once, its
  turn ending on the rally. A rally says 2 at the least (below); each rally's grant adds. An intent counts the rallies on their way to a blow this round, those of the ralliers acting
  before it, each from a rallier alive and not Suppressed, so it
  drops the moment the rallier is killed, Suppressed or Disrupted; an intent shows what it would
  deal now, at the fight as it stands, never a halving to come. The foe wears the coming Empowered as the gauges' forecast lays it, a preview chip on a dashed
  edge joined to any Empowered it wears, its opacity pulsing on the gauges' clock until it lands, its readout naming the ralliers whose rally lifts its blow.
- **Enraged** (buff, a rage: the Goblin Nob's, its own from the fight's start): while the foe
  stands, every piece of equipment the team uses, a buff or a debuff, lays its rage in stacks on it,
  before the entry acts, and each stack is a point on every blow it lands for the rest of the
  fight, each strike of a move; a weapon, a vent, a shield or a blank feeds nothing, and no move spends it.
  Its chip climbs with the stacks, so the number an intent shows is the number that lands. A
  Purge lowers the stacks by its number and the rage goes on: the rage is the Nob's Ability,
  its chip the rule (Enrage), and what it has gathered a buff.
- **Golden** (Ability, a golden rage: the Thunder Ape's): a timer, at the rounds its move says,
  laid as the turn it went gold ends, after that turn's ticks, a stack going as each of its turns
  ends; while it stands its blows hit 2 harder, each strike of a move, and it wears a point of
  armour, its numbers its own whatever move laid it. A quarter of its HP lost since it went gold
  lays Suppressed on it, once a rage: Suppressed like any, so a Numbed stack soaks it and the gold runs
  on, and one that lands leaves Numbed as any stun does. Suppressed, once it lands, ends it, from the
  break or any other; no Purge strips it, an Ability. Its chip counts the rounds left and the
  damage that lays Suppressed on it, and its HP bar wears a notch there. It goes gold only while calm (the `calm`
  condition: not gold), so one rage at a time.
- **Appropriated** (an Ability, a take's: Gilgamesh's): the number of the entry he holds, which
  his borrowed swing lands in place of his attack and spends. One piece at a time, what he
  takes next replacing it; no Purge reaches it.
- **Undying** (buff, Reraise, on itself or from an ally's): after it falls it gets
  back up once, whole, in its own slot, unless it self-destructed: once the spend that felled
  it is done, or at once to a tick; its round is over, as a split's half's is, and it comes back
  with no Mine. A Purge on the hit that fells it strips it first.
- **Aloft** (buff, a climbing foe's: the Rocs' Stoop, the Lancer's Jump; a working name): the foe
  is out of the team's reach. No die may be dropped on it, as a spend's target or a Swap's
  second, and nothing a spend lands with no aim reaches it either: a neighbour's Spread, a blow
  or a mark at every foe, Chain's ping, a Mine's blast beside it, a web's catch or a spill from
  the foe in front. What it carries is its own, which is what parts it from Phased:
  its Ablate and Vitriol tick and damage it, a web on it bursts on it and a Mine on it blows on
  it. It begins as the move climbs, in the Sprites' turn of the round it was announced, and ends
  after the move hits the next turn (After Hit). Nothing breaks off the climb once it is up; a
  stun it carries up, a web's, holds the move a round, and the climb with it. The foe is drawn as
  what no die reaches is, faint under a dashed edge, higher over its shadow.
- **Numbed** (buff): the rounds until one stun lands. A stun on a Numbed foe strips a stack and
  lands nothing, so a foe with Numbed N takes N+1 stuns in a round. As a stunned foe recovers it
  gains its stun resist in stacks (content's `resist`; by its kind when content says none: 1, a
  massive foe 2, an elite, a hero or a boss 3), as the turn it lost ends;
  a stack goes as each of its turns ends after that. A Purge lowers it like any buff;
  nothing deepens, spreads or cleanses it, and a fresh foe is stunned by one.

"A foe carrying a status" (the Susceptibility Tensor) means any debuff the team put on it, a stun
and a Mine among them.

### Shields, armour, hull
- A shield absorbs a blow up to its number and loses what it absorbed; the excess reaches
  the hull. No blow of a foe's passes a shield or armour.
- A machine's armour comes off every blow that reaches its hull, flat, what passes a shield
  included; a blow at or under the armour is nothing; a shield takes no armour
  off. A foe's armour comes off every blow on it the same way, never off Ablate, Vitriol or a
  weapon that ignores armour. Base armour is set by role (a tank 2, a heavy worker 1, the rest 0; the
  Polar Bear, a tank in its sealed form, 1 open and 4 sealed), and
  Armoured adds to it (a brace: a buff) until its
  side's next turn begins, the Polar Bear's seal until a weapon opens it.
  Damage-taken effects apply before armour.
- The shield is the fight's, as the heat is: full as every fight opens, and nothing returns on
  the map. In a fight nothing mends it by itself: a reboot brings it back whole (The reboot,
  below), and a component, a module or a passive adds to one that still stands. A shield at
  nothing is Broken, and takes none until its machine reboots, whatever took it there: a blow,
  the overheat, or its own spend (the Buzzard's zap paying its last point, its cannon firing it
  whole). Hull
  is the battle's and never heals in it.

### Heat
- A weapon adds its heat when spent, once a spend, through the attacker's modifiers in the
  blow's order: adds, then multiplies (so a machine whose heat is doubled doubles Scorched's
  extra too). A spend is never refused for its heat. Heat may pass the maximum, and it stays
  there. The first time since its last reboot that a machine's heat passes its maximum is its
  overheat: its shield breaks at once, whatever heated it and whenever (its own spend, a pull or
  a pass, a hit's heat in the enemy's turn, its turn's start, a seal's heat as the turn ends),
  before anything answers the gain, and what an overheat sets off fires, once between reboots.
  Cooling after it saves the burn, never the shield. At the end of the turn, before the enemy
  acts, every point past the maximum burns a point of hull, and burns again every turn it stands
  (Overheated, a stack a point); a rule may halve the burn, rounded down (the Puffin's Heatsink),
  never the overheat's break. A Swallowed machine has its overheat the turn it is back. A
  machine may be lost on its own turn to it, as to a hull cost, a Corrupted entry's bite, its Ablate, a
  doom's strike or the last act of a foe it fells. Nothing cools by itself: a reboot
  takes the heat to nothing, and what cooling a machine is granted (a vent, a module, a
  passive) takes the stacks past the maximum first. Heat starts each fight at zero.
- The prices are a pace. A basic gun makes 3 to 5 heat, against a maximum
  of 12 or 14: a machine that fires every round stands at its limit in three rounds, and from
  there holds, burns, or gives a turn to a reboot. Equipment is the cool play: a buff makes
  none and a debuff device its one or two.
- The console speaks of heat on a spend, one line a spend: the overheat every time a spend
  heats a machine and leaves it over its maximum; the warning once, as a machine first stands at
  three quarters of its maximum or past, and not again until it has been seen back under (as a
  round opens, once a reboot or a granted cooling has taken it down, or after a spend), so a
  machine that stays hot is not warned twice.
- The burn is hull damage for every passive that reads hull damage, each turn it burns.

### The reboot
- Nothing regenerates and nothing cools by itself. A machine gets both gauges back by giving a
  turn: on the player's turn a machine that has spent nothing this turn may reboot, its die
  dragged onto REBOOT, the target in the middle of the bottom row. It is its whole turn: a
  machine that could act more than once, by Rapid, Instant or a grant, gives all of it up. A Rapid or
  Instant spend is a spend, so no machine reboots after one, with one exception: the
  Swift's Quick-turn Avionics Relay, which may reboot after one action whatever its die
  shows (above), the vent taking the heat of what it spent with the rest. A die showing nothing
  lit, every entry jammed or on cooldown, has spent nothing, so its machine may reboot.
- At once its shield goes to nothing and its heat with it, Overheated's stacks too, every entry
  a foe jammed lights and every Corrupted one heals, Hardened Light goes with the shield and a seal
  opens (each under Statuses), and it is
  free to overheat again; it is Rebooting through the enemy's turn. As the next round opens,
  before the roll and before the foes pick, its shield is whole and Broken is gone. Heat laid
  on it after the vent stays: one vent, as the shield drops. UNDO takes a reboot back like a
  spend.
- A machine whose reboot fires a piece first (the Whip Scorpion's Heliographic Death Ray, a
  Integrated component its die never rolls): while its die is held, REBOOT reads the piece's word (DEATH
  RAY), and its die dropped there brings the piece up in place of the entry it showed, nothing
  vented yet; while it is up REBOOT reads CANCEL, and a drop there again shows the entry it did.
  Held over REBOOT, the die shows what the drop brings up, the piece at the number its heat makes
  now, and over CANCEL the entry it goes back to.
  The die with the piece up rerolls nothing. Spent, the piece does its thing and its own rule
  (Resolve: Reboot immediately.) reboots the machine as above, the reboot its whole turn; a
  form of the piece reboots it where its own face prints the rule. A die with nothing the piece may land on (a field
  of Phased foes) cannot reboot that turn: it skips, or spends an entry that needs no foe. UNDO
  takes the shot and its reboot back, the piece up again. The round's roll stands in place of a
  piece left up.
- Besides that piece's, one rule reboots a machine: a Rage that reaches no heat (the Nemesis's,
  Rage under Statuses). Nothing else forces a reboot, and it clears nothing else: the machine's
  other statuses stand. It is no pass, no entry spent and no shield gain, so nothing that reads one
  fires on it.
- **Overheated** (debuff): the heat a machine carries past its maximum, a stack a point. It is
  heat like any other: every rule that reads heat counts it, and a maximum that rises takes
  stacks back onto the bar. No cleanse lifts it. Its burn and the one overheat between reboots
  are Heat's, above.
- **Broken** (debuff): a shield at nothing, whatever took it there: a foe's blow, the overheat,
  the machine's own reboot, or a shield spend or cost of its own. A Broken shield gains no
  shield by any method, a grant, a regen, a refill on a kill or a module's, until the reboot's
  recovery (a turn under, for a burrower), so a shield breaks once between reboots. No cleanse lifts it. A Barrier is a buff
  in front of shield and hull: it touches neither bar and lands on any machine, Broken or
  rebooting.
- A Swallowed machine cannot reboot: it has no turn to give. A Phased one may, and its reboot
  is the safe one, bare where nothing reaches it.
- **The burrow** (the Mole's passive, Burrow): it burrows in its reboot's place, its die dragged
  onto the same target, which reads BURROW while its die is in hand; the reboot's gate, a turn
  it has spent nothing, and its whole turn. Its shield is never emptied. What stands past its
  heat's maximum vents at once, as a reboot's does, so nothing burns at its END TURN and it is
  free to overheat again, and every entry a foe jammed lights and every Corrupted one heals. It banks no **Momentum** (a
  resource, up to 10, a store no Purge touches, a bar under its heat), and its drill comes home
  from the foe it is in, its Momentum left where it ended up. It is then **Burrowed** (an
  ability, so no Purge touches it): armour 1 from the burrow's own turn, its die rolling the
  Inertia Drill alone, which its die never rolls above ground; and each of its turns under opens,
  before anything cools, with Broken and Overheated cleared and the one overheat between reboots
  free again, 3 shield back on it (a blow taken under is mended as any missing shield is), 6 heat
  off it, every entry a foe jammed lit and every Corrupted one healed, and 5 Momentum, up to its 10:
  half of each final number,
  written flat. It stays under until it fires the Drill, and cannot burrow again while under.
- **The Inertia Drill** (its Integrated component, a weapon): 2 damage, Indirect, Rapid, ignoring
  armour, Ward and Barrier. Fired, it brings the Mole up, **Drill Out** (an ability) until its
  drill comes home, and Rapid rolls its die again among its own entries, so it acts again. Its
  Resolve lays **Applied Momentum** on its target (a mark the team lays that never stacks, so a
  foe's cleanse takes it; it passes a Ward). No Momentum is spent by the firing. As the foes'
  turn starts, before their side's opening, each foe carrying it gains Brittle 1 and Pinned,
  then takes a plain blow of 1 (its Brittle adds, its armour and a Barrier from its last turn
  take it, no Shocked is read, and a Phased foe takes it as any, the mark being a status it
  carries), then drains 5 of its Mole's
  Momentum; at none the mark goes and the drill comes home. Before the opening, so the Pinned it
  lays holds the Brittle the opening would halve: its Brittle climbs a point a turn. Every use
  that hits the drilled foe, an area's hit included (Chain's ping is no hit), gives its Mole a Momentum
  as it resolves, up to the cap; the drill's own use gives none. A foe that falls takes the mark
  with it, the drill idle in the ground until its Mole burrows. The drill works as its machine
  stood when it fired: a branch learned later changes the next drill.
- The Mole's directions, a tier two's single pick: the **Glacial Mole**, immune to Brittle, its
  drill laying **Frozen Momentum** in Applied Momentum's place (each of its foe's turns: Brittle 2,
  Cryo 1, Pinned and **Frozen**, then the blow of 1 and the drain); and the **Magma Mole**, immune
  to Ablate, its drill laying **Heated Momentum** (Brittle 1, Ablate 2, Pinned and Seared, and the
  drain, no blow). Frozen (a debuff): the next weapon hit that would spend its foe's Cryo cools
  the hitter as ever and leaves the Cryo, a Numbed spent in its place if it has one, and Frozen
  goes. A machine immune to a status takes none of it, whatever lays it.
- The fight bot burrows a burrower by the reboot's reads, but never while its drill still works
  in a standing foe unless it overheats; under, it drills on its first turn there, the foe its
  blows and its mark pay most on, and it leans its squad's uses onto a foe a drill is in.
- The fight bot reboots a machine past its maximum, unless a vent it shows takes it back
  under (which saves the burn, its shield broken all the same); one with a jam waiting, on a round no blow
  is coming or with a third of its die dark; one whose shield is broken when a blow is coming or its
  heat is half spent; one whose
  entry would pass its maximum, where it has heat to shed and this round's blows would take a
  point of its shield or less; one at a quarter of its shield or less with its heat half spent, when no
  blow is coming; and a die left idle, where there is something to get back and this round's blows
  would take a point of its shield or less. A
  machine whose reboot fires a piece first (the Whip Scorpion's) fires it at its best target
  wherever it would reboot, standing it down when it has nothing to fire at, and in place of its
  best spend when the piece's shot, its heat free, less what standing bare through the round
  costs over standing as it is, is worth more. It prices heat that takes a gauge past half where
  that doubles the hits on it, and reads the heat a machine whose reboot fires it holds (the Whip
  Scorpion's) as a share of its next shot, so it builds past half and holds there, fires the shot
  where it beats the heat it banks, and never reboots it for room; it reads a heat scale on every
  blow at the heat the machine holds and
  a cooling of its own as heat off. A machine that would rage (the Nemesis's) reads heat that
  opens its next turn at its maximum as the Rage's swings, at a share, never reboots to make room
  for its entry or for a shield short of broken, and swings a Rage down to its reboot. Other heat
  under the maximum it reads as free, never as fuel. A machine that may reboot after an
  action (the Swift's) spends first where a spend is worth making, its heat free before
  the vent, and reboots after it. It weighs a pull as the ally's cooling less what the heat costs
  on its own gauge, and a dump as the buff the heat it passes makes and that much off its own
  gauge, less what the heat costs on the ally's; a split over every other Frame, each Frame's share
  so, together. It reads a halved burn at its half, and Maximum Overdrive as the Ablate it will
  lay, at the weight it reads any Ablate at.
- **The Hardlight Generator** (the Storm Petrel's passive): every point of heat it gains, from
  any source (a spend of its own, a foe's Scorched, a passive's), stands up a point of shield as
  the gauge climbs, on a shield that stands and up to its maximum; a Broken shield gains none
  until the reboot, so its heat is its fuel and its clock at once, and the overheat it walks
  toward breaks the shield it built the moment its heat passes the maximum, the heat that takes it
  there standing up none. A shield cost is paid first as the entry is spent, and the
  heat stands shield back from what the cost leaves. It has no shield armour of its own: its
  lock, the Hardlight Pulse, a lure of heat 3, lays Hardened Light 1 on it, up to 3, so its
  taunt stands up its shield and hardens it, and heat is the one gate to both.
- **Ammo** (the Musk Ox's Desublimation Forge): its weapons spend ammo instead
  of heating it, 1 for every 2 heat a gun's own spend would make, rounded up, at least 1, the
  price printed on the die where the gun's heat would be; its debuffs, buffs and shields and
  Scorched's extra land on its heat bar as on any machine's. The
  magazine is a row of cells under the heat bar, a cell an ammo, never a status, so no Purge
  reaches it; it holds 10, opens each fight at 3 and gains 1 at the start of every round after
  the first; a vent it spends on itself adds 3, a shield 2, an entry both at once 3, once, the
  greater; a gun it cannot pay for cannot be
  spent (the die strikes its price through). Its Shrapnel Recuperator returns 1 for every foe its blows reach;
  its Unrestricted Expenditure needs 8 ammo, empties the magazine and lands its number on every
  foe (a stand-in until its own session), the magazine its price and no heat of its own (a
  Scorched machine's extra lands on its heat bar, as on any forged gun); its quick reload,
  Rapid, adds 2 for 3 heat, and the Forge counts it as no vent.
- A shield, a vent or a buff that prints heat (the quick reload) adds it to its spender as it
  is spent.
- Foes never add heat to a machine. One debuff taxes it: Scorched heats the weapons and
  equipment the machine aims at a foe in the turn that follows, so a hold, a buff or a cool
  weapon plays round it. Ablate is damage, never heat: a point a
  stack off the shield and then the hull (Statuses, above). A foe's ablate leaves Ablate
  and its scorch
  leaves Scorched, its number a blow; the Drake's Stoke sets one machine Ablate, any machine,
  as a move with no word picks, and
  the Magma Elemental's Eruption, the Black Mage's Fira and the Summoner's Pyroclasm scorch every
  machine.

### Foes
- A foe has HP (a foe's word; a machine has hull), a base attack, a rank it holds, a size,
  flat armour (a boss only where its kit is armour, the Cinder Tortoise's stepping by the tier; the promoted forms 2). Its damage
  never rolls.
- **Its move**: from the moves whose conditions hold, weighted by each move's own weight (attacks mostly 2, specials 1, the Bomb's Self-Destruct 3), never
  the same special twice running while anything else is open. The foes announce in the order
  they strike, each reading the moves already out: a reroll drain is no move a foe may announce
  once the drains already out take every reroll a round gives, so the field never announces more
  than two (a drain held by Suppressed or its foe destroyed counts nothing; a
  Disrupt reads the same, and finds such a foe nothing else to do). A move without a condition
  fires on its weight; the conditions read the foe's own side or what its move needs: below
  half, hurt, a foe behind it, another foe on the field, one
  of its own hurt, a machine carrying a buff, one of its own not readied, one of its own
  marked, one of its parts fallen (one growing back counts until it stands), not gold. A move marked once
  comes once a fight. A foe that strikes only when buffed (the goblins' Timid, an
  Ability on its chip) announces its blow alone while a buff stands on it or a move announced
  ahead of it this round will lay one on it (a wall beside it, a brace, a rally or a Ward on
  every foe), and anything but its blow while none does. No foe flees the field but a loot-runner whose prize goes with it (the
  one shape a flee may take; none is built, and no move flees). A move lands the round it is
  announced: none winds up where it can be hit, a turn taken off in reach being a round the
  player plays in safety. A blow may climb (the Rocs' Stoop, the Lancer's Jump): announced on the
  ground it draws no pick and lands nothing, and as its turn comes its foe gains Aloft (Aloft,
  above); the next round the move holds, its pick drawn then, and it hits and comes down. The
  round it is announced is the window: a kill, Suppressed or a Disrupt there takes the climb and
  the hit with it. A blow may come by a Countdown instead of the roll, where it is thematic and
  really lethal (the Obsidian Tyrant's Firestorm, the Balloon's Self-Destruct): a count on a chip,
  begun the first Round Start the move's condition holds with no count running, at the move's
  count; a stack goes each Round Start after while the foe acts as ever, and at 0 the move is its
  move that round. Used, the count is done, to begin again the next Round Start its condition
  holds. A stun or a Disrupt turns the round's move alone, so neither moves the count; at 0 a stun
  holds the counted move a round, and so does a Disrupt where it lands (it lands on no foe immune
  to it: An immunity, below, the Tyrant through Firestorm). A move may name a follow-up: once it lands, the
  move it names is its foe's next round's intent (the Matador's Red Capote, then Andalucia); a
  follow-up comes only that way, never by the roll, and Suppressed on the first move, or a
  Disrupt that turns it, means it never comes; once announced it cannot be Disrupted, only
  Suppressed, so the first move is the window. Nothing says a pair: no readout names what follows
  or what it follows, and no chip says it is committed, the pattern the player's to learn. A move
  may be locked behind an Approach (the Pilgrim's Chef's Knife): its foe opens the fight with that
  many stacks, a stack going at the Resolve of each move it makes, and at none the move unlocks
  and is the only move it makes after. A borrowed swing with nothing taken is no follow-up, and the
  roll decides. A swallow is never drawn while fewer than two machines stand
  in the fight, whatever its reach, nor while none stands in its reach, nor a merge while nothing of its kinds stands on the field, nor Exposed while
  another foe's is out this round or a machine stands Exposed: one machine at a time, and the
  whole field's fire every other round at the most.
- **Its target**, for a move aimed at one machine, drawn as the round opens and shown as its
  arrow: any machine, level, unless the move carries a word for whom it goes for. The words
  are the sturdiest and the flimsiest (the most and the least Shield and Hull together), the
  hottest (the most heat) and the most buffed (the most stacks of buffs). A tie is drawn level
  among the tied, so a field that is level picks anyone and no word falls back on another.
  The word is the move's: a foe has none of its own, and one may carry a seeking breath and a
  plain claw. The Red Dragon's Breath and the Black Mage's Fire and Flare go for the hottest
  and the Djinn's Unmake for the most buffed; no move carries the sturdiest or the flimsiest
  yet. A move at every machine or at nobody draws no pick: one at every machine (a blow at every
  machine, a scorch all) shows a line to each machine it reaches (The intent lines), one at nobody
  (a brace, a regrow, a rally) none, and one on one of its own draws its pick there (below). A
  machine that stands Exposed comes before every word (Exposed, above). The
  foes pick in the order they strike and never over-commit: a machine the blows already picked
  would wreck through its shield and armour is passed over while another stands (a blow at
  every machine counts on each; a special and a suppressed foe no cleanse frees count nothing). The
  pick is a commitment, smart as it is made and never after (Slice and Dice's model): during the
  player's turn it moves only by a Lure or a
  Disrupt (their rules, above). Every pick is drawn as its round opens, none carried from the last: a machine
  Phased as the round ended is out of the picks of every foe that is not Phased, and a Phased foe
  picks among every machine in the fight; a foe whose machine has fallen or is out of the fight when it acts
  strikes the next machine in line, left to right, that stands in the fight, whatever its move's word,
  so the player can tell the pick it
  will make, and the round preview shows it. The preview never moves a pick: a foe aimed at a machine the round will wreck stays
  aimed at it, and the preview shows where its blow lands after.
- **A pick among its own**: a heal, a cleanse or a revive an ally picks the foe it lands on as
  the round opens, by its own word (the most hurt, the most marked, the heaviest-hitting party
  member not yet readied), a move with several of them on one pick (the Cleric's Cure). The foes
  pick in the order they strike and never double up: a heal passes over a foe the heals ahead of
  it fill, a cleanse over a foe another cleanse takes, a revive over another's pick, so a move
  with none left for it is not cast; no pick falls on a Phased foe but a Phased caster's. The pick moves only in the
  player's turn, drawn again by its word when its foe falls or leaves the field, or for the new
  move a Disrupt turns it to; in the foes' turn it holds, and a pick that falls there takes the
  move with it. A Cleanse whose pick carries nothing lands on it all the same. Its line runs from
  under the caster's intent plate to the top of its pick, drawn as an intent's.
- **A blow** is the move's number, the foe's base attack times the move's factor, rounded to
  the nearest whole, plus its adds: its Empowered, its swarm for each other live foe of its
  type and its grudge (its number for every foe the team has killed this fight: A kill, above), less
  its Sapped, never below nothing. A move's number is its own, as a weapon's is, and an add is
  a point on every strike whatever the factor: the one damage formula on both
  sides; strikes are separate blows. An attack deals damage, 1 at the least at its foe's base
  attack: a move that would deal none is a debuff, a rider-only hit with its effect (the
  Half-Gel's Engulf), as a machine's component that deals none is equipment. A foe carries at
  least one move that lands on a machine, a blow or a rider-only hit, and opens with its first
  blow, or with its first move where it has none. Riders (a Ward turns away all but the last
  two): scorch (stacks of Scorched), ablate (stacks of
  Ablate), jam (the entry the machine shows is Jammed), corrupt (Corrupted stacks on it), brittle
  (Brittle stacks on the machine: a point more on every blow it takes a stack, halving as its
  next turn starts), expose (the machine is
  Exposed 2, through the round after: Exposed, above; among the rank and file a tier-two foe's at
  the least, the validator refusing it on a foe of the line dealt at tier one, while an elite
  and a boss may hold any mechanic at any tier; a blow's Exposed lays nothing while a machine
  stands Exposed, never a second mark and never the first renewed, and its intent wears no
  mark for it that round, so the one foe whose only move it is, the Piercing Eye, marks every
  other round at the most),
  self-destruct (the striker dies after, for good), every machine
  (each strike lands on every live machine in turn, its number what each takes; it holds no
  pick, so no word and no Lure moves it). Scorched, Ablate, Corrupted and Brittle each say their stacks a blow, as the player's
  Ablate does (Scorched 2: two). What a foe's move lays that halves says 2 at the
  least, a rally's Empowered and a move's Brittle: one stack is gone at its first halving, a
  machine's Brittle as its next turn starts and the rallier's own share as its turn ends. The validator holds a foe's moves to it. A blow's rider may lay 1 (the
  halves of a Bubble Gel and a Molten Gel): the foes strike in turn, so a single stack of
  Brittle a blow lays is on its machine for every blow after it that turn. No such floor binds the player's pieces:
  the player orders the turn's spends, so a single stack is used before it halves.
- **An immunity** is a foe's own Ability, a chip on it that no Purge reaches, given case by
  case to a foe whose fight needs it: one thing of the team's that never lands on it. A foe
  immune to Suppressed is never stunned, by a die, a web's burst or a Paradox, and gains no
  Numbed for it (the Pilgrim). A foe immune to Disrupt while a move is its move is not turned
  from that move, and Suppressed still holds it a round (the Obsidian Tyrant through
  Firestorm, the Ruby Colossus through Ultima). The die's own mark is struck over a foe it will do nothing to.
- **A drain** is no rider: it is a foe's own Ability, a chip on it that no Purge reaches (the
  Vampire Lord's). Every blow it lands, whatever the move, regrows it by what the blow took
  from the hull, no more than the machine had, so a shield starves it; it lays nothing on the
  machine, so no Ward turns it away and a Barrier's blow drains nothing, and Ablate on the
  foe takes back what it heals.
- **A move is a short list of steps.** Its first is the move as written, a blow with its
  riders or one special. It may do more after, each further step a special's effect by that
  effect's own rules, in the order written, once the first is done. A step aimed at a machine
  lands on the move's own pick: a Ward there turns it away, and one whose machine the blow
  wrecked, or that is out of the fight, lands on nobody. A step on its own side acts whoever
  stands. A foe its own blow spent does nothing more. The move is announced once, its intent
  wears the marks of its steps beside its blow's riders, and its text says all of it. What may
  never be announced is read off every step: a drain past the round's two, a swallow of the
  last machine, a second Exposed. A foe left with nothing to announce takes a blow whose own
  condition holds before any other, so the Thief's Mug lands when the round's rerolls are
  spoken for and what it takes past them is nothing. One blow a move, and that its first
  step, unless the move says what the blow does before it lands: each such step is a
  special's effect on the move's own pick, in the order written, and the blow meets the
  machine as they leave it. The Pilgrim's knife purges first, Purge 1 and then the blow, so
  a Barrier is gone before the knife arrives and a stack of every other buff with it; a Ward
  turns the purge away and the Barrier behind it takes the knife. The needler line's Needles,
  the Old Man of the Desert's Maw, the Rust Monster's bite and the King Gel's Dissolve purge first
  the same way. The intent wears such a
  step's mark ahead of the blow's riders, and the preview of the round reads the blow as it
  will land. A rider is no such step: riders land after the hits, on either side. One pair
  of steps reads as one act: a cleanse that follows a heal lands on the foe
  the heal mended, whoever else carries more marks (the Cleric's Cure, one patient).
- **A take** (Gilgamesh's Collect): a blow that lays Jammed on the entry its machine shows, then a step
  of his own: he gains Appropriated, that entry's number, a weapon's printed blow and 1 for
  anything else, a fake. Appropriated is his Ability, a chip he wears while he holds a piece,
  its number that piece's: no Purge reaches it, and what he takes next replaces it. His Borrowed Blade is a blow whose number is his Appropriated in place of his attack; it
  comes only as Collect's follow-up, only while he holds something, and the swing spends it. A
  Ward turns the jam and the take away together.
- **A special** stands in the blow's place as a move's first step, or follows it as a later one: brace (Armoured, its value in stacks, an armour point each, until the
  foes' next turn opens), recover (regains its value, itself), heal (its pick, the most hurt of its own as the round opens, itself included, regains its
  value), brace all (the same on every foe in the fight, on the same clock), brace beside (the
  same on itself and on every foe beside it in its rank, a massive foe in a column beside it
  among them, so walls raised side by side add: the goblins' Shield Wall), revive once,
  revive an ally (Undying on its pick, one of its own as the round opens, never itself, not readied already: a
  party member first, the heaviest hitter among them, then the rest of its own the same way),
  summon,
  rally (Empowered at its value on every foe on the field, itself too, at once), golden (the rage: Golden for the rounds it says, 1 to 5 and three unsaid, no value; only while calm), drain rerolls, ablate (stacks of Ablate on one machine), Brittle (stacks of Brittle on one
  machine), Brittle on all (the same on every machine), Sapped on all (stacks of Sapped on every
  machine, through its next turn), scorch all (stacks of
  Scorched on every machine), corrupt all (Corrupted stacks on the entry every machine shows),
  jam, purge (Purge N: N stacks off every buff, for good, whatever
  granted it; the Djinn's Unmake at 1; never a last act's), cleanse
  (every debuff the team laid, its stun and a Mine among them, off its pick, the most-marked of its own as the round
  opens, itself included, the first in strike order on a tie, so a cleanser who acts before its
  stunned pick frees it to act; never Numbed; cast where one of its own carries a mark no other
  cleanse takes), barrier (a
  Barrier on itself), phase (the wait for Phased on itself: Phased, above), regenerate (Regenerating, its value in stacks, on itself), ward all (a Ward on
  every foe on the field, itself included), prime (Primed, its value in stacks, on every other foe on the
  field, at once), swallow (its machine Swallowed for its rounds, never the last machine in the
  fight, let go early once the swallower has lost a quarter of its HP), expose (its machine
  Exposed, the rider's rule as a move of its own, its intent wearing Exposed's mark), merge (every other foe on the field of the kinds it names taken into it, gone with no
  fall, no last act, no split and no kill of the team's: it regrows the HP they had left, and
  its blows hit its value harder for each, Empowered that halves as its own turn ends, so
  half reaches its next blow), each on its target, no blow; a purge is a special, never a rider. A Ward turns away
  every one of them that lands on its machine, a scorch all's and a corrupt all's share
  included, and a scorch all or a corrupt all passes a machine out of the fight by. No foe in
  content carries a ward all yet; the Djinn's Unmake is the one purge cast as a move, and a Purge 1 stands ahead of
  the Pilgrim's knife, the needler line's Needles, the Old Man of the Desert's Maw, the
  Rust Monster's bite and the King Gel's Dissolve; an Exposed of its own
  is the Goblin Warchief's, the Basilisk's, the Alpha Warg's, the Lich's and the Wild
  Huntsman's, each cast while another foe stands to follow it.
- **A last act**: a foe may act the moment it falls, before anything else and even when it
  was the last foe, since damage sticks for the battle. A fall is a short list of steps, as a
  move is: a death blow with its own riders, every machine included, or one special in a
  blow's place, and then what it does also, each effect by its own rules in the order
  written, as a move's are. What it aims at one machine, its single blow and its curse
  alike, lands on the machine that made the kill: the one whose spend
  felled it, a Mine that spend sets off included. A kill no machine made lands it on
  nobody, so Ablate a foe to death dodges its blow and its curse, as a Mine blowing in the
  enemy's turn and the foe's own burst do; a killer wrecked or out of the fight by then
  takes nothing, and a Ward on it turns the curse and the blow's riders away. A blow at
  every machine lands on each. What a fall lays on its own side reaches the foes still
  standing, never itself.
  A fall may heal, armour, cleanse, ward, prime, ready or rally its own, ablate, jam or lay
  Brittle on its pick, lay Brittle on, scorch or corrupt every machine, and take back the
  readiness to rise its kind gave: every other foe still standing loses the Undying it
  readied, what a foe readied for itself staying its own, and a foe felled by the same blow
  fell readied and gets up. It does
  nothing its own body would carry, summons nothing (a split is the fall's own summon),
  swallows nothing, never purges, takes no reroll, and lays no Exposed, which is announced.
  Brittle a fall lays in the player's own turn stands through the enemy's turn after it, and
  halves as the next round opens. The foe wears its fall as an Ability from the fight's start, its blow's
  number on the chip where it strikes. In content the Dread Knight's Death Throes and the
  Gargantuan King's Meteor are blows; the Mandragora screams Brittle 2 onto its killer, the
  Mandrake and the Alraune Brittle 2 onto every machine, the Gorgon's dying gaze lays Jammed on the entry its killer shows, the
  Salamander's embers lay Scorched on every machine, and the Lich's fall takes back what it readied.
- **A foe in parts**: a core and the parts of its pack that stand with it. A guard keeps the
  core from taking any damage while all its parts stand, or while any does (Guarded, an Ability), Chain's
  ping and its Ablate and Vitriol included, whose stacks fade all the same; a part
  that falls may grow back after so many rounds while the core stands; a core that falls takes
  its parts with it.
- **The enemy's turn**: front rank left to right, then the back; on screen each foe is lit from
  just before its move lands until the next acts. Each foe makes its move, every step of it,
  and then its own turn ends (When a status ends, above): its Ablate takes its points, which
  may fell it, then Vitriol what that leaves, and each loses a stack; its Regenerating pays;
  its Empowered halves; its Sapped goes; its Numbed loses a stack. On screen its Ablate, its
  Vitriol and its Regenerating are a beat each after its move, while it is still lit, its chip
  flaring and its gauge stepping with the number rising off it; the rest shows as the replay ends. A
  suppressed foe does nothing and its turn ends the same way, its Suppressed spent and its stun
  resist landing as Numbed; on screen it is lit at its place all the same, lurches toward the
  machines and is caught short, shuddering, while its Suppressed chip flares and the status's name
  rises off it, to the console's refusal. A foe with no machine to strike (every one fallen or out of the fight) loses its blow
  alone: a special or a step on its own side acts, and the turn goes on to the foes
  after it.
- **A split** (the Gel): a dead Gel splits into two Half-Gels (one deep) once the spend that
  felled it is done, or at once to a tick, standing as a
  pair in the slot it fell from: a twin slot, one slot to the formation, so its hole never
  opens (the Gel is a wall, not an attacker). An area blow
  that reaches the slot (Spread, Penetrate, a Mine's blast) reaches both halves, aimed at one
  of them or beside, each half taking the number of the shape it stands in (the aimed half's
  twin the row's, or the column's when the entry reaches no row); a single-target blow, a spill included, the one it is spent on. The slot is
  full while either stands, and a half's Mine blows on its twin as on the foes round the slot.
  The left half acts first; a web on it catches its twin; a
  swap moves the pair together and never swaps a half with its twin. When one falls the other
  keeps the slot alone, still drawn on its own half of it, and with both gone it is a plain slot: the pair is only ever its
  split's, so no half joins another's slot. A Mine the Gel carried blows before the pair stands,
  so they take none of it. Their round is over: no intent, no Lure or Disrupt turns them, a stun takes
  their next action, and they act from the next round. A split that is no pair (none in
  content) steps up one into the slot and the rest into the nearest empty slots of their rank;
  one with no room never forms.
- **A summon** takes an empty slot of its rank at once, the nearest its summoner's column, the
  left on a tie, its round over like a split's half's; a call for several stands as many as fit,
  and a summoner with room for none never picks the summon, as a follow-up either: the roll decides. A summon may call back only what its
  pack has lost (the Wild Huntsman's Horn): it is picked only while fewer of the kind it calls
  stand in the fight than rode out with the pack, and calls no more than that, so the pack never
  grows past its start. An elite it calls stands at its battle's tier, as the ones that rode out do.
- **A corpse**: a part that falls and will grow back leaves its corpse in its slot, drawn dimmed
  with the rounds until it regrows, and grows back there at the numbers it was dealt; no swap or
  arrival takes the slot meanwhile. A part with no corpse to grow into takes the nearest empty
  slot of its rank, or waits for one. The corpses go with their core.

### Withdrawal
A fight has no withdrawal: it ends in the pack's fall or the machines' wreck (a campaign's battle
is conceded only between its fights: The campaign). Kills stay
counted however it ends; a pack whose fight wrecks the machines in it keeps its own survivors,
who return whole (a foe that joined it in the fight, a Gel's half, a raised Revenant or a part,
is no survivor; the half and the Revenant count as kills as any foe does, a part never: A kill, above).

### Passives: triggers and conditions
- Triggers: static, on attack, on struck (a foe's hit landing on this machine, a time a blow
  whatever it dealt, and once a move for a debuff move that lands on it, a rider-only hit, its
  debuff turned away by a Ward or a Rage or not; a step of a blow's move, a Commit's Purge or a
  take, is no hit of its own; laying a status on the striker: the Echidna's needle; a hit that
  wrecks it lays nothing), on skirmish start,
  on hull damage (any hull lost: a blow, a bite or an overheat), on shield gain, on shield
  granted (an ally this machine shields), on buffing an ally (equipment this machine spends on an
  ally, once for each ally it lands on, whatever it did there), Buffed (a buff this machine gains,
  whatever lays it, once a grant whatever its stacks; a what-if the bot tries is none: the siege
  battery's Power), Roll (its own die rolling, any roll of it: the Giant Sloth's Power), on heat gain, on foe status (a foe
  gains a debuff), on stack (this machine applies stacks), on a kill (once after an attack of
  this machine's that killed, however many fell to it, Chain's ping and spills included:
  the Kite's shield), at the end of a round it killed in (once as the round ends, after the
  enemy's turn, for a machine whose own attack killed in it, however many fell and however
  many attacks felled them; a machine wrecked first fires nothing: the Ammit's flare), on a foe killed (every kill the death check counts in
  this machine's fight, whoever made it, once for each: the Ammit's Essence, the Buzzard's
  shield), on
  damaging a foe (after a spend of its weapons whose blows took HP off a foe, once however many they
  hurt, Chain's ping being no blow; what it grants lands after the spend, so the Skua's stack bounces none of the shots
  that earned it). An effect an event fires may fire once a round only (the Skua's). No trigger
  feeds itself.
- A passive may count a grant off a status its machine carries, in steps (a stack of Empowered
  for every 5 Essence), and a status may name the battle as its scope, kept from fight to fight
  (Essence). It may count an attack's add off the stacks of a status in the foe the blow lands
  on: the Echidna's Chaos, 1 more a Sonic Needle, read on every blow of its weapons on that foe,
  an area's among them (Chain's ping and the needles' bolt are HP lost and take none).
- A passive may double a weapon's printed number before its buffs, on every blow, what the
  entry prints from its firer included (an area's number, heat fired), the buffs
  added once after it and the struck foe's own reads (its missing HP, the stacks consumed on
  it) after those, undoubled, and under a condition where it carries one (the Kite's, against
  an unhurt foe); it may grant a cooldown to every weapon and equipment its machine aims at a
  foe (none does today). On a kill a passive may recharge its machine's shield whole (the
  Kite's), as any shield gained is; on a foe killed it may give its machine shield (the
  Buzzard's, 2 a fall), a shield gain like any, so a broken shield takes none.
- On buffing an ally a passive may **pull** the ally's heat (the Puffin's Downwash Exchanger:
  up to 6, or all of it in its Heatsink): that much of what the ally carries, its overheat first,
  comes off it onto this machine through the heat path, so this machine may pass its own maximum,
  its shield breaking as it does (Heat), and burns for it as the turn ends. A piece that passes heat pulls none: its heat goes the other
  way.
- A passive may charge every weapon its machine spends a **zap**, a cost in shield for a flat
  add (the Buzzard's: 2 shield for +2). It is paid unasked as the spend begins whenever the
  shield holds the cost: short of it the weapon fires plain, and the last point paid breaks
  the shield. The add is the attacker's, beside Empowered's, wherever Empowered's goes: every
  strike of the spend, every foe its area reaches and a Ricochet's strikes, never Chain's ping,
  the cost paid once a spend. Equipment pays none, nor an entry that fires the whole shield. The
  die's number carries the add while the zap is ready, and its passive box shows the cost. A passive or a module may split every weapon and equipment aimed at a foe instead (the Split-cycle Breech, a module; a second adds nothing):
  each hits twice as often, and each hit's base weapon damage
  (its number and what the entry prints) is halved, rounded down and never below one, every
  buff and passive and the foe's conditions counting on each hit after it, its armour too; the
  die shows a hit's blow, the hits beside it by the strikes mark and their count. A debuff deals nothing to halve and hits twice
  all the same, its riders landing on each hit (a web, a Lure, a Disrupt, Shocked, Exposed
  and a swap still land once a spend).
- Conditions: the reach is direct or
  indirect; the target carries a debuff; an ally is in the fight; the component carries a tag;
  the target shows no intent on this machine (the funnel-web's: a foe shows intent as its
  arrow is drawn, on its pick or on every machine, a blow's or a move's with no blow, and none
  when aimed at another machine, Suppressed with no cleanse to free it first, or on a special
  that acts on nobody in particular; read at the spend, before the spend's own riders, each foe
  reached judged alone); the rank the spend is aimed at (the Cottonmouth's grants, judged on the aim), and on
  an attack's own effects the rank of each foe struck with the spend's reach beside it (the Ram
  Frame's Direct blows at the front rank, the Artillery Rangefinder's Indirect blows at the
  back, a point each); the striker carries a status (the Prairie Dog's fight
  half: its damage-taken effect reads the foe whose blow it is taking, so a foe carrying Brittle
  hits it 1 lighter, whoever laid the Brittle); the target is unhurt (at its full HP) or at half
  its HP or less, each read once a hit as the hit begins, so a
  hit's strikes share one answer and the first strike of a two-strike gun does not take the
  double from the second.
- A passive may lay a status on each foe its blows hit, a stack per strike, the foe judged by
  the passive's condition alone; every strike that reaches it lays it, on a foe the spend fells
  too (A spend's order), a blow of nothing included, unless the passive's text asks for a weapon's hit (the funnel-web's Vitriol).
- A passive may change an entry's reach, grant it a keyword or move its range; the entry as
  changed is what is spent, shown and weighed, while the die keeps the real one. An entry carries
  one line of a keyword under one condition, whatever put it there: what a grant, a primer or a
  carry brings joins the line the entry already has, and only another condition makes a second. A numbered
  keyword's grant says its number: one that adds joins the entry's own, and one that states the
  keyword anew sets it (a branch's later step at its new number). The
  Cottonmouth's replaces the shot of every weapon and equipment it aims at a foe whole, first,
  under every other change (Indirect,
  a flat 4, heat 3, one blow, Ballistic, the entry's keywords, rules and tags kept but its own
  Spread and Penetrate, its shape being the shot's whole), Penetrate 2 when aimed at the back rank
  and Spread 2 at the front, and two strikes of 4 where its hits would land on its target alone, read as the use is committed, shown on the die over the foe it is dragged to. The Whip Scorpion's Thermal Ejection Manifold is its boiler: its weapons'
  damage runs with its heat, half at no heat to double at its maximum along a straight line, a
  multiply after every add and held at double past the maximum, read at the heat it holds as a
  shot begins (before a Vents all shot fires it); the die's number and the bot read it the same
  way. Past half its heat maximum every hit a foe lands on it is doubled, before its shield,
  armour and a Barrier see it; its overheat's burn, a tick, a bite and a price in hull land as
  printed. Its REBOOT brings up its Integrated Heliographic Death Ray in its place (The
  reboot, below): 2, and 1 more for every 2 heat it fires, at its heat scale, then the Ray's own
  rule reboots it.

### Every number is a question
Every stat, damage figure and property is read through one pipeline (`sim/effects.gd`), in
one order: suppression (shortest-lived source first), the gate (live, triggered, condition
met), adds, multiplies, floors and caps,
overrides (shortest-lived source, then latest granted). Every buff, debuff, passive, module
and reward is a modifier with a source and a scope: rounds, skirmish, battle or loadout. The
same status in the same scope stacks: an add counts per stack, a multiply applies per stack,
and a ticking status loses a stack as its owner's turn ends, a halving one half of them, rounded
down, a buff as its turn ends and a debuff as its turn starts (When a status ends, above); a timed one stacks only with a grant that ends the same round, so each grant's stacks go
when its own rounds run out. A status runs down to zero on its own clock or is timed, never
both. A status's
definition may say otherwise: one that renews keeps one grant, its end the later and its
count the larger (Suppressed), which on an untimed one-stack status (Shocked,
Undying, Guarded) means a second grant changes nothing. Nothing writes to
a stat.

## The battlefield

- **Field**: hexes in rows from the rift to the wall, the wall's length and the depth both the
  ramp's (20 and 12 at every Convergence). The rift is five hexes, a half circle open to the field: three mid its first row and the two of the next row that touch its middle; the gate
  is the last two rows' centre (3 and 4 hexes), wall across the rest. One unit to a hex, the boss
  too. The map is a view the player turns (MAP VIEW in the settings): the wall at the left with
  the rift at the right, flat-top hexes, scrolled down the wall (the default); or the wall at the
  bottom with the rift at the top, pointy-top, scrolled along the wall. The field and every rule
  are the same in both. With the wall at the bottom the wall and the gate stand on the last row
  and their height covers the row before it; with the wall at the left they stand on that row,
  against the apron, the last row behind them the city's. The rift's vortex stands over its five
  hexes in either view, a row of scenery behind it and no more: with the wall at the left on the
  lowest of its row's three, half a hex toward the field; with the wall at the bottom on the
  middle one, ending at the five's lower edge, its eye over the rift's own row. The far ground softens
  toward the rift and the city softens past the wall in either view: at the screen's top and
  foot with the wall at the bottom, at its right and left with the wall at the left, never its
  top there. The map zooms by a pinch, in to 2.6 times a hex's drawn size and out until the
  whole field stands in the view, in either view and at any depth; the far ground's softening
  fades as the view pulls back and is gone with the whole field in it. A pack or a machine past the screen's edge has a tag at that
  edge; a tear has none, as the rift has none. Three gauges stand at the top of the screen whatever the scroll: the gate's integrity,
  Rift Pressure toward the next spawn (a box a turn of the beat) and the Rupture meter toward its
  Fractures (a notch a Fracture, those earned lit); the gate and the rift carry no bar on the map
  and are no selection. A gauge that changes flashes: its plate floods in its colour and three rings
  go out from it; the gate's, struck, floods in the loss colour, shakes, and the hit falls from it
  as its number. The boss's picture stands far larger than
  a pack's and is drawn for that size: a picture of its own (`art/foes/<id>_boss.png`, cut from
  its combat sprite), its token serving the small faces (an edge tag, a hunter's plate). The
  field reads apart from the scenery past it in both worlds: the reconstruction's grid lies on
  the field alone and the scenery's ground past it stands a step darker, and under the painting
  the field is bright cells and the scenery (the margin past the field's sides and past the
  rift, the city) one shaded ground with no cells.
- **Ground**: open (plain or road), rough, ruins, water, and walls, a wall named by what it is
  (crags, mesas, towers, cliffs or chasms) with one rule under every name. Six map shapes, one a
  battle, each with its own water, walls, decorative ground and relief, laid to fill the open
  rows at any size the ramp deals, none of them a band and none an orientation. Two water
  shapes: River Crossing (one fat river winding in long bends through the whole field from
  past one edge to past the other, through the field's centre, three hexes thick and four in
  places, with one narrow a hex thick across the field's middle columns, the water ford where
  the pushers cross and the wade is short, the flanks the long wade, a crag on a bank at most,
  gravel bars along its banks; no land ford: everyone wades) and River Delta (a true delta of
  streams a hex wide: the river comes in at one end, by the seed down past the rift's end beside
  it or out from under the wall off the gate's front, runs whole and two wide for a row or two,
  then splits and splits again, each arm taking its share of the fan, until a stream runs for
  every three or four columns across the field and past its edges at the far end, where it meets
  the wall or the lagoon past the rift that a delta from the gate empties into; the streams
  wander, fork round islets and rejoin, and a short cut joins two now and then, so they braid;
  no dry way from the rift to the gate is kept, every stream a single wade; shingle on some
  shores; about two to five tenths of the field water). Three wall shapes, a spectrum by the mass and the structure of what
  blocks you: Gorge (chunks of land split by chasms a hex wide winding along their borders, the
  field's and the scenery's alike, each chunk joined to a chunk beside it by a land bridge a hex
  wide or by none where the chunks stay joined the long way round, a corner cut off now and then; a
  stretch of chasm flooded now
  and then, spilling into the chasm beside it as a waterfall; scree at the chasms' edges), Ruined City (blocks of towers in a grid of streets:
  avenues one wide from the wall toward the rift four to five columns apart, the gate's always
  one and two wide, cross-streets along the wall every third row so a block is two rows deep, an
  avenue segment fallen in now and then, a suburb of ruins between one edge and its first avenue
  where the avenues leave room for one, and a plaza or two, two such sections
  of ruins at most, no water, rubble everywhere else, towers thick in the scenery) and Badlands (an
  open field of mesas in groups of up to five, many of them and the odd one alone, a
  hex of ground between any two groups so hardly a straight path crosses, two or three ponds of up to
  four hexes, scrub at about two thirds of the mesas' feet). And Open Steppe, the baseline and
  the anything-goes ground, clear but never bare (a wall of one to three hexes for every six
  columns of the width, half of them cliffs and the rest each of another look, never the gorge's
  chasm and never in front of the rift, a little lake of about five to eight hexes for every eight
  and a patch of ruins of two to four for every ten, two of them now and then touching,
  scrub in belts over about a sixth of the field, grass on the open ground). A battle that names no shape draws one by its seed, never by
  its domain. Every map guarantees the horde a crossing three hexes wide or more through its
  walls; the ground beside the rift (its mouth, where the packs land) and the gate, and the two
  rows before the gate, hold no wall, though water, rough and ruins may lie there as anywhere;
  every other row is the shape's, the rift's own included. Height is landscape and a look alone; no rule reads it: the field is level but for the
  badlands' mesas on their shoulders and the steppe's one rise, at most two steps and never a
  lone raised hex, water sunk and a chasm deep, and the scenery past the edges rises to three.
  The painted world stands at the same heights. A chasm is a black pit in the painting; in the
  machines' world its rock darkens down to a dim gravel floor with a stream winding along it.
  Water beside a chasm falls into it, a waterfall from the water's edge to the floor in the
  machines' world and the water's bank drawn falling in the painting.
- **Moving**: a machine's move is a count of hexes, each step one hex, and a chassis has one
  way of moving (tracked, walker, wheeled, hover or flyer), which is its look and its footfall
  and never a rule of its own. Open ground (plain, road), rough and ruins are ground to
  everyone. Water: a ground machine wades it, a water hex costing two of its move, and it can
  always enter one with whatever move it has left; a hovercraft and a flyer cross it at one.
  Walls stop all but a flyer, and the rift's shell every machine while the seal stands (the
  Rupture, below). Nobody stops on another unit's hex or a wreck's, and nothing else blocks a
  move: every unit passes every other, a machine through a machine or a pack and a pack through
  a machine, as under a flyer (they slide under each other, from two different dimensional
  counts), and the two sides meet only in a fight. Each move still lands at once, so the next is
  planned from where it ended.
- **Setup**: up to four machines on the row before the gate; the boss on its hex, the one touching both of the rift's front hexes, on the rift's middle line (the nearest free hex should a pack hold it),
  sealed (below); and on the field, the siege under way, packs before every band of the wall
  (The tide, below), each its own moves from the row before the wall and none near enough to
  strike on the first turn: two packs for one machine at each end (the inner two moves out,
  the outer three), a pack for two before each band between (three), and before the middle
  the ramp's count of packs for three (one; two from Convergence 3; three from 8; the first
  two moves out, each after it a move farther back), so seven, eight and nine. None stands on
  the rift's row (a pack whose opening hex the shape took stands on the nearest it can, never
  there), and each stands on ground with a way to the wall, never in a corner the
  shape closed off. Each is the next of its rating the domain has, the lead's and the guest's
  in turn, as content writes it (the ramp scales no pack: it scales the field). Rift Pressure
  opens a turn short of its peak. No hunter stands on the field at turn one: the packs that
  hunt come with the tide. So no battle opens on a forced fight.
- **A turn**: the map shows every pack's coming walk, read from where the machines' plans end,
  and every pack's threat rating centred over its picture's top-right corner at every zoom, bare chevrons with no box, a
  chevron pointing down a machine it is intended for, stacked as a rank's are, an elite's one
  larger chevron of its own with a gem in its notch, no bar and no count; no ring is drawn round a hunter: it wears a chip, the attack mark
  and a small picture of the machine it comes for, as that machine wears a tag with the
  hunter's. Every walk's end hex is lit, tinted under the enemy's two-colour border, a deep violet line
  with the light violet's dashes crawling round it, tapped or not; where the pack attacks from that hex this turn (a pusher striking the wall, a
  hunter catching its prey), the warning stands on it, as the plan stands, or centred on the
  pack's picture where it attacks from where it stands, and no tag says so;
  a pusher with nowhere beside the wall to land that turn stays where it is under a BLOCKED tag. A tapped pack
  shows its whole way as the field stands, past this turn's walk to its goal, dashed, each later
  turn's stop numbered, and the thing it comes for under a crawling border with the attack mark
  on it (a sword in the reticle's turning ring, one mark for both): a pusher's piece of the
  wall, a hunter's machine; no other pack's whole way shows, a selected machine's hunters'
  included. Each machine has one action (the Dingo two, by its Retrograde Flywheel: it may
  move and act twice during each turn of the map phase, and inside a fight it spends its die once a round like any machine): one move,
  laid a waypoint at a time until it plays, then it may fight; a fight ends the action however it
  ends, and the board under the map says what each can still do. The fight is ordered before the
  move plays: a move that plays (EXECUTE, ENGAGE or END TURN) with no order standing ends the
  action there, and one that plays with an order keeps that order as given, the machine taking no
  other. A machine carried in another's move keeps its action and its move.
- **Laying a move**: a tap on a machine takes it in hand and lights the hexes its move reaches,
  one border round the whole reach, its dashes crawling as its target's do, and brackets the packs
  it could be ordered onto. A tap on a lit hex lays a waypoint there, the route to it the cheapest;
  while move is left the reach is drawn again from that waypoint with what is left, and the next
  tap extends from it, until the move is spent. Every waypoint stays lit and the route runs through
  them from where the machine stands. A tap on a pack the move left reaches (from the latest
  waypoint, to the farthest hex in attack range, or from the waypoint itself when it is beside the
  pack) paths there and orders the machine onto it, one step; an order onto another pack replaces
  it. A tap on an earlier waypoint takes back every step after it; a tap on the latest waypoint, or
  on the pack it is ordered onto, executes its move at once, the machine walking there and let go.
  A move walks through its waypoints without stopping, executed or played with ENGAGE or END TURN,
  and comes to rest on one only where its route turns straight back, or where its next leg walks
  into a hex another machine's planned move is leaving at the same time.
  A tap on the machine itself, or on anything out of its reach (a hex or a pack), cancels its plan
  and lets it go, and the steps that plan put on the undo go with it; a tap on another machine
  cancels it the same way and takes that one in hand. A move that has played is taken back by UNDO
  alone. A route can also be drawn by hand for a first leg: a drag from the machine through the
  hexes it should walk, let go on a hex for a waypoint or on a pack for an order.
- **The button** reads EXECUTE while a machine is in hand, lit while it has waypoints or an order
  to play, dimmed and disabled otherwise; EXECUTE plays its move as a tap on its latest waypoint
  does. With none in hand it reads ENGAGE while a fight is ready (a catch, or a machine ordered
  onto a pack), ENGAGE 1 OF N while N fights wait, each numbered on the map in the order ENGAGE
  opens them (a catch first, then the packs in the order their orders were given), else END TURN;
  back from a fight with more waiting, the orders stand and the button pulses. ENGAGE plays any
  move still planned first (the boss's fight aside, below), then the fight opens.
- **UNDO** takes back the last step, whoever made it, in the order made: a waypoint, an order, or
  an executed move (the machine back where it stood, its waypoints and order as they were, its
  action whole again), back to the turn's start or the last fight. The machine the step was about
  comes into hand while it has a plan left, and is let go once it has none. A caught machine's
  fights come first, one a hunter, and the map draws each as the machine's order onto the hunter
  that caught it. END TURN asks first
  while a machine can still move or fight; then the turn ends: packs walk and strike; Rift
  Pressure rises one; the seam grows (The round is shown, below). Nothing returns on the map: the shield is full as every fight opens. Once every
  machine has fought, is ordered, is caught, or can neither move nor reach a pack where it
  stands, the button pulses while no machine is in hand.
- **A tap and a hold** on the map: a tap lands as the finger lets go; a hold on a machine, the
  boss or a cache opens its codex, and on a pack its formation, the grid the fight will deal, back
  rank over front, a tap on a foe there opening that foe's codex in its place, BACK returning to
  it; a codex or a formation shuts on a tap outside it, with no CLOSE, and what was in hand stays
  in hand, its readout open under it. A press on a machine that moves before the hold's time draws
  its route; one held still that long opens its codex. The machine in hand and the hex asked about wear corner marks that
  breathe in and out continuously, so they are picked out on the map. A pack shows no count on the map, in its readout or its plaque: its
  formation does.
- **The readout**: tapping a machine, a pack, the boss or the ground shows
  it in the strip under the map, as the fight's holds read, with a picture at its right and the
  lines beside it narrowed to clear it: the hex it is about as the map shows it as it is tapped,
  a still of its pixels (painted or the reconstruction's, its props, a wreck, a cache's model or,
  where the painting has its hex, its token, and its tier's chest over it), a machine's model as the codex has it, held still facing out (only the codex turns a model), or a pack's formation in the map's tokens (a massive foe's over its column's two cells),
  the back rank over the front. A machine's hull as a gauge (its
  shield is the fight's), its move and actions left, a chip for its damaged components; a pack's
  threat rating as its chevrons beside its name, then its move, what it strikes the wall for and the
  wall as its target (a hunter: the machine it comes for, unless it has none and walks for the
  wall), and when its whole way gets there as the field stands (at the wall, or catching what it
  comes for, this turn or in so many); the boss's name with its chevrons and its seal while it
  holds, no line saying its size or a pack's (its formation shows it); the ground by its name (a wall by what it is): what a hex of it costs each way of
  moving and the packs, a line a cost, and who cannot enter it; a wreck by the machine it was,
  and that it holds the hex. A refused order
  says what stopped it as a flash over the pack tapped: red words in a red outline with no
  fill, briefly, then gone; the readout shows information and never a refusal.
- **Orders**: ENGAGE opens one fight at a time: the first order's pack and every machine ordered
  onto it.
- **A fight** is one pack: nothing joins it and it joins nothing; a hunter's
  catch is a fight a hunter, one hunter a machine. The machines whose engage range covers
  it (1: beside it, the one range everyone on the map has) may join, a caught machine its own catch alone (below). Orders onto several packs queue, ENGAGE opening them one at a
  time, a catch first; the order changes nothing a fight opens on, its dice included: a fight's
  seed is the battle's seed, the turn, its packs and its machines. Afterwards each machine in it has used its action, a wrecked machine lies on the hex it fell on for the battle, held as
  any unit holds one: every walk passes it and none ends on it, no tear opens on it, and a cache
  under it waits unclaimed; its model lies there at its size, in its death pose as a lost
  machine goes down in a fight, dimmed, smoking, seen over both worlds as a machine is. A pack keeps only its survivors, by member, and Rift Pressure does not tick: it
  ticks on the map alone.
- **Packs**: a pack is a composition on one hex: its members, each a foe type times a
  strength, in content order, the lead first, whose sprite the pack wears; a hold lists them. It
  hunts when its composition says so (its caveat, Content conventions), never by its foes; else it
  pushes. A composition is a patrol (a flanker alone, a duel for one machine; a pair of them,
  or a hunting pack, a fight for two), a formation (the body's, a fight for three, which
  pushes), an elite (an elite leading its own) or a boss's escort. A rank-and-file unit is
  made for one role, a pusher's unless its entry says a hunter's or a flanker's: a formation
  fields pushers, a patrol that pushes fields flankers, and a pack that hunts is led by a
  hunter and holds only what keeps its pace and flies if it does; a unit standing outside its
  role is a crossing its composition gives a reason for. Every member unpacks into
  the fight, and the survivors come back by member. A composition may name its lead, which then
  stands first; its grid is where each stands (Content conventions). Each pack carries its threat rating, the machines it is intended
  for: its composition's own, else a patrol 1, a formation 3, an elite and an escort 4, a pack
  of no composition 3, the boss's unit 4. A pack walks at its slowest member's pace, or at
  the pace its composition names, and is winged only when every member is. They cross every land hex and wade water as a
  ground machine does, a water hex costing two of their move (entered with whatever is left),
  and never enter walls; a winged pack (the Cockatrice, the Ghost, the Bone Wyvern, the Bomb,
  the Drake, and their lines' recolours) crosses both as a flyer does and may stand there;
  moves 2 (fast 3, the Dire Wolf's line 4, massive 1). No foe and no pack carries a ring: a
  hunter catches a machine beside where its walk ends, at the engage range everyone on the map
  shares (1). They walk through every other unit and every wreck, never ending a walk on either, so
  nobody holds ground against them and a pusher never turns back for a machine in its way; the
  walk shown is the walk played. The
  enemy never attacks a machine on the map: pushers strike the gate, hunters catch.
- **Pushers** make for the wall at a segment of their own. A pack the tide deals makes for the
  band of the wall it was drawn for (The tide, below): of the columns of that band its own walk
  reaches, the least crowded wins (another pusher's segment counting 2, one beside it 1), then
  the nearest a draw from the turn and the pack. A pack dealt for no band (an elite that
  pushes) or with no way to its band takes the stretch it reaches soonest: it reads its own
  walk to every land hex of the row before the wall, in turns (its move a turn, water waded,
  the ground alone: who stands where by then is unknown, a wreck's hex aside), and draws among
  the columns it reaches in the fewest, by the same crowding. It walks to the land hex of the
  row before the wall nearest its column that it may stop on, a tie toward the gate's column, and
  comes down onto its stretch across the field, never along the wall past stretches it could
  strike. Where that hex lies past this turn's walk and another it may stop on lies inside it, it
  walks to the one of those nearest its column instead and strikes from there, read afresh every
  enemy turn, its segment kept; so a line of machines before its stretch never sends it the long
  way round. A pack with no segment (a hunter left without prey) walks to the nearest. A pusher ending its walk
  beside any hex of the gate or the wall strikes the gate's bar for its threat rating's worth,
  5 a pip (a pack for one machine 5, a pack for three 15, an elite 20), every enemy turn,
  whatever its head count. A pack a fight has worn strikes
  by the share still standing: its rating's strike times the heads it holds over the heads it took the
  field with, rounded down, at least 1; grown past that count, its rating and no more. The gate is the look
  and the bar's name; the whole wall is the target, so no line plugs it.
- **Hunters** (the packs whose composition hunts) lock one machine when they appear, by its caveat
  (nearest; flimsiest or sturdiest, by its hull and its whole shield; or slowest; never
  the Prairie Dog, never a machine another hunter already hunts), keep it while it stands, and
  walk to stand beside it. A hunter whose prey falls holds its ground through the enemy turn of
  the round it fell in, turns on a new machine as the next turn opens (declared then) and walks
  the turn after, as a hunter fresh from the rift does, so a squad is never wrecked and advanced
  on in one round. A hunter that finds every machine hunted pushes for the wall
  as a pusher does until one is free, and turns on it then (the log says so). One hunter a
  machine, so a machine is never caught twice at once. The machine a
  hunter comes for wears a tag by it, a plate a hunter with the hunter's picture and a target,
  and the board says HUNTED BY. A hunter with what it comes for beside it at the start of the
  player's turn has caught it: that fight comes first and is fought to its end, the caught
  machine cannot move first, others in range may join; another hunter's catch (of another
  machine) is a fight of its own after it, and the machine it caught is held for it, joining no
  fight before it, so each catch is fought in turn by its prey and the machines no hunter caught. Its prey is the only machine it catches, however near
  the others stand: short of it, it walks as near as it gets. A prey no hex beside can be stood
  on (every one a wall or another unit's) is not caught
  that turn, which is a screen the player paid for with those units' places; nothing stands in
  for it.
- **The carry** (the Swallowtail's Muster Deck): the machines on the hexes beside
  it are lifted in place when it moves and travel as a ring round it, so they never block its
  way; it lands them as a block, each where it rode from the carrier, keeping their action, and
  their move if they have not moved. A stop where a rider would land on a hex it cannot stand on (off the field,
  a structure, ground it cannot take, another unit) is no move: the drawn route marks the stop
  and that hex (NO ROOM), and letting go there is refused. A caught machine does not ride. An
  undo of the carrier's move takes the riders back with it.
- **The boss** holds its hex in front of the rift for the battle and never walks, whoever
  commands it. Its seal
  holds until the Rupture (below): while it does, the boss cannot be ordered onto and joins no
  fight, SEALED on its readout. After the Rupture it can be attacked, nothing joining its
  fight and it joining no other (a hero carries no move and no hunt of its own: it only ever
  commands the boss unit); its fight won wins the battle: the fight ends in victory
  only when no foe stands or waits, so its escort falls with it, and a team wrecked after the
  commander falls has lost the battle (the whole escort must die, else the
  smallest boss, a final's hero, gets cheaper still). Its fight takes every machine, wherever
  it stands and whether or not it has fought this turn; nothing moves first (ENGAGE goes
  straight to the reveal), and it ends the battle. The unit at the rift commands
  it: the lead domain's boss, a final's hero with its escort (one for each other column), or
  the finale's line; it stands while one of its commanders does and holds the rift whatever
  its escort. It stands at the battle's tier (the tiers as the Gauntlet shows them, one
  to three: in the campaign tier two runs from Convergence 4 and tier three from 8, and the
  finale at 12 takes tier three's numbers): its commanders' HP and their parts' ×1.1 at tier two and
  ×1.25 at tier three, their attack +1 and +2, a boss whose kit is armour its `armour_step` more
  armour a tier above one (the Cinder Tortoise 1, 2 and 3). Its escort is curated, never grown by
  the tier: its domain's `escort` composition at the battle's tier, one that names the boss first
  and then one that names none, as content writes it, validated to fit the slots beside its
  commanders; with none written it stands alone. A final's wildlife, which no composition names
  yet, is three of its domain's units at the tier, round robin in content order and never
  massive; a named escort is kept as named. Every domain boss has its own at tiers two and three
  and stands alone at tier one but the King Gel, whose court of Gels comes at every tier for its
  merge. The rank and file never scale in place: a tier's units are their own,
  each with its numbers and its name (a recolour: a base type in a new hue under a new name, with
  a twist). A domain's compositions are by tier, the battle's tier choosing them and a guest's by
  the same tier; a tier with none takes the highest under it.
- **Rift Pressure** fills at the ramp's beat (3 turns, 2 from Convergence 8; +1 each enemy turn,
  never inside a fight), a turn short of its peak as the battle opens. When it fills it resets and peaks: the rift
  and every tear open before this peak send their packs (The tide, below); the ramp's count of
  tears (one; two from Convergence 8) open on the tears' row (on the row before or after it
  when that row has no hex that fits), each on a free land hex with no
  unit on it, no machine beside it and a way to the wall from it, the farthest from the rift and
  the other tears, so the mouths spread across the width; the row then steps a row toward the
  gate for the next peak's tears (it starts a row for every five of the field's depth and one
  more, counted from the rift's end, row 4 at twelve deep, 5 at sixteen, so the first tears open
  there; it stops four rows short of the row before the wall, so no tear opens beside it; it is
  drawn nowhere); and the interval shortens by the
  ramp's step (zero today, never below 1). At the Rupture the beat halves once, never below
  one; nothing re-seals. A tear opens a peak before it first sends, so where
  the next flood comes from is known an interval ahead; tears stay open and never close. A
  spawn lands on the nearest free hex to its mouth with no machine beside it, so it and its
  walk are seen for a whole turn and nothing appears on top of a detachment. A pack the rift
  sends lands outside the shell, on the side it is headed: on the ring of hexes round the
  shell's seven, the one its own walk to where it is headed is shortest from (its wall
  segment, drawn before it takes its place; a hunting pack's prey, which the landing does not
  lock), of those it can stand on with no machine beside it, the nearest the wall of equals;
  with none free on the ring, the nearest hex past it, never one of the seven. Packs never
  escalate in place.
- **The tide** is graded. The wall is five bands, and a band's rating is the pack that makes
  for it: one at each end, two between, three in the middle. A domain's packs are listed by
  rating (its compositions marked `tide`: `graded`; a domain with none plays its pushing
  patrols and formations by their ratings), each list taken in turn from a start the seed
  draws, the guest's in turn with the lead's; a rating a domain has no pack for is dealt the
  nearest it has, one lighter before one heavier. At a peak every mouth sends 2 packs, the
  rift and each tear open before the peak alike, each to a band of its own drawn by the seed,
  the peak and the mouth: the rift from all five, a tear from its own band and the ones beside
  it. The pack is the next of its band's rating, and one in five of an end's packs is for
  two. A hunting pack comes out of the rift every other peak from the second. A pack walks at
  its composition's pace where it names one (Packs, above).
- **The dials**, on a debug build's SETTINGS, TRIALS, each read as the next battle starts and
  each number above a placeholder until its dial is settled and cut: SENDS, the packs a mouth
  sends at a peak (1, 2 the game's, or 3); STRIKE, what a pip strikes the wall for (10, 5 the
  game's, or 3); PACK BONUS, what a pack pays the Rupture meter as it falls, over its rating
  (nothing, half a pip the game's, or a pip); FIELD DEPTH, the field's rows (12 the game's,
  14 or 16).
- **The seam** is the flattening's edge and a picture alone: a circle about the rift's middle,
  the painted world inside it. As a battle opens its edge stands four hexes out, so the shell's
  seven hexes and a hex and a half round them are the painting's; it grows half a hex a round,
  every round, and stops at the foot of the wall however far it has grown, so the wall and the
  city stand in the reconstruction. No rule reads the flattened hexes, and the tears open by
  their own row (Rift Pressure, above), wherever the seam stands. A tear paints its own ground
  round it, wider than a pack does (a pack's painting reaches about a hex round it, a tear's
  nearly two).
- **The round is shown** as the player's turn ends: the machines' planned moves play where the
  player is looking, a cache a machine claims standing until its move has reached it; then the
  map glides out to the whole field, the round's number stands mid-map (ROUND N, the round
  opening) while every pack walks and the seam grows together, a ring riding the seam's edge,
  and the rift's gauge stands centred under the number, the turn's box filling white as the seam
  grows (a tick that fills the beat floods it white, rings going out), the top bar's rift filling
  with it; the number goes as the walks end. Then each thing the turn did, in turn, the map
  gliding to it and holding while it shows:
  - each strike on the wall: the map between the pack that struck and the wall hex it hit, the
    hit's number bursting on that hex with a ring and a wash in the loss colour, and the gate's
    gauge flashing and falling by that hit;
  - each mouth's sends, the rift's first and then each tear's in the order the tears opened: the
    mouth and every pack it sent in view, the packs bursting in where they landed one after
    another, the top bar's rift emptying as the first bursts in;
  - each new tear: the map zoomed in on it as it bursts open, its painting growing round it;
  - each hunter that turned on a machine: the map zoomed in on the hunter, the band saying HUNTED
    and who turns on whom;
  - each catch: the map between the hunter and its prey, the band saying CAUGHT and who caught
    whom.
  Then the map glides back to where the player was looking at the zoom they had, and the board,
  which kept the turn the player ended, reads the new one. A turn that fells the gate shows its
  strikes and no more, and the battle's outcome follows them. The glides and holds go at the
  ENEMY PACE setting, as the bands do, and a band's hold lasts until the band is over. The three
  gauges ease to their numbers, the stretch gained or lost lit until it settles. Nothing on the
  screen takes a touch while the map plays this, and nothing skips it.
- **A hunter's lock is shown** before it walks: a hunter that turns on a machine during the
  player's turn, as a fight frees one, is declared as above once the screen is at rest, and the
  map glides back to the player's view.
- **Caches** (the field's loot; `content/loot.json`): the field holds its caches from the first
  turn, so many seeded with the map, one in each of as many bands along the wall, in the rows
  from the third past the rift's to the second short of the apron (never that close to the
  wall), on any ground a walker can cross (a wade as much as the open, never a wall hex), with
  no unit on it and none beside another; each a kind (a Derelict, a
  Carcass, a Relic: working names) by its weight at its depth, the better kinds likelier the
  farther from the wall it lies: lesser loot near and safe, better far and under the tide. The
  seam does nothing to a cache. A machine standing on a cache as the player's turn ends, or as
  the battle is won, claims it (a move ending on one; claimed at the turn's end, so an undo never
  shows what it holds): it holds its kind's salvage (a range), so many components of the
  battle's tier, and on its kind's chance (the Relic's, one in two) a module of that tier (the
  highest tier under it with one where it has none), drawn from the battle's seed and the cache. A tap on a cache shows its kind and its
  likely contents, never the contents. On the map a cache is its kind's model while its hex is
  the reconstruction's (a wrecked machine, a skeleton of theirs, splinters of their stone round a
  lit core that turns) and a flat token where the painting has taken the hex, crossing over as
  the ground does; over it in both worlds a chest on a plate, which says how good it is by what
  it is made of (a bare chest, a strapped one with a lock, a solid treasure chest with a glint
  on a doubled plate) and carries no name. A machine standing on one hides the model and dims the chest. The campaign banks what was claimed as it banks the
  kills: on a battle won or withdrawn, never on a fall; each component and each module one copy in
  the stores.
- **Drops**: an elite's pack and a boss's unit, as their fight ends with them fallen, drop loot
  into the battle's take with no walk to fetch it, on a stream of the battle's seed and the pack;
  the fight's summary and the log say what dropped. Each drop is named for a kind of cache, whose salvage it holds, and
  has slots of its own (`drops` in `content/loot.json`): an elite's, a Carcass, one or two
  components of the battle's tier and a module one time in two; a boss's, a Relic, two or three
  and always a module. They are banked and lost with the rest of the take.
- **Menace** is a pack's worth, its threat rating: a lone patrol 1, a heavier patrol 2, a
  formation 3, an elite 4 and a boss's unit 4, whoever is in it, in every domain and at every
  tier. The Rupture meter, Anathema and salvage count by it. A pack's fall pays its rating
  whole. A pack a fight has worn and left standing has paid the share of its rating that its
  strike at the wall has lost, the heads gone of the heads it took the field with; its fall
  pays the rest, and nothing pays past its rating or twice, so a head raised, split off or
  grown back adds none. The boss's unit's four is a placeholder: what a boss pays in salvage
  and Anathema is the economy pass's to set.
- **The Rupture meter** fills by the menace killed, in any fight however it ended, tallied as
  each fight ends, toward the tier's Fractures (three at tier one, four at tier two, five at
  tier three). It is sized in beats of the tide, a beat a peak of Rift Pressure, two at every
  tier: the Rupture takes the ratings of the packs the opening places (the boss aside) and the
  tide sends through its second peak (every mouth's sends, each at the mean of the bands the
  mouth draws from and of what the domain's lists hold for them, with the hunting pack of the
  second peak), less a pack for one machine, which the squad may leave; on top an elite's
  four for each elite the tier's Fractures call; and half a pip for every pack it counts,
  since a pack pays that much over its rating as it falls, on the meter alone (the tally of
  menace, salvage's and Anathema's, is its rating). So the seal is earned by
  fighting the tide, never the opening alone, the size follows the ramp's counts with no
  table of its own and is level across the domains, and more Fractures at a higher tier are
  more elites, not a longer run of beats.
  The Fractures split the size at the steps 1, 1.5, 2, 2.5 and 3, so later ones cost more.
  A Fracture pays out as a fight ends, announced over
  the map (FRACTURE with its count and what it brings, the last THE RUPTURE); an elite it
  brings is unseen until the map has glided in on its hex, zoomed, then bursts out under the
  band, which names it. A fight's outcome over the battle carries its summary above BACK TO THE
  FIELD, read from what the fight will pay before the battle is told: the meter's gauge standing
  a moment where it stood, then growing to where the fight leaves it, flashing as it starts and
  again at each Fracture it passes, and under it the salvage and the Anathema the fight earned,
  counting up, Anathema in pips (a worn pack's share to the hundredth), and what a fallen elite
  or boss dropped, a line each as the log says it. The salvage is what the fight adds to the
  battle's, its kills' and its drops', banked at its end as ever. At the Fractures
  the tier names (tier one's first; tier two's first and third; tier three's first, second and
  fourth) the lead domain's next own elite composition not yet sent this battle emerges at the
  rift, or a wanderer (`wanders`: Gilgamesh, the Reaper, the Wild Hunt, the World Eater, the
  Shuffler and the Astromancer, each written in one domain's list and dealt from every domain's), drawn on the
  Fracture's roll one time in three in place of the domain's own and always once its own are
  spent, the same roll picking which among those not yet sent, so every domain may meet them,
  none waits on them and nobody learns an order. An elite
  may come again in a later battle, never twice in one; a boss a run has beaten never comes back
  while its domain has another. Every elite
  stands at the battle's tier as a boss does, its parts with it, its HP and attack the tier's, the
  other members of its composition at their own. The last Fracture is the Rupture:
  the boss's seal breaks, and nothing else breaks it. A battle whose opening and tide count no
  pack sizes no Rupture, and its boss stands unsealed from the first turn (no pack is sent
  such a battle in the game; the rule is said so the edge is one). A field cleared with the seal standing
  earns nothing by itself: it is the squad's breathing room, to reposition or fetch a cache,
  until the next peak comes on its beat. Rift Pressure keeps
  running after. A Fracture brings no prize (not built). The rift's shell is a wall along the
  outer edges of the seven hexes beside its five, the boss's among them, so the boss stands
  behind it: while the seal stands no machine enters or stands on one of the seven, a flyer as
  much as any, while the packs pass and stop there as ever (the rift sends none onto one:
  Rift Pressure, above); each Fracture cracks one hex's
  stretch of it, the ends first and the boss's last, and the Rupture bursts it and opens the
  seven. One cache lies behind it, on one of the seven (never the boss's), its kind rolled at
  the rift's depth: the final sortie's bait.
- **The battle ends** when the gate reaches zero, every machine is wrecked, or the boss unit
  falls (every commander of the unit at the rift, its fight won); a wipe after the commander's
  fall is a wipe. A campaign's battle may also be conceded, a withdrawal from its menu on the
  player's turn on the map, never inside a fight (The campaign).
- Not built: city defences (wall segment upgrades, when they come), the Fracture's prize, rift tiles.

## The campaign

`sim/campaign.gd` runs it and `game/campaign/` shows it between its battles (the main menu's
CAMPAIGN), in the places CARE works in: Its screens, below.

- **Cities**: the capital (the Council and the Arsenal) and four around it, one for each city
  maker, and a city is named by its maker. A city's gate is 200, the capital's 300. The
  capital's gate is the run's life: each city that falls takes a quarter of its full gate at
  once (75), so the fourth to fall loses the run; nothing else drains it and nothing mends it.
- **Start**: a draft of one tier-one machine from each city maker (by seed, in stock
  loadout; a chassis whose passive or Integrated component is still planned is not dealt, so a maker
  whose only tier one is a draft offers nothing until it lands); the player takes three. Four
  squad slots; the first battle is fought by those three and brings the fourth machine (The
  first battle, below). 200 salvage, and the commander's two powers, content's first two until
  others are chosen at a battle's briefing.
- **One currency, salvage**, the purse: earned in the field (kills and loot) and from a win's
  performance bonus, spent on rushes, upgrades, basics built, the shelf and gate repairs, never
  below 0. The Council pays nothing; a win is paid by the city's maker, in the bonus and the offer. Every price is a placeholder
  (`sim/campaign.gd`'s table, `docs/economy_pass.md`).
- **One of each chassis**: a roster never holds two of one chassis, so a Frame's own words can
  name it (`{self}`, the text standard's rule 3). The draft deals one of each, the first
  battle's pick and every offer deal only a chassis the roster lacks, the Gauntlet's draft
  and offers the same, and the main menu fields none twice. Sprites come in any number. The
  balance runner may field a repeated chassis as a what-if, never by default.
- **The Convergence** is the run's clock, and the player reads it counting down to the finale:
  12 as a run starts, 1 less for every battle fought and every stand-down, 1 less again for
  each city that falls, and the finale due at 0. The engine counts it upward from 0
  (`convergence`; the finale is due at 12 less the fallen cities, and `convergence_left()` is
  the count shown). Its tier is the engine's count ÷ 4, rounded down, three tiers at most: tier one's rifts at
  first, tier two's from 4 and tier three's from 8, so a fallen city shortens the last tier
  and moves no tier's start. It is shown wherever a front is chosen, and no word the player
  reads says "turn": the clock is the Convergence, and a point of it is a battle fought or a
  stand-down.
- **The first battle** is the Meadow's, and a run opens on it: a forced choice of city, with no
  stand-down before it is fought. The first rifts are the opening domain's, the one content
  marks (a domain's `opening`; with none marked they roll as any other), so the two first
  fronts differ by their city, and the city defended chooses the maker. Won, that maker puts up three of its machines and one is
  taken free: its chassis of the battle's tier or under that the engine fields and the roster
  lacks, drawn by the seed as the rift opens, fewer when it has fewer; no battle starts and
  nothing stands down until one is taken. Not won, or a maker with none to put up, the draft's
  missing pick comes
  unasked, the machine left in it (and with nothing left there, content's first
  tier-one machine the roster lacks). Either way it arrives ready, in its stock. Every battle
  after is fought with four.
- **A front's sheet** names what the battle brings before it is chosen: its city, the rift's
  tier, its ground (the map's shape), its lead domain and guest, its boss, how far the lead
  domain stands from its final (its bosses beaten of the three that set it, the win that sets
  it, a final's win that beats it), the city's gate and
  how many points of Convergence it holds if left alone, the performance bonus a win would pay
  at the gate as it stands, of the whole, how much its gate damage has raised its
  maker's shop prices (and cut its stock, past half the gate), and what a win there brings: what the
  city's maker puts up, each piece as the game shows one (a Frame with its codex, a component as its
  die's entry, a module with its words). So a rift deals its battle's seed, its boss and its
  maker's offer as it opens, never as the battle starts. A front chosen, every other front
  shows what the Convergence's next point leaves of its gate. The capital's sheet names its
  gate, what each city's fall takes from it and the party's line.
- **A battle or a stand-down**: the Convergence falls by one battle at a front, fought with one
  to four ready machines, or by a stand-down, which fights nothing. There is no stand-down before
  the run's first battle, none while a won battle's choice waits, and none once the
  finale is due (the Council demands the capital fought now), so the
  Convergence never runs past the finale's. With the finale due, no machine ready and no wreck the
  purse can rush, the capital is forfeit: it falls unfought, and the run with it. The whole
  roster goes to the one front; the open fronts left alone bleed (below). A battle is won, lost
  or withdrawn.
- **Won** (the boss dies): the gate refills, the rift closes, no rift opens there at the
  Convergence's next point; the battle's take banks: 18 salvage a pip of menace killed, the
  boss's included, and its loot (the caches claimed and the elites' and the boss's drops). Then
  the city's maker pays the performance bonus: 100, 150 or 200 salvage by the rift's tier, in
  the share of the gate still standing when the battle ends (a gate at half pays half, the
  damage of this battle and of the points the front was left alone before it alike), never
  below nothing (the finale pays none: winning it wins the run). Then the host maker's
  offer, the one its sheet showed, one taken free before anything else is done: a chassis the
  roster lacks at the rift's tier or under, a component copy of the rift's tier (the highest
  under it where the maker makes none there) and a module at the rift's tier or under, fewer
  where the maker has fewer, less a chassis the roster has come to hold since. The first
  battle's offer is the fourth machine instead (The first battle, above), and the finale's rift
  brings none. A won final pays nothing more.
- **Lost** (every machine wrecked, or the gate at 0): the battle ends on its loss display, the
  city falls and nothing of the battle's take banks; the rift stays open, as art: no front, and
  nothing reads its domain. No city is held wounded.
- **Withdrawn**: WITHDRAW, from the battle's menu, asks first, and only on the player's turn on
  the map, never inside a fight. The city falls; the machines still standing come home whole,
  the wrecks stay wrecks, and the take so far (kills and loot) banks. No bonus and no offer.
- **A repair**, between battles: a standing city with no rift open and a damaged gate is
  repaired to whole for 1 salvage a gate point, from its sheet on the map (REPAIR, with its
  price), and its shop's prices come back with the gate, its stock at the next restock. A city under an open rift is
  not repaired (its win restores it), nor a fallen city, nor the capital.
- **The hangar**, between battles: hull mends free; a wreck sits out the next battle or
  stand-down, its kit with it, unless rushed, for a third of its chassis's price at the tier the
  machine stands at, to the ten (200, 270, 330). Fitting and stripping are instant, a hardpoint
  taking a piece from the stores and what it held going back to them, and a module slot the
  same with the modules (a chassis's slots, and what its picks add). A slot opened lists what
  may go in it under tabs, one list at a time: INVENTORY, OTHER FRAMES (a standing Frame's
  pieces, to take), BUILD (the basics) and SHOP (every shop's pieces for the slot), a module
  slot's INVENTORY and SHOP; each tab shows its count, and the slot opens on the first with
  anything in it. A **basic** builds one copy
  into the stores for salvage, without limit: 50 at tier one, 100 at tier two, and none at tier
  three, which is found only; nothing else is built, and every other piece and module is one
  item, the maker's offer, a cache's, a drop's or the shelf's. A machine is bought up a tier,
  its branch's pick with it, for the difference between the two tiers' chassis at the shelf
  (200), never past the tier the Convergence stands in. The squad is the ready machines the
  player has not benched, four at most.
- **The shelf**: each standing city's maker stocks up to three components, two modules and one chassis
  the roster lacks, fewer where it has fewer, drawn from its own catalogue (the pieces the game deals, never a basic, and
  the chassis it fields, at or under the tier the Convergence opens) on a stream of the run's
  seed, the point and the city, and drawn again at every point of the Convergence; a fallen
  city's maker has none. The capital's maker, the Arsenal, stocks each of its slots on a chance
  of 0.08 a point of the engine's Convergence count, none at the start. A chassis costs 600, 800
  or 1,000 by its tier, a component 150, 225 or 300 by its tier, a module 150; a piece bought
  goes to the stores and leaves the shelf, a chassis joins the roster ready in its stock (one of
  each chassis stays the rule). Gate damage raises a maker's shop prices: by half the
  share of its city's gate that is gone (a quarter more at half a gate, up to half again near
  nothing), rounded to the nearest five, from the first point lost until a win or a repair restores the gate.
  Once half the gate is gone the maker also stocks less: each slot is filled, at each restock, on
  a chance that falls to none at a gate of nothing. The capital's shop is never marked up. A sale
  is always a share of the base price.
- **Selling**: any unfitted component or module in the stores, and any machine but the roster's
  last (what is fitted on it going back to the stores first), sells for a quarter of its price
  at the shelf: a component 37, 56 or 75, a module 37, a basic a quarter of its build price, a
  machine a quarter of its chassis's price at the tier it stands at. A wreck in the shop sells
  with what it wears, nothing coming off it: the chassis's, the pieces' and the modules' sale
  prices together, halved.
- **As the Convergence falls** (a battle's end or a stand-down): each unfought open rift bleeds
  its city 50 (falling it at zero, and taking the capital's quarter); the engine's count rises 1; rifts open at standing cities that are
  not quiet, up to 2 + tier (two rifts at first,
  three from the engine's 4 and four from 8, before the finale at 12); every shelf is drawn again. A rift keeps the tier it
  opened at, whatever the Convergence does after (the finale's is the Convergence's), so an old
  rift never hardens by waiting; the ramp a battle reads is the engine's count as it stands when
  the battle starts, the same for every open front and never reset.
- **Domains**: a rift rolls its lead domain (Meadow, Waste, Marsh, Peak; never a beaten one;
  a run's first rifts the Meadow's)
  and from tier two a guest, another domain not beaten, whose packs come in turn with the lead's on
  the field at the start and in
  the tide.
- **The party**: dealt as the run starts, one hero to each domain from its bench, the front
  jobs and the back as even as the benches allow (two and two), by the seed; no job changes
  after.
- **A rift's boss**: each rift draws, as it opens, one of its domain's bosses that its battles
  have not ended on this run and no other open rift of the domain shows, by the seed; once every
  one is ended or shown, one not ended, so two rifts may show the same, and beaten at the one, the
  other draws again; once every one is ended, any of them. A final's rift shows the domain's dealt
  hero in its place. A domain's bosses
  are three of the slate's own, the Marsh's four; the massive foes that stood in for them stand in its ranks, each
  with a line of recolours at tiers two and three (its third move back as their twist), the
  Marsh with a massive line of its own (the Barrow Giant's), and the Bone Wyvern among the
  Marsh's elites.
- **Anathema**: the menace killed this run, every battle however it ended,
  is recorded by the domain of the pack that paid it, a guest's to the guest's, beside the count of
  its bosses beaten; the count still sets the final.
- **Finals and finale**: three bosses of one domain beaten set its final: every rift it leads
  at a standing city around the capital turns final at once, and every rift it leads after is
  one, fought
  against the domain's dealt hero in its rank with the domain's wildlife beside it; it is won
  when the hero's fight is won, the hero and its escort down, and a won final beats the domain: it leads and guests no new rift (a
  rift it already guests keeps it), and every rift it leads at a standing city around the
  capital closes at once, a free reprieve: that city opens no rift at the Convergence's next
  point, its gate stays as it stood (a win
  restores one, and a repair, below) and nothing is paid. The finale is due when the Convergence the player reads
  reaches 0, the engine's 12 less 1 per fallen city; the capital, which holds no rift before
  then, opens the finale's and is then the only front, fought on what its gate has left. It is fought against the
  party promoted, a column a domain in the content's order: each hero's promoted form (its
  hero's kit, massive, armour 2, and one move more, built for the Cleric alone: Reraise on an
  ally), and for a domain whose final was won a
  standing domain's boss, each standing boss drawn in turn before any comes twice. Winning
  it wins the run. (Not built: the party card, the reserve of elites and bosses behind the
  line.)
- **The commander's powers** a run brings are chosen at a battle's briefing, before DEPLOY, two (The commander's
  powers, above), and ride every fight of every battle. Every power the engine runs is open to
  every run; what unlocks one between runs is not decided, so nothing is locked.
- **Between runs**: a finished run adds the components it held at its end (basics aside) to the
  pool, and its chassis and the domains whose battles it won to the codex; a win clears a difficulty
  tier (`sim/profile.gd`, run by tests only so
  far).
- **Its screens** stand over four places, each a 3D scene built in code and drawn behind the
  HUD's own panels. Every page is laid out alike, for a thumb: what it is at the head, with the
  purse (salvage) and MENU at the head's right; the place; and a panel at the foot of the glass.
  The panel holds the page's tiles, a callout under them saying what the chosen one is, and a
  last row of buttons in the one place on every page: BACK at its left and the one thing to do
  next filled at its right, each where the page has one. A tap on a tile chooses it. What is read
  once (a sheet, an entry, a question) opens in a popup over the page, put away by a tap outside
  it or by the phone's own back, which otherwise does what BACK does, and opens the menu where a
  run's page has none, in a battle and in a fight. Tiles past the panel's
  height scroll up and down over that last row, and nothing scrolls sideways (`MenuScreen`; the
  main menu's pages are laid out on it too):
  - **The staging ground**, behind the menu between battles: one of four settings, each a permanent
    installation of CARE's built up inside its city, a reinforced compound wall of its own
    about it and the city's towers on past that (a yard inside the capital, a taxi line up
    its middle to the gatehouse in its wall and a great hall on its west; a rail head, the
    city's goods station, its guideways, platform, great crane and loading hall, trains
    through on the far line and its wall's gatehouse over against the crane; a firing range
    at the city's edge, its firing line facing up plated lanes of hologram targets, a Sprite's picture on each, to the
    butts before its own wall, blast walls down both sides, range control's stand and a hall
    behind the line, and past its wall and the cleared ground there the city's wall itself,
    towering over everything; an air station, the flyers' ground, a flight line facing north
    over the lane, VTOL pads and a short runway under its high north wall, where CARE's
    other squadrons fly the game's own flyers in a plain livery, one on the runway at a
    time), at dawn, by day, at dusk or at
    night, busy or at a rush, and seen from one of four views: a person's height among the
    Frames, standing on the deck of a work stand so that the work before it spreads out down
    the picture, a mast, a roof or the air. The setting, the hour and the view change with
    every step of the Convergence, so a run sees no setting twice at one hour until it has
    seen it at every hour, nor twice from one view until it has seen it from each, and the
    bustle is the step's own draw (`StagingGround.scene_of`).
    Whatever the scene, it is the time between operations. The run's own Frames, as they are
    fitted, stand in it stood down, playing none of their own acts, each on a site of its own
    with the crew's work built about it (`StagingWorks`): a repair under a torch for one in
    the shop, a check, an adjustment from a tower or a lift, a weapons check, fuelling, or
    its cones alone; at the range every Frame's work is its weapons check, firing strings
    down its own lane at what stands up it, a loader carrying cases out to it between them
    and an officer behind it, and nobody goes past the line. What is built about a Frame that
    taxies stands clear of where it turns about on its site, and all that reaches in to it (a
    cable, a hose, a boom lift) comes away before it moves and goes back once it has stood
    down again. The Frames stand at sizes of the ground's own, the heavier classes scaled up
    past what the map has room to draw (`YardKit.YARD_BULK_M`), and a site, a tower and a
    great bay's door are sized on the largest chassis content has. A Frame moves only to
    leave the scene and to come back: one at a time a marshal calls one, its crew stand off,
    it comes up, its way off its site and along the line into the setting's great bay is
    closed to whatever drives or walks and cleared, and it taxis out, cutting across the
    corners of its way so that a long one swings over less of the ground beside it; later it
    comes back, is halted on its site, turns to face the way it stood and stands down. The one
    called next is another than the one that went last, where another may go. The Frame on the
    first site, the largest, never leaves: every view is taken of it and holds it whole whatever
    chassis it is, through the slow look each lens keeps of its own (the lens at a person's height
    drawn in or let out, taking in the crew's kit on its flank where it has the room; a
    view that stands still turned no further than it needs), and a work light stands by it
    after dark. A flyer has no gear to stand on, so it rests on a cradle sled, and the
    first of them, where another Frame is left for the first site, stands on the pad and
    lifts off for a test flight, passes over clear of all that stands in sight and comes back
    in the way it went off, turning about as it comes down onto its cradle; at the air station
    every flyer out of the shop stands on a pad of its own while a Frame is left for the first
    site, and they fly in turn, one in the air at a time. No rift stands in any sky (one
    there would be a battle under way): now and then a hairline crack of pale light comes up
    faint in it, a few dark shards by it, stays some seconds and goes, and most of the time
    the sky has none. What drives is of the Frames' own technology: it hovers, runs on tracks or
    rides a guide beam. A hovercraft taxis on its
    cushion and settles onto the ground where it stands down. A busier scene has more of the
    crew on foot, more vehicles about and more of the Frames worked on, never more Frames
    moving: from a person's height, with hands to spare, one of the crew goes out from the two
    by the lens to the first site's Frame, looks it over and comes back, and a loader carries
    cases out to it from a stack beside them (at the range to its flank behind the line, not
    past its nose). Nothing that walks, drives or taxis comes into the work stand. What has
    still to go along a Frame's closed way keeps off all of it, and what crosses it waits only
    while the Frame is near, one of the crew who waits standing out of the path of whatever
    drives by. Nothing in sight goes through anything else, or through what is built: a vehicle
    keeps the ground before its nose clear of any other vehicle or what that tows (where two
    face each other, the first goes), and waits for one of the crew crossing before it; one of
    the crew whose way would run into it from beside its path stops for it to pass. Two of the
    crew pass a shoulder's room apart: where their ways cross, the one who comes to the
    crossing first goes on and the other goes behind. The crew walk round a Frame and its kit,
    and a marshal round whatever stands between its post and the Frame it calls. The scene is
    played for as long as it is looked at, never looped (`StagingGround`,
    `StagingSet`, `StagingWorks`, `FrameActor`, `Tech`). It carries nothing the game reads.
    Over it stands the menu between battles: the Convergence's band, how many fronts stand open, a
    small clock with the scene's time of day, running on as the scene does
    (`StagingGround.clock_text`), and its five rooms. HANGAR (its tile says how many Frames, or how
    many are in the shop), PROCUREMENT (how much is for sale; the showroom, below), INTEL (the
    party, the run's numbers with Anathema by domain, and the codex, a tab each) and ENGINEERING
    (not built) are a tile each, and MISSION, the table, is the button filled at the foot. A
    battle's report and the run's end are pages over the staging ground: the battle's result, what
    it paid, and what the Convergence's fall did to every other city.
  - **The briefing room**, mission select: the country in light on a projection table seen
    close, its officers moving about it half out of the frame (`HoloTable`, `MissionMap`),
    the capital walled at its middle, a city at each corner and a
    road from each to the capital. A city's gate is the ring about its wall; a rift stands
    beside the city it besieges, taller a tier and a final's crowned, and its domain's ground
    bleeds out from it over the table, further as the gate falls; a fallen city lies broken
    under that ground and its horde marches its road on the capital; the Convergence is the
    dial about the capital, a cell a point left. Each city wears a plate:
    its maker's name, its gate, and under a rift the domain, the tier and, until the finale is due, how long it holds. A
    tap on a city chooses it and opens its sheet under the table. A front's says its ground, its
    gate, how long that holds, what a win's bonus stands at and where its domain's road to its
    final has come, with a tile for its boss and one for each thing a win brings, a tap on one
    reading it; BRIEFING is at its foot. A damaged city with no rift open has REPAIR at its price,
    and the capital's sheet shows its gate, what each city's fall takes from it, and the party.
    Wherever no front is chosen the foot has STAND DOWN, which asks first: its sheet says what it
    costs and every plate shows what it leaves.
    The BRIEFING is the next page, the table still over it: the battle's intel in a popup, the
    squad, a tile a Frame that a tap puts in or out (a wreck's asks for its rush), the two
    commander's powers, a tile a slot that opens every power to choose from, and DEPLOY.
  - **The Convergence's band** (`ConvergenceBand`) stands under the head on the menu, mission
    select and a report: the count, a track of a cell for each point left closing on the
    finale's mark, each tier's cells bracketed, a cell struck off the finale's end for each
    fallen city, and a line saying what comes next (a tier's rifts opening, the finale). A tap
    opens its sheet: what it counts and how it falls, the finale, and what a tier brings (the
    rifts open at a time, the guest, the tier a machine can be bought up to).
  - **The bay**, the hangar: a maintenance bay with one Frame on its turning pad, between two
    gantries and under the crane (`MechBay`), turned by a drag, built again as each piece is
    fitted and framed whole in the glass the head and the panel leave. The hangar opens on the
    roster, a tile a Frame: the one chosen stands on the pad and is said under the tiles, and
    OPEN, or a second tap on its tile, opens its page. Two more pages open from it: the INVENTORY
    (the pieces and modules owned and not fitted, and the Frames, a tab each; SELL sells the one
    chosen, a Frame's asks first, and the last Frame is never sold) and the BASICS (every basic
    with what a copy costs, to read).
    A Frame's page has its STATS, its CODEX and its UPGRADE along the top, its die an entry a
    tile, its module slots a tile each, and SAVE with the bill at its foot. UPGRADE is a popup
    with the next tier's price, a card for each direction where there is one to choose, and UNDO
    for a tier bought on this page. A tap on an Integrated entry reads it, and a tap on a
    hardpoint or a module slot opens its picker in the panel, under the Frame: what the slot
    holds, a tab for each place a piece may come from with how many are there, the pieces a tile
    each, the chosen one said under them, and STRIP and the button that puts it on. A hardpoint's
    tabs are the INVENTORY (FIT), OTHER FRAMES (TAKE, what the other ready Frames wear), BUILD
    (every basic, at its price) and SHOP (BUY, the shelf's components at theirs); a module slot's
    are the INVENTORY and the SHOP. The picker stays open for the next until BACK.
    Nothing on a Frame's page is kept until SAVE: it keeps a bill against the purse, a basic
    built or an item bought there and then taken off again drops off the bill, the item going
    back on the shelf, and BACK with anything changed asks to save or discard, a tap outside the
    question staying on the page. A wreck's page changes nothing; its rush, a sale and a purchase
    in the showroom spend at once.
    The draft is taken in the bay, a tile a maker's Frame, the one chosen on the pad with its
    passive and its die under the tiles, TAKE to take it or put it back and BEGIN once three are
    taken. So are a win's choices: a tile each, a Frame put up standing on the pad, the one chosen
    said under them, and TAKE.
  - **The showroom**, procurement, the shop (`Showroom`): a dark hall of glossy black under
    lamps, windowless and open down one side between columns onto more of itself, with brass,
    benches and plants, and at its middle a roped-off turntable under a ring of projectors.
    Everything on the shelf is on display, laid out as it was when the visit began. Each chassis
    is a small hologram turning on a plinth near the turntable, the plinth ringed in its maker's
    livery colour, with a card giving its name and price. Each component is its silhouette
    turning in a lit case on the right wall, one column of cases per maker, framed in the maker's
    colour, with its name and price underneath. Each module is a hologram in the glass counter
    under its maker's column. The selected item is projected large over the turntable (a Frame as
    itself, a component as its silhouette or, if it has none, a glowing core in a ring, a module
    as a ribbed block) and its display lights up white. An item that has been bought leaves its
    display empty until the next restock. The camera stands at the doors and frames the turntable
    between the header and the panel. The panel has a tab each for Frames, components and modules
    with how many are for sale, a tile per item with its price, and under them the selected item
    in full, with its maker and, where that maker's city is damaged, the price increase. The first
    item is selected when the room opens; tapping a display in the room or a tile selects another;
    BUY takes the selected item at its price, at once, and selects the next.
  The run saves after every change but a Frame's unsaved page, and resumes where it stood, a
  battle under way included. `RIFTGATE_YARD_DEBUG=1` calls a Frame out or back the moment the last has stood down and
  keeps the pad's flyer flying, `RIFTGATE_YARD_SCENE` stands a scene by its parts, any of
  them in any order (`rail,night,busy,foot`), `RIFTGATE_TABLE_DEBUG=1` shows every state
  of the table at once, and `RIFTGATE_SHOWROOM_DEBUG=1` shows each item over the turntable in
  turn, to judge each running. The screens' words are
  furniture, drafts until the flow settles.
- Not built: the commander's unlocks, Sponsorship's offer at a run's end, livery.

## The Gauntlet

A run of battles with no map and no cities, Slice and Dice's flow (`sim/gauntlet.gd`; the
main menu's GAUNTLET). The campaign's rules hold where this part says nothing, and it
follows the main content and code: every fight is one pack dealt as a battle deals it (its
grid and its lead), a boss's the battle's boss unit,
and nothing scales a pack.

- **Start**: three different tier-one chassis, picked freely from every one the engine can
  field, in their stock. Four squad slots, the fourth filled by the first battle's offer. The
  party is dealt as in the campaign. The basics are free and without limit.
- **Battles**: twelve, a tier every four, then the finale. The first is the opening domain's,
  the Meadow's, as in the campaign; each after is fought against a lead domain drawn at random
  and, from tier two, a guest. Its fights before the boss are as many as the
  Rupture's Fractures at its tier (three, four, five), and one, two and three of them are
  elites: a formation first, then elites and formations in turn, the elites left over at the
  end. Then the boss's fight, the campaign's boss unit at the tier's numbers with its own escort
  (alone with none; no formation beside it, one pack being one fight): one of the lead's bosses
  its battles have not ended on this run, or from tier two its final, its dealt hero with three of
  its domain's units at the tier, drawn as one more boss while that hero and another domain's stand; once all are beaten, any of its bosses again. The finale's last
  fight is the party's line, every domain's dealt hero promoted, a domain
  whose final was won leaving its column to a standing domain's boss, as in the campaign.
- **A formation** is one of the domain's formation compositions at the battle's tier, in
  turn, as content writes it (the battle's number as the Convergence for the field); the
  lead's and the guest's take turns. **An elite**'s slot holds the lead's elite compositions in
  turn, or a wanderer on the run's roll (every domain has three of its own at least; a domain
  with none would take the lead's formation).
- **A fight** takes the squad's machines still standing, their damage carried, their heat from
  zero and their shields full; a wipe ends the run.
- **The boss's fall**: hull mends, as the campaign's after a battle, with no shop. Then, each one of three
  and one taken: a loot pick for each fight before the boss (components and modules: a tier-one
  battle's of tier one; a tier-two's of tiers one and two, a tier three now and then; a
  tier-three's mostly tier two, tier three oftener); the boss's token, components of the
  battle's tier, its modules filling in where it has fewer than three (tier three has two); and
  an offer from a maker drawn from all five: a chassis of its own at or under the battle's tier
  that the roster lacks (bringing its stock), a component of the tier (else the highest under it
  the maker makes) and a module at or under it. The first battle's offer is the fourth machine
  instead, as in the campaign: three machines of one maker, dealt by the campaign's rule, the
  maker drawn among those with a machine to put up since no city hosts the battle.
- **The hangar**, between battles only: up to four machines of the roster, in the order they
  deploy; any component from the stores on any hardpoint and any module in any slot, what comes
  off going back to the stores; and a machine up a tier, its branch's pick with it, free, never past
  the tier of the battle it stands before.
- The run saves after every change and resumes where it stood, a fight under way included.

## Content conventions

- Each content file's `_about` is the authority on its fields; `sim/content_db.gd` validates
  them in the tests, so bad content fails the build. Shown to the player: `codex`, `flavour`, a
  passive's `name` and `description`, a module's `text.description`, a foe action's `text`;
  everything under `design` is internal; shown text never says "face"; a draft the engine cannot
  run carries `"status": "planned"` and is kept, never shown or run.
- A composition (`content/factions.json`) is one grid declaration: `front` and `back`, four
  cells each, left to right as it stands in a fight, each cell null for empty or a foe id; a
  front-rank foe in a front cell, a back-rank foe in a back cell, a massive foe in a front cell
  with the back cell behind it null (it fills its column), a core's parts each in a cell of its
  own beside it, once a core. The grid is the whole count: the pack on the map is what it holds,
  a variant with one more goblin is its own composition, and no cell lists alternatives. Six
  fields more, each optional: `squad`, the machines it is intended for, 1 to 4, its threat rating
  on the map (absent: a patrol 1, a formation 3, an elite and an escort 4); `pace`, the hexes its
  pack walks a turn, 1 to 6 (absent: its slowest member's); `tide`, `graded` on a pack
  written for the tide's bands (a domain that has any is dealt those in a battle, and one that
  has none its pushing patrols and formations by their ratings); `lead`, a foe id in
  the grid whose sprite the pack wears, an elite composition's its elite (absent: the first in
  reading order, front left to right, then back); `hunts`, the caveat its pack hunts by
  (nearest, flimsiest, sturdiest or slowest; absent: it pushes), never on an escort, which
  walks with its boss; a foe carries no hunt and no ring; `ramp`, `[lo, hi]`, the
  Convergences it is dealt at, both held (absent: every one): a battle, the Gauntlet and the
  Fractures' elites deal only the compositions whose gate holds their ramp, and where a domain's
  compositions of a size at a tier (an escort's, of its boss) carry any, together they hold
  every Convergence that tier is fought at, from its first (0, 4 and 8 for tiers one to three)
  to 12, which the Convergence never passes (a turn cannot be passed once the finale is due).
  Every patrol and formation writes down the question it poses, `design.question`, internal
  like everything under `design`; and a foe's `role` (pusher, hunter or flanker; absent: a
  pusher's) is what the validator holds a patrol's and a formation's members to, a crossing
  saying why under `design.crossing`. Twenty-six
  compositions write `ramp`: each tier's pair of duelists comes at its later Convergences (tier
  one's from 3, tier two's from 8, tier three's from 11), and the lighter formations of tiers one
  and two leave from Convergence 8. A pack itself never grows with the Convergence.

## Known gaps between these rules and the code

- Jenny's foe-down lines are keyed by the retired families, so only the generic pool plays.
- Tier-two basics: the hangar builds a basic of tier two for 100, but content flags only tier-one
  pieces `basic`, so none is built yet.
- A chassis's stock is not yet basics alone (the bible's section 10, the shelf row, 17 December:
  "a chassis stocks basics alone, of its tier or under"): thirteen of the higher chassis stock a
  find today, so a machine bought, offered or sold brings or takes those pieces with it. Each
  chassis's re-deal is its own design session.
