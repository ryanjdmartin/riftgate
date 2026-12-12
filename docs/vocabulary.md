# Riftgate vocabulary

Generated from `content/vocabulary.json` by `tools/export_vocabulary.gd`. Do not edit by hand; edit the JSON and re-run the tool.

Status: 204 implemented, 8 planned, 0 idea.

## Damage

| Term | Codex | Status |
|---|---|---|
| **Hit for N** | Shield takes it first, then Armour reduces it.
Barrier, Brittle and hit effects apply. | implemented |
| **Suffer N damage** | Not a hit.
Shield takes it first.
Armour, Barrier, Brittle and hit effects do not apply. | implemented |
| **Lose N** | Comes straight off the Hull, HP or Shield named.
Nothing reduces or adds to it. | implemented |

## Resource

| Term | Codex | Status |
|---|---|---|
| **Hull** | Damage past Shield comes off Hull.
Hull does not recover during a battle.
At 0 Hull, the Frame is wrecked, to be salvaged after the battle. | implemented |
| **HP** | A Sprite's health.
Damage past Armour comes off HP.
At 0 HP, the Sprite is defeated.
A Frame's health is its Hull. | implemented |
| **Shield** | Damage comes off Shield before Hull.
A hit costs Shield its damage.
Damage past Shield reaches Hull, and Armour reduces it there.
Shield does not recover by itself.
A Reboot restores Shield to max.
A component, a module or a passive may add Shield while it stands, up to max.
At 0 Shield, the Frame gains Broken.
Shield is full as every skirmish starts.
Nothing restores Shield on the map. | implemented |
| **Heat** | A component adds its Heat when used.
Heat does not cool by itself.
Heat may pass Max Heat.
What stands past Max Heat is Overheated.
A Reboot reduces Heat to 0.
A vent, a module or a passive that cools takes Heat off, what stands past Max Heat first.
Heat starts every skirmish at 0.
Sprites add no Heat themselves.
Scorched adds Heat to the Frame's Weapons and Debuffs. | implemented |
| **Reroll** | 2 rerolls per round.
A reroll rolls every unlocked, unused die again.
A die lands on any other component, never the one showing.
A second copy of the same component may come up.
Rerolls may be spent before or after using a component.
Rerolls left unspent do not carry over to the next round. | implemented |
| **Rift Pressure** | Rises by 1 each Sprites' turn on the map, never inside a skirmish.
Fills at the ramp's beat: 3 turns, 2 from Convergence 8.
A battle opens a turn short of the peak.
At the Rupture, the beat halves once.
When full, it resets and peaks.
At a peak, the rift and every tear open before the peak each send 2 packs.
Every second peak, a hunting pack comes out of the rift.
At a peak, new tears open, each peak's nearer the wall.
It never stops.
Breaking the boss's seal does not quiet it. | implemented |
| **Rupture meter** | Fills by the menace of the packs you kill, in any skirmish however it ends, toward the tier's Fractures (3, 4 or 5), each later one costing more.
The last, the Rupture, takes the packs the field opens with and the rift's first 2 peaks send, 1 lone patrol left over, and 4 more per elite the tier's Fractures bring.
The Rupture breaks the boss's seal, and nothing else does.
A cleared field is breathing room until the next peak. | implemented |
| **Fracture** | A step of the Rupture meter, paid out as a skirmish ends.
At the Fractures the tier names, an elite emerges at the rift: tier 1's first, tier 2's first and third, tier 3's first, second and fourth.
The elites are the lead domain's, in turn, never the same one twice in a battle.
The last Fracture is the Rupture. | implemented |
| **Gate Integrity** | Each pusher makes for the stretch of the wall its threat level sends it to: the ends for 1, between them for 2, the middle for 3.
A pusher that ends its walk beside any hex of the gate or the wall hits the gate every turn.
Each hit is 5 per Frame the pack is a skirmish for, less as it loses Sprites, at least 1.
The whole wall is the target, so no line of Frames blocks it.
Gate Integrity persists across battles and is repaired in the campaign. | implemented |
| **Sustained Recoil** | Maximum 5 stacks.
At 5 stacks, the next Weapon hit deals double damage. | implemented |
| **Armour** | Taken off every hit that reaches Hull or HP, flat, never a percentage.
A hit at or under Armour deals nothing.
Armour does not reduce a hit on Shield: Shield loses the hit's full damage. | implemented |
| **Ore** | A store on {self}, up to 3, more as its upgrades raise that.
Gained per Sprite {self}'s Weapons damage.
The Bullion Fragmenter uses it all, 1 hit per Ore, and gains none back.
Lasts the skirmish, never reduced.
No Cleanse or Purge removes it. | implemented |
| **Muster** | Machine store, the Swallowtail's: a charge its Integrated components spend for their charged forms. Every die that rolls fills it a sliver, about thirty rolls a charge, and a kill by its own guns five rolls' worth; stored up to its cap. Starts each fight empty and never decays; a store, so no Purge touches it. With a charge up, its Integrated components go out charged unasked, unless the charged form has nowhere to land; then the plain form goes out and the charge waits. | implemented |
| **Ammo** | The Musk Ox's magazine, a row of cells under its heat bar, a cell an ammo. Its weapons spend ammo instead of heating it: 1 for every 2 heat a gun would make, rounded up, at least 1, the price printed where the gun's heat would be; a foe's Scorched still heats them. The magazine holds 10, opens each fight at 3 and gains 1 at the start of every round after the first; a vent the Musk Ox spends on itself adds 3, a shield 2, a component that is both 3, once. With too little left, a gun cannot be spent (DRY). | implemented |
| **Momentum** | Maximum 10.
Gained by Burrowed and Applied Momentum.
Drained by Applied Momentum. | implemented |
| **Power** | Maximum 10.
Every 5 Power is 1 Charge.
Consumed by Palladium Hammers, every Charge at once. | implemented |

## Kit

| Term | Codex | Status |
|---|---|---|
| **Component** | A piece of kit on a Frame, shown on its die.
Everything on a die is a component or an empty hardpoint.
Each round the die rolls, and the component that comes up is what the Frame can use. | implemented |
| **Hardpoint** | A free slot on the chassis.
Any component fits any hardpoint.
On the model a hardpoint is a socket where the component mounts. | implemented |
| **Integrated component** | A component built into the chassis.
Always on the die.
Uses no hardpoint.
Cannot be removed, sold or built.
No other Frame carries it. | implemented |
| **Empty hardpoint** | A hardpoint with nothing in it comes up blank on the die and does nothing.
Nothing fills it for you. | implemented |
| **Module** | Kit inside a Frame, not on its die: a few numbers up or down, and at most one rule of its own.
A chassis has 2 module slots.
A module needs no use: it is always working. | implemented |

## Component Kind

| Term | Codex | Status |
|---|---|---|
| **Weapon** | A component that deals damage.
Used on a Sprite within reach: deals its damage, then its keywords apply. | implemented |
| **Equipment** | A component that deals no damage: a Buff used on a Frame, or a Debuff used on a Sprite within reach. | implemented |
| **Buff component** | Equipment used on a Frame.
The target gains the status and stacks shown on the die. | implemented |

## Component Property

| Term | Codex | Status |
|---|---|---|
| **Volatile** | Commit: Lose {N} Hull. | implemented |
| **Shield cost** | Commit: Lose {N} Shield.
Cannot be used without enough Shield. | implemented, out of the keywords list |
| **Targets** | Which Frames a component can be used on.
Shown as 3 hexes under its mark: the middle is {self}, the sides the other Frames.
A filled hex can be chosen. | implemented |
| **Cooldown** | Resolve: The used component goes dark for the rest of the round and the next {N} rounds. | implemented |
| **Grants a reroll** | Resolve: Gain {N} rerolls. | implemented |
| **Fixed** | Only the specified component may be used. | implemented |
| **Gated** | The keyword applies only to Sprites that meet its condition at Commit. | implemented |
| **Ignores Armour** | Armour does not reduce the damage. | implemented |
| **Strikes** | Hits per use.
Each hit deals full damage and is reduced by Armour separately. | implemented |

## Reach

| Term | Codex | Status |
|---|---|---|
| **Direct** | Targets front-rank Sprites, back-rank Sprites with nothing in front, and Exposed Sprites. | implemented |
| **Indirect** | Targets any Sprite. | implemented |
| **Every Sprite** | Hits every Sprite for full damage.
No hit is Targeted. | implemented |
| **Every Frame** | Applies to every Frame, including {self}. | implemented, out of the keywords list |
| **Every Other Frame** | Applies to every Frame except {self}. | implemented |

## Keyword

| Term | Codex | Status |
|---|---|---|
| **Spread** | Also hits all Sprites beside the target, dealing {N} damage. | implemented |
| **Penetrate** | Also hits all other Sprites in the same column, dealing {N} damage. | implemented |
| **Cryo** | Resolve: Each Sprite hit gains {N} Cryo per hit. | implemented, listed with Cryo |
| **Ablate** | Resolve: Each unit hit gains {N} Ablate per hit. | implemented, listed with Ablate |
| **Lure** | Hit: Change intended target to {self}. | implemented |
| **Shocked** | Resolve: Each Sprite hit gains Shocked. | implemented, listed with Shocked |
| **Exposed** | Resolve: Each unit hit gains 2 Exposed. | implemented, listed with Exposed |
| **Disrupt** | Resolve: Each Sprite hit switches to the next move it can use, keeping its target. | implemented |
| **Suppressed** | Resolve: Each Sprite hit gains Suppressed. | implemented, listed with Suppressed |
| **Brittle** | Resolve: Each unit hit gains {N} Brittle per hit. | implemented, listed with Brittle |
| **Sapped** | Resolve: Each Sprite hit gains {N} Sapped per hit. | implemented, listed with Sapped |
| **Aftershock** | Resolve: Each Sprite hit gains {N} Aftershock per hit. | implemented, listed with Aftershock |
| **Volatile Gas** | Resolve: Each Sprite hit gains {N} Volatile Gas per hit. | implemented, out of the keywords list |
| **Chain** | Resolve: All Sprites with Shocked lose {N} HP. | implemented |
| **Rapid** | Resolve: Reroll the die for free, never onto the Rapid component.
The Rapid component goes dark for the rest of the round. | implemented |
| **Instant** | Resolve: Reroll the die for free.
The die may land on the Instant component again. | implemented |
| **Jammed** | Resolve: The component shown by each Frame hit gains Jammed. | implemented, listed with Jammed |
| **Destroy** | After Hit: If Hull damage was dealt, destroy the component the target's die shows. | planned |
| **Corrupted** | Resolve: The component shown by each Frame hit gains {N} Corrupted per hit. | implemented, listed with Corrupted |
| **Purge** | Resolve: Reduce stacks of every Buff on each unit hit by {N}. | implemented |
| **Cleanse** | Resolve: Remove every Debuff from the target, except those that cannot be cleansed. | implemented |
| **Invert** | Resolve: The target gains {N} Inverted Polarity. | implemented, out of the keywords list |

## Status

| Term | Codex | Status |
|---|---|---|
| **Juggernaut** | Weapons Gain:
  Ignores Armour. | implemented, out of the keywords list |
| **Numbed** | When Suppressed would be applied: Prevent it and reduce stacks by 1.
Turn End: Reduce stacks by 1. | implemented |
| **Paradox** | At 5 or more stacks: Gain Suppressed, then remove all Paradox. | implemented, out of the keywords list |
| **Shocked** | Hit By Weapon: If targeted, double damage received before applying defensive effects, then remove Shocked.
Conducts Chain. | implemented |
| **Pinned** | When Brittle would be reduced: Prevent it, then remove Pinned.
Turn End: If there is no Brittle, remove Pinned. | implemented, out of the keywords list |
| **Seared** | When Ablate would be reduced: Prevent it, then remove Seared.
Turn End: Remove Seared. | implemented, out of the keywords list |
| **Sapped** | Attacks Gain:
  Hit: -1 damage dealt per stack ({N}).
Turn End: Remove all Sapped. | implemented |
| **Aftershock** | Hit By Weapon: Take another hit for 2 damage per stack ({N}).
Turn End: Remove all Aftershock. | implemented |
| **Volatile Gas** | Round End: Transform into another random Debuff. | implemented, out of the keywords list |
| **Exposed** | All Armour is negated.
Exposed Sprites can be targeted regardless of reach.
Round Start: Sprites are forced to target an Exposed Frame.
Turn Start: Reduce stacks by 1. | implemented |
| **Empowered** | Attacks Gain:
  Hit: +1 damage dealt per stack ({N}).
