# Mechanics audit, the second sweep, 25 December

Ryan's ask of 24 December: "I'd like the code audit, and the mechanics review, but taking in the
new direction as locked." This is the mechanics review: every line of `docs/rules.md` and every
piece's gameplay text held against the engine. The code audit is `docs/campaign_audit.md`.

It takes the place of the first sweep's list (25 October, eleven findings open on 17 November; the
long form is `git show cc446826:docs/mechanics_audit.md`). What is left of those is below under its
old number, which code comments cite: 14, 18, 20, 41 and 42. The new findings number on from 43.

Read from main at `7c7ce9c4`. Twenty-two readers took the rules a section each, thirteen the shown
text (the components, the modules, the statuses' and keywords' tips, the Sprites' moves, the
chassis), and one played fights against the preview and UNDO, all by small fights run on the real
content. Twenty-four of them were stopped by a usage limit before they wrote up: what they had run
was recovered, and Claude checked every finding against the code before it was built or listed. Read
lightly, and so the likeliest to hide something: the bot (`sim/policy.gd`), half of
`skirmish_screen.gd`, and the map's drawing (`battle_map_view.gd`, `map_3d.gd`). Left out: the
Sprites' codexes on Ryan's word, and the commander's powers with the direction.

"The new direction as locked" was read so: nothing is raised on what it replaces (the commander's
layer, the mid-turn reroll, Rapid and Instant as they run, a kit ahead of its chassis's pass);
everything else is judged against the game as it will be; and what only makes sense under today's
turn is listed for the trial's session, at the foot.

A **Question** is Ryan's call, with Claude's lean; a **Chassis** line waits for that chassis's pass;
**Latent** is wrong and reached by nothing in content yet. The file retires once its questions are
answered and the rest is struck, built or a task.

## Where it stands

Every mismatch the records settle is fixed on `claude/eager-thompson-mv9stk`, each bug with a test
that failed first. No balance number moved. What played wrong:

- **Swallowed.** The die of a Frame out of play still rolled, so the Giant Sloth, the Cassowary and
  the Nemesis gained while they were gone; a Frame came back a round short on every cooldown and
  timed buff; a swallow could take the last Frame in the fight; and the Wild Boar, immune to every
  debuff, could be swallowed.
- **Stuns, splits and falls.** A stun on a Sprite that had only just stood up (a split's half, a
  riser) was spent on a turn it never had. A Sprite its own blow's bolt felled went on striking.
- **Guarded.** Chain's ping and the Sonic Needles' bolt took HP off a core nothing else could hurt.
- **The reboot.** The Giant Petrel's Booster gave a rebooting Frame its turn back. The Whip
  Scorpion's REBOOT never read DEATH RAY or CANCEL. Hardened Light laid on a broken shield outlived
  the reboot.
- **The Sprites' moves.** Five readied themselves to rise when they were ready already, and lost the
  turn. A summon that follows another move was picked with the field full. A hunter weighed a Frame's
  shield as its last fight had left it, a number no screen shows.
- **Tiers.** A part that grew back, a rider called back and the Astromancer's orbs stood at tier
  one's numbers in a fight of a higher tier (The foes' line, below).
- **The battlefield.** After the Rupture the pressure's clock could stick full; a tear could open on
  another tear and send twice; now and then a pack opened its walk from the wall and struck it on the
  first turn. A plan of several waypoints, cancelled, stood its Frame partway along.
- **The words.** The log said an immune Frame gained what it was immune to; a burn that rounds down
  to nothing told as Hull lost, and paid as it; three tips and two modules promised what the engine
  does not do; the Clydesdale's incoming mark was always Alpha's.

The rules' text was gone through line by line with it: some seventy places said what the game had
stopped doing, or left out what it does. The lines that say a rule for the first time are under
Rules a session wrote.

## Questions, Ryan's call

