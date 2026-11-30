# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

The session designs Minerva's treaded tier-three capstone on Ryan's direction of 29 November.
The working label "the siege battery" stays; the name is Ryan's.

**Status**: in session, Claude's fourth round of 30 November (on his shape of that day: one gun,
a plain form, a control form and the lights) waiting on his calls. The design follows his words
of 29 and 30 November alone (30 November: "Ignore old versions of the brief. Go with just what I
said in the session"); the rounds before them are in git (the end of this file).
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

Then, on Claude's third round, which put the two together: "I think it's two different competing
elements that don't really mesh. The start of round artillery is really more suited to a rework of
Unrestricted Expenditure for the Musk Ox. / Better: / Charge 3 is a delayed explosion. It fires
all 4 cannons at full power, which create a series of glowing lights in a pattern over the enemy
ranks (like in a Gundam anime). Perhaps the pattern can be shifted depending on where you aim. At
the end of the round, the lights explode, each dealing area damage. / By packing in the premium
area option into the third charge, we avoid the one-massive-boss-killer shot, and still give it a
cool payoff. Perhaps the explosions have a unique rider attached that still incentivises using it
against large enemies even if it's not the most efficient for damage. / First charge can be
something relatively plain, and I like the second charge being a control or disruption tool. /
The question is if the cannon can be fired without charge, meaning that our terminology moves
down one (i.e. charge 1 is actually charge 0)", and: "I mean as opposed to the charge 0 being a
gain-a-charge spend."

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
as each round starts while Charge is held. His last word parts them: the round-start barrage goes
to the Musk Ox's Unrestricted Expenditure (the to-do's Musk Ox line), and the gun keeps its
levels, the first plain, the second control or disruption, the third a delayed explosion of four
lights in a pattern over the ranks, shifted by the aim, each bursting with area damage as the
round ends, perhaps with a rider that pays against large foes; the premium area at the top, so no
form is the one big boss-killing shot. Open by his question: whether the gun fires with no Charge.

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

## Claude's third round (30 November)

His two ideas together: the Charge held kept the round-start barrage firing, spent it fired the
gun's level's form. Set aside by his word (above): two competing elements. The round in full:
`git show 525185c:docs/briefs/minerva_siege_battery.md`.

## Claude's fourth round (30 November): plain, control, the lights

**His question: fire at no Charge** (Claude's lean). The gun fires with no Charge, so the forms sit
at nothing, one and two Charges, his two segments again, and his Power of 29 November (every roll
of its die, every ally's use on it) is the only fill. No turn goes to a spend with nothing to show,
the gun is a gun at every level, and the top form comes two Charges sooner. The price: a lone
battery climbs by its round roll alone, about a Charge every three rounds at the model's numbers,
so its upper forms lean on the team's rerolls and support, which is its identity. A load at no
Charge would let it climb alone, at a turn a step with nothing fired.

**The forms** (the numbers placeholders; no cooldown in his words, and none needed, the Charge
gating the two upper forms):

- **No Charge, the plain shell**: one foe, a solid number; his Penetrate cannon's shape, if he
  wants it to reach the back.
- **One Charge, the concussion shell**: one foe hit and Disrupted, taking its next move in its
  list in place of the one it showed, so it changes the foe's problem and leaves its turn
  (Claude's lean; a Suppress, a stun gated by its Charge, if he wants harder control). Spends the
  Charge.
- **Two Charges, the lights**: all four barrels fire, and four lights stand over the enemy's slots
  in a pattern set by the aim. As the round ends they burst, each a blow on the foe in its slot and
  every foe round it (the Mine's blast: beside it in its rank, the other rank of its column). Spends
  both.

**The lights** (Claude's leans):

- The pattern: where a Spread and a Penetrate shot would land round the aimed slot, the slot, the
  two beside it and the other rank of its column. Centred on a front foe in the second column, the
  blasts reach that foe four times, five more foes twice, one once: seven slots of eight. At an edge
  three lights land. The other form for his pick: a square of two columns and both ranks, always
  four lights, its four foes reached three times each.
- On slots, not on foes ("over the enemy ranks"): what stands in a lit slot as the round ends takes
  it, a summon, a split or a foe swapped there included, and a lit slot emptied by a kill still
  bursts round itself. A mark on a slot is new to the engine (the Web Bomb and the Mine are on
  foes).
- The rider: Brittle a blast. The four blasts are one use, so their Brittle lands after them all and
  no blast feeds on another's; laid as the round ends, it stands whole through the team's next turn
  (it halves as the foe's own turn starts, as a Mine's blast in the enemy's turn does). The foe the
  most blasts reach comes out the most Brittle: the pattern's centre, or a massive foe, which meets
  each blast once whatever of its slots it reaches, four blasts when the pattern is centred on it.
  So the lights do not kill the boss; they open it for the squad. If he wants a rider of its own, a
  new status can wear the same shape (a stack a blast, laid as the round ends). Vitriol a blast (a
  tenth of current HP a stack) pays most against a large foe, and is the boss-killer by another
  name.

**What follows** (no questions):

- The lights burst after the foes' turn, so the top form never stops this round's blows. That is
  the concussion shell's job, so the three forms answer three questions: damage now, a move shown,
  and the round's end.
- The foes act between the shot and the burst: a foe that braces meets it with its Armoured, a
  Barrier raised in its turn eats one blast, and a Phased or Aloft foe is passed by.
- The burst is the round's, so the gauges' forecast shows it with the die in hand.
- The rest of the player's turn plays into the lights: a swap moves a foe under them, and a kill
  empties a slot that still bursts round itself.
- All four barrels fire only in the top form; the model keeps his two twin turrets, and the die
  holds one gun.

**Where his words give two answers or none** (his calls):

1. Fire at no Charge (Claude's lean, above) or load a Charge at none.
2. The lights on slots (Claude's lean) or on the foes under them.
3. The pattern: the plus round the aim (Claude's lean) or the square.
4. The rider: Brittle a blast (Claude's lean), a status of his own on the same shape, or Vitriol.
5. The concussion shell's control: Disrupt (Claude's lean) or Suppress.
6. The numbers: the plain shell, the concussion's hit, a blast, the rider's stacks, Power a Charge.

## Open for the session

1. His shape, as above, and his calls on it.
2. Its size, numbers and way of moving: gargantuan, the slowest machine in the game.
3. Its look: where its fixed mounts go, from the second round's three (below), whether the rear half
   still stands too tall, and the four barrels firing the lights; or another round.
4. The names: the gun's, its three forms', the lights', and the passive's.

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
