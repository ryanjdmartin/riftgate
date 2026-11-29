# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

The session designs Minerva's treaded tier-three capstone from Ryan's old pitch of a gargantuan
H-tank with two massive turrets, and finds the charge that makes the player decide when to fire
them. The working label "the siege battery" stays; the name is Ryan's. Minerva's other tier
three, the battlecruiser, has a brief of its own (`minerva_battlecruiser.md`), which also holds
the broadside first proposed here.

**Status**: in session since 29 November, on Ryan's direction of that day (below), Claude's round of
the same day waiting on his calls; his pitch 15 October, the shells proposed 17 October and given to
Wainwright & Sutler 20 October, parked on his charge brief of 20 October until 29 November.
**Maker**: Minerva. **Proposed tier**: three.
**Read first**: `docs/briefs/README.md`; `minerva_battlecruiser.md`; the bible's rows on
cooldowns (section 8), the makers table and the size classes (section 7), and the ways of
moving (section 4).

## Ryan's pitch (15 October)

In his words: "Siege battery: I had an old pitch that resembled this. A gargantuan, true H-tank
with 4 separate tracks. Two massive double-barreled turrets, one in front, one behind, the
chassis between the rear two treads higher so the rear turret rises above the front turret,
armoured panels above the treads, gimbaled hardpoint mounts on each of them. The turrets are "so
powerful that Minerva couldn't help but build a chassis big enough to mount two," so need a huge
hit and maybe a massive cooldown or charge time or some other balancing mechanic. Slowest unit
in the game, passive might be something like "Massive Chassis: terrain penalties don't apply"
so that it is a steady slow crawler.
-Updates to this based on newer learning: I think a massive gun (or two) with a cooldown isn't
enough to balance it, since it will result in boom-boom-skirmish won. The cannons need a
charge-up mechanic that will make the player decide WHEN to fire one, not how often. The obvious
one is "every shield used on this" but I feel like that's been done to death."

And on the battlecruiser: "I think the battlecruiser should be a different design from the H
tank, and the "fire everything" you mentioned kind of makes sense for a flying brick. The tank
and the cruiser could be the two tier 3s, one the capstone treaded unit, one the capital ship
that it seems like every maker is going to end up getting."

What it settles: two locked turrets, front and rear, the rear superfiring over the front; four
hardpoints, whose place is open again and which need not swivel (his note of 15 November on the
first look test, below; the pitch had them gimbaled on the four armoured panels); the slowest
machine in the game; the turrets' balance is a charge that asks when, never a cooldown that asks
how often; no charge from shields spent on it.

**The look tests** (15 November, on his ask of that day for the chassis with a direction: "let's
see what you come up with for all of these. Doesn't have to be too detailed since none are
finalized"; built by `tools/lowforge/looks/siege_looks.py`, never content until the chassis
lands). The first round (`docs/looks/minerva_siege.png`) drew the pitch as he wrote it: four
track pods at the corners, each under a bevelled armoured panel, a hull slung between them that
stops short of the pods at both ends, so from above the pods stand proud as the letter's
strokes; a twin-gun turret on each of two decks, the rear one's guns lying over the front one's
roof; a gimbal on each panel. About 168 wide and 216 long over the tracks (257 with the guns),
roughly 2.2 times the Wild Boar's width and 2.8 times its length. To clear the gimbals the front
deck stood at 48 over tread tops of 32, and the rear at 72.

His read of it, the same day: "H tank - detail is good, the body is too high for the treads. I
get that you're trying to clear the mounts on top of the treads, and I didn't think of that when
I dictated it. Maybe they need to go somewhere else, not sure where. Don't necessarily need to
be able to swivel, so that could help."

The second round (`docs/looks/minerva_siege2.png`, the module's `SHEET2`) sits the hull down
between its treads: the low deck at 35, a lip over the panels' tops, and the high deck at 54,
the floor while the rear guns lie over the front turret's roof (they clear it by 2); the
turrets a little flatter, the rear roof at 74 where it was 94. The mounts are fixed, the whole
tank turning to aim as tracks do, in three places for his pick:

- **A, on the pods' flanks**: a sponson on each pod's outer flank, the rear pair hung higher so
  they fire over the front pair; any class at full size; about 20 wider, 190 across.
- **B, low on the panels**: a low hood at each front panel's outer front corner and a canted
  cradle at each rear panel's outer rear corner; the hoods sit under the front guns' sweep, so a
  twin, a rack or a dish there is at seven tenths of its size.
- **C, in the hull**: a port in each corner of the nose plate and a casemate on each shoulder of
  the high deck (no room was left aft of the rear turret).

Claude's pick is B: nearest his pitch, the mounts show from above and from behind, and it adds
no width. A row sets B beside the Wild Boar at one scale and a row keeps round one for the
height. Claude's choices where his words were silent, each his to change: a rangefinder bar
with lit ends on the rear turret's roof (the front turret lost its bar to the rear guns, its
cupola and sight moved outboard), a visor slit on the glacis as the cab, the engine's grille and
two stacks at the tail, ladders, olive skirts and hazard tips. The turrets are built by hand as
locked pieces and take no pin. His to judge: whether the rear half is still too tall, since
superfiring sets its floor; A's width and its low front boxes among the road wheels; C's bow
guns under the main guns; the front guns' overhang, about 41 past the tracks.