**43. The finale deals more than its eight slots hold.** With a final won, a boss of that domain
takes the beaten hero's place in the line and brings its parts, and sometimes an escort, to a field
four commanders already fill. What finds no slot never stands: that happens in half the line-ups a
run can meet once a final is won (1,312 of 2,688), and in 32 of them it is one of the four themselves
(the Vampire Lord, left out for a tentacle of the Colossus's). The rules say no fight is given more
than its slots hold. Claude's lean: a line brings no escort, the four stand before any part, and a
boss keeps the parts that fit. How hard a finale should be after three finals was never sized, and
this is where it would be.

**44. Floraison's tier-three escort does not fit beside it.** Five Sprites for four columns, so its
Warg never stands (`floraisons_hunt_3`; the one misfit in 351 boss fights). Which one goes is
Ryan's; the validator can then hold every escort to the room beside its boss.

**45. The die held over a Sprite shows its strikes alone.** An Aftershock's hit, and a Mine the
Syrinx Drone sets off, take HP too, and neither is in the number: the die says 6 where 14 come off, so a
kill can read as a scratch. Ryan of Shocked, 9 December: "The die would show 3 damage despite killing
a 6hp sprite?" Claude's lean: count both.

**14. "When hurt" waits for a brace's own number.** The move opens once as much HP is lost as its
number. That is right for a heal and odd for armour: the three Sandworms' Burrow, the Old Man of the
Desert's and the Mantis Ant's, and the Firelord's Submerge, wait for two to four HP lost. Claude's
lean: the number for a heal, any HP lost for armour. It would have those six brace sooner.

**46. A doom's strike is no "When Hit".** Knell and Omen say "Take a hit for 18 damage", but a Nemesis
gains no Heat from one, while the Whip Scorpion does take one double. Claude's lean: a hit like any
other.

**47. A Barrier is spent by a hit the armour behind it would have stopped.** Its tip says "If the hit
would deal damage". Claude's lean: leave it, and have the rules say the Barrier comes first.

**48. Overrun does nothing behind a Penetrate.** A kill's spill is refused where the weapon's Penetrate
has hit the Sprite behind already, though the die glows for it. On the Wild Boar, where every weapon
penetrates, the module does next to nothing. Claude's lean: keep the refusal and stop the glow.

**49. King Gel's Merge of a single Gel lays an Empowered that is gone before it strikes.** "Buffs and
debuffs that decay at end of round should just have a minimum of 2" (16 November) holds a rally and
a Brittle today, and no merge. Claude's lean: two.

**20. The winning turn is free of heat.** A fight ends the moment it is decided, so a Frame may fire
past its maximum on the killing turn for nothing. Claude's lean: leave it, the last turn's freedom.

**50. The last Sprite and the last Frame falling to one blow is a defeat.** A Bomb's burst does it.
The rules name no order. Claude's lean: write the defeat down.

**51. "Opens with its first blow."** The rules say so of every Sprite; the engine draws round one like
any other, and the goblins' opening wall is built on that. Claude's lean: strike the clause.

**52. An overheat on a Frame already rebooting** has no shield to break and is still its one overheat
before the next reboot, so it stands up Overheated with its shield whole. Only a Nemesis can reach it
today. Claude's lean: leave it.

## Chassis, each for its own pass

- **Clydesdale**: the Changeover says its die may not land on it again; a team reroll the same round
  can (12 rolls of 40).
- **Cottonmouth**: its drum turns the Shift Whistle, an Every Sprite piece, into its Indirect shot,
  where the Reach rule says no passive does. Lean: the drum passes it by.
- **Puffin**: what Maximum Overdrive adds is left out of the Mine a Lammergeier's same spend lays.
  Lean: it goes in. Between fights its codex prints "gains 0 Empowered" for the Overdrive Injector.
- **Baboon**: a Mine fed again counts no Paradox. Lean: his text as written, which counts it.
- **White Rhino**: its Enforcer sits on a Sprite that is climbing and strikes nobody that round. Lean:
  pass it by. And Peacekeeper's second step leaves a Swallowed Rhino worse off than no step at all:
  its Enforced runs out while it is gone.
- **Mole**: a burst of the Giant Sloth's lights on the drilled Sprite gives no Momentum. Lean: it
  should.
- **Stingray** (18): two kinds of stack it lays are not deepened by its Heat, a weapon's Ablate on
  itself and what a module lays.
- **Macaque**: the Beam Buckler's Barrier has no cooldown, as every component's has; its gate is the
  offhand's turn in the cycle.
- **Cassowary**: the Negentropy Spinner's gear is empty on the die. Lean: it holds Cleanse.
- **Dingo**: the Combat Translocator's row never says the second target gains Shocked too.

## The foes' line

Tiers two and three are a little harder where a fight calls something up, since it now stands at the
battle's tier: at tier three the Thrashing Tentacle comes back at 13 HP and 7, not 10 and 5; the Piercing Eye
at 10 and 10, not 8 and 8; a rider at 25 and 10, not 20 and 8; the Astromancer's orbs stand with it.
The runner's older cells for the Fallen Weapon, the Ruby Colossus, the Astromancer and the Wild Hunt
at those tiers were read without it.

## Rules a session wrote

Claude's lines in `docs/rules.md`, each with what it stands on, Ryan's to turn:

- A Frame let go by a swallower in the player's turn rolls its die and acts that round. Claude's
  reading of "Swallowed it's out of play so everything should pause" (16 November).
- Its timers do not count the round's end it is let go in. The same words, and "Round end, swallow
  it?" (22 November).
- A Guarded core loses nothing to Chain's ping or the needles' bolt. "I wouldn't think so by
  definition", of its Ablate and Vitriol.
- An immunity to every debuff turns a swallow away. "While active, the Boar is immune to all Debuffs"
  (3 December).
- Every elite stands at its battle's tier, its parts and what it calls up with it. "Scale the elites
  by tier" (2 November).
- A summon that follows a move is not picked with no room for it. "A summoner should not summon if
  there's no space" (7 November).
- A boss a run has beaten does not come back while its domain has another, and the Gauntlet's last
  hero standing keeps to its finale. The bible's finals row: "Four finals must be impossible".
- Anathema goes to the domain of the pack that fell, a guest's to the guest's. The bible's tally row:
  "Anathema is the tally by domain". A wandering elite's and the finale's line pay to their own
  domains by the same line.
- A hunter weighs a Frame by its hull and its whole shield, as every fight opens it. Claude's reading.
- The bot drills on a Mole's first turn under. Measured (`docs/measurements.md`, 25 December).

Lines put right to what the game already did, on words already in the record:

- Enraged is fed by equipment alone, a buff or a debuff: "either Buffs or Debuffs or Non-Weapon"
  (1 December).
- A weapon over every Sprite aims at none of them, so none is hit through Shocked: "should probably be
  coded as none are targeted" (24 November).
- A part is never a kill: "I thought I said only the core counts" (8 November).
- With the finale due and nobody to field or rush, the capital is forfeit: "Forfeit in your scenario,
  yes" (8 November).
- The Beam Buckler, an offhand and no component, grants its Barrier by its turn in the cycle, and the
  bible's Barrier row says every component that grants one has the cooldown, where it said every
  piece. His cooldown is of 12 November, his Buckler of 19 and 29 November.
- Peacekeeper's second step runs out on its stacks while its Rhino is Swallowed: the bible's
  Peacekeeper row.

And on what the code and the content do, with no word of his: a run has three tiers at most; a repair
brings a shop's prices back and its stock at the next restock; a shelf holds up to three, two and
one; a guest comes from tier two; two rifts may show one boss until it is beaten at either; a pack
whose opening hex the shape took stands on the nearest it can; the Gauntlet's hangar raises a Frame a
tier free, never past the battle's; a passive's grant of a cooldown is not built; the codex takes the
domains whose battles a run won (the campaign audit's third question); and the figures of The scales
and of the map's shapes.

## Latent

- A fall that heals, cleanses or readies one of its own lands on nobody, and the validator passes it.
- A burst that ends its Sprite still runs the steps written after it.
- Nothing asks a condition of a heal, a revive or a move that goes gold: a heal written without one is
  cast with nobody hurt, and a rage begins again in the middle of itself.
- A Mine leaves out the Chain of a debuff, and takes the Disrupt of a weapon over every Sprite.
- A swap lays Shocked alone on its second target, whatever else it carries.
- A Max Heat that changed in the middle of a fight would not be read until the next.
- Maximum Overdrive's Ablate lands on the Sprite a weapon over every Sprite was dropped on.
- The log says nothing when a Ward keeps the Enforcer off every Sprite there is.
- (42) The validator refuses no unknown key on a chassis, a component, a module or a die entry, no
  Heat below nothing, and no Barrier component over every ally or without its cooldown.

## Small marks

- The Polar Bear's Shoring Jack frames its seal on the die and not in the readout; the Death Ray's
  cooling is blue on the die and ink in the readout.
- A chip an ability has on its way (Essence, Changed Over, Appropriated) stands beside the one worn,
  where a status's joins it.

## For the trial's session

What reads only under today's turn, found on the way and left alone:

- **Leaves with the commander.** The rules' The commander's powers, and the lines that lean on it: a
  die a power locked in, Retask and Call in the folded die's, Coolant (nothing else lays it), Decoy in
  the White Rhino's list, the campaign's Start and its powers' bullet. In the engine: `held_entry`
  and its reads, `flipped_columns` and `trade_ranks_back`, `can_use_power` and `use_power`, Coolant's
  step at the turn's end, `Campaign.powers` and `set_power`, the battle's `set_powers`, and the bot's
  `_spend_powers` with its reserve.
- **Moves with the roll and the stack.** The rules' Rapid and Instant whole; the reset to two rerolls,
  UNDO's floors at a roll, a Drain's cap; the die that rerolls nothing while the reboot's piece is up;
  Power's "a reroll it takes part in, a Rapid or Instant roll"; the Immelmann Booster, the Spindrift
  Salvo, the Reheat Uplink, the Swift's Relay, the Aile Booster, the Breaching Plow and Warden's
  second step.
- A Swallowed Frame's die now stands down as the round opens (`Skirmish.start_round`); under a roll phase
  that gate moves into it.
- (41) "A Rapid vent is never below tier three, a Rapid shield never below tier two" is unenforced and
  a test asserts the opposite. Shields and vents are off the die, so the sentence can go with the
  keyword.
- Beside Instant the rules say every other roll steps the Cassowary's die. Rapid's has been a true roll
  too since 18 December, as the stepping die's own bullet says.
- That branch already settles two things found here: a doom laid on a Frame that carries it, and a kept
  chip coloured as it stands.
