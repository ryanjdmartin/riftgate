# The tier-one bench

Ryan's ask of 14 December, in chat: "draft a bench of tier 1 components and modules to fill out
our content. You can be broad and redundant, so that we have room to cut, but make sure every
piece you design has a purpose in mind and not just variations on numbers and shapes. We want
the available options to create meaningful build choice and that means that not every rider can
exist in every shape at every tier. Trade-offs create interesting choices." Nothing here is
content: the names are working names, the numbers placeholders, every piece his to cut. It takes
the place of the bench of 23 November (the foes' line brief's section 6, now in git), which was
priced on the initial pass's ladder.

Redrafted 16 December on his "Redraft the bench", after a read of it cold. The 23 pieces all stand
for his marks, since broad and redundant was the ask. What changed: each row's trade says what
kind of cost it is, and says so where it is only a price; a row names the tier-one chassis whose
own piece does the job beside it; the two paints whose mark adds to every hit carry a cooldown;
the Phase Lining pays in heat; and Claude's leans are one table, each on its piece's card. Two
leans of 15 December are turned round, the Overbored Rifle's and the Stoker's.

## The frame

His, the same day, "based on decisions in the formation pass session" (that pass's brief, section
8, point 10, on its branch `ccr-25e31cbb-o14q4e` and not yet on main): "higher tier machines get
higher heat caps"; "Per die entry: a high-tier weapon does more. Per point of heat: a low-tier
weapon does more." The three tiers, the formation pass's reading in his words:

- "Tier 1: works anywhere. No setup, cool, a decent result on any die. High floor, low ceiling.
  This is also where the pieces that lay marks live."
- "Tier 2: one ask. It runs hot, or it wants one thing true (a mark on the target, a rank, a
  status on itself) and pays noticeably better when it is."
- "Tier 3: a build-around. A payoff, an engine or a piece that bends a rule. Highest ceiling, and
  its floor can sit below a tier-1 piece's when the kit doesn't feed it."

Beside it, the bible's tiers row: a find in a tier-one rift "is a new trick, never a bigger
number", and tier two holds most of the synergy pieces; and his line of 10 December: "I still want
to keep true riders to T1 pieces. So ablate, shock, empowered, etc."

How the bench reads it, each Claude's lean and never a rule:

- **Cool is 1 to 6 heat, in three steps.** At a tier-one maximum of 12 a piece of 6 or less fits
  twice in a gauge and one of 7 or more once (`docs/measurements.md`, 14 December: on a die, heat
  is priced by the room left that nothing else can use). So "runs hot" is 7 or more on a tier-one
  Frame, tier two's, and a hot gun's home is a higher tier's larger gauge. Under 7 the gauge holds
  a 3 four times, a 4 three times and a 5 or a 6 twice, so a point of heat is a price only across
  a step: from 4 to 5 it is a shot in three, from 5 to 6 nothing (the Baboon's and the Macaque's
  gauges of 14 hold a 7 twice).
- **The twelve basics are the yardstick.** A find is a basic's shape with one trick at about a
  basic's efficiency, the trick priced in its rider's points (the brief's section 5: Shock 0.9,
  Expose 0.6, Brittle 1 0.5, Ablate 1 0.9 and its second stack a point more, a stack of Sap a
  point of hull, Cryo a fifth whatever its number).
- **Layers and cashers.** A layer puts a mark down; a casher hits many times (strikes) or hard (a
  big single hit) and is what a mark multiplies. At tier one no piece is both: a piece that lays
  and cashes is an engine, tier two's ask or three's build-around.
- **A mark comes in two forms.** A gun that hits and marks, its floor its damage; and a paint that
  only marks, 2 heat, Indirect where the mark is worth most on the back rank, its floor the mark.
  A die short of damage takes the gun; a squad with cashers takes the paint. A paint's price is
  its entry and its Frame's turn, never its heat (the rules' "a debuff device its one or two").
- **A paint is worth the squad's hits, and no run has read one.** The brief's points are a rider
  on one gun. Shocked spends on one hit, 4 or 5 at tier one; Brittle and Aftershock add to every
  hit the squad lands on the body that round, 6 from one Positron Refractor alone. So the two
  paints that add to every hit carry a cooldown of 1, the lever the Flakshot Spreader and the Halo
  Projector carry and the one that gates fishing for an entry (`tools/cooldown_model.py`), until
  a model reads a paint on a squad.
