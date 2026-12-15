# The tier-one bench

Ryan's ask of 14 December, in chat: "draft a bench of tier 1 components and modules to fill out
our content. You can be broad and redundant, so that we have room to cut, but make sure every
piece you design has a purpose in mind and not just variations on numbers and shapes. We want
the available options to create meaningful build choice and that means that not every rider can
exist in every shape at every tier. Trade-offs create interesting choices." Nothing here is
content: the names are working names, the numbers placeholders, every piece his to cut. It takes
the place of the bench of 23 November (the foes' line brief's section 6, now in git), which was
priced on the initial pass's ladder.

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

- **Cool is 1 to 6 heat.** At a tier-one maximum of 12 a piece of 6 or less fits twice in a gauge
  and one of 7 or more once (`docs/measurements.md`, 14 December: on a die, heat is priced by the
  room left that nothing else can use). So "runs hot" is 7 or more on a tier-one Frame, tier two's,
  and a hot gun's home is a higher tier's larger gauge.
- **The twelve basics are the yardstick.** A find is a basic's shape with one trick at about a
  basic's efficiency, the trick priced in its rider's points (the brief's section 5: Shock 0.9,
  Expose 0.6, Brittle 1 0.5, a stack of Sap a point of hull, Cryo a fifth whatever its number).
- **Layers and cashers.** A layer puts a mark down; a casher hits many times (strikes) or hard (a
  big single hit) and is what a mark multiplies. At tier one no piece is both: a piece that lays
  and cashes is an engine, tier two's ask or three's build-around.
- **A mark comes in two forms.** A gun that hits and marks, its floor its damage; and a paint that
  only marks, 2 heat, Indirect where the mark is worth most on the back rank, its floor the mark.
  A die short of damage takes the gun; a squad with cashers takes the paint.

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
- **Ignores Armour.** Armour is rare at tier one, so the property pays seldom and its floor sits
  under the vanilla's; the tier's answers to plate are Exposed, and Purge for a buff's armour.
- **Rapid, Instant and a granted reroll.** The action economy is gated (the bible's action-economy
  row) and a gate is an ask; own rerolls live in modules and passives.
