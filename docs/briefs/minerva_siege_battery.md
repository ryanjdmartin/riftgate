# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

The session designs Minerva's treaded tier-three capstone on Ryan's direction of 29 November.
The working label "the siege battery" stays; the name is Ryan's.

**Status**: in session, Claude's third round of 30 November (his two ideas of that day, put
together) waiting on his calls. The design follows his words of 29 and 30 November alone (30
November: "Ignore old versions of the brief. Go with just what I said in the session"); the rounds
before them are in git (the end of this file).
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

Then, on Claude's second round: "Couple ideas: / 1) / One integrated gun. Charge has 2 or 3 levels.
With no charge, using the cannon fills a full charge. / Each charge level fundamentally changes the
gun and consumes all charge. So the decision on when to fire is not just a matter of power level.
/ 2) / Lean into the barrage. At the start of each round, it hits a random enemy. It keeps firing
as long as it has charge."

What his words of 29 November and his first of 30 November settled: Power from every roll of its
die and every ally's die committed on it; a Charge for so much Power, two held, on a bar of two
segments; two Integrated cannons, a Penetrate and a
Spread; a shot spends one Charge, or both while two are held for a boosted effect, unasked (the
bible's row: what a machine does, it does unasked); a cooldown after each shot. The hook is a
bonus, never a penalty, and it parts the battery from the Cottonmouth, whose decision is "a
column or a row ... on every shot, with full information and no state to track" (its bible row):
two cannons that differ only as a column and a row, on a charge, are that machine with extra
steps. His word on the first round of 30 November makes the continuous barrage the hook and opens
the charge and the two cannons again; his two ideas after it settle one gun, its Charge in levels,
each level a different gun and every shot spending all of it, and a barrage that hits a random foe
as each round starts while Charge is held.

## Claude's first round (30 November)

A boosted shot kept firing until its cannon lit again, each cannon's follow-up fed by one of the
two routes that fill the bar: the Spread cannon's a rolling barrage (every roll of the battery's
die shelling the foes it struck), the Penetrate cannon's a fire mission (every ally's use on the
battery calling a round on them). Ryan took the barrage as the hook (above); the round in full,
with the pace of his charge (`tools/siege_pace_model.py`) and what it set aside:
`git show b08d430:docs/briefs/minerva_siege_battery.md`.

## Claude's second round (30 November)

The barrage first: his trigger sentence of 29 November given to it (every roll of the battery's die
and every ally's use on it firing a salvo on the foes its one gun struck, until the gun lit again),
the Charges and the second cannon gone. His two ideas answered it (above); the round in full, with
the barrage's pace (`tools/siege_pace_model.py --barrage`):
`git show fe43513:docs/briefs/minerva_siege_battery.md`.

## Claude's third round (30 November): his two ideas together

The two fit: the Charge does two jobs. Held, it keeps the barrage firing; spent, it fires the gun
in the form its level makes, and every shot spends all of it. So the decision is to keep it
ticking or to cash it in, and at which form, never only how much.

- **Charge**: levels, Claude's lean three. His Power of 29 November fills them (every roll of its
  die, every ally's use on it; the model's 3 Power a level), and the gun used at no Charge loads
  one level, his "fills a full charge" read as a whole level (the bar in full would skip every
  load to the top form).
- **The barrage**: at Round Start, before the foes pick (where the Countdowns tick), while it holds
  any Charge, a shell on a random foe; holding spends nothing (Claude's reading, below).
- **The gun** (one Integrated piece): with no Charge it loads; with Charge it fires its level's
  form and spends every level, so the barrage stops until it is charged again.

**The forms** (Claude's lean; the numbers placeholders):

- **I, the airburst**: the target and the foes beside it, Indirect, a modest number. The everyday
  answer to a crowd, and cheap to fire: one level spent.
- **II, the concussion shell**: one foe hit hard and Disrupted, taking its next move in its list
  in place of the one it showed. The answer to a shown intent: it changes the foe's problem and
  leaves its turn.
- **III, the siege round**: its column, the back taking the whole number, ignoring armour and
  Barrier, the biggest number. The answer to the boss, the elite, the armoured column.
- His Penetrate and Spread cannons live on as forms III and I, chosen by when the gun fires,
  where the Cottonmouth's drum chooses by where it aims.

**What follows** (no questions):

- The gun is never a dead face: at no Charge it loads, at any Charge it fires.
- A shot ends the barrage until the gun is charged again, so holding is steady fire and firing the
  burst, and the higher the form, the more held Charge the shot spends.
- Until the gun fires, the level only climbs, so a form's window closes as Power comes in. A form
  is held by starving the feed (the battery locked through the rerolls, no buffs on it); its own
  round roll still adds a third of a level a round at the model's numbers, so a form holds about
  three rounds unfed, and fed it climbs about a level a round.
- With the gun showing in a form the board does not want, a reroll moves the face and climbs the
  level at once; an ally's buff on the battery climbs it too, so a support can close the form the
  battery holds (a team read).
- A foe the round's shell fells before the picks shows no intent.

**Where his words give two answers or none** (his calls):

1. Whether a barrage hit spends Charge. Claude's reading: no, it fires at every Round Start while
   any is held, and the gun's shot, spending all of it, is what stops it. Spent a level a hit, the
   barrage would burn the Charge down and the form with it, a clock on the Charge, and the burn at
   Round Start would take the form the player saw last turn before they could fire it.
2. What fills the levels past the load: Claude's reading, his Power of 29 November; and "fills a
   full charge" as one level, as above.
3. The random target: drawn at Round Start, before the player acts, so it passes the bible's
   randomness test (a draw before the decision is the die's kind), though nothing shifts it where
   the row's randomness is one the player "can see and shift". Claude's lean: as he said. If he
   wants a lever, the shell lands on a random foe among those the gun last struck, the gun aiming
   the barrage and the draw picking the shell.
4. Two or three levels: Claude's lean three; with two, the interrupt goes.
5. The shell: a blow (armour, a Barrier and Brittle reading it), where armour 1 stops a shell of 1,
   or HP lost. And its size, the main dial between holding and firing: too small and holding is
   only waiting, too big and the gun never fires.
6. Each fight from empty, or Charge kept through the battle: from empty, no barrage in a fight's
   first round.

**Set aside** (each his to overrule):

- The barrage firing on every roll and every use (the second round): his Round Start shell is one
  rule where that was two triggers, and the feed now climbs the form.
- A barrage that scales with the level: the level would be power again, where his idea makes it
  the gun's form.
- A level the player picks on firing: a control for the choice his levels make by timing.

## Open for the session

1. His two ideas together, as above, or a call that moves them.
2. His calls above.
3. Its size, numbers and way of moving: gargantuan, the slowest machine in the game.
4. Its look: where its fixed mounts go, from the second round's three (below), whether the rear half
   still stands too tall, and what one gun means for his two turrets; or another round.
5. The names: the gun's, its three forms', the barrage's (a working word), and the passive's.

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