- **A trade is a cost of another kind.** "A point under the Carbine" is a price. The costs of
  another kind this bench holds: a paint's turn, a cooldown, hull, a debuff on its own Frame,
  damage that lands late, heat moved to another Frame, a rider that is nothing on some bodies, and
  on a module a stat sold for another. A row whose cost is only a price says so, and with a twin
  that pays another way it is the side to cut.
- **Beside a chassis's own.** Four tier-one chassis carry a mark as an Integrated piece: the
  Prairie Dog (the Flakshot Spreader, Brittle 2 on a rank), the Baboon (the Redshift Emitter,
  Purge 1 and 1 Sapped), the Echidna and the White Rhino (a Lure with Sapped) and the Storm Petrel
  (the Hardlight Pulse, an Indirect Lure). His line keeps a rank of Lure a chassis's; the bench
  reads the same of each: a find that does a chassis's job is narrower than it or costs more, and
  its row says which chassis under Beside.
- **Pays seldom is read one way.** A rider that is nothing on most bodies has its floor in its
  gun's damage, so it rides a gun and never a paint, and the tier holds one of it. By content's
  tier-one foe types (80; a count of 16 December by type, never by formation slot): base plate on
  27, nearly all big bodies and elites, a tenth of slots by the brief; a buff a Purge can take on
  about 14 (Armoured about 10, Empowered 4, no Barrier and no Ward); a second move for a Disrupt
  on 10 of the 21 small Sprites and on nearly every big one.

## The map: which marks ride which shapes at tier one

| Mark | At tier one | Not at tier one |
|---|---|---|
| Shocked | a gun, a paint | a rank, strikes, every Sprite |
| Exposed | a gun, a paint | a rank, strikes, every Sprite |
| Brittle | a gun (from tier two), a paint, the front rank | strikes, every Sprite |
| Aftershock | a paint | a rank, strikes, every Sprite |
| Ablate | two guns (a third from tier two), a rank | strikes, every Sprite |
| Sapped | a gun, a paint, a rank | strikes, every Sprite |
| Cryo | a gun, a rank | strikes, every Sprite |
| Disrupt | a gun, a paint (from tier two) | a rank, strikes, every Sprite |
| Purge | a gun, the front rank | strikes, every Sprite |
| Lure | the basic (Direct), a gun (Indirect) | a rank, every Sprite |
| Armoured, Ward, Barrier | one Frame at a time | every Frame |
| Suppressed, Volatile Gas | nothing | everything |

The holes, each with its reason and where it lives instead:

- **Strikes carry no mark.** A split lays a mark once a strike on one body (three strikes of
  Brittle 1 are Brittle 3): an engine. Strikes are tier one's cashers, and a mark on strikes is
  tier two's or three's.
- **Every Sprite carries nothing, and no tier-one piece reaches every Sprite.** Its worth runs from
  one body to eight, which is an ask; the bible's reach row makes a weapon over every Sprite a
  gated special's.
- **Shocked, Exposed, Aftershock and Disrupt ride one body.** Each is one doubled hit, one body
  opened, one focused round or one switched move; a rank of them is more than a squad of four can
  cash, and a rank of Shocked is Chain's engine.
- **Lure rides one Sprite.** His line on the basics' Lure: "Very few pieces currently grant multi
  target lure and that makes it a chassis specialty."
- **Suppressed is no tier-one mark.** A turn deleted is the strongest mark there is; its homes are
  the chassis engines (Paradox, the Web Bomb) and the gated stuns planned at tier two.
- **Chain, and the holders (Seared, Pinned), read a mark**: tier two's one ask.
- **Volatile Gas is chance**, and "a rider carries no chance" (the bible's row on the die).
- **Ignores Armour.** Plate stands on a tenth of tier one's slots, so the property pays seldom and
  its floor sits under the vanilla's; the tier's answers to plate are Exposed, and Purge for a
  buff's armour. Purge pays more seldom still by the same count (the frame's last lean), so the two
  are his to read by one test: this hole lifted, or Purge held to one gun. The Honey Badger's
  Chainsaw Claw is the tier's Ignores Armour as built (his, 20 November: "the armour pen from the
  claw is valuable").
