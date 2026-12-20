# Chassis powers in place of the commander's: a proposal

Ryan's direction of 20 December, from his play: much of the game's jank comes from "designing
features INTO the randomness - the die", which kills the power fantasy, while the chassis he
enjoys most make him "optimize the die to the situation and powers, not try and play around the
die". His answer has three parts:

- every chassis gets a power the player activates;
- the powers take the commander's place, on screen and in the game;
- the turn finishes its rerolls first, as Slice and Dice's does.

Before the reroll count moves, he asked for a look at how easily each chassis reaches its fantasy:
section 2. His words carry his name and the day; everything else is Claude's for him to move.
Nothing here is built. The commander's powers, the two rerolls and the turn stand as
`docs/rules.md` has them.

## 1. Ryan's words, 20 December

- **Rerolls**: "I wonder about going back up to 3 rerolls. Even with the commander powers it
  feels like battles drag just because I can't find a gun. That can be mitigated by builds but
  not at tier 1 with stock chassis. I could see 2 rerolls being a difficulty modifier later on."
  "However, before making that change: I want to look at the ease at which each chassis reaches
  its fantasy level."
- **His three reads**:
  - The Storm Petrel: "I basically never notice hardened light or the heat into shield
    mechanism. It's fights just kind of go spend-spend-reboot and hopefully one of those is the
    hardlight lure."
  - The Echidna: "I'm not really playing around the chain impact. It kind of guides my play but
    most things die before it matters (would be different in higher tiers, but still hard to
    play around)."
  - The Clydesdale: "I never manage to find the changeover when it matters."
- **The diagnosis**: "a lot of our stuff is janky because we're designing features INTO the
  randomness - the die, and that's killing the power fantasy. At the end of the day, we're still
  at the mercy of the die, so we're still just Slice and Dice with a ton of unnecessary layers on
  top." "The most satisfying chassis to me are the ones that make me try to optimize the die to
  the situation and powers, not try and play around the die. The macaque, the skua, etc. And at
  the end of the day, that's how I want our game to play."
- **The direction**: "I was opposed to non die-drag inputs, as I was trying to keep things
  streamlined, but considering the impact of commander powers, I've changed my mind. I think we
  give each chassis an activatable ability." "I want to get rid of commander powers. They worked,
  but chassis powers will take that place, even so much as possibly giving them exact copies of
  the commander powers even, if it calls for it. The chassis powers can take their place in the
  UI, either above or below the dice row."
- **Rerolls first**: "That means Reroll has to move, too. I'm curious about, now that we've
  purged the randomness mid-turn, if we can match the Slice and Dice flow of finishing rerolls
  first. I know that probably breaks a few things. But it might help to break up the decision
  making."

## 2. The look: how each chassis reaches its fantasy

Read from each live chassis's stock die, its passive and its branches, against the odds below.
This is reasoned, not measured. His three reads above are play, and they outrank it. The bots
could measure how often each key piece is used per fight, if a number is wanted later.

**The odds of one named entry.** The team spends every reroll fishing for it, with the other dice
locked. A reroll lands on any entry but the one showing.

| Entries on the die | 2 rerolls | 3 rerolls |
|---|---|---|
| 4 | 67% | 78% |
| 5 | 55% | 66% |
| 6 | 47% | 57% |

- Two machines each fishing for their own entry on five-entry dice: 30% at two rerolls, 44% at
  three.
- Either of two named entries on a six-entry die: 76% and 86%.
- A third reroll lifts a fantasy that hangs on one entry by about ten points, so it stays near a
  coin flip either way. The count is a tempo dial; it is not the fix for that kind of fantasy.

The 28 chassis fall into four kinds. Rides the die and Waits on one entry carry his own examples.

### Rides the die: every spend feeds the fantasy, and the choice is how to use what shows (15)

- **Macaque** (tier one; his example): every weapon takes the offhand in turn (Rifle, Sword,
  Shield), so the choice each turn is which weapon meets which offhand. Four of its five entries
  are weapons.
