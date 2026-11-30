# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

Minerva's treaded tier-three capstone. The working label "the siege battery" stays; the name is
Ryan's.

**Status**: in session. The design is his, by his calls of 29 and 30 November (below); what is left
is numbers, the chassis and the look, and on his go it lands as planned content. It follows his
words in this session alone (30 November: "Ignore old versions of the brief. Go with just what I
said in the session"). **Maker**: Minerva. **Proposed tier**: three. **Read first**:
`docs/briefs/README.md`; the bible's rows on stores (section 5), cooldowns (section 8) and the
Cottonmouth (section 7); `tools/siege_pace_model.py`.

## The design (his calls of 29 and 30 November)

**The passive** (his rule of 29 November, its second event his of 30 November): every roll of its
die gives it Power, and so does every buff it gains ("Buffed:"); placeholders 1 each, 3 Power a
Charge. Two Charges held, on a bar of two segments, a store no Purge touches. Every fight starts
empty, and every shot of its gun spends every Charge, the Power toward the next one staying.

**The gun**, its one Integrated piece, a different gun at each level, each form a weapon with its
own heat (his: "The gun can and probably should have heat") and no cooldown:

- **No Charge, the Penetrate shot**: a foe and the one behind it. It spends nothing, so it is the
  form between Charges.
- **One Charge, Disrupt and Sap**: one foe, a little less damage than the Penetrate shot; the foe
  takes the next move in its list in place of the one it showed, and gains Sap 2 (a placeholder;
  Sap 3 his lever if the pair is short of the value).
- **Two Charges, the lights**: all four barrels fire, and four lights stand over the enemy's slots
  in a wave across the columns, front-back-front-back or back-front-back-front, the wave that
  holds the slot aimed at. As the round ends each bursts: a hit of 6 on its slot, Spread 2 and
  Penetrate 2 round it, every foe hit gaining 1 Aftershock a hit, a centre's included ("its a
  normal rider").

**Aftershock** (his debuff, his text, its event his call of 30 November): "Hit By Weapon: Take
another hit equal to 2 damage per stack of Aftershock. / Turn End: Remove Aftershock."

**What follows** (no questions):

- Every slot is under a light or between lights, the two waves swapping them. Under a light: 6 and
  a stack. Between lights: 4 and two stacks in an edge column, 6 and three in a middle one. A
  massive foe, whichever wave: 8 and two stacks in an edge column, 10 and three in a middle one. A
  full formation with no armour: 44 and fourteen stacks. Armour 1 makes a centre 5 and the
  overlaps 2 and 3; at armour 2 the clips do nothing and a centre still lands 4. So against soft
  foes the middle overlap ties a centre's damage with two stacks more, the edge columns trade 2
  damage for a stack, and against armour the centre is the pick.

  | Wave | Front, columns 1 to 4 | Back, columns 1 to 4 |
  |---|---|---|
  | front-back-front-back | light, 3 clips, light, 2 clips | 2 clips, light, 3 clips, light |
  | back-front-back-front | 2 clips, light, 3 clips, light | light, 3 clips, light, 2 clips |

- The burst is one use, so its Aftershock lands at its Resolve, after all four blasts, and waits
  for the squad's next turn; it stands through that turn and the foe's own next action, and goes as
  that turn ends.
- Aftershock's hit is a hit: armour, a Barrier, Brittle and every When Hit meet it, so Brittle adds
  to a strike and to its Aftershock both, and a Barrier that eats a strike leaves its Aftershock to
  land (the strike is a hit all the same). It is no weapon's hit, so it sets off no Aftershock, and
  no Shock or Cryo, which only a weapon's hit spends.
- Every weapon hit sets it off, a strike and the hits of its Spread and Penetrate, so pieces with
  several strikes and area weapons multiply it: 6 more a hit on a foe with three stacks. A
  Ricochet's hit is the Frame's and a Mine's blast no use's, so neither does. The number to watch.
- The level picks the form, so the choice between the first two is when to fire, and the
  Penetrate shot is the form between Charges, Power filling the bar by itself (the round's roll).
  Against a massive boss the Penetrate reaches nothing more, its column the boss's, so there the
  first form is the plain hit and the second a lighter one with the Disrupt and the Sap.
- Where the Disrupt cannot turn the move (a move its foe is immune through, a Countdown, a
  follow-up announced), the Sap still lands; a Ward turns the Sap away; the Sap's stacks feed the
  Paradox beside the Baboon.
- The lights burst after the foes' turn, so the top form never stops this round's blows, which is
  the second form's job. A brace's Armoured and a Barrier raised in that turn meet the burst, and a
  Phased or Aloft foe is passed by. What stands in a lit slot as the round ends takes it, a summon,
  a split or a foe swapped there included, and a slot a kill emptied still bursts round itself. The
  gauges' forecast shows the burst with the die in hand.
- The gun is never a dead face: it fires at every level, and its heat is what paces the Penetrate
  shot, the one form that costs no Charge. The lights' heat leads to a reboot, and the reboot turn
  loads: the round's roll comes first, and a Barrier on its bare hull is a buff gained, while the
  Aftershock waits for the squad's next turn.
- "Buffed:" reads every buff it gains, whatever lays it: an ally's piece, a grant over the squad,
  its own buff piece spent on itself, a module's or a passive's grant. So its own buff hardpoints
  load it too, and a grant over the squad counts (in place of Claude's earlier reading that it did
  not). A Power a buff gained, whatever its stacks.

**For the engine**: "Buffed:" is a new trigger on the machine that gains the buff (the engine's
`on_buff_granted` is the giver's, the Puffin's pull); the lights are a mark on a slot, new too (the
Web Bomb and the Mine are on foes). His readings confirmed on 30 November: each fight from empty, no
cooldown on the gun, the Power toward the next Charge kept through a shot, the lights on slots.

**Open**: each form's damage and heat (Claude's placeholders: the Penetrate shot a basic gun's pace,
the second form a little under it, the lights the hottest); Power a roll, a buff and a Charge; the
chassis's numbers, which no entry holds yet (its prototype is the look test below, round three on
his B: `docs/looks/minerva_siege3.png`, his to judge, the to-do's look line); its size and way of
moving; the names (the gun's, its three forms', the lights'; Power and Aftershock are his).

## His words (29 and 30 November)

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

Then, on Claude's fourth round: "Fire at no charge, give charge 0 shot Penetrate so it has a unique
purpose other than a worse charge 1. Charge 1 can probably not scale in damage, but grant some
utility - Disrupt, Sap, Brittle? Charge 2 is then the big hitter for formations, and charge 0
versus 1 is the choice for elites and bosses. / I had intended the pattern to be slots, yes. So
maybe a wave of front-back-front-back across columns, or back-front-back-front, depending where its
aimed. I'm not sure if the circle or square patterns are worth it or not. The blasts should have
Spread+Penetrate, slightly less than the centers, so aiming for overlaps matters. What if the rider
is a new one: / Aftershock (Debuff): / When Hit: Take another hit equal to 2 damage per stack of
Aftershock. / Turn End: Remove Aftershock. / So depending on the shapes we define, the number of
stacks can change if the player wants a single bigger hit from the direct target, or more
Aftershocks from clipping it with the AoE hits."

Then, of the second form: "I meant charge 1 having more than 1 rider, to justify its charge over
charge 0." And on Claude's lean of all three: "Lets just go Disrupt and Sap, and I would actually
set its damage slightly lower than charge 0. If disrupt+sap aren't enough value, we can go Sap 3."

Then, on Claude's leans for the lights: "hit by weapon works, i want it to synergize with other hit
effects, so it makes sense. / centres lay a stack too, its a normal rider. / Lets try 6 center, 2
on the splash."

Then, on Claude's readings: "we should have a chassis prototype somewhere already. / Commits a die
can change to "Buffed:" / The gun can and probably should have heat. your other readings are
correct."

## The rounds (29 and 30 November)

Each round is in full at its commit; his words above answered each.

- 29 November, a boosted shot opening the battery's guard: a penalty, set aside on his word of 30
  November (`git show 0fa40cd:docs/briefs/minerva_siege_battery.md`).
- 30 November, a boosted shot's follow-up fed by one route a cannon: he took the barrage
  (`b08d430`). The barrage first, his trigger sentence firing it (`fe43513`). His two ideas
  together: two competing elements, the round-start barrage going to the Musk Ox's Unrestricted
  Expenditure (`525185c`). Plain, control and the lights (`f607aa8`). The wave and Aftershock
  (`52fb5e0`).

Set aside on the way, each his to overrule: the two cannons on a charge (the Cottonmouth's column
or row with extra steps); the barrage firing on every roll and every use; the plus and the square
patterns (slots unreached, lit slots clipped); Brittle or Vitriol a blast (Aftershock his); a load
at no Charge (a turn with nothing fired); Brittle on the second form (his call: Disrupt and Sap).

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

His read of round two, 30 November: "Lets use B as our base. Center the mounts horizontally on the
tread covers. Tighten up the front treads to the main body. The rear mounts can come more forward.
We will want the turrets to be able to aim slightly upward for the Charge 2 shot, just raise the 4
barrels as part of the animation."

The third round (`docs/looks/minerva_siege3.png`, the module's `SHEET3`, the `mnlook_siege3_*`
models) is round two's B on his notes: the front pods in to the hull, a tread's inner edge 3 off
its side where it stood 10 off and its panel 1 off, on short arms; each hood and cradle on its
panel's centreline, the hazard tip either side of a hood and behind a cradle; the rear cradles 20
forward, in the rear pods' forward half; and the four barrels raised 12 degrees on the turrets'
elevation joints, the pose the lights' shot takes (its act is the model's, judged running once the
chassis lands; the still shows the pose). The rear pods stand where they were, so the H is
narrower at the bow than at the stern. For the model round, Claude's note: the forward cradles now
sit under the rear guns' sweep when the rear turret trains abeam, which the forward aim of a fight
rarely asks of it, to check once its acts exist.

## Before 29 November

The rounds of 14 October to 20 November (the broadside, steady aim, the guard, the magazine, the
telegraph hunter, the shells that became the Musk Ox, his charge by spending of 20 October), set
aside for this design on his word of 30 November:
`git show 0fa40cd:docs/briefs/minerva_siege_battery.md`.

## What the session hands back

On Ryan's go: the bible's rows, the chassis, its gun and Aftershock as planned content (the
engine runs none of them yet), the to-do and the status, and this brief retired.
