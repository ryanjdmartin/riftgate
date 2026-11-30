# Brief: the siege battery, Ryan's H-tank (new chassis)

<!-- hangar: {"kind": "chassis", "maker": "minerva", "tier": 3, "status": "session", "slot": true, "name": "the siege battery"} -->

The session designs Minerva's treaded tier-three capstone on Ryan's direction of 29 November.
The working label "the siege battery" stays; the name is Ryan's.

**Status**: in session, Claude's round of 30 November waiting on his calls. The design follows his
words of 29 and 30 November alone (30 November: "Ignore old versions of the brief. Go with just
what I said in the session"); the rounds before them are in git (the end of this file).
**Maker**: Minerva. **Proposed tier**: three. **Read first**: `docs/briefs/README.md`; the
bible's rows on stores (section 5), cooldowns (section 8) and the Cottonmouth (section 7);
`tools/siege_pace_model.py`.

## Ryan's direction (29 and 30 November)

29 November, in his words: "I want to work on the Minervan siege battery. Passive: every time its
die rolls, and every time another machine commits a die on it, it gains Power (resource). Enough
power grants it a Charge. It can hold two Charges, represented by two separate segments on its
resource bar. It has two integrated pieces: / A Penetrate cannon / A Spread cannon / The hook is,
each cannon consumes 1 Charge to fire, then goes on cooldown. However, if two Charges are
available, the cannon consume both for a boosted effect. It doesn't have to be terribly
complicated. But the trick is finding a hook that makes the cannon choice(a) interesting."

30 November, on Claude's first round (its hook a penalty): "Ignore old versions of the brief. Go
with just what I said in the session. The hook needs to be a bonus interesting hook, not a
penalty, something that differentiates this from "Cottonmouth with extra steps"."

What it settles: Power from every roll of its die and every ally's die committed on it; a Charge
for so much Power, two held, on a bar of two segments; two Integrated cannons, a Penetrate and a
Spread; a shot spends one Charge, or both while two are held for a boosted effect, unasked (the
bible's row: what a machine does, it does unasked); a cooldown after each shot. The hook is a
bonus, never a penalty, and it parts the battery from the Cottonmouth, whose decision is "a
column or a row ... on every shot, with full information and no state to track" (its bible row):
two cannons that differ only as a column and a row, on a charge, are that machine with extra
steps.

## Claude's round (30 November)

**The pace** (`tools/siege_pace_model.py`, apart from content: a die of six, the two cannons and
four hardpoints; 1 Power a roll and 1 an ally's use, 3 a Charge; each fight from empty; a
direction, never a balance read). Its round roll alone fires about one plain shot a fight; fed by a
reroll a round and an ally's use every other round, about two in six rounds and three in eight;
and once fed, a cannon that shows lit finds a Charge waiting four times in five, so the die's
offer of a cannon is what decides when it fires. A hook that asks what the next rounds will feed
it gives the player the when back.

**The hook: a boosted shot keeps firing, fed by one route each** (Claude's lean). The boost spends
both Charges on the shot and on a follow-up that lasts until the cannon lights again, its cooldown
the follow-up's window; each cannon's follow-up is fed by one of the two routes that fill the bar.

- **The Spread cannon, boosted: a rolling barrage.** Until it lights again, every roll of the
  battery's die lands a shell of 1 on each foe the shot struck.
- **The Penetrate cannon, boosted: a fire mission.** Until it lights again, every use an ally
  aims at the battery calls a round of 2 on each foe the shot struck.
- Plain, each cannon is its shot alone. The roll or the use that feeds a follow-up still gives its
  Power, so while one stands the team's feed pays twice: fire now, and the next Charge.
- Placeholders: shells 1 and rounds 2, the plain cooldown 1 and the boosted 2, so a follow-up runs
  the rest of its round and the two after. In that window a barrage gets the two round rolls and
  every reroll it rides (2 shells on each struck foe alone, up to 6 with two rerolls a round), a
  fire mission one round for every ally's use on the battery and none without.

What it makes of the choices:

1. **Which cannon takes the boost** is which feed the team can give in the next two rounds: its
   rerolls (the barrage: the team's two a round, Rapid and Instant pieces on the battery's
   hardpoints, the reroll pieces) or its turns (the fire mission: any ally's buff, the basics'
   Halo Projector and Shoring Jack among them); and which foes will stand to take it, the row or
   the column. A lone battery boosts the barrage, which has the round rolls as its floor; a
   supported one boosts the mission.
2. **When to boost**: when that feed is ready (rerolls to spare next round, the allies' buffs off
   their cooldowns) and the struck foes will live through the window; otherwise fire plain on one
   Charge, before the second lands and the boost goes out unasked.
3. **During a follow-up**: reroll the battery before spending it to drop more shells, and spend an
   ally on it rather than on a weak attack of its own to call a round, each also Power.
4. Against armour: as blows, a shell of 1 is nothing to armour 1 where a round of 2 lands, so the
   barrage is for a soft row and the mission for an armoured column.

Why it is not the Cottonmouth: the Cottonmouth's shot is one and done, its shape the decision. Here
the shape is a third of it: a boosted shot keeps firing for two rounds, and which cannon takes the
boost is which of the team's resources will feed it, state the team keeps feeding where the drum
keeps none. Against a lone boss, where the drum's area reaches nothing, a follow-up keeps landing
on it as the team feeds it. The battery turns the team's dice and its support into fire, which no
machine does; the passive's two routes in become the two cannons' payoffs.

**His calls** (where his words give two answers or none):

1. "Commits a die on it": a use whose target is the battery (a buff or a Barrier dropped on it),
   Claude's reading, or an ally's die given to it whatever it shows (a new spend); and whether a
   grant over the squad (Every Ally) counts, Claude reading no. The fire mission's trigger is the
   same.
2. Whether the boosted shot also hits harder than the plain one, or the follow-up is the whole
   boost: Claude's lean harder too, so a boost lands as one the moment it fires.
3. A shell and a round as blows (armour, a Barrier and Brittle reading them, as a Mine's blast) or
   as HP lost (as Chain's ping): Claude's lean blows, which gives the armour read above.
4. Each fight from empty (the Muster's reason: a fill that starts over is never farmed), Claude's
   lean, or kept through the battle; heat on the cannons, Claude's lean none, their price the
   Charge and the cooldown.
5. The numbers: Power a roll, a use and a Charge; the shells and the rounds; the cooldowns. And the
   reach: Claude's lean the Penetrate cannon Direct, into the back through the front, and the
   Spread cannon Indirect, shelling either rank.

**Set aside** (each his to overrule):

- One follow-up for both cannons (every Power it gains lands a shell on each foe the boosted shot
  struck): one rule, but the cannons then differ only as a column and a row, the Cottonmouth's
  decision.
- A breach (the boosted Penetrate shot Exposes its column to the squad): a team bonus, but a rider
  any Expose piece lays; the fire mission's feed is the battery's own.
- Burst and barrage (the boosted Penetrate a single big hit): the burst is a bigger area shot, the
  Cottonmouth again.
- The boost acting again (Instant): tempo, and the same on both cannons, so no choice between
  them.
- Claude's first round (29 November), a boosted shot opening its guard (its armour counting for
  nothing through the enemy's turn): a penalty, set aside on his word of 30 November.

## Open for the session

1. The hook: the two follow-ups, or a set-aside line.
2. His calls above.
3. Its size, numbers and way of moving: gargantuan, the slowest machine in the game.
4. Its look: where its four fixed mounts go, from the second round's three (below), and whether the
   rear half still stands too tall; or another round.
5. The names: Power and Charge are his; Charge sits beside the Charged buff in the keywords list.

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