- **Rapid, Instant and a granted reroll.** The action economy is gated (the bible's action-economy
  row) and a gate is an ask; own rerolls live in modules and passives.
- **A buff on every Frame.** Four Frames' worth from one entry is a bigger number, and a Barrier
  and a Ward go "one machine at a time" (the bible's Barrier and Ward row).
- **Cooling, regeneration and flat shield** are "something special" (the reboot's expectation);
  Cryo, cooling that only a hit on a marked body pays, is the tier's form.
- **Hot pieces** are his tier two's.

## The components

Every mark feeds the Baboon's Paradox (a rank's three times), and every rank piece the Badger's Ore
and the Echidna's needles; "For" names what else a piece feeds. "The trade" opens with the kind of
cost, and "Beside" names a tier-one chassis's own piece that does the job.

**Marks the squad cashes**

| Piece | Maker | Shape | Heat | Mark | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Ion Carbine | Kestrel | Direct 3 | 5 | Shocked | a hit now, and the next targeted hit on it doubled: the Slugthrower's 5 is 10 | a price, a point under the Carbine at its heat; and it never cashes its own, its riders landing after its hits | |
| Polarity Projector, as built | Aphelion | Direct, none | 2 | Shocked | the doubling from a Frame whose die has nothing better | its turn: no damage | |
| Lidar Painter | Kestrel | Indirect, none | 2 | 2 Exposed | one back-rank body opened to every Direct gun and its plate gone, this round and the next; the to-do's slottable Exposed, Kestrel's lean | its turn: no damage, and nothing where the body stands in front and bare | |
| Ranging Round | W&S | Indirect 1 | 3 | 2 Exposed | the artillery's spotting shot, a point with it | a price alone, a point of damage for a point of heat over the Painter; the Painter's twin: cut one | |
| Phonon Emitter | Aphelion | Indirect, none, cooldown 1 | 2 | 2 Brittle | one body made soft for strikes: +2 a hit this round, +1 the next | its turn and a cooldown: no damage, and dark the round after | |
| Enfilade Battery | W&S | Direct 1, Spread 1 | 4 | 1 Brittle | the front rank softened for every hit after it (the Airburst Shell's Brittle, kept on a rank) | a price, the Scattershot Coilgun and a point of heat | the Prairie Dog's Flakshot Spreader: 2 Brittle on a rank for 3 heat, a cooldown of 1, no damage |
| Tremor Stake | Minerva | Indirect, none, cooldown 1 | 2 | 1 Aftershock | every weapon hit on one body this round brings a hit of 2: the focus mark for many strikes | its turn and a cooldown; the Phonon's twin, weaker behind plate and gone at the Sprite's turn end: cut one | |

**Damage over time**

| Piece | Maker | Shape | Heat | Mark | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Blazethrower, as built | Arsenal | Direct 3 | 6 | 2 Ablate | a front body burned past its plate | late damage: 3 of its 6 land as the Sprite's turns end, after its blows, and are lost on a body that falls first | |
| Incendiary Shells | W&S | Indirect 2 | 5, from 4 | 2 Ablate | the same from the back | late damage, and a price: a point under the Blazethrower for the reach | |
| Pyre Mortar | Arsenal | Indirect 1, Spread 1 | 5 | 1 Ablate | a rank burned: each body takes 2 by its turn's end | late damage: little now, nothing to a big body | |

**Defence by a debuff**

| Piece | Maker | Shape | Heat | Mark | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Shotfire Rack, reshaped | Minerva | Indirect 1, Spread 1 | 5 | 1 Sapped | a rank's volley blunted before it lands: a third off three standard blows of 3 | almost no damage: it kills nothing, and a point off a big body's blow is little | the Baboon's Redshift Emitter: 1 Sapped and Purge 1 on one body for 1 heat |
| Inertial Damper | Aphelion | Indirect, none | 2 | 2 Sapped | a blow on every Frame cut by 2 on each: the squad's guard from one entry, where a Barrier covers one Frame from one blow | its turn: no damage; and against a blow on one Frame the Halo Projector takes the blow whole where this takes 2 of a big body's 10 to 16 | the Redshift Emitter, the same guard at half the stacks with a Purge |
| Dazzler Pod | Kestrel | Direct 2 | 4 | 2 Sapped | the front's heavy standard hit and its blow of 4 halved | a price, a point under the Rivet Gun; the Damper's twin: cut one | the Redshift Emitter |
| Concussion Shell | W&S | Indirect 2 | 5 | Disrupt | a telegraphed move knocked to the next, from either rank: the answer at the striker to a blow on every Frame (the bible's row on such blows) | a rider nothing on some bodies: the Ankle Mortar a point down on a Sprite of one move, and the next move is the Sprite's list's, sometimes the worse one | |
| Grapnel Beacon | Minerva | Indirect 1 | 4 | Lure | a back-rank Sprite's blows dragged onto the tank, where the basic's Lure reaches the front | a price, three heat over the Tomography Laser, and no Armoured to take the blow it draws | the Storm Petrel's Hardlight Pulse: an Indirect Lure for 3 heat that Hardens its Frame |

**Heat: cooling a hit pays for**

| Piece | Maker | Shape | Heat | Mark | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Condensate Beam | Aphelion | Direct 2 | 3 | 2 Cryo | the next Frame to hit it sheds 2 heat, so a hot gun fires for less; the to-do's slottable Cryo, Aphelion's lean | heat moved, never made: 3 on its own Frame for 2 off another's, and never its own | |
| Rime Array | Aphelion | Indirect 1, Spread 1 | 5 | 1 Cryo | a rank whose every body cools its hitter: a squad's gauges stretched | heat moved at a loss: 5 on its Frame for 3 off the squad's at the most; the Beam's twin: cut one | |

**Answers to a guard**

| Piece | Maker | Shape | Heat | Mark | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Anathema Lance | Arsenal | Direct 3 | 5 | Purge 2 | a guarded body's buffs stripped as it is hit: a Shield Wall's Armoured, a rally's Empowered; the to-do's Purge | a rider nothing on most bodies: the Rivet Gun a point of heat up wherever no buff stands, about a dozen of tier one's 80 foe types holding one | the Redshift Emitter's Purge 1 |
| Breacher Charge | Minerva | Direct 1, Spread 1 | 4 | Purge 1 | a front rank's shared guard stripped | the same rider on a gun with no floor; the Lance's twin: cut one | the Redshift Emitter's Purge 1 |

**Buffs, one Frame at a time**

| Piece | Maker | Shape | Heat | Mark | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Decoherence Veil, as built | Aphelion | itself or another | 0 | Ward | a telegraphed rider blocked before it lands, where the Microbot Swarm cleans after | its turn, and nothing against damage | |

**Hits paid another way**

| Piece | Maker | Shape | Heat | Cost | For | The trade | Beside |
|---|---|---|---|---|---|---|---|
| Plasma Arquebus, reshaped | Arsenal | Direct 5 | 3 | Volatile 2 | a big hit when heat is the fight's clock, paid from the battle's hull; the hit a Shocked body doubles | hull, which no reboot restores | |
| Overbored Rifle | Kestrel | Direct 4 | 3 | 2 Brittle on its own Frame | the Carbine two heat cooler, fragile and over-tuned | exposure: every blow on it this round +2 and the next +1, unless a Barrier or a Lure covers it, so it pays nothing behind cover and dearly in front | |

**The casher**

| Piece | Maker | Shape | Heat | For | The trade | Beside |
|---|---|---|---|---|---|---|
| Flechette Pod, as built | Kestrel | Direct 1 four times | 4 | four hits for every mark and passive that counts them (the Cassowary's Recoil, the Funnel-web's Vitriol, Brittle, Aftershock) | a point of plate stops it | |

Every component here runs on today's engine: its keywords are all built, a cooldown on a debuff
is the Flakshot Spreader's, and a weapon laying a status on its own Frame is the face's
`self_statuses` (the Stoker's Ablate on itself the same idea).

## From tier two, by his frame

Five pieces at tier two lay a mark and ask nothing, which his frame places at tier one. The bench
drafts no twin of them; each is his call, with Claude's lean on three.

| Piece | As built | What it is at tier one |
|---|---|---|
| Flak Cannon | W&S, Direct 3, 2 Brittle, 5 heat | the Brittle gun, as the Ion Carbine is the Shock gun |
| Stoker | W&S, Direct 3, 2 Ablate, 4 heat, 1 Ablate on its own Frame | the Blazethrower's burn paid in its own shield and hull where the Blazethrower pays in heat: a choice of two, no twin |
| Differentiation Probe | Aphelion, Indirect, Disrupt, 2 heat | the Disrupt paint |
| Aurora Lattice | Aphelion, 1 Primed on itself or another | the Ablate's buff form |
| Overcharge Coil | Kestrel, 2 Empowered on a Frame | sent up on his word (19 November: "send Coil to T2"), where his line of 10 December names Empowered a tier-one rider: his two lines give two answers, so the one question here |

## Today's tier-one finds

| Find | As built | Here | Why |
|---|---|---|---|
| Shotfire Rack | Minerva, Indirect 4, 5 heat | the rank sapper | the Ankle Mortar a point up, plain |
| Slugthrower | Minerva, Direct 4, 4 heat until 16 December | the twelfth basic, landed: Direct 5 for 5 heat on a cooldown of 2 | his, 15 December: "move slugthrower" |
| Plasma Arquebus | Arsenal, Direct 4, 5 heat | the hull-paid hit | the Carbine by another maker |
| Blast Door | Minerva, Barrier, cooldown 1 | cut | his, 15 December: "Cut blast door and jack"; as built the Halo Projector's twin, reshaped the Microbot Swarm's armour doubled |
| Shoring Jack | Minerva, 2 Armoured on itself, a basic until 16 December | retired | his, 15 December: "Cut blast door and jack"; out of the basics, and the Microbot Swarm's armour doubled |
| Blazethrower, Flechette Pod, Polarity Projector, Decoherence Veil | | as built | each a trick at a basic's price |
| Incendiary Shells | W&S, Indirect 2, 2 Ablate, 4 heat | at 5 heat | Indirect's point |
| Arc Fault Cannon | Kestrel, Direct 4, Chain 2, 5 heat | to tier two as built | Chain reads Shocked: one ask; the Ion Carbine is tier one's Shock gun |
| Overclocked Railgun, Transonic Rifle, Thermal Ray | Kestrel 8 for 11 and 5 for 7, W&S 6 for 9 | to tier two | they run hot; the Slugthrower is the cool 5 |
| Maxigun, Howitzer | W&S, Direct 2 three times for 4; Indirect 4, Spread 1, Penetrate 1, for 4 | to tier two at a hot price, or cut | the Twin Autoguns and the Airburst Rocket, bigger |
| Proximity Klaxon | Minerva, Indirect, Lure, Spread 1, 1 heat | out of tier one | a rank of Lure is a chassis's (his line) |
| Enfilade Beam, Airburst Shell | | landed 16 December as the Vulcan Beam and the Airburst Rocket | his basics |
| Retribution Thurible | Arsenal, planned | untouched | back in design on his word (15 November) |

## Claude's leans

Claude's, of 16 December, each on its piece's card and each his to mark against. With the cuts
the drafted 23 come to 14 (Minerva 2, Kestrel 4, W&S 1, Aphelion 4, Arsenal 3), one pair still
open, the Ion Carbine and the Polarity Projector; the leans on the five bring two down, the Stoker
for W&S and the Coil for Kestrel.

| Piece | Lean | Why |
|---|---|---|
| Ranging Round | cut | a price alone beside the Lidar Painter, which is the to-do's slottable Exposed |
| Tremor Stake | cut | the Phonon Emitter's job, a point a hit weaker behind plate and gone a round sooner; Brittle keeps the one body |
| Enfilade Battery | cut | the Prairie Dog's Flakshot Spreader on any die, with damage; Brittle on a rank stays the Prairie Dog's and the tier keeps the paint, and the Flak Cannon if it comes down |
| Phonon Emitter | keep, on its cooldown of 1 | the strongest paint here by the squad's hits, so the one a player fishes for; the cooldown is its price until a model reads it |
| Pyre Mortar | cut | one of five pieces that are a 1 with Spread 1 and a mark, and one of four that lay Ablate |
| Incendiary Shells | cut | the Blazethrower from the back at a price; Ablate keeps the front's gun, and the Stoker beside it |
| Stoker | down to tier one | its cost is a cost and no ask, and of another kind than the Blazethrower's: the same burn for 4 heat and its own shield, or for 6 heat and nothing. Turned round from 15 December, which read the two as twins |
| Inertial Damper | cut | its pair keeps the Dazzler Pod, which has a floor; 2 Sapped is half a standard blow and an eighth of a big body's, so the paint's turn is better spent on a Barrier |
| Shotfire Rack | keep | Sapped at its best: three standard blows a point lighter each, the guard against a horde that no Barrier is |
| Concussion Shell | keep | the one Disrupt, on a gun, its floor the Ankle Mortar a point down |
| Differentiation Probe | stays at tier two | a paint with no floor on the eleven small Sprites of one move: an ask |
| Rime Array | cut | one of the five; its pair keeps the single body, the Condensate Beam |
| Breacher Charge | cut | one of the five, and a seldom rider on a gun with no floor; its pair keeps the Anathema Lance |
| Anathema Lance | keep, the tier's one Purge | a gun with a floor is the form a seldom rider takes |
| Flechette Pod | cut | the basics own strikes now, the Twin Autoguns and the Positron Refractor |
| Overbored Rifle | keep | a cost of another kind than the Arquebus's: hull that is gone, or exposure a Barrier, a Lure or the back of the line covers. Turned round from 15 December, which read the two as twins |
| Plasma Arquebus | keep | with the Rifle the tier's big hits, what a Shocked body wants, at no hot price |
| Overcharge Coil | down to tier one | his line of 10 December is the later one and names Empowered, and the Ignition Primer is the tier's only Empowered without it |
| Decoherence Veil | keep | it blocks a rider before it lands and the Swarm cleans after: an overlap of two jobs |
| Fording Kit | up to tier two, or cut | it pays only on a battlefield with water in the way: one thing true, his frame's ask |
| Phase Lining | keep, as reshaped | drafted shield 6 for hull −4, a gain every fight for a cost paid once a battle, the shield being the fight's and the hull the battle's; heat −2 is a cost every fight, the gauge holding two 5s and no third 4 |
| Reactive Plates | keep | the shield sold for plate is a trade of kind: armour does nothing while a shield takes the blow whole. What it stacks to is the open question below |

## The modules

A tier-one module works anywhere: stats, or a rule on an event every fight brings. Three a maker;
the Arsenal, the capital's maker, has none at tier one (the modules' about line). Each rule line is
a draft to `docs/text_standard.md`.

| Module | Maker | Stats | Rule | For |
|---|---|---|---|---|
| Ablative Plating, as built | Minerva | hull 8, armour 1, move −1 | | the swarm's answer, slowly |
| Reactive Plates | Minerva | armour 1, shield −4 | | the swarm's answer bought with the big blow's: a shield two blows thinner, and plate under every blow past it |
| Bulkhead Seals | Minerva | hull 4 | Shield Broken: Gain 2 Armoured. | a broken shield's next blows met with armour |
| Boundary-layer Bleed, as built | Kestrel | | When {self} gains Heat: Gain 1 Shield. | the shield fed by its guns |
| Stripped Airframe | Kestrel | move +1, hull −6 | | the map's reach, fragile |
| Ignition Primer | Kestrel | | Skirmish Start: Gain 2 Empowered. | an opening punch: +2 a hit on its first turn, +1 on its second, strongest on strikes |
| Flak Skirt, as built | W&S | hull 6 | | staying power |
| Field Radiators, as built | W&S | heat 4 | | a shot more a gauge |
| Fording Kit | W&S | hull 4 | Water costs {self} 1 Move per hex. | a walker or a wheeled Frame through the water at a flyer's pace |
| Phase Lining, reshaped | Aphelion | shield 6, heat −2 | | the big blow's answer over a short gauge |
| Refractive Skin | Aphelion | shield −2 | When Hit: If Shield is up, −1 damage received. | the swarm's answer on the shield's side, so a shield lasts longer before a reboot; it bends "a shield takes no armour off" for one Frame, which is the trick |
| Coherence Buffer | Aphelion | shield 2 | Shield Broken: Cleanse {self}. | the riders a broken shield let through, shed |

Of the five new rules, the Ignition Primer's runs today (`on_skirmish_start`); a Shield Broken
trigger (the Bulkhead Seals, the Coherence Buffer), the Refractive Skin's cut on the shield's side
and the Fording Kit's water are new, each planned until built. The Susceptibility Tensor (Aphelion,
shield 4, +1 damage to a Sprite carrying any Debuff) reads a mark, his frame's tier-two ask: up,
his call. Set aside: a module that covers a reboot's bare turn (the reboot rule's "bare that
turn"), own rerolls (the Trim Tabs, tier two, as the action-economy row prices them), cooling and
regeneration (the reboot's).

## The stock dice

The foes' line's, 17 December, here on his word ("add this to the tier 1 bench artifact so it's
all in one place"). The deal of 16 December was a first pass ("I had just asked that session to
just best guess what each frame would want"; "It wasn't meant to be a set in stone thing"), and it
came out hot: six of the nine basic guns cost 5 heat, so 26 of the 39 gun entries dealt do, two
dice hold no gun under 5, and the Rivet Gun stands on two. His read: "that archetype is fine for
some frames, but not all frames should have the extreme between, oh, it has 2 hot pieces and 2 cold
pieces. Some of them just want 4 even heat pieces like the rivet gun."

Three kinds of die, Claude's reading and no rule. On a gauge of 12 a 4 fires three times before a
reboot and a 5 twice. **Steady**: guns at 4, a reboot every fourth turn. **Burst**: guns at 5, two
bigger shots and a reboot every third. **Hot and cold**: 5s beside a 3 or equipment, where the roll
decides the turn. Each Frame takes the kind its kit asks for. Four dice change and eight stand; the
gun entries at 5 heat come to 21 of 39 and the Rivet Gun to six entries on five dice. A gun's heat
is in brackets; equipment costs 0 or 1.

The heat maximum is the other half of a die's kind and is his to move with it ("we could change max
heat per chassis, as it's kind of randomly set right now"): ten Frames hold 12 and the Baboon and
the Macaque 14, no pass having set them. What a gauge holds before a shot overheats: 12 holds three
4s or two 5s; 13 a 5 and two 4s; 14 two 5s and a 4; 15 three 5s. So a point or two on a burst die's
maximum is a third shot, and a steady die at 12 gains nothing short of 16.

| Frame | Maker | Kind | Heat maximum | Today | Proposed | Why |
|---|---|---|---|---|---|---|
| Cassowary | W&S | Steady | 12 | Laser Carbine (5), Twin Autoguns (5), Halo Projector, Twin Autoguns (5), Slugthrower (5) | Rivet Gun (4), Twin Autoguns (5), Rivet Gun (4), Halo Projector, Slugthrower (5) | the revolver is the even-heat die: every chamber at 5 is a reboot every third shot on a die that never rolls. The chambers' order is open, the pieces swapped in place |
| Macaque | Aphelion | Steady | 14 | Laser Carbine (5), Positron Refractor (5), Twin Autoguns (5), Scattershot Coilgun (3) | Laser Carbine (5), Vulcan Beam (4), Vulcan Beam (4), Positron Refractor (5) | all beams, its theme; more weapon uses a gauge turn its offhand more often, and its gauge of 14 holds 5, 5 and 4 |
| Echidna | Minerva | Hot and cold | 12 | Scattershot Coilgun (3), Airburst Rocket (5), Slugthrower (5), Halo Projector | Scattershot Coilgun (3), Airburst Rocket (5), Rivet Gun (4), Halo Projector | its needles count Sprites hit, and one big hit on a cooldown does the least for them |
| Baboon | Aphelion | Hot and cold | 14 | Laser Carbine (5), Positron Refractor (5), Airburst Rocket (5), Halo Projector | Rivet Gun (4), Positron Refractor (5), Airburst Rocket (5), Halo Projector | its own pieces cost 0 and 1, so it is hot and cold already; 5, 5 and 4 fill its gauge of 14 |
| Wild Boar | Minerva | Steady | 12 | Rivet Gun (4), Slugthrower (5), Vulcan Beam (4), Scattershot Coilgun (3), Tomography Laser | no change | the steady die already |
| Skua | Kestrel | Steady | 12 | Vulcan Beam (4), Rivet Gun (4), Laser Carbine (5) | no change | a long fight's ramper wants many shots a gauge |
| Honey Badger | Minerva | Steady | 12 | Scattershot Coilgun (3), Vulcan Beam (4), Tomography Laser, beside its Claw (3) and Fragmenter (5) | no change | its Ore counts Sprites damaged, and both guns hit several |
| White Rhino | Minerva | Steady | 12 | Ankle Mortar (5), Vulcan Beam (4), Microbot Swarm, beside its Field (3) | no change | a control tank with little to fire |
| Storm Petrel | Kestrel | Burst | 12 | Laser Carbine (5), Airburst Rocket (5), Twin Autoguns (5), Vulcan Beam (4) | no change | heat is its shield: the Frame that wants hot pieces |
| Funnel-web | W&S | Burst | 12 | Twin Autoguns (5), Positron Refractor (5), Scattershot Coilgun (3), Ankle Mortar (5) | no change | it waits, then strikes; its Vitriol counts hits and these are the pieces of many |
| Clydesdale | W&S | Burst | 12 | one carriage Twin Autoguns (5), Laser Carbine (5), Ankle Mortar (5), Airburst Rocket (5); the other Tomography Laser, Microbot Swarm and two Halo Projectors | no change | the swap is its heat: a hot carriage and one that costs nothing |
| Prairie Dog | W&S | Hot and cold | 12 | Scattershot Coilgun (3), Positron Refractor (5), Halo Projector, beside its Flakshot (3) | no change | Brittle on a rank, then three strikes into it |

Against plate the deal changes nothing. Five of the nine basic guns hit for 2 or less, so by the
entries dealt armour 1 makes a body about 1.9 times its hit points to a stock squad, on this deal as
on the first, and armour 2 about 4.4 (a 3-point gun alone reads 1.5 and 3). Claude's lean: that is a
question the die asks, the Carbine, the Slugthrower, the Rivet Gun or the Ankle Mortar against
plate and the small hits against a swarm, so every die holds a hit of 3 or more; eleven do, the
Prairie Dog's leaning on its Brittle. The foes' line sizes a plated Sprite's hit points by the 1.9.

## Counts

Components: 23 drafted, 28 with the five from tier two, since his calls of 15 December took the
Blast Door and the Slugthrower off the bench. By maker, the five counted where they sit: Minerva 4, Kestrel 6,
W&S 6, Aphelion 8, Arsenal 4. Without them: 4, 5, 4, 6 and 4.
Six pairs are redundant on purpose, one of each to cut: the Lidar Painter and the Ranging Round,
the Phonon Emitter and the Tremor Stake, the Inertial Damper and the Dazzler Pod, the Condensate
Beam and the Rime Array, the Anathema Lance and the Breacher Charge, the Ion Carbine and the
Polarity Projector. One from each leaves 22 of the 28. The Blazethrower and the Stoker, and the
Plasma Arquebus and the Overbored Rifle, are no pairs: each two is one job at two kinds of cost.

Modules: 12, three a maker, four of them as built.

## Open, his

1. The cuts, and which of each pair, with Claude's leans on the cards.
2. The five from tier two, the Coil first.
3. "Runs hot" read as 7 heat or more on a tier-one Frame, which sends five of today's finds up.
4. The names, every one a working name; Enfilade is free for W&S since the Vulcan Beam.
5. Purge and the hole on Ignores Armour, read by one test: each pays on few of tier one's bodies,
   and the bench holds two Purge pieces where it drafts no Ignores Armour.
6. Standing armour past 2. The same module twice stacks (the rules' modules line), so the Ablative
   Plating twice is armour 3 on a heavy worker today, and the Reactive Plates reach it with no
   move lost, the standard blow being 3 and his ceiling for tier one's base armour 2 (the brief's
   section 5). Whether tier one's plates want a limit is his; the bench drafts none.
7. The paints' price: a cooldown of 1 on the two that add to every hit, placed without a run. A
   paint on a squad wants a model's read before its number is trusted.
8. The stock dice: each Frame's kind, its die and its heat maximum, the Cassowary's chambers'
   order, and whether every die holds a hit of 3 or more against plate.
9. Then the survivors as placeholders on the hangar's Components and Modules tabs, content with
   `"status": "planned"` where the engine lacks the rule, and a read over tier one's second battle.
