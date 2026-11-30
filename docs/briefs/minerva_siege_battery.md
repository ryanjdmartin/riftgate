# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

The session designs Minerva's treaded tier-three capstone on Ryan's direction of 29 November.
The working label "the siege battery" stays; the name is Ryan's.

**Status**: in session, Claude's second round of 30 November (the barrage first) waiting on his
calls. The design follows his words of 29 and 30 November alone (30 November: "Ignore old
versions of the brief. Go with just what I said in the session"); the rounds before them are in
git (the end of this file).
**Maker**: Minerva. **Proposed tier**: three. **Read first**: `docs/briefs/README.md`; the
bible's rows on stores (section 5), cooldowns (section 8) and the Cottonmouth (section 7);
`tools/siege_pace_model.py` (`--barrage` for the second round).

## Ryan's direction (29 and 30 November)

29 November, in his words: "I want to work on the Minervan siege battery. Passive: every time its
die rolls, and every time another machine commits a die on it, it gains Power (resource). Enough
power grants it a Charge. It can hold two Charges, represented by two separate segments on its
resource bar. It has two integrated pieces: / A Penetrate cannon / A Spread cannon / The hook is,
each cannon consumes 1 Charge to fire, then goes on cooldown. However, if two Charges are
available, the cannon consume both for a boosted effect. It doesn't have to be terribly
complicated. But the trick is finding a hook that makes the cannon choice(a) interesting."

30 November, on Claude's round of 29 November (its hook a penalty): "Ignore old versions of the
brief. Go with just what I said in the session. The hook needs to be a bonus interesting hook, not
a penalty, something that differentiates this from "Cottonmouth with extra steps"."

Later on 30 November, on Claude's first round of that day: "I think the continuous barrage is a
cool hook, we should lean into that. It kind of changes my perspective about the rest of my design,
maybe the charge mechanic and double-components needs rethinking."

What his words of 29 November and his first of 30 November settled: Power from every roll of its
die and every ally's die committed on it; a Charge for so much Power, two held, on a bar of two
segments; two Integrated cannons, a Penetrate and a
Spread; a shot spends one Charge, or both while two are held for a boosted effect, unasked (the
bible's row: what a machine does, it does unasked); a cooldown after each shot. The hook is a
bonus, never a penalty, and it parts the battery from the Cottonmouth, whose decision is "a
column or a row ... on every shot, with full information and no state to track" (its bible row):
two cannons that differ only as a column and a row, on a charge, are that machine with extra
steps. His last word makes the continuous barrage the hook and opens the charge and the two
cannons again.

## Claude's first round (30 November)

A boosted shot kept firing until its cannon lit again, each cannon's follow-up fed by one of the
two routes that fill the bar: the Spread cannon's a rolling barrage (every roll of the battery's
die shelling the foes it struck), the Penetrate cannon's a fire mission (every ally's use on the
battery calling a round on them). Ryan took the barrage as the hook (above); the round in full,
with the pace of his charge (`tools/siege_pace_model.py`) and what it set aside:
`git show b08d430:docs/briefs/minerva_siege_battery.md`.

## Claude's second round (30 November): the barrage first

His sentence of 29 November with its "it gains Power" given to the barrage (Claude's lean): every
time its die rolls, and every time another machine commits a die on it, the barrage fires. The
Charges, the boost and the second cannon go: the barrage is the resource, and it stands on the
field, a chip on each foe under it with its rounds left, so it needs no bar.

- **The gun** (Integrated; his Spread cannon, the name his): Indirect, its number on the target and
  the foes beside it (Spread). Spent, it lays the barrage on the foes it struck, and the barrage
  stands until the gun lights again (cooldown 2: the rest of that round and the two after). One
  barrage at a time.
- **The passive, the rolling barrage**: every roll of its die (the round's roll, each team reroll
  it rides unlocked and unspent, a Rapid or Instant spend of its own, an ally's piece that rolls
  it) and every ally's use aimed at it fires a salvo, a shell of 1 on each foe under the barrage:
  a blow aimed at nobody, as a Mine's blast is.
- The Penetrate cannon's place becomes a fifth hardpoint, or a second piece from the bench below.

**The pace** (`tools/siege_pace_model.py --barrage`, the gun and four hardpoints; a direction,
never a balance read): its round roll alone lays a barrage by about round three and keeps one
standing two rounds in five, a salvo a round while it stands; fed by a reroll a round and an ally's
use every other round, a barrage stands three rounds in five from round two, about six and a half
salvos in six rounds; fed hard (two rerolls and a use every round), three rounds in four from round
one, about thirteen. A fifth hardpoint shows the gun less often, and a barrage stands about seven
points less of the fight.

**What follows** (no questions):

- **A reroll is a salvo.** Every team reroll the battery rides fires the barrage, so it is rerolled
  before it is spent, and its face is the price: it ends where the last reroll lands, unless it is
  locked and gives up the salvos after.
- **Support is a salvo.** Every ally's buff on it fires too: a Barrier on it is cover and a salvo,
  the Shoring Jack armour and a salvo. An ally's turn weighs its own spend against a shell on every
  foe under the barrage and the buff.
- **Where to lay it** is the gun's question: foes that will live through two rounds of shelling (a
  row of chaff dies and takes the barrage with it), the threat's row, or the back rank, Indirect.