Turn End: Reduce stacks by half, rounded down. | implemented |
| **Sealed** | +3 Armour.
Turn End: Gain 3 Heat.
Weapons Gain:
  Resolve: Remove Sealed.
Reboot: Remove Sealed. | implemented, out of the keywords list |
| **Changed Over** | A: Carriage Alpha is active.
B: Carriage Bravo is active.
Lasts the battle. | implemented, out of the keywords list |
| **Cryo** | Hit By Weapon: The attacker loses 1 Heat per stack ({N}), then remove all Cryo. | implemented |
| **Armoured** | +1 Armour per stack ({N}).
Turn Start: Remove all Armoured. | implemented |
| **Hardened Light** | When Hit: If Shield is up, -1 damage received per stack ({N}).
Shield Broken: Remove all Hardened Light. | implemented, out of the keywords list |
| **Primed** | Attacks Gain:
  Resolve: Each unit hit gains 1 Ablate per hit, then reduce stacks by 1. | implemented |
| **Jammed** | The Jammed component comes up blank.
Reboot: Remove Jammed. | implemented |
| **Corrupted** | The Corrupted component Gains:
  Commit: Suffer 3 damage per stack ({N}).
Reboot: Remove all Corrupted. | implemented |
| **Phased** | Cannot be targeted, damaged, or affected in any way by non-Phased units.
Round End: Remove Phased. | implemented |
| **Phasing** | Round End: Gain Phased. | implemented, out of the keywords list |
| **Ablate** | Turn End: Suffer 1 damage per stack ({N}), then reduce stacks by 1. | implemented |
| **Suppressed** | Cannot act.
Turn End: Gain 1 Numbed, 2 if Massive, 3 if elite, hero or boss, then remove Suppressed. | implemented |
| **Vitriol** | Turn End: Lose 10% of current HP per stack ({N}), rounded down, then reduce stacks by 1.
Cannot reduce HP below 1. | implemented, out of the keywords list |
| **Web Bomb** | Round End: The Sprite carrying Web Bomb and the nearest Sprite to its right in the same rank, or to its left if none, gain Suppressed, then remove Web Bomb. | implemented, out of the keywords list |
| **Caustic Coating** | Weapons Gain:
  Hit: Ignore 1 Armour per stack ({N}).
  Then, if no Armour remains, +2 damage. | implemented, out of the keywords list |
| **Spun Up** | Weapons Gain:
  Commit: Gain +1 damage per stack ({N}), then remove all Spun Up. | implemented, out of the keywords list |
| **Maximum Overdrive** | Weapons Gain:
  Resolve: The target gains 1 Ablate per stack ({N}), then remove all Maximum Overdrive. | implemented, out of the keywords list |
| **Ricochet** | Weapons Gain:
  Resolve: {self} hits the target once per stack ({N}) for 1 damage.
Hull Damaged: Reduce stacks by half, rounded down.
Lasts the skirmish. | implemented, out of the keywords list |
| **Essence** | Skirmish Start: Gain 1 Empowered per 5 Essence.
Round End: If {self} killed a Sprite this round, gain 1 Empowered per 5 Essence.
Lasts the battle. | implemented, out of the keywords list |
| **Aile Boost** | Weapons Gain:
  Indirect.
  Resolve: Remove Aile Boost. | implemented, out of the keywords list |
| **Aile Blitz** | Weapons Gain:
  Indirect.
  Ignores Armour.
  Resolve: Remove Aile Blitz. | implemented, out of the keywords list |
| **Aile Assault** | Weapons Gain:
  Indirect.
  Resolve: Remove Aile Assault. | implemented, out of the keywords list |
| **Parry** | Weapons Gain:
  Commit: Gain +1 damage per stack ({N}), then remove all Parry.
Turn End: Remove all Parry. | implemented, out of the keywords list |
| **Buckler Up** | When Hit: For every 2 damage prevented, gain 1 Parry.
Turn Start: Remove Buckler Up. | implemented, out of the keywords list |
| **Essence Flare** | Empowered on any unit is not reduced.
Round End: Remove Essence Flare. | implemented, out of the keywords list |
| **Brittle** | When Hit: +1 damage received per stack ({N}).
Turn Start: Reduce stacks by half, rounded down. | implemented |
| **Destroyed component** | The destroyed component comes up blank for the rest of the battle.
Stat bonuses from the component still apply.
Other effects of the component do not. | planned |
| **Mine** | Weapons and Debuffs aimed at the Sprite carrying the Mine, by the Frame that laid it, add their damage and riders to the Mine.
When defeated: The Mine goes off, hitting every Sprite adjacent to it for 1 damage per stack ({N}), with its riders. | implemented, out of the keywords list |
| **Rage** | When gained: Cleanse self.
Immune to all Debuffs.
Fixed: Knuckles of Fury
Reboot disabled.
At 0 Heat: Reboot immediately, then remove Rage. | implemented, out of the keywords list |
| **Ore** | At 3 Ore, base Armour increases by 1. | implemented, out of the keywords list |
| **Scorched** | Weapons and Debuffs Gain:
  Commit: +1 Heat per stack ({N}).
Turn End: Remove all Scorched. | implemented |
| **Overheated** | Stacks equal Heat above Max Heat.
Turn End: Lose 1 Hull per stack ({N}).
Turn End: The first time since the last Reboot, reduce Shield to 0.
Reboot: Remove all Overheated.
Cannot be cleansed. | implemented |
| **Broken** | Gained when Shield reaches 0.
Shield cannot be gained.
When a Reboot restores Shield: Remove Broken.
Cannot be cleansed. | implemented |
| **Rebooting** | Gained by dragging the die of a Frame that has used nothing this turn onto REBOOT.
When gained: Reduce Shield and Heat to 0.
Turn Start: Restore Shield to max and remove Broken, then remove Rebooting. | implemented |
| **Enraged** | Attacks Gain:
  Hit: +1 damage dealt per stack ({N}).
Lasts the skirmish. | implemented, out of the keywords list |
| **Golden** | Attacks Gain:
  Hit: +2 damage dealt.
+1 Armour.
Gain Suppressed upon losing 25% Max HP since the start of the effect.
Suppressed: Remove all Golden.
Turn End: Reduce stacks by 1. | implemented, out of the keywords list |
| **Undying** | When defeated: Return with full HP, acting from next round, then remove Undying. | implemented, out of the keywords list |
| **Aloft** | Cannot be targeted or hit.
Other statuses still count down.
Attacks Gain:
  After Hit: Remove Aloft. | implemented, out of the keywords list |
| **Appropriated** | Borrowed Blade hits for 1 damage per stack ({N}), then remove all Appropriated. | implemented, out of the keywords list |
| **Swallowed** | Cannot act.
All ongoing effects are paused.
Immune to all damage.
Cannot be targeted or hit by anything.
Round End: Reduce stacks by 1.
Remove all Swallowed upon {caster} losing 25% Max HP since the start of the effect.
Cannot be cleansed. | implemented, out of the keywords list |
| **Knell** | Turn End: Reduce stacks by 1.
At 0 stacks: Take a hit for 18 damage. | implemented, out of the keywords list |
| **Omen** | Turn End: Reduce stacks by 1.
At 0 stacks: Take a hit for 12 damage. | implemented, out of the keywords list |
| **Approach** | All Moves Gain:
  Resolve: Reduce stacks by 1.
At 0 stacks: Chef's Knife unlocks.
No other move is used once Chef's Knife unlocks. | implemented, out of the keywords list |
| **Guarded** | Immune to all damage while every part stands. | implemented, out of the keywords list |
| **Ability** | A unit's own rule.
Not a Buff or Debuff, so no Purge or Cleanse removes it. | implemented, out of the keywords list |
| **Barrier** | When Hit: If the hit would deal damage, negate the damage, then remove Barrier.
Turn Start: Remove Barrier. | implemented |
| **Ward** | Blocks every Debuff and Purge from the other side.
Damage still applies.
Turn Start: Remove Ward. | implemented |
| **Charged** | Weapons Gain:
  Shocked.
  Resolve: Reduce stacks by 1. | implemented, out of the keywords list |
| **Supercooled** | Weapons Gain:
  Cryo 1.
  Resolve: Reduce stacks by 1. | implemented |
| **Regenerating** | Turn End: Gain 1 Shield per stack ({N}) on a Frame, or 1 HP per stack on a Sprite, then reduce stacks by 1. | implemented, out of the keywords list |
| **Coolant** | Turn End: Lose 1 Heat per stack ({N}), then reduce stacks by 1. | implemented, out of the keywords list |
| **Burrowed** | +1 Armour.
Fixed: Inertia Drill
Turn Start: Remove Broken, Overheated, Jammed and Corrupted.
Then, gain 3 Shield and 5 Momentum, and lose 6 Heat.
Inertia Drill Gains:
  Resolve: Remove Burrowed. | implemented, out of the keywords list |
| **Applied Momentum** | Turn Start: Gain 1 Brittle and Pinned.
Then, take a hit for 1 damage and the Mole loses 5 Momentum.
Then, if the Mole has 0 Momentum, Applied Momentum returns to the Mole.
Resolve: If hit, the Mole gains 1 Momentum. | implemented, out of the keywords list |
| **Frozen Momentum** | Turn Start: Gain 2 Brittle, 1 Cryo, Pinned and Frozen.
Then, take a hit for 1 damage and the Mole loses 5 Momentum.
Then, if the Mole has 0 Momentum, Frozen Momentum returns to the Mole.
Resolve: If hit, the Mole gains 1 Momentum. | implemented, out of the keywords list |
| **Heated Momentum** | Turn Start: Gain 1 Brittle, 2 Ablate, Pinned and Seared, and the Mole loses 5 Momentum.
Then, if the Mole has 0 Momentum, Heated Momentum returns to the Mole.
Resolve: If hit, the Mole gains 1 Momentum. | implemented, out of the keywords list |
| **Frozen** | Hit By Weapon: If Cryo would be removed, prevent it and reduce Numbed by 1, then remove Frozen. | implemented, out of the keywords list |
| **Drill Out** | When Applied Momentum returns to the Mole: Remove Drill Out.
Burrowed: Remove Drill Out. | implemented, out of the keywords list |
| **Sonic Needle** | Conducts Chain.
At 3 or more stacks: The Echidna fires Chain 2, then remove all Sonic Needle. | implemented, out of the keywords list |
| **Inverted Polarity** | Targets only the Frame that applied it.
Affects only that Frame and itself.
Cannot be targeted, damaged, or affected in any way by units other than that Frame.
Deals half damage, rounded down.
Turn End: Reduce stacks by 1.
Removed if that Frame is wrecked or Swallowed, or if only one of the two is Phased. | implemented, out of the keywords list |
| **Enforcer** | A Frame's Enforcer is on it. | implemented, out of the keywords list |

## Formation

| Term | Codex | Status |
|---|---|---|
| **Front rank** | 4 slots, 1 per column.
Front-rank Sprites fill them.
Always in Direct reach. | implemented |
| **Back rank** | 4 slots behind the front rank.
Back-rank Sprites fill them. | implemented |
| **Massive** | Fills both slots of a column and counts as front rank.
Always in reach, and nothing stands behind it.
A hit meets it once, however many of its slots the hit reaches. | implemented |
| **Strike order** | Sprites attack in the order they stand: the front rank left to right, then the back rank.
Each hit lands on its own against the Shield standing at that moment, so which Sprite attacks first decides what a small Shield takes.
A pack stands as its composition's grid has it.
In a boss's skirmish and a final stand, the heaviest hitters stand first from the left. | implemented |

## Battlefield

