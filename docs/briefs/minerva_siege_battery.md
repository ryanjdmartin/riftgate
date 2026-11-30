# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

The session designs Minerva's treaded tier-three capstone on Ryan's direction of 29 November.
The working label "the siege battery" stays; the name is Ryan's.

**Status**: in session, Claude's fifth round of 30 November (the wave and Aftershock, on his calls
of that day) waiting on his calls. The design follows his words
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
charge 0."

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
His calls on the fourth round settle it: the gun fires at no Charge, its forms at nothing, one and
two Charges; the first a Penetrate shot, the second the same damage and more than one rider of
utility (Disrupt, Sap, Brittle), to justify its Charge over the first, the third the lights for
formations, the first two the choice against
elites and bosses; the lights on slots in a wave across the columns, front-back-front-back or
back-front-back-front by the aim, each blast with Spread and Penetrate a little under its centre;
the rider a new debuff, Aftershock (his text above).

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

## Claude's fourth round (30 November)

On his shape: fire at no Charge (his call since), the forms at nothing, one and two Charges; a
plain shell, a concussion shell that Disrupts, and the lights (the plus round the aim or a square,
each blast the Mine's shape, Brittle a blast). The round in full:
`git show f607aa8:docs/briefs/minerva_siege_battery.md`.

## Claude's fifth round (30 November): the wave and Aftershock

**The forms**, on his calls (the numbers placeholders):

- **No Charge, the Penetrate shot** (his): the gun's form between shots, spending nothing.
- **One Charge, the same damage and his three riders** (Claude's lean, on his word that it carries
  more than one): one foe, no Penetrate; Disrupt, Sap and Brittle, the three keywords a component
  may carry, each on a different thing: the move it shows, the blows it lands, the blows it takes.
  Disrupt turns the move; Sap shaves the blow that comes in its place and still lands where Disrupt
  cannot (a move its foe is immune through, a Countdown); Brittle pays the allies who act after the
  battery this turn, where Aftershock pays the squad's next. If three reads busy on the die, Brittle
  is the one to drop, Disrupt and Sap a whole answer to a move shown.
- **Two Charges, the lights**: the formations' hitter.

What follows: the riders land at the shot's Resolve, after its hit, so it never feeds on its own
Brittle; the Sap is on the move the Disrupt turned it to, through that action; the Brittle stands
whole for the rest of the player's turn and halves as the foe's turn starts, so the shot goes early
in the turn; a Ward turns away the Sap and the Brittle; and its Sap and Brittle are stacks of
debuffs, so beside the Baboon they feed the Paradox (Sap 2 and Brittle 2 are four of its five).
The level picks the form, so the choice between the first two is when to fire, and
Power fills the bar by itself (the round's roll), so the Penetrate shot is the form between
Charges. Against a massive boss the Penetrate reaches nothing more, its column the boss's, so there
the first form is the plain hit and the second the same hit with the Disrupt.

**The wave** (his; read by a script in the session). Every slot is either under a light, one
centre hit and never clipped, or between lights, two clips in the edge columns and three in the
middle; the two waves swap the roles, and a massive foe takes a centre and one or two clips (two in
the middle columns) whichever wave:

| Wave | Front, columns 1 to 4 | Back, columns 1 to 4 |
|---|---|---|
| front-back-front-back | light, 3 clips, light, 2 clips | 2 clips, light, 3 clips, light |
| back-front-back-front | 2 clips, light, 3 clips, light | light, 3 clips, light, 2 clips |

So the plus and the square are not worth it: they leave slots unreached and clip the lit slots,
and the plus loses a light at an edge, where the wave always lands four and splits the field
cleanly into centres and overlaps. Aimed at a foe, its slot is a centre; a foe goes into an
overlap by aiming at one in the other wave.

**The trade**: with a clip a little under a centre, an overlap beats a centre in damage and in
stacks (three clips in the middle, two at an edge), so the aim's question is which foes sit in the
overlaps. For the single bigger hit to be worth choosing, a clip has to be about a quarter to a
third of a centre: a centre of 8 and clips of 2 give 8 and a stack under a light, 6 and three in a
middle overlap, 4 and two at an edge. Armour tilts it toward the centre, armour coming off each
clip; a Barrier toward the overlaps, eating one clip of three.

**Aftershock** (his text):

- As written it sets itself off: its own extra hit is a hit, and every When Hit reads a hit (the
  standard's rule 39). Two fixes: "Hit By Weapon:" as its event, so its own hit, no weapon's,
  stops there and a debuff's spend does not set it off, his hit kept (armour, a Barrier and
  Brittle meet it); or "Suffer 2 damage per stack", not a hit, so nothing meets it. Claude's lean
  the first.
- The burst is one use, so its Aftershock lands at its Resolve, after all four blasts, and no blast
  sets off another's stacks: they wait for the squad's next turn. A cascade, each blast setting off
  the stacks before it, would need each blast to be a use of its own.
- Laid as the round ends, it stands through the squad's next turn and the foe's own next action,
  and goes as that turn ends.
- Every weapon strike sets it off, so pieces with several strikes and Ricochet multiply it: at 2 a
  stack, a foe in a middle overlap gives every strike the squad lands on it 6 more. The number to
  watch.
- It sits close to Brittle, both making every hit on a foe hurt more; what keeps it its own is the
  extra hit in place of an add, the count the overlaps give it, and its clock from the round's end
  to the foe's next turn's end.

**His calls**: the one-Charge riders (Claude's lean all three, Brittle the one to drop) and their
stacks; Aftershock's event and whether its
hit is a hit or suffered damage; whether a centre lays a stack too, or the clips alone; a clip's
size against a centre; the numbers.

## Open for the session

1. His calls above.
2. Its size, numbers and way of moving: gargantuan, the slowest machine in the game.
3. Its look: where its fixed mounts go, from the second round's three (below), whether the rear half
   still stands too tall, and the four barrels firing the lights; or another round.
4. The names: the gun's, its three forms', the lights'; Aftershock is his.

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