- **When**: when the team has rerolls and buffs to spend over the next two rounds. Under its
  barrage the gun is dark, a dead face, and the reroll that moves it fires the barrage.
- **Its reboot turn keeps firing**: the round's roll and its rerolls come before the drag to
  REBOOT, and an ally's cover on its bare hull is a use on it, so it may reboot while its barrage
  works.
- **Builds**: the reroll pieces (the Giant Petrel's bank, the Immelmann Booster, the Trim Tabs
  module), Rapid and Instant hardpoints (each spend rolls its die), the Reheat Uplink (a use and a
  roll, two salvos) and any support. As blows the shells read the foes' Brittle, every stack on
  every shell, so Wainwright & Sutler's Brittle (the Prairie Dog, the Airburst Shell) multiplies
  it; a foe's Barrier eats one shell, and armour 1 stops a shell of 1.
- **Not the Cottonmouth**: its drum fires once a spend and keeps no state; the battery's barrage is
  state the whole team keeps firing, and against a lone boss it keeps landing.

**His calls**:

1. "Commits a die on it": a use whose target is the battery, Claude's reading; a grant over the
   squad, Claude reading no.
2. Shells as blows (armour, a Barrier and Brittle reading them) or as HP lost: Claude's lean blows.
3. The window: the gun's cooldown, Claude's lean; or a barrage that stands while it is fed (each
   ally's use keeping it a round more), set aside since one use a round would keep it up for good,
   so the use would always be made.
4. His two segments, if he wants them kept: the barrage's strength. Each ally's use loads a segment,
   up to two, each shell hits a point more a segment loaded, the die's rolls fire them, and the
   segments empty as the barrage lifts. The two routes then have two jobs (allies make the shells
   bigger, the die makes them fall) and what support buys is capped; Claude's lean is the simpler
   form above.
5. A second piece: Claude's lean none. If he wants two, a creeping barrage (a piece that walks the
   barrage a slot along its rank) or fire for effect (the barrage fires twice now, on a cooldown).
6. The numbers: the gun's shot and heat, the shell, the window, the hardpoints.

**Set aside** (each his to overrule):

- A second barrage gun in the other shape, a row and a column: the column-or-row choice back, and
  two barrages doubling every roll.
- His Penetrate cannon kept as a big direct gun: a hardpoint's job, nothing tying it to the barrage.
- The Charges kept, the barrage riding on a boost (the first round of the day): two systems for one
  hook, where the rolls and the uses can fire the barrage directly.
- The fire mission: the uses on the battery fire the one barrage now.

## Open for the session

1. The barrage first, as above, or a call that moves it.
2. His calls above.
3. Its size, numbers and way of moving: gargantuan, the slowest machine in the game.
4. Its look: where its fixed mounts go, from the second round's three (below), whether the rear half
   still stands too tall, and what one gun means for his two turrets; or another round.
5. The names: the gun's, the barrage's (a working word), and the passive's.

## The look

His pitch of 15 October, its shape: "A gargantuan, true H-tank with 4 separate tracks. Two massive
double-barreled turrets, one in front, one behind, the chassis between the rear two treads higher
so the rear turret rises above the front turret, armoured panels above the treads, gimbaled
hardpoint mounts on each of them." Its mounts need not swivel (his note of 15 November, below).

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

## Before 29 November

The rounds of 14 October to 20 November (the broadside, steady aim, the guard, the magazine, the
telegraph hunter, the shells that became the Musk Ox, his charge by spending of 20 October), set
aside for this design on his word of 30 November:
`git show 0fa40cd:docs/briefs/minerva_siege_battery.md`.

## What the session hands back

A proposal in chat; on Ryan's go, the bible's rows, content planned, and this brief retired.