## How it got here

- The sketch (Claude, 14 October, the analysis's gap two): every weapon it fires strikes twice
  and goes dark for two rounds after, the cooldown made an identity. Set aside: the strafer was
  decided (14 October) with "every weapon it fires strikes twice at half", and mechanics should
  not repeat.
- The analysis's bench: Minerva's hold-fire line (an entry left unspent at the end of its turn
  braces it for the round, a read nothing uses); a tier three as one big hit with a cooldown on
  its locked gun (smaller and safer), which Ryan's update rules out as boom-boom.
- Claude's first round in the session (15 October): the broadside (spend a weapon and every
  live weapon on its die fires at that foe until it falls; each that fires goes dark for two
  rounds) with a locked loader, as Minerva's battlecruiser. Ryan made the battlecruiser a design
  of its own and kept the broadside for it (`minerva_battlecruiser.md`).

## The charge (15 and 16 October)

Claude's second round (15 October): "steady aim", one charge the two turrets share, growing by
one each round to three, a wound on the tank knocking one off, a turret's shot spending it at
+10 a charge; the foes' shown intents say when a wound is coming, so "fire now or lose a
charge" is read off the screen; the alternative "ripe target", +10 a debuff on the target.
Claude's review (16 October): steady aim is a cooldown in disguise, since the charge grows on
its own and, with the Polar Bear pulling blows, the wounds that knock it off are rare, so it
becomes "fire every third round". Ryan, 16 October: "correct. Need help here. Looking for a soft
way to push the player to timing their shots instead of just firing them on cooldown. It's
possible that doesn't exist and the design is a non starter but that's why we're here."

Claude's candidates (16 October), each against Ryan's test (when, never how often):