- **A buff on every Frame.** Four Frames' worth from one entry is a bigger number, and a Barrier
  and a Ward go "one machine at a time" (the bible's Barrier and Ward row).
- **Cooling, regeneration and flat shield** are "something special" (the reboot's expectation);
  Cryo, cooling that only a hit on a marked body pays, is the tier's form.
- **Hot pieces** are his tier two's.

## The components

Every mark feeds the Baboon's Paradox (a rank's three times), and every rank piece the Badger's Ore
and the Echidna's needles; "For" names what else a piece feeds.

**Marks the squad cashes**

| Piece | Maker | Shape | Heat | Mark | For | The trade |
|---|---|---|---|---|---|---|
| Ion Carbine | Kestrel | Direct 3 | 5 | Shocked | a hit now, and the next targeted hit on it doubled: the twelfth's 5 is 10 | a point under the Carbine at its heat, and it never cashes its own |
| Polarity Projector, as built | Aphelion | Direct, none | 2 | Shocked | the doubling from a Frame whose die has nothing better | no damage |
| Lidar Painter | Kestrel | Indirect, none | 2 | 2 Exposed | one back-rank body opened to every Direct gun and its plate gone, this round and the next; the to-do's slottable Exposed, Kestrel's lean | no damage |
| Ranging Round | W&S | Indirect 1 | 3 | 2 Exposed | the artillery's spotting shot, a point with it | the Painter's twin: cut one |
| Phonon Emitter | Aphelion | Indirect, none | 2 | 2 Brittle | one body made soft for strikes: +2 a hit this round, +1 the next | no damage |
| Enfilade Battery | W&S | Direct 1, Spread 1 | 4 | 1 Brittle | the front rank softened for every hit after it (the Airburst Shell's Brittle, kept on a rank) | the Scattershot Coilgun and a point of heat |
| Tremor Stake | Minerva | Indirect, none | 2 | 1 Aftershock | every weapon hit on one body this round brings a hit of 2: the focus mark for many strikes | the Phonon's twin, weaker behind plate and gone at the Sprite's turn end: cut one |

**Damage over time**

| Piece | Maker | Shape | Heat | Mark | For | The trade |
|---|---|---|---|---|---|---|
| Blazethrower, as built | Arsenal | Direct 3 | 6 | 2 Ablate | a front body burned past its plate | its heat |
| Incendiary Shells | W&S | Indirect 2 | 5, from 4 | 2 Ablate | the same from the back | Indirect's point of heat |
| Pyre Mortar | Arsenal | Indirect 1, Spread 1 | 5 | 1 Ablate | a rank burned: each body takes 2 by its turn's end | little now, nothing to a big body |

**Defence by a debuff**

| Piece | Maker | Shape | Heat | Mark | For | The trade |
|---|---|---|---|---|---|---|
| Shotfire Rack, reshaped | Minerva | Indirect 1, Spread 1 | 5 | 1 Sapped | a rank's volley blunted before it lands | almost no damage |
| Inertial Damper | Aphelion | Indirect, none | 2 | 2 Sapped | one heavy hitter's blows cut by 2 whichever Frame they strike: the squad's guard from one entry, where a Barrier covers one Frame from one blow | no damage |
| Dazzler Pod | Kestrel | Direct 2 | 4 | 2 Sapped | the front's heavy hitter hit and blunted | a point under the Rivet Gun; the Damper's twin: cut one |
| Concussion Shell | W&S | Indirect 2 | 5 | Disrupt | a telegraphed move knocked to the next, from either rank: the answer at the striker to a blow on every Frame (the bible's row on such blows) | a point under the Ankle Mortar, and nothing on a Sprite of one move |
| Grapnel Beacon | Minerva | Indirect 1 | 4 | Lure | a back-rank Sprite's blows dragged onto the tank, where the basic's Lure reaches the front | three heat over the Tomography Laser, and no Armoured |

**Heat: cooling a hit pays for**

| Piece | Maker | Shape | Heat | Mark | For | The trade |
|---|---|---|---|---|---|---|
| Condensate Beam | Aphelion | Direct 2 | 3 | 2 Cryo | the next Frame to hit it sheds 2 heat, so a hot gun fires for less; the to-do's slottable Cryo, Aphelion's lean | a point under the Rivet Gun |
| Rime Array | Aphelion | Indirect 1, Spread 1 | 5 | 1 Cryo | a rank whose every body cools its hitter: a squad's gauges stretched | little damage; the Beam's twin: cut one |

**Answers to a guard**

| Piece | Maker | Shape | Heat | Mark | For | The trade |
|---|---|---|---|---|---|---|
| Anathema Lance | Arsenal | Direct 3 | 5 | Purge 2 | a guarded body's buffs stripped as it is hit: a Shield Wall's Armoured, a regrowth; the to-do's Purge | a point of heat over the Rivet Gun, and the Purge is nothing where no buff stands |
| Breacher Charge | Minerva | Direct 1, Spread 1 | 4 | Purge 1 | a front rank's shared guard stripped | the Scattershot and a point of heat; the Lance's twin: cut one |

**Buffs, one Frame at a time**

| Piece | Maker | Shape | Heat | Mark | For | The trade |
|---|---|---|---|---|---|---|
| Blast Door, reshaped | Minerva | another Frame | 0 | 2 Armoured | a partner held against a swarm, or through its reboot's bare turn; the Wild Boar's Juggernaut when it goes first | never on itself; the Halo's Barrier answers the one big blow, this the many small |
| Decoherence Veil, as built | Aphelion | itself or another | 0 | Ward | a telegraphed rider blocked before it lands, where the Microbot Swarm cleans after | nothing against damage |

**Hits paid another way**

| Piece | Maker | Shape | Heat | Cost | For | The trade |
|---|---|---|---|---|---|---|
| Slugthrower, reshaped | Minerva | Direct 3 | 5 | none | 1 Armoured on its own Frame: the front gun that blunts the swarm's reply | a point of heat over the Rivet Gun |
| Plasma Arquebus, reshaped | Arsenal | Direct 5 | 3 | Volatile 2 | a big hit when heat is the fight's clock, paid from the battle's hull | hull, which no reboot restores |
| Overbored Rifle | Kestrel | Direct 4 | 3 | 2 Brittle on its own Frame | the Carbine two heat cooler, fragile and over-tuned | every blow on it this round +2 and the next +1, unless a Barrier or a Lure covers it |

**The casher**

| Piece | Maker | Shape | Heat | For | The trade |
|---|---|---|---|---|---|
| Flechette Pod, as built | Kestrel | Direct 1 four times | 4 | four hits for every mark and passive that counts them (the Cassowary's Recoil, the Funnel-web's Vitriol, Brittle, Aftershock) | a point of plate stops it |

Every component here runs on today's engine: its keywords are all built, a weapon laying a status
on its own Frame is the face's `self_statuses` (the Stoker's Ablate on itself the same idea), and a
buff aimed at another Frame alone is the `ally` target.

## From tier two, by his frame

Five pieces at tier two lay a mark and ask nothing, which his frame places at tier one. The bench
drafts no twin of them; each is his call.

| Piece | As built | What it is at tier one |
|---|---|---|
| Flak Cannon | W&S, Direct 3, 2 Brittle, 5 heat | the Brittle gun |
| Stoker | W&S, Direct 3, 2 Ablate, 4 heat, 1 Ablate on its own Frame | the Blazethrower's cooler twin, its cost a cost and no ask: cut one |
| Differentiation Probe | Aphelion, Indirect, Disrupt, 2 heat | the Disrupt paint |
| Aurora Lattice | Aphelion, 1 Primed on itself or another | the Ablate's buff form |
| Overcharge Coil | Kestrel, 2 Empowered on a Frame | sent up on his word (19 November: "send Coil to T2"), where his line of 10 December names Empowered a tier-one rider: the one question here |

## Today's tier-one finds

| Find | As built | Here | Why |
|---|---|---|---|
| Shotfire Rack | Minerva, Indirect 4, 5 heat | the rank sapper | the Ankle Mortar a point up, plain |
| Slugthrower | Minerva, Direct 4, 4 heat | the gun that arms its Frame | the Carbine a point cooler, plain |
| Plasma Arquebus | Arsenal, Direct 4, 5 heat | the hull-paid hit | the Carbine by another maker |
| Blast Door | Minerva, Barrier, cooldown 1 | Armoured on a partner | the Halo Projector's entry twice |
| Blazethrower, Flechette Pod, Polarity Projector, Decoherence Veil | | as built | each a trick at a basic's price |
| Incendiary Shells | W&S, Indirect 2, 2 Ablate, 4 heat | at 5 heat | Indirect's point |
| Arc Fault Cannon | Kestrel, Direct 4, Chain 2, 5 heat | to tier two as built | Chain reads Shocked: one ask; the Ion Carbine is tier one's Shock gun |
| Overclocked Railgun, Transonic Rifle, Thermal Ray | Kestrel 8 for 11 and 5 for 7, W&S 6 for 9 | to tier two | they run hot; the twelfth is the cool 5 |
| Maxigun, Howitzer | W&S, Direct 2 three times for 4; Indirect 4, Spread 1, Penetrate 1, for 4 | to tier two at a hot price, or cut | the Twin Autoguns and the Airburst Rocket, bigger |
| Proximity Klaxon | Minerva, Indirect, Lure, Spread 1, 1 heat | out of tier one | a rank of Lure is a chassis's (his line) |
| Enfilade Beam, Airburst Shell | | the Vulcan Beam and the Airburst Rocket | his basics |
| Retribution Thurible | Arsenal, planned | untouched | back in design on his word (15 November) |

The Shoring Jack, out of the basics, is the Blast Door's form on itself; his call whether it stays
as a find.

## Overlaps since the draft

Claude's leans of 15 December, his to mark, read over the bench once the Microbot Swarm took 1
Armoured beside its Cleanse (his call that day). Each names a piece that does another's job, a
basic's or a drafted piece's, and which of the two goes.

| Piece | Lean | Why |
|---|---|---|
| Blast Door | cut | the Swarm's armour doubled and never on itself, and the Swarm gives the Wild Boar its Juggernaut too |
| Shoring Jack | retire | the Swarm's armour doubled, on itself |
| Slugthrower | cut the reshape | its 1 Armoured on its own Frame rides two basics now, the Tomography Laser's and the Swarm's; its name is free for the twelfth basic, his call |
| Pyre Mortar | cut | one of five pieces that are a 1 with Spread 1 and a mark, and one of four that lay Ablate; the rank form stays on Brittle and Sapped (the Enfilade Battery, the Shotfire Rack) |
| Rime Array | cut | one of the same five; its pair keeps the single body, the Condensate Beam |
| Breacher Charge | cut | one of the same five; its pair keeps the single body, the Anathema Lance |
| Incendiary Shells | cut | the Blazethrower from the back; Ablate keeps one shape at tier one, the front's |
| Stoker | stays at tier two | the Blazethrower's cooler twin, so its pair keeps the Blazethrower |
| Flechette Pod | cut | the basics own strikes now, the Twin Autoguns and the Positron Refractor |
| Overbored Rifle | cut | the Plasma Arquebus's twin, a big hit for 3 heat paid another way; the Arquebus stays, the Arsenal being the thinnest maker |
| Decoherence Veil | keep | it blocks a rider before it lands and the Swarm cleans after: an overlap of two jobs |

With these the drafted 25 come to 17 before the four pairs still open (Minerva 3, Kestrel 3, W&S 3,
Aphelion 5, Arsenal 3), and every Kestrel piece left sits in one of those pairs, so which side of
each goes is still what evens the makers.

## The modules

A tier-one module works anywhere: stats, or a rule on an event every fight brings. Three a maker;
the Arsenal, the capital's maker, has none at tier one (the modules' about line). Each rule line is
a draft to `docs/text_standard.md`.

| Module | Maker | Stats | Rule | For |
|---|---|---|---|---|
| Ablative Plating, as built | Minerva | hull 8, armour 1, move −1 | | the swarm's answer, slowly |
| Reactive Plates | Minerva | armour 1, shield −4 | | the swarm's answer bought with the big blow's |
| Bulkhead Seals | Minerva | hull 4 | Shield Broken: Gain 2 Armoured. | a broken shield's next blows met with armour |
| Boundary-layer Bleed, as built | Kestrel | | When {self} gains Heat: Gain 1 Shield. | the shield fed by its guns |
| Stripped Airframe | Kestrel | move +1, hull −6 | | the map's reach, fragile |
| Ignition Primer | Kestrel | | Skirmish Start: Gain 2 Empowered. | an opening punch: +2 a hit on its first turn, +1 on its second, strongest on strikes |
| Flak Skirt, as built | W&S | hull 6 | | staying power |
| Field Radiators, as built | W&S | heat 4 | | a shot more a gauge |
| Fording Kit | W&S | hull 4 | Water costs {self} 1 Move per hex. | a walker or a wheeled Frame through the water at a flyer's pace |
| Phase Lining | Aphelion | shield 6, hull −4 | | the big blow's answer over a light hull |
| Refractive Skin | Aphelion | shield −2 | When Hit: If Shield is up, −1 damage received. | the swarm's answer on the shield's side, so a shield lasts longer before a reboot |
| Coherence Buffer | Aphelion | shield 2 | Shield Broken: Cleanse {self}. | the riders a broken shield let through, shed |

Of the five new rules, the Ignition Primer's runs today (`on_skirmish_start`); a Shield Broken
trigger (the Bulkhead Seals, the Coherence Buffer), the Refractive Skin's cut on the shield's side
and the Fording Kit's water are new, each planned until built. The Susceptibility Tensor (Aphelion,
shield 4, +1 damage to a Sprite carrying any Debuff) reads a mark, his frame's tier-two ask: up,
his call. Set aside: a module that covers a reboot's bare turn (the reboot rule's "bare that
turn"), own rerolls (the Trim Tabs, tier two, as the action-economy row prices them), cooling and
regeneration (the reboot's).

## Counts

Components: 25 drafted, 30 with the five from tier two. By maker, the five counted where they sit:
Minerva 6, Kestrel 6, W&S 6, Aphelion 8, Arsenal 4. Without them: 6, 5, 4, 6 and 4.
Seven pairs are redundant on purpose, one of each to cut: the Lidar Painter and the Ranging Round,
the Phonon Emitter and the Tremor Stake, the Inertial Damper and the Dazzler Pod, the Condensate
Beam and the Rime Array, the Anathema Lance and the Breacher Charge, the Blazethrower and the
Stoker, the Ion Carbine and the Polarity Projector. One from each leaves 23 of the 30, so which
side of each pair goes is also what evens the makers.

Modules: 12, three a maker, four of them as built.

## Open, his

1. The cuts, and which of each pair, with Claude's leans of 15 December on the overlaps since the
   draft.
2. The five from tier two, the Coil first.
3. "Runs hot" read as 7 heat or more on a tier-one Frame, which sends five of today's finds up.
4. The names, every one a working name; Enfilade is free for W&S since the Vulcan Beam.
5. The Shoring Jack as a find, or retired with the basics' change; Claude leans retired.
6. Then the survivors as placeholders on the hangar's Components and Modules tabs, content with
   `"status": "planned"` where the engine lacks the rule, and a read over tier one's second battle.
