# The walkers' rig, rebuilt round turning ankles (proposal)

Ryan, 5 December, after Version 411: "I'm not sure the last round of fixes did anything
noticeable, and what I did notice looks a bit worse maybe. The macaque landing is better but the
cassowary is quite visibly worse. I think the right call is to solve the root cause and give the
walkers ankle pivots, then unwind a lot of this walk complexity and resolve the walks with a
cleaned up execution." Of what the pivot is: "I had meant a foot that can turn, but whatever you
think it needs."

Every limit and number below is Claude's lean, his to set. Built so far (5 December, on "go ahead
with the build"): order of work step 3 on the Nemesis and the Cassowary, without the model (step 2).
A foot down holds its heading in the ground's frame; its ankle sets it to that heading and flat on the
floor (`_foot_kept`, now given a turned target); off the floor, the turn gives way in the ankle's own
degrees across the step or swing; the hip's roll stops at the ankle's own tilt; a foot down steps
where its ankle's turn or tilt would pass its limit by the next frame. The trial keeps the trial-turn
solve, `SQUARE_SWAY` and the miss check; they go with the roster's move. The Cassowary's last change
is out (section 2, Runs); its set-off and stop are not yet reworked. After Ryan's read of Version 412:
a walking foot turns early in its swing (by half of it) to land facing the way the body will face as it
lifts, at most three quarters of its ankle's turn, eased onto a change of turn over a tenth of a second
(landed turned by half that, turning through straight, Ryan read it as toeing out of the turn). A run's
foot lands turned too since 6 December, on his "the foot planting the turn direction at the ankle" (on
the rig of 5 December it slid more turned and was off its feet longer, so it had landed straight): its
held feet slide 0.02 of its size a second at the most in its corners and tight turns (0.41 and 0.65
straight) and are off both feet 21 frames in the tight turn (31), but slide more in the slow turn (0.63,
0.31). After his read of
Version 414 (the inner foot "still toeing the opposite way"): the landing counts a turn still growing
(how fast the turn grows, eased the same tenth of a second, carried on through the stand and never past
the turn's end), since the hangar's corners come on in a quarter of a second and the inner foot, landing
as one began, was turned for the turn of the moment and toed out 9.5° before it lifted (1.9° now; toed
out a fifth of its time down in the corners, a twentieth now). After his read of Version 415 (the
turn on the spot "Slippy and jerky"): a biped on turning ankles (four and six legs walk their gait in place since the roster's move, section 4) steps round on the spot a foot at a time
as a run does, each foot landing turned, its gait no longer walking in place (a held foot turns 7.6° a
second there, 16 before; slides 0.043 of its size a second, 0.119; never off both feet, 20 frames; its
hip rolls 2.5°, 15). After his read of Version 416 (the inner foot in a sharp corner "lands it in the
direction it's currently going"): the Nemesis's ankle turns ±55° and tilts ±30°, a trial. On the
hangar's corners the inner foot lands 43° in, 21 before, and stands the corner through with no step;
the outer foot, down before the corner, lifts toed out 34° (16 before, when it stepped at its tilt) and
turns back through its swing. Against ±25 and ±15 in the rig's corners: no forced step (9 and 7
before) and never off both feet (15 and 18 frames), but a held foot slides more at its worst (0.43 and
0.42 of its size a second, 0.17 and 0.04); a step on toeing out 25° fired only as its own lift came and
handed its step to its swing mid-way, so it is not in. After his read of Version 417 (the landings
"over or undershooting the steps and having to correct their stance"): over its last stride and a half
of travel a walker's stride goes at the rate that brings it, as its travel runs out, to a phase where
its feet stand together nearest their rest (the set-off's own measure, each phase near the best), so
it stops on its feet. Its feet travel after it
stops, in its size, over eight straight moves (mean, worst): the Nemesis 0.06 and 0.08 (0.28 and 0.43
before), the Baboon 0.04 and 0.09 (0.33, 0.51), the Ammit 0.35 and 0.38 (0.69, 0.75), the Polar Bear
0.22 and 0.22 (0.37, 0.50), the spiders a little less, the Clydesdale the same. Not a run: planned, the
Cassowary's stride went twice its cadence over most of a short move (its stride is 133, and its
stride runs on ahead of its travel as it slows), for 0.23 and 0.27 (0.25, 0.42), and Ryan read it on
Version 418 as "lost its loping gait and is hot stepping its legs fast"; a
swinging foot's hip roll gives way across its swing rather than reaching for its plane; and a turning
ankle stops at its limit within the reach rather than failing it, which had snapped the Cassowary's
swinging hip twenty degrees in a frame as it set off.

Measured against the same rig with the ankles' turn and tilt taken off (a turn on the spot, corners,
a tight turn and a slow one; the Cassowary at move 3): a held foot turned on the floor with the body,
70 to 140° a second, and turns 0 now (15 a second at the most, the Nemesis on the spot and the
Cassowary's slow turn); the Nemesis's held feet slide a twentieth of what they did in its corners
(0.44 to 0.02 of its size a second at the most) but more on the spot and in the slow turn (0.07 to
0.14, 0.05 to 0.36); the Cassowary's slide a third less in its corners, and it is off both feet 24
frames at a time at the most, 31 before.

## 1. The root cause

Every walker's ankle is a single hinge (pitch only: `art/models/*.rig.json`, all nine walkers).
A foot can bend up and down under its shin and nothing else, so it cannot keep its own heading or
lie flat while the leg moves over it. The planting (`MechRig._planting`, mirrored in
`tools/hangar_motion.js`) has been fixing the symptoms one at a time:

| Symptom | Today's patch |
|---|---|
| The leg's plane drifts off a planted foot as the body turns | the hip rolls the whole leg (`_square_roll`, solved by trial turns, `SQUARE_TRIAL`) |
| That roll tips the foot onto its edge | the ankle is given a roll it has no axis for (`_foot_kept`) |
| The roll can grow without end | a cap (`SQUARE_ROLL` 12°, `SQUARE_YAW` 40°) and a forced step when it would pass it, now counting the walk's own roll (`base`) |
| The roll's solution jumps where the foot passes the hip's axis | a swing-rate limit (`SQUARE_SWAY`) |
| A planted foot turns on the floor with the body, about 100° a second through a corner | nothing: the ankle cannot turn, so the foot does |
| A forced step through a run's flight leaves both feet up | the lone quick, low step (`_another_down`), which Ryan read as worse |
| Corners slide on short straight legs | the Polar Bear's crouch through a turn (`move.sink`) |

Each patch interacts with the others: the roll cap forces steps, which the run's flight turns into
hops, which the quick step turns into twitching. That's the stack to unwind.

## 2. The clean solve

One solve for every planted leg, each frame, in four steps that never feed back on each other:

1. **The foot is fixed where it lands.** Its position and its heading are held in the ground's
   frame from the moment it lands (today only its position is). A foot in the air goes where its
   gait puts it, as now.
2. **The ankle's point follows from the foot.** The point the shin must reach is the held foot's
   ankle pivot: the foot's own offset, turned by its held heading.
3. **The leg reaches that point.** The hip turns the leg's plane onto it, analytically (an
   upright leg by roll, a splayed one by yaw, as now, but solved in closed form, not by trial
   turns), and the hip's pitch and the knee bend in that plane, as `_reach_limb` already does. A
   closed form has no jumps, so no swing-rate limit.
4. **The ankle sets the foot.** Pitch, turn (yaw) and tilt (roll), whatever brings the foot flat
   and to its held heading from wherever the shin ends up.

**The ankle needs turn and tilt.** Turn alone ("a foot that can turn") keeps the foot's heading,
but the hip's roll in step 3 still tips the foot, so the patch for that (`_foot_kept`) would stay.
With tilt too, step 4 is a plain solve and the patch goes.

**Stepping, in one place.** A scheduler alone decides when a planted foot must step. It reads
the solve's own limits: the ankle's turn or tilt past its limit, the leg's reach past the
straightest its own walk ever asks (the Nemesis's near-straight knee in corners), or the foot
unreachable. This replaces the roll trigger, the miss check and the quick step. The turn on the
spot (stepping round a foot at a time) stays, as the scheduler's policy when the machine turns
in place.

**Runs.** Ryan, 5 December: "The cassowary's lope looked good before, it just had some weird leg
movements during takeoff and landing. Wasn't smooth." So the lope itself stays as Version 410 had
it, and what needs work is the run's set-off and stop: the stretch where its stride comes in from
standing and gives way to it again. That's where today's run rules act: the cadence floor (a run
stepping no slower than three quarters of its full-speed pace, then none slower than full), the
shortened stride and its weight, and the steps squaring up as it stops. The last round's two run
changes (the cadence floor gone, the quick low step through a corner) aimed at hops in its corners
and read worse, so both come out. In the rebuild, a run's set-off and stop are planned from
standing by the scheduler, with each foot landing where its lope will carry on from, rather than
the stride being squeezed to fit.

## 3. The ankle limits (Claude's leans)

The look decides each one: an ankle twisted far under a shin reads as broken on a humanoid, while
a ball-jointed mech foot or a paw can take more.

| Walker | Turn (yaw) | Tilt (roll) | Why |
|---|---|---|---|
| Nemesis | ±55° | ±30° | trial, on Ryan's "Let's try the increased angle just to see" (6 December); ±25° and ±15° landed a foot only about 20° into a sharp corner |
| Baboon | ±30° | ±20° | a knuckle-walker's foot and hands, ape-loose |
| Macaque | ±45° | ±20° | for its turn on the spot alone, its feet stepping round as the Nemesis's do (10 December, on Ryan's "Go ahead on the macaque"); it dashes on its boosters |
| Cassowary | ±30° | ±15° | a bird's foot; its toe joint keeps its own pitch |
| Polar Bear | ±45° | ±30° | broad paws under short legs: the most slack to give; from ±30° and ±20° as its feet took their own landings (section 5a: a hind foot held through a corner met both) |
| Clydesdale | ±40° | ±10° | a round hoof hides a turn; a horse's leg barely tilts |
| Ammit | ±45° | ±35° | at the ball of its foot since 16 December, on a joint of the foot's own (`foot_l`, `foot_r`, which pitches ±40° too), its hock a hinge (section 5e); the Route turns it 34°, tilts it 14° and pitches it 8° at the most. The turn and the tilt are the ones its hock had from 15 December, with its hands' ±40° and ±30° at their wrists and its hip's reach back of 75° (section 5c): at ±25° a foot stood through half of a sharp corner's stance and was stepped again, and at 60° its outside foot lifted early or stepped again with its other foot in the air |
| Funnel-web, Whip Scorpion | — | — | no limits of their own: a radial limb's end is keyed about every axis, so its pad holds the heading it landed with and leads the turn by all its stance spans, a quarter turn at the most (15 December, section 5d). The trial of 7 December that kept them on pitch alone slid a foot 1.28 of its size a second, 0.013 before; its root's yaw was then read for the middle of its sole, as if the pad still swung round with the leg (Claude's reading of why, not measured again) |

The forge writes them as each ankle's `limits` (`{"pitch": ..., "yaw": ..., "roll": ...}`), the
Ammit's feet's on the foot's own joint under its ankle. Each model is rebuilt with its geometry
unchanged, as in every rebuild this week.

## 4. What retired, what stayed (7 December)

**Retired**, in the rig and the port together: `SQUARE_ROLL`; the upright leg's pitch-only paths (the
hip's roll capped and its foot's end kept apart from its ankle); the Polar Bear's crouch through a turn
(`move.sink`, from the forge to the rig); and the gap a foot in the air carried in its ankle's own
degrees, which pitched the Polar Bear's paw into the floor as a step began.

**Stayed**, against this section's first list: `_foot_kept` (it is the turning ankle's solve, now
gimbal-safe near square pitch: `_degrees_kept`); `SQUARE_TRIAL`'s three-sample solve (already exact for
a rigid turn); `SQUARE_SWAY` and `SQUARE_YAW` (the spiders' root and every root's roll swung, never
thrown); the miss check (the reach's own failure, which no ankle limit covers).

**Added** by the roster's move, each from a measured fault: a foot down steps where any joint of its
limb, not its ankle alone, would pass its limit by the next frame (the Ammit's hip pinned at its pitch);
a foot in the air lands turned only as far as its ankle can lay it flat, judged by yaw and roll alone,
and turns toward that no faster than 300° a second (the Baboon's wrist snapped to straight and back);
off the floor its turn fades as its shin lies back past 40° from upright (the Polar Bear's folded paw
was asked a turn its ankle could not make and was thrown 25° to 38° a frame).
On the spot only a biped steps round a foot at a time; four and six legs walk their gait in place, since
a foot waiting its turn as the others stepped let the body turn past its ankle (on a trial turning ankle, the
Whip Scorpion's held foot came to 155° off; four-legged walkers' held feet spun over 1000° a second).

Measured on the roster (a turn on the spot, corners, a tight turn and a slow one), a held foot's slide
in its size a second, the old rig against now: the Baboon 0.12–1.48 against 0.10–0.14, the Clydesdale
0.15–0.24 against 0.10, the Polar Bear 0.39–0.54 against 0.24–0.46, the Ammit 0.30–1.16 against
0.08–0.28; a held foot turns on the floor 0 in most and 37° a second at the most. A foot in the air
turns 3 to 11° a frame at the most, its whole turn in the body.

## 4a. Each foot on its own path (retired 8 December)

A trial on the Polar Bear (7 December, Versions 421 to 423): each foot's sweep remapped along how far the
ground under it goes. It failed Ryan's read ("Still looks weird. Lots of shuffling and dragging") and the
Route's count (as many forced steps as without it); planned footfalls (section 5a) took its place, and it
is in git (`git show 6a9315b:docs/walker_rig_proposal.md`). What it left: the cadence never changes as a
walker turns (Ryan, of Version 421: "there shouldn't be any cadence changes when turning"), and a foot
lands facing the way the ground under it goes where that is further into the turn than the body turns
while it stands (of Version 422: "point the feet in the direction of the destinations").

## 5. The corner's model (8 December)

On Ryan's read of Version 423 ("Still looks weird. Lots of shuffling and dragging. Maybe rethink how
we solve this, if it's a geometry issue or what") and his "go ahead with the model", a model apart
from the rig, as the shield's rule had (`tools/budget_model.py`): `tools/corner_drive.gd` writes out a
walker's legs and one of the map's cornering moves a frame at a time, and `tools/corner_model.py`
walks a body along it at the walk's own cadence, each foot planted where it landed, and says how far
past its leg's reach the body's travel carries each stance. It lands a foot two ways: where the walk
puts it (today's rig), and at the best point there is for the stance to come, the path known ahead
(planned footfalls, which no landing rule can beat). Read it as a band: it counts reach alone, so it
forces fewer steps than the rig does (four or five in ten cornering stances where the rig forces
seven), and its legs are the standing pose's.

What it says, on the map's hexes (the hangar's tighter ones in brackets):

| Walker | Own landing, worst over its reach | Planned landing | What clears the rest |
|---|---|---|---|
| Polar Bear | 18 units (25) | 2 (5) | legs a twentieth longer (a seventh), or down 45 per cent of a cycle against 53 (40) |
| Clydesdale | 11 (18) | 2 (6) | legs a tenth longer (a seventh) |
| Ammit | 27 (19) | inside its reach | its ankles turn 32 degrees in a stance against their 25 |

So the shuffling is the landing rule first and the geometry second: a foot landed for the corner to
come stays within a few units of its reach where today's is thrown a fifth of the machine's length
past it, and a little more leg clears what is left. A freer hip roll buys nothing on any of the three.
The cost shows too: an outer foot's swing covers a stride and a half in the time of one, so it moves
faster through the air in a corner, the cadence unchanged. Until Version 423 the hangar's Route cornered a quarter
tighter than the game does (its hexes were fitted by other numbers than the map's `SIZE_FIT`), the
worse of each pair above; the port takes the map's numbers now, which the next publish shows.

## 5a. Planned footfalls (the build, 8 December)

On Ryan's "go ahead with the build", on the Polar Bear (a sidecar's `move.plan`, the forge's
`move(plan=True)`). The map gives the rig its way ahead each frame (`Map3D._way_ahead`: where the machine
will be at each of 24 moments over the next 1.2 seconds, from its move's curve; the hangar's Route the
same), and a foot in its swing comes down for the stance to come (`MechRig._plan_land`): in the middle of
where the middle of its cycle will stand as it lands and as it lifts, which is the gait's own landing
going straight, and where that stance would still carry it to the end of its leg's reach, only as much
nearer the landing that keeps it furthest within as brings it within. Its hip rolls it over its landing
as it comes down; it keeps the heading it came down with; within a twelfth of a cycle of its gait's lift
a foot short of its reach goes short rather than step. The cadence is the walk's own.

The bear's thigh and shin are a tenth longer to the same hip and foot (its knees further forward), its
hips swing ±90°, its knees straighten to 70° and its ankles pitch to −80° (Claude's leans).

Measured on the hangar's Route, the map's hexes (feet forced off the floor, of the feet lifted in its
corners): 9 of 35, against 21 of 32 on the same legs unplanned and 24 of 33 as Version 423 stood. The
model was kinder than the rig: it counts the bones' span alone, and the rig also meets its joints' limits
(an outer hind foot landed well ahead of its hip lays its shin back further than its ankle follows) and a
miss of a hundredth of the machine's size. What is left is mostly those: the outer hind foot's landing,
and the fore feet a unit or two short late in a stance.

Ryan's read of Version 424 (8 December): "It's a big improvement for sure. Definitely falls in the good
enough category, it looks natural and probably not worth mucking with anymore"; "the only real issue is
that the outer feet clip into each other, the toes from the outer rear foot clip through the heel of the
front"; "Pivot still needs fixing, obviously. Doesn't have to be the tank method if you think you can
solve it otherwise."

## 5b. The pivot (8 December)

Turning on the spot the bear walked in place at a stride that counted a circle 0.35 of its stride in
radius (`PIVOT_STEP`), a third of where its feet stand: its body turned 164° a cycle, each foot stood
through 87° of that, and no leg reaches half as far, so every foot was stepped out of turn again and
again. A planned walker's stride now counts the way its feet go round (`MechRig._plan_round`, the furthest
foot's distance from its middle: the bear's 53 units), so a foot stands through as much ground as it does
of a stride going straight, and each foot lands for the turn to come as it does in a corner
(`_plan_land`): the map and the Route give the rig the turn ahead standing as well as moving
(`Map3D._turn_ahead`, and `_way_ahead` now follows the facing through the set-off's turn, not the path's
heading), which ends where the machine comes to rest, so the last feet down land square. Its pace is
still held to three quarters of its full speed (`PIVOT_CAP`), which for the bear is a turn of 1.1 radians
a second: the set-off's turn peaks there, a half turn's at 1.8.

A standing machine turns at one pace however far it has to turn, walker or not, to its facing at rest
and onto its way as it sets off (Ryan, 9 December: "the rest turn shouldn't change speed, it should be
consistent regardless of distance it has to travel. the quick turn will look weird regardless of unit";
of the set-off: "the complete stationary 180 even at slow speed jitters the legs a ton";
`Map3D.turn_steady` and `setoff_turn`), a pace set by how quick it moves (10 December: "Could we
consider scaling the pivot speed based on either archetype or movespeed?"; `Map3D.turn_pace`: half a
radian a second and 0.38 more for each hex a second of its full speed, a session's numbers for his eye,
which is 0.8 at move 3, 1.2 at move 4 and 1.6 at move 6). The
turn at rest was a chase that turned faster the further it had to go, 3 to 5 radians a second; the
set-off's took the root of its size longer and longer for a heavy machine (the twentieth notes'
`accel` term, which went with it), and a half turn's aim, a hair either side of straight behind as the move rolled off,
sent the machine back round the other way at 5 radians a second (`setoff_aim` keeps the way round it
set off). Two feet stepping round land turned no further than the turn still to come
(`_heading_lead`, by the way ahead every walker on turning ankles is now given: `MechRig.reads_ahead`):
the Nemesis put a foot down turned for a turn that was ending ("after the 180 turn, it points its toe
in before even taking off").

A planned walker stepping round counts its furthest foot's way half again (`PLAN_ROUND`), three steps
where two would reach (10 December, of the bear's ankles in its pivot: "would slowing it more help? Or
letting it take more steps?"). Measured on the Route, neither does alone and the two together do: at
1.2 radians a second its stride already steps as fast as it may (`PIVOT_CAP`), so more steps asked for
none came; slower alone left each foot standing through as much of the turn. At its move's 0.8 with the
steps, none of its 48 lifts on the spot is forced (5 of 39), no foot slips more than 0.2 units a frame
(1.1), and its ankles pass 25° of turn for a fiftieth of the time they stand (a sixth).

Slowed through a sharp corner a planned walker's stride goes at the rate its turn steps it round, never
slower (`_pivot_rate`: what the turn asks over its travel; 10 December, of the bear: "Its ankles still
break in the sharp corner"). At a fifth of its speed its gait had crawled while its body turned at 1.9
radians a second, and for a tenth of a second all four feet stepped to catch up at once; now it trots
through, and travelling its stride may go as fast as at its full speed (held to the standing turn's
cap, its outer hind foot stood until its leg came up short: "the most minor jitter in the bear turn,
rear-outer leg"). Across the Route's corners 4 of its lifts are forced (14), none of them in a sharp
corner, and its fore and hind soles cross by 4 units (26).

Two feet on turning ankles stepping round step in turn, evenly, each landing turned into the turn and
standing as the body turns onto it (`_round_span`: three quarters of the ankle's limit; a foot steps once
it has stood through its own landing turn, `ROUND_DONE`, and the other through most of its, `ROUND_WAIT`).
Two forms failed his eye first, both 10 December. Stepping as soon as the other foot was down used 22° of
the Nemesis's 55° and took a dozen steps to a half turn ("A few too many steps in the pivot"). Both feet
standing until the body had turned as far past them halved the steps and read wrong: "it's leading with
its torso, so the legs cross before it steps quick to correct it. It's not technically incorrect, it just
reads too graceful, not a machine". A third of a turn is five even steps now. A wider ankle buys little:
at ±70° the Route's standing turns take one step fewer in ten, since a step's own time is a third of
the turn between steps. The Cassowary's pivot follows the same rule. Landing with the whole of the
turn its ankle allows, the Nemesis's feet came down toes to toes ("Steps on its own toes a bit. Can we go
between"): a foot stepping round lands with six tenths of it (`ROUND_SHARE`).

The Baboon plans its footfalls as the bear does (`plan=True` in its `b.move`; 10 December: "It pivots by
holding one foot up and hopping the other"). Without a plan a walker on four walks its gait in place,
its stride going round slowly, so the limbs its gait had up hung there a second while the two down
took catch-up steps. Planned, 9 of its 50 lifts on the spot are forced (23 of 35).

The Baboon turns on the spot on its two feet (10 December: "It can pick its hands up when it pivots and
go full biped for that"). A gait may carry a pivot stance (lowforge's `gait(pivot=)`, a joint to the turn
it holds): turning on the spot the machine eases into it over `PIVOT_RISE`, the limbs it holds stand on
nothing, and it steps round on the rest as any two feet on turning ankles do (`MechRig._square_plan`
answers with the limbs left down). The Baboon rears ten degrees back on its waist with its fists held out
at its knees' height; every standing turn takes the stance, the sixth of a turn it sets off through
included. Walking, and through a corner, it is on all fours, its footfalls planned. The Ammit takes the
same treatment ("they're fundamentally the same"), and a stance may carry the body too (`pivot`'s
`body`): it rises as its rear does, up and back over its feet, its middle arms wide and low ("something
closer to its idle rear pose ... there's no way it would balance like that"). The Baboon bends its
shoulders and elbows just far enough to lift its fists ("Just bend the shoulders and elbows slightly").
A stance comes in over `PIVOT_RISE`, through its first steps ("doesn't have to be instant, it can rise
and fall as it steps"). A stance that carries the body lifts it over its feet, never its feet with it (14
December, of the Ammit: "some really weird slides and jitters"): they stand, step and land where its gait
has them under its body as it would stand but for the stance, and lie flat as they would, where they had
stood through its turn as high as the stance lifts it (11 units), tipped back with it. A foot put down off
the floor (a step squaring up, cut short by the turn) comes down onto it over `PLANT_DROP`, where it had
stood half a second in the air, and the squaring holds the feet until the stance has eased out: let go
sooner, both rose with the body, 4 units in a frame.

The Macaque's own gait, the dash, steps no foot, and it turned on the spot by its walk played where it
stood. Its ankles now turn, and a turn option that stands a machine on two turning ankles gives its
plan to the same stepping round the Nemesis does ("I assume the pivot will share the nemesis code?";
`_spot_key`): planted feet, a foot at a time, squared up after. As its move rolls its feet ease from
where they stand into its step into the dash.

A machine comes to face its way before its move rolls ("I think the chassis need to come to their full
facing before taking off", 11 December; the move had rolled off over the turn's last quarter). While it
rolled as it turned, what leaned into that turn
leaned the wrong way when its first corner went the other ("a counter clockwise turn into a right
corner, the toe goes the wrong way ... It's not just walkers, I have the same thing on fliers and
hovers"). A foot's lead is held to the turn its driver says it will stand through (`_heading_lead`), and
a bank is earned by the share of the turn the path makes (`PATH_SHARE`), so a turn made over a straight
path banks nothing.

A planted upright leg's roll is read twice (`_planting`): the leg's fold turns its hip about an axle the
roll has not tipped, so folded to its mark the foot swung back out of the plane the roll had brought the
mark into, a hundredth of the bear's size aside at 15° of roll, which stepped it. Every upright walker
has it.

Measured on the Route: through its two set-off turns the bear's feet are forced off the floor in none of
12 lifts, against 6 of 10 as Version 424 stood, a foot down moving 0.2 units a frame at the most; in its
corners 4 of 34, against 9 of 35.

The clipping is geometry, not a landing: in the Route's corner at full speed the bear turns about a point
44 to 56 units from its middle, less than its own length, so its outer feet cover 1.75 to 1.95 strides'
ground a cycle and stand through about 40 units each, where the fore and hind feet stand 60 apart; the
hind foot lands as the fore foot ahead of it lifts (its gait, a trot), 18 to 23 units into where that
foot still is, for about a tenth of a second. Weighed against its reach, a landing clear of the foot
ahead moved nothing: the hind foot's stance is already 6 units past its reach there, and every unit
further back is one more it falls short by before it lifts. Slowing through the corner changes nothing
(a stride counts ground, whatever the pace); corners wide enough would turn about a point 150 units out,
a hex and a half; paws half as long would still cross by about 7.

On Ryan's "We can try 2 and see how it looks" (9 December) a planned footfall lands clear of a foot
standing on its side whatever of its reach that costs (`_plan_land`'s `keep`: the two soles' lengths end
to end between their middles, `PLAN_CLEAR`, back along the body; a foot its gait lifts within a tenth of
a cycle of the landing still counts, `PLAN_CLEAR_LEAD`), and steps again where its leg then leaves it
short. On the Route's corners the soles cross by 3 units at the most against 23, and 6 of 30 lifts are
forced against 4 of 34. A foot that has lifted counts by where it stood until that tenth is past (14
December): let go as it lifted, a few frames before the landing, the landing it had held back was thrown
forward, the Ammit's hind foot 5.7 units in a frame on the Route, where none is thrown now and one more
of its 24 lifts there is forced.

The Route (9 December: "Something that shows sharper turns and shallower turns") runs corners of a sixth
of a turn and of a third, each both ways, and turns the machine a third of a turn at rest after each
move, which makes its set-offs a sixth of a turn and a half.

A move slows through a corner sharper than a sixth of a turn, for every machine (9 December: "the quick
turn to make the sharp corner looks super awkward regardless of machine - walkers do a little spin, jets
and hovercraft do super weird slides, and the cars straight up slide sideways. I think we might need to
think about slowing in corners"; `MovePath.smooth`, `CORNER_FULL`): to the pace that turns it no faster
than a sixth does at full speed, 1.9 radians a second where it was 4.3. A third of a turn is rounded
out (12 December, of Version 439: "everyone right now is slowing into the sharp corner, and then turning
really fast through it. The Clydesdale look ridiculous with it"): drawn as a shallow corner is, its bend
bunched at the corner, five times as tight, and a machine crawled there at a fifth of its speed while it
spun. Its curve's inner control points are held back from the corner (`CORNER_IN_SHARP`, 0.3 and 0.55 of
the way where a shallow corner's are 0.4 and 0.8, Claude's numbers), so it holds 45 per cent of its speed
through an arc that passes 0.2 of a hex inside the corner hex's centre (0.14 before), its turn easing in
over a third of a second as a shallow corner's does. The bear's outer soles still cross there, by 12 units:
a stride counts ground, whatever the pace. A nose that leads its path (`oversteer`) leads it less the
slower it goes, by the root of its share of full speed (10 December: "we need to reel in the nose-in for
the flyers and hovers a bit"): it held its whole lead through a corner taken at a fifth of its speed.

A machine may hold a sharp corner to a turn rate of its own (its sidecar's `move.turn`, radians a
second; 14 December, of the Clydesdale in Version 440: "Still hot steps really fast through the
corner"). A sixth of a turn swings a machine round as fast as its speed takes it, so the third slowed
to match swings a quick one as fast: at move 4 the Clydesdale swung about a hundred degrees in under
four tenths of a second, 4.25 radians a second where the move-3 walkers turn at 1.9. Its `turn` of 1.9
(Claude's number for his eye, the move-3 walkers' rate) slows that corner to a fifth of its speed, over
1.27 seconds where it took 0.55; a sixth is taken at full speed still. Slowed there it shows its trot,
the gait it starts and stops in, and its turn stepped the trot round by the trot's own stride, 55 units
to the gallop's 88: 2.6 steps a second (of the trot at 1.2, 6 October: "a little too quick"). Under way
a gait a machine starts in steps round a turn as often as its own gait would (`drive`'s share of the
pivot's stride), 1.2 steps a second there; on the spot it steps as before. Past the stride it changes
gait in, its trot under way is planned (`_start_settled`): unplanned, its feet were carried out of their
legs' reach and lifted early, all four in the air for 6 to 15 of the corner's 33 frames; planned, for 7
to 10 of its 76, about the trot's own flight. The other quick walkers (the Funnel-web at move 4, the
Macaque and the Cassowary at 5) still swing round a sharp corner at 4 to 5.6 radians a second and can
take a `turn` of their own where he sees the same.

A planned foot that cannot stay lifts early (11 December, of the Nemesis, the Baboon and the Polar Bear:
"the skipping is most obvious on Nemesis but does affect baboon and bear too, so it's another common
issue"). An outer foot goes about a third further through a full-speed corner than going straight, and a
foot standing as its machine gathers speed further than its landing counted, so its leg ran out (a hip or
a knee at its limit, the foot short of where it stood) a tenth to a third of a cycle before its gait
lifted it: it took the forced step, landed and lifted again at once, which is the skip. With its gait's
lift no more than `PLAN_EARLY` of a cycle off (0.45, Claude's number, the furthest the Route's corners
asked for), it lifts into that swing there and then, the one swing so much the longer, rising as its
gait lifts it and held at its height until its gait is past that; further off than that it steps as
before. Such a foot lifts once its leg leaves it `PLAN_EARLY_MISS` of the machine's size short (0.002,
Claude's; `PLANT_MISS`, 0.01, for any other), since at the whole of that the bear's outer hind foot slid
five frames before it lifted and three more along the floor in a swing stretched to the longer time (of
Version 437: "Bear has the slightest amount of slide in its outer rear leg on normal turns"). It lands
short of the fore foot's heel there (section 5a's clearance), so it stands a quarter of a cycle of the
corner, not a half. On the Route the forced steps in its corners fall
from 7 to 1 for the Baboon and from 4 to none for the bear, with the cadence as it was. The Nemesis plans
its footfalls too (`move.plan`): unplanned, its stride kept a slow corner's turn out of its rate, so
through the sharp corner it crawled at the fifth of its pace the move slows to, one foot hanging while
the other stood its ankle from 6 degrees to its limit at 55 and was stepped out from under it, both feet
off the floor. Planned, its stride goes at the turn's rate there as the Baboon's does, and the foot lands
turned 41 degrees against the corner and lifts at 54 the other way, a turn of 95 degrees stood through in
one slow step. The Ammit plans its footfalls too (of Version 437: "Ammit needs the same treatment
though"): on the Route its forced steps in corners fall from 22 to none and its feet's slip there from
8.5 units to 1.5. Its feet step twice a cycle and its hands three times, and a planned landing counted all
a foot's time on the floor as one stance, two and three times too long ("The Ammit straight up looks
really bad in all respects ... I'm assuming it's because of the desynced gait not actually working with
the baboon's code"): a stance is now a foot's time down over the times it lifts (`_stance_share`), and
the early lift's and the late excuse's windows are shares of its own step's cycle. A planned landing is
eased over `PLAN_LAND_EASE` and keeps its own side of a foot standing in its way by the two feet's order
along the body, never by where that foot stands ("The baboon is kicking it's foot out in the first sharp
corner"): a hand landed in the way of a hind foot aloft and threw its landing 28 units back in a frame,
then 40 the other way as it came down. So does the Clydesdale ("Then yes we can go to the other walkers"): forced steps in
its corners from 20 to none and turning on the spot from 14 to 1. Under way a landing is planned in its
gait's own stride alone: planned over the stride that sets the Clydesdale off and changes its gait,
which is worked out foot by foot already, it flicked a hind leg 70 degrees in a frame. Measured and left:
the Cassowary (planned, its 6 forced steps in corners go and its slip there rises from 1.5 units to 2.6;
it runs, and "Cassowary looks good still"). The spiders plan their footfalls too (of Version 440: "Funnel
pivot has some really strange leg extensions - is that correct? The Scorpion does it too"). A splayed leg
rows its foot round its hip as it walks (the Funnel-web's through about 50 degrees of bearing, the Whip
Scorpion's middle through 44), and a foot down was stepped once its root's yaw, read against the pose its
gait had it in that frame, would pass `SQUARE_YAW`: on the spot the turn's sweep came on top of the gait's,
so the inside feet were forced up mid-stance, and unplanned the stride stepped round 164 degrees a cycle,
which threw the legs out to reach (the Whip Scorpion's fore foot to 0.84 of its leg's length, 0.71
walking). A splayed leg's reach is now its own (`_leg_reach`, `_reach_over`): the bearings round its hip
and the distances from it that its gait sets its sole at, which a planned landing keeps within
`SQUARE_YAW` times `PLAN_SHARE` either way. A foot down steps once its bearing would pass those bearings by
`SQUARE_YAW` by the next frame, at the rate it turns now; its root's yaw may come to twice `SQUARE_YAW`
past them; and it swings as far again in a frame as its gait swung its sole round its hip, since the eye
sees the leg swing, not a turn that only takes back its gait's own (on the spot an inside foot's walking
swing and its landing go opposite ways, and at `SQUARE_SWAY` alone the Whip Scorpion's middle foot came
down 13 units short; widened on 15 December, section 5d). Each of those numbers is Claude's. On the Route the forced steps on the spot fall
from 18 of 32 lifts to none for the Funnel-web and from 27 of 36 to none for the Whip Scorpion, and in its
corners from 22 and 30 to none; turning half round on the spot at the map's pace, no leg reaches further
than it does walking straight (the Funnel-web's 0.52 to 0.54 of its length, 0.74 to 0.75 walking). Their
feet's slip in corners is about as it was in all (44 units against 48, 36 against 43) and far less in a
frame (0.34 against 3.65, 0.07 against 2.35); on the spot it rises from 5.7 and 5.3 units to 8.2 each,
its worst frame as it was. Still open: that one step where two would look surer (a floor under a slow corner's
cadence, which the standing ruling on cadence in a turn leaves his call), and a foot's early swing
passing lower over the hand ahead of it than its step did in the Baboon's second sharp corner.

## 5c. The Ammit's set-off and corners (15 December)

Ryan, 14 December, of Version 440 and then with clips of Version 441's Route: "Ammit still has some really
weird slides and jitters going on"; "The Ammits issues actually weren't with its pivot, although that
looks a lot better now." Read frame by frame, the stretch in his clips (the turn onto its way, the set-off,
the first straight and corner) had neither foot down for about 15 frames as it set off, a step round still
in the air when its stride lifted the other foot; its hands thrown back 18 units in a quarter of a second
as its pivot stance let them go; a foot landed, stepped again three frames later and lifted 13 after that
in the corner; and feet lifted early along the straight. The Ammit's gait is the Baboon's with its halves
out of step, as he guessed ("I'm assuming it's because of the desynced gait"), and each fault was a rule
that held only where the halves agreed. What the rig and the port now run, for every walker:

- **A leg's reach along the body is its own.** How far ahead and behind an upright leg's bones and limits
  stand its sole is read from where its gait lands and lifts it (`_leg_span`, the plan's `env`), and a
  turned foot's sole is read from the joint it turns at (`_reach_over`: the Cassowary's ankle stands 14
  units behind the middle of its sole). A rolled leg's
  reach is read again from where its last answer folds it (`PLANT_AGAIN`, `PLANT_NEAR`), and a limb keeps
  the reach it had as the frame began while its walk comes in.
- **A planned landing goes round the arc the ground does**, not the chord across it, and stands clear of a
  foot on its side by as much as their soles overlap, across and along, on the side the order of their
  cycles gives it (the keep of section 5b, in its new form); a limb its pivot stance stands on gives way to
  none the stance lifts.
- **Setting off with a foot still in the air, the stride starts where that foot is up** (`_start_phase`);
  once it has stepped round on the spot it starts as from standing (`_rounded`). A plan that gains or loses
  limbs keeps each limb's state, and an early lift does not outlive its gait.
- **A foot lifted early** holds against the body from the frame it lifts, rises as its gait lifts it and
  stays over the floor as its sole lies; off the floor a foot takes the share of its turn its shin's lean
  lets it.
- **A stop is not planned while a turn steps the stride faster than its travel does** (his "there shouldn't
  be any cadence changes when turning").
- **Under way a planned walker's stride steps round no circle smaller than its turning ankles hold**
  (`_plan_stand`), and a step round on the spot lands no further than its leg sets its sole down
  (`ROUND_ROOM` 0.85 of the furthest step that fits, `ROUND_FIT_STEPS`, `ROUND_ASIDE`): Claude's rules and
  numbers.
- **The pivot stance's pose takes the gait's place** on the joints it holds as it eases in and out, where
  it was added to the gait's turn, and **each limb the stance lifts comes down with a swing of its own
  gait** (`_pivot_share`, `_pivot_swings`). Turning on the spot or standing, a limb's share follows the
  stance's rise and fall; walking out, a limb whose gait has it up with a third of that swing to go
  (`PIVOT_SWING`) eases down over what is left, and any other waits in the stance's pose until its gait next
  lifts it. It joins the plan as it lands. Caught walking out and stopped, its share goes back to the
  stance's at no more than `PIVOT_SLOPE` (1.5) of its rate. Claude's rules and numbers: on the stance's own
  ease both arms came down together, whatever their gait had each doing, and a hand went 3 to 5 units along
  the floor before its gait landed it.

On the Route, Version 441 against this: the Ammit's slide 111 units to 50, its forced steps 7 to none, its
early lifts 18 to 6, frames with no foot down 149 to 3 and with no limb down 77 to 3; setting off out of
its stance its slide is 1.4 units, and the Baboon's 4.0 to none. Neither's hand touches the floor before it
lands; one arm comes down about half a second after the other, each with its own step. The Ammit's pivot,
passed on Version 441, steps about 19 degrees inside and 14 outside where it stepped 11, eight steps for a
half turn where it took nine. The other walkers' Routes are within 0.72 units of Version 441's, the
Macaque's unchanged. Still open: the hands' 2 units along the floor as the stance begins (the three single
frames with no limb down went with the foot's own joint, section 5e).

## 5d. The spiders' pads (15 December; passed 16 December)

Ryan, 14 December, of Version 441's Route: "The spiders have better footfalls, but they are doing really
weird rotations with their ankles during sharp turns and pivots." Of Version 444, on 16 December: "Spiders
look good now." A radial limb's end is keyed about every
axis (lowforge's `_radial_angles`: "flat and square to the body"), and the rig kept it on pitch alone, so
its pad went round with its leg: down, it turned on the floor as the body turned over it and its leg swept,
up to 11 degrees a frame in a sharp corner (the Funnel-web's; the Whip Scorpion's 8) and 5 and 3 on the
spot, and as it stopped the Whip Scorpion's was turned back square where it stood, 27 degrees in six
frames. What the rig and the port now run:

- **A radial limb's pad keeps the heading it landed with**, carried with the ground, as a turning ankle's
  foot does. It stands on the forge's own line for a pivot ("the ankle holds the foot pointing as it landed,
  so nothing slides or turns on the ground") and on the walkers' rule of section 2; it takes back this
  proposal's lean of 7 December (section 3's row).
- **It lands turned into the turn**, as an upright leg's foot does (Ryan, 15 December, of a pad landed
  square to the body: "Turns in the air aren't noticeable, turns on the ground are. So I say land it into
  the turn"): by the whole turn the body makes while it stands, so the body turns onto it and it lifts
  square. Its sidecar limits no turn about the floor's up, so the lead has no ankle's limit to stop at:
  `RADIAL_LEAD_MOST`, a quarter turn, is Claude's guard, and nothing on the Route comes nearer it than 53
  degrees. A pad does not take the rule
  that faces a planned foot the way the ground under it goes (section 5's inner feet): under a plumb post
  it goes no way of its own, and far out at the side of a tight corner the ground under it goes sideways
  or back. Claude's reading.
- **Its root's yaw is read for its end's mark**, as an upright leg's roll is: the reading for the middle of
  its sole (`_square_roll`'s `sole`) went with the pad that swung round with its leg.
- **A splayed leg's root follows its mark round its hip**: it swings as far in a frame as its mark swung
  round its hip, where that is further than its gait's own swing, and `SQUARE_SWAY` is for what is left.
  A foot down is where it stands and one in the air goes where it lands, so the leg has to be there:
  without it the Funnel-web's inside fore foot slipped a quarter of a unit as its hip went by and lifted
  early, and came down 9 units behind its mark and was stepped again, as the Whip Scorpion's was. Claude's
  rule, a widening of the one of 14 December.
- **As it stops, a pad left turned where it stands is picked up and turned square in the air**, flat all
  the way: the furthest any point of its sole has to go counts as its way (`_square_up`), and its end is
  set as it rests, turned about the floor's up across its step (`_squaring`). Claude's rule, for a radial
  limb alone, and it stays the spiders' (Ryan, 15 December, asked whether every walker's foot should be:
  "I don't see other walkers's feet ever left turned").

On the Route, the committed port against this, a pad on the floor turns at most 1.2 degrees a frame on the
spot where it turned 4.7 (the Funnel-web) and 0.9 where 3.4 (the Whip Scorpion), and 7.4 and 4.2 in a sharp
corner where 11.1 and 8.4 (the scan counts the frame a pad touches down, the Funnel-web's 7.4; held by its
plant a pad turns none, the rig's test); in the air 9.1 and 6.8 a frame where 19.6 and 19.5; through a stop
its pad stays flat and turns in the air. Their slide in corners
goes from 81 units to 76 and from 74 to 65, the Whip Scorpion's two forced steps there and the
Funnel-web's two early lifts to none, and no frame of a corner has fewer than two feet down. The seven
other walkers' Routes are the same frame for frame. Held by `test_mech_rig.gd`: a pad down keeps its
heading and is picked up to turn as it stops, every splayed leg's end is a radial limb's, and no planned
walker steps a foot out of its gait on the Route's first move driven as the map drives it (`_route_move`).

Leading the turn, on the Route against landing square: through a turn under way a pad lands 29 degrees
into it on the Funnel-web and 23 on the Whip Scorpion, on average, and 53 and 36 at the most, where it
landed square; it lifts 4 and 3 behind the body, and 10 and 9 at the most, where it lifted 35 and 27
behind and 64 and 41. Turning on the spot it lands 22 and 17 in and lifts 4 and 3 behind. As a turn on the
spot ends the pads stand within 6 degrees of square, where up to 30 were left turned and picked up to
turn. Nothing else moves: the same stances, the same slide (the spot's 86 and 53 units over the Route as
they were), a pad down turning no more through its whole stance (1.2 and 0.6 degrees) and no faster in
the air (9.2 and 6.8 a frame), and the seven other walkers' Routes the same frame for frame. Held by the
rig's test of a pad landing turned into the turn and lifting square, on the spot and in a corner, and
never past its most in a corner three times as tight.

## 5e. The Ammit's foot (built 16 December)

Ryan, 15 December, of Version 443: "it doesn't appear to have ankle pivots, does it? It uses rotation at
the hips and knees to turn? That's part of why it looks weird still, since the whole leg twists into the
turn." It had them, and where they stood was why: the joint the rig took for its ankle was its hock, 12
units off the floor and 19 behind the middle of its sole, the whole foot rigid under it (the beam down to
the pad, the two toes and the spur: 35 units long, where the hip stands 34 high). A foot down held still
and everything above its hock turned over it; in the air the whole foot swung from the hock, its toe tips
up to 22 units across; and a turned foot stood its hock up to 13 units aside of its sole's middle, so the
hip leaned the whole leg over to reach it (`_square_roll`). On 16 December: "Go ahead on the Ammit's wrist
joint."

**The model.** A fourth joint at the ball of each foot (`foot_l`, `foot_r`, under the hocks) carries the
pad, the two toes and the spur, and turns ±45°, tilts ±35° and pitches ±40° (Claude's numbers, the turn and
the tilt the ones its hock had; the Route uses 34°, 14° and 8° of them). The hock is a hinge again, −60° to
75°, with the beam on it. The model stands as it did, every mesh where it was. No walker's pivot now stands
far from its sole (at rest, in the model's units; the lean is what the foot's turn alone asks of the leg
at the joint's limit, the joint swung aside by its turn over the drop from the hip):

| Walker | Pivot up | Pivot to the sole's middle | Hip up | Turn | Lean it asks |
|---|---|---|---|---|---|
| Baboon, feet | 8 | 9 | 25 | ±30° | 14° |
| Cassowary | 24 | 14 | 56 | ±30° | 12° |
| Ammit, hands | 6 | 8 | 40 | ±40° | 9° |
| Polar Bear | 6 | 6 | 36 | ±45° | 8° |
| Nemesis | 8 | 4 | 46 | ±55° | 5° |
| Ammit, feet | 3 | 3 | 34 | ±45° | 4° (at its hock, 12 up and 19 from the middle: 31°) |
| Clydesdale; Baboon, fists | 6; 17 | 0 | 51; 49 | ±40°; ±30° | none |

**The rig and the port**, for any leg whose model names a joint for the foot itself under its ankle ("foot"
and the leg's own suffix, `_foot_joint`: the Ammit's legs alone today), every other limb's sums the ones
they were:

- **A foot's heading and tilt are set at the foot's joint, and the leg reaches for its end.** The planting,
  the squaring and the steps round on the spot aim the foot's joint; the end goes short of that by the way
  down from it to the foot's joint as the limb lies (`_end_for`), and the reach keeps the end turned as it
  is, so the leg above the ball, beam and all, stays in its own plane and leans only for where the foot
  stands. The foot's joint is read with the limb's own for the limits that step a foot. A death holds a
  foot by the sole under its limb's end, the foot's joint still, and needed nothing.
- **Its walk is as solved.** Its gait, its death and every act but its circle (below) key the hock as they
  did before the joint: there the sidecar differs by the two joints and the hocks' limits alone.
- **Under a pivot stance that carries the body, the hinge takes the stance's tip out of the way down to
  the foot too** (`_end_lean`): of the turn that lays the foot as it would lie but for the stance, the part
  about the hinge's own axle. Claude's rule, and what "the hock a hinge again, keeping the foot's pitch as
  its gait has it now" comes to under a body pitched 3 degrees. With the pad alone laid flat the beam was
  tipped with the body, which set the hock 0.84 units lower under a hip the stance carries 11 up, and the
  knee, as straight as it goes, ran out about a dozen frames before each stance on the spot ended: a foot
  was let go early on 86 and 65 frames there (left and right), 18 and 16 before the wrist, 11 and 11 with
  the rule.
- **Its circle act is solved at the ball** (16 December, on his "Go ahead on the circle act at the ball";
  `_footwork` and `_leg_ball` in the forge, for any limb that names its foot's joint). Each pad stands and
  steps where and as it did, to a thousandth of a unit, and what holds it there has moved. Solved before
  the joint, each hip turned about up by as much as 9 degrees to hold its foot's heading and leaned 31, and
  each hock tilted 30 to lay the foot flat, a tilt the hinge's limits no longer named and the rig played
  free. Now the hip leans 15 at the most and never turns about up, the hock only bends, and the foot's own
  joint takes what is left between the leg and the floor: 11 degrees of turn, 15 of tilt and 4 of bend.
  Nothing in the leg turns faster than 6 degrees a frame at thirty a second, where the hip's lean and the
  hock's tilt swung 9. Two choices in the solve are Claude's, both the walk's own way (`_planting`): the hip
  leans and never twists, on his "the whole leg twists into the turn"; and the hock keeps the height it
  had, so the beam keeps its slope to the floor. Played in the rig, a pad on the floor slides 0.87 units
  over the whole act before and after (the servos' lag behind the keys) and lies within a tenth of a degree
  of flat, and the port plays it the same to a ten-thousandth of a unit. The hands are as they were: each
  shoulder still turns about up to hold its hand's heading, by 8 degrees at the most.

On the Route, the port before the wrist against now. The hock neither turns nor tilts, where it turned up
to 44 degrees and tilted up to 35; the foot's own joint turns up to 34 and tilts up to 14. The leg's lean
on the spot is 7 degrees at the most where 14, and 2 on average where 5. Under way its average is 2.6 and
1.3 (left and right) where 3.2 and 2.5; its most is not down as this section had worked out (20 to 22),
but 29 and 24 where 27 and 29, at the end of three corner stances of the left foot and one of the right,
about ten frames each, where the lean is for where the foot stands. Its slide is 40.1 units where 47.2: on
the spot 11.3 where 17.7, the turn onto its way 5.2 where 8.3, the straights, the set-off and the stop as
they were, and the corners 14.7 where 12.3. No planted foot slips more in a corner: two lifts that were
early ones now lift in their gait, where the scan counts the frame a foot peels off (1.2 units between
them), and three landings travel 0.3 units more each in the frame they come down, with their whole turn
where the hock's limits had cut 8 degrees off it. Early lifts are 2 where 6 (a hand's on the straight, both), frames with a
foot lifted early 71 where 223, and no frame has no foot down or no limb down, where 3 had each; no step is
forced, as before.

**Its pivot, passed on Version 441, changes**: the same eight steps for a half turn and the same stances
of 29 degrees of the body's turn, and both feet now land 19 degrees into the turn and lift 10 behind,
where the outside foot landed 14 to 15 in and lifted 14 to 15 behind; a step's landing slides 0.13 to 0.36
units where 0.85 to 0.91. The eight other walkers' Routes are the same frame for frame, and the rig and
the port agree on all nine.

Held by `test_mech_rig.gd`, for every machine with such a foot: the hinge's limits name its pitch alone and
the foot's joint hangs from it; turning on the spot and through a corner the hinge's axle stays its
knee's (within a tenth of a degree), a foot down keeps the heading it landed with at its own joint, and
with the pivot stance whole the hinge stands as high over the floor as at rest; and no act, gait, death or
form keys the hinge off its axle (on the sidecar from before the circle act's solve it fails at the two
hocks, 30 degrees off).

Still open, his: the look running, in its walk and in its circle act (the pad turns and tilts under the
beam, whose end passes a little into the pad's block when it is turned far); the foot's limits; and
whether the hands in the circle act turn at their wrists too (section 8).

The bench the wrist was chosen over, each with what kills it, his to overrule:

- A smaller turn at the hock (under 45 degrees): the foot stands through less of a corner and steps again
  in the middle of it ("there shouldn't be any cadence changes when turning"; at 25 it stood through half
  of a sharp one).
- Landing the foot less far into the turn: "it looks to me like it's actually toeing OUTWARD" (5 December,
  of the Nemesis's landed turned by half), and the hock then stands further aside by the stance's end, not
  less.
- A shorter step, so each stance spans less of a turn: its limbs then step faster, against his note of
  3 December that they moved far too fast.
- The hock rigid and the ankle at the ball, three joints still: the leg from knee to ball is then one link
  of 22 units on a thigh of 18, 36 of their 40 at a stand, with nothing left to stride with.
- A hip that turns about up in place of leaning: the hock stands 4 units from under the hip, where a turn
  about up swings far for a small step aside (`_square_roll`'s note, of the Cassowary's lifting leg).
- The leg reshaped, its hock low over its sole as the Nemesis's ankle is: the same end by changing its
  look, the long foot gone. No rule kills it; the look is his, and Claude's lean is the wrist, which
  keeps it.

## 6. Order of work

1. This proposal: Ryan's marks on the limits, the run's lean and what retires.
2. The model (section 5).
3. The new solve and scheduler in the rig and the port, behind each machine's ankle limits, on
   two walkers: the Nemesis (the swagger, a humanoid ankle) and the Cassowary (the run). The rest
   keep today's planting until they move.
4. Ryan judges the two in the hangar.
5. The roster moves over, then the retired code goes in one pass with nothing left behind (done 7
   December, on Ryan's "Yeah that's fine. Go ahead": section 4).
6. Planned footfalls (section 5a) and the planned pivot (section 5b): the Polar Bear first (its
   corners and its pivot passed), then the Nemesis, the Baboon, the Ammit, the Clydesdale and the
   spiders, each with what its legs need (the spiders a splayed leg's own reach, 14 December, and a
   pad that keeps its heading and lands turned into the turn, 15 December: section 5d), and
   the Macaque's pivot on turning ankles: all built. His reads have passed the Clydesdale, the Nemesis,
   the Baboon, the Polar Bear, the Cassowary, the Ammit's pivot (on Version 441) and the spiders (16
   December); the Ammit's set-off and corners are item 7's to judge.
7. The Ammit's foot on a joint of its own (section 5e), built 16 December on his go, and its circle act
   solved at that joint the same day: its set-off, its corners, its pivot and the act with Ryan to judge
   on the hangar.

## 7. The bench (ideas the direction kills, one line each)

- **The hip turning with a planted foot** (last round's proposal): the ankle does it, so the leg
  never twists.
- **Capping each leg's reach** as its own patch: folded into the scheduler's limits.
- **Bent legs for the Polar Bear**: its slides were the roll cap, which retires.
- **Stepping round in diagonal pairs**: measured worse; the scheduler keeps one foot at a time.
- **A foot that rolls heel to toe as it lifts and lands**: authored in a gait where wanted (the
  Cassowary's toe already does). The rig needs no new axis for it.

## 8. Open, Ryan's

- The Polar Bear's hind foot landing short of the fore foot's heel in a tight corner (section 5b), a
  trial for his read running: whether the extra step it costs reads better than the clip did.
- The pace a standing machine turns at, by its move (section 5b): 0.8 radians a second at move 3 to 1.6
  at move 6, a session's numbers for his eye.
- Whether the nose-in wants reeling in at full speed too (section 5b): only a slowed machine's is.
- How far a sharp corner slows a move (section 5b): to a fifth of its speed through a third of a turn,
  what turns it no faster than a shallow corner does; for his eye.
- The Route's weave (the hangar): each leg two hexes, a session's reading of "there isn't enough travel
  in the slolom section"; the other reading is that the craft swing too little across it.
- The Baboon's pivot stance (section 5b): the pose, a session's, for his eye; and whether a small turn
  should stay on all fours.
- The ankle limits, per walker (section 3).
- The Ammit's hands in its circle act (section 5e): each shoulder turns about up to hold its hand's
  heading, by 8 degrees at the most, where its hips no longer do; turned at the wrists instead, as its
  walk turns them, or left as they play. Read apart from the build (16 December, the act's own hands
  solved again with the shoulder's turn held at nothing): each wrist would turn 6 degrees at the most,
  well inside its limits, each shoulder would lean 4 where it leans 9 and turns 8, and an elbow would
  stand within a unit and a half of where it does.
- Whether last round's lift-off and landing stays.
- Whether the Cassowary's last change comes out now, ahead of the rebuild (a clean revert of the
  quick step and the cadence change, back to the lope he read as good), or with it.