- **Firing drops its guard** (Claude's lean): a turret may fire every round, but the tank that
  fires is open until its next turn (armour 0, or Braced lost, or its shield down: the form is
  the stock pass's). The "when" is the foes' shown intents: fire when nothing heavy is aimed at
  it this round, hold or vent when something is, or have the Polar Bear lure the blow off it
  first, so Minerva's tanks feed its capstone. Not a cooldown; nothing to count; the foes have
  already picked their targets when the player decides, so no aim reads the dropped guard. The
  hole: against a pack that never aims at it (it is the hardest hull to reach) it fires every
  round, which is a big gun with no limit; its heat is the second price.
- **A magazine** (Ryan, 20 October: the all-shells form of the third round reads as a Wainwright
  & Sutler tier three, landed 21 October as the Musk Ox, `git show bc97727:docs/briefs/ws_artillery.md`;
  the charge stays this brief's):
  each turret holds so many shells a fight (two, say), restocked between
  fights, nothing reloads them in one. The "when" is which moments of the fight: the Antlion
  now or the Sandworm later. The one pure "which moments" shape; its risks are hoarding (shells
  left at the fight's end are wasted, which answers it; section 8's consumables row) and a long
  boss fight in which the tank becomes its hardpoints after the shells, which "mismatch costs
  time, never ability" allows. Engine: an entry spent so many times a fight, then blank.
- **The telegraph hunter**: a turret's shot does its full number only against a foe that is
  winding up (a countdown, a special, a blow above some size on its intent), half against the
  rest. The "when" is the enemy's wind-up, the design test's "interrupt the big hit" made a
  gun. Its hole: in a fight with no telegraph it is a half gun fired on cooldown, so it earns
  its keep only in the fights that matter.

The bench, from the review: a charge the player builds by holding fire (an action paid, a
cooldown by another name); a charge that decays or explodes if held (it forces the shot on
time, the opposite of a choice); damage from the target's state kept debuffed (Ryan's
objection to ripe target stands); the Badger's hopper shape (one turret loading the other).

Ryan, 17 October, on the candidates: "the ammo is an interesting idea, but somewhere in here
needs to live the tanks identity, the build openers. Since this is a tier 3, we can go wild with
rule breaks, and if its a Minervan capstone even better. Something about needing ammo, and a
way of recharging it faster... Do all the tanks guns use ammo? Is that the gimmick?"

**The shells** (Claude's third round, 17 October; Ryan's fourth and fifth, 18 and 20 October): every
gun of the battery firing shells in place of heat, a vent its reload. Ryan read the all-shells
machine as Wainwright & Sutler's ("it really feels like a W&S design"), and it landed there on 21
October as the Musk Ox, so the shells left this brief and its charge was open again. The rounds in
full: `git show 83fe653:docs/briefs/minerva_siege_battery.md`.

**Ryan, sixth round** (20 October), in his words: "The tier 3 tank, brief something like 'using
components adds one charge, up to a max. Each of the cannons spends charge to gain power, such as
armour piercing at one charge, penetrate with two charge, and so on, and perhaps the cooldown
increases with each charge spent as well.' That will be good enough for now so that we can pick
it up again later."

What it settled: the charge is his, built by spending, any component a charge up to a cap, and
spent by the turrets for power in steps (armour piercing at one, Penetrate at two, more above),
perhaps a longer cooldown the more spent. Its fill by spending is replaced by his direction of 29
November (below); his steps and the rising cooldown are read in Claude's round of that day.

## Ryan's direction (29 November)

In his words: "I want to work on the Minervan siege battery. Passive: every time its die rolls,
and every time another machine commits a die on it, it gains Power (resource). Enough power
grants it a Charge. It can hold two Charges, represented by two separate segments on its resource
bar. It has two integrated pieces: / A Penetrate cannon / A Spread cannon / The hook is, each cannon
consumes 1 Charge to fire, then goes on cooldown. However, if two Charges are available, the
cannon consume both for a boosted effect. It doesn't have to be terribly complicated. But the
trick is finding a hook that makes the cannon choice(a) interesting."

What it settles: the charge fills from its die's rolls and the team's uses on it, in place of the
fill by spending of 20 October; a store of two Charges on a bar of two segments, filled by Power;
two Integrated cannons, a Penetrate and a Spread; a shot spends one Charge, or both while two are
held, for a boosted effect, unasked (the bible's row: what a machine does, it does unasked); a
cooldown after each shot. Open: the hook that makes the choice interesting, and the numbers.

## Claude's round (29 November)

**The pace** (`tools/siege_pace_model.py`, apart from content: a die of six, the two cannons and
four hardpoints; 1 Power a roll and 1 an ally's use, 3 a Charge; cooldowns 1 plain and 2
boosted; each fight from empty; a direction, never a balance read):

- Its round roll alone gives about one plain shot in six rounds, the first in round four: the clock
  is a floor and never the engine, so the fill is no cooldown in disguise (steady aim's hole of
  16 October).
- Fed (a reroll a round with it unlocked, an ally's use every other round), about two shots in six
  rounds and three in eight, the first in round two; fed hard (two rerolls and a use every round),
  two and a half in six.
- Once fed, a cannon that shows lit finds a Charge waiting four times in five and both a third to
  half the time, and the cap loses half a Charge's Power to nearly two a fight: the die is the
  bottleneck (two entries in six, each dark after its shot), so the shot goes out whenever a
  cannon shows and the boost whenever the bar is full. The die says when, not the player: the hole
  the hook answers.
- Holding for the boost alone fires fewer Charges, the cap losing Power while the die offers no
  cannon, so a push to fire plain is built in. The cooldowns trim about a shot in ten and tilt the
  mix toward boosts; a hardpoint more or fewer moves the count about as much.

**What follows from his rule as stated** (no questions):

- Two held always fire boosted, so a plain shot is chosen while one is held, before the second
  lands; Power past two Charges is lost.
- A team reroll rolls every unlocked, unspent die, so it loads on each one it is unlocked and
  unspent for: locking it to keep a cannon showing gives that Power up, and spending it first gives
  up the rerolls after.
- An ally's use aimed at it leaves its die where it is, so a Barrier dropped on it can bring the
  second Charge in under a cannon already showing, where a reroll would move it: the order of
  spends is a decision.
- Rapid and Instant pieces on its hardpoints load it, each spend a roll; the Reheat Uplink loads it
  twice on an unspent die (a use on it and a roll), and so does the Immelmann Booster's second
  action.
- A cannon with no Charge, or dark, is a dead entry, and the reroll that moves it loads it.
- Its reboot turn loads: the round's roll came before it, and a Barrier on its bare hull is a use
  on it.

**Where his words give two answers or none** (his calls):

1. "Commits a die on it": a use whose target is the battery (a buff or a Barrier dropped on it),
   Claude's reading; or an ally's die given to it whatever it shows, a new spend (a loader) that
   would make every blank on the team ammunition. And a grant over the squad (Every Ally): Claude
   reads none, since it is aimed at the team, as a reach over every Sprite targets the field.
2. The cooldowns: Claude's placeholders 1 after a plain shot and 2 after a boosted one, his
   "perhaps the cooldown increases with each charge spent as well" of 20 October.
3. Each fight from empty (the Muster's reason: a fill that starts over is never farmed), Claude's
   lean, or kept through the battle.
4. Heat on the cannons: Claude's lean none, their price the Charge and the clock, since a third
   cost on the foot reads badly on a phone; its heat is its hardpoints'.
5. The numbers: Power a roll, a use and a Charge (the model's 1, 1 and 3).

**The cannons** (Claude's lean):

- The front turret, the Penetrate cannon: Direct, its shot flat through the front into the back,
  ignoring armour (his armour piercing of 20 October, placed on the breaker; a rule written on a
  tier-three locked piece, gated by its Charge).
- The rear turret, the Spread cannon: Indirect, firing over the front turret, so it reaches a back
  rank wide.
- Double-barrelled read as the Charges: a plain shot is one barrel, a boosted shot both, ×2. So the
  which reads off the field (armour and a column for the breaker, a crowd on either rank for the
  barrage), and the boost off its target: a foe's Barrier eats one barrel and the other lands,
  armour comes off each of the barrage's barrels, and Brittle adds to each.

**The hook: both barrels open its guard** (Claude's lean). A boosted shot leaves the battery's
armour counting for nothing through the enemy's turn: Exposed 1 on itself at its Resolve, whose
stack goes as its next turn opens, before the foes pick, so it draws no fire (or the same as a rule
written on the piece). A plain shot leaves it closed.

- What it answers: a full bar stops firing the first time a cannon shows. The foes have already
  picked and shown who they are aimed at, and the round's preview with the die in hand shows what
  the open hull would take, so the boost waits for a round that allows it, and the Power the cap
  loses meanwhile is the price of waiting.
- The team covers it: a Barrier on it covers the boost and loads it in the same drop; a Cleanse
  lifts it (the Baboon's Retrocausal Shroud also Disrupts every foe aimed at it); a lure draws the
  blows off it; a shot that kills the foes aimed at it covers itself. An ally's Armoured does
  nothing on an open hull.
- It closes two holes at once: firing drops its guard (16 October) fired every round against a
  pack that never aimed at it, which the Charges now limit; and the Charges become the die's clock
  once fed, which the guard answers.
- Its bite grows through a fight: armour comes off only what passes the shield, so while the
  shield holds a boost costs little, and the read is late in the fight.

**The bench** (each his to overrule):

- Kill or pin: the barrage Saps every foe it hits, so the which reads the intents (blunt the rank
  about to strike, or break the column). Claude's second: it makes the biggest guns in the game a
  defensive piece, and the which already reads armour and the ranks.
- The bar sets the shot: the plain and boosted forms two tools (his armour piercing at one Charge
  and Penetrate at two), so the second Charge closes the plain shot's window. Set aside: a boost
  that loses what the plain shot had reads as a penalty when it goes out unasked.
- Counter-battery: the boost lands harder on a foe aimed at the battery. Set aside: whom the foes
  pick is mostly level, so the player can hardly shift it.
- Bracketing: each gun's shot ranges its foes for the other gun's boost. Set aside: the one-two the
  Musk Ox row refused for its Recuperator.
- The ranging round, a Rapid plain shot whose free roll loads it: Rapid on a big gun, and a loop
  that feeds itself.

## Open for the session

1. The hook: both barrels open its guard, or a bench line (Claude's round above).
2. The two cannons: front and rear as above (his to swap), their reach, ignoring armour on the
   breaker, both barrels as the boost, and their numbers.
3. His calls on the holes above: what a commit is, the cooldowns, a fight's start, heat on the
   cannons, the Power numbers.
4. Its size: gargantuan, drawn bigger than the assault class (the Carrier's question too); the
   look tests of 15 November draw it at 168 by 216, beside the Wild Boar.
5. Its numbers and its way of moving: the slowest machine in the game.
6. Its look: where its four fixed mounts go, from the second round's three (15 November), and
   whether the rear half still stands too tall; or another round.
7. The names: Power and Charge are his; Charge sits beside the Charged buff in the keywords list.

## What the session hands back

A proposal in chat; on Ryan's go, the bible's rows, content planned, and this brief retired.