- **Skua** (tier one; his example; its branches wait on Kestrel's tier one): the first weapon to
  deal damage each round adds a Ricochet, and every Ricochet makes each later weapon hit again.
  The Hypersonic Swoop is Rapid. The ramp is certain; the choice is where to focus it.
- **Honey Badger** (tier one): all five entries are weapons. Each foe a spend damages adds an Ore,
  and three Ore (one cleave can do it) is +1 Armour for the fight. It arrives in a round or two
  and never decays, so after that the fantasy asks for no further choice.
- **White Rhino** (tier one): the Drone attaches to the hardest-hitting foe by itself each round.
  Any of its three hitting entries then lures that foe. Every round, with no wait.
- **Funnel-web** (tier one): any weapon on a foe not aimed at it lays Vitriol, and the intents
  show which foes those are, so the choice is the target. Vitriol takes a share of current HP, so
  it shows on elites and bosses rather than fodder.
- **Cassowary** (tier one): every roll adds Spun Up, and six of it doubles a shot. Rebuilt on 19
  December and waiting on his play test.
- **Kite** (tier two; its branches wait on Kestrel's tier one): double damage on an untouched foe,
  and a kill refills its shield. The choice is opening before the team touches anything.
- **Buzzard** (tier two): every weapon spends 2 shield for +2 damage, and every fall gives 2 back.
  It is paid unasked, so it is always reached and carries no choice of its own.
- **Nemesis** (tier two): hits and spends heat it, and at maximum heat it gains Rage. Reached by
  mid-fight.
- **Puffin** (tier two): three of its five entries are equipment that takes an ally's heat.
- **Cottonmouth** (tier two): every weapon fires as the drum. The choice is the target's rank.
- **Whip Scorpion** (tier two): heat scales every weapon. The choice is how hot to run, with the
  Death Ray as its reboot.
- **Swift** (tier two; waits on Kestrel's tier one): two uses a round, and the die turns for it.
- **Giant Sloth** (tier three): every roll adds Power, and every buff two.
- **Musk Ox** (tier three; its rework waits): ammo in place of heat on every weapon.

### Waits on one entry: the fantasy hangs on one piece showing when it matters (8)

- **Clydesdale** (tier one; his read): the swap is the Changeover, one entry in five, so about 55%
  of rounds with both rerolls on it, and less when it matters. Workhorse II puts the swap on any
  first spend, so the fantasy arrives with that branch, at its second step.
- **Storm Petrel** (tier one; his read): the shield from heat fires on every spend. Every entry
  heats about the same, though, so the passive carries no choice and goes unnoticed. The tank half
  is the Hardlight Pulse alone: drawing fire, and Hardened Light, which only the Pulse grants. It
  is one entry in five, his "hopefully one of those is the hardlight lure".
- **Wild Boar** (tier one): Juggernaut needs Barrier or Armoured. That comes from its Breaching
  Plow (one in six, about 47% of rounds) or from a teammate's Halo or Jack spent on it. It is
  needed every round, since Armoured goes at turn start; Unbreakable I keeps a third.
- **Prairie Dog** (tier one): its damage cut needs Brittle on the attacker, which only the
  Flakshot Spreader lays (one in four, about 67%), its cleave spreading it. Half its fantasy is
  the map's and always on.
- **Polar Bear** (tier two; its branches are next): Sealed needs the Shoring Jack spent on itself,
  and Cryo needs the Cryo Flinger. That is two entries of five, both in one round about 30% of the
  time.
- **Stingray** (tier two; its branches are next): its weapons lay no status, so the amplifier
  needs the Lance or the Halo (two of six). It also needs them late in the turn, once the heat has
  built.
- **Ammit** (tier three; its pitch waits): every fall adds Essence. Spending it is the
  Quintessence Tap, one in six, on a cooldown of 3.
- **Lammergeier** (tier three): every spend leaves Mines. Gathering them is the Lorentz Contractor,
  one in six.

### Slow payoff: every spend feeds it, but it pays at a count tier one's fights end before (2)

- **Echidna** (tier one; his read): needles ride every spend, and cleaves lay several. The bolt
  needs three in one foe, though, and tier-one fodder (3 to 6 effective HP) falls first, his "most
  things die before it matters". Punishing an attacker needs the foes to hit it, which is the
  Tether's lure, one in five.
- **Baboon** (tier one, its tier still open): any debuff the team lays adds a Paradox, but the
  stun comes at five on one foe. Its own die lays one debuff, the Redshift Emitter's Sap, so with
  a team that lays few the foe falls first.

### Off the die (3)

- **Dingo** (tier two): its passive is the map's (it moves and acts twice).
- **Mole** (tier two): the Burrow is its reboot, a choice. Once under, its die rolls the Inertia
  Drill alone, so the Drill fires when the player chooses to surface.
- **Giant Petrel** (tier three): its fantasy is the reroll economy itself: banking rerolls,
  granting them, and buying an ally's second act. A rerolls-first turn rewrites it (section 3).

### What the look says

The fifteen that ride put their passive on every spend. The best of them, his two examples, also
hang a choice on it each turn: the order of the weapons, or the target. The rest fall short in
three ways:

- **One entry**: the fantasy is one piece showing when it matters (the Clydesdale, the Petrel's
  tank half, the Wild Boar, and five more). Two or three rerolls leave it between about half the
  rounds and three in four, before "when it matters".
- **No choice**: the passive fires on every spend but asks nothing, so the player stops seeing
  it. This is the Petrel's shield, his "never notice"; the Buzzard's spend and the Badger's
  filled hopper are the same shape.
- **A late count**: the payoff waits for a count that tier-one fights end before (the Echidna's
  third needle, the Baboon's fifth Paradox).

A power answers each shape in its own way:

- For one entry, it puts that piece in the player's hand, at a price.
- For no choice, the power spends what the passive makes, so the passive becomes fuel the player
  watches.
- For a late count, it cashes the count early, so the player builds toward the moment of
  spending it.

## 3. What still rolls mid-turn

Rolls still land mid-turn, whatever the turn's order:

- **Rapid** rolls its die again after the spend, and the machine acts again. Eight live pieces carry
  it: the Pulse Vacillator (a find), the Mole's Inertia Drill, the Wild Boar's Breaching Plow,
  the Macaque's Aile Booster, the Cassowary's Negentropy Spinner, the Musk Ox's Quick Reload, the
  Skua's Hypersonic Swoop and the Giant Petrel's Immelmann Booster.
- **Instant** rolls like the opening roll: the Clydesdale's Changeover.
- **Granted rerolls** arrive mid-turn:
  - the Reveille Horn (the Swallowtail's, back in design);
  - the Immelmann Booster;
  - the Spindrift Salvo's kill;
  - the Clydesdale's Versatile II (one at turn start);
  - the Cassowary's Quickdraw I;
  - the Trim Tabs module.
- The **Giant Petrel** banks the unspent ones into the next round.

In a rerolls-first turn, Rapid's and Instant's rolls still land mid-turn, after the roll phase.
Claude's lean: they stay as random upside the player cannot reroll, a gift and not a decision. A
granted reroll needs a home of its own (question 4).

What rerolls-first changes:

- **What goes**: the reroll after a spend's result (a kill, a Lure that moves an intent).
- **What it gains**:
  - the two decisions split, his point: build the hand, then play it;
  - the reroll stops sealing the spends before it (the controls row keeps Reroll far from Undo
    for that reason);
  - the undo's floor becomes the roll phase's end.
- **Fits as it is**:
  - the Cassowary steps its cylinder in the roll phase, a chamber and a Spun Up a reroll;
  - the Giant Sloth's Power still comes a roll;
  - the Giant Petrel's bank still carries what the phase left unspent.

## 4. The questions only Ryan can answer

1. **A power's price.** The options:
   - free, on top of the die: four more acts a round against the commander's one or so, so the
     foes' sizing moves with it;
   - in place of its machine's die that round: a face the player can always choose, with no
     action added;
   - paid in the chassis's own count (heat, shield, Ore, needles, Paradox, Essence, Mines,
     Momentum), so the passive becomes the fuel;
   - a cooldown, as the commander's.

   Claude's lean: its own count where the chassis has one, a cooldown where it has none.
2. **The piece the fantasy hangs on.** Does it leave the die to become the power (the Changeover,
   the Hardlight Pulse, the Breaching Plow), or does the power stand beside it?
   - Leaving shrinks the die, which makes every other entry likelier, the guns included: one entry
     in five becomes one in four. That answers some of "can't find a gun".
   - The Integrated pieces that already ride the die (the Aile Booster, the Swoop) would stay.
3. **One power a chassis, or a choice?** A power could be fixed, grown by the branches, or picked
   from a short list in the hangar. The briefing's pick and the commander unlocks of meta
   progression go with the commander.
4. **A rerolls-first turn.**
   - May a power be used in the roll phase? One that sets a die, a Direct Order copy, belongs there.
   - Does a reroll granted mid-turn spend at once on its own die, or bank to the next roll phase?
     Banking makes the Giant Petrel's whole kit a supplier for next round.
5. **The reroll count.** Set it after the powers, since they change what rerolls are for?
   Direct Order was the commander layer's answer to finding a set-up piece (3 December). The
   powers answer that for each chassis's own pieces. A third reroll is one answer for a build's
   found pieces, which no chassis power covers.

## 5. What the change touches

These costs are for planning, not argument (sunk costs never count):

- **Content**: `content/commander.json`'s seventeen powers; a power on each live chassis, with its
  shown text, which is Ryan's to write.
- **The engine**:
  - the commander layer in `sim/skirmish.gd`: its powers, cooldowns and targets;
  - a power on each machine;
  - the turn's two phases, with the reroll's seal and the undo's floor.
- **The screen**:
  - the commander's strip, and Reroll's place between its powers;
  - the briefing's pick;
  - the controls row the player sets.
- **The runner**: `--powers`, the planner's and the policies' reading of powers, the to-do's
  "powers' read" line, and the bible's Pin Down row.
- **Saves**: the commander's loadout.
- **The bible's commander rows**: the layer of 3 December, the strip, a power that sets a die,
  the controls, the briefing's pick and the pinned Pin Down row. Also `docs/rules.md`'s
  commander section and its turn order.
- **Words**: the Giant Sloth's resource is named Power already, so a chassis power wants a name
  of its own.
- **The foes' line**: tier one's sizing reads what the squad deals. Ryan's effective-HP targets
  of 9 December came from play with the commander's powers, so the sizing reads again once the
  powers are in.

## 6. The order of work, Claude's lean

1. Ryan's answers to section 4.
2. The tier-one twelve's powers drafted in chat, his three first.
3. The engine and the screen: powers in, rerolls first, the commander out, the runner reading
   the new turn.
4. The reroll count, read on the new turn.
5. Tier one's foes sized against it.