| Term | Codex | Status |
|---|---|---|
| **Movespeed** | Hexes a Frame may move on the Frames' turn, 1 Move per hex.
Water costs Tracked, Walker and Wheeled Frames 2 Move per hex.
Hover and Flyer Frames cross water at 1 Move per hex.
Only a Flyer crosses walls. | implemented |
| **Walk** | The map shows where every pack will walk on the Sprites' turn, from where your Frames' plans end.
A pusher walks toward the gate.
A hunter walks toward its prey.
Packs walk through Frames and wrecks, so nothing blocks a walk.
A walk never ends on a Frame or a wreck. | implemented |
| **Fight** | Tap a pack to attack it.
One pack is one skirmish.
No other pack joins it.
You commit the Frames beside the pack.
Orders onto several packs play one skirmish at a time, each fought to its end before the next.
A Frame that fought, won or lost, is Spent until the Frames' next turn. | implemented |
| **Spent** | A Frame that has fought this turn cannot move or fight again until the Frames' next turn.
A Frame that may move and act twice is Spent after the second time. | implemented |
| **Carry** | A machine that carries (the Swallowtail's Muster Deck) lifts the machines on the hexes beside it when it moves: they travel as a ring round it and land as a block, each where it rode from it, keeping whatever move and action they had. It cannot stop where a rider would land on a hex it cannot stand on (NO ROOM). A caught machine does not ride. | implemented |
| **Caught** | A Frame a hunter has caught fights it first on the Frames' turn, before any other skirmish.
The caught Frame cannot move until then.
Other Frames in range may join that skirmish.
That skirmish is fought to its end: the hunter is defeated or the Frame is wrecked. | implemented |
| **Engage range** | 1 hex, the same for every unit on the map.
A Frame joins a skirmish on a pack beside it.
A hunter catches its prey beside where its walk ends.
No ring is drawn.
A hunter wears a chip with the Frame it comes for.
No pack joins a skirmish.
One pack is one skirmish. | implemented |
| **Behaviour** | A pack pushes unless its composition hunts.
A pusher walks toward the gate and threatens nothing else.
A hunter locks one Frame by its caveat (the nearest, flimsiest, sturdiest or slowest), tags it and walks toward it.
A hunter that ends its walk beside its prey has caught it.
A caught Frame is caught again while the hunter lives.
A hunter catches only its prey: a prey that keeps its distance is safe, as is one with no hex beside it that can be stood on that turn. | implemented |
| **Pack** | A composition on one hex, its members listed on its hold, wearing its lead's picture.
It hunts when its composition says so.
It walks at its slowest member's pace.
Its hold opens with its threat level: how many Frames it is a skirmish for.
A pusher walks to a stretch of the wall of its own.
A skirmish is the one pack you attack.
A boss is one unit on one hex. | implemented |
| **Footprint** | Every unit covers 1 hex, the boss included: it is occupied, counts for range, and is a tap target.
The gate and the rift are wider Structures. | implemented |
| **Structure** | The gate and the rift, each wider than 1 hex.
No unit stands on them.
A pack that ends its walk beside a gate hex or a wall hex hits the gate.
A tear is a mouth, not a Structure.
Its hex can be walked and stood on. | implemented |
| **Spawn** | At a peak of Rift Pressure, the rift sends 2 packs, each to a stretch of the wall of its own.
Every tear open before the peak sends 2 packs to the wall near it.
The pack for a stretch is the domain's next of that threat level, the lead domain's and the guest's in turn.
A spawn lands at the end of the Sprites' turn, on the nearest free hex to its mouth with no Frame beside it.
The rift's spawns land outside its shell, on the side they are headed.
A spawn and its walk show for a whole turn. | implemented |
| **Composition** | What the rift sends, and what stands on the field when a battle starts.
A Patrol: a few Sprites, a skirmish for 1 or 2 Frames.
A Formation: the body's skirmish.
An elite leading its own, or a boss's escort.
One pack on one hex.
Its members, listed on its hold, enter the skirmish together and come back by member.
Each domain writes its compositions by tier, each dealt across a band of the ramp.
The ramp sets how many stand at the start, never a pack's size. | implemented |
| **Patrol** | The small composition: a few Sprites, a skirmish for 1 or 2 Frames.
Its hold shows its threat level.
Threat level 1 makes for the wall's ends, 2 for between the ends and the middle. | implemented |
| **Formation** | The body's composition: a skirmish for 3 Frames.
Its hold shows its threat level.
It makes for the middle of the wall.
1 stands on the field at the start, 2 from Convergence 3, 3 from 8.
A domain's tier writes its formations.
The lead domain's and the guest's come in turn. | implemented |
| **Tear** | A mouth beside the rift's.
At a peak of Rift Pressure, the ramp's count of tears open: 1, 2 from Convergence 8.
They open on a row a few past the rift (row 4 at 12 deep), each peak's a row nearer the wall and never beside it.
Each opens as far from the rift and the other tears as the row allows.
At a peak, every tear open before it sends 2 packs to the wall near it.
A tear opens a peak before it first sends, so where the next flood comes from is known an interval ahead.
Tears never close. | implemented |
| **Seam** | The flattening's edge: a circle about the rift, four hexes out as a battle opens and half a hex wider every round, stopping at the foot of the wall.
It is a picture alone: no rule reads the ground inside it, and a tear opens wherever its own row has room. | implemented |

## Terrain

| Term | Codex | Status |
|---|---|---|
| **Plain** | Open ground.
Every Frame and pack crosses it. | implemented |
| **Road** | Open ground, the same as Plain.
Every Frame and pack crosses it. | implemented |
| **Rough** | Forest and scrub.
Every Frame and pack crosses it. | implemented |
| **Ruins** | Rubble.
Every Frame and pack crosses it. | implemented |
| **Water** | Tracked, Walker and Wheeled Frames wade it, at 2 Move per hex.
Hover and Flyer Frames cross it at 1 Move per hex.
Packs wade it, at 2 Move per hex.
A winged pack crosses it at 1 Move per hex. | implemented |
| **Crags** | Rock spikes.
Impassable, except to Flyers and winged packs. | implemented |
| **Mesas** | Flat-topped rock.
Impassable, except to Flyers and winged packs. | implemented |
| **Towers** | Dead skyscrapers.
Impassable, except to Flyers and winged packs. | implemented |
| **Cliffs** | A wall of rock.
Impassable, except to Flyers and winged packs. | implemented |
| **Chasms** | A sheer drop.
Impassable, except to Flyers and winged packs. | implemented |

## Trait

| Term | Codex | Status |
|---|---|---|
| **Flyer** | Crosses everything, water and walls included.
It flies over Frames and packs, and they pass under it.
No unit stops on another's hex. | implemented |
| **Hover** | Skims water at full pace.
Walls stop it. | implemented |
| **Walker** | Legs.
Wades water at half pace. | implemented |
| **Tracked** | Tracks.
Wades water at half pace. | implemented |
| **Wheeled** | Wheels.
Wades water at half pace. | implemented |
| **City defence** | A wall segment's upgrade that Sprites can attack: the gate's flanking guns first, turrets later.
Not on the field yet. | planned |

## Trigger

| Term | Codex | Status |
|---|---|---|
| **On attack** | Passive trigger.
Fires on every attack, after its number is read.
Effects: multiply or add damage or Heat, multiply the printed number alone before any Buff (the Kite's double, on a Sprite at Max HP), or set a minimum damage. | implemented |
| **On struck** | Passive trigger.
Fires as a Sprite's hit lands on this Frame, once per hit, whatever the hit dealt.
Effects: gain Heat, or the attacker gains a status.
A hit that wrecks this Frame sets off nothing. | implemented |
| **On shield gain** | Passive trigger.
Fires when this Frame gains Shield from any source, with the amount gained.
Effects: take Heat off or grant a status, never add more Shield. | implemented |
| **On shielding an ally** | Passive trigger.
Fires when this Frame uses a component that gives Shield on another Frame, with the Shield given.
Effects: take Heat off that Frame or grant it a status, never add more Shield.
It never fires for Shield this Frame gives itself. | implemented |
| **On buffing an ally** | Passive trigger.
Fires when this Frame uses Equipment on another Frame, once per Frame it lands on, whatever the Equipment did.
Effects: move some of that Frame's Heat onto this Frame.
It never fires for Equipment this Frame uses on itself. | implemented |
| **On heat gain** | Passive trigger.
Fires when this Frame gains Heat, with the amount.
Effects: add Shield or grant a status, never add Heat. | implemented |
| **On skirmish start** | Passive trigger.
Fires once as the skirmish starts, before the first roll.
Effects: add Shield, take Heat off, or grant a status. | implemented |
| **On foe status** | Passive trigger.
Fires when any Sprite gains a Debuff other than Paradox or Suppressed, whoever laid it: once per Debuff a use lays on a Sprite, however many hits or stacks.
Numbed is a Buff, so it never fires it.
Effects: paradox (the Sprite gains 1 Paradox: at the count it gains Suppressed, then its Paradox is removed). | implemented |
| **On applying stacks** | Passive trigger.
Fires when this Frame lays stacks of a status on any unit: a Sprite's Ablate (from Ablate or Primed), a Buff on another Frame or on itself, its own Empowered from a kill.
Effects: add_stacks (more stacks, flat or per so much Heat this Frame carries).
Never for Numbed, which is exempt from every interaction. | implemented |
| **On hull damage** | Passive trigger.
Fires when this Frame loses Hull: to a hit, to damage it suffers, or to Overheated. | implemented |
| **On a blow blocked** | Passive trigger.
Fires once per hit of this Frame's Weapons that a living Sprite's Armour or Barrier takes whole, counting each Sprite an area reaches and each of the Weapon's hits. | implemented |
| **Turn Start** | Passive trigger.
Fires as this Frame's turn starts, after a Reboot's recovery and before its die rolls. | implemented |
| **On a kill** | Passive trigger.
Fires once after an attack of this Frame's that killed, however many Sprites it defeated, Chain and spillover included.
Effects: a status, Shield (the Kite's, restored to max) or cooling. | implemented |
| **At the end of a round it killed in** | Passive trigger.
Fires at Round End, after the Sprites' turn, for a Frame whose own attack killed that round.
Once, however many Sprites were defeated and however many attacks defeated them (the Ammit's flare). | implemented |
| **On a foe killed** | Passive trigger.
Fires as a death check counts a kill in this Frame's skirmish, whoever or whatever made it: another Frame's hit, an Ablate tick and a Mine's blast among them.
Effects: a status, once per Sprite defeated (the Ammit's Essence), or Shield like any (the Buzzard's). | implemented |
| **On damaging a foe** | Passive trigger.
Fires after a use of this Frame's Weapons that took HP off a Sprite, however many Sprites it damaged.
Effects: a status, Shield or cooling.
An effect may fire once per round only (the Skua's Ricochet). | implemented |
| **On use** | Passive trigger.
Fires once after every use of this Frame's components, every hit done (Resolve), whatever the component.
Effects: a status on this Frame (the Cassowary's Deadeye II, a Sustained Recoil).
A die that comes up blank is no use and fires nothing. | implemented |
| **Roll** | Passive trigger.
Fires each time this Frame's own die rolls: the round's roll, a reroll it takes part in, a Rapid or Instant roll, and another Frame's piece that rolls it. | implemented |
| **Gaining Juggernaut** | Passive trigger.
Fires as this Frame gains Juggernaut: a Barrier or Armoured landing on it while it had neither. | implemented |
| **Swapping Carriages** | Passive trigger.
Fires each time this Frame swaps its Carriages, whatever swaps them, once the other Carriage is active. | implemented |
| **Buffed** | Passive trigger.
Fires each time this Frame gains a Buff, whatever lays it: another Frame's Equipment, a grant over the squad, its own Equipment on itself, a module's or a passive's grant.
Once per grant, whatever its stacks. | implemented |
| **On injury** | Passive trigger.
Fires when a hit would destroy a component (a Sprite's Destroy, once any Hull damage is dealt).
Effects: no_destroy (the component holds instead of being destroyed). | planned |
| **Always on** | Passive trigger.
Its effects change a Frame's numbers or a component's properties while a condition holds, rather than firing on an event.
add_stat and multiply_stat: on Hull, Shield, Max Heat, Armour, Move, cooling or Shield regen.
add_damage_taken and multiply_damage_taken: on every incoming hit.
set_reach: on a component, Direct or Indirect while a condition holds.
suppress: turns off another effect by id or tag.
The rules a passive writes on its Frame's components, the star on the die: ignore_armour, and spillover (the Overrun Gearing's: damage past a kill in the front rank carries into the Sprite behind it in the same column, none behind a Massive Sprite). | implemented |

## Commander

| Term | Codex | Status |
|---|---|---|
| **Command die** | One die rolled alongside the machines' dice each round. Its entries are rechargeable commander abilities and never deal damage. They come from the hangar, never from rewards. Die size is a research path. | planned |
| **One-shot** | Consumable ability. A pouch of three: a fourth forces a use or a discard. One comes from a Fracture's pick, and a starting stock chosen in the hangar restocks every battle. It expires when the rift closes. | planned |
| **Reward pick** | Not built: a Fracture brings no prize, and whether one should is open. If it comes, a Fracture grants one, unweighted by domain: one of three, a battle-long modifier on a component you carry, a one-shot, or a battle-wide boon (an extra reroll a round). | planned |

## City

| Term | Codex | Status |
|---|---|---|
| **City ability** | Owned and upgraded by the city, used on the battlefield: sprint, airlift, teleport, tractor beam, orbital strike.
Cooldowns measured in phases. | planned |
| **Tier** | The hard scaling.
A rift's tier is locked as the rift opens.
It sets the kind of battle: who comes, the sizes of its compositions, the Fractures to the Rupture, how many elites and which, the boss's numbers and escort.
The Convergence's tier rises by 1 every 4 Convergence.
A rift keeps the tier it opened at, so an old rift never hardens by waiting. | implemented |
| **Ramp** | The soft scaling under the tier, never shown: the Convergence as it stands when a battle starts sets how many compositions stand on the field at the start and which of the tier's variants are dealt, how fast Rift Pressure fills, how many tears open at a peak and how far each peak's open toward the wall.
It scales no pack.
It rises with the run, the same for every open front, and never resets. | implemented |

## Foe

| Term | Codex | Status |
|---|---|---|
| **Drain** | After Hit: Heal HP equal to the Hull damage dealt. | implemented, out of the keywords list |
| **Timid** | Attacks only while carrying a Buff, or with a Buff announced for it. | implemented, out of the keywords list |
| **Swallow** | Round End: The target gains {N} Swallowed. | implemented, out of the keywords list |
| **Golden Rage** | Turn End: Gain {N} Golden.
Only usable while not Golden. | implemented, out of the keywords list |
| **Self-Destruct** | Resolve: The Sprite making the move is removed.
The Sprite cannot return. | implemented, out of the keywords list |
| **Every Frame** | Hits every Frame.
No target, so Lure cannot move it. | implemented |
| **Every Sprite** | Applies to every Sprite. | implemented, out of the keywords list |
| **Last Gasp** | When defeated: Use the Last Gasp move at once.
A single-target Last Gasp hits the Frame that killed the Sprite, or nothing if no Frame did. | implemented |
| **Parts** | A core and its parts.
While every part stands, the core is Guarded.
A defeated part may grow back.
When the core is defeated, its parts are defeated. | implemented, out of the keywords list |
| **Countdown** | Round Start: Reduce stacks by 1.
At 0 stacks: {sprite} uses {move} this round. | implemented, out of the keywords list |
| **Scorched** | Resolve: Each Frame hit gains {N} Scorched per hit. | implemented, listed with Scorched |

## Rules

| Term | Codex | Status |
|---|---|---|
| **Order of operations** | Every change to a number goes through one pipeline, in one order.
Sources: the chassis passive, each fitted component's passive and each fitted module (until refitted), skirmish rewards (until the battle ends), Buffs and Debuffs (until the skirmish ends, or the end of a given round).
1. Suppression, shortest-lived source first: a live effect that suppresses another by id or tag turns it off.
An effect turned off this way turns off nothing.
2. The gate: an effect takes part only if it is live, its trigger fires now and its condition holds.
A destroyed component's stat bonuses still count, its other effects do not.
3. Adds, every source summed.
4. Multiplies, every source multiplied.
5. Floors and caps.
6. Overrides: the shortest-lived source wins, the latest granted breaks ties.
In an attack, the number, with what Heat or the target's missing Hull or HP adds, comes before the adds and multiplies.
Nothing is stored as a total.
Every read asks again, so an effect that is gone stops counting.
A status granted again adds stacks, never a second copy.
An add counts once per stack.
A multiply applies once per stack.
A status's own tip says when its stacks go.
At 0 stacks it is removed. | implemented |

## Holes

Every entry whose `design.holes` is not empty. This is the list of things the mechanics do not do yet.

- **Hit for N** (implemented): The three ways damage lands, the standard's rule 39 (Ryan, 24 November: "I like hit for N, suffer N damage, and lose N hull as the format examples that we want"), given a heading of their own in the keywords list on his yes of 25 November to a Damage section in place of reminders on each tip. Listed, never matched in a line (Terms.UNMATCHED): "Hit" is a label's word. The text is a session's draft.
- **Suffer N damage** (implemented): The three ways damage lands, the standard's rule 39 (Ryan, 24 November: "I like hit for N, suffer N damage, and lose N hull as the format examples that we want"), given a heading of their own in the keywords list on his yes of 25 November to a Damage section in place of reminders on each tip. Listed, never matched in a line (Terms.UNMATCHED): "Hit" is a label's word. The text is a session's draft.
- **Lose N** (implemented): The three ways damage lands, the standard's rule 39 (Ryan, 24 November: "I like hit for N, suffer N damage, and lose N hull as the format examples that we want"), given a heading of their own in the keywords list on his yes of 25 November to a Damage section in place of reminders on each tip. Listed, never matched in a line (Terms.UNMATCHED): "Hit" is a label's word. The text is a session's draft.
- **HP** (implemented): A machine's health is its hull; the engine's code may say either word.
- **Shield** (implemented): Shield sizes are placeholders. No chassis regenerates: the reboot refills a shield, and a passive, a module or a status may grant a regen.
- **Heat** (implemented): Heat does nothing below the cap. Consider effects at high heat short of overflow. No chassis cools: the reboot vents, and a cooling a piece grants must stay below a typical weapon's heat or heat never matters (tuning).
- **Rift Pressure** (implemented): The interval step inside a battle (the escalation a stall would meet) is on the ramp's table at zero until the turtle read asks for it.
- **Rupture meter** (implemented): Shown as a bar under the gate's with a notch a Fracture, a first cut; the beats, the patrol left and the steps are placeholders.
- **Fracture** (implemented): The prize a Fracture may bring is not built (decided after the meter is played).
- **Gate Integrity** (implemented): The gate damage formula is a placeholder; city defences along the wall are not built.
- **Weapon** (implemented): The engine's kind is attack for a weapon and a debuff alike: a debuff is an attack of no damage (Face.is_debuff), so code asks is_weapon() for this word and is_attack() for both.
- **Spread** (implemented): Its number rides on the entry beside the keyword (cleave), and the validator asks for it on a weapon. The half it dealt from 26 October retired 28 October (Ryan): at single digits a neighbour's half killed no rank and file. A piece may carry it beside Penetrate, the plus round its target; Splash, the two under one word, was cut on 15 November (Ryan: "It might be a more interesting game with only the other area shapes, with a few select pieces carrying both spread and penetrate together").
- **Penetrate** (implemented): Its number rides on the entry beside the keyword (penetrate), and the validator asks for it on a weapon.
- **Every Sprite** (implemented): A keyword from 2 November (Ryan: 'Every foe is a targeting mode, just like spread, penetrate, and splash, it should be listed as such and given a keyword'), a targeting mode in its own right since 4 November ('Silence should not narrow targeting modes, that's why I'm switching them to targeting modes'), drawn in the die's targeting slot. A working name, the foes' Every Machine mirrored. A weapon's too since 12 November, when Sweep went (Ryan: the Whip Scorpion's and the Musk Ox's specials "a 'target all'"): it strikes every foe for its whole number and none is its one target (Ryan, 12 November: "Target all shouldn't need a target in the same way that sweep didn't. Why would only the first target pop shock? That's weird and useless"), so a Shock is doubled and spent on each and, with no primary target, no Ricochet follows it. No area keyword rides it.
- **Every Frame** (implemented): Every Foe's mirror on the team's side (2 November; a targeting mode since 4 November); a working name. Its mark is the three hexes under a low arch, its own cell lit (Ryan, 4 November: 'the difference is whether the center one is lit or not, its two modes, even if the every ally doesn't actually exist in game, yet'): no piece carries it yet. Never a vent's (the validator).
- **Every Other Frame** (implemented): Every Ally's other mode (4 November), the Mooring Screens' team shield; a working name. Its mark is Every Ally's with its own cell dark. Never a vent's (the validator).
- **Cryo** (implemented): Other pieces may lay it (marked for reuse as a healthier ally cooling than a vent). A rider on the mark is benched until the roster has room. The cooling a stack is a placeholder.
- **Ablate** (implemented): Its number rides on the face beside the keyword (ablate), and the validator asks for it. Burn until 15 November: the word is Ryan's, for an eroding that is not only fire ("Ablating or ablate is very clinical, it fits the military notation, and evokes eating though armour to me"). A session's draft, his to write.
- **Lure** (implemented): No status and no chip: the arrow is the record. A draw by an ally is parked (the bible's redirection row).
- **Exposed** (implemented): The formation word exposed stays rules text, so the status's id is exposure. The foes' half is Ryan's of 15 November (the vocabulary pass's fourth and fifth rounds), built 16 November: a tier-two foe's at the least, the validator refusing it on anything dealt at tier one ("only in formations that feel thematic and fair, so that the player has tools to answer by that point"), and one out at a time ("Enemy units should be smart enough to only try to Expose one player unit at a time"). Its carriers since 17 November: the Goblin Warchief, the Basilisk, the Alpha Warg, the Lich and the Rider of the Wild Hunt, each a move of its own, and the Piercing Eye, whose Gaze carries it as a rider. A blow's Expose lays nothing while a machine stands Exposed, so a foe whose one move it is marks every other round at the most. The foes' text is a session's draft, his to write.
- **Disrupt** (implemented): Deterministic: the next move in the foe's list that its conditions allow, so a boss steps through its pattern.
- **Brittle** (implemented): Its number rides on the face beside the keyword (brittle), and the validator asks for it. Flak on our side and Crush on the foes' until 15 November, one word on both since (Ryan: "Crushed and flak - agreed, brittle"). The word names the state, so a piece that lays it reads Brittle 2 and the Flak pieces keep their names; a verb for it is his to pick if he wants one. A session's draft, his to write.
- **Sapped** (implemented): The keyword that lays Ryan's Sapped (11 November), first on the Baboon's Redshift Emitter.
- **Aftershock** (implemented): The keyword that lays Ryan's Aftershock (30 November: "What if the rider is a new one: Aftershock (Debuff)"; "centres lay a stack too, its a normal rider"), first on the Giant Sloth's lights. Its number rides on the face beside it (aftershock), as Sap's does. Its text is a session's draft beside Sap's.
- **Volatile Gas** (implemented): The keyword that lays Ryan's Volatile Gas (27 November), first on the Cottonmouth's Volatile Gas Canister: "On Hit: Apply 1 Volatile Gas", in the standard's form (riders land at Resolve). Its number rides on the face beside it (volatile_gas), as Sap's does. The name shares its first word with Volatile, the hull cost a component prints; the text's matcher takes the longer name first.
- **Juggernaut** (implemented): Ryan, 3 December: "While the Boar has Barrier or Armoured, it has Juggernaut"; "Juggernaut (ability): Weapons gain: Ignores Armour". Never laid: held while its Frame has a Barrier or Armoured beside a passive that names it, read live (Effects.juggernaut), its rule its status's own. Until then Juggernaut Drive, a buff a Barrier granted, lifted by the next weapon (11 to 15 November its Breach).
- **Numbed** (implemented): Ryan's clock (2 November): the chip reads as the rounds until it can be stunned again, so the stacks land after the decay phase; a stun lock costs its resist and one every round, so an all-in stun team can brute-force a boss at a price, and a Purge is the other key. The resist numbers are placeholders (content's resist; the bosses' by hand).
- **Paradox** (implemented): The count is a placeholder (Ryan, 11 November: "we have no idea how many paradox stacks is balanced, we just decided on 3 or whatever as a placeholder without knowing how much status chips were going to get thrown around in the game as a whole"); a stack a debuff stack from that day, an application a stack since 30 November (his: "When any Sprite gains one or more stacks of a Debuff other than Paradox or Suppressed, that Sprite gains 1 Paradox"), at five.
- **Volatile** (implemented): Hull outright, where the Corrupted bite takes shield first. The number is a placeholder. A keyword with a chip until 26 October; a cost like heat since, so the die says the price and no chip does.
- **Shield cost** (implemented): No piece carries it yet; the numbers are content's.
- **Chain** (implemented): Ryan, 24 November, his text: "I want to change Chain. The under-armour ping is simpler. Resolve: All Sprites with Shock, Static, or Sonic Needle lose {N} HP." Static is the debuff of his Static machine of 4 November, not yet built (docs/briefs/aphelion_static.md), so only Shock and Sonic Needle conduct until it lands. His words, not yet signed on the Text tab; 25 November, of the conductors: "the only non-exclusive conductor is Shock. So it's possible that we just need to mention Shock specifically", so Sonic Needle's and Static's own tips say they conduct it.
- **Rapid** (implemented): Its limiter is its own switch-off, the entry dark for the rest of the round (Ryan, 12 November: "rapid gets its innate cooldown zero back without the explicit display"), which no cleanse lifts; a Rapid vent is never below tier three and a Rapid shield never below tier two (the bible's Rapid row).
- **Instant** (implemented): Ryan, 12 November: "the rapid no cooldown pieces change to a new keyword: Instant (reroll after use, can land on itself)". Every Instant piece carries a limiter, which the validator holds content to: a cooldown, heat, Volatile or a shield cost, or the store a charged form spends; a piece locked on a stepping die has the cylinder's odds (the Spin-Up's), and a piece Instant only while its machine rages has its heat (the Nemesis's Knuckles of Fury). An entry is Rapid or Instant, never both.
- **Jammed** (implemented): Disable until 15 November (Ryan: "Rename to Jammed"); the rider follows the pattern, Jam lays Jammed.
- **Destroy** (planned): Out of the engine since 4 December (Ryan: "cut destroy from the code and send to planned"), no foe having carried it; a Boss's ability may yet destroy a component ("There's a potential for a Boss ability to destroy a component, but that's not finalized"). Earlier, 15 November: "This can be a boss-level rider, that destroys the visible face if it damages hull at all. Only promoted form or superboss-level so we're not tuning the economy around it. No longer a general rule".
- **Drain** (implemented): The Vampire Lord's (30 October), its bite and, below half, a drain at every machine. The genre's word (Drain), and the soft counter section 2 asks for: Ablating never stops healing. The hull alone, so the shield answers it: a drain of shield and hull walled the slowest trio at every HP tried, the shield, its answer to every blow, doing nothing against the heal. A rider on its blows until 16 November, and the unit's own Ability since, on Ryan's mark of 15 November ("This should be moved to an ability on the unit since it's on every attack. Like the Nob"): a chip on the foe, every blow of its, and no word on the blow. The text is a session's draft, his to write.
- **Timid** (implemented): Ryan, 20 November: "goblins only attack when they have any buff, or are predicted to get one" and "If a goblin is getting a shield from its peer in the intent, it should queue an attack". The foes announce in the order they strike, so a goblin reads the moves already out ahead of it, never one after it. The name is his (20 November: "Rename Safety in Numbers to Timid"); the text a session's draft.
- **Swallow** (implemented): Floraison's (30 October). The rounds, 1 to 3, are the move's, and no damage lands on the machine while it is held. The early release (31 October, Ryan agreeing Claude's lean): a quarter of the swallower's HP lost since the swallow, Clair Obscur's stagger in its smallest form, a round of the team's focus; the swallower loses nothing else, since a lost action on top would be a stun. A machine let go in the player's turn acts that round.
- **Golden Rage** (implemented): The Thunder Ape's (4 November); see Golden. Its weight is content's, 2 so it comes about a round in three while calm.
- **Purge** (implemented): One id, dispel, on both sides (28 October); numbered 2 November (Ryan: "lower everything by N and price accordingly", a softer answer to armour and damage stacking that prices cheap and common; the Null Field Emitter at Purge 2, a placeholder). One purge on either side (Effects.purge): N stacks off every buff, whatever granted it (Ryan, 8 November: "A stack is a stack, doesn't matter where it came from"); retired with it the purge by source of 28 October (a die entry's stacks gone for good, a store's, a form's or a passive's put to sleep until the player's turn), which he called cryptic. What the unit is, its form or its passive mechanic, is an Ability and no buff, so no purge reaches it (the same day).
- **Cleanse** (implemented): A Sprite's Cleanse lifts Suppressed too since 26 November (Ryan: "Change the cleanse to remove suppress, I never approved that"), so its line says no more than a Frame's. Cleanse and Purge stay two effects (his the same day: "Keep cleanse and purge seperate, I was confused").
- **Pinned** (implemented): Ryan, 11 November: "The Flak pin should be its own status that gets applied for one turn. I assume we're going to want a similar one for burning as well." Pinned Flak until 15 November, and what it holds Brittle since; the name is his ("Just \"Pinned.\"").
- **Seared** (implemented): Ryan, 11 November: coded in beside Brittle's pin, "since the Mastema will want it as a fitted piece, if nothing else". No piece lays it yet. The name is his, 15 November: "Rename 'Seared.'"
- **Sapped** (implemented): Ryan, 11 November: "I'd like to code in Weaken ... Weaken (debuff): Deals 1 less damage per stack with attacks ... Weaken can apply to both sides, it's not a bad soft CC from the foes to apply"; then "Weaken can change till after it's next turn then, instead of round end. Let's use Sapped." So a foe's Sapped laid in its turn reaches the machine's next attack.
- **Aftershock** (implemented): Ryan, 30 November: "Aftershock (Debuff): / When Hit: Take another hit equal to 2 damage per stack of Aftershock. / Turn End: Remove Aftershock."; his event the same day: "hit by weapon works, i want it to synergize with other hit effects". Engine id aftershocked, since the keyword holds aftershock. The extra hit is a hit no use makes (the Sprite's Brittle, a Barrier and its Armour meet it), so it sets off no Aftershock, Shock or Cryo of its own; a Ricochet's hit is the Frame's and brings none. The text is his, put to the standard on his word of 1 December ("fix my rule writings if need be"): a hit for its number, its per-stack sum ({N}) and Remove all Aftershock, his "another hit" kept.
- **Volatile Gas** (implemented): Ryan, 27 November: "Volatile Gas (Debuff): Round End: Transform into another random debuff." His implementation rules, not for the player: "Can be any debuff that players can use, including exclusive ones like Vitriol where they make sense"; "if a non stacked debuff exists on a unit already (like shock), don't choose that one. Otherwise, everything is fair game and stacks"; "Suppress is obviously the high roll. If it's too easy, then we remove it"; and "it's fair to include conditional statuses if the condition is met. So pinned if the sprite hit has Brittle, sonic needle if the echidna is in the fight and functional, etc. Paradox if the baboon is present and functional, then." Built so: each stack draws its own debuff, each as likely, after every other end-of-round effect, from Ablate, Brittle, Cryo, Sapped, Shocked, Exposed, Suppressed and Vitriol, with Pinned on a Sprite carrying Brittle, Seared on one carrying Ablate, a Sonic Needle while the Echidna that lays them is in the fight and reaches it, and Paradox while a machine with the meter does; never one it carries that does not stack, nor one it is immune to; each lands as the team's mark does (a Ward turns it away). Left out, a session's lean: the Mine (its blast is the hit that laid it), the Web Bomb's mark (the high roll twice over), and the Mole's drill forms (their condition is the drill being in that Sprite). The round's preview draws nothing.
- **Exposed** (implemented): The id is exposure, since exposed names the formation word (and named an aim of the foes' until 17 November); a machine's is exposure_mech in the engine. The machine's half is Ryan's of 15 November, built 16 November: "all armour of all kinds"; "Exposed does not strip the petrel's resistant shield"; "keep the logic where enemies don't try and overkill. That helps keep it fair. So the whole field targets up until predicted death, then the rest pick intent targets as normal"; "Exposed sets the intents, everything after proceeds as normal"; "Lure wins". A session's reads where his words give none: a countdown's pick carried from the round before holds, and a machine out of reach (Phased as the round ended) draws nothing. Still his: whether a machine that stands Exposed may be marked again; built as no, so the whole field's fire comes every other round at most. The aim content called exposed went on 17 November with every aim of a foe's own. The machine's text is a session's draft, his to write.
- **Empowered** (implemented): Every grant is one status on the machine and the stacks add up. A halving rule has no duration, so a buff component grants stacks and no rounds. The name is a placeholder. It halves at END TURN since 16 November (Ryan: "Empowered should decay at the end of turn, clearly, not end of round"), so what a machine gains in the enemy's turn it carries whole into its next; at the round's end until then. One term for both sides since 26 November (Ryan: "'Both' empowereds? There should be only one."): the foes' Empowered, the engine's kindled (an add on a foe's attack where a machine's is an add on its attack's damage), reads as this entry (Terms.ALIASES).
- **Sealed** (implemented): One chip, renewing, never stacking: the armour it grants is tied to the form. The numbers are placeholders.
- **Changed Over** (implemented): A working name, Claude's draft of 11 November for Ryan to rewrite. Always on the Clydesdale from a skirmish's first round, its count the Carriage active, 1 for Alpha and 2 for Bravo (Ryan, 2 December: "The ability should always be present, showing which of the sets is active"), its chip wearing A or B and no number (his, the same day: "something that shows A or B for the two sets, so you don't need to tap"). Its tip a session's draft, a line a letter.
- **Cryo** (implemented): Engine id cryoed, since the keyword holds cryo; the player reads Cryo on both.
- **Armoured** (implemented): The engine id stays braced. One clock on both sides, the opening of its side's next turn (Ryan, 15 November: "The common "end" state between both sides is "start of their next turn.""; 16 November, of a machine's, which went at the round's end until then: "Armoured we should change so its end is symmetrical on both sides. Probably means until "start of its next turn.""). A machine's goes as the round opens, before the foes announce, so no blow lands between its old end and its new one. It takes no rounds from any grant.
- **Hardened Light** (implemented): Ryan, 18 November: "no innate shield armour. The Pulse grants one Hardened Light at tier 1. Hardened Light only decays when the shield breaks, and has a cap of 3 stacks"; "The reboot breaks it yes. When it breaks, it loses all of them. If it's weak, we'll buff it, but this is the best shape that doesn't add any weird exceptions. It contains high points and low points and that makes it interesting and healthy". Shield armour, never armour, so an Expose leaves it ("It's the only tank not weak to Expose"), and it takes nothing off a blow on bare hull, a tick or a burn. What reopens it: a Purge proving too threatening, which moves it to a resource bar in place of a buff (his word the same day). His name of 17 November; the session's Hardened before it, a stack off each turn start for a day.
- **Primed** (implemented): The third primer since 15 November, beside Charged and Supercooled (Ryan: "give it the same format as cryo ... use a stack on firing"; "Primed - agreed, how many Ablate stacks does each Primed stack apply? Just one, like supercooled?"; one, since Ablate 1 on a gun measures as about the point a Charged stack's Shock does). Until then every blow left a stack of Ablating a stack of Primed, for a buff's rounds on a machine and one move on a foe. A placeholder name.
- **Jammed** (implemented): Disabled until 15 November (Ryan: "Rename to Jammed"). The engine's own name for an entry switched off, by a jam or by a cooldown, stays disabled.
- **Corrupted** (implemented): The bite is the status's own number in the engine's table, a placeholder.
- **Phased** (implemented): Ryan's rule, 19 November: "Phased: Cannot be targeted, damaged, or affected in any way by non-phased units"; wanted "more core than niche". His three readings, 27 November: a status already on a unit is the unit's own, an effect's source being the unit that lands it now; every effect has a unit as its source; the two guards stay (the last foe standing never fades, none is out two rounds running). So only a Phased unit reaches a Phased unit, on both sides, an ally's help included; everything it carries acts on it, its heat burns it and its own entry's costs land. When it is granted is his of 15 November: "all sources of Phased should say "at the end of this round, grant Phased.""; "it's a safe reboot if you can pull it off. All phased granters need to be gated, it should be earned, with the caveat that you have to survive the current round". Engine ids phased and phasing, the wait a source lays, a buff a Purge takes. It may spend on itself (19 November: "I didn't count self targeting as targeting. A technicality"). Retired with the form it replaced (out of reach of both sides): its heat not burning it, its statuses ticking and taking nothing, an entry's bite blocked, his rulings of 16 November. The reactive form, granted at once, is a trial (TRIALS, PHASED); more foes and pieces that phase are proposed first (docs/domain_statuses_proposal.md).
- **Phasing** (implemented): The wait for Phased (Effects.STATUS phasing), the chip on a dashed edge a source lays as it grants Phased, which lands as the round ends (Ryan, 15 November: "all sources of Phased should say 'at the end of this round, grant Phased'"). Its own tip on his mark of 28 November (the terminology page's wait for Phased, B), where it had opened Phased's. A Purge takes it as a buff; a unit wrecked or defeated before the round ends gains nothing, unsaid. The tip is a session's draft, his B.
- **Ablate** (implemented): Engine ids ablating (a foe's) and ablating_mech (a machine's). Ryan's rule, 15 November, in the place of Burning as heat on a machine: "hits shield first, I think. Pretty deadly otherwise. Bypasses armour when damaging hull"; "Tick of ablate ignores barrier yes". A Phased machine takes no point and its stack fades all the same, and a Swallowed one's stacks wait (Ryan, 16 November: "Everything ticks during phased. It doesn't take damage but it's a way of waiting out a debuff"; "Swallowed it's out of play so everything should pause"). The foes' numbers are still the ones sized as heat, his to set. A session's draft, his to write.
- **Vitriol** (implemented): Only the funnel-web's passive lays it; a keyword that ever carries it shares the word. Whether a tick passes Guarded is the parts' question, as Ablating's is. The word Corroded is kept for a foe's damage over time on machines.
- **Web Bomb** (implemented): The burst catches the next foe to act beside it in its rank, the one to its left when none stands to its right; on a foe already suppressed it is wasted, and each half feeds the Paradox as the Suppress keyword's does. Named for its piece and its rider no keyword since 15 November (Ryan: "I don't think the rider needs to be listed as a keyword. It's a unique effect, and the debuff can be renamed \"web bomb.\""); the id is the engine's.
- **Caustic Coating** (implemented): Ryan, 28 November, the Cottonmouth's Stalker: "Caustic Coating: Weapons Gain: Hit: Ignore 1 armour per stack. Then, if no armour remains, +2 damage." It lasts the skirmish (his: "because no duration is defined"). A buff, so a Purge takes stacks. The +2 is flat, once a hit, on any hit that leaves the foe no armour (an unarmoured foe's whole bite with one stack); Armour capitalised and ({N}) on the per-stack line by the text standard.
- **Spun Up** (implemented): Ryan, 26 November: "Spun up needs to go to 1 at base, the 2 was a holdover from larger numbers", and his line "Weapons Gain: Commit: Consume all stacks to gain +1 damage per stack ({N})". Spent whole by the next weapon, equipment leaving it (26 October).
- **Maximum Overdrive** (implemented): The Puffin's Overdrive Injector grants it in the Afterburner direction in the place of Empowered, a stack per 2 Heat moved (Ryan, 7 December: "Injector buff: Maximum Overdrive. Let's still try per two since that 15 is over 5 turns. That's a long time. Ablate is high value and low tempo, right?"; his idea of 5 December: "another new buff that gives Ablate on next hit (since Primed isn't actually that impactful, requiring multiple turns if the stack count was large)"). The name is his. The session's readings, his to turn: it waits for its Frame's next weapon across turns as the primers do, and that weapon's use lays every stack on its target alone, once, a Sprite its area reaches taking none and a kill wasting it. The tip is a session's draft.
- **Ricochet** (implemented): Ryan, 12 November: "Ricochet (buff): After firing a weapon, it hits the primary target 1 more time per stack, dealing 1 damage each time and applying all effects other than area keywords"; "I'm leaving what applies in the ricochets open, if applying unique effects N more times is broken, then we dial it back and explicitly say 'keywords' instead of 'effects'"; 11 November: "Lose half stacks of Ricochet on any hull damage". His first thought, a Ricochet on every foe a weapon hits, he dropped with Sweep. Claude's readings, built on his go and his to move: 1 in place of the entry's number and of its reads of the foe, the firer's adds on it; half rounded down at each blow, bite or overheat that takes hull, so a lone stack is lost; no cap; a buff a Purge takes.
- **Essence** (implemented): Ryan's rework of 12 November, Souls then; Essence his name of 15 November ("Rename souls to Essence"). No cap by his call ("as part of the fantasy"), so it is no store, which is capped and wears a bar: an Ability, a chip with its count. The kill's flare is once a round, as it ends, when an attack of the Ammit's killed in it (Ryan, 16 November: "at the end of a round where the Ammit killed at least one enemy"); once an attack that killed from 12 November until then ("Flaring twice for an AoE is probably wrong, let's make it 'one of more killed' by an attack"), and once for each foe in the first build. The text is a session's draft.
- **Aile Boost** (implemented): Ryan, 19 November: "Rapid. Next weapon strike gains Indirect reach"; "Next weapon strike -> Next weapon fired. Applies to the whole spend"; "Booster's buff is the booster's name". The text is a session's draft.
- **Aile Blitz** (implemented): Ryan, 19 November: "Aile Booster -> Aile Blitzer: 'Rapid. Next weapon strike gains Indirect reach and ignores armour.'"; its name his ("'Aile Blitz'"). The text is a session's draft.
- **Aile Assault** (implemented): Ryan, 19 November: "Aile Booster -> Aile Assaulter: 'Rapid. Next weapon strike gains Indirect reach. Gain 1 Empowered.'"; its name his ("'Aile Assault'"). The text is a session's draft.
- **Parry** (implemented): Ryan, 19 November: "Parry: 'The first weapon fired next turn gains bonus damage equal to half of all damage blocked by this machine this round (rounded down).'" What is blocked, his answer that day: what a Barrier and armour keep off, never the shield's soak. His of the same day, on the bonus: "Can we change it to 'next strike' instead?" (every strike of the next weapon, his first wording, made a busted area of the rifle that follows the shield), the next strike the spend's first blow by his strike order. Claude's reading: the count runs from the moment it is gained. It pays half the blow a Barrier stops, so a boss's biggest blow pays most, beside his taste of October ("No reward for being struck that scales with the enemy's blows"): his of 19 November, "The duelist is supposed to be a boss-killer, and this is a tier-3 capstone, yes, so it can be powerful". Since 29 November two statuses, every count a stack (Ryan: "Everything should be a stack, writing Parry and Appropriated as 'values' felt wrong"; "Let's go with 'Buckler Up' and Parry"): Buckler Up, what the Buckler grants, turns each blow's blocked damage into Parry, a stack a 2 of it rounded down a blow, and Parry adds a point a stack to every hit of the next weapon (his: "the numbers change was both meant as a slight nerf, and cleanup for gameplay clarity and expectations"); one status could not hold both, its Turn End taking the Buckler's grant before a Sprite hit it. His of the same day, on every hit: "I think we try Parry like this and if the rifle is busted like I thought, or multi hit weapons are just crazy, we dial it back." The text is his of 29 November, in stacks.
- **Buckler Up** (implemented): The Beam Buckler's guard (Ryan, 29 November: "Let's go with 'Buckler Up' and Parry"), granted with its Barrier and Ward in the Frames' turn and standing through the Sprites' turn: each blow's damage kept off, by anything that prevents it (his: "Buckler up should proc on all forms of damage prevention, whatever that might be. Don't want to add something just to have to go back to this list"), gains its machine 1 Parry a 2 of it, rounded down a blow: what a lower damage received keeps off (Hardened Light, a passive's), the whole blow a Barrier negates, and what armour takes. Never the shield's soak: "I don't think people reading would consider shield to be damage prevention." His line, in stacks.
- **Essence Flare** (implemented): Ryan, 12 November: "No Empowered decays this round. And I mean none, not ally or enemy." Pinned Empowered until 15 November, a chip on every unit holding Empowered and the round's own rule; then his: "This is not pinned empowered, this is an Ammit specific buff. I would give it to the Ammit only, even though it affects the whole battlefield"; "Grants the no-decay state which is represented as a buff on the Ammit called Essence Flare." That a Purge ends the hold follows from its being a buff.
- **Sustained Recoil** (implemented): Ryan, 26 November: "Sustained Recoil (Resource): Max 5 stacks. At 5 stacks, the next weapon hit deals double damage." Every weapon hit, an area's included, adds a stack; the hit that finds five consumes them all. Its bar has five cells, glowing and pulsing whole while full (his: "indicating the next shot is the sixth"). The six-shot count it replaced (shots) is git's.
- **Brittle** (implemented): Engine ids brittled (a foe's) and brittled_mech (a machine's). Flak on a foe (Wainwright & Sutler's on-hit, 19 October) and Crushed on a machine (the World Eater's pin, 4 November, Monster Hunter's Defense Down by archetype; Ryan: "that inflicts Defense Down in game, something we don't have") until 15 November, folded on Ryan's mark ("We could consider making this one symmetrical and folding it into Flak as well, changing the name so it works on both sides") and his "agreed, brittle". One clock, the halving: a machine's stood whole through the next round until then, so a foe's Brittle 1 was the pack's for the turn it was laid in and gone by the next, and a foe lays 2 at the least since 16 November (Ryan: "Buffs and debuffs that decay at end of round should just have a minimum of 2"; the validator holds a foe's moves to it, and our own pieces are not held to it: "The minimum 2 is different for the player since they can sequence. So I wouldn't make it a blanket rule"). Adds before multiplies and before armour, to a weapon's blow of 0 too (Ryan, 25 October: "Flak and overcharge exist in part to get past armour"), so a Shocked foe carrying Brittle takes blow plus Brittle, doubled. Numbers are placeholders; Brittle beside Empowered at a point a stack each may read too strong, the two read together on the Prairie Dog's rows. A session's draft, his to write. It halves as its carrier's turn starts since 16 November (his four places, Brittle with what ends at a turn's start; at the round's end until then, no blow apart).
- **Destroyed component** (planned): Planned with Destroy, the one thing that destroyed a component, out of the engine since 4 December (Ryan: "cut destroy from the code and send to planned").
- **Mine** (implemented): Ryan, 9 November: "the lammergeier basically converts all hits to AoE hits, at the cost of a delay until Death". One Mine a spend at a flat 2 ("then look at per hit later if it's weak"); its riders the spend's whole result on the foe ("the mine should take the entire result of the spend, then apply it. So a 3-hit flak that burns 1 per hit if the target is under 50% HP, would result in adding a 2 damage mine with 3 flak, and 0-3 burn"), every hit's stacks as its machine deepened and doubled them and a gated keyword where its gate held ("if a gate is met when fired only, then apply it"); the numbered ones add up and the rest ride once; Chain rides as its arcs (Claude's lean, which he took); in the enemy's turn a Mine's Disrupt does nothing; a Suppress rides as fired, each foe the blast meets judging its own Numbed (Claude's read; Ryan: "Your reads are correct"). A mark the team laid: a Ward turns it away, a foe's cleanse takes it, the Paradox counts it. A foe taken into a merge hands its Mine to the merger.
- **Massive** (implemented): Spread treats it as a front-rank neighbour; Penetrate finds nothing behind it.
- **Movespeed** (implemented): Every chassis's move is a placeholder set by size and role; what crossing water and walls is worth is the pricing run's to read (28 October).
- **Walk** (implemented): A pack with no way to the gate waits, and the map says so.
- **Carry** (implemented): A landing animation or a redistribution on landing may come later.
- **Engage range** (implemented): One number in the engine, the engage range (Unit.ENGAGE_RANGE, a placeholder: adjacency), serving the machines' reach onto a pack, the hunters' catch and the ring drawn; the hunters' pounce of two (Ryan, 29 October, "wolfs pounce") retired 10 November with the body blocking, so the catch is "the same melee engage range as everyone else" (Ryan); no foe or composition carries a ring since 8 November.
- **Behaviour** (implemented): Push and hunt are the only behaviours; the hunters' caveats are placeholders.
- **Footprint** (implemented): Footprints do not rotate with facing.
- **Composition** (implemented): Each tier's compositions are partitioned from its list as placeholders for Ryan's marks; the escorts are written for their bosses by tier.
- **Patrol** (implemented): The tier-one patrols read as a lone starter's fight on the greedy rung, not a tenth of its hull (docs/measurements.md, 30 October); their sizes are Ryan's to mark.
- **Formation** (implemented): The word also names the skirmish's two ranks; the context tells them apart.
- **Tear** (implemented): Drawn as a first cut for the phone; its mark and its opening are to judge running (RIFTGATE_PEAK_DEBUG=1 peaks every enemy turn).
- **Seam** (implemented): Its start and its growth a round are placeholders for his eye (Bleed.seam_start_hex, Bleed.seam_grow_hex; the map tuner moves both).
- **Ruins** (implemented): No skirmish condition yet; what terrain does in a fight is section 12's question.
- **Water** (implemented): No skirmish condition yet (section 12). Each map shape lays its own water (a fat river with its narrows, a delta's channels, ponds, a pond, the gorge's flooded channels, or none: the city has none). Since 29 October the horde wades it as the ground machines do, so water slows a crossing and never walls it; the crossing guarantee binds the walls.
- **City defence** (planned): No die and no rule yet: how gate defences work is section 12's question.
- **On struck** (implemented): Its carriers the Echidna's Sonic Needles (Ryan, 20 November: "getting struck by one, grants that foe a stack of Sonic Needle") and the Nemesis's heat (24 November: "When Hit: gain 1 heat"). The codex is a session's draft.
- **On shield gain** (implemented): No content uses it yet.
- **On shielding an ally** (implemented): Fires on the spend, whatever the shield gained, so a shield die on a topped-up ally still does its other work.
- **On buffing an ally** (implemented): Its carrier the Puffin's pull (Ryan, 11 November: "Using an equipment on an ally moves some of its heat to the Puffin"; 19 November: "I think 4 for the Puffin"). The piece that passes heat fires none: its heat goes the other way. The codex is a session's draft.
- **On skirmish start** (implemented): The Ammit's passive uses it.
- **On applying stacks** (implemented): Shocked and Suppressed are not stacks, so it never touches them.
- **On hull damage** (implemented): The hook for the pinned berserker idea too; the Nemesis's Berserker, a heat for hull lost (24 November).
- **On a blow blocked** (implemented): The Nemesis's Breaker, two heat a blow blocked (Ryan, 11 November: per blow, "that lets it scrap against the comp its supposed to"; on its passive from 23 to 24 November, its branch's since).
- **Turn Start** (implemented): The Whip Scorpion's Obliterator (Ryan, 24 November: "Turn Start: Gain 1 heat"). The codex is a session's draft.
- **At the end of a round it killed in** (implemented): Ryan, 16 November, the Ammit's passive in his words: "At the start of the skirmish, or at the end of a round where the Ammit killed at least one enemy, the Essences Flare, granting 1 Empowered per 5 Essences it holds." A kill is an attack's, as the kill trigger counts it; a machine wrecked in the enemy's turn fires nothing.
- **On a foe killed** (implemented): Built 12 November for the Ammit's Souls. It fires once for each foe that falls, which is what the trigger is: no effect opts into the count. A foe getting back up, a part and a Bomb's burst are no kill and fire nothing.
- **On damaging a foe** (implemented): Built for the Skua's rewrite (Ryan, 11 November: "Damaging an enemy grants it a stack of Ricochet (once per turn)"). The stack lands after the spend that earned it, so none of that spend's shots bounce off it. The once-a-round gate is the effect's own (once: round), open to any effect an event fires.
- **On use** (implemented): Built for the Cassowary's Deadeye II (Ryan, 26 November: "All Components gain: Resolve: Gain 1 Sustained Recoil"). It fires after the use's own reads: the Negentropy Spinner's advance reads the count before its Resolve adds one. A stack it lays on a store stops at the store's cap. Only stack_status runs on it today.
- **Roll** (implemented): The Giant Sloth's Power (Ryan, 29 November: "every time its die rolls ... it gains Power"). The Cassowary's "Roll:" reads the same event, its stepping die's rule. Only stack_status runs on it today. The codex is a session's draft.
- **Gaining Juggernaut** (implemented): The Wild Boar's Unstoppable I (Ryan, 3 December: "Juggernaut gains: When gained, Cleanse self"). Read as a use ends: only a use lays a Barrier or Armoured on a Frame. Only cleanse_self runs on it today. The codex is a session's draft.
- **Swapping Carriages** (implemented): The Clydesdale's Workhorse I (Ryan, 2 December: "Swapping Carriages from Alpha to Bravo gives 1 Armoured. Swapping from Bravo to Alpha gives 1 Empowered"), its condition the Carriage active after the swap (when carriage). Only stack_status runs on it today. The codex is a session's draft.
- **Buffed** (implemented): The Giant Sloth's Power (Ryan, 30 November: "Commits a die can change to \"Buffed:\""; every buff it gains, his reading of that day). The bot's what-ifs fire none, and nothing a passive on it grants fires it again. Only stack_status runs on it today. The codex is a session's draft.
- **Command die** (planned): Open question: whether the command die exists at all, or one-shots only.
- **Reward pick** (planned): Built without one (Ryan, 24 October: maybe not warranted at all); decided after the meter is played, with the economy pass.
- **City ability** (planned): Consider range limits from the gate so the push north leaves support behind.
- **Tier** (implemented): Shown on the front's card when the mission map comes; today the campaign runs headless.
- **Ramp** (implemented): One table of placeholders (sim/ramp.gd), read by the campaign runner and moved on Ryan's word; the timer's 12 reads as the old clock's number (docs/measurements.md, 30 October).
- **Cooldown** (implemented): A price as heat is. Counted after the round of the spend since 12 November (Ryan: "change the count so 1 is how I intended"; the round of the spend counted from 14 October, when a weapon's 1 cost nothing, the die spent for the round anyway). The city's battlefield abilities count their own cooldowns in phases.
- **Grants a reroll** (implemented): The Rallied buff until 15 November (Ryan's mark: "This doesn't need to be a temporary buff or a keyword ... We can communicate by highlighting the reroll button as part of the preview, if one will be granted"; the grant passing the round's two: "allow it"). A reroll the Horn grants still counts toward the Muster when spent on the carrier. A session's draft, his to write.
- **Component** (implemented): Multi-slot components were set aside as invisible complexity.
- **Integrated component** (implemented): Never bought open. Locked pieces are powerful and unique, never blueprints, so no hardpoint stocks one and none carries a tier (the validator holds it; ContentDB.component_tier answers 0).
- **Module** (implemented): Fitted in the harness and the quick campaign's hangar: the campaign's roster, the loot that drops them and its hangar wait for the economy pass and the hangar screen.
- **On injury** (planned): Planned with Destroy, out of the engine since 4 December (Ryan: "cut destroy from the code and send to planned"); the Reinforced Skeleton's trigger, planned with it ("Same with skeleton, no destroy isnt a good passive anymore").
- **Armour** (implemented): Numbers are placeholders.
- **Self-Destruct** (implemented): A property of a foe's attack action. A self-destructing foe counts as a kill like any other.
- **Every Frame** (implemented): A property of a foe's attack action. Its number is per machine, so a move with it is priced well under a single blow from the same foe. The name is a working one.
- **Every Sprite** (implemented): A Sprite's move over its whole side (30 November, Ryan's yes to the session's A): a rally, a wall over every Sprite and a ward read "Target: Every Sprite", where the reach's tip alone had opened over them. The mirror of Every Frame's two entries, so a tap on the name shows both, the reach's and this.
- **Last Gasp** (implemented): Content: on_death.blow, an attack's shape (name, factor, strikes, keywords), beside or instead of a split. The Gargantuan King's Meteor (30 October). A short list of steps since 16 November, on Ryan's mark of 15 November ('foes who, say buff others on death, or debuff on death'): the blow may carry also, and on_death.act is one special in a blow's place with its own also, each an effect a fall may do (Foe.FALL_EFFECTS). Carriers of more than a blow since 17 November, on his yes to the bench: the Mandragora line's scream, the Gorgon's dying gaze, the Salamander's embers and the Lich's, which takes back the readiness it gave (unready_all, a fall's by sense). The codex is a session's draft for them. The word is his: Last Gasp, his pick on the terminology page of 28 November, for Last Act ('maybe rename to something more interesting'). A single blow lands on the machine that made the kill since 17 November, as a curse does (Ryan, of the Dread Knight's Death Throes: 'yes, hit its killer, if it has one'); it followed the foe's own pick until then.
- **Parts** (implemented): Content: parts (foe ids), guard (all or any), regrow_parts (rounds). Parts are found by pack and type, one deep, and each takes a cell of its pack's grid. The Fallen Weapon's two eyes and the Obsidian Tyrant's rider (30 October); a move may open once a part has fallen (part_fallen).
- **Countdown** (implemented): Ryan's line, 29 November: "Round Start: Reduce stacks by 1. At 0: The Obsidian Tyrant uses Firestorm this round.", its threshold in the standard's form (rule 10's At N stacks). A count on a chip toward a move of the Sprite's own (countdown on the move), run as the round opens while the Sprite acts as ever: no move winds up in reach (his, the same day: "What do you mean wind up? Like, it takes a turn doing nothing? None of these are even close to threatening enough to warrant that. When a boss fight lasts like 6-8 rounds at most (or that's the goal), every turn taken off by the enemy is a significant chunk of the fight played in complete safety"). Kept only where thematic and really lethal (his: "to earn that, it needs to be REALLY lethal"): the Obsidian Tyrant's Firestorm ("this is a detonation so the countdown makes sense, especially since it has no particular target") and the Balloon's Self-Destruct ("Self destruct should still be a countdown, but in the same way as firestorm"). It starts the first Round Start the move's condition holds with no count running, at the move's countdown; at 0 the move is the Sprite's move that round, and once used the count is done, to start again the next Round Start its condition holds. A stun or a Disrupt turns the round's move alone, so neither moves the count; at 0 a stun holds the counted move a round, and so does a Disrupt where one lands (none lands on the Tyrant then: its immunity). {sprite} is the Sprite open by its name with its article (the Balloon, the Obsidian Tyrant), "the Sprite" in the list; {move} the move it counts toward, "the move" in the list.
- **Fixed** (implemented): Ryan, 24 November, for the third case in a week (the Nemesis's Rage, the Mole's burrow, the Whip Scorpion's reboot that puts the Death Ray on its die): "It might want a keyword: 'Fixed: Knuckles of Fury'. Fixed: Only the specified component may be used." The kit word it would have met became Integrated the same day ("I'd rather change Fixed a chassis locked components to Integrated"). A word of the text: each piece's own engine path holds its die to its one component.
- **Gated** (implemented): Suppress alone carries a gate today. A working name for Ryan's name pass.
- **Ignores Armour** (implemented): Ryan, 15 November, with Breach cut on both sides: "I would remove Breach from the player's side. Ignores armour can be an explicitly written out property"; "the player armour piercing pieces should be higher tier, obviously, or gated, I think. Else they become obvious best faces for certain domains". On the Ammit's Soulcutter Talons, the Wild Boar's next weapon after a Barrier, and the Overclocked Railgun, whose tier is the component pass's. A session's draft, his to write.
- **Strikes** (implemented): Heat is paid once per use, not per strike.
- **Always on** (implemented): Every read asks the pipeline; nothing is written to a stat or a component, so an effect that is gone stops answering. A static reach rule cannot be conditioned on reach.
- **Order of operations** (implemented): Refit (the hangar) is what changes loadout-scoped effects; not built.
- **Rage** (implemented): Ryan, 23 November: "When the Nemesis starts its turn with heat at or over max, it gains the unpurgable status Rage: Remove all debuffs on self. Immune to all debuffs. The only component available is Knuckles of Fury"; "Rage ends when the Nemesis' heat reaches zero, at which point it immediately reboots, regardless of how it got there." Its debuffs are the statuses a foe lays on a machine, the ones a Cleanse lifts. Its heat comes from the blows it takes and its own blows a foe's armour or Barrier takes whole, by the rules its rage was banked by from 11 November. The text is a session's draft. Its cleanse is once as it is gained, its immunity the rest (Ryan, 3 December, of the line that read as a cleanse every turn: "instead of cleansing every round like it does now, which is janky"), as the Wild Boar's Juggernaut under Unstoppable I.
- **Ore** (implemented): Ryan, 20 November: "Damaging a foe grants one stack of Ore (max 3). At 3, base armour increases by 1 (represented by an ability chip)." The engine id stays hopper. What the Ore is worth is the Ore chip (ore_plate), an Ability. The four loads and their Armoured of 31 October and 10 November are git's.
- **Ore** (implemented): Ryan, 20 November: "It's no longer cleansable, represented as an Ore ability chip." Its stacks are the armour, set from the Ore held (Effects._plate).
- **Scorched** (implemented): Placeholder numbers.
- **Overheated** (implemented): The reboot's (Ryan, 13 November: "an uncleanseable debuff on the unit, a stack for every point of heat"), read off the gauge and no status of the engine's table. A session's draft, his to write. The hull a stack burns is the trial's OVERHEAT dial, one the game's.
- **Broken** (implemented): The reboot's (Ryan, 13 November: "the unit cannot gain shield by any method"; "you can break yourself"), a state of the machine and no status of the engine's table. A session's draft, his to write.
- **Rebooting** (implemented): The reboot (Ryan, 13 November; folded in 15 November), a state of the machine and no status of the engine's table. A session's draft, his to write.
- **Enraged** (implemented): The rage's value and the Nob's numbers are placeholders. Permanent for the fight, as built (Ryan, 4 November: "Nob permanent"; Claude's lean, since an elite's job is to make the player change plan). The rage is the foe's own from the start since 8 November: it was a Bellow, the Nob's opening move, so its first round fed nothing (Ryan: "It's not innate? ... That is so unbelievably incorrect").
- **Golden** (implemented): Monster Hunter's Rajang by archetype, Ryan's read of 4 November (the golden rage "is a mode, not an attack ... a cycle that forces the player into a cycle of attack and defense, broken by a bold player with great timing"). Claude's translation: the window is the decision, shield through its rounds or burst a quarter of its HP through the extra plate to stagger it; the lost action is the bold play's pay, where the swallow's release loses none (the stun row's care; the exit if it reads as a free stun). The add is the move's value and the plate a point; numbers placeholders.
- **Aloft** (implemented): Ryan, 16 November: "I think the stoop can make it untargetable, yes. I don't think I'd call it phased though, it should still take damage from its riders, unlike phased. So it's different, should be a different buff, could be unique to the Roc for now if nothing else has that shape." And 17 November: "I'd say the roc doesn't get splashed while aloft." 29 November: "Jump and the climb should both grant aloft and then hit the next turn. Those shouldn't have changed, they're different because the unit isn't just sitting there trying to get killed while it charges up." Content: aloft on a blow (Foe.climbs), the Rocs' Stoop and the Lancer's Jump: used on the ground its foe gains Aloft and lands nothing, and the next turn, up, its move holds and hits, then Aloft goes. Built on his second ruling as nothing new reaching it at all, with an aim or without, so equipment over every foe passes it by as a blast does and nothing breaks off a climb once it is up; what it carries is its own, a web and a Mine on it included, and a web's stun holds the dive a round. The name is a working one, his to change.
- **Appropriated** (implemented): Ryan's mark of 15 November on the steal rider: "Doesn't need to be it's own rider. It grants Jammed on the target, and Gilgamesh gains Appropriated with the value. The ability should be renamed to Collect." Built 16 November as the first move written in steps: a blow that jams, then a step of its own (appropriate). His Ability, a count on his chip that follows what he holds (Ryan, the same day, of the purgeable buff a session had read from "gains": "I think Appropriated is a balance read. Maybe make it his ability, a number that fluctuates depending on what he's currently holding"). The swing is one strike at the piece's number, whatever strikes the piece had, and no keyword of the piece rides it. The steal rider and the foe's own field for what it held left the engine with it. The text is a session's draft.
- **Swallowed** (implemented): Out of play, so everything it carries pauses (Ryan, 16 November: "Swallowed it's out of play so everything should pause"), where a Phased machine's ticks on: its Ablating, Scorched and Sapped wait, its Empowered and Brittle do not halve, its Regenerating pays nothing, it neither cools nor regenerates, a buff of its own holds nothing on the field (Essence Flare), and every timed status on it, a cooldown and a jam among them, moves a round later for each round's end it sits out: the rounds it sat out never came for it. Let go as its swallow's rounds run out, it is back before that round's end is read, the end it was owed from the round it was taken in; let go sooner, it goes on from where it stood. The swallow's own rounds run. It burns nothing while it is out and burns the turn it is back. A session's reads: an event of its fight still reaches it (a foe felled banks an Ammit's Essence), and a reboot it had begun before it was taken still recovers as the next round opens, the second half of a turn already given. Nothing cleanses it.
- **Knell** (implemented): The Reaper's doom (Ryan, 29 November: "Both deaths knell and omen, to me, sound like statuses that the boss would apply to a target"; "apply a debuff that ticks down at the end of the target's turn. Two stacks, leaves you two turns to deal with it, maybe risking a reboot, and on the end of turn 2 it strikes with an animation, then the enemies take their turns"). Its blow is its own (Effects.STATUS knell's blow), a placeholder. It strikes after its caster falls, a status laid being its carrier's own. A Cleanse lifts it and a Ward turns it away. The text is a session's draft.
- **Omen** (implemented): The Augur's doom, the Knell's shape (Ryan, 29 November). Its blow is its own, a placeholder. Her Harvest is a blow at every machine of its own and reads no Omen (his: "that's just flavour text you wrote as mechanically it has nothing to do with Omen right now"). The text is a session's draft.
- **Approach** (implemented): The Pilgrim's walk, the Tonberry's (Ryan, 29 November: "Tonberry I think is more of a countdown to UNLOCK it's stab move. After which it can stab as much as it wants. That's more or less how the original worked"; of a countdown kept, "to earn that, it needs to be REALLY lethal"). 3 stacks from the fight's start, a placeholder; the knife's number is his to raise. An Ability: nothing strips it. It names the Chef's Knife, the one move locked behind it today; another carrier would take a fill. The text is a session's draft.
- **Ability** (implemented): Ryan, 8 November, of the Nob's rage: "Nob, and any other enemies with a passive ability, should have an unpurgable passive chip that points out what's going on. Plus, that's how slay the Spire works, where he comes from. It's not a Buff, it's not a Debuff, it's labelled as an Ability, so it doesn't get purged. Can use this for player units as well, like the armadillo's form. Golden rage should be an ability chip too." The tile is a placeholder look, to judge on the phone (RIFTGATE_ABILITY_DEBUG=1).
- **Ward** (implemented): A foe's move that lays a debuff without a blow is a rider too (Ryan, 25 October: "Should stop all riders, even from non-damaging attacks"), so a Stoke, a Stone, an Eruption on every machine and a Diamond Dust all pass a warded machine by. A foe's Ward (28 October) turns the team's marks (Effects.TEAM_MARKS), and since 2 November a stun and a Purge too, on either side, and stands (Ryan: nothing but damage lands on a Warded foe; the exception that let a stun through went with Numbed's roll).
- **Muster** (implemented): Every number is a placeholder; carrying it between fights is section 12's heat question.
- **Charged** (implemented): The Shock primer (Ryan, 2 November), Primed's cousin, so Chain is the arcs alone and the Shock supply is a kit choice; a keyword on the weapon fired, never a mark per hit (3 November: "a multi-hit weapon with Shock would apply it after both hits"), so a strikes gun never cashes what it just laid. Its first granter is the Storm Petrel's lure in its Striker branch (17 November: "adds a self-grant of Charged stacks to the lure"), two stacks a spend.
- **Supercooled** (implemented): The Cryo primer (Ryan, 2 November: "laying 1 cryo at a time makes sense, keeps it a little unique, and avoids massive cooling spikes"; the name his pick), so any gun is a Cryo setter for a turn and the Cryo synergies open past the Cryo Flinger; a stack a strike after the hits (3 November: "resulting in 2 applications, not apply-cash-apply-cash, and not hit-hit-apply once"). No piece grants it yet.
- **Regenerating** (implemented): One clock on both sides since 15 November (Ryan: "These are structured as 'Regen 1 per stack' and I'd give all sources either a fixed duration, say 2 or 3 turns, or have it decay one stack at a time"; "Regenerating - agreed"), Ablating's turned round; a value at each of three turns until then. The machine half, built 30 October for the Storm Petrel's lock, which lays it no longer since its rework of 17 November, is kept with no piece granting it on Ryan's word of that day: "put machine regeneration back, that will literally be added in this session probably". Bought by whatever grants it, so a foe's purge takes it. The numbers are placeholders, the foes' unmoved by the new clock.
- **Coolant** (implemented): Regenerating's twin in Heat (4 December), for the commander's team cooling on Ryan's list of 3 December ("Team wide passive cooling for a couple rounds") and his word of 4 December ("The team Regen and cooling are worth testing, I think. The numbers would need to be tight"): a point of Heat lost a stack as its Frame's turn ends, after its Regenerating and before the overheat burns, then a stack fades. A sealed Frame's stops, as its cooling does (the Polar Bear's Lockdown), unsaid. Cooling is the engine's stat word, which no piece grants since the reboot, so the status has a name of its own. A working name and a session's draft, his to write.
- **Ammo** (implemented): Never a buff, so no Purge reaches it. If ammo runs plentiful, the vents' and shields' reloads or the trickle come down.
- **Burrowed** (implemented): Ryan, 16 November: "Instead of Reboot, it Burrows. While burrowed, it gains a unpurgable buff called 'Burrowed'"; an unpurgeable buff is labelled an Ability by his rule of 8 November. Its turns under his of 24 November: "When burrowed, it gains 50% shield regen, 50% cooling, and 50% Momentum generation", "50% of the final numbers, but represented as flat numbers"; "Burrow does not bank. But it does gain the 1 Armour." The text is a session's draft.
- **Momentum** (implemented): Ryan, 24 November: "Momentum is a Resource. It goes to 10 (subject to tuning)." Renamed from Conserved Momentum. The text is a session's draft.
- **Power** (implemented): Ryan, 29 November: "every time its die rolls ... it gains Power (resource). Enough power grants it a Charge. It can hold two Charges, represented by two separate segments on its resource bar." Its second event his of 30 November ("Buffed:"). Each skirmish starts empty; every use of the gun spends every Charge, the Power toward the next kept (his readings of 30 November). Its numbers are Power's own (the standard's rule 24), his pick of 1 December on the sim's ballpark ("lets go with 2 a buff and 5 for a charge"; docs/measurements.md); the text is a session's draft, and the gun's name with it.
- **Applied Momentum** (implemented): Ryan, 24 November, his text: "Debuff, doesn't stack. Turn Start: Gain 1 Brittle and Pinned. Then, take 1 damage and drain 5 Momentum from the Mole. If 0 Momentum, remove and return to the Mole"; "The take 1 is a blow"; "Go to Resolve, and include area hits as well. Easily added to the Applied Momentum debuff: Resolve: The Mole gains 1 Momentum." His words, not yet signed on the Text tab.
- **Frozen Momentum** (implemented): Ryan, 24 November, the Glacial Mole's: "Applied Momentum -> Frozen Momentum. Debuff, doesn't stack. Turn Start: Gain 2 Brittle, 1 Cryo, Pinned, and Frozen. Then, take 1 damage and drain 5 Momentum from the Mole. If 0 Momentum, remove and return to the Mole." Its Resolve line is Applied Momentum's, the form it takes the place of. His words, not yet signed on the Text tab.
- **Heated Momentum** (implemented): Ryan, 24 November, the Magma Mole's: "Applied Momentum -> Heated Momentum. Debuff, doesn't stack. Turn Start: Gain 1 Brittle, 2 Ablate, Pinned, and Seared. Then, drain 5 Momentum from the Mole. If 0 Momentum, remove and return to the Mole." Its Resolve line is Applied Momentum's, the form it takes the place of. His words, not yet signed on the Text tab.
- **Frozen** (implemented): Ryan, 24 November, the Glacial Mole's: "Frozen: Debuff. When any amount of Cryo would be consumed, consume 1 Numbed instead, if any, then remove Frozen"; "It gets the cooling. It is preserved regardless of numbed existing." His words, not yet signed on the Text tab.
- **Drill Out** (implemented): Ryan, 16 November: "It returns to the Mole when it burrows, taking the debuff with it"; 18 November, "Build the toggle". The text is a session's draft.
- **Sonic Needle** (implemented): Ryan, 20 November: "Sonic Needle - Conducts Chain. On 3 stacks, the Echidna fires Chain 2, then consume all stacks on this foe"; his answers that day: the bolt is "targeted at nothing. So the foe that hit 3 stacks and procced it would take 2 by definition", and a stack a strike, one a use on each Sprite since 12 December ("just resolve apply 1 to targets hit, not 1 per hit"). Its branches tweak it: the Spiker's sap (1 less on the foe's attacks a stack) and Chaos's bolt leaving its foe one stack in place of none (Ryan, 21 November: "reduce stacks to 1"). The text is a session's draft.
- **Invert** (implemented): The White Rhino's Polarity Inversion Field (Ryan, 27 November: "Let's go with Polarity Inversion Field, applies Inverted Polarity."): two stacks, so its target is held the round it is set and the next; the piece goes dark for the same span (Cooldown 1), one at a time. The keyword's name, Invert, is the session's draft beside his status's; its text the session's.
- **Inverted Polarity** (implemented): Ryan, 27 November: "Let's go with Polarity Inversion Field, applies Inverted Polarity." A field Minerva would build ("Entanglement itself is a little too high tech for Minerva ... Anything that would cause the field to isolate the two while they're connected"). Ryan, 25 November: "Only the lure tank can target the entangled target, and the entangled target can only target the lure tank." 27 November: "the entanglement shouldn't let anything out, just like it doesn't let anything in" (sealed both ways, so a hit on every Frame lands on its Frame alone, and the squad's area, Chain's ping and a Mine's blast pass it by), "two stacks that decay at the end of the sprites turn", and "the 50% damage reduction from the entangled target". Statuses already on it keep counting down and ticking. Ryan, 30 November, of the text: "its a complete isolation": no other Sprite's Cleanse or team-wide buff reaches it ("It cannot be externally Cleansed"; "It is not affected by externally applied team-wide buffs"), its own reach itself alone ("It can cleanse itself"; "Team-wide buffs it uses only affect itself"); the field breaks when its Frame leaves the fight or their Phased parts ("If the Rhino leaves the field for any reason like wreck or swallow, or flips Phased such that it no longer matches its target's state, the tether should break"); its swallow takes the Rhino while another Frame stands; its last act halves ("Last act can halve, that makes sense"). Draft text, the session's, worded after Phased's, its last line of 30 November for the breaks.
- **Enforcer** (implemented): The White Rhino's Drone, its passive's mark (the Askari Enforcement Drone, his name of 30 November, "shortened to 'Enforcer' for gameplay text", his of 27 November) on a Sprite (Ryan, 27 November: "split the entanglement onto a component, but put the drone onto the passive. Hitting with a weapon moves the drone"): the Sprite its lock Suppresses. One of the team's marks, as the Mole's drill is (the build's reading of 30 November, put to him): a Ward keeps it off and a Sprite's Cleanse knocks it off. Draft text, the session's.
