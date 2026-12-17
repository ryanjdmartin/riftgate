class_name MechRig
extends RefCounted

## A machine's joints and what its pilot does with them: the idle acts (decided 2 October,
## the bible's idle-acts row) and the strikes. One rig drives one instanced model, in the
## skirmish (MechView3D) or on the map (Map3D), from the model's own sidecar,
## art/models/<id>.rig.json, written by tools/lowforge beside the glTF: every joint's
## axis, its limits and its parent, the acts as keyframes, and the cornering numbers. No
## runtime code keys on a chassis id; a model with no sidecar has joints by name alone and
## no acts, and stands still.
##
## The model's tags (tools/lowforge/bl_low.py): `joint_<name>` is a pivot with the limb's
## parts under it, nested where it rides another joint; `hp_<n>` is a weapon socket with its
## stock part under it. Both come through the glTF as plain Node3Ds by name.
##
## Angles are authored in the machine's own terms and turned into the node's Euler here:
## pitch about the axle line (x; positive raises the forward end), yaw about up (y; positive
## turns left), roll about forward (positive drops the right side). Blender's y forward is
## Godot's -z, so a roll of +r is rotation.z = -r and a slide (dx, dy, dz) is (dx, dz, -dy).
##
## A grounded machine never sways or bobs (Ryan, 2 October): every few seconds it plays one
## of its own acts, never the same one twice running, each instance on its own clock so a
## team is never in step. RIFTGATE_ACTS_DEBUG=1 plays the acts back to back for judging
## them running; RIFTGATE_ACTS_DEBUG=<act name> loops that one act.
##
## Weight (Ryan, 4 October, the third pass: some acts stilted, bank and hard stop; real
## machines with real physics, limbs and weapons heavy, with inertia): an act's keys are a
## curve that runs on through a key a part passes on its way (it stops only to turn back or
## to hold), and what the curve asks of each part is chased by a servo, a mass on a damped
## spring, the machine's `heft` its time constant: a part gathers speed, carries a touch past
## its mark and settles, and a heavy machine lags its pilot more than a light one.
##
## Movement (the joints row, 2 October): while the map moves a machine, `drive` feeds the rig
## its speed, the bearing it is travelling on relative to its facing, and how fast its facing
## is turning, and the sidecar's gait answers: cycles keyed by distance travelled (a walk,
## stride by stride, so a slow machine steps slowly), wheels spun by their radius, treads
## scrolled, steering knuckles turned with the turn and casters pointed along the travel,
## offsets held while moving (the Badger's booms lifting the claw), boosters brightening, a
## rock on pulling away and stopping, and a bank into turns for what flies. The map's
## cornering module owes the rig the numbers (Map3D). A helicopter-style machine (Ryan, 3
## October: the Stingray, and one or two more to come) keeps its facing and tilts toward
## its travel instead: nose down to go forward, nose up to go back, a side down to go that
## way (`tilt` in its cornering numbers; the map holds its facing through `strafe`). A
## turret turns with the hull on the move (Ryan, 4 October: holding its aim was not worth
## the complexity). RIFTGATE_MOVE_DEBUG=1 drives every machine constantly at its own full
## speed on the map (`top_speed`, map_speed), on both screens, for judging a gait running;
## RIFTGATE_MOVE_DEBUG=stop sets it off on a move of the map's own, stands it a moment and
## again, its travel left counted down to each stop (debug_drive), for judging a walker pulling
## away and squaring up (_square_up), and a takeoff and a landing (TAKEOFF_FADE).
##
## A count display (the sidecar's `counts`, b.count: the Cassowary's capacitor, 2 November) lights
## the first n of its parts for a number the screen passes as it refreshes (show_counts, one of
## COUNT_SOURCES), and a number that falls flares them all and lets them go dark, a discharge. A
## spin may be held while the machine carries a status (the sidecar's `spin_held`, b.spin_held:
## the capacitor turns while Spun Up), eased up to speed and down again. RIFTGATE_COUNT_DEBUG=1
## counts every display up a part a second until it falls; RIFTGATE_SPIN_DEBUG=1 holds every
## status's spin and lets it go in turn; both on both screens, to judge them running.
##
## A heat glow (the sidecar's `heat_glow`, b.heat_glow: the Puffin's shield-lit parts; Ryan, 20
## November: "Could the Puffin glow change colours based on its heat?") is a gauge in a lit part's
## colour: the parts it names wear its `cold` tile's colour with their machine's heat at nothing and
## its `hot` one's (the forge's furnace) at the maximum, a blend between, and their light climbs as
## it fills, HEAT_GLOW_FULL rests over their own at the maximum, then beats past it, so the load
## reads by its light and its beat as well as its hue. An act's flare rises past it as past a
## standing glow. The screen passes the machine's heat over its maximum as it refreshes (show_heat);
## RIFTGATE_HEAT_GLOW_DEBUG=1 runs every heat glow from nothing to past its maximum and back, on
## both screens, to judge it running.
##
## An act may lock a spinner with a step (the sidecar's `spin_step` and an act's `locks`, b.spin's
## step: the Cottonmouth's drum, its chamber 60 degrees, Ryan, 2 November): as the act starts the
## spin parks on its next step ahead, the way it turns, over PARK_TIME, and holds there while the
## act plays, the act's own track on it adding whole steps; when the act ends that turn goes into
## the spin's own, so nothing unwinds, and the idle turn takes up again from where it stands.

const GAP_MIN := 6.0          # seconds between acts, at least (Ryan, 7 October: from 2.5, as the acts overlapped too often)
const GAP_MAX := 12.0         # and at most (from 6.5)
const OPEN_FIRST := 2.0       # seconds: the first machine in a place opens within this of the screen loading
const OPEN_GAP := 1.5         # and each machine set up with it opens at least this long after the one before
const OPEN_JITTER := 0.8      # plus up to this, so the openings are not a metronome
const GAP_DEBUG := 0.4        # with the debug switch on
const WAIT_TICK_MAX := 0.1    # seconds of the gap a single tick may spend, however long the frame (a hitch must not start every machine at once)
const GLOW_BASE := 1.8        # the amber role's emission at rest (MechView3D.toon), before light() eases it
const LIGHT_EASE := 1.0 / 2.2 # the power a lit part's light is eased by on the phone's renderer (light())
static var _eases_light := -1   # whether light() eases: unknown until first asked (the renderer's known once the screen is up)
const HALO_FULL := 8.0        # a halo is full once its part's light stands this many rests over its own (_light_to)
const BEAM_SHOWS := 1.05      # a part made of light shows once its light stands this far over its own rest (_light_to), and is unseen at rest
const BEAM_GUTTER := 0.35     # a lit beam on a lost machine stutters out with the gutter, shown while its light is over this share of what it was
const HALO_SPREAD := 0.025    # how far a halo stands out, a share of its machine's longest side (_setup_halos)
const HALO_REACH := 0.45      # the share of its part's colour a halo adds at its fullest (halo.gdshader)
const HALO_AHEAD := 3.0       # how far toward the eye a halo is drawn, in its part's units: out of a slot over its walls; a part standing proud names its own (_setup_halos)
const JOLT_SHARE := 0.045     # a blow on the hull shoves the machine back this share of its longest side (jolt),
const JOLT_PITCH := 6.0       # rocking its nose up this many degrees,
const JOLT_UP := 0.05         # in this many seconds,
const JOLT_DOWN := 0.34       # and settling back over this long
const GUTTER := 0.9           # a machine lost: its lit parts gutter out over this many seconds (kill)
const FALL_HIT := 2.6          # a death's fall ends at this many times its last stretch's mean speed, so it starts slow and hits (Ryan, 16 November, the fourth notes: the Clydesdale "topples too smoothly. It should start slower and hit harder"); a monotone curve allows up to three
const IMPACT_S := 0.3          # a death's landing beat: a hop off what it landed on and a rock on it
const IMPACT_HOP := 0.012      # the landing's hop, a share of the machine's size
const IMPACT_ROCK := 1.5       # the landing's rock about its pitch, in degrees
const DEAD_PAINT := 0.1        # what a lit part's paint keeps once its light has guttered out: a dead booster, lamp or glow goes dark, never its hot colour (Ryan, 16 November: "Boosters should go dark, if possible")
# And then it slumps (Ryan, 3 November: "they should slump or collapse after, limbs dropping, flyers
# and hovers landing, fans stopping, idle spins stopping"), one rule every model shares, worked on
# its own frame; the second notes the same day: "don't fall through the floor, and don't do weird
# impossible leans ... it can keep its feet planted and just sink using its ankles and knees. Same
# with the bipeds, sink using knees and ankles and only slump forward at the waist. The bipeds also
# swing their arms behind them when they should just go slack at the elbows" (_collapse_wants).
const COLLAPSE_AT := 0.3       # seconds into the gutter that a lost machine starts to go
const COLLAPSE_HEFT := 0.3     # its servos' time constant as it goes: a drop with weight, not a pose
const SLUMP_SETTLE := 3.0      # time constants of that heft until a slump has come to rest, near enough (death_seconds)
const COLLAPSE_SINK := 0.28    # a walker sinks this share of its shortest planted limb's height, each foot where it stands
const COLLAPSE_WAIST := 16.0   # a biped's waist slumps forward this many degrees (a walker with a hand on the floor keeps its back)
const HANG_SCAN := 36         # steps a hanging joint's range is read in when it starts through the floor (_hang)
const TOPPLE_STEPS := 6       # how many edges a death may tip over before it rests (_topple_death)
const TOPPLE_TOUCH := 0.005   # a share of its size: a point this near the floor bears on it as it tips
const TOPPLE_HOLD := 0.01     # a share of its size: a middle this near the edge of what bears on the floor is let stand
const TOPPLE_BEAT := 15.0     # degrees: a death that tips this far past its pose lands again as it comes to rest
const PLANT_STEP := 0.025     # seconds between the samples a death's planted feet are held at (_plant_death)
const PLANT_SOLE := 0.02      # a share of its size: a planted foot stands on its points this near its lowest
const PLANT_PIVOT := 0.005    # a share of its size: of those, it turns on the ones this near the lowest now
const COLLAPSE_PASSES := 2     # how often the slack joints settle, each hanging what it carries from where the last pass left it
const COLLAPSE_TOUCH := 0.02   # a limb whose end comes within this share of the machine's size of the floor stands on it
const SPIN_STOP := 1.4         # seconds its fans, rotors and idle spins take to run down
## A model may go its own way instead (the sidecar's `death`, lowforge's b.death; Ryan, 16 November:
## "The slump was supposed to be a general guideline so that everything got an adequate baseline
## death animation and pose. There's nothing to say that they can't be improved on a case by case
## basis, like the Clydesdale falling onto its face like the AT-AT that influenced it"): its death
## pose, held as a form under this name, turned in as its lights go in place of the slump and set
## down on its own lowest point (_death_settle), so a pose tipped forward or onto its side rests on
## the floor, never floating and never through it.
const DEATH := "@death"
## The joints the slack leaves alone (a leg's, which sinks planted or stays, a waist, which slumps,
## a spin, a mechanism, a turn about up), by how their names begin.
const COLLAPSE_SKIP := ["hip", "knee", "ankle", "toe", "foot", "coxa", "wheel", "steer", "caster", "tread", "rotor",
	"fan", "drum", "louvre", "shutter", "vent", "valve", "run", "salvo", "top_mouth", "top_lamp", "cell", "recoil",
	"capacitor", "rudder", "waist", "yaw", "turret", "sensor", "eye"]
const FLASH_PEAK := 12.0      # a weapon's fire flaring as it fires (flash): this many rests over its own at the top,
const FLASH_UP := 0.05        # reached in this many seconds,
const FLASH_HOLD := 0.15      # held this long,
const FLASH_DOWN := 0.6       # and gone in this long, easing out
const EMIT_PEAK := 15.0       # a part a status leaves from flaring as it leaves (emit): the Echidna's bead as its needle flies, to sixteen times its rest, the flare its tesla blue is banked for (bl_low's tesla tile), so it burns blue and never white; a placeholder, not yet judged running
const HALO_SHADER := preload("res://game/ui/halo.gdshader")
static var _halo_meshes: Dictionary = {}   # "<mesh id>:<surface>" -> the halo's shell, its normals smoothed, built once a mesh
const MOVE_REF_SPEED := 150.0 # model units a second the slide and the tilt are authored at (a machine's own full speed on the map is `top_speed`)
const MOVE_BLEND_IN := 0.25   # seconds a gait takes to come up from standing
const MOVE_BLEND_OUT := 0.35  # and to settle back when the machine stops
const ROCK_ACCEL := 200.0     # model units a second squared that earns the whole rock: a machine reaching full speed in under a second (MovePath accelerates; was 1500 when moves started at full speed)
const BANK_TURN := 1.2        # radians a second of turning that earns the whole bank (the curve's corners turn about this fast)
const AIM_JUMP := 0.5         # radians its aim steps in a frame as a move begins or ends, at the least: no turn of its path
const PATH_TURN_MOST := 6.0   # radians a second: the turn of its path and its own are read no faster (a corner's is a moment's)
const PATH_SHARE := 2.0       # the bank it earns by the share of its turn its path makes: the whole of it at half
const STEER_EASE := 0.12      # seconds a steered joint (a knuckle, a nacelle) takes to follow the turn: its servo
# Turning in place steps the legs round (Ryan, 7 October, the twentieth notes: a machine turns
# onto its way before it sets off, and a walker turning on the spot slid round on its feet):
# the turn counts toward the gait's travel as though each foot went round a circle PIVOT_STEP
# of a stride across, never faster than PIVOT_CAP of its own full speed (the twenty-first
# notes: some stepped round faster than they walk, which read as skating; 0.5 and no cap
# before; the twenty-second: 0.4 was too slow, up to three quarters), fading out as the
# machine gathers PIVOT_FADE units a second of its own; a turn
# slower than PIVOT_MIN radians a second is a settle, not a step. Nothing banks standing: the
# bank comes in with BANK_SPEED units a second.
const PIVOT_STEP := 0.35
const PIVOT_CAP := 0.75
const PIVOT_FADE := 20.0
const PIVOT_MIN := 0.15
const PLAN_ROUND := 1.5   # a planned walker stepping round counts its furthest foot's way half again, so it takes three steps where two would reach (Ryan, 10 December, of the Polar Bear's ankles in its pivot: "letting it take more steps")
const BANK_SPEED := 37.5
# A gait may take off and land (Ryan, 3 December, of the Macaque's dash: "Can we work on its
# takeoff and landing? Make it step into the dash?"): a stride from standing into the gait over
# the first of its travel, and one down out of it to stand over the last, each a pose of the
# whole machine keyed by the travel, so a foot it plants stays planted. The takeoff hands over to
# the gait from TAKEOFF_FADE of its length to its end (Ryan, 5 December: "Macaque takeoff could be
# a bit smoother": the Macaque's, keyed by its time from rest at the map's steady acceleration, had
# handed over through the last sixth of its time, a twelfth of a second, its trailing leg flicking
# out and its nose bobbing to the gait's rock; from 0.4 of its travel it is the last 37% of its
# time); the landing takes over from it over its first LANDING_FADE, and one cut short (a stop with
# travel still to land) finishes where it stands over LANDING_FINISH seconds. Such a machine steps
# round on the spot by its turn option, its gait coming up only as it travels, and stepping round
# gives way over TURN_BLEND_OUT as it rolls (the twentieth notes: a walker turning on the spot
# steps round), eased in and out (the Macaque's foot in the air as it set off out of a turn had
# been snapped down in a linear eighth of a second).
const TAKEOFF_FADE := 0.4
const LANDING_FADE := 0.25
const LANDING_FINISH := 0.25
const TURN_BLEND_OUT := 0.25
const PIVOT_RISE := 0.7       # seconds a walker with a pivot stance takes into it and out of it (drive): through its first steps, never at once (Ryan, 10 December: "doesn't have to be instant, it can rise and fall as it steps")
const PIVOT_SWING := 1.0 / 3.0  # the least share of its gait's swing still to go for a limb its pivot stance lets go to come down with that swing (_pivot_swings); with less it waits for its next
const PIVOT_SLOPE := 1.5      # how many times its even rate the stance eases at its fastest (smoothstep's slope at its middle), which a limb going back to the stance's own share is held to (_pivot_shares)
const DRIFT_UNITS := 12.0     # model units a machine with a slide of 1 drifts off its path when the travel is square to its facing
# A walker squares up as it stops (_square_up): its feet down held where they stand, each stepped
# back under it in its gait's order.
const SQUARE_SAMPLES := 36    # the phases a gait's cycle is read at for where each foot lifts and how high (_square_plan)
const SQUARE_TOUCH := 0.12    # a foot this share of its rise in the walk over the floor or less is down on it
const SQUARE_STEP_MIN := 0.18 # seconds a step takes squaring up, at the least: its swing in the walk at full speed's cadence,
const SQUARE_STEP_MAX := 0.4  # and at the most
const SQUARE_REACH := 0.5     # how high a step squaring up lifts its foot: this share of the way it goes,
const SQUARE_LIFT := 0.6      # never over this share of its rise in the walk,
const SQUARE_LIFT_MIN := 0.15 # nor under this
const SQUARE_STILL := 0.005   # a share of the machine's size: a foot down this near its mark stays down, easing onto it
const ROUND_WAIT := 0.35      # the share of the turn its ankle stands through (_round_span) the other feet stand turned into the turn by, at the most, as a foot stepping round steps,
const ROUND_SHARE := 0.6      # the share of the turn its ankle may land a foot with (ANKLE_LEAD_MOST) a foot stepping round lands with (_round_span)
const ROUND_DONE := 0.15      # and the share of it the foot itself does, having stood through the rest
const ROUND_FIT_STEPS := 5    # the halvings a step round is fitted to its limb's reach over (_round_fit),
const ROUND_ASIDE := 0.1      # how far out of its plane its root's roll may leave its end's mark, in the model's units, for it to count as reached,
const ROUND_ROOM := 0.85      # and the share of the furthest step its limb reaches that it takes, so it lands short of the end of its reach
const ROUND_TIE := 0.004      # a share of its size: feet this near alike in how far each is from where it would come down are a tie
                              # stepping round on the spot, and the one on the side it turns to steps first, opening the turn (_planting)
const SQUARE_PEEL := 0.2      # the share of a step its foot spends peeling straight up off the floor, its limb as it stopped,
const SQUARE_LAND := 0.85     # and takes to land, its weight coming onto it over the rest
const SQUARE_HOLD := 0.55     # the share of its way to the floor a step's foot is up by before it comes down (square_bump)
const SQUARE_CUT := 0.15      # seconds the squaring's pose takes to give way to a move that cuts it short
const SQUARE_YAW := 40.0      # degrees a splayed planted limb's root (a spider's) yaws round at the most to keep its foot in its plane (_square_roll)
const SQUARE_SWAY := 360.0    # degrees a second a limb's root turn (_square_roll's) changes by at the most from frame to frame
const ANKLE_LEAD := 0.5      # the share of its swing a turning ankle's foot takes to turn to the way it lands (_planting),
const ANKLE_LEAD_MOST := 0.75 # and the share of its ankle's turn that is at the most (_heading_lead)
const RADIAL_LEAD_MOST := 90.0 # degrees a radial limb's pad lands turned into the turn at the most (_heading_lead): its ankle turns every way, so its sidecar limits none
const ANKLE_LEAD_EASE := 0.1  # seconds that turn eases toward a change of turn over (_planting)
const ANKLE_UPRIGHT := 40.0    # degrees a shin leans from upright before its foot off the floor takes less than its whole turn (_planting)
const GIMBAL_NEAR := [50.0, 75.0]   # degrees off level a turning ankle's pitch, from the first to the second, slides its yaw and roll together to fit (_degrees_kept)
const ANKLE_TURN_RATE := 300.0 # degrees a second a foot off the floor turns at the most (_planting)
const ANKLE_FIT_STEPS := 6     # halvings that find the share of its landing turn a foot in the air can be laid flat at (_planting)
const LIMIT_SLACK := 0.5     # degrees a planted limb's joint would be past its limit by the next frame, at the rate it turns now, before its foot steps (_planting)
const STOP_PLAN := 1.5        # strides of travel left over which a walker brings its stride to a phase it stops at (drive)
const STOP_NEAR := 1.25       # how near the nearest of all a phase's feet are to where they stand, at the most, for it to stop at
const SQUARE_TRIAL := 60.0    # degrees a limb's root is tried turned at, either way, to read the turn it takes (_square_roll)
# A walker plants its feet as it walks (_planting): a foot its gait has down stays where it stands,
# carried with the ground through the machine's own travel and turn, and is let go as its gait lifts it,
# the gap to where the gait has it closing over its swing.
const PLANT_RISE := 0.4       # the share of a let-go foot's swing it takes to come up to the height its gait lifts it
const PLANT_TOUCH := 0.01     # a foot its gait has this share of its rise over the floor or less is down as it walks (_square_plan's downs):
                              # a hair over the floor, since the walk carries a foot forward the moment it lifts and until it lands
const PLANT_DROP := 0.04      # seconds a foot put down over the floor (a gait changing under it) takes to come down onto it
const PLANT_MISS := 0.01      # a share of the machine's size: a planted foot its limb leaves further than this from where it stands steps (_planting)
const PLAN_SAMPLES := 5        # the moments through the stance to come a planned footfall is held to its leg's reach at (_plan_land),
const PLAN_MARGIN := 0.02      # the share of the machine's size it stays inside that reach by,
const PLAN_FINE := 0.25        # the units its search for the landing furthest within ends at,
const PLAN_NEAR := 6           # and the halvings that find how much of the way there it needs
const PLAN_SHARE := 0.85       # the share of what its bones span a planned footfall counts as its leg's reach (_leg_reach): at the whole of it a foot landed where its ankle could not lay it flat
const PLAN_LATE := 0.08        # the share of a cycle before its gait lifts it in which a planned foot its limb leaves short goes short, never stepping (_planting)
const PLAN_EARLY := 0.45       # the share of a cycle before its gait lifts it in which a planned foot its limb can keep no longer lifts into that swing early, never stepping first (_planting)
const PLAN_EARLY_AHEAD := 0.1  # seconds: how far ahead a planned foot that would lift early reads its limb's joints against their limits, at the rate they turn now (_planting)
const PLAN_EARLY_TURN := 0.5   # radians a second: the turn under which no foot reads ahead so, a leg running out being a corner's (_planting)
const PLAN_EARLY_MISS := 0.002 # a share of the machine's size: a planned foot that would lift early does so once its limb leaves it this far from where it stands, before the eye has it sliding (PLANT_MISS for any other)
const PLAN_LAND_EASE := 0.08   # seconds a planned landing takes to follow a change in where it lands (_planting)
const PLAN_PEAKS := 16         # the samples that find where in its swing its gait has an early-lifted foot highest
const AHEAD_STEP := 0.05       # the seconds between the moments of the way ahead a driver gives a planned walker (drive's `ahead`)
const PLAN_CLEAR := 1.0        # the share of two soles' lengths end to end a planned footfall keeps between it and a foot standing on its side (_plan_land),
const PLAN_CLEAR_LEAD := 0.1   # a foot counting as standing there if its gait has it down this share of a cycle before the landing: a trot lifts the fore foot as the hind one lands
const PLAN_ROLL := 0.5        # the share of its swing from which a planned foot's hip rolls it over where it lands (_planting, _plan_land)
const PLANT_REACH := 0.98     # the share of a limb's full reach the planting ever asks of it (_reach_in): never quite straight, where its joints turn fastest
const PLANT_REFINE := 8       # the steps a plan reads the sample a foot lands or lifts in at (_square_plan): a turn on the spot's slow stride took several frames over one
const PLANT_AGAIN := 2        # the times more a rolled upright leg's reach is read from where its last answer folds it (_planting),
const PLANT_NEAR := 0.01      # while its end is further than this from its mark, in model units
const PLAN_REACH_STEPS := 10  # the halvings that find how far along the body an upright leg's own reach goes (_square_plan's `env`)
# A run sets off at its cadence (Ryan, 4 December, of the Cassowary: "kind of jumps before loping when
# going straight"): a gait that flies between its steps and names no gait to start in (_runs) never steps
# slower than RUN_CADENCE of its cadence at full speed, played slower its flight hanging as a hop, and
# below the speed that carries that its stride shortens with the speed, the gait's weight the share of
# it its travel carries, so a foot down sweeps back as fast as the ground goes by.
const RUN_CADENCE := 0.75
const STOP_DEBUG_RUN := 2.5   # seconds of full speed in each move under RIFTGATE_MOVE_DEBUG=stop,
const STOP_DEBUG_REST := 2.0  # and seconds it stands between them
const HEFT_DEFAULT := 0.12    # seconds: the inertia of a machine whose sidecar names none (`move.heft`)
const DAMPING := 0.7          # the joints' servos: a touch under critical, so a heavy part gives a little past its mark and settles
const FORM_DEBUG_PERIOD := 2.5  # seconds a form is held, then let go, under RIFTGATE_SEAL_DEBUG=1 (a number of seconds past 1 in its place holds each that long)
const RECOIL_SLIDE := 1.5       # world units a gun that only runs in and out of its port kicks back along its line on a shot
const RECOIL_BODY := 1.2        # model units the whole machine kicks back along a gun's line when it fires from a mount on the body
const AIM_UP := 0.22            # seconds a machine takes to turn onto its target before it fires (aim), the blow and its sound waiting on it (Ryan, 2 November: "make sure that the turns or aims happen before the sound effects"),
const AIM_DOWN := 0.5           # and to turn back once the blow has landed
const FIRE_HEFT := 0.1          # a firing slice's weight: snappier than an idle act's, so its wind-up lands on the blow
const COUNT_SOURCES := ["sustained_recoil", "ammo"]   # the numbers a count display may show, as the skirmish passes them (MechView3D.count_values)
const COUNT_RISE := 0.08        # seconds a count display's part takes to light, its servo's time constant
const COUNT_FALL := 0.35        # and to go dark again, a flare's fading included
const COUNT_DEBUG_PERIOD := 1.0 # seconds a step under RIFTGATE_COUNT_DEBUG
const SPIN_HELD_EASE := 0.45    # seconds a status's spin takes to come up to speed, and to run down
const SPIN_DEBUG_PERIOD := 3.0  # seconds a status's spin is held, then let go, under RIFTGATE_SPIN_DEBUG
const HEAT_GLOW_FULL := 10.0   # rests over its own a heat glow burns at with its machine at its maximum (the furnace's burning always, #ff5900)
const HEAT_GLOW_BEAT := 6.0    # rests more it beats up to past the maximum (to the furnace's flare, #ff6e00)...
const HEAT_GLOW_HZ := 1.6      # ...beats a second
const HEAT_GLOW_EASE := 0.25   # seconds a heat glow takes to follow a new heat, its time constant
const HEAT_GLOW_DEBUG_PERIOD := 12.0   # seconds RIFTGATE_HEAT_GLOW_DEBUG takes from nothing to past the maximum and back
const HEAT_GLOW_DEBUG_TOP := 1.5       # the heat over its maximum the switch runs up to
const PARK_TIME := 0.3          # seconds a locked spin takes to park on its next step ahead
const STEP := 1.0 / 60.0      # the longest step the acts and the servos advance by, so a long tick (a frozen frame) plays the same as frames

var joints: Dictionary = {}        # "shoulder_l" -> Node3D
var hardpoints: Dictionary = {}    # 1 -> Node3D
var meta: Dictionary = {}          # joint name -> {"axis", "limits", "swing", "parent"} (the sidecar; a bare default for an untagged joint)
var acts: Array = []               # the sidecar's acts, in authoring order
var move: Dictionary = {}          # the cornering numbers: {"slide", "bank", ...}
var model: Node3D = null           # the glTF's root
var body: Node3D = null            # the node a body track moves (the model root unless told otherwise)
var gait: Dictionary = {}          # the sidecar's gait: how this machine moves (see drive)
var gait_options: Dictionary = {}  # other ways it could move, built beside it for judging (b.gait_option); the game uses one only as a gait's start
var _start_gait: Dictionary = {}   # the gait it starts and stops in, when its gait names one: {"gait", "curves", "below", "full"}, and the stride it changes in: "from", "to" and "handoff" (a gait whose stride is its length)
var _travel := 0.0                 # model units travelled since it last stood still
var _start_offset := 0.0           # model units added to the travel for the start gait's phase (it sets off at its handoff's "from")
var _main_offset := 0.0            # and for the gait's own (at the handoff's "to" as it sets off)
var _handoff_at := 0.0             # the travel (`_dist`) the stride it changes in counts from
var _handing := false              # whether it is rolling and the handoff counts (false standing)
var _takeoff: Dictionary = {}      # the stride it takes off in from standing, when its gait has one: {"length", "curves", "glow"}, played once over its length
var _landing: Dictionary = {}      # and the one it lands in, to stand, over the last of its travel
var _turn_gait: Dictionary = {}    # the gait option it steps round in turning on the spot, when its gait names one: {"gait", "curves"}
var _off := -1.0                   # model units travelled since it took off from standing (-1: not taking off)
var _off_w := 1.0                  # the takeoff's share while it plays: whole under way, going as the gait's blend goes once stopped
var _landed := 0.0                 # how far through its landing it is, 0 to 1, never back until it sets off (1 standing)
var _pivot_body: Array = []         # (dx, dy, dz, yaw, pitch, roll) its body is carried by in its pivot stance, as an act's body key is, where its stance names one
var _lean := Basis.IDENTITY         # the turn, in the body's own frame, that lays a foot as it would lie but for a pivot stance that carries the body (_planting)
var _pivot_hold: Dictionary = {}    # joint -> (pitch, yaw, roll) it holds turning on the spot, when its gait has a pivot stance: the limbs it holds stand on nothing meanwhile (_square_plan)
var _pivot_up := 0.0               # 0 standing as it walks, 1 in its pivot stance
var _pivot_share: Dictionary = {}   # the end of a planted limb its pivot stance lifts -> the share of the stance's pose that limb has, 0 to 1 (_pivot_shares, _pivot_swings)
var _pivot_swing: Dictionary = {}   # the end of such a limb, let go as it walks -> {from, to, share}: the swing of its gait it comes down with (_pivot_swings)
var _pivot_joints: Dictionary = {}  # each joint of such a limb the stance holds -> that limb's end (_pivot_of), read once a gait
var _pivot_plans: Dictionary = {}   # which of its limbs stand, by their places in its plan -> the plan it stands on with its stance in (_square_plan)
var _turn_blend := 0.0             # 0 not turning on the spot, 1 stepping round by its turn option
var spinners: Dictionary = {}      # joint -> [idle, moving] degrees a second: turned without end on its own axis (b.spin: the Stingray's fans)
var _spun: Dictionary = {}         # joint -> degrees turned so far, wrapped
var spin_steps: Dictionary = {}    # joint -> degrees a step: a spinner an act may lock (b.spin's step; the sidecar's spin_step)
var _locked: Dictionary = {}       # joint -> [from, to, seconds into its park]: a spinner the act playing parks and holds (its `locks`)
var held_spins: Dictionary = {}    # status -> {joint: degrees a second}: turned while the machine carries the status (b.spin_held: the Cassowary's capacitor while Spun Up)
var _held_on: Dictionary = {}      # status -> whether it is held (hold_spin)
var _held_speed: Dictionary = {}   # joint -> degrees a second it turns at now, eased toward what its held statuses ask
var spin_debug: bool = false       # RIFTGATE_SPIN_DEBUG: every status's spin held and let go in turn
var _spin_debug_t := 0.0
var count_displays: Array = []     # [{"source", "parts": [[[material, its light at rest], ...] a part], "on", "off", "flare", "ahead", "n", "k": [each part's light now]}]: the sidecar's counts (b.count)
var count_debug: bool = false      # RIFTGATE_COUNT_DEBUG: every display counts up a part a second until it falls
var _count_debug_t := 0.0
var heat_glow: Dictionary = {}     # the sidecar's heat glow: {"mats": [[material, its standing floor]], "cold": Color, "hot": Color, "image": Image, "tile": ImageTexture}, empty for a model with none
var _heat_want := 0.0              # its machine's heat over its maximum, as the screen passed it (show_heat); past 1 overheated
var _heat_k := 0.0                 # the gauge shown, following it
var _heat_beat_t := 0.0
var heat_glow_debug: bool = false  # RIFTGATE_HEAT_GLOW_DEBUG: every heat glow runs from nothing to past its maximum and back
var _heat_debug_t := 0.0
var forms: Dictionary = {}         # name -> {"duration", "curves": {joint: curve, BODY: the body's}, "glow": [[material, its light at rest, k]], "acts": [act]}: poses held while the machine carries the status of the same name (holds_form), each with the acts it plays while held (the sidecar's forms: the Polar Bear's seal)
var _form_on: Dictionary = {}      # name -> whether it is held (set_form)
var _form_after: Dictionary = {}   # name -> on: a form asked while a firing slice plays, held once the slice lands (set_form)
var _form_t: Dictionary = {}       # name -> seconds into its turn: 0 let go, its duration held
var _form_rot: Dictionary = {}     # joint -> degrees the forms add
var _form_slide: Dictionary = {}   # joint -> world-unit slide the forms add
var _form_body_rot := Vector3.ZERO   # degrees (pitch, yaw, roll) the forms add to the body (the seal's hunker)
var _form_body_slide := Vector3.ZERO
var form_debug: bool = false       # RIFTGATE_SEAL_DEBUG: every form held and let go in turn, to judge running (forms that release each other one at a time)
var _own_death: Dictionary = {}    # the model's own death (the sidecar's death), which a held form's own death stands in for as it is lost (kill)
var _form_death := false           # whether the death in forms[DEATH] is a held form's own, put there by the last kill
## The pose a machine stands in while a form is not held (the Polar Bear's vents ajar while its shell
## is open; Ryan, 2 November: "When unsealed, the vents should be open, and then more open during
## the vent animation"): joint -> [degrees, slide] over its built rest, fading out as the form named
## by `ajar_unless` turns in. An act that moves the joint opens it the rest of the way: the ajar
## share gives way as the act's own swing grows, so the act still ends where it was authored to,
## never past it. The sidecar's "ajar": {"unless": a form, "joints": {joint: [pitch, yaw, roll(,
## dx, dy, dz)]}}.
var ajar: Dictionary = {}
var ajar_unless := ""
var _ajar_span: Dictionary = {}   # joint -> [degrees, slide]: the furthest any act swings it, axis by axis
var _form_debug_t := 0.0
var _form_debug_period := FORM_DEBUG_PERIOD
var debug: String = ""             # RIFTGATE_ACTS_DEBUG, read at setup
var debug_move: bool = false       # RIFTGATE_MOVE_DEBUG: driven constantly
var debug_stop: bool = false       # RIFTGATE_MOVE_DEBUG=stop: the drive a move, a stand and again (debug_drive)
var _debug_path: MovePath = null   # that move, at this machine's own pace and pull away
var _debug_t := 0.0                # seconds into a move and the stand after it
var last_act: String = ""          # the act played last (never played twice running)
var moving: bool = false           # whether the last drive had any speed

var _rest: Dictionary = {}         # joint -> rest rotation
var _rest_pos: Dictionary = {}     # joint -> rest position
var _body_rest_pos := Vector3.ZERO
var _body_rest_rot := Vector3.ZERO
var _act_rot: Dictionary = {}      # joint -> degrees (pitch, yaw, roll) from the act playing
var _act_slide: Dictionary = {}    # joint -> world-unit slide (dx, dy, dz, Blender's axes)
var _strikes: Array = []           # [{joint, vec (degrees), slide (world units, a gun kicking back along its line), up, down, t}]
var _glow: Array = []              # [{mats: [StandardMaterial3D], base: [float]}] per glow track of the act playing
var _glow_cache: Dictionary = {}   # part prefix -> [StandardMaterial3D]
var _halos: Dictionary = {}        # a lit material -> the halos' ShaderMaterials round its surfaces (_setup_halos)
var _beams: Dictionary = {}        # a lit material of a part made of light -> the meshes it lights (_setup_beams)
var _beam_lit: Dictionary = {}     # a beam's lit material -> whether it was lit as the machine was lost (its gutter)
var _standing: Dictionary = {}     # a lit material -> the multiple of its rest light it never falls under (_setup_standing)
var _halo_grow := 0.0              # how far a halo stands out on this model (_setup_halos), for hot parts hung later (wear_hot)
var _flashes: Array = []           # [{mats, base, t, peak}] a weapon's fire flaring (flash), a bead as its needle leaves (emit)
var dead := false                  # the machine is lost: no acts, its lit parts dark (kill)
var idles := true                  # whether it plays its own acts as it stands: a machine stood down between operations plays none (a campaign's place)
var running := true                # whether its fans and rotors turn: stood down they run down over SPIN_STOP, and run up again as fast
var halo_skip: Array = []          # lit parts that wear no halo, set before setup: a booster burning as a plume (MechView3D)
var _gutter := -1.0                # seconds into its lit parts guttering out (kill); negative when not
var _gutter_mats: Array = []       # [material, its light as its gutter starts, its paint at rest, when its gutter starts, whether it has] for every lit part, as the kill found them
var _gutter_end := 0.0             # when the last lit part has guttered out, seconds after the kill
var _death_lift := 0.0             # what holds a dying machine's lowest point on its floor every frame of its fall (y up, the body's parent's frame)
var _impact := -1.0                # seconds since its death landed, for the landing's beat; negative before and after
var _impact_k := 1.0               # how hard that landing is: its death's own impact, laid on the hop and the rock
var _size := -1.0                  # the model's longest side, measured once (_model_size), for the jolt
var _collapse := -1.0              # seconds since a lost machine was killed, for its slump (kill); negative while standing
var _centroids: Dictionary = {}     # mesh -> [its vertex centroid, its vertex count] (_centroid_of)
var _hulls: Dictionary = {}         # mesh -> the corners of its convex hull, in its own frame (_hull_of)
var _verts: Dictionary = {}         # mesh -> its vertices, each once, in its own frame (_verts_of)
var airborne := false              # a flyer or a hover (the view sets it): lost, it comes down onto its lowest point rather than sinking on its limbs
var collapse_floor := 0.0          # the floor a lost machine's slump keeps to, in its own frame: an airborne one's lowest point standing, where the view lands it (MechView3D.lose)
var _spin_k := 1.0                 # how much of its turn every spinner keeps: running down to nothing as a lost machine dies
var _fire_turn: Dictionary = {}    # a fixed component -> how many times it has fired, so its slices take turns (fire_slice)
var _flares: Array = []            # [{node, mat, look, t}] a muzzle flare on its look's beat (fire_flare)
var _aim: Dictionary = {}          # {joint (or BODY), deg, hold, t}: the turn onto a target (aim)
var _held_aim: Dictionary = {}     # joint -> {deg, cur, k, on}: a joint held on a bearing for as long as it is asked (hold_aim)
const HOLD_EASE := 5.0             # how fast a held aim comes on, follows its bearing and lets go, a share a second
var fires: Dictionary = {}         # a fixed component -> {act, from, to[, blow]} or a list of them taking turns: the slices of acts that are its firing (the sidecar's `fires`)
var hidden_fire: Dictionary = {}   # {act, from, to[, blow]}: the slice every weapon on a hidden mount fires with (the sidecar's `hidden_fire`: the Cottonmouth's drum, fire_hidden)
var aims: Dictionary = {}          # a fixed component -> the joint that turns to aim it, when no waist does (the sidecar's `aims`)
var emitters: Dictionary = {}      # a status -> the lit parts it leaves the machine from, taking turns (the sidecar's `emitters`: the Echidna's beads, emit)
var _emitted: Dictionary = {}      # a status -> how many times it has left, so its parts take turns (emit)
var pivots := false                # the whole machine turns on the spot to aim (the sidecar's `pivots`: a tank's tracks, a castered chassis)
var _until := -1.0                 # where a firing slice playing now ends (fire_act); below nought, the act's own end
var _body_act_rot := Vector3.ZERO  # the act's body track, degrees (pitch, yaw, roll)
var _body_act_slide := Vector3.ZERO
var _body_move_rot := Vector3.ZERO # the gait's body: bob, rock, bank
var _body_move_slide := Vector3.ZERO
var _gait_rot: Dictionary = {}     # joint -> degrees from the gait (cycles, wheels, steering, holds)
var _gait_slide: Dictionary = {}
var _dist := 0.0                   # model units travelled since setup (wheels and strides read it)
var _speed := 0.0                  # model units a second, smoothed
var _blend := 0.0                  # 0 standing, 1 moving: the gait's weight
var _square: Dictionary = {}       # squaring up as it stops (_square_up): {"t", "limbs": [{trio, joints, high, lock, goal, at, dur, top, fold, aloft}], "frozen": {joint: [degrees, slide]}, "stood", "rest": the body's turn as it stopped and at rest}
var _square_plans: Dictionary = {} # "main", "start" for the gait it starts and stops in, or "turn" for the option it turns on the spot by -> the limbs it squares up on (_square_plan)
var _square_starts: Dictionary = {} # the same keys -> the phase of its cycle a walker sets off at, its feet nearest where they stand at rest
var _square_flies: Dictionary = {} # the same keys -> whether some phase of its cycle has no foot down (a run's flight: _runs)
var _square_stops: Dictionary = {} # the same keys -> the phases of its cycle a walker stops at, its feet together nearest where they stand at rest (drive)
var _stop_at := NAN                # the phase its planned stop ends on, counted on from its stride's start (drive)
var _speed_was := 0.0              # the speed the last frame was driven at (drive: a run's stride shortens only as it falls)
var _stride_k := 1.0               # the share of its stride a run's travel carries (drive), 1 for any other gait: how high its swing lifts
var _ahead: Array = []              # the way ahead its driver gave it this frame (drive, _ahead_at)
var _cycle_rate := 0.0             # the rate its stride goes at, in model units a second (drive): the travel and a step round on the spot
var _rounding := false             # a run, or a walker on turning ankles, turning on the spot this frame (drive): it steps round a foot at a time (_planting)
var _rounded := false              # it has stepped round on the spot since it last set off (drive): its stride has its feet nowhere, and it sets off as from standing
var _plants: Dictionary = {}       # planting as it walks (_planting): {"key": the plan's, "limbs": [{"corr", "lock", "drop", "short", "step", "off", "from", "to", "from_at", "lift"} a limb], "rot"}
var _unsquare: Dictionary = {}     # joint -> [degrees, slide] the squaring had it at as a move cut it short, giving way over SQUARE_CUT
var _unsquare_t := -1.0            # seconds into that, negative when not
var _accel := 0.0                  # the smoothed change of speed, for the rock
var _bank := 0.0                   # degrees of roll into the turn, eased
var _aim_was := 0.0                # the travel's heading off its facing a frame ago (drive's aim),
var _path_turn := 0.0              # the rate its path turns at, radians a second, eased as its bank is,
var _turn_eased := 0.0             # and its own turn eased alike: the share of its turn its path makes is the one over the other
var _tilt := Vector2.ZERO          # degrees of (pitch, roll) toward the travel, a helicopter's, eased
var _steer: Dictionary = {}        # joint -> degrees a steered joint has turned with the turn, eased
var _drift := 0.0                  # model units the body sits off its path, right positive, eased (the slide)
var _tread_mats: Array = []        # [[StandardMaterial3D, base uv offset]] the treads scroll
var _move_glow: Array = []         # [[StandardMaterial3D, base]] the boosters brighten
var _current: Dictionary = {}      # the act playing, or empty
var _curves: Dictionary = {}       # the act playing as curves: joint -> curve, BODY -> curve
var _t := 0.0                      # time into the act playing
var _wait := 0.0                   # seconds until the next act starts
var _rng := RandomNumberGenerator.new()
var _wait_budget := 0.0            # what is left of this tick's share of the gap (WAIT_TICK_MAX)
static var _opening: Dictionary = {}   # place -> the msec clock when the last machine set up there opens (its first act)
var heft := HEFT_DEFAULT           # seconds: how long a joint or the body takes to catch up with what the pilot asks (the sidecar's `move.heft`)
var place: String = ""             # where this machine stands, "map" or "skirmish": an act may be for one of them only (its `places`); empty plays them all
var _act_heft := HEFT_DEFAULT      # the heft while the act playing asks for its own (a blow sharper than the machine's weight)
var top_speed := MOVE_REF_SPEED    # model units a second at this machine's full speed on the map (map_speed; the debug drive's pace)
var _want_rot: Dictionary = {}     # joint -> degrees the act asks for now; the servos chase it into _act_rot
var _want_slide: Dictionary = {}
var _body_want_rot := Vector3.ZERO
var _body_want_slide := Vector3.ZERO
var _servo: Dictionary = {}        # joint (or BODY) -> [rot, rot speed, slide, slide speed]: where each part is and how fast it moves
var _spin: Dictionary = {}         # the gait's wheels: an act turns them directly, never through a servo (a spin never unwinds)
var _gait_curves: Dictionary = {}  # the gait's cycles as curves: joint -> curve, BODY -> curve

const BODY := "@body"


## The sidecar of a model, or an empty dictionary when it has none. Each is parsed once and kept,
## read-only all the way down, for the game's life: a model is built from it by many readers (the rig, the fit, the pins, the flares, the map's beams and
## launches), and the Macaque's, about 2.3 MB with its forms, took 35 ms a parse on the desk, so a
## build that read it a dozen times took half a second (Ryan, 5 December: tapping the Macaque, and
## its codex, slow beside every other machine). A reader that would change what it gets copies it.
static var _sidecars: Dictionary = {}

static func load_sidecar(model_id: String) -> Dictionary:
	if _sidecars.has(model_id):
		return _sidecars[model_id]
	var path := "res://art/models/%s.rig.json" % model_id
	var side: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			side = parsed
	_freeze(side)
	_sidecars[model_id] = side
	return side


## Read-only down to a track's keys: a key, a row of plain numbers, is left as it is, since locking
## the Macaque's twenty thousand one by one cost twice its parse (5 December).
static func _freeze(v: Variant) -> void:
	if v is Dictionary:
		for k in v:
			_freeze(v[k])
		(v as Dictionary).make_read_only()
	elif v is Array:
		var a: Array = v
		if not a.is_empty() and (a[0] is float or a[0] is int):
			return
		if a.is_empty() or not (a[0] is Array and not (a[0] as Array).is_empty() and ((a[0] as Array)[0] is float or (a[0] as Array)[0] is int)):
			for x in a:
				_freeze(x)
		a.make_read_only()


## What a node name in the model means: ["joint", "shoulder_l"], ["hp", 1], or [] for a part.
## Godot's importer may append a suffix to keep names unique; the tag survives that.
static func parse_tag(node_name: String) -> Array:
	if node_name.begins_with("joint_") and node_name.length() > 6:
		return ["joint", node_name.substr(6)]
	if node_name.begins_with("hp_"):
		var rest := node_name.substr(3)
		var digits := ""
		for ch in rest:
			if ch.is_valid_int():
				digits += ch
			else:
				break
		if not digits.is_empty():
			return ["hp", int(digits)]
	return []


## The axis a joint turns about when the sidecar names none: a turret, a caster, a steering
## knuckle, a head or a sensor about up; anything else about the axle line (lowforge's rule).
static func axis_for(name: String) -> String:
	for prefix in ["turret", "caster", "steer", "head", "sensor"]:
		if name.begins_with(prefix):
			return "yaw"
	return "pitch"


## The node-space direction of an authored axis: pitch is the node's x, yaw its y, roll its
## -z (Blender's forward came through as -z).
static func axis_vector(axis: String) -> Vector3:
	match axis:
		"yaw":
			return Vector3(0.0, 1.0, 0.0)
		"roll":
			return Vector3(0.0, 0.0, -1.0)
	return Vector3(1.0, 0.0, 0.0)


## Authored degrees (pitch, yaw, roll) as the node's Euler offset in radians.
static func euler_of(deg: Vector3) -> Vector3:
	return Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), -deg_to_rad(deg.z))


## An authored slide (dx right, dy forward, dz up) as the node's offset.
static func offset_of(slide: Vector3) -> Vector3:
	return Vector3(slide.x, slide.z, -slide.y)


## Degrees clamped to a joint's limits: {"pitch": [lo, hi], "yaw": [...], "roll": [...]},
## an axis without a pair left free.
static func clamp_degrees(deg: Vector3, limits: Dictionary) -> Vector3:
	var out := deg
	for i in range(3):
		var axis: String = ["pitch", "yaw", "roll"][i]
		if limits.has(axis) and limits[axis] is Array and (limits[axis] as Array).size() == 2:
			out[i] = clampf(out[i], float(limits[axis][0]), float(limits[axis][1]))
	return out


## An act's keys as a curve: each key is [t, v1, v2, ...]; the track rests (every value
## zero) at time 0 and again at `duration` unless a key is authored there, so an act always
## returns the machine to its pose. "smooth" runs a monotone cubic through the keys (Ryan, 4
## October, the third pass: a part passing a key on its way keeps its speed through it, so
## only a turn or a hold stops it, and nothing overshoots a key); "linear" runs straight
## between them (a wheel spinning). Sample it with curve_at.
static func curve(keys: Array, duration: float, ease: String = "smooth") -> Dictionary:
	var width := 1
	for k in keys:
		width = maxi(width, (k as Array).size())
	var zero: Array = []
	for i in range(width):
		zero.append(0.0)
	var pts: Array = []
	if keys.is_empty() or float(keys[0][0]) > 0.0:
		pts.append(zero.duplicate())
	for k in keys:
		var row: Array = (k as Array).duplicate()
		while row.size() < width:
			row.append(0.0)
		pts.append(row)
	if float(pts[pts.size() - 1][0]) < duration:
		var end := zero.duplicate()
		end[0] = duration
		pts.append(end)
	return _through(pts, ease)


## Cyclic keys over a phase of 0 to 1 as a curve: the track wraps, so a key at 1 is the key
## at 0 unless that one is authored too, and the curve runs through the wrap without a stop.
static func cycle_curve(keys: Array, ease: String = "smooth") -> Dictionary:
	if keys.is_empty():
		return {}
	var rows: Array = []
	var at := {}
	for k in keys:
		var row: Array = (k as Array).duplicate()
		row[0] = float(row[0])
		if row[0] < 1.0:
			rows.append(row)
			at[snappedf(row[0], 0.0001)] = true
	for k in keys:
		var row: Array = (k as Array).duplicate()
		row[0] = float(row[0])
		if row[0] >= 1.0 and not at.has(snappedf(row[0] - 1.0, 0.0001)):
			row[0] -= 1.0
			rows.append(row)
	rows.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var width := 1
	for r in rows:
		width = maxi(width, (r as Array).size())
	for r in rows:
		while (r as Array).size() < width:
			(r as Array).append(0.0)
	# Two keys of the cycle before and two after, so every key inside a stride has neighbours
	# on both sides and its slope is the cycle's own.
	var n := rows.size()
	var pts: Array = []
	for i in range(-2, n + 2):
		var row: Array = (rows[posmod(i, n)] as Array).duplicate()
		row[0] = float(row[0]) + float(floori(float(i) / n))
		pts.append(row)
	return _through(pts, ease)


## The slopes of a monotone cubic through `pts` ([t, v...] rows in time order): zero at a
## turn, a hold and the two ends, the weighted harmonic mean of the neighbouring secants
## where the track runs on through a key (Fritsch and Butland).
static func _through(pts: Array, ease: String) -> Dictionary:
	var n := pts.size()
	var width := (pts[0] as Array).size() - 1
	var times := PackedFloat64Array()
	var vals: Array = []
	var slopes: Array = []
	for p in pts:
		times.append(float(p[0]))
		var v := PackedFloat64Array()
		for j in range(1, width + 1):
			v.append(float(p[j]))
		vals.append(v)
	var linear := ease == "linear"
	for i in range(n):
		var m := PackedFloat64Array()
		m.resize(width)
		if not linear and i > 0 and i < n - 1:
			var h0 := times[i] - times[i - 1]
			var h1 := times[i + 1] - times[i]
			for j in range(width):
				if h0 <= 0.0 or h1 <= 0.0:
					continue
				var d0: float = (float(vals[i][j]) - float(vals[i - 1][j])) / h0
				var d1: float = (float(vals[i + 1][j]) - float(vals[i][j])) / h1
				if d0 * d1 <= 0.0:
					continue
				var w0 := 2.0 * h1 + h0
				var w1 := h1 + 2.0 * h0
				m[j] = (w0 + w1) / (w0 / d0 + w1 / d1)
		slopes.append(m)
	if ease == "fall" and n >= 2 and times[n - 1] > times[n - 2]:
		# A fall arrives at speed: its last key's slope a multiple of its last stretch's.
		var h := times[n - 1] - times[n - 2]
		var end := PackedFloat64Array()
		end.resize(width)
		for j in range(width):
			end[j] = FALL_HIT * (float(vals[n - 1][j]) - float(vals[n - 2][j])) / h
		slopes[n - 1] = end
	return {"t": times, "v": vals, "m": slopes, "linear": linear, "width": width}


## A curve's values at time `t`, held at its first and last keys outside them.
static func curve_at(c: Dictionary, t: float) -> Array:
	var out: Array = []
	if c.is_empty():
		return out
	var times: PackedFloat64Array = c["t"]
	var vals: Array = c["v"]
	var width := int(c["width"])
	var n := times.size()
	var row: PackedFloat64Array
	if t <= times[0]:
		row = vals[0]
	elif t >= times[n - 1]:
		row = vals[n - 1]
	else:
		var i := clampi(times.bsearch(t, false) - 1, 0, n - 2)
		var h := times[i + 1] - times[i]
		var u := 1.0 if h <= 0.0 else (t - times[i]) / h
		var a: PackedFloat64Array = vals[i]
		var b: PackedFloat64Array = vals[i + 1]
		if bool(c["linear"]):
			for j in range(width):
				out.append(lerpf(a[j], b[j], u))
			return out
		var ma: PackedFloat64Array = c["m"][i]
		var mb: PackedFloat64Array = c["m"][i + 1]
		var u2 := u * u
		var u3 := u2 * u
		var h00 := 2.0 * u3 - 3.0 * u2 + 1.0
		var h10 := u3 - 2.0 * u2 + u
		var h01 := -2.0 * u3 + 3.0 * u2
		var h11 := u3 - u2
		for j in range(width):
			out.append(h00 * a[j] + h10 * h * ma[j] + h01 * b[j] + h11 * h * mb[j])
		return out
	for j in range(width):
		out.append(row[j])
	return out


## Keys sampled at `t` (the curve through them, at once): for one look, not a frame loop.
static func sample(keys: Array, t: float, duration: float, ease: String = "smooth") -> Array:
	return curve_at(curve(keys, duration, ease), t)


## A machine's full speed on the map in its own model units a second: the map fits it to
## `fit` hex widths at its widest (Map3D.fit_for, by its class by mass) and a step at full
## speed takes the map's pace for its move (BattleMapView.mech_seconds_per_hex). What the
## debug drive and the hangar's Walk run at, so a stride is seen at the pace the map gives
## it: the smaller a machine is drawn, the more of itself a hex is, the more strides it takes.
static func map_speed(widest: float, movespeed: int, fit: float) -> float:
	var step := sqrt(3.0) * widest / (2.0 * maxf(0.01, fit))
	return step / BattleMapView.mech_seconds_per_hex(float(movespeed))


## Move by `g` from now on: the sidecar's gait (setup does this) or one of its options, for a
## tool or a page judging one running (tools/gait_clip.gd).
func use_gait(g: Dictionary) -> void:
	gait = g
	_spin = {}
	for name in gait.get("wheels", {}).keys():
		_spin[name] = true
	_gait_curves = _cycle_curves(gait)
	_square_plans = {}
	_pivot_plans = {}
	_pivot_joints = {}
	_square_starts = {}
	_square_flies = {}
	_square_stops = {}
	_plants = {}
	_square = {}
	_unsquare = {}
	_unsquare_t = -1.0
	# A gait may start and stop in another (Ryan, 7 October, the nineteenth notes: the
	# Clydesdale took off straight into its gallop): `start` names one of the options, moved by
	# wholly under `below` of its full speed, by its own gait over `full`, crossfading between.
	# Its handoff (the twenty-second notes) sets it off in that gait at `from` and plays the
	# stride it changes in, worked out foot by foot over `length` units, into its own at `to`.
	_start_gait = {}
	_main_offset = 0.0
	_start_offset = 0.0
	_handing = false
	var st: Variant = gait.get("start", {})
	if st is Dictionary and gait_options.get(str(st.get("option", "")), null) is Dictionary:
		var opt: Dictionary = gait_options[str(st["option"])]
		_start_gait = {"gait": opt, "curves": _cycle_curves(opt), "below": float(st.get("below", 0.3)), "full": float(st.get("full", 0.8))}
		var h: Variant = st.get("handoff", {})
		if h is Dictionary and float((h as Dictionary).get("length", 0.0)) > 0.0:
			var change := {"stride": float(h["length"]), "ease": "linear", "tracks": h.get("tracks", {}), "body": h.get("body", [])}
			change["curves"] = _once_curves(change)
			_start_gait["from"] = float(h.get("from", 0.0))
			_start_gait["to"] = float(h.get("to", 0.0))
			_start_gait["handoff"] = change
	# Its takeoff and its landing (TAKEOFF_FADE), and the option it steps round in on the spot.
	_takeoff = _stride(gait.get("takeoff", {}))
	_landing = _stride(gait.get("landing", {}))
	_off = -1.0
	_landed = 1.0
	_turn_blend = 0.0
	_pivot_hold = gait.get("pivot", {})
	_pivot_body = gait.get("pivot_body", [])
	_pivot_up = 0.0
	_pivot_share = {}
	_pivot_swing = {}
	_turn_gait = {}
	var turn_option: Variant = gait_options.get(str(gait.get("turn", "")), null)
	if turn_option is Dictionary:
		_turn_gait = {"gait": turn_option, "curves": _cycle_curves(turn_option)}


## The cyclic curves of a gait's tracks and body.
func _cycle_curves(g: Dictionary) -> Dictionary:
	var out := {}
	var ease := str(g.get("ease", "smooth"))
	var cycles: Dictionary = g.get("tracks", {})
	for name in cycles.keys():
		out[name] = cycle_curve((cycles[name] as Dictionary).get("keys", []), ease)
	if not g.get("body", []).is_empty():
		out[BODY] = cycle_curve(g["body"], ease)
	return out


## A stride played once over its length in model units (a takeoff, a landing): its tracks and its
## body as curves over 0 to 1, straight between its dense keys, and its light ("glow", keys of an
## offset over the rest of the gait's glowing parts, as the gait's own `k` is); {} for none.
func _stride(spec: Variant) -> Dictionary:
	if not (spec is Dictionary) or float((spec as Dictionary).get("length", 0.0)) <= 0.0:
		return {}
	var s: Dictionary = spec
	var out := {"length": float(s["length"]), "curves": _once_curves(s)}
	if not (s.get("glow", []) as Array).is_empty():
		out["glow"] = curve(s["glow"], 1.0, "linear")
	return out


## The stride a gait changes in as curves: once through, its first key the start gait's pose
## and its last the gait's own, never wrapping (cycle_curve would read its end as its start).
func _once_curves(g: Dictionary) -> Dictionary:
	var out := {}
	var tracks: Dictionary = g.get("tracks", {})
	for name in tracks.keys():
		out[name] = curve((tracks[name] as Dictionary).get("keys", []), 1.0, "linear")
	if not g.get("body", []).is_empty():
		out[BODY] = curve(g["body"], 1.0, "linear")
	return out


## Read the model's tags and its sidecar. Call once the materials are applied (the glows
## look for the lit surfaces) and before anything moves; `phase` seeds this instance's
## clock so two machines of one kind never act in step.
func setup(root: Node3D, model_id: String, body_node: Node3D = null, phase: int = -1) -> void:
	model = root
	body = body_node if body_node != null else root
	joints.clear()
	hardpoints.clear()
	_rest.clear()
	_rest_pos.clear()
	_collect(root)
	var side := load_sidecar(model_id)
	meta = {}
	var sm: Dictionary = side.get("joints", {})
	for name in joints.keys():
		var m: Dictionary = sm.get(name, {})
		meta[name] = {
			"axis": str(m.get("axis", axis_for(name))),
			"limits": m.get("limits", {}),
			"swing": bool(m.get("swing", str(name).begins_with("shoulder"))),
			"parent": str(m.get("parent", "")),
			"slide": m.get("slide", []),   # a joint that only runs along its line (a gun in a port): that line, model axes
			"radial": m.has("heading"),   # laid at a heading about up at rest: a radial limb's (lowforge's _radial), its root sweeping it round
		}
	acts = []
	for a in side.get("acts", []):
		if a is Dictionary and a.has("name"):
			acts.append(a)
	move = side.get("move", {})
	heft = float(move.get("heft", HEFT_DEFAULT))
	gait_options = side.get("gait_options", {}) if side.get("gait_options", {}) is Dictionary else {}
	spinners = {}
	_spun = {}
	var sp: Dictionary = side.get("spin", {}) if side.get("spin", {}) is Dictionary else {}
	for name in sp.keys():
		if joints.has(name) and sp[name] is Array and (sp[name] as Array).size() >= 2:
			spinners[name] = [float(sp[name][0]), float(sp[name][1])]
			_spun[name] = 0.0
	spin_steps = {}
	_locked.clear()
	var ss: Dictionary = side.get("spin_step", {}) if side.get("spin_step", {}) is Dictionary else {}
	for name in ss.keys():
		if spinners.has(name) and float(ss[name]) > 0.0:
			spin_steps[name] = float(ss[name])
	held_spins = {}
	_held_on.clear()
	_held_speed.clear()
	var hs: Dictionary = side.get("spin_held", {}) if side.get("spin_held", {}) is Dictionary else {}
	for status in hs.keys():
		if not (hs[status] is Dictionary):
			continue
		var turned := {}
		for jn in (hs[status] as Dictionary).keys():
			if joints.has(jn):
				turned[jn] = float(hs[status][jn])
				_spun[jn] = float(_spun.get(jn, 0.0))
				_held_speed[jn] = 0.0
		if not turned.is_empty():
			held_spins[str(status)] = turned
			_held_on[str(status)] = false
	spin_debug = OS.get_environment("RIFTGATE_SPIN_DEBUG") == "1"
	_spin_debug_t = 0.0
	use_gait(side.get("gait", {}) if side.get("gait", {}) is Dictionary else {})
	fires = side.get("fires", {}) if side.get("fires", {}) is Dictionary else {}
	hidden_fire = side.get("hidden_fire", {}) if side.get("hidden_fire", {}) is Dictionary else {}
	aims = side.get("aims", {}) if side.get("aims", {}) is Dictionary else {}
	emitters = side.get("emitters", {}) if side.get("emitters", {}) is Dictionary else {}
	pivots = bool(side.get("pivots", false))
	_body_rest_pos = body.position
	_body_rest_rot = body.rotation
	_rng.seed = hash(model_id) ^ (randi() if phase < 0 else phase * 7919)
	debug = OS.get_environment("RIFTGATE_ACTS_DEBUG")
	debug_stop = OS.get_environment("RIFTGATE_MOVE_DEBUG") == "stop"
	debug_move = OS.get_environment("RIFTGATE_MOVE_DEBUG") == "1" or debug_stop
	_debug_path = null
	_debug_t = 0.0
	_wait = GAP_DEBUG if not debug.is_empty() else _first_wait()
	_glow_cache.clear()
	_tread_mats = []
	_move_glow = []
	_dist = 0.0
	_speed = 0.0
	_speed_was = 0.0
	_stride_k = 1.0
	_cycle_rate = 0.0
	_blend = 0.0
	_accel = 0.0
	_bank = 0.0
	_aim_was = 0.0
	_path_turn = 0.0
	_turn_eased = 0.0
	_tilt = Vector2.ZERO
	_steer.clear()
	_travel = 0.0
	_handing = false
	_drift = 0.0
	_current = {}
	_curves = {}
	_want_rot.clear()
	_want_slide.clear()
	_body_want_rot = Vector3.ZERO
	_body_want_slide = Vector3.ZERO
	_servo.clear()
	_act_rot.clear()
	_act_slide.clear()
	_gait_rot.clear()
	_gait_slide.clear()
	var treads: Dictionary = gait.get("treads", {})
	for part in treads.get("parts", []):
		_tread_named(root, str(part))
	var mg: Dictionary = gait.get("glow", {})
	for part in mg.get("parts", []):
		for m in _lit_materials(str(part)):
			_move_glow.append([m, _rest_of(m)])
	_setup_forms(side.get("forms", {}) if side.get("forms", {}) is Dictionary else {})
	var death_pose = side.get("death", {})
	_own_death = {}
	_form_death = false
	if death_pose is Dictionary and not (death_pose as Dictionary).is_empty():
		_own_death = _form_entry(death_pose)
		forms[DEATH] = _own_death   # held only once lost (kill), never by a status
		_form_on[DEATH] = false
		_form_t[DEATH] = 0.0
	_setup_halos(side)
	_setup_beams(side)
	_setup_standing(side)
	_setup_counts(side.get("counts", []))
	_setup_heat_glow(side.get("heat_glow", {}))
	_setup_ajar(side.get("ajar", {}) if side.get("ajar", {}) is Dictionary else {})
	_pose()   # the rest it stands in, ajar included, before anything moves


## The ajar pose a sidecar names (ajar, above): its joints' offsets, and how far the acts swing
## each, which the offset gives way to.
func _setup_ajar(aj: Dictionary) -> void:
	ajar = {}
	_ajar_span = {}
	ajar_unless = str(aj.get("unless", ""))
	var js: Dictionary = aj.get("joints", {}) if aj.get("joints", {}) is Dictionary else {}
	for jn in js.keys():
		if not joints.has(jn) or not (js[jn] is Array) or (js[jn] as Array).size() < 3:
			continue
		var v: Array = js[jn]
		ajar[jn] = [Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])) if v.size() >= 6 else Vector3.ZERO]
		var rot := Vector3.ZERO
		var sl := Vector3.ZERO
		for a in acts:
			for row in (a.get("tracks", {}) as Dictionary).get(jn, []):
				for i in range(3):
					if row.size() > 1 + i and absf(float(row[1 + i])) > absf(rot[i]):
						rot[i] = float(row[1 + i])
					if row.size() > 4 + i and absf(float(row[4 + i])) > absf(sl[i]):
						sl[i] = float(row[4 + i])
		_ajar_span[jn] = [rot, sl]


## Where joint `jn` stands at rest, the ajar pose in (ajar_open's share of it).
## A joint's position on its parent as the model was built (MechView3D.seat_px reads where a seat
## rests whatever the joint is doing now).
func rest_position(jn: String) -> Vector3:
	return _rest_pos.get(jn, Vector3.ZERO)


func home_position(jn: String) -> Vector3:
	var slide: Vector3 = (ajar[jn][1] as Vector3) * ajar_open() if ajar.has(jn) else Vector3.ZERO
	return _rest_pos[jn] + offset_of(slide)


## The ajar offset `off` on a joint whose acts swing it `span` and swing it `now`: whole at rest, nil
## once an act has it at its furthest.
static func ajar_share(off: Vector3, span: Vector3, now: Vector3) -> Vector3:
	var out := off
	for i in range(3):
		if span[i] != 0.0:
			out[i] *= clampf(1.0 - now[i] / span[i], 0.0, 1.0)
	return out


## How far the ajar pose stands in, 1 open to 0 shut: the form it waits on, turned in, shuts it.
func ajar_open() -> float:
	if ajar.is_empty():
		return 0.0
	if ajar_unless.is_empty() or not forms.has(ajar_unless):
		return 1.0
	return 1.0 - clampf(float(_form_t[ajar_unless]) / float(forms[ajar_unless]["duration"]), 0.0, 1.0)


## The forms a sidecar names, ready to hold: their tracks as curves over their turn, and
## their lit parts with the light each has at rest.
func _setup_forms(fs: Dictionary) -> void:
	forms = {}
	_form_on.clear()
	_form_t.clear()
	_form_rot.clear()
	_form_slide.clear()
	_form_debug_t = 0.0
	var seal := OS.get_environment("RIFTGATE_SEAL_DEBUG")
	form_debug = seal == "1" or (seal.is_valid_float() and float(seal) > 1.0)
	_form_debug_period = float(seal) if seal.is_valid_float() and float(seal) > 1.0 else FORM_DEBUG_PERIOD   # RIFTGATE_SEAL_DEBUG=6: each form held six seconds (the Macaque's stances, with their own acts)
	for name in fs.keys():
		forms[name] = _form_entry(fs[name])
		_form_on[name] = false
		_form_t[name] = 0.0
	_form_body_rot = Vector3.ZERO
	_form_body_slide = Vector3.ZERO


## One form as the rig holds it: its tracks and body as curves over its turn, its lit parts with the
## light each has at rest, the acts it plays while held.
func _form_entry(f: Dictionary) -> Dictionary:
	var duration := maxf(0.01, float(f.get("duration", 0.6)))
	var ease := str(f.get("ease", "smooth"))
	var curves := {}
	var tracks: Dictionary = f.get("tracks", {})
	for jn in tracks.keys():
		if joints.has(jn):
			curves[jn] = curve(tracks[jn], duration, ease)
	if not (f.get("body", []) as Array).is_empty():
		curves[BODY] = curve(f["body"], duration, ease)
	var glow: Array = []
	var glow_keys: Array = []   # [material, its light at rest, its keys' curve]: a light keyed over the turn (the dying Polar Bear's vents)
	for g in f.get("glow", []):
		var keyed := not (g.get("keys", []) as Array).is_empty()
		for part in g.get("parts", []):
			for m in _lit_materials(str(part)):
				if keyed:
					glow_keys.append([m, _rest_of(m), curve(g["keys"], duration, "smooth")])
				else:
					glow.append([m, _rest_of(m), float(g.get("k", -1.0))])
	var own: Array = []
	for a in f.get("acts", []):
		if a is Dictionary and a.has("name"):
			own.append(a)
	var hang: Array = []
	for jn in f.get("hang", []):
		if joints.has(str(jn)):
			hang.append(str(jn))
	var plant: Array = []   # [joint, from, to]: a foot that stays where it stands over that stretch of a death
	for p in f.get("plant", []):
		var row: Array = p if p is Array else [p]
		if not row.is_empty() and joints.has(str(row[0])):
			plant.append([str(row[0]), float(row[1]) if row.size() > 1 else 0.0, float(row[2]) if row.size() > 2 else duration])
	var releases: Array = []   # the forms it lets go as it is held (set_form)
	for r in f.get("releases", []):
		releases.append(str(r))
	var entry := {"duration": duration, "curves": curves, "glow": glow, "glow_keys": glow_keys, "acts": own, "hang": hang, "ease": ease,
		"plant": plant, "shift": {}, "topple": [], "base_duration": duration, "raw_body": (f.get("body", []) as Array).duplicate(true),
		"releases": releases, "impact": maxf(0.0, float(f.get("impact", 1.0))), "buried": bool(f.get("buried", false))}
	# A death of the form's own (the Macaque's stances: it takes a knee from whichever it stands in),
	# played in place of the model's when the machine is lost holding the form (kill).
	if f.get("death") is Dictionary and not (f["death"] as Dictionary).is_empty():
		entry["death"] = _form_entry(f["death"])
	return entry


## Hold a form or let it go: it turns in over its duration and back out the same way, from
## wherever it is (the Polar Bear seals: its guns sink, its ports shut and it hunkers down; it
## opens in the reverse). While a form turns no act starts, and one playing stops: held, the
## machine plays the form's own acts, from its held pose (Ryan, 29 October: sealed, "the
## animations set shouldn't be the same"), or else its own, less any that moves a joint the
## form keeps. Held, it lets go the forms it releases (the Mole's Burrowed, its Drill Out: the
## drill docks as it digs), as the statuses would end.
func set_form(name: String, on: bool) -> void:
	if dead or name == DEATH:
		return   # a lost machine's forms stay as they were, and its death pose is kill()'s alone
	if not forms.has(name):
		return
	# A form asked while a firing slice plays waits for the slice to land, never cutting it (the
	# Mole's drill launches from the burrow, then it comes up with its bore empty: the spend lays
	# both statuses at once); an idle act is cut as ever.
	if _until >= 0.0 and not _current.is_empty():
		if bool(_form_on[name]) == on:
			_form_after.erase(name)
		else:
			_form_after[name] = on
		return
	if bool(_form_on[name]) == on:
		return
	_form_on[name] = on
	if on:
		for other in forms[name].get("releases", []):
			if forms.has(other):
				_form_on[other] = false
	if not _current.is_empty():
		_end_act()


## Whether a form is held (or on its way in).
func form_held(name: String) -> bool:
	return bool(_form_on.get(name, false))


## The forms named for an offhand's slot (the Macaque's armament: offhand_rifle, offhand_sword,
## offhand_shield), held while the offhand's form up is in that slot.
const OFFHAND_FORM := "offhand_"


## Whether a machine holds the form of this name: the status of the same name, at the count its
## form names (Effects.holds_form), or its offhand's armament in the slot the form names.
static func holds_form(u, name: String) -> bool:
	if Effects.holds_form(u, name):
		return true
	return name.begins_with(OFFHAND_FORM) and Effects.held_slot(u) == name.substr(OFFHAND_FORM.length())


## Hold a status's spin or let it go (the Cassowary's capacitor turns while it is Spun Up, Ryan,
## 2 November): the joints it names come up to speed and run down again over SPIN_HELD_EASE,
## stopping wherever they are. True when it changes.
func hold_spin(status: String, on: bool) -> bool:
	if not held_spins.has(status) or bool(_held_on[status]) == on:
		return false
	_held_on[status] = on
	return true


## Whether a status's spin is held.
func spin_held(status: String) -> bool:
	return bool(_held_on.get(status, false))


## Ease every held spin's joints toward the speed their held statuses ask and turn them; true
## while any turns.
func _spins_held_step(delta: float) -> bool:
	var turning := false
	for jn in _held_speed.keys():
		var want := 0.0
		for status in held_spins.keys():
			if bool(_held_on[status]) and (held_spins[status] as Dictionary).has(jn):
				want += float(held_spins[status][jn])
		var v := want + (float(_held_speed[jn]) - want) * exp(-delta / SPIN_HELD_EASE)
		if absf(v - want) < 3.0:   # the exponential's tail, a creep, cut off
			v = want
		_held_speed[jn] = v
		if v != 0.0 and _spin_k > 0.0:
			_spun[jn] = fposmod(float(_spun.get(jn, 0.0)) + v * delta * _spin_k, 360.0)
			turning = true
	return turning


## The count displays a sidecar names, ready to light: each part's lit materials with their
## light at rest, and every part shown dark, nothing counted yet.
func _setup_counts(cs: Variant) -> void:
	count_displays = []
	count_debug = OS.get_environment("RIFTGATE_COUNT_DEBUG") == "1"
	_count_debug_t = 0.0
	if not (cs is Array):
		return
	for c in cs:
		if not (c is Dictionary) or not (c.get("parts", null) is Array) or (c["parts"] as Array).is_empty():
			continue
		var off := float(c.get("off", -0.85))
		var parts: Array = []
		var k: Array = []
		for part in c["parts"]:
			var lit: Array = []
			for m in _lit_materials(str(part)):
				lit.append([m, (m as StandardMaterial3D).emission_energy_multiplier])
			parts.append(lit)
			k.append(off)
		count_displays.append({"source": str(c.get("source", "")), "parts": parts, "on": float(c.get("on", 1.5)), "off": off,
			"flare": float(c.get("flare", 0.0)), "ahead": int(c.get("ahead", 0)), "n": -1, "k": k})
	_light_counts()


## Show the numbers the screen passes (COUNT_SOURCES: the Cassowary's capacitor reads
## `sustained_recoil`, a cell a stack) on the model's count displays: the first n parts lit, and a
## display's `ahead` more (the capacitor's one, for the hit to come: Ryan, 26 November, "either
## only 5, or that it has +1 to the current count", so its six cells are all lit when the next hit
## doubles), the rest dark. A number that falls flares every part of its display and lets them all
## go dark (the capacitor discharging on the hit that finds five, the one its Syntropy Cylinder
## doubles), its cells ahead lighting again; the first look shows its number as it stands. True
## when a display changes.
func show_counts(values: Dictionary) -> bool:
	var changed := false
	for d in count_displays:
		if not values.has(d["source"]):
			continue
		var size := (d["parts"] as Array).size()
		var n := clampi(int(values[d["source"]]) + int(d["ahead"]), 0, size)
		var was := int(d["n"])
		if n == was:
			continue
		if was < 0:
			for i in range(size):
				d["k"][i] = float(d["on"]) if i < n else float(d["off"])
		elif n < was and float(d["flare"]) > 0.0:
			for i in range(size):
				d["k"][i] = float(d["flare"])
		d["n"] = n
		changed = true
	if changed:
		_light_counts()
	return changed


## How many of a source's parts are lit now (its display's number; 0 before the first look).
func count_shown(source: String) -> int:
	for d in count_displays:
		if d["source"] == source:
			return maxi(0, int(d["n"]))
	return 0


## A display's part's light now, as an offset from its light at rest (`on` lit, `off` dark, its
## `flare` as a discharge begins).
func count_light(source: String, part: int) -> float:
	for d in count_displays:
		if d["source"] == source and part >= 0 and part < (d["k"] as Array).size():
			return float(d["k"][part])
	return 0.0


## Each part chases its light, quick to light and slower to fade (a flare dies away); true
## while any moves.
func _counts_step(delta: float) -> bool:
	var moving := false
	for d in count_displays:
		var n := maxi(0, int(d["n"]))
		for i in range((d["k"] as Array).size()):
			var want := float(d["on"]) if i < n else float(d["off"])
			var k := float(d["k"][i])
			if k == want:
				continue
			k = want + (k - want) * exp(-delta / (COUNT_RISE if want > k else COUNT_FALL))
			d["k"][i] = want if absf(k - want) < 0.05 else k   # the fade's tail, past seeing, cut off
			moving = true
	if moving:
		_light_counts()
	return moving


func _light_counts() -> void:
	for d in count_displays:
		for i in range((d["parts"] as Array).size()):
			for pair in d["parts"][i]:
				(pair[0] as StandardMaterial3D).emission_energy_multiplier = float(pair[1]) * light(1.0 + float(d["k"][i]))


## The heat glow a sidecar names (heat_glow, above), ready to light: one small tile of its own the
## parts' lit materials and their halos all wear, filled with the blend, its cold end to begin.
func _setup_heat_glow(hg: Variant) -> void:
	heat_glow = {}
	_heat_want = 0.0
	_heat_k = 0.0
	_heat_beat_t = 0.0
	heat_glow_debug = OS.get_environment("RIFTGATE_HEAT_GLOW_DEBUG") == "1"
	_heat_debug_t = 0.0
	if not (hg is Dictionary) or not (hg.get("parts", null) is Array) or (hg["parts"] as Array).is_empty():
		return
	var image := Image.create(2, 2, false, Image.FORMAT_RGB8)
	var cold := _tile_colour(hg.get("cold", []))
	var hot := _tile_colour(hg.get("hot", []))
	image.fill(cold)
	var tile := ImageTexture.create_from_image(image)
	var mats: Array = []
	for part in hg["parts"]:
		for m in _lit_materials(str(part)):
			var lit: StandardMaterial3D = m
			if lit.albedo_texture == lit.emission_texture:
				lit.albedo_texture = tile   # the lit role's paint is its light's tile (MechView3D.toon)
			lit.emission_texture = tile
			for h in _halos.get(lit, []):
				(h as ShaderMaterial).set_shader_parameter("tile", tile)
			mats.append([lit, float(_standing.get(lit, 1.0))])
	heat_glow = {"mats": mats, "cold": cold, "hot": hot, "image": image, "tile": tile}


## A tile's colour as the sidecar writes it ([r, g, b], the forge's even tile, as its pixels hold it).
static func _tile_colour(c: Variant) -> Color:
	if c is Array and (c as Array).size() >= 3:
		return Color(float(c[0]), float(c[1]), float(c[2]))
	return Color.BLACK


## Show the machine's heat over its maximum on its heat glow (past 1 overheated); true when it
## changes what the glow follows. A machine with none ignores it.
func show_heat(k: float) -> bool:
	if heat_glow.is_empty() or heat_glow_debug:
		return false
	k = maxf(0.0, k)
	if is_equal_approx(k, _heat_want):
		return false
	_heat_want = k
	return true


## Show a heat at once, the glow settled on it rather than following (a still's, a test's).
func settle_heat(k: float) -> void:
	show_heat(k)
	_heat_k = _heat_want
	heat_glow.erase("lit")
	_heat_glow_step(0.0)


## The gauge the heat glow shows now (its machine's heat over its maximum, following the last it was
## shown), its colour and its light over its rest, for the tests and the probes.
func heat_shown() -> float:
	return _heat_k


func heat_colour() -> Color:
	return (heat_glow["cold"] as Color).lerp(heat_glow["hot"], clampf(_heat_k, 0.0, 1.0)) if not heat_glow.is_empty() else Color.BLACK


func heat_light() -> float:
	var k := clampf(_heat_k, 0.0, 1.0)
	var light_k := 1.0 + (HEAT_GLOW_FULL - 1.0) * k
	var over := clampf((_heat_k - 1.0) * 4.0, 0.0, 1.0)   # the beat comes in as it passes the maximum
	if over > 0.0:
		light_k += HEAT_GLOW_BEAT * over * (0.5 + 0.5 * sin(TAU * HEAT_GLOW_HZ * _heat_beat_t))
	return light_k


## The heat glow follows its heat, quick to warm and as quick to cool, and beats while past the
## maximum: its tile takes the blend and its parts' standing light the gauge's, so an act's flare
## rises past it. A lost machine's lights are its gutter's, so it shows nothing then.
func _heat_glow_step(delta: float) -> void:
	if heat_glow.is_empty() or dead:
		return
	var was := _heat_k
	_heat_k = _heat_want + (_heat_k - _heat_want) * exp(-delta / HEAT_GLOW_EASE)
	if absf(_heat_k - _heat_want) < 0.002:
		_heat_k = _heat_want
	var beating := _heat_k > 1.0
	if beating:
		_heat_beat_t += delta
	if _heat_k == was and not beating and heat_glow.has("lit"):
		return
	(heat_glow["image"] as Image).fill(heat_colour())
	(heat_glow["tile"] as ImageTexture).update(heat_glow["image"])
	var light_k := heat_light()
	for pair in heat_glow["mats"]:
		var m: StandardMaterial3D = pair[0]
		_standing[m] = maxf(float(pair[1]), light_k)
		if not _act_lights(m):
			_light_to(m, _rest_of(m), 1.0)   # an act lighting it takes the standing light into its own each frame
	heat_glow["lit"] = true


## Whether the act playing lights this material (its glow tracks), so its light is the act's now.
func _act_lights(m: StandardMaterial3D) -> bool:
	for g in _glow:
		if (g["mats"] as Array).has(m):
			return true
	return false


## Whether an act keys any of these joints.
static func _keys_any(a: Dictionary, held: Dictionary) -> bool:
	for jn in (a.get("tracks", {}) as Dictionary).keys():
		if held.has(jn):
			return true
	return false


## Turn every form toward held or let go, and what they add to each joint and to their lit
## parts' light; true while one is turning.
func _forms_step(delta: float) -> bool:
	var turning := false
	for name in forms.keys():
		var want := float(forms[name]["duration"]) if bool(_form_on[name]) else 0.0
		var t := float(_form_t[name])
		if t != want:
			_form_t[name] = move_toward(t, want, delta)
			turning = true
			if name == DEATH and dead and want > 0.0:
				# it lands: the landing's beat as a falling pose meets the floor (one that settles, its ease no
				# fall, lands none: the Ammit's surrender; nor one in the ground, which meets no floor: the
				# burrowed Mole's), and again as a long tip past it comes to rest (_topple_death)
				var now := float(_form_t[name])
				var first := float(forms[name].get("topple_from", want))
				var falls := str(forms[name].get("ease", "fall")) == "fall" and not bool(forms[name].get("buried", false))
				if (falls and t < first and now >= first) or (now >= want and first < want and float(forms[name].get("topple_angle", 0.0)) >= deg_to_rad(TOPPLE_BEAT)):
					_impact = 0.0
					_impact_k = float(forms[name].get("impact", 1.0))
	if not turning:
		return false
	if _forms_apply():
		_wait = GAP_DEBUG if not debug.is_empty() else _rng.randf_range(GAP_MIN, GAP_MAX)   # in or out, a pause before the first act of the new set
	return true


## What every form adds where its turn stands, to each joint, the body and its lit parts' light; true
## when every form is settled, in or out.
func _forms_apply() -> bool:
	_form_rot.clear()
	_form_slide.clear()
	_form_body_rot = Vector3.ZERO
	_form_body_slide = Vector3.ZERO
	var settled := true
	for name in forms.keys():
		var f: Dictionary = forms[name]
		var t := float(_form_t[name])
		if t != (float(f["duration"]) if bool(_form_on[name]) else 0.0):
			settled = false
		for jn in (f["curves"] as Dictionary).keys():
			var v := curve_at(f["curves"][jn], t)
			if jn == BODY:
				_form_body_slide += Vector3(float(v[0]), float(v[1]), float(v[2]))
				if v.size() >= 6:
					_form_body_rot += Vector3(float(v[4]), float(v[3]), float(v[5]))   # authored (yaw, pitch, roll)
				continue
			_form_rot[jn] = (_form_rot.get(jn, Vector3.ZERO) as Vector3) + Vector3(float(v[0]), float(v[1]), float(v[2]))
			if v.size() >= 6:
				_form_slide[jn] = (_form_slide.get(jn, Vector3.ZERO) as Vector3) + Vector3(float(v[3]), float(v[4]), float(v[5]))
		var p := t / float(f["duration"])
		if not dead:   # a lost machine's lights are its gutter's (a sealed form's lamp held at rest kept burning)
			for g in f["glow"]:
				_light_to(g[0], float(g[1]), 1.0 + float(g[2]) * p)
		if name == DEATH:
			if t < float(f["duration"]):
				for gk in f.get("glow_keys", []):
					_light_to(gk[0], float(gk[1]), 1.0 + float(curve_at(gk[2], t)[0]))   # its keys while it turns; its gutter takes it once it lands
		elif not dead:
			for gk in f.get("glow_keys", []):
				_light_to(gk[0], float(gk[1]), 1.0 + float(curve_at(gk[2], t)[0]))   # a held form's light on its keys, held with it (the Macaque's armaments, lit late in their turn)
	return settled


func _collect(node: Node) -> void:
	var tag := parse_tag(node.name)
	if tag.size() == 2 and node is Node3D:
		if tag[0] == "joint":
			joints[tag[1]] = node
			_rest[tag[1]] = (node as Node3D).rotation
			_rest_pos[tag[1]] = (node as Node3D).position
		else:
			hardpoints[tag[1]] = node
	for c in node.get_children():
		_collect(c)


## Whether anything here moves on its own: acts to play, a part still settling, a strike
## still swinging, a gait under the debug switch.
## Whether an act is playing now (a hovercraft's balance quietens through one).
func in_act() -> bool:
	return not _current.is_empty()


func alive() -> bool:
	return not acts.is_empty() or not forms.is_empty() or not _strikes.is_empty() or not _flares.is_empty() or not _aim.is_empty() or not _held_aim.is_empty() or not _current.is_empty() or not _servo.is_empty() or _gutter >= 0.0 or (debug_move and not gait.is_empty()) \
		or not held_spins.is_empty() or not count_displays.is_empty()


## The wait before this machine's first act. The machines a screen sets up together open
## one after another, at least OPEN_GAP apart, rather than each at random over the first
## gap (Ryan, 7 October). A rig with no place (the tests, the tools) opens at random.
func _first_wait() -> float:
	var first := _rng.randf_range(0.6, OPEN_FIRST)
	if place.is_empty():
		return first
	var now := Time.get_ticks_msec()
	var after := (float(int(_opening.get(place, 0)) - now) / 1000.0) + OPEN_GAP + _rng.randf_range(0.0, OPEN_JITTER)
	var wait := maxf(first, after)
	_opening[place] = now + int(wait * 1000.0)
	return wait


## Advance the clock: the act playing, the gap to the next one, the servos and the strikes,
## in steps no longer than STEP, so a long tick lands where frames would have.
func tick(delta: float) -> void:
	if model == null:
		return
	var moved := false
	var left := delta
	# A long frame catches the act and the servos up in full, but spends no more than a
	# frame's worth of the gap to the next act: a hitch (a screen opening, a shader compiling)
	# used to run every machine's wait out in the same frame, so they all started together
	# (Ryan, 7 October).
	_wait_budget = minf(delta, WAIT_TICK_MAX)
	while left > 0.0:
		var dt := minf(left, STEP)
		left -= dt
		if _step(dt):
			moved = true
	# The held forms (the Polar Bear's seal) turn on their own clock; the debug switch holds
	# every one and lets it go in turn.
	if form_debug and not forms.is_empty():
		_form_debug_t += delta
		# Forms that let each other go (the Macaque's armaments, the Mole's burrow and drill) are
		# held one at a time, each in turn and then none; any other is held and let go with the rest.
		var names: Array = forms.keys().filter(func(n) -> bool: return str(n) != DEATH)
		if names.any(func(n) -> bool: return not (forms[n].get("releases", []) as Array).is_empty()):
			var k := int(_form_debug_t / _form_debug_period) % (names.size() + 1)
			for i in range(names.size()):
				set_form(str(names[i]), i == k)
		else:
			for name in forms.keys():
				set_form(name, fmod(_form_debug_t, _form_debug_period * 2.0) >= _form_debug_period)
	if _forms_step(delta):
		moved = true
	# A status's spin (the capacitor while Spun Up) and the count displays run on their own
	# clocks; the switches hold every spin and let it go in turn, and count every display up.
	if spin_debug and not held_spins.is_empty():
		_spin_debug_t += delta
		for status in held_spins.keys():
			hold_spin(str(status), fmod(_spin_debug_t, SPIN_DEBUG_PERIOD * 2.0) >= SPIN_DEBUG_PERIOD)
	if _spins_held_step(delta):
		moved = true
	if count_debug and not count_displays.is_empty():
		_count_debug_t += delta
		if _count_debug_t >= COUNT_DEBUG_PERIOD:
			_count_debug_t -= COUNT_DEBUG_PERIOD
			var up := {}
			for d in count_displays:
				up[d["source"]] = (maxi(0, int(d["n"])) + 1) % ((d["parts"] as Array).size() + 1) - int(d["ahead"])   # a part more lit, up to every part, then it falls (counted in parts, what the display lights ahead taken off)
			show_counts(up)
	_counts_step(delta)
	if heat_glow_debug and not heat_glow.is_empty():
		_heat_debug_t = fmod(_heat_debug_t + delta, HEAT_GLOW_DEBUG_PERIOD)
		var u := _heat_debug_t / HEAT_GLOW_DEBUG_PERIOD
		_heat_want = HEAT_GLOW_DEBUG_TOP * (1.0 - absf(2.0 * u - 1.0))   # up, then down again
	_heat_glow_step(delta)
	if not dead:
		_spin_k = move_toward(_spin_k, 1.0 if running else 0.0, delta / SPIN_STOP)
	# What turns without end turns whatever else is happening, faster as the move blends in,
	# unless the act playing locks it: then it eases onto its step and holds there.
	for name in spinners.keys():
		if _locked.has(name):
			var lk: Array = _locked[name]
			lk[2] = minf(float(lk[2]) + delta, PARK_TIME)
			var u := float(lk[2]) / PARK_TIME
			_spun[name] = lerpf(float(lk[0]), float(lk[1]), u * u * (3.0 - 2.0 * u))
		else:
			var r: Array = spinners[name]
			_spun[name] = fposmod(float(_spun[name]) + lerpf(float(r[0]), float(r[1]), _blend) * delta * _spin_k, 360.0)
		moved = true
	if debug_move and not gait.is_empty():
		var run := debug_drive(delta)
		drive(float(run[0]), 0.0, 0.0, delta, float(run[1]))
	elif moved:
		_pose()
		_hold_death_floor()


func _step(dt: float) -> bool:
	var moved := false
	if not _current.is_empty():
		_t += dt
		_evaluate_act()
		moved = true
		if _t >= (_until if _until >= 0.0 else float(_current.get("duration", 0.0))):
			_end_act()
	elif idles and not dead and not act_set().is_empty() and not moving and _square.is_empty():   # a pilot on the move, or squaring up, has no hands free for an act, a lost one none at all
		var spent := minf(dt, _wait_budget)
		_wait_budget -= spent
		_wait -= spent
		if _wait <= 0.0:
			var next := choose()
			if not next.is_empty():
				_start(next)
				_evaluate_act()
				moved = true
	if not _servo.is_empty() or not _want_rot.is_empty() or _body_want_rot != Vector3.ZERO or _body_want_slide != Vector3.ZERO:
		_follow(dt)
		moved = true
	if not _strikes.is_empty():
		for st in _strikes:
			st["t"] = float(st["t"]) + dt
		_strikes = _strikes.filter(func(st): return float(st["t"]) < float(st["up"]) + float(st["down"]))
		moved = true
	if not _held_aim.is_empty():
		var ease := minf(1.0, dt * HOLD_EASE)
		for jn in _held_aim.keys():
			var h: Dictionary = _held_aim[jn]
			h["cur"] = float(h["cur"]) + wrapf(float(h["deg"]) - float(h["cur"]), -180.0, 180.0) * ease
			h["k"] = lerpf(float(h["k"]), 1.0 if bool(h.get("on", false)) else 0.0, ease)
			if not bool(h.get("on", false)) and float(h["k"]) < 0.01:
				_held_aim.erase(jn)
		moved = true
	if not _flares.is_empty():
		var lit: Array = []
		for fl in _flares:
			fl["t"] = float(fl["t"]) + dt
			var k := MuzzleFlare.strength(str(fl["look"]), float(fl["t"]))
			(fl["mat"] as ShaderMaterial).set_shader_parameter("strength", k)
			(fl["node"] as Node3D).visible = k > 0.0
			if float(fl["t"]) < MuzzleFlare.lasts(str(fl["look"])):
				lit.append(fl)
			else:
				(fl["node"] as Node3D).visible = false
		_flares = lit
	if not _aim.is_empty():
		_aim["t"] = float(_aim["t"]) + dt
		if float(_aim["t"]) >= AIM_UP + float(_aim["hold"]) + AIM_DOWN:
			_aim = {}
		moved = true
	if not _flashes.is_empty():
		# Two flashes on one part (a bead's needle, then the bolt the whole bristle fires) light it
		# by the higher, so the one that ends first never puts the other out.
		var live: Array = []
		var tops := {}   # material -> [its rest, the highest flash over it this frame]
		for f in _flashes:
			f["t"] = float(f["t"]) + dt
			var done := float(f["t"]) >= FLASH_UP + FLASH_HOLD + FLASH_DOWN
			var k := 0.0 if done else flash_k(float(f["t"]), float(f.get("peak", FLASH_PEAK)))
			for i in range(f["mats"].size()):
				var top: Array = tops.get(f["mats"][i], [float(f["base"][i]), 0.0])
				top[1] = maxf(float(top[1]), k)
				tops[f["mats"][i]] = top
			if not done:
				live.append(f)
		for m in tops.keys():
			_light_to(m, float(tops[m][0]), 1.0 + float(tops[m][1]))
		_flashes = live
		moved = true
	if _gutter >= 0.0:
		_gutter += dt
		for pair in _gutter_mats:
			var local := _gutter - float(pair[3])   # a part the death keys gutters once it has landed
			if local < 0.0:
				continue
			var m: StandardMaterial3D = pair[0]
			if not bool(pair[4]):
				pair[1] = m.emission_energy_multiplier   # its light as its gutter starts
				pair[4] = true
				if _beams.has(m):
					_beam_lit[m] = (_beams[m] as Array).any(func(mi): return (mi as Node3D).visible)
			var k := gutter_k(local)
			for mi in _beams.get(m, []):
				(mi as Node3D).visible = bool(_beam_lit.get(m, false)) and k > BEAM_GUTTER   # a beam lit as it was lost stutters out with its light
			var paint := DEAD_PAINT + (1.0 - DEAD_PAINT) * k   # the paint stutters out with the light (Ryan, 16 November, the fourth notes: a steady darkening hid the flicker)
			var e := float(pair[1]) * k
			m.emission_energy_multiplier = e
			var c: Color = pair[2]
			m.albedo_color = Color(c.r * paint, c.g * paint, c.b * paint, c.a)
			for h in _halos.get(m, []):
				(h as ShaderMaterial).set_shader_parameter("light", e)
				(h as ShaderMaterial).set_shader_parameter("presence", 0.0)
		if _gutter >= _gutter_end:
			_gutter = -1.0
		moved = true
	if _impact >= 0.0:
		_impact += dt
		if _impact >= IMPACT_S:
			_impact = -1.0
		moved = true
	if dead:
		if _spin_k > 0.0:
			_spin_k = maxf(0.0, _spin_k - dt / SPIN_STOP)
			moved = true
		if _collapse >= 0.0 and _collapse < COLLAPSE_AT:
			_collapse += dt
			if _collapse >= COLLAPSE_AT:
				_collapse_wants()
			moved = true
	return moved


## A lost machine's slump (kill), worked out once from its pose at rest (a held form's with it) as
## its lights go, its servos carrying it there heavily (COLLAPSE_HEFT):
## - a walker sinks on the limbs it stands on (_planted_limbs: a leg's hip, knee and ankle, and an
##   arm's shoulder, elbow and wrist when its hand is on the floor), every foot kept where it stands
##   and as it stands, by as much of COLLAPSE_SINK as every such limb reaches within its limits;
## - a biped (a walker with no hand on the floor) slumps forward at the waist (COLLAPSE_WAIST);
## - every other loose joint hangs what it carries where its weight takes it, the outermost first,
##   so an elbow goes slack before its shoulder and an arm hangs instead of swinging back; within its
##   limits and never below the floor (what already reached below it at rest going no lower);
## - nothing tips the body: a walker sinks straight down, anything else stays where it stands, and a
##   flyer or a hover (airborne) comes down onto its lowest point, the view landing it on
##   collapse_floor (MechView3D.lose), its loose parts hanging no lower than that.
## The legs' other joints, the spins and the mechanisms stay where they are (COLLAPSE_SKIP).
func _collapse_wants() -> void:
	if model == null:
		return
	if _size < 0.0:
		_size = _model_size()
	var held := {}
	var deg := {}   # joint -> the authored degrees it is turned to over its rest while this works
	for name in joints.keys():
		held[name] = (joints[name] as Node3D).rotation
		deg[name] = _form_rot.get(name, Vector3.ZERO)
		_turn_to(name, deg[name])
	var standing := _lowest_under(model)
	collapse_floor = standing if airborne else 0.0
	var sink := 0.0
	var limbs: Array = []
	if not airborne:
		limbs = _planted_limbs(COLLAPSE_TOUCH * maxf(1.0, _size))
		var turns := _sink_turns(limbs, deg)
		sink = float(turns[0])
		var add: Dictionary = turns[1]
		for name in add.keys():
			deg[name] = (deg[name] as Vector3) + (add[name] as Vector3)
			_turn_to(name, deg[name])
	var planted := {}
	var hands := false
	for trio in limbs:
		for name in trio:
			planted[name] = true
		hands = hands or not str(trio[0]).begins_with("hip")
	var legs := not limbs.is_empty()
	if legs and not hands:
		for name in joints.keys():
			if str(name).begins_with("waist"):
				deg[name] = (deg[name] as Vector3) + Vector3(-COLLAPSE_WAIST, 0.0, 0.0)   # pitch, whatever turn it is built for: forward is down at the front
				_turn_to(name, deg[name])
	var floor_y := collapse_floor + sink   # the floor in the model's frame once it has sunk
	var slack: Array = []   # [depth, name], the outermost first
	var floor_of := {}      # joint -> the floor what it carries keeps to: the floor, or lower if it reached lower at rest
	for name in joints.keys():
		var key := str(name)
		if spinners.has(name) or _spin.has(name) or planted.has(name):
			continue
		var skip := false
		for w in COLLAPSE_SKIP:
			if key.begins_with(w):
				skip = true
		if skip:
			continue
		var low := _lowest_under(joints[name])
		if low == INF:
			continue
		floor_of[name] = minf(floor_y, low)
		slack.append([_joint_depth(joints[name]), name])
	slack.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for _pass in range(COLLAPSE_PASSES):
		for row in slack:
			_hang(row[1], deg, float(floor_of[row[1]]))
	if airborne:
		collapse_floor = _lowest_under(model)   # it lands on what hangs lowest once it has slumped (never lower than it stood)
	for name in joints.keys():
		var want: Vector3 = (deg[name] as Vector3) - (_form_rot.get(name, Vector3.ZERO) as Vector3)
		if want.length() > 0.01:
			_want_rot[name] = want
		(joints[name] as Node3D).rotation = held[name]
	_body_want_slide = Vector3(0.0, 0.0, -sink)   # authored: x right, y forward, z up (offset_of)
	_body_want_rot = Vector3.ZERO


## Turns a joint to `deg` authored degrees over its rest (the slump's sums; put back after).
func _turn_to(name, deg_v: Vector3) -> void:
	(joints[name] as Node3D).rotation = _rest[name] + euler_of(deg_v)


## How many joints stand above a joint in the model, for the slack's order.
func _joint_depth(node: Node) -> int:
	var n := 0
	var p := node.get_parent()
	while p != null and p != model:
		if p is Node3D and joints.values().has(p):
			n += 1
		p = p.get_parent()
	return n


## The lowest point of what a node carries, in the model's frame (`frame` times it: the body's
## parent's, for a death's settle): the shown surfaces under it (a halo, a flare, a plume, an
## outline's hull or anything hidden aside), read on their hulls' corners; INF when it carries none.
func _lowest_under(node: Node, frame := Transform3D.IDENTITY) -> float:
	var low := INF
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and not n.has_meta("halo") and not n.has_meta("plume") and not n.has_meta("is_trace"):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var xf := frame * _in_model(mi)
			for v in _hull_of(mi.mesh):
				low = minf(low, (xf * v).y)
	return low


## The corners of a mesh's convex hull in its own frame, worked out once a mesh: its lowest point
## under any turn is one of them (16 November: a box's corners stood a turned part off the floor,
## its death resting on air up to a twentieth of its size).
func _hull_of(mesh: Mesh) -> PackedVector3Array:
	if _hulls.has(mesh):
		return _hulls[mesh]
	var pts := PackedVector3Array()
	var shape := mesh.create_convex_shape(true, false)
	if shape != null:
		pts = shape.points
	if pts.is_empty():
		for si in range(mesh.get_surface_count()):
			var verts = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			if verts is PackedVector3Array:
				pts.append_array(verts)
	_hulls[mesh] = pts
	return pts


## A mesh's vertices in its own frame, each once (the hangar's pointsOf), worked out once a mesh: every
## point of its surfaces, where a sole is read (_sole_of).
func _verts_of(mesh: Mesh) -> PackedVector3Array:
	if _verts.has(mesh):
		return _verts[mesh]
	var pts := PackedVector3Array()
	var seen := {}
	for si in range(mesh.get_surface_count()):
		var verts = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		if not (verts is PackedVector3Array):
			continue
		for v in verts:
			var key := "%.5f,%.5f,%.5f" % [v.x, v.y, v.z]
			if not seen.has(key):
				seen[key] = true
				pts.append(v)
	_verts[mesh] = pts
	return pts


## The limbs a walker stands on, each [root, middle, end]: a leg's hip, knee and ankle, and an arm's
## shoulder, elbow and wrist (or hand) when what its end carries is on the floor (within `touch`): the
## Baboon's knuckles, the Ammit's low hands.
func _planted_limbs(touch: float) -> Array:
	var out: Array = []
	for name in joints.keys():
		var key := str(name)
		var trio: Array = []
		if key.begins_with("knee"):
			var s := key.substr(4)
			trio = ["hip" + s, key, "ankle" + s]
		elif key.begins_with("elbow"):
			var s := key.substr(5)
			trio = ["shoulder" + s, key, ("wrist" + s) if joints.has("wrist" + s) else ("hand" + s)]
		else:
			continue
		if not joints.has(trio[0]) or not joints.has(trio[2]):
			continue
		if _lowest_under(joints[trio[2]]) > touch:
			continue   # it does not stand on this
		out.append(trio)
	var legs := false
	for trio in out:
		legs = legs or str(trio[0]).begins_with("hip")
	return out if legs else []   # a hand alone on the floor (the Badger's claw resting) is no stance


## The joint a planted limb's foot turns at (_planting): its end, or, under a leg's ankle, the joint its model
## names for the foot itself, "foot" and the leg's own suffix. The Ammit's ankle is a hock a third of the way up
## its leg, a hinge with the foot's beam rigid under it, and its pad and claws turn and tilt at the ball of the
## foot, as its hands do at their wrists (Ryan, 15 December, of the whole foot turning at the hock: "the whole
## leg twists into the turn").
func _foot_joint(trio: Array) -> String:
	var end := str(trio[2])
	var foot := "foot" + end.substr(5)
	return foot if end.begins_with("ankle") and joints.has(foot) else end


## Where a limb's end goes (the model's frame) for the joint its foot turns at (_foot_joint) to come to
## `target`: there, where that joint is its end; else short of it by the way from its end to that joint as the
## limb lies now, which its reach keeps turned as it is (_reach_limb).
func _end_for(trio: Array, foot: String, target: Vector3) -> Vector3:
	return target if foot == str(trio[2]) else target - (_in_model(joints[foot]).origin - _in_model(joints[trio[2]]).origin)


## The degrees the hinge over a foot that turns under its limb's end (_foot_joint) adds so that the way down
## from it to the foot's joint lies as it would but for a pivot stance that carries the body (_lean): of that
## turn, the turn about the hinge's own axle. Nothing for a foot that turns at its limb's end, or under no such
## stance. The foot itself lies as it would already (_planting); left tipped with the stance's body, the way
## down from the Ammit's hock to the ball of its foot set the hock eight tenths of a unit lower under a hip the
## stance carries up, and its knee, as straight as it goes, let each foot go a dozen frames before its stance
## on the spot ended.
func _end_lean(trio: Array, foot: String) -> Vector3:
	if foot == str(trio[2]):
		return Vector3.ZERO
	var u := (_in_model(joints[trio[2]]).basis * axis_vector("pitch")).normalized()
	var q := _lean.get_rotation_quaternion()
	return Vector3(rad_to_deg(wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(u), q.w), -PI, PI)), 0.0, 0.0)


## How far a walker sinks and the turns that keep it standing: [sink, {joint: degrees added}], the
## most of COLLAPSE_SINK that every limb in `limbs` reaches within its limits with its belly still
## clear of the floor (the Polar Bear's shell rides low over its stubby legs), halved down to it
## (nought, and no turns, when none can).
func _sink_turns(limbs: Array, deg: Dictionary) -> Array:
	if limbs.is_empty():
		return [0.0, {}]
	var span := INF
	for trio in limbs:
		span = minf(span, _in_model(joints[trio[0]]).origin.y - _in_model(joints[trio[2]]).origin.y)
	var want := COLLAPSE_SINK * maxf(0.0, span)
	var floor_y := minf(0.0, _lowest_under(model))   # what stood a touch below the floor stays there
	var best := [0.0, {}]
	var lo := 0.0
	var hi := want
	for step in range(12):
		var d := hi if step == 0 else (lo + hi) * 0.5
		var turns := {}
		var ok := d > 0.0
		for trio in limbs:
			if not ok:
				break
			var t := _sink_limb(trio, d, deg)
			if t.is_empty():
				ok = false
			else:
				turns.merge(t)
		if ok:
			for name in turns.keys():
				_turn_to(name, (deg[name] as Vector3) + (turns[name] as Vector3))
			ok = _lowest_under(model) - d >= floor_y - 0.05   # in the model's frame the floor rises by what it sinks
			for name in turns.keys():
				_turn_to(name, deg[name])
		if ok:
			best = [d, turns]
			if step == 0:
				break
			lo = d
		else:
			hi = d
	return best


## The degrees a planted limb's root, middle and end add so that its end stays where it stands, and
## as it stands, while the machine sinks `d` in its own frame: a two-link reach in the plane its
## middle joint turns in, the knee folding the way it folds at rest, the end turning back what the
## root and middle turned. Empty when it cannot (out of reach, out of that plane, past a limit).
func _sink_limb(trio: Array, d: float, deg: Dictionary) -> Dictionary:
	return _reach_limb(trio, _in_model(joints[trio[2]]).origin + Vector3.UP * d, deg)


## The degrees a limb's root, middle and end add so that its end comes to `target` (the model's frame),
## the end keeping how it is turned: the two-link reach of _sink_limb toward any point in the limb's plane
## (a death's planted foot held where it came down, _plant_death). Empty when it cannot: out of reach, or
## past a limit, save a turning ankle's (_ankle_turns), which only turns the foot and stops at its own: held
## there, the Cassowary's swinging hip had snapped twenty degrees in a frame as it set off. An end that yaws
## about its middle (a radial leg's ankle keeping its foot square to the body: the spiders', 4 December) is
## turned back whole (_end_back), where a pitch alone would tip its foot as its middle turns.
func _reach_limb(trio: Array, target: Vector3, deg: Dictionary) -> Dictionary:
	var xr := _in_model(joints[trio[0]])
	var xm := _in_model(joints[trio[1]])
	var xe := _in_model(joints[trio[2]])
	var u := (xm.basis * axis_vector("pitch")).normalized()   # the limb's plane: its middle joint's axle
	var ur := (xr.basis * axis_vector("pitch")).normalized()
	var ue := (xe.basis * axis_vector("pitch")).normalized()
	var whole := absf(((_rest[trio[2]] as Vector3) + euler_of(deg[trio[2]] as Vector3)).y) > 1e-6
	if absf(u.dot(ur)) < 0.95 or (absf(u.dot(ue)) < 0.95 and not whole):
		return {}
	var a := Vector3.UP
	var b := u.cross(a)
	if b.length() < 0.5:
		return {}
	b = b.normalized()   # (up, b) so that a turn the positive way about u climbs from up toward b
	var h := xr.origin
	var k2 := Vector2((xm.origin - h).dot(a), (xm.origin - h).dot(b))
	var e2 := Vector2((xe.origin - h).dot(a), (xe.origin - h).dot(b))
	var t2 := Vector2((target - h).dot(a), (target - h).dot(b))   # where the end goes, in the limb's plane
	var l1 := k2.length()
	var l2 := (e2 - k2).length()
	var reach := t2.length()
	if l1 < 0.001 or l2 < 0.001 or reach >= l1 + l2 - 0.001 or reach <= absf(l1 - l2) + 0.001:
		return {}
	var shin0 := e2 - k2
	var bend := signf(k2.x * shin0.y - k2.y * shin0.x)
	var aim := atan2(t2.y, t2.x)
	var spread := acos(clampf((l1 * l1 + reach * reach - l2 * l2) / (2.0 * l1 * reach), -1.0, 1.0))
	for sg in [1.0, -1.0]:
		var a1: float = aim + sg * spread
		var k := Vector2(cos(a1), sin(a1)) * l1
		var shin := t2 - k
		if bend != 0.0 and signf(k.x * shin.y - k.y * shin.x) != bend:
			continue
		var d_root := wrapf(a1 - atan2(k2.y, k2.x), -PI, PI)
		var d_mid := wrapf((atan2(shin.y, shin.x) - a1) - (atan2(shin0.y, shin0.x) - atan2(k2.y, k2.x)), -PI, PI)
		var d_end := -(d_root + d_mid)
		var out := {
			trio[0]: Vector3(rad_to_deg(d_root) * signf(u.dot(ur)), 0.0, 0.0),
			trio[1]: Vector3(rad_to_deg(d_mid), 0.0, 0.0),
			trio[2]: _end_back(trio[2], d_end, deg[trio[2]]) if whole else Vector3(rad_to_deg(d_end) * signf(u.dot(ue)), 0.0, 0.0),
		}
		for name in out.keys():
			var m: Dictionary = meta.get(name, {})
			if str(m.get("axis", "pitch")) != "pitch":
				return {}
			var total: Vector3 = (deg[name] as Vector3) + (out[name] as Vector3)
			if (name != trio[2] or not _ankle_turns(name)) and clamp_degrees(total, m.get("limits", {})).distance_to(total) > 0.5:
				return {}   # past a limit: it cannot sink this far (a turning ankle only turns its foot, and stops at its own limit)
		return out
	return {}


## The degrees a limb's end adds to `now`, where it stands, so that it keeps how it is turned while its middle
## turns `by` (radians) about its own axle: that turn undone in the middle's frame, whole (_reach_limb). For an
## end that does not yaw it is the pitch alone, the same turn.
func _end_back(jn: String, by: float, now: Vector3) -> Vector3:
	return _degrees_near(jn, Basis(Vector3.RIGHT, by) * Basis.from_euler((_rest[jn] as Vector3) + euler_of(now)), now) - now


## The degrees a joint stands at so that it is turned `b` in its parent's frame: of the two ways a turn reads in
## degrees, the one nearer `now`.
func _degrees_near(jn: String, b: Basis, now: Vector3) -> Vector3:
	var e := b.get_euler()
	var best := now
	var least := INF
	for alt in [e, Vector3(PI - e.x, e.y + PI, e.z + PI)]:
		var r: Vector3 = (alt as Vector3) - (_rest[jn] as Vector3)
		var d := Vector3(rad_to_deg(r.x), rad_to_deg(r.y), -rad_to_deg(r.z))
		for i in range(3):
			d[i] = now[i] + wrapf(d[i] - now[i], -180.0, 180.0)
		if d.distance_squared_to(now) < least:
			least = d.distance_squared_to(now)
			best = d
	return best


## Hangs what a slack joint carries where its weight takes it (_collapse_wants): the turn about its
## own axle that brings the middle of what it carries under it, within its limits, eased back so what
## it carries keeps above `floor_y`; `deg` takes the result and the joint is left turned to it. Read in
## `frame` times the model's frame (a death's tipped body: the body's own transform), down its down.
func _hang(name, deg: Dictionary, floor_y: float, frame := Transform3D.IDENTITY) -> void:
	var j: Node3D = joints[name]
	var m: Dictionary = meta.get(name, {})
	var axis := str(m.get("axis", axis_for(str(name))))
	var i := ["pitch", "yaw", "roll"].find(axis)
	if i < 0:
		return
	var centre = _subtree_centre(j)
	if centre == null:
		return
	var xj := frame * _in_model(j)
	var u := (xj.basis * axis_vector(axis)).normalized()
	var r: Vector3 = (frame * (centre as Vector3)) - xj.origin
	var g := Vector3.DOWN
	var rp := r - u * r.dot(u)
	var gp := g - u * g.dot(u)
	if gp.length() < 0.3 or rp.length() < 0.05:
		return   # it turns about up, or carries nothing off its axle
	var turn := rad_to_deg(atan2(u.dot(rp.cross(gp)), rp.dot(gp)))
	var now: Vector3 = deg[name]
	var lim: Dictionary = m.get("limits", {})
	var edges = lim.get(axis, null)
	if absf(turn) > 170.0 and edges is Array and (edges as Array).size() == 2:
		# balanced on top, as like to fall one way as the other: the way its limits give it room
		turn = absf(turn) * (1.0 if float(edges[1]) - now[i] >= now[i] - float(edges[0]) else -1.0)
	var to := now
	to[i] = now[i] + turn
	to = clamp_degrees(to, lim)
	_turn_to(name, to)
	if _lowest_under(j, frame) < floor_y - 0.01:
		_turn_to(name, now)
		if _lowest_under(j, frame) >= floor_y - 0.01:
			var lo := 0.0   # the share of the turn that keeps above the floor
			var hi := 1.0
			for _s in range(10):
				var f := (lo + hi) * 0.5
				_turn_to(name, now.lerp(to, f))
				if _lowest_under(j, frame) < floor_y - 0.01:
					hi = f
				else:
					lo = f
			to = now.lerp(to, lo)
		else:
			# It starts through the floor (a death's pose dropped the body past where it hung): the
			# turn within its limits nearest hanging that keeps it above, or the one that lifts it most.
			var a0 := -180.0
			var a1 := 180.0
			if edges is Array and (edges as Array).size() == 2:
				a0 = float(edges[0])
				a1 = float(edges[1])
			var best := to
			var best_far := INF
			var best_low := -INF
			var fallback := to
			for k in range(HANG_SCAN + 1):
				var tryv := to
				tryv[i] = lerpf(a0, a1, float(k) / HANG_SCAN)
				_turn_to(name, tryv)
				var low := _lowest_under(j, frame)
				if low >= floor_y - 0.01 and absf(tryv[i] - to[i]) < best_far:
					best_far = absf(tryv[i] - to[i])
					best = tryv
				if low > best_low:
					best_low = low
					fallback = tryv
			to = best if best_far < INF else fallback
		_turn_to(name, to)
	deg[name] = to


## The middle of what a joint carries, in the model's frame: the centroid of every vertex shown
## under it (a halo, a flare, a plume, an outline's hull or anything hidden aside), so it reads the
## same whether the parts are welded into a few meshes (the game) or not (the hangar); null when it
## carries none.
func _subtree_centre(j: Node3D):
	var sum := Vector3.ZERO
	var n := 0
	var stack: Array = [j]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Node3D and not (node as Node3D).visible:
			continue
		for c in node.get_children():
			stack.append(c)
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and not node.has_meta("halo") and not node.has_meta("plume") and not node.has_meta("is_trace"):
			var mi := node as MeshInstance3D
			var c: Array = _centroid_of(mi.mesh)
			if int(c[1]) > 0:
				sum += (_in_model(mi) * (c[0] as Vector3)) * float(c[1])
				n += int(c[1])
	return sum / float(n) if n > 0 else null


## A mesh's own vertex centroid and count, [Vector3, int], worked out once a mesh.
func _centroid_of(mesh: Mesh) -> Array:
	if _centroids.has(mesh):
		return _centroids[mesh]
	var sum := Vector3.ZERO
	var n := 0
	for si in range(mesh.get_surface_count()):
		var verts = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		if verts is PackedVector3Array:
			for v in verts:
				sum += v
			n += (verts as PackedVector3Array).size()
	var out := [sum / float(n) if n > 0 else Vector3.ZERO, n]
	_centroids[mesh] = out
	return out


## A node's transform in the model's own frame, by its parent chain (outside the tree too).
func _in_model(node: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n := node
	while n != null and n != model:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## A blow on the hull (the to-do's hit reaction, on Ryan's go of 3 November): the whole
## machine shoved back from it, `away` in the model's own axes (backward, a little to the side the
## blow came from), its nose rocking up, on its body's servo, settling over JOLT_DOWN. `k` scales
## it (a blow the armour turned shoves at half).
func jolt(away: Vector3, k: float = 1.0) -> void:
	if body == null or model == null or away == Vector3.ZERO:
		return
	if _size < 0.0:
		_size = _model_size()
	_strikes.append({"joint": BODY, "vec": Vector3(JOLT_PITCH * k, 0.0, 0.0), "slide": away.normalized() * JOLT_SHARE * _size * k,
		"up": JOLT_UP, "down": JOLT_DOWN, "t": 0.0})
	_pose()


## The machine is lost (the kill's beat, Ryan's go of 3 November): its act stops, no other starts,
## and every lit part gutters out over GUTTER, flickering as it dies, its halo with it and its
## paint darkening to DEAD_PAINT of itself; it stays dark. revive() lights it again and gives the
## paint back (the hit debug switch's machines come back).
func kill() -> void:
	if dead:
		return
	dead = true
	if not _current.is_empty():
		_end_act()
	_square = {}
	_unsquare = {}
	_unsquare_t = -1.0
	_plants = {}
	_flashes.clear()
	_gutter_mats.clear()
	_gutter_end = GUTTER
	_death_lift = 0.0
	_impact = -1.0
	_pick_death()
	if forms.has(DEATH):
		# Its own death in place of the slump, worked out first (a death that tips past its pose lands
		# later, _topple_death): its limp joints where it will lie, its lowest point held on the floor
		# every frame of the fall (_hold_death_floor), and nothing for the view to land (collapse_floor
		# 0: an airborne one comes down to the floor).
		if _size < 0.0:
			_size = _model_size()
		_settle_death()
	var late := {}   # a lit part its death keys (the Polar Bear's vents): lit as it goes down, guttering once it lands
	if forms.has(DEATH):
		for gk in forms[DEATH].get("glow_keys", []):
			late[gk[0]] = float(forms[DEATH]["duration"])
	if model != null:
		var mats: Array = []
		_lit_under(model, mats)
		for m in mats:
			_rest_of(m)   # its rest kept before it dims, for revive()
			var start := float(late.get(m, 0.0))
			_gutter_mats.append([m, (m as StandardMaterial3D).emission_energy_multiplier, (m as StandardMaterial3D).albedo_color, start, false])
			_gutter_end = maxf(_gutter_end, start + GUTTER)
	_gutter = 0.0
	if forms.has(DEATH):
		_form_on[DEATH] = true
		_collapse = -1.0
		collapse_floor = 0.0
	else:
		_collapse = 0.0


## The death it falls with: the own death of a form it holds (a stance's: from the pose that form holds,
## its tracks added to it as any death's are to the forms held as it is lost), else the one it has, the
## model's own (put back where a held form's stood in for it last time) or none and the slump.
func _pick_death() -> void:
	var pick := {}
	for name in forms.keys():
		if name != DEATH and bool(_form_on[name]) and (forms[name] as Dictionary).has("death"):
			pick = forms[name]["death"]
	if pick.is_empty() and not _form_death:
		return
	_form_death = not pick.is_empty()
	if pick.is_empty():
		pick = _own_death
	if pick.is_empty():
		forms.erase(DEATH)
		_form_on.erase(DEATH)
		_form_t.erase(DEATH)
		return
	forms[DEATH] = pick
	_form_on[DEATH] = false
	_form_t[DEATH] = 0.0


func revive() -> void:
	if not dead:
		return
	dead = false
	_gutter = -1.0
	for pair in _gutter_mats:
		_light_to(pair[0], _rest_of(pair[0]), 1.0)
		(pair[0] as StandardMaterial3D).albedo_color = pair[2]   # its paint as it was
	_gutter_mats.clear()
	_beam_lit.clear()
	_death_lift = 0.0
	_impact = -1.0
	_collapse = -1.0
	collapse_floor = 0.0
	if forms.has(DEATH):
		_form_on[DEATH] = false
		_form_t[DEATH] = 0.0   # stood up at once: a revive is no slow rise
		_forms_apply()
	_spin_k = 1.0
	_want_rot.clear()
	_body_want_rot = Vector3.ZERO
	_body_want_slide = Vector3.ZERO
	_wait = GAP_MIN


## A death worked out as it starts, from the pose it stands in: its limp joints where it will lie
## (_hang_death), then the body's way along the floor over its planted feet (_plant_death), each written
## into its turn; everything put back. The floor itself is held every frame of the fall
## (_hold_death_floor), so nothing here lifts or lowers it.
func _settle_death() -> void:
	var f: Dictionary = forms[DEATH]
	f["shift"] = {}
	f["topple"] = []
	f.erase("topple_from")
	f.erase("topple_angle")
	f["duration"] = float(f.get("base_duration", f["duration"]))
	# Worked on the pose it will end in: what an act, a jolt, an aim or the walk's body still adds at the
	# kill eases out as it falls, so none of it is read (a kill mid-act had tipped poses that rest), and a
	# form still turning (a stance changing as it is lost) goes on to the end of its turn, so it is read there.
	var turning := {}
	for name in forms.keys():
		var want := float(forms[name]["duration"]) if bool(_form_on[name]) else 0.0
		if name != DEATH and float(_form_t[name]) != want:
			turning[name] = _form_t[name]
			_form_t[name] = want
	_forms_apply()
	var kept := [_act_rot, _act_slide, _strikes, _aim, _body_act_rot, _body_act_slide, _body_move_rot, _body_move_slide]
	_act_rot = {}
	_act_slide = {}
	_strikes = []
	_aim = {}
	_body_act_rot = Vector3.ZERO
	_body_act_slide = Vector3.ZERO
	_body_move_rot = Vector3.ZERO
	_body_move_slide = Vector3.ZERO
	if not (f.get("hang", []) as Array).is_empty():
		_hang_death(f)
	if not (f.get("plant", []) as Array).is_empty():
		_plant_death(f)
	if not bool(f.get("buried", false)):   # the earth holds one in the ground where it lies (the burrowed Mole's)
		_topple_death(f)
	_act_rot = kept[0]
	_act_slide = kept[1]
	_strikes = kept[2]
	_aim = kept[3]
	_body_act_rot = kept[4]
	_body_act_slide = kept[5]
	_body_move_rot = kept[6]
	_body_move_slide = kept[7]
	for name in turning:
		_form_t[name] = turning[name]
	_forms_apply()
	_pose()


## A death that ends where it cannot stand goes on falling (Ryan, 17 November, judging by the hangar:
## "Some end up on the ground, some don't. Go ahead and fix the others"): its pose as it ends tipped over
## the edge of what bears on the floor nearest its middle until the next point meets the floor, again
## until its middle lies inside what bears on it; the tips laid on after its turn, already moving and
## landing at speed (_topple_now), the turn lengthened by them, a small settle quick and a long tip
## slower. A pose that rests is left as it is.
func _topple_death(f: Dictionary) -> void:
	var d := float(f["duration"])
	var saved_t := float(_form_t[DEATH])
	_form_t[DEATH] = d
	_forms_apply()
	_pose()   # as it ends, unlifted (the lift is nought at the kill), no topple on yet
	var pts := PackedVector3Array()
	var sum := Vector3.ZERO
	var count := 0
	var stack: Array = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not n.has_meta("halo") and not n.has_meta("plume") and not n.has_meta("is_trace"):
			var xf := body.transform * _in_model(n)
			for v in _hull_of((n as MeshInstance3D).mesh):
				pts.append(xf * v)
			var cn: Array = _centroid_of((n as MeshInstance3D).mesh)
			sum += (xf * (cn[0] as Vector3)) * float(cn[1])
			count += int(cn[1])
	_form_t[DEATH] = saved_t
	_forms_apply()
	_pose()
	if pts.is_empty() or count == 0:
		return
	var mid := sum / float(count)
	var size := maxf(1.0, _size)
	var steps: Array = []
	var total := 0.0
	for _i in range(TOPPLE_STEPS):
		var lo := INF
		for p in pts:
			lo = minf(lo, p.y)
		var foot := PackedVector2Array()
		for p in pts:
			if p.y <= lo + TOPPLE_TOUCH * size:
				foot.append(Vector2(p.x, p.z))
		var m2 := Vector2(mid.x, mid.z)
		var hull := Geometry2D.convex_hull(foot)
		if hull.size() >= 4 and Geometry2D.is_point_in_polygon(m2, hull):
			break   # it rests
		var near := foot[0]
		var best := INF
		for k in range(hull.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(m2, hull[k], hull[k + 1])
			if q.distance_to(m2) < best:
				best = q.distance_to(m2)
				near = q
		var n2 := m2 - near
		if n2.length() < TOPPLE_HOLD * size:
			break
		n2 = n2.normalized()
		var out := Vector3(n2.x, 0.0, n2.y)
		var a := Vector3(near.x, lo, near.y)
		var axis := Vector3.UP.cross(out).normalized()
		var theta := PI * 0.5
		for p in pts:
			var r := p - a
			var h := r.dot(out)
			if h > 0.001 * size and r.y > 0.001 * size:
				theta = minf(theta, atan2(r.y, h))
		if theta < 0.001:
			break
		var turn := Transform3D(Basis.IDENTITY, a) * Transform3D(Basis(axis, theta), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -a)
		for i in range(pts.size()):
			pts[i] = turn * pts[i]
		mid = turn * mid
		steps.append([a, axis, theta])
		total += theta
		if total > deg_to_rad(150.0):
			break
	if steps.is_empty():
		return
	f["topple"] = steps
	f["topple_from"] = d
	f["topple_angle"] = total
	f["duration"] = d + clampf(0.12 + 0.5 * sqrt(total / (PI * 0.5)), 0.12, 0.7)


## How far a dying machine has tipped past its pose's end (_topple_death), now: its tips in turn, going
## on from its fall at half its mean pace and landing at half again.
func _topple_now() -> Transform3D:
	if not dead or not forms.has(DEATH):
		return Transform3D.IDENTITY
	var f: Dictionary = forms[DEATH]
	var steps: Array = f.get("topple", [])
	if steps.is_empty():
		return Transform3D.IDENTITY
	var from := float(f["topple_from"])
	var t := float(_form_t[DEATH])
	if t <= from:
		return Transform3D.IDENTITY
	var s := clampf((t - from) / maxf(0.01, float(f["duration"]) - from), 0.0, 1.0)
	var left := (s + s * s) * 0.5 * float(f["topple_angle"])
	var xf := Transform3D.IDENTITY
	for st in steps:
		var ang := minf(float(st[2]), left)
		if ang <= 0.0:
			break
		xf = (Transform3D(Basis.IDENTITY, st[0]) * Transform3D(Basis(st[1], ang), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -(st[0] as Vector3))) * xf
		left -= ang
	return xf


## A death's limp joints worked out where it will lie (its `hang`: an arm gone slack): the pose put on
## for a moment as it ends, each such joint turned so what it carries hangs under it, the outermost
## first, never below the floor the rest of the pose lies on, and that turn written as the joint's
## track; everything put back.
func _hang_death(f: Dictionary) -> void:
	var hang: Array = f.get("hang", [])
	var d := float(f["duration"])
	var saved := {}
	for jn in joints.keys():
		saved[jn] = (joints[jn] as Node3D).rotation
	var saved_pos := body.position
	var saved_rot := body.rotation
	var deg := {}
	var turn := Vector3.ZERO
	var slide := Vector3.ZERO
	for jn in joints.keys():
		deg[jn] = _form_rot.get(jn, Vector3.ZERO)
	for jn in (f["curves"] as Dictionary).keys():
		var v: Array = curve_at(f["curves"][jn], d)
		if jn == BODY:
			slide = Vector3(float(v[0]), float(v[1]), float(v[2]))
			if v.size() >= 6:
				turn = Vector3(float(v[4]), float(v[3]), float(v[5]))   # authored (yaw, pitch, roll)
			continue
		deg[jn] = (deg[jn] as Vector3) + Vector3(float(v[0]), float(v[1]), float(v[2]))
	for jn in joints.keys():
		_turn_to(jn, deg[jn])
	body.position = _body_rest_pos + offset_of(slide + _form_body_slide)
	body.rotation = _body_rest_rot + euler_of(turn + _form_body_rot)
	var frame := body.transform
	# The floor is where the rest of the pose lies: every hanging joint's load set aside.
	var tops: Array = []
	for jn in hang:
		var under_another := false
		var n: Node = (joints[jn] as Node).get_parent()
		while n != null and n != model:
			for other in hang:
				if joints[other] == n:
					under_another = true
			n = n.get_parent()
		if not under_another:
			tops.append(jn)
	for jn in tops:
		(joints[jn] as Node3D).visible = false
	var floor_y := _lowest_under(model, frame)
	for jn in tops:
		(joints[jn] as Node3D).visible = true
	if floor_y == INF:
		floor_y = _lowest_under(model, frame)
	var order := hang.duplicate()
	order.sort_custom(func(a, b): return _joint_depth(joints[a]) > _joint_depth(joints[b]))
	for _pass in range(COLLAPSE_PASSES):
		for jn in order:
			_hang(jn, deg, floor_y, frame)
	for jn in hang:
		var own: Vector3 = (deg[jn] as Vector3) - (_form_rot.get(jn, Vector3.ZERO) as Vector3)   # the death's share, over what other forms hold
		f["curves"][jn] = curve([[d, own.x, own.y, own.z]], d, str(f.get("ease", "smooth")))
	for jn in saved.keys():
		(joints[jn] as Node3D).rotation = saved[jn]
	body.position = saved_pos
	body.rotation = saved_rot


## A death's planted feet (its `plant`: a joint and the stretch of its turn it stands through): the body
## moved along the floor over the turn by what keeps the points each such foot stands on where they came
## down, the points it turns on (its lowest) never sliding, the feet down together sharing it; sampled
## every PLANT_STEP as the death's shift, which _pose lays on (Ryan, 16 November, the fifth notes: "the
## physics of a biped, it can't just kick it's legs out in front like that"). A foot is held where it
## stands as its stretch begins: at the kill for one planted from the start, where it comes down for one
## that steps first (the Cassowary's stride before it falls back).
func _plant_death(f: Dictionary) -> void:
	var dur := float(f["duration"])
	var plants: Array = f["plant"]
	var n := maxi(8, ceili(dur / PLANT_STEP))
	var anchors := {}   # a stretch's index -> [[mesh, its point], ...] and where each stood: [points, PackedVector2Array] (a foot down twice, between steps, stands anew)
	var shift := Vector2.ZERO
	var keys: Array = []
	var reach := {}       # planted joint -> the limb it ends, reaching for it (_limb_of)
	var limb_keys := {}   # a reaching limb's joint -> its death's track, sampled with the reach laid on
	var limb_add := {}    # joint -> [[t, degrees added]] this sample
	if plants.size() > 1:   # one foot down alone: the body's shift holds it whole
		for p in plants:
			var trio := _limb_of(str(p[0]))
			if not trio.is_empty():
				reach[str(p[0])] = trio
				for kj in trio:
					limb_keys[kj] = []
	var saved_t := float(_form_t[DEATH])
	for k in range(n + 1):
		var t := dur * float(k) / float(n)
		_form_t[DEATH] = t
		_forms_apply()
		_pose()   # no shift on yet: forms[DEATH]["shift"] is empty while this works
		var sum := Vector2.ZERO
		var feet := 0
		var hand_sum := Vector2.ZERO
		var hands := 0
		for pi in range(plants.size()):
			var p: Array = plants[pi]
			if t < float(p[1]) - 0.0001 or t > float(p[2]) + 0.0001:
				continue
			var jn := str(p[0])
			if not anchors.has(pi):
				anchors[pi] = _sole_of(joints[jn], shift)
			var a: Array = anchors[pi]
			var now := PackedVector3Array()
			var lo := INF
			for pv in (a[0] as Array):
				var q: Vector3 = (body.transform * _in_model(pv[0])) * (pv[1] as Vector3)
				now.append(q)
				lo = minf(lo, q.y)
			var off := Vector2.ZERO
			var m := 0
			for i in range(now.size()):
				if now[i].y <= lo + PLANT_PIVOT * maxf(1.0, _size):
					off += (a[1] as PackedVector2Array)[i] - Vector2(now[i].x, now[i].z)
					m += 1
			if m > 0:
				if jn.begins_with("wrist") or jn.begins_with("hand"):
					hand_sum += off / float(m)
					hands += 1
				else:
					sum += off / float(m)
					feet += 1
		if feet > 0:
			shift = sum / float(feet)   # the body goes over its feet; a planted hand only catches it, its arm reaching
		elif hands > 0:
			shift = hand_sum / float(hands)
		keys.append([t, shift.x, shift.y])
		# Each planted foot's own leg then reaches the rest of the way (feet down apart, a stride's two):
		# the body moved by what they share, each limb turned so its foot's points come back to theirs.
		body.position += Vector3(shift.x, 0.0, shift.y)
		for pi in range(plants.size()):
			var p: Array = plants[pi]
			var jn := str(p[0])
			var trio: Array = reach.get(jn, [])
			if trio.is_empty() or not anchors.has(pi) or t < float(p[1]) - 0.0001 or t > float(p[2]) + 0.0001:
				continue
			var a: Array = anchors[pi]
			var lo := INF
			var now := PackedVector3Array()
			for pv in (a[0] as Array):
				var q: Vector3 = (body.transform * _in_model(pv[0])) * (pv[1] as Vector3)
				now.append(q)
				lo = minf(lo, q.y)
			var off := Vector2.ZERO
			var m := 0
			for i in range(now.size()):
				if now[i].y <= lo + PLANT_PIVOT * maxf(1.0, _size):
					off += (a[1] as PackedVector2Array)[i] - Vector2(now[i].x, now[i].z)
					m += 1
			if m == 0 or (off / float(m)).length() < 0.001:
				continue
			off /= float(m)
			var deg_now := {}
			for kj in trio:
				deg_now[kj] = (_act_rot.get(kj, Vector3.ZERO) as Vector3) + (_gait_rot.get(kj, Vector3.ZERO) as Vector3) + (_form_rot.get(kj, Vector3.ZERO) as Vector3)
			var end_at := body.transform * _in_model(joints[trio[2]]).origin + Vector3(off.x, 0.0, off.y)
			var turns := _reach_limb(trio, body.transform.affine_inverse() * end_at, deg_now)
			for kj in turns.keys():
				limb_add[kj] = limb_add.get(kj, []) + [[t, turns[kj]]]
		body.position -= Vector3(shift.x, 0.0, shift.y)
		for kj in limb_keys.keys():
			var own := Vector3.ZERO
			if (f["curves"] as Dictionary).has(kj):
				var v: Array = curve_at(f["curves"][kj], t)
				own = Vector3(float(v[0]), float(v[1]), float(v[2]))
			var add := Vector3.ZERO
			var rows: Array = limb_add.get(kj, [])
			if not rows.is_empty() and is_equal_approx(float(rows[rows.size() - 1][0]), t):
				add = rows[rows.size() - 1][1]
			limb_keys[kj].append([t, own.x + add.x, own.y + add.y, own.z + add.z])
	f["shift"] = curve(keys, dur, "linear")
	for kj in limb_keys.keys():
		f["curves"][kj] = curve(limb_keys[kj], dur, "linear")
	_form_t[DEATH] = saved_t
	_forms_apply()
	_pose()


## The limb a planted joint ends: a leg's hip, knee and ankle for an ankle, an arm's shoulder, elbow and
## wrist (or hand) for a wrist or a hand; empty for anything else, which the body's shift alone holds.
func _limb_of(jn: String) -> Array:
	var trio: Array = []
	if jn.begins_with("ankle"):
		var s := jn.substr(5)
		trio = ["hip" + s, "knee" + s, jn]
	elif jn.begins_with("wrist") or jn.begins_with("hand"):
		var s := jn.substr(5) if jn.begins_with("wrist") else jn.substr(4)
		trio = ["shoulder" + s, "elbow" + s, jn]
	for k in trio:
		if not joints.has(k):
			return []
	return trio


## What a planted foot stands on as it is held: the points of the surfaces its joint carries within
## PLANT_SOLE of their lowest (every vertex, not only its hull's: a curled toe's inner curve stands on the
## floor too), each with where it stands along the floor (`shift` on, the body's way so far).
func _sole_of(node: Node, shift: Vector2) -> Array:
	var pts: Array = []
	var lo := INF
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and not n.has_meta("halo") and not n.has_meta("plume") and not n.has_meta("is_trace"):
			var xf := body.transform * _in_model(n)
			for v in _verts_of((n as MeshInstance3D).mesh):
				var q := xf * v
				pts.append([n, v, q])
				lo = minf(lo, q.y)
	var sole: Array = []
	var at := PackedVector2Array()
	for row in pts:
		if (row[2] as Vector3).y <= lo + PLANT_SOLE * maxf(1.0, _size):
			sole.append([row[0], row[1]])
			at.append(Vector2((row[2] as Vector3).x, (row[2] as Vector3).z) + shift)
	return [sole, at]


## How far a dying machine's body has gone along the floor over its planted feet (_plant_death), now.
func _death_shift() -> Vector3:
	if not dead or not forms.has(DEATH):
		return Vector3.ZERO
	var c: Dictionary = forms[DEATH].get("shift", {})
	if c.is_empty():
		return Vector3.ZERO
	var v := curve_at(c, float(_form_t[DEATH]))
	return Vector3(float(v[0]), 0.0, float(v[1]))


## A dying machine's lowest point held on its floor every frame of its fall, its own death's (the
## slump keeps to its own floor): the body lifted or lowered by what keeps it there, so it neither
## sinks through the floor nor floats as its pose turns in (Ryan, 16 November, the fourth notes:
## "The animation as a whole is a little janky"), and its landing's hop laid on top. A death in the
## ground keeps to none (its `buried`, the burrowed Mole's: Ryan, 2 December, "It needs a burrowed
## death animation so it doesnt pop out"): the earth holds it where its pose puts it.
func _hold_death_floor() -> void:
	if not dead or not forms.has(DEATH) or body == null or model == null or bool(forms[DEATH].get("buried", false)):
		return
	var low := _lowest_under(model, body.transform)
	if low == INF:
		return
	var fix := _body_rest_pos.y - low
	_death_lift += fix
	body.position.y += fix
	if _impact >= 0.0:
		body.position.y += impact_hop(_impact) * _impact_k * maxf(1.0, _size)


## Seconds from its kill to its death's landing, where its pose's fall meets the floor (before any tip
## past it): what its view times a flyer's or a hover's way down to, so the two land together at speed
## (MechView3D.lose). Below nought for a machine with no death of its own: it slumps, and its view
## lands it on its own clock.
func death_lands_at() -> float:
	if not forms.has(DEATH):
		return -1.0
	var f: Dictionary = forms[DEATH]
	return float(f.get("topple_from", f["duration"]))


## Seconds from its kill until its death has played (kill): its fall, a tip past it and the landing's
## beat, else the slump settled (SLUMP_SETTLE of COLLAPSE_HEFT after COLLAPSE_AT), and every lit part
## guttered out. What the skirmish waits on before the fight moves on (SkirmishScreen._land_deaths);
## its spins running down and its maker's death sound ring on past it. Nought while it stands.
func death_seconds() -> float:
	if not dead:
		return 0.0
	var end := _gutter_end
	if forms.has(DEATH) and bool(_form_on.get(DEATH, false)):
		var f: Dictionary = forms[DEATH]
		var d := float(f["duration"])
		end = maxf(end, d)
		if str(f.get("ease", "fall")) == "fall" and not bool(f.get("buried", false)):
			end = maxf(end, float(f.get("topple_from", d)) + IMPACT_S)   # its landing's beat (_forms_step)
		if float(f.get("topple_angle", 0.0)) >= deg_to_rad(TOPPLE_BEAT):
			end = maxf(end, d + IMPACT_S)   # and again as a long tip comes to rest
	else:
		end = maxf(end, COLLAPSE_AT + SLUMP_SETTLE * COLLAPSE_HEFT)
	return end


## How far its lowest point stands off its floor as it is posed now, in its own frame: where a dying
## machine's view starts it down from, so nothing jumps as its death holds that point on the floor
## (_hold_death_floor; a flyer's wings reach below its origin, a hover's skirt stands above it).
func floor_gap() -> float:
	if model == null or body == null:
		return 0.0
	var low := _lowest_under(model, body.transform)
	return 0.0 if low == INF else low - _body_rest_pos.y


## A fall's one stretch, 0 to 1 over `u` 0 to 1: slow at first and arriving at FALL_HIT times its mean
## speed, as a death's fall eases (curve's "fall").
static func fall_k(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return (FALL_HIT - 2.0) * u * u * u + (3.0 - FALL_HIT) * u * u


## A death's landing `t` seconds after it lands: a hop off what it landed on and back, as a share of
## its size (a second smaller one after), and a rock about its pitch in degrees, dying away over
## IMPACT_S; nothing before it lands or after. Its death's impact scales both (_impact_k).
static func impact_hop(t: float) -> float:
	if t < 0.0 or t >= IMPACT_S:
		return 0.0
	var u := t / IMPACT_S
	if u < 0.6:
		return IMPACT_HOP * sin(PI * u / 0.6)
	return IMPACT_HOP * 0.3 * sin(PI * (u - 0.6) / 0.4)


static func impact_rock(t: float) -> float:
	if t < 0.0 or t >= IMPACT_S:
		return 0.0
	var u := t / IMPACT_S
	return IMPACT_ROCK * sin(TAU * 1.5 * u) * (1.0 - u)


## Where the machine lies now over its floor (its body's rest height, or what a slumped flyer's view
## lands it on): {"low": its lowest point's height off the floor, "top": its highest's, "size": its
## size, "touching": the
## joints whose parts lie within `touch` of its size of its lowest point ("hull" for what no joint
## carries), "margin": how far its middle lies inside the outline of what touches, a share of its
## size, below zero where it would tip, and "tips": which way it would go then (forward, back,
## left, right)}. Read on the hulls' corners, as the death's settle reads them; the middle is every
## vertex's. A death rests when its margin is above zero (16 November: one propped on an arm's
## tip, or on its fists with its legs in the air, did not; tools/death_floor.gd, the tests).
func rest_of(touch := 0.02) -> Dictionary:
	var frame := body.transform   # the body's parent's frame, as the death's settle reads it
	var floor_y := _body_rest_pos.y + collapse_floor
	var by_node := {}
	for jn in joints.keys():
		by_node[joints[jn]] = str(jn)
	var parts: Array = []   # [joint, PackedVector3Array of its hull's corners where it lies now]
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var mid := Vector3.ZERO
	var count := 0
	var stack: Array = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		for c in n.get_children():
			stack.append(c)
		if not (n is MeshInstance3D) or n.has_meta("halo") or n.has_meta("plume") or n.has_meta("is_trace"):
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := frame * _in_model(mi)
		var pts := PackedVector3Array()
		for v in _hull_of(mi.mesh):
			var p := xf * v
			pts.append(p)
			lo = lo.min(p)
			hi = hi.max(p)
		var c: Array = _centroid_of(mi.mesh)
		mid += (xf * (c[0] as Vector3)) * float(c[1])
		count += int(c[1])
		var owner := "hull"
		var up := mi.get_parent()
		while up != null and up != model:
			if by_node.has(up):
				owner = by_node[up]
				break
			up = up.get_parent()
		parts.append([owner, pts])
	if parts.is_empty() or count == 0:
		return {}
	var size := (hi - lo).length()
	var band := lo.y + touch * size
	var foot := PackedVector2Array()
	var touching := {}
	for part in parts:
		for p in (part[1] as PackedVector3Array):
			if p.y <= band:
				foot.append(Vector2(p.x, p.z))
				touching[part[0]] = true
	var m := mid / float(count)
	var m2 := Vector2(m.x, m.z)
	var hull := Geometry2D.convex_hull(foot)
	var margin := -INF
	var tips := ""
	if hull.size() >= 4:
		var near := hull[0]
		for k in range(hull.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(m2, hull[k], hull[k + 1])
			if q.distance_to(m2) < near.distance_to(m2):
				near = q
		margin = m2.distance_to(near) * (1.0 if Geometry2D.is_point_in_polygon(m2, hull) else -1.0) / size
		if margin <= 0.0:
			var d := m2 - near
			tips = ("forward" if d.y < 0.0 else "back") if absf(d.y) >= absf(d.x) else ("right" if d.x > 0.0 else "left")
	elif not foot.is_empty():
		margin = -m2.distance_to(foot[0]) / size
	return {"low": (lo.y - floor_y) / size, "top": (hi.y - floor_y) / size, "size": size, "touching": touching.keys(), "margin": margin, "tips": tips}


## How much of its light a lost machine's lit part keeps `t` seconds into guttering out: a stutter
## of dips and catches, each catch dimmer, to nothing at GUTTER.
static func gutter_k(t: float) -> float:
	if t >= GUTTER:
		return 0.0
	var f := t / GUTTER
	var fade := (1.0 - f) * (1.0 - f)
	var stutter := 0.35 if fmod(t, 0.13) < 0.05 else 1.0
	return fade * stutter


## The next act: random among the machine's own, never the one just played (Ryan, 2
## October). With the debug switch naming an act, that act.
func choose() -> Dictionary:
	var set_now := act_set()
	if set_now.is_empty():
		return {}
	if not debug.is_empty() and debug != "1":
		for a in set_now:
			if str(a["name"]) == debug:
				return a
	# An act may be for the map or the skirmish alone (Ryan, 5 October: the Kite's loop
	# and circle mean nothing in the skirmish's frame); this machine plays what fits its place.
	# An act that is a weapon's firing alone (its `idle` false: the Nemesis's punches) never plays at rest.
	var here: Array = set_now.filter(func(a): return bool(a.get("idle", true)) and (place.is_empty() or (a.get("places", []) as Array).is_empty() or (a.get("places", []) as Array).has(place)))
	if here.is_empty():
		return {}
	if here.size() == 1:
		return here[0]
	var pool: Array = here.filter(func(a): return str(a["name"]) != last_act)
	return pool[_rng.randi_range(0, pool.size() - 1)]


## The acts the machine may play now: none while a form turns; a form held all the way in
## plays its own when it has any (the sealed Polar Bear's, from its hunkered pose; Ryan, 29
## October); else the machine's own, less any that moves a joint a held form keeps (the
## sealed Polar Bear presents no guns it has sunk).
func act_set() -> Array:
	var held := {}
	for name in forms.keys():
		var on := bool(_form_on[name])
		var t := float(_form_t[name])
		if (on and t < float(forms[name]["duration"])) or (not on and t > 0.0):
			return []
		if on:
			if not (forms[name]["acts"] as Array).is_empty():
				return forms[name]["acts"]
			for jn in (forms[name]["curves"] as Dictionary).keys():
				held[jn] = true
	if held.is_empty():
		return acts
	return acts.filter(func(a): return not _keys_any(a, held))


## A fixed weapon fires with its own act (Ryan, 31 October: "For the locked weapons, go for ones
## that are cheapest to do first, where pre-existing animation work has already been looked at
## that you can leverage"): the slice of an idle act the sidecar names for it (`fires`) plays now,
## from `lead` seconds before its start, the act playing cut short, its servos snappier than an
## idle act's so the wind-up lands on the blow. False when it has none, or a held form keeps the
## joints its act moves (the sealed Polar Bear's rack): the spend strikes as before.
func fire_act(cid: String, lead := 0.0) -> bool:
	var f := fire_slice(cid)
	if f.is_empty() or not _play_slice(f, lead):
		return false
	_fire_turn[cid] = int(_fire_turn.get(cid, 0)) + 1
	return true


## A weapon on a hidden mount fires with the model's one slice for them (the sidecar's
## `hidden_fire`; 16 November: the Cottonmouth's guns, hidden inside its drum, fire as the drum's
## shot, a chamber's worth of the ranging turning two chambers on, Ryan, 3 November: "Shots
## moving two makes sense"), as a fixed weapon's slice plays (fire_act). False with none.
func fire_hidden(lead := 0.0) -> bool:
	return not hidden_fire.is_empty() and _play_slice(hidden_fire, lead)


## How long the hidden mounts' slice winds up before its blow, and how long it plays (fire_wind,
## fire_span); nought with none.
func hidden_wind() -> float:
	if hidden_fire.is_empty() or not hidden_fire.has("blow"):
		return 0.0
	return maxf(0.0, float(hidden_fire["blow"]) - float(hidden_fire.get("from", 0.0)))


func hidden_span() -> float:
	return 0.0 if hidden_fire.is_empty() else maxf(0.0, float(hidden_fire.get("to", 0.0)) - float(hidden_fire.get("from", 0.0)))


## Play a firing slice now ({act, from, to}), from `lead` seconds before its start, the act playing
## cut short, its servos snappier than an idle act's. False when the act is not among those this
## machine may play now (a held form keeps its joints).
func _play_slice(f: Dictionary, lead: float) -> bool:
	var act: Dictionary = {}
	for a in act_set():
		if str(a["name"]) == str(f.get("act", "")):
			act = a
	if act.is_empty():
		return false
	if not _current.is_empty():
		_end_act()
	_start(act)
	_t = maxf(0.0, float(f.get("from", 0.0)) - lead)
	_until = float(f.get("to", act.get("duration", 0.0)))
	_act_heft = minf(_act_heft, FIRE_HEFT)
	_evaluate_act()
	_pose()
	return true


## The firing slices a sidecar names for a fixed component: one {act, from, to[, blow]}, or several
## that take turns (Ryan, 3 November, of the Ammit: it "can also afford two different Claw
## animations since it's got 4 and will use them often").
func fire_slices(cid: String) -> Array:
	var f = fires.get(cid, null)
	if f is Dictionary:
		return [f]
	if f is Array:
		return (f as Array).filter(func(s): return s is Dictionary)
	return []


## The slice that fires next, the slices taking turns; empty when the component fires with none.
func fire_slice(cid: String) -> Dictionary:
	var all := fire_slices(cid)
	if all.is_empty():
		return {}
	return all[int(_fire_turn.get(cid, 0)) % all.size()]


## How long the next slice winds up before its blow (its `blow`, the act's seconds at which the blow
## lands, after its `from`): the caller holds the blow's sound and its landing until then (Ryan, 3
## November: a weapon that "won't be fired every round" is "worth a little longer time"). Nought for
## a slice that starts just before its blow.
func fire_wind(cid: String) -> float:
	var s := fire_slice(cid)
	if s.is_empty() or not s.has("blow"):
		return 0.0
	return maxf(0.0, float(s["blow"]) - float(s.get("from", 0.0)))


## How long the next slice plays, start to end: an aim held on its target waits it out.
func fire_span(cid: String) -> float:
	var s := fire_slice(cid)
	return 0.0 if s.is_empty() else maxf(0.0, float(s.get("to", 0.0)) - float(s.get("from", 0.0)))


## Start a named act now, among those it may play first, then its own and its forms'; false
## when the machine has no act of that name.
func play(name: String) -> bool:
	var every: Array = act_set() + acts
	for f in forms.values():
		every += f["acts"]
	for a in every:
		if str(a["name"]) == name:
			_start(a)
			_evaluate_act()
			_pose()
			return true
	return false


func _start(a: Dictionary) -> void:
	_unlock_spins()
	_current = a
	_t = 0.0
	_until = -1.0
	_lock_spins(a)
	last_act = str(a["name"])
	var duration := float(a.get("duration", 0.0))
	var ease := str(a.get("ease", "smooth"))
	_act_heft = float(a.get("heft", heft))
	_curves = {}
	var tracks: Dictionary = a.get("tracks", {})
	for name in tracks.keys():
		if joints.has(name):
			_curves[name] = curve(tracks[name], duration, ease)
	if not a.get("body", []).is_empty():
		_curves[BODY] = curve(a["body"], duration, ease)
	_glow = []
	for g in a.get("glow", []):
		var mats: Array = []
		for part in g.get("parts", []):
			mats.append_array(_lit_materials(str(part)))
		var base: Array = []
		for m in mats:
			base.append(_rest_of(m))
		_glow.append({"curve": curve(g.get("keys", []), duration, ease), "mats": mats, "base": base})


## The act is over: its glows go back to rest and its asks to nothing, and the servos bring
## every part home from wherever its weight has carried it, each angle first taken the short
## way round (a loop or a spin ends a whole turn on, which is the pose it started in, so it
## never unwinds; Ryan, 5 October).
func _end_act() -> void:
	_unlock_spins()
	for name in _servo.keys():
		var st: Array = _servo[name]
		var r: Vector3 = st[0]
		st[0] = Vector3(wrapf(r.x, -180.0, 180.0), wrapf(r.y, -180.0, 180.0), wrapf(r.z, -180.0, 180.0))
	for g in _glow:
		for i in range(g["mats"].size()):
			_light_to(g["mats"][i], float(g["base"][i]), 1.0)
	_glow = []
	_current = {}
	_curves = {}
	_until = -1.0
	_want_rot.clear()
	_want_slide.clear()
	_body_want_rot = Vector3.ZERO
	_body_want_slide = Vector3.ZERO
	_wait = GAP_DEBUG if not debug.is_empty() else _rng.randf_range(GAP_MIN, GAP_MAX)
	# The forms a firing slice kept waiting, held now it has landed (set_form).
	var waiting := _form_after
	_form_after = {}
	for name in waiting:
		set_form(str(name), bool(waiting[name]))


## Park every spinner the act locks (its `locks`): from where its turn stands to its next step
## ahead, the way it turns (never back), eased over PARK_TIME in tick, then held.
func _lock_spins(a: Dictionary) -> void:
	for jn in a.get("locks", []):
		var name := str(jn)
		if not spinners.has(name) or not spin_steps.has(name):
			continue
		var step := float(spin_steps[name])
		var from := float(_spun[name])
		var r: Array = spinners[name]
		var to := (ceilf(from / step - 0.0001) if lerpf(float(r[0]), float(r[1]), _blend) >= 0.0 else floorf(from / step + 0.0001)) * step
		_locked[name] = [from, to, 0.0]


## Let every locked spinner go: the act's own turn on it (whole steps) goes into its turn, so it
## never unwinds, and its idle turn takes up again from where it stands.
func _unlock_spins() -> void:
	for name in _locked.keys():
		var ax := ["pitch", "yaw", "roll"].find(str(meta.get(name, {}).get("axis", "pitch")))
		var turned := float(_spun[name])
		if _servo.has(name):
			var st: Array = _servo[name]
			var r: Vector3 = st[0]
			var v: Vector3 = st[1]
			turned += r[ax]
			r[ax] = 0.0
			v[ax] = 0.0
			st[0] = r
			st[1] = v
		if _act_rot.has(name):
			var ar: Vector3 = _act_rot[name]
			ar[ax] = 0.0
			_act_rot[name] = ar
		_spun[name] = fposmod(turned, 360.0)
	_locked.clear()


## Whether the act playing holds a spinner parked (its `locks`).
func spin_locked(name: String) -> bool:
	return _locked.has(name)


## What the act asks of each part at this moment: the servos chase it (_follow).
func _evaluate_act() -> void:
	for name in _curves.keys():
		var v := curve_at(_curves[name], _t)
		if name == BODY:
			_body_want_slide = Vector3(float(v[0]), float(v[1]), float(v[2]))
			_body_want_rot = Vector3(float(v[4]), float(v[3]), float(v[5])) if v.size() >= 6 else Vector3.ZERO   # authored (yaw, pitch, roll)
			continue
		_want_rot[name] = Vector3(float(v[0]), float(v[1]), float(v[2]))
		_want_slide[name] = Vector3(float(v[3]), float(v[4]), float(v[5])) if v.size() >= 6 else Vector3.ZERO
	for g in _glow:
		var k := float(curve_at(g["curve"], _t)[0]) + 1.0   # the keys are offsets from rest: 0 is the base light
		for i in range(g["mats"].size()):
			_light_to(g["mats"][i], float(g["base"][i]), k)


## The machine's weight (Ryan, 4 October, the third pass: heavy, with inertia, real machines
## and not toys): every part an act moves, and the body, is driven to what the act asks by
## a servo, a mass on a spring a touch under critical damping, so it gathers speed, carries
## a little past its mark and settles, `heft` seconds its time constant. A wheel the gait
## spins takes the act's keys as they are. A part home and still drops out.
func _follow(dt: float) -> void:
	var w := 1.0 / maxf(0.02, COLLAPSE_HEFT if dead else (_act_heft if not _current.is_empty() else heft))
	var names := {}
	for name in _servo.keys():
		names[name] = true
	for name in _want_rot.keys():
		names[name] = true
	if _body_want_rot != Vector3.ZERO or _body_want_slide != Vector3.ZERO:
		names[BODY] = true
	for name in names.keys():
		var want_r: Vector3 = _body_want_rot if name == BODY else _want_rot.get(name, Vector3.ZERO)
		var want_s: Vector3 = _body_want_slide if name == BODY else _want_slide.get(name, Vector3.ZERO)
		var st: Array
		if _spin.has(name):
			st = [want_r, Vector3.ZERO, want_s, Vector3.ZERO]
		else:
			st = _servo.get(name, [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
			var vr: Vector3 = st[1] + (w * w * (want_r - (st[0] as Vector3)) - 2.0 * DAMPING * w * (st[1] as Vector3)) * dt
			var vs: Vector3 = st[3] + (w * w * (want_s - (st[2] as Vector3)) - 2.0 * DAMPING * w * (st[3] as Vector3)) * dt
			st = [(st[0] as Vector3) + vr * dt, vr, (st[2] as Vector3) + vs * dt, vs]
		var home: bool = want_r == Vector3.ZERO and want_s == Vector3.ZERO and (st[0] as Vector3).length() < 0.02 \
			and (st[1] as Vector3).length() < 0.05 and (st[2] as Vector3).length() < 0.005 and (st[3] as Vector3).length() < 0.01
		if home:
			_servo.erase(name)
			st = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		else:
			_servo[name] = st
		if name == BODY:
			_body_act_rot = st[0]
			_body_act_slide = st[2]
		elif home:
			_act_rot.erase(name)
			_act_slide.erase(name)
		else:
			_act_rot[name] = st[0]
			_act_slide[name] = st[2]


## Rest plus the act plus the gait plus the strikes, clamped to the joint's limits, on every
## joint; the body's rest plus its act and gait tracks.
func _pose() -> void:
	var open_k := ajar_open()
	for name in joints.keys():
		var j: Node3D = joints[name]
		var deg: Vector3 = _act_rot.get(name, Vector3.ZERO) + _gait_rot.get(name, Vector3.ZERO) + _form_rot.get(name, Vector3.ZERO)
		var ajar_slide := Vector3.ZERO
		if open_k > 0.0 and ajar.has(name):
			var span: Array = _ajar_span.get(name, [Vector3.ZERO, Vector3.ZERO])
			deg += ajar_share((ajar[name][0] as Vector3) * open_k, span[0], _act_rot.get(name, Vector3.ZERO))
			ajar_slide = ajar_share((ajar[name][1] as Vector3) * open_k, span[1], _act_slide.get(name, Vector3.ZERO))
		var kick := Vector3.ZERO
		for st in _strikes:
			if st["joint"] == name:
				deg += (st["vec"] as Vector3) * _strike_envelope(st)
				kick += (st.get("slide", Vector3.ZERO) as Vector3) * _strike_envelope(st)
		if not _aim.is_empty() and _aim["joint"] == name:
			deg.y += float(_aim["deg"]) * aim_envelope()
		if _held_aim.has(name):
			var h: Dictionary = _held_aim[name]
			deg.y = lerpf(deg.y, float(h["cur"]) - body_yaw(), float(h["k"]))   # its line on the field, the body's turn taken off it
		var m: Dictionary = meta.get(name, {})
		deg = clamp_degrees(deg, m.get("limits", {}))
		if _spun.has(name):
			deg[["pitch", "yaw", "roll"].find(str(m.get("axis", "yaw")))] += float(_spun[name])
		j.rotation = _rest[name] + euler_of(deg)
		var slide: Vector3 = _act_slide.get(name, Vector3.ZERO) + _gait_slide.get(name, Vector3.ZERO) + _form_slide.get(name, Vector3.ZERO) + kick + ajar_slide
		if slide != Vector3.ZERO or j.position != _rest_pos[name]:
			j.position = _rest_pos[name] + offset_of(slide)
	if body != null:
		var recoil := Vector3.ZERO
		var rock := Vector3.ZERO
		for st in _strikes:
			if st["joint"] == BODY:
				recoil += (st["slide"] as Vector3) * _strike_envelope(st)
				rock += (st["vec"] as Vector3) * _strike_envelope(st)   # a jolt's nose rocking up
		var turn := Vector3(0.0, float(_aim["deg"]) * aim_envelope(), 0.0) if not _aim.is_empty() and _aim["joint"] == BODY else Vector3.ZERO
		var landing := Vector3(impact_rock(_impact) * _impact_k, 0.0, 0.0)   # a death's landing rocks it on what it landed on
		body.position = _body_rest_pos + offset_of(_body_act_slide + _body_move_slide + _form_body_slide) + recoil + _death_shift()
		body.rotation = _body_rest_rot + euler_of(_body_act_rot + _body_move_rot + _form_body_rot + turn + rock + landing)
		var tipped := _topple_now()   # a death going on falling past its pose, over the edges it tips across
		if tipped != Transform3D.IDENTITY:
			body.transform = tipped * body.transform
		body.position.y += _death_lift


# ---------------------------------------------------------------- movement

## Cyclic keys sampled at a phase (the curve through them, at once): for one look, not a
## frame loop; the rig keeps its gait's curves from setup.
static func sample_cycle(keys: Array, phase: float, ease: String = "smooth") -> Array:
	if keys.is_empty():
		return []
	return curve_at(cycle_curve(keys, ease), fposmod(phase, 1.0))


## One frame of movement. `speed` is model units a second along the travel; `aim` the bearing
## of the travel relative to the body's facing, radians, positive left (a Dingo strafing
## left aims its casters +90 degrees); `turn` how fast the facing is turning, radians a
## second, positive left; `left` the model units still to travel before it stops, when the
## driver knows them (the map's move: its landing lands on them), INF when it does not; `ahead`
## the way ahead, for a walker that plans its footfalls (a sidecar's `move.plan`), when the driver
## knows it: where the machine will be at each moment on, AHEAD_STEP seconds apart, as a Vector3,
## x and y its place in its own frame as it stands now (x across, y along z) and z the turn it will
## have made, ending where it comes to rest. Zero speed is standing, and the gait settles back
## over a moment.
func drive(speed: float, aim: float, turn: float, delta: float, left: float = INF, ahead: Array = []) -> void:
	if model == null or delta <= 0.0:
		return
	var prev := _speed
	_speed = lerpf(_speed, maxf(0.0, speed), 1.0 - exp(-delta / 0.12))
	_accel = lerpf(_accel, (_speed - prev) / delta, 1.0 - exp(-delta / 0.15))
	# Standing, a machine with a turn option steps round by it, at that option's stride, or on its own feet at
	# it where the option stands it on two turning ankles (_spot_key), which are then planted as it turns
	# though its own gait takes off and lands.
	var spot := _spot_key()
	var by_turn := not _turn_gait.is_empty() and speed <= 0.5 and spot == "main"
	var step := float((_turn_gait["gait"] if not _turn_gait.is_empty() and speed <= 0.5 else gait).get("stride", 40.0))
	# A planned walker's stride counts the way its feet go round (_plan_round), so a foot stands through no more of
	# the turn than it does of a stride (Ryan, 8 December, of the Polar Bear's: "Pivot still needs fixing"): at
	# PIVOT_STEP of its stride its body turned a quarter turn and more while a foot stood, which no leg reaches.
	var round := PLAN_ROUND * _plan_round() if bool(move.get("plan", false)) and not by_turn else PIVOT_STEP * maxf(1.0, step)
	# Travelling in the gait it starts and stops in, its turn steps that gait round as often as it would its own,
	# a shorter stride counting as much of a step as a longer: the Clydesdale's trot, 55 units to its gallop's 88,
	# went round a sharp corner at two and a half steps a second (Ryan, 14 December: "Still hot steps really fast
	# through the corner"; of the trot at one and a fifth, 6 October: "a little too quick").
	var gait_share := 1.0
	if not _start_gait.is_empty() and not by_turn:
		gait_share = 1.0 - start_weight() * (1.0 - maxf(1.0, float((_start_gait["gait"] as Dictionary).get("stride", 40.0))) / maxf(1.0, float(gait.get("stride", 40.0))))
	# And, under way, the way its turning ankles let its feet stand (_plan_stand): no foot through more of a
	# turn than its ankle holds.
	var stand := _plan_stand() if bool(move.get("plan", false)) and not by_turn else 0.0
	var pivot := _pivot_rate(turn, _speed, round, gait_share, stand)
	# The way ahead, with the stride each moment of it comes after: its travel and its stepping round, as here.
	_ahead = []
	var gone := Vector4.ZERO
	for a in ahead:
		var to: Vector3 = a
		var pace := Vector2(to.x - gone.x, to.y - gone.y).length() / AHEAD_STEP
		gone = Vector4(to.x, to.y, to.z, gone.w + pace * AHEAD_STEP + _pivot_rate((to.z - gone.z) / AHEAD_STEP, pace, round, gait_share, stand) * AHEAD_STEP)
		_ahead.append(gone)
	moving = speed > 0.5 or pivot > 0.0
	var turning := by_turn and pivot > 0.0
	# A run turning on the spot never runs in place (Ryan, 5 December, of the Cassowary's: "some strange
	# little hops"): its gait stays down and it steps round a foot at a time (_planting). So does a biped
	# whose ankles turn (of the Nemesis's walk in place: "Slippy and jerky"), each foot landing turned.
	# A walker with a pivot stance takes it to turn on the spot, and stands by the limbs it leaves down (Ryan,
	# 10 December, of the Baboon: "It can pick its hands up when it pivots and go full biped for that").
	var stance := not _pivot_hold.is_empty()
	_pivot_up = move_toward(_pivot_up, 1.0 if stance and speed <= 0.5 and pivot > 0.0 else 0.0, delta / PIVOT_RISE)
	# Each limb the stance lifts by its own share of it: the stance's, but walking out of it, when it comes down
	# with its gait's swing (_pivot_swings).
	var walks_out := stance and speed > 0.5 and _start_gait.is_empty()
	if stance and not walks_out:
		_pivot_shares(delta)
	_rounding = not by_turn and speed <= 0.5 and pivot > 0.0 and (_runs() or _feet_turn())
	var target := 1.0 if moving and not turning and not _rounding else 0.0
	var stood := _blend < 0.05 or (not _landing.is_empty() and _landed >= 1.0)   # nothing of the gait showing as this frame begins: standing, or landed
	var plants := _plants_feet() or spot == "turn"
	# The rate its stride goes at: the travel, and a step round on the spot; a run's never under RUN_CADENCE
	# of its full speed's, its weight the share of that the stride's own rate carries, which falls only as
	# the speed does (a step round giving way to the travel as it sets off shortens nothing).
	var cycle := maxf(0.0, speed) + pivot
	var was := _speed_was
	_speed_was = speed
	var run := target > 0.0 and _runs()
	if run:
		var least := RUN_CADENCE * maxf(1.0, top_speed)
		target = minf(1.0, cycle / least) if speed < was else maxf(_blend, minf(1.0, cycle / least))
		cycle = maxf(cycle, least)
	_stride_k = target if run else 1.0
	_cycle_rate = cycle
	var rate := MOVE_BLEND_IN if target > 0.0 else MOVE_BLEND_OUT
	var showing := _blend > 0.0   # some of the gait in as the frame begins (a run's comes down to a stop with its speed, to nothing as it stops)
	# A walker sets off with its cycle where its feet are nearest where they stand (_square_starts), so it
	# steps off from them rather than out from under them (as it sets off: a run's weight comes up with its
	# speed, and down with it to a stop); with a foot off the floor as it does, where its cycle has that foot
	# up (_start_phase). Squaring up after a walk, its stride still has its feet where the walk left them and
	# goes on from there; once it has stepped round on the spot its stride has them nowhere (_rounded), and it
	# starts as from standing: the turn onto its way done a frame before it rolled, a squaring one frame old
	# kept the Ammit's stride where its step round had left it, its right foot in the last of a swing, dragged
	# 7 units along the floor (Ryan, 14 December: "getting into and out of the pivot, the takeoff and landing").
	if _rounding:
		_rounded = true
	if target > 0.0 and was <= 0.5:
		if plants and _blend < 0.05 and (_square.is_empty() or _rounded) and _start_gait.is_empty() and not dead and not _square_plan("main").is_empty():
			_main_offset = _start_phase() * maxf(1.0, float(gait.get("stride", 40.0))) - _dist
		_rounded = false
	_blend = move_toward(_blend, target, delta / rate)
	_turn_blend = move_toward(_turn_blend, 1.0 if turning else 0.0, delta / (MOVE_BLEND_IN if turning else TURN_BLEND_OUT))
	var stride_main := maxf(1.0, float(gait.get("stride", 40.0)))
	var was_at := (_dist + _main_offset) / stride_main   # where its stride is, counted on from its start
	# The stride counts the travel itself, never the smoothed speed: that trailed the body, so a
	# foot down was dragged along as it pulled away and shoved on as it stopped.
	_dist += (maxf(0.0, speed) + pivot) * delta
	if run:
		_main_offset += (cycle - maxf(0.0, speed) - pivot) * delta   # a run's stride kept at its least cadence, ahead of its travel
	# Its last strides planned (Ryan, 6 December, of the Nemesis and the Cassowary: "over or undershooting
	# the steps and having to correct their stance"): over its last STOP_PLAN strides of travel its stride
	# goes at the rate that brings it to a phase it stops at (_square_stops), the one nearest where its own
	# would, as its travel runs out, so it stops on its feet rather than stepping them square after. Never a
	# run's (of the Cassowary's, so planned: "lost its loping gait and is hot stepping its legs fast"): its
	# stride runs on ahead of its travel as it slows, so the travel left says little of the strides left.
	# Nor while a turn steps its stride round faster than its travel does (`pivot`): that share of its stride
	# is no travel, and its stop is planned again once the turn is through. Held to its travel through a sharp
	# corner a stride and a half from its stop, the Ammit's stride went at under half the rate its feet's
	# landings were planned by, and each stood through three times the turn it had landed for (Ryan, 12
	# December: "there shouldn't be any cadence changes when turning").
	var stops: Array = _square_stops.get("main", [])
	if plants and not run and _start_gait.is_empty() and not dead and speed > 0.5 and not pivot > 0.0 and left > 1e-3 and left < STOP_PLAN * stride_main and not stops.is_empty():
		if is_nan(_stop_at):
			var natural := (_dist + _main_offset + left) / stride_main
			_stop_at = INF
			for st in stops:
				for k in [-1.0, 0.0, 1.0]:
					var at: float = floorf(natural) + float(st) + float(k)
					if at > was_at + 1e-4 and absf(at - natural) < absf(_stop_at - natural):
						_stop_at = at
		var want := was_at + (_stop_at - was_at) * minf(1.0, maxf(0.0, speed) * delta / left)
		_main_offset += (want - (_dist + _main_offset) / stride_main) * stride_main
	else:
		_stop_at = NAN
	if moving and not _square.is_empty():
		_cut_square()
	elif plants and not moving and _square.is_empty() and (showing or _plants.has("limbs")) and not dead:
		_square_up()   # its gait showing as it stops, or its feet where a step round on the spot left them
	if speed > 0.5 or _speed > 0.5:
		if _travel <= 0.0:
			if not _current.is_empty():
				_end_act()   # a pilot on the move has no hands free for an act: what it was at goes home as it sets off (and a takeoff's feet stay planted)
			_set_off(stood)
			_off = 0.0 if stood and not _takeoff.is_empty() else -1.0
			_off_w = 1.0
			_landed = 0.0
		_travel += _speed * delta
		if _off >= 0.0:
			# Over the travel itself, so a foot the takeoff plants stays planted; a stop before it is
			# through stands it down as the gait's own blend goes, from wherever it stood.
			_off += maxf(0.0, speed) * delta
			_off_w = move_toward(_off_w, 1.0 if speed > 0.5 else 0.0, delta / (MOVE_BLEND_IN if speed > 0.5 else MOVE_BLEND_OUT))
			if _off >= float(_takeoff["length"]) or _off_w <= 0.0:
				_off = -1.0
	else:
		_travel = 0.0
		_handing = false
		_off = -1.0
	# Its landing over the travel left, never back; a stop with some still to land finishes it
	# where it stands, and one with none begun (no travel left was given: the hangar's Walk let go)
	# has stood down by the gait's own blend.
	if not _landing.is_empty():
		if _travel > 0.0 and left < float(_landing["length"]):
			_landed = maxf(_landed, 1.0 - maxf(0.0, left) / float(_landing["length"]))
		elif _travel <= 0.0:
			_landed = move_toward(_landed, 1.0, delta / LANDING_FINISH) if _landed > 0.0 else 1.0
	# It banks by the share of its turn its path makes: turning onto its way as it sets off, its path straight
	# under it, it banked into that turn and out again into a corner the other way (Ryan, 10 December: "It's
	# not just walkers, I have the same thing on fliers and hovers"). Both eased alike, and half its turn made
	# by its path earns the whole bank (PATH_SHARE): between two corners the same way its path runs straight
	# a moment while it turns on, and its bank holds.
	var path_step := wrapf(aim - _aim_was, -PI, PI)
	_aim_was = aim
	var ease := 1.0 - exp(-delta / 0.3)
	_path_turn = lerpf(_path_turn, clampf(turn + (path_step / maxf(delta, 1e-4) if absf(path_step) < AIM_JUMP else 0.0), -PATH_TURN_MOST, PATH_TURN_MOST), ease)
	_turn_eased = lerpf(_turn_eased, clampf(turn, -PATH_TURN_MOST, PATH_TURN_MOST), ease)
	var cornering := turn * (clampf(PATH_SHARE * _path_turn / _turn_eased, 0.0, 1.0) if absf(_turn_eased) > 1e-4 else 1.0)
	var bank_want := float(move.get("bank", 0.0)) * clampf(-cornering / BANK_TURN, -1.0, 1.0) * clampf(_speed / BANK_SPEED, 0.0, 1.0)   # a left turn drops the left wing: roll negative
	_bank = lerpf(_bank, bank_want, ease)
	# A helicopter's tilt: it leans into its travel by its speed, nose down going forward,
	# nose up going back, the left side down going left (the roll is positive right-down). A
	# third number is the share of the nose-down it sheds in a turn, as it banks and pulls into
	# the corner (Ryan, 7 October, the nineteenth notes: a helicopter pulls into the turn after
	# banking, as a plane does), all of it at the turn rate that earns the whole bank.
	var tilt_spec: Array = move.get("tilt", [])
	if tilt_spec.size() >= 2:
		var share := clampf(_speed / MOVE_REF_SPEED, 0.0, 1.0)
		var pull := float(tilt_spec[2]) * clampf(absf(cornering) / BANK_TURN, 0.0, 1.0) if tilt_spec.size() >= 3 else 0.0
		var want := Vector2(-float(tilt_spec[0]) * cos(aim) * (1.0 - pull), -float(tilt_spec[1]) * sin(aim)) * share
		_tilt = _tilt.lerp(want, 1.0 - exp(-delta / 0.35))
	# Steered joints follow the turn on a servo, easing toward their limits (Ryan, 7 October,
	# the nineteenth notes: the Prairie Dog's wheels jumped from straight to full lock).
	var steer: Dictionary = gait.get("steer", {})
	for name in steer.keys():
		_steer[name] = lerpf(float(_steer.get(name, 0.0)), steer_soft(name, turn * float(steer[name])), 1.0 - exp(-delta / STEER_EASE))
	# The slide: a body with inertia sits off a path that turned under it, on the outside,
	# by how square the travel is to its facing (the Dingo's drift; a hovercraft's a little).
	var drift_want := float(move.get("slide", 0.0)) * DRIFT_UNITS * sin(aim) * clampf(_speed / MOVE_REF_SPEED, 0.0, 1.0)
	_drift = lerpf(_drift, drift_want, 1.0 - exp(-delta / 0.3))
	if walks_out:
		_pivot_swings()
	_evaluate_gait(aim, turn)
	if not _square.is_empty():
		_squaring(delta)
	elif _unsquare_t >= 0.0:
		_unsquaring(delta)
	if moving and plants and _turn_blend <= 0.0 and _square.is_empty() and not dead:
		_planting(maxf(0.0, speed), aim, turn, delta)
	else:
		_plants = {}
		_pose()


## The rate a turn on the spot steps its stride round at, in model units a second (drive): each foot going
## round a circle `round` units in radius, never faster than PIVOT_CAP of its full speed, fading out as it
## gathers PIVOT_FADE of its own (`speed`); a turn slower than PIVOT_MIN is a settle, not a step. A planned
## walker's is what the turn asks over its travel instead, so its stride never goes slower than its turn
## steps it round: slowed through a sharp corner its gait crawled while its body turned, and all four feet
## stepped to catch up at once (Ryan, 10 December, of the Polar Bear: "Its ankles still break in the sharp
## corner"). Travelling, its stride may go as fast as at its full speed: held to PIVOT_CAP its outer hind
## foot stood until its leg came up short, and stepped ("the most minor jitter in the bear turn, rear-outer
## leg"); `share` the stride showing over its own gait's where another shows (drive), so a shorter one steps
## as often; and under way round a circle never smaller than `stand` (_plan_stand), which its turning ankles
## ask.
func _pivot_rate(turn: float, speed: float, round: float, share: float = 1.0, stand: float = 0.0) -> float:
	if absf(turn) <= PIVOT_MIN:
		return 0.0
	if bool(move.get("plan", false)):
		return maxf(0.0, minf(absf(turn) * (maxf(round, stand) if speed > 0.5 else round), (1.0 if speed > 0.5 else PIVOT_CAP) * top_speed) * (share if speed > 0.5 else 1.0) - speed)
	return minf(absf(turn) * round, PIVOT_CAP * top_speed) * (1.0 - clampf(speed / PIVOT_FADE, 0.0, 1.0))


## The circle a planned walker's stride steps round under way so that no foot on a turning ankle stands
## through more of a turn than its ankle holds, in model units: twice what it may land leading the turn by
## (ANKLE_LEAD_MOST of its limit: it lands that far ahead of the body and lifts no further behind it), over
## what its stance takes of its stride. The Nemesis, its feet 12 units from its middle, stepped a slowed
## sharp corner round at its travel's rate alone, one stance through as much as 105 degrees of it at the
## worst of its stride, on an ankle that holds 96: the foot lifted early with the other in the air.
func _plan_stand() -> float:
	var stride := maxf(1.0, float(gait.get("stride", 40.0)))
	var far := 0.0
	for p in _square_plan("main"):
		var y: Array = ((meta.get(str(p["foot"]), {}) as Dictionary).get("limits", {}) as Dictionary).get("yaw", [])
		if int(p["side"]) != 2 or y.size() != 2:
			continue
		var span := 2.0 * deg_to_rad(minf(absf(float(y[0])), absf(float(y[1])))) * ANKLE_LEAD_MOST
		if span > 1e-3:
			far = maxf(far, _stance_share(p) * stride / span)
	return far


## The phase a walker's stride sets off at (drive): where its feet are nearest where they stand
## (_square_starts); with a foot off the floor as it sets off (a step round on the spot not yet down), the
## one of that and the phases it stops at (_square_stops) that has the most of its feet as they are, up or
## down, the first of them where they tie. Setting off at its start regardless, the Ammit's left foot lifted
## with its right still stepping round, neither down for eleven frames.
func _start_phase() -> float:
	var plan := _square_plan("main")
	var start := float(_square_starts.get("main", 0.0))
	var up: Array = []
	var any := false
	for p in plan:
		var is_up := _sole_low(p["sole"]) - float(p["floor"]) > SQUARE_TOUCH * float(p["rise"])
		up.append(is_up)
		any = any or is_up
	if not any:
		return start
	var best := start
	var least := INF
	var tries: Array = [start]
	tries.append_array(_square_stops.get("main", []))
	for at in tries:
		var off := 0.0
		for i in plan.size():
			if _cycle_down(plan[i], float(at)) == bool(up[i]):
				off += 1.0
		if off < least:
			least = off
			best = float(at)
	return best


## How far from the machine's middle the furthest of a planned walker's feet stands, in model units: the
## circle its stride steps round on the spot (drive).
func _plan_round() -> float:
	var far := 1.0
	for p in _square_plan("main"):
		far = maxf(far, Vector2((p["mid"] as Vector3).x, (p["mid"] as Vector3).z).length())
	return far


## Whether the rig keeps its gait's feet where they stand (_planting, _square_up, _square_starts):
## not for a gait that takes off or lands (TAKEOFF_FADE), whose own strides plant its feet, keyed
## to its travel and to the travel left.
func _plants_feet() -> bool:
	return _takeoff.is_empty() and _landing.is_empty()


## Whether its feet land by the way ahead (drive's `ahead`): a planned walker's footfalls (_plan_land), and
## the turn two feet stepping round on the spot land turned for (_heading_lead).
func reads_ahead() -> bool:
	var plan := _square_plan(_spot_key())
	return bool(move.get("plan", false)) or (plan.size() == 2 and plan.all(func(p: Dictionary) -> bool: return _ankle_turns(str(p["foot"]))))


## Whether it stands on two feet on turning ankles (_ankle_turns), which step round on the spot a foot at a
## time (drive's _rounding). A walker on four or six walks its gait in place: stepping round one at a time,
## a foot that waited its turn as the others stepped let the turn run past its ankle (the Whip Scorpion's
## held hind foot came to 155° off where it stood).
func _feet_turn() -> bool:
	var key := _spot_key()
	var plan := _square_plan(key)
	return (_plants_feet() or key == "turn") and not dead and plan.size() == 2 and plan.all(func(p: Dictionary) -> bool: return _ankle_turns(str(p["foot"])))


## The gait whose feet it steps round on turning on the spot (_square_plan's key): its turn option's
## ("turn") where that stands it on two feet on turning ankles, which then step round as any such feet do
## in place of the option played where it stands (Ryan, 10 December, of the Macaque: "I assume the pivot
## will share the nemesis code?"; its own gait, the dash, steps no foot); else its own ("main").
func _spot_key() -> String:
	if _turn_gait.is_empty():
		return "main"
	var plan := _square_plan("turn")
	return "turn" if plan.size() == 2 and plan.all(func(p: Dictionary) -> bool: return _ankle_turns(str(p["foot"]))) else "main"


## Whether its gait is a run (RUN_CADENCE): a walker's that flies between its steps (_square_plan) and
## names no gait to start in, which would carry it up to its speed.
func _runs() -> bool:
	return _plants_feet() and _start_gait.is_empty() and not dead and not _square_plan("main").is_empty() and bool(_square_flies.get("main", false))


## The debug drive this frame (RIFTGATE_MOVE_DEBUG): full speed on the map, or under =stop a move
## of the map's own, straight ahead from rest to rest at this machine's pace and pull away
## (MovePath), then a stand of STOP_DEBUG_REST, over and over. [speed, the travel still to go
## (INF where there is none to count: full speed, or standing)], as drive takes them.
func debug_drive(delta: float) -> Array:
	if not debug_stop:
		return [top_speed, INF]
	if _debug_path == null:
		_debug_path = MovePath.build([Vector2.ZERO, Vector2(0.0, -top_speed * STOP_DEBUG_RUN)], top_speed, float(move.get("accel", MovePath.ACCEL_DEFAULT)), true, float(move.get("decel", -1.0)))
	_debug_t = fmod(_debug_t + delta, _debug_path.duration + STOP_DEBUG_REST)
	if _debug_t >= _debug_path.duration:
		return [0.0, INF]
	var at: Array = _debug_path.at(_debug_t)
	return [float(at[2]), _debug_path.length() - float(at[3])]


## Squaring up as it stops (the bible's walker row: a planted foot never slides): a foot down stays
## where it stands while the body settles over it, and each foot steps back under the machine, in
## its gait's own order from where its cycle stopped and at its walk's cadence, the first at once; a
## foot caught off the floor steps first, from where it hangs. A limb's own joints hold the walk's
## pose they stopped in until its step and ease to rest across it, its two-link reach (_reach_limb,
## the deaths' own) keeping its foot where it stands, along its step and home at rest; the rest of
## the gait settles back as it always did. Nothing for a gait that steps no limb (_square_plan).
func _square_up() -> void:
	var key := "turn" if str(_plants.get("key", "")) == "turn" else ("start" if start_weight() >= 0.5 else "main")
	var plan := _square_plan(key)
	if plan.is_empty():
		return
	var g := _gait_of(key)
	var stride := maxf(1.0, float(g.get("stride", 40.0)))
	var phase := fposmod((_dist + (_main_offset if key == "main" else _start_offset)) / stride, 1.0)
	var cycle := stride / maxf(1.0, top_speed)   # seconds its cycle takes at full speed
	var frozen := {}
	var limbs: Array = []
	var soles: Array = []   # the middle of each foot's sole where it stands, and at rest
	for p in plan:
		for jn in p["joints"]:
			frozen[jn] = [_gait_rot.get(jn, Vector3.ZERO), _gait_slide.get(jn, Vector3.ZERO)]
		# Its step is its foot's joint's (_foot_joint), from where that stands to where it stands at rest.
		limbs.append({"trio": p["trio"], "foot": p["foot"], "joints": p["joints"], "high": p["high"], "side": p["side"], "lock": body.transform * _in_model(joints[p["foot"]]).origin,
			"swung": (p["joints"] as Array).any(func(jn) -> bool: return str((meta[jn] as Dictionary)["axis"]) == "yaw" or bool((meta[jn] as Dictionary)["radial"])),   # its root swings it round (_squaring)
			# a radial limb's end: its foot's heading as it stands, and its sole's points (below)
			"radial": bool((meta[p["foot"]] as Dictionary)["radial"]), "head": heading_of(body.transform.basis * _in_model(joints[p["foot"]]).basis), "pts": _sole_points(p["sole"])})
		soles.append([_sole_mid(p["sole"])])
	var stood := body.transform.basis.get_rotation_quaternion()
	# Where each foot stands at rest: the gait at nought and its body still, whatever else holds it
	# (a form, an act) as it is.
	var saved := [_gait_rot, _gait_slide, _body_move_rot, _body_move_slide]
	_gait_rot = {}
	_gait_slide = {}
	_body_move_rot = Vector3.ZERO
	_body_move_slide = Vector3.ZERO
	_pose()
	var rest := body.transform.basis.get_rotation_quaternion()
	for i in range(limbs.size()):
		limbs[i]["goal"] = body.transform * _in_model(joints[limbs[i]["foot"]]).origin
		soles[i].append(_sole_mid(plan[i]["sole"]))
		# Its foot's heading and how it is turned at rest (the body's parent's frame), and the furthest any
		# point of its sole goes to get there.
		var at_rest: Dictionary = limbs[i]
		var em := body.transform.basis * _in_model(joints[at_rest["foot"]]).basis
		at_rest["head_rest"] = heading_of(em)
		at_rest["flat"] = em.get_rotation_quaternion()
		var rp := _sole_points(plan[i]["sole"])
		var turned := 0.0
		for k in range(rp.size()):
			var way: Vector3 = (rp[k] as Vector3) - (at_rest["pts"][k] as Vector3)
			turned = maxf(turned, Vector2(way.x, way.z).length())
		at_rest["turned"] = turned
		at_rest.erase("pts")
	_gait_rot = saved[0]
	_gait_slide = saved[1]
	_body_move_rot = saved[2]
	_body_move_slide = saved[3]
	_pose()
	var first := INF
	for i in range(limbs.size()):
		var lb: Dictionary = limbs[i]
		var p: Dictionary = plan[i]
		var lock: Vector3 = lb["lock"]
		var goal: Vector3 = lb["goal"]
		var rise := float(p["rise"])
		var clear := _sole_low(p["sole"]) - float(p["floor"])   # how far its foot is off the floor
		var aloft := clear > SQUARE_TOUCH * rise
		var sole_way: Vector3 = soles[i][1] - soles[i][0]
		# The way its foot goes: its joint's, or its sole's where that swings further about it (the
		# Cassowary's toes, turning from pushing off to standing); a radial limb's pad, which stands under
		# its end, by the furthest any point of it goes: left turned where it stood, neither its end nor its
		# middle had anywhere to go, so it was not lifted and turned back square on the floor (the Whip
		# Scorpion's, 27 degrees in six frames as it stopped).
		var far := maxf(maxf(Vector2(goal.x - lock.x, goal.z - lock.z).length(), Vector2(sole_way.x, sole_way.z).length()), float(lb["turned"]) if bool(lb["radial"]) else 0.0)
		var lift := 0.0 if far < SQUARE_STILL * _size else clampf(SQUARE_REACH * far, SQUARE_LIFT_MIN * rise, SQUARE_LIFT * rise)
		lb["aloft"] = aloft
		lb["top"] = maxf(lock.y - goal.y, lift)   # one already higher holds its height
		lb["fold"] = clampf(lift / maxf(0.001, SQUARE_LIFT * rise), 0.0, 1.0)
		lb["dur"] = clampf(float(p["swing"]) * cycle, SQUARE_STEP_MIN, SQUARE_STEP_MAX)
		var wait := 0.0   # of a cycle, until its next lift in the walk
		if not aloft and not (p["lifts"] as Array).is_empty():
			wait = 1.0
			for at in p["lifts"]:
				wait = minf(wait, fposmod(float(at) - phase, 1.0))
		lb["at"] = wait * cycle
		first = minf(first, float(lb["at"]))
	for lb in limbs:
		lb["at"] = float(lb["at"]) - first
	_square = {"t": 0.0, "limbs": limbs, "frozen": frozen, "stood": stood, "rest": rest}
	_unsquare = {}
	_unsquare_t = -1.0


## The limbs a walker squares up on after the gait `key` names ("main", or "start" for the gait it
## starts and stops in), read once a gait (use_gait clears them): each limb it stands on at rest
## (_planted_limbs) that the gait's cycles turn, with the joints that go with it (above its root those
## no other limb hangs from, a spider's coxa; all below its end, a toe), the joint its foot turns at
## (`foot`, _foot_joint), what its foot stands on (_sole_of: a heel and a toe, or the Cassowary's toes
## alone, whatever that joint carries) and where that
## stands at rest, where its end stands at rest (`end`, the body's parent's frame), and, its cycle read
## through at SQUARE_SAMPLES phases with the gait wholly in and standing still, how high its sole rises off
## the floor and how high it is at each of them (`hs`), its joints' pose where it is highest, where in the
## cycle it lifts, and the share of a cycle a step of it spends off the floor; and the phase it sets off at
## (_square_starts), where its feet are all together nearest where they stand at rest.
func _square_plan(key: String) -> Array:
	if key == "main" and _stance_in():
		# In its pivot stance it stands on the limbs the stance leaves down, and on each it has let come down
		# (_pivot_swings).
		var whole := _whole_plan("main")
		var of := ""
		var down: Array = []
		for i in range(whole.size()):
			var p: Dictionary = whole[i]
			if not _pivot_lifts(p) or float(_pivot_share.get(str(p["trio"][2]), 0.0)) <= 0.0:
				down.append(p)
				of += "%d," % i
		if down.size() == whole.size():
			return whole
		if not _pivot_plans.has(of):
			_pivot_plans[of] = down
		return _pivot_plans[of]
	return _whole_plan(key)


## _square_plan's limbs, every one its gait steps.
func _whole_plan(key: String) -> Array:
	if _square_plans.has(key):
		return _square_plans[key]
	var g := _gait_of(key)
	var curves: Dictionary = _gait_curves if key == "main" else (_turn_gait["curves"] if key == "turn" else (_start_gait["handoff"]["curves"] if key == "handoff" else _start_gait["curves"]))
	var tracks: Dictionary = g.get("tracks", {})
	var saved := [_gait_rot, _gait_slide, _body_move_rot, _body_move_slide, _blend, _dist]
	_gait_rot = {}
	_gait_slide = {}
	_body_move_rot = Vector3.ZERO
	_body_move_slide = Vector3.ZERO
	_pose()
	if _size < 0.0:
		_size = _model_size()
	var names := {}   # a joint's node -> its name
	for jn in joints.keys():
		names[joints[jn]] = jn
	var plan: Array = []
	var roots := {}   # every joint some limb hangs from -> how many limbs do
	for trio in _planted_limbs(COLLAPSE_TOUCH * _size):
		if not (trio as Array).all(func(jn) -> bool: return tracks.has(jn)):
			continue
		var above: Array = []
		var p: Node = (joints[trio[0]] as Node3D).get_parent()
		while p != null and p != model:
			if names.has(p):
				above.append(names[p])
				roots[names[p]] = int(roots.get(names[p], 0)) + 1
			p = p.get_parent()
		var own: Array = (trio as Array).duplicate()
		var stack: Array = [joints[trio[2]]]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children():
				stack.append(c)
				if names.has(c):
					own.append(names[c])
		var foot := _foot_joint(trio)
		var sole: Array = _sole_of(joints[foot], Vector2.ZERO)[0]
		# Which way its root turns it aside (_square_roll): a roll swings an upright leg out, a yaw a
		# splayed one (a spider's) round, whichever moves its foot across its plane the more.
		var side := 1 if _side_lever(trio, Vector3(0.0, 1.0, 0.0)) > _side_lever(trio, Vector3(0.0, 0.0, 1.0)) else 2
		plan.append({"trio": trio, "foot": foot, "joints": own, "above": above, "sole": sole, "floor": _sole_low(sole), "ys": [], "high": {}, "mid": Vector3.ZERO,
			"end": body.transform * _in_model(joints[trio[2]]).origin, "ends": [], "side": side})
	for p in plan:
		for jn in p["above"]:
			if int(roots[jn]) == 1:
				(p["joints"] as Array).append(jn)
		p.erase("above")
	var stride := maxf(1.0, float(g.get("stride", 40.0)))
	for i in range(SQUARE_SAMPLES if not plan.is_empty() else 0):
		_plan_pose(g, curves, stride, float(i) / SQUARE_SAMPLES)
		for p in plan:
			var y := _sole_low(p["sole"])
			if (p["ys"] as Array).is_empty() or y > (p["ys"] as Array).max():
				for jn in p["joints"]:
					p["high"][jn] = _gait_rot.get(jn, Vector3.ZERO)
			(p["ys"] as Array).append(y)
			(p["ends"] as Array).append(body.transform * _in_model(joints[p["trio"][2]]).origin)
			p["mid"] = (p["mid"] as Vector3) + body.transform.affine_inverse() * _sole_mid(p["sole"]) / SQUARE_SAMPLES
			p["hip"] = (p.get("hip", Vector3.ZERO) as Vector3) + _in_model(joints[p["trio"][0]]).origin / SQUARE_SAMPLES   # in the body's own frame, as its end's lowest is
			p["low"] = minf(float(p.get("low", INF)), _in_model(joints[p["trio"][2]]).origin.y)
			# How far its sole reaches ahead of its middle and behind it along the body, and to either side of it
			# across, at the most its cycle has: its foot flat.
			var middle := body.transform.affine_inverse() * _sole_mid(p["sole"])
			var ends: Vector2 = p.get("long", Vector2.ZERO)
			var wide := float(p.get("wide", 0.0))
			for pt in _sole_points(p["sole"]):
				var at := body.transform.affine_inverse() * (pt as Vector3)
				ends = Vector2(maxf(ends.x, middle.z - at.z), maxf(ends.y, at.z - middle.z))
				wide = maxf(wide, absf(at.x - middle.x))
			p["long"] = ends
			p["wide"] = wide
			# The middle of its sole against the joint its foot turns at.
			var ankle := _in_model(joints[p["foot"]]).origin
			if not p.has("offs"):
				p["offs"] = []
			(p["offs"] as Array).append(Vector2(middle.x - ankle.x, middle.z - ankle.z))
			if int(p["side"]) == 1:   # a splayed leg's sole about its hip, across the floor
				var m := body.transform.affine_inverse() * _sole_mid(p["sole"])
				var hp := _in_model(joints[p["trio"][0]]).origin
				if not p.has("bs"):
					p["bs"] = []
					p["rs"] = []
				(p["bs"] as Array).append(atan2(m.x - hp.x, m.z - hp.z))
				(p["rs"] as Array).append(Vector2(m.x - hp.x, m.z - hp.z).length())
	# A splayed leg's own reach about its hip (_leg_reach): the bearings its gait gives the middle of its sole,
	# against the middle of its cycle's (`bmid`), and how far out.
	for p in plan:
		if int(p["side"]) == 1:
			var hip: Vector3 = p["hip"]
			var mid: Vector3 = p["mid"]
			var bmid := atan2(mid.x - hip.x, mid.z - hip.z)
			var lo := INF
			var hi := -INF
			for b in p["bs"]:
				lo = minf(lo, wrapf(float(b) - bmid, -PI, PI))
				hi = maxf(hi, wrapf(float(b) - bmid, -PI, PI))
			p["bmid"] = bmid
			p["bear"] = Vector2(lo, hi)
			p["rad"] = Vector2((p["rs"] as Array).min(), (p["rs"] as Array).max())
			p.erase("bs")
			p.erase("rs")
	for p in plan:
		var ys: Array = p["ys"]
		var lo := INF
		var hi := -INF
		for y in ys:
			lo = minf(lo, y)
			hi = maxf(hi, y)
		var rise := hi - lo
		var lifts: Array = []
		var off := 0
		for i in range(ys.size()):
			var down := float(ys[i]) <= lo + SQUARE_TOUCH * rise
			if not down:
				off += 1
			if down and float(ys[(i + 1) % ys.size()]) > lo + SQUARE_TOUCH * rise:
				lifts.append(float(i + 1) / SQUARE_SAMPLES)
		p["rise"] = rise
		p["lifts"] = lifts
		p["swing"] = float(off) / SQUARE_SAMPLES / maxf(1.0, float(lifts.size()))
		p["hs"] = ys.map(func(y) -> float: return float(y) - lo)
		# Down as it walks (_planting): between two samples both on its floor, so where in between it
		# lifted or landed it counts as up, and the walk, which carries it forward from the moment it
		# lifts and until it lands, is never held back.
		var downs: Array = []
		for i in range(ys.size()):
			downs.append(float(ys[i]) - lo <= PLANT_TOUCH * rise and float(ys[(i + 1) % ys.size()]) - lo <= PLANT_TOUCH * rise)
		p["downs"] = downs
		# Where the middle of its sole lies from the joint its foot turns at, its foot down: across the body and
		# along it (_reach_over).
		var lies := Vector2.ZERO
		var on := 0
		for i in range(downs.size()):
			if downs[i]:
				lies += p["offs"][i] as Vector2
				on += 1
		p["lies"] = lies / float(on) if on > 0 else Vector2.ZERO
		p.erase("offs")
		p["lo"] = lo
		p["land"] = {}
		p["lift"] = {}
		p.erase("ys")
	# Where in the sample it lands in, or lifts in, a foot stands (_cycle_down), read over PLANT_REFINE steps of
	# it: a turn on the spot's slow stride took several frames over the sample it landed in, sweeping it back
	# along the floor the while.
	var need := {}   # a sample -> the limbs that land or lift in it
	for p in plan:
		var dn: Array = p["downs"]
		var n := dn.size()
		for i in range(n):
			if not dn[i] and (dn[(i + 1) % n] or dn[(i + n - 1) % n]):
				if not need.has(i):
					need[i] = []
				(need[i] as Array).append(p)
	for i in need.keys():
		var ps: Array = need[i]
		var hs: Array = ps.map(func(_p) -> Array: return [0.0])
		for s in range(1, PLANT_REFINE):
			_plan_pose(g, curves, stride, (float(i) + float(s) / PLANT_REFINE) / SQUARE_SAMPLES)
			for k in range(ps.size()):
				(hs[k] as Array).append(_sole_low(ps[k]["sole"]) - float(ps[k]["lo"]))
		for k in range(ps.size()):
			var p: Dictionary = ps[k]
			var h: Array = hs[k]
			var touch := PLANT_TOUCH * float(p["rise"])
			var dn: Array = p["downs"]
			if dn[(int(i) + 1) % dn.size()]:
				var f := PLANT_REFINE   # down from here to the sample's end
				while f > 1 and float(h[f - 1]) <= touch:
					f -= 1
				p["land"][i] = float(f) / PLANT_REFINE
			else:
				var f := 0   # down from the sample's start to here
				while f < PLANT_REFINE - 1 and float(h[f + 1]) <= touch:
					f += 1
				p["lift"][i] = float(f) / PLANT_REFINE
	# An upright leg's own reach along the body (_leg_span): how far ahead and how far behind, in the body's own
	# frame, its bones and its joints' limits let it stand the middle of its sole, its foot straight; read where
	# its gait lands it and where it lifts it, its end stepped along the body from there until its reach gives
	# out. The Ammit's hip is at its limit as its stride lifts its foot, and a stance planned to run on 12 units
	# past that left it with no foot down in every corner (Ryan, 14 December: "some really weird slides and
	# jitters").
	for p in plan:
		if int(p["side"]) != 2:
			continue
		var dn: Array = p["downs"]
		var n := dn.size()
		var trio: Array = p["trio"]
		var lim: Dictionary = (meta.get(trio[2], {}) as Dictionary).get("limits", {})
		var env: Array = [null, null]
		for k in range(2):
			var sg := -1.0 if k == 0 else 1.0
			var at := -1
			for i in range(n):   # the first sample it is down at, and the last
				if dn[i] and not dn[(i + (n - 1 if k == 0 else 1)) % n]:
					at = i if k == 0 else i + 1
					break
			if at < 0:
				continue
			_plan_pose(g, curves, stride, float(at % n) / float(n))
			var deg := {}
			for jn in trio:
				deg[jn] = (_act_rot.get(jn, Vector3.ZERO) as Vector3) + (_gait_rot.get(jn, Vector3.ZERO) as Vector3) + (_form_rot.get(jn, Vector3.ZERO) as Vector3)
			var end := _in_model(joints[trio[2]]).origin
			var mz := (body.transform.affine_inverse() * _sole_mid(p["sole"])).z
			var goes := func(d: float) -> bool:
				var to := end + Vector3(0.0, 0.0, sg * d)
				if _reach_in(trio, to, PLANT_REACH).distance_squared_to(to) > 1e-6:
					return false   # past its bones
				var turns := _reach_limb(trio, to, deg)
				if turns.is_empty():
					return false   # past a limit of its root's or its middle's
				var total: Vector3 = (deg[trio[2]] as Vector3) + (turns.get(trio[2], Vector3.ZERO) as Vector3)
				return clamp_degrees(total, lim).distance_to(total) <= LIMIT_SLACK   # or of its end's, laying its foot flat
			var lo := 0.0
			var hi := _size
			for s in range(PLAN_REACH_STEPS):
				var m := (lo + hi) * 0.5
				if goes.call(m):
					lo = m
				else:
					hi = m
			env[k] = mz + sg * lo
		p["env"] = env
	# Whether it flies between its steps: a phase with no foot down (_runs).
	var flies := false
	for i in range(SQUARE_SAMPLES if not plan.is_empty() else 0):
		if plan.all(func(p) -> bool: return not p["downs"][i]):
			flies = true
	_square_flies[key] = flies
	# The phase it sets off at: where its feet, down or up, are all together nearest where they stand.
	var best := 0
	var least := INF
	var gaps := []
	for i in range(SQUARE_SAMPLES if not plan.is_empty() else 0):
		var gap := 0.0
		for p in plan:
			var e: Vector3 = p["ends"][i]
			var r: Vector3 = p["end"]
			gap += Vector2(e.x - r.x, e.z - r.z).length()
		gaps.append(gap)
		if gap < least - 1e-6:
			least = gap
			best = i
	# The phases it stops at: each nearest of its neighbours, and near the nearest of all (a biped's
	# either foot forward).
	var stops := []
	for i in range(gaps.size()):
		var gap: float = gaps[i]
		if gap <= least * STOP_NEAR + 1e-6 and gap <= float(gaps[i - 1]) and gap <= float(gaps[(i + 1) % gaps.size()]):
			stops.append(float(i) / SQUARE_SAMPLES)
	_square_stops[key] = stops
	for p in plan:
		p.erase("ends")
	_square_starts[key] = float(best) / SQUARE_SAMPLES
	_square_plans[key] = plan
	_gait_rot = saved[0]
	_gait_slide = saved[1]
	_body_move_rot = saved[2]
	_body_move_slide = saved[3]
	_blend = saved[4]
	_dist = saved[5]
	_pose()
	return plan


## A frame squaring up (drive, after the gait): each limb's own joints at the walk's pose they stopped
## in until its foot has peeled off the floor, then eased to rest across its step, folding on the way
## through its walk's own swing pose as far as the step lifts, and its foot reached to where it stands, along its step (square_arc)
## or home at rest, or as far toward it as the limb goes; done, and let go, once every foot is home and
## the gait has settled back.
func _squaring(delta: float) -> void:
	var t := float(_square["t"]) + delta
	_square["t"] = t
	var frozen: Dictionary = _square["frozen"]
	# Home with its pivot stance eased out too: a stance that carries its body has it over the feet the squaring
	# holds, and let go any sooner they rose with it (the Ammit's, both at once).
	var home := _blend <= 0.0 and not _stance_in()
	for lb in _square["limbs"]:
		var u := clampf((t - float(lb["at"])) / float(lb["dur"]), 0.0, 1.0)
		var go := 0.0 if bool(lb["aloft"]) else SQUARE_PEEL
		var w := 1.0 - smoothstep(go, SQUARE_LAND, u)
		var fold := square_bump((u - go) / (SQUARE_LAND - go)) * float(lb["fold"])   # through its walk's own swing, as far as the step lifts
		home = home and u >= 1.0
		for jn in lb["joints"]:
			# In a limb its root swings round (a spider's yaw, which sweeps its stride), only the bend folds
			# through the walk's swing: the sweep goes home with the step, and with it the turns that keep its
			# foot square against it (its end's yaw and roll). Through the swing, its reach only turned the
			# sweep back again (_square_roll), and its foot turned aside without it.
			var r := (frozen[jn][0] as Vector3) * w
			var hi: Vector3 = lb["high"].get(jn, Vector3.ZERO)
			_gait_rot[jn] = Vector3(lerpf(r.x, hi.x, fold), r.y, r.z) if bool(lb["swung"]) else r.lerp(hi, fold)
			_gait_slide[jn] = (frozen[jn][1] as Vector3) * w * (1.0 - fold)
	if home:
		_square = {}
		return
	_pose()
	var inv := body.transform.affine_inverse()
	for lb in _square["limbs"]:
		var trio: Array = lb["trio"]
		var foot := str(lb["foot"])   # the joint its foot turns at, which its step carries (_foot_joint)
		var u := (t - float(lb["at"])) / float(lb["dur"])
		var where: Vector3 = lb["lock"] if u <= 0.0 else (lb["goal"] if u >= 1.0 else square_arc(lb["lock"], lb["goal"], float(lb["top"]), u, bool(lb["aloft"])))
		var target := inv * where
		var deg := {}
		for jn in (trio if foot == str(trio[2]) else trio + [foot]):
			deg[jn] = (_act_rot.get(jn, Vector3.ZERO) as Vector3) + (_gait_rot.get(jn, Vector3.ZERO) as Vector3) + (_form_rot.get(jn, Vector3.ZERO) as Vector3)
		var stood := _in_model(joints[foot]).basis   # how its foot is turned before its root rolls
		# Its root rolls it into the plane it folds in, down and across its step alike: let go as it
		# lifted, the roll the body's settling had asked of it swung its foot aside (the Nemesis's,
		# across the floor where a step went nowhere).
		var had: Vector3 = lb.get("turn", Vector3.ZERO)
		var upright := int(lb["side"]) == 2
		var roll := _square_roll(trio, foot, target, int(lb["side"]), had.z if upright else had.y, (deg[trio[0]] as Vector3).z if upright else 0.0, _ankle_tilt(foot) if upright else 0.0)
		if lb.has("turn"):
			roll = (lb["turn"] as Vector3) + (roll - (lb["turn"] as Vector3)).limit_length(SQUARE_SWAY * delta)
		lb["turn"] = roll
		if roll != Vector3.ZERO:
			(joints[trio[0]] as Node3D).rotation += euler_of(roll)
			deg[trio[0]] = (deg[trio[0]] as Vector3) + roll
			_gait_rot[trio[0]] = (_gait_rot.get(trio[0], Vector3.ZERO) as Vector3) + roll
		var turns := _reach_near(trio, _end_for(trio, foot, target), deg)
		if roll != Vector3.ZERO and int(lb["side"]) == 2:
			turns[foot] = _foot_kept(trio, foot, stood, deg, turns) - (deg[foot] as Vector3)   # its foot as it was turned, flat where it stands
		# Its foot keeps the way it stood on the floor as the body settles over it, and turns across its
		# step to the way it stands at rest: the reach keeps its end square to the body, which carried a
		# toe far under its ankle (the Cassowary's) along the floor as the walk's lean let go.
		var m: Dictionary = meta.get(foot, {})
		if bool(lb.get("radial", false)):
			# A radial limb's foot stands as it does at rest, flat on the floor, turned about the floor's up
			# from the heading it stood at to the one it rests at across its step: eased with its joints'
			# degrees each on its own, its end's yaw, pitch and roll went home out of step and tipped its pad
			# (the Funnel-web's, 4 degrees off the floor mid-step).
			var s := smoothstep(0.0 if bool(lb["aloft"]) else SQUARE_PEEL, SQUARE_LAND, clampf(u, 0.0, 1.0))
			var qb := body.transform.basis.get_rotation_quaternion()
			var set_to := qb.inverse() * Quaternion(Vector3.UP, wrapf(float(lb["head"]) - float(lb["head_rest"]), -PI, PI) * (1.0 - s)) * (lb["flat"] as Quaternion)
			turns[foot] = _foot_kept(trio, foot, Basis(set_to), deg, turns) - (deg[foot] as Vector3)
		elif str(m.get("axis", "pitch")) == "pitch":
			var s := smoothstep(0.0 if bool(lb["aloft"]) else SQUARE_PEEL, SQUARE_LAND, clampf(u, 0.0, 1.0))
			var d := body.transform.basis.get_rotation_quaternion().inverse() * (_square["stood"] as Quaternion).slerp(_square["rest"], s)
			var v := Vector3(d.x, d.y, d.z) * signf(d.w)   # the turn the body still owes, the short way round
			var ue := (_in_model(joints[foot]).basis * axis_vector("pitch")).normalized()
			var tip := rad_to_deg(2.0 * atan2(v.length(), absf(d.w))) * v.normalized().dot(ue)
			var end: Vector3 = (deg[foot] as Vector3) + (turns.get(foot, Vector3.ZERO) as Vector3)
			turns[foot] = clamp_degrees(end + Vector3(tip, 0.0, 0.0), m.get("limits", {})) - (deg[foot] as Vector3)
		for jn in turns.keys():
			_gait_rot[jn] = (_gait_rot.get(jn, Vector3.ZERO) as Vector3) + (turns[jn] as Vector3)


## `target` (the model's frame) brought within `most` of a limb's full reach of its root, or as far as it
## reaches as it stands where that is further, in the plane it folds in (_reach_limb's), so a foot asked
## past where its limb goes is held at the end of it, the limb never quite straight: there its joints turn
## fastest for the least move, and a reach that fell short there (_reach_near's) snapped them back. Never
## shorter than `least` either: how far it reached as the frame began (_reach_of, the planting's), so a limb
## standing straighter than `most` keeps the place it stands at while its gait's own pose folds (the Ammit's
## arm stands 99.8% straight: as its walk came in its reach was drawn in to 98%, its hand left the place it
## stood at by half a unit in three frames and let go, 57 frames in the air; Ryan, 14 December, of the Ammit:
## "the takeoff and landing. All really bad").
func _reach_in(trio: Array, target: Vector3, most: float, least := 0.0) -> Vector3:
	var h := _in_model(joints[trio[0]]).origin
	var xm := _in_model(joints[trio[1]])
	var u := (xm.basis * axis_vector("pitch")).normalized()
	var b := u.cross(Vector3.UP)
	if b.length() < 0.5:
		return target
	b = b.normalized()
	var k2 := Vector2((xm.origin - h).dot(Vector3.UP), (xm.origin - h).dot(b))
	var e := _in_model(joints[trio[2]]).origin - h
	var e2 := Vector2(e.dot(Vector3.UP), e.dot(b))
	var t2 := Vector2((target - h).dot(Vector3.UP), (target - h).dot(b))
	var lim := maxf(maxf(most * (k2.length() + (e2 - k2).length()), e2.length()), least)   # never shorter than the limb stands now (a horse stands near straight), or stood as the frame began
	if t2.length() <= lim:
		return target
	var w := t2.normalized() * lim
	return target + Vector3.UP * (w.x - t2.x) + b * (w.y - t2.y)


## How far a limb's end stands from its root as it stands now, in the plane it folds in (_reach_in's measure).
func _reach_of(trio: Array) -> float:
	var h := _in_model(joints[trio[0]]).origin
	var u := (_in_model(joints[trio[1]]).basis * axis_vector("pitch")).normalized()
	var b := u.cross(Vector3.UP)
	if b.length() < 0.5:
		return 0.0
	b = b.normalized()
	var e := _in_model(joints[trio[2]]).origin - h
	return Vector2(e.dot(Vector3.UP), e.dot(b)).length()


## The degrees a limb's root, middle and end add so that its end comes to `target` (the model's frame),
## _reach_limb's, or as far toward it as it goes where it cannot (out of its reach, past a limit); none
## where it is there.
func _reach_near(trio: Array, target: Vector3, deg: Dictionary) -> Dictionary:
	var now := _in_model(joints[trio[2]]).origin
	if now.distance_squared_to(target) < 0.0001:
		return {}
	var turns := _reach_limb(trio, target, deg)
	if turns.is_empty():
		var lo := 0.0
		var hi := 1.0
		for i in range(6):
			var f := (lo + hi) * 0.5
			var part := _reach_limb(trio, now.lerp(target, f), deg)
			if part.is_empty():
				hi = f
			else:
				lo = f
				turns = part
	return turns


## The turn a limb's root takes so that `target` (the model's frame) lies in the plane the limb folds in,
## which is all its two-link reach can keep a foot to (_reach_limb): a roll for an upright leg, so a body
## that swayed and turned over a planted foot (the Nemesis's swagger) settles back square over it without
## dragging it aside, or a yaw for a splayed one, so a spider turning on the spot keeps its feet (`side`,
## 2 or 1, as its plan has it). Degrees on the joint's own axes. The root turns its limb rigidly about one
## axis, so how far off the plane the target lies at a turn of θ is k + p cos θ + q sin θ, read from the
## limb as it stands and turned SQUARE_TRIAL either way, and solved: of the two turns that bring the target
## into the plane, the one nearer `near`, the turn it had, so a limb keeps to one as its target moves (a
## step along the slope at nought swung from one end of its range to the other where the slope passed
## nought, and the spiders' legs jittered as they turned); where neither does, the turn that brings it
## nearest. None where the target is in the plane and the limb had no turn, or where no turn moves the
## plane; a splayed leg's yaw never past `most` either way (SQUARE_YAW where none is given), and an upright leg's roll with `base`, the roll its pose has of its own
## (the Nemesis's swagger), never past `most` (its turning ankle's tilt) beyond where the pose alone has it: its end rolls its
## foot back flat by all of it (_foot_kept), so with the turn's roll alone held to it the Nemesis's ankle bent
## 19° across in its corners (Ryan, 5 December: "weird unnatural looking things with their ankles and
## knees"). Where the target lies near the axis the root turns about, the turn it asks still swings far as
## the target passes it (the Cassowary's leg lifting as it corners): its callers swing the limb to it at
## SQUARE_SWAY, never throw it. It is read for the joint its foot turns at alone (`foot`, _foot_joint: its
## end, or a joint under that which lies in its plane): a foot keeps its own heading whatever its root turns
## (a turning ankle's, a radial limb's pad), so its sole never swings round with its limb.
func _square_roll(trio: Array, foot: String, target: Vector3, side: int, near := 0.0, base := 0.0, most := 0.0) -> Vector3:
	var j0: Node3D = joints[trio[0]]
	var off := func() -> float:
		var hip := _in_model(j0).origin
		var u := (_in_model(joints[trio[1]]).basis * axis_vector("pitch")).normalized()
		var at: Vector3 = _in_model(joints[foot]).origin
		return (target - hip).dot(u) - (at - hip).dot(u)
	var f0: float = off.call()
	if absf(f0) < 0.05 and absf(near) < 0.5:
		return Vector3.ZERO
	var one := Vector3(0.0, 1.0, 0.0) if side == 1 else Vector3(0.0, 0.0, 1.0)
	var keep := j0.rotation
	j0.rotation = keep + euler_of(one * SQUARE_TRIAL)
	var fp: float = off.call()
	j0.rotation = keep + euler_of(one * -SQUARE_TRIAL)
	var fm: float = off.call()
	j0.rotation = keep
	var c := cos(deg_to_rad(SQUARE_TRIAL))
	var q := (fp - fm) / (2.0 * sin(deg_to_rad(SQUARE_TRIAL)))
	var p := (f0 - (fp + fm) * 0.5) / (1.0 - c)
	var r := Vector2(p, q).length()
	if r < 0.01:
		return Vector3.ZERO
	var psi := rad_to_deg(atan2(q, p))
	var x := -(f0 - p) / r
	var best: float
	if absf(x) >= 1.0:
		best = psi if x > 0.0 else psi + 180.0   # nowhere in the plane: the turn that brings it nearest
	else:
		var a := rad_to_deg(acos(x))
		best = psi + a if absf(wrapf(psi + a - near, -180.0, 180.0)) <= absf(wrapf(psi - a - near, -180.0, 180.0)) else psi - a
	best = near + wrapf(best - near, -180.0, 180.0)
	if side == 1:
		var lim := most if most > 0.0 else SQUARE_YAW
		return one * clampf(best, -lim, lim)
	return one * clampf(best, minf(0.0, -most - base), maxf(0.0, most - base))


## The degrees the joint a limb's foot turns at (`foot`, _foot_joint) stands at so that it is turned in the
## model's frame as `stood` has it (its basis there before its root rolled, _square_roll), the joints above it
## at `deg` with `turns` on them as the pose clamps them: an upright leg's hip, rolled to keep its foot in the
## plane its limb folds in, tipped the foot onto its edge with it, and that joint turns it back (Ryan, 3
## December: "the weird ankle tilt is a little off-putting on the ones with bigger feet"). As near that as its
## limits let it (_degrees_kept).
func _foot_kept(trio: Array, foot: String, stood: Basis, deg: Dictionary, turns: Dictionary) -> Vector3:
	var held := _foot_frame(trio, foot, deg, turns)
	return _degrees_kept(foot, Basis(held.inverse() * stood.get_rotation_quaternion()), (deg[foot] as Vector3) + (turns.get(foot, Vector3.ZERO) as Vector3))


## The degrees a joint that turns and tilts stands at so that it is turned `b` in its parent's frame: the
## reading nearer `now` (_degrees_near), and, past its yaw or its roll as its pitch nears square, slid with
## the two together until they fit, by as much as its pitch is near square (between GIMBAL_NEAR's two). There
## a turn reads as yaw and roll together whatever each is alone, and clamped apart they threw the foot from
## one corner of its range to the other as its pitch passed square (the Polar Bear's lifting paw, 20° a
## frame); the way it slides is the one that turns it nearer `b` once clamped.
func _degrees_kept(jn: String, b: Basis, now: Vector3) -> Vector3:
	var d := _degrees_near(jn, b, now)
	var lim: Dictionary = (meta.get(jn, {}) as Dictionary).get("limits", {})
	if not (lim.get("yaw") is Array and lim.get("roll") is Array) or (d - clamp_degrees(d, lim)).length() < 1e-3:
		return d
	var near := smoothstep(sin(deg_to_rad(GIMBAL_NEAR[0])), sin(deg_to_rad(GIMBAL_NEAR[1])), absf(sin((_rest[jn] as Vector3).x + deg_to_rad(d.x))))
	if near <= 0.0:
		return d
	var want := b.get_rotation_quaternion()
	var best := d
	var least := INF
	for way in [1.0, -1.0]:
		var c := _slid(d, lim, way)
		var miss := Basis.from_euler((_rest[jn] as Vector3) + euler_of(clamp_degrees(c, lim))).get_rotation_quaternion().angle_to(want)
		if miss < least:
			least = miss
			best = c
	return d.lerp(best, near)


## Degrees with their yaw and roll slid together (roll by `way` for each of yaw) the least that brings both
## within their limits, or halfway across the gap where nothing does (_degrees_kept).
static func _slid(d: Vector3, lim: Dictionary, way: float) -> Vector3:
	var lo := float(lim["yaw"][0]) - d.y
	var hi := float(lim["yaw"][1]) - d.y
	var rlo := (float(lim["roll"][0]) - d.z) * way
	var rhi := (float(lim["roll"][1]) - d.z) * way
	lo = maxf(lo, minf(rlo, rhi))
	hi = minf(hi, maxf(rlo, rhi))
	var t := clampf(0.0, lo, hi) if lo <= hi else (lo + hi) * 0.5
	return d + Vector3(0.0, t, t * way)


## How the parent of the joint a limb's foot turns at (`foot`, _foot_joint) is turned in the model's frame,
## the limb's joints above that one (its root and middle, and its end where its foot turns under it) at `deg`
## with `turns` on them as the pose clamps them (_foot_kept).
func _foot_frame(trio: Array, foot: String, deg: Dictionary, turns: Dictionary) -> Quaternion:
	var keep: Array = []
	var above := 2 if foot == str(trio[2]) else 3
	for k in range(above):
		var j: Node3D = joints[trio[k]]
		keep.append(j.rotation)
		var m: Dictionary = meta.get(trio[k], {})
		j.rotation = _rest[trio[k]] + euler_of(clamp_degrees((deg[trio[k]] as Vector3) + (turns.get(trio[k], Vector3.ZERO) as Vector3), m.get("limits", {})))
	var held := _in_model((joints[foot] as Node3D).get_parent()).basis.get_rotation_quaternion()
	for k in range(above):
		(joints[trio[k]] as Node3D).rotation = keep[k]
	return held


## How far a degree's turn of a limb's root (`turn`, degrees on its own axes) carries its end across the
## plane it folds in, as it stands: which way to turn it aside (_square_plan).
func _side_lever(trio: Array, turn: Vector3) -> float:
	var j0: Node3D = joints[trio[0]]
	var end := _in_model(joints[trio[2]]).origin
	var keep := j0.rotation
	j0.rotation = keep + euler_of(turn)
	var u := (_in_model(joints[trio[1]]).basis * axis_vector("pitch")).normalized()
	var lever := absf((end - _in_model(joints[trio[2]]).origin).dot(u))
	j0.rotation = keep
	return lever


## A foot's sole points (_sole_of) in the body's parent's frame, as it stands now.
func _sole_points(sole: Array) -> Array:
	var out: Array = []
	var frames := {}   # a mesh -> its frame, read once
	for pv in sole:
		if not frames.has(pv[0]):
			frames[pv[0]] = body.transform * _in_model(pv[0])
		out.append((frames[pv[0]] as Transform3D) * (pv[1] as Vector3))
	return out


## The lowest of a foot's sole points, as it stands now.
func _sole_low(sole: Array) -> float:
	var lo := INF
	for pt in _sole_points(sole):
		lo = minf(lo, (pt as Vector3).y)
	return lo


## The middle of a foot's sole points, as it stands now.
func _sole_mid(sole: Array) -> Vector3:
	var sum := Vector3.ZERO
	var pts := _sole_points(sole)
	for pt in pts:
		sum += pt as Vector3
	return sum / maxf(1.0, float(pts.size()))


## Where a step squaring up has its foot `u` of the way through it: from `from` to `to` along the floor,
## eased, the foot first peeling straight up off it to SQUARE_PEEL (unless `aloft`, already off), rising
## briskly from where it is to `top` over its mark, held, and coming down gathering speed onto it at
## SQUARE_LAND, where it stays as its weight comes on.
static func square_arc(from: Vector3, to: Vector3, top: float, u: float, aloft: bool) -> Vector3:
	var p := from.lerp(to, smoothstep(0.0 if aloft else SQUARE_PEEL, SQUARE_LAND, u))
	var q := u / SQUARE_LAND
	p.y = to.y + (lerpf(from.y - to.y, top, square_bump(q)) if q < SQUARE_HOLD else top * square_bump(q))
	return p


## A step's rise over `q` from nought to one: up briskly, held, and down from SQUARE_HOLD gathering speed.
static func square_bump(q: float) -> float:
	q = clampf(q, 0.0, 1.0)
	return 1.0 - pow(1.0 - q / 0.35, 2.0) if q < 0.35 else (1.0 if q < SQUARE_HOLD else 1.0 - pow((q - SQUARE_HOLD) / (1.0 - SQUARE_HOLD), 2.0))


## A move before it has squared up: what the squaring had each limb at gives way to the gait over
## SQUARE_CUT (_unsquaring), so nothing jumps.
func _cut_square() -> void:
	_unsquare = {}
	for jn in (_square["frozen"] as Dictionary).keys():
		_unsquare[jn] = [_gait_rot.get(jn, Vector3.ZERO), _gait_slide.get(jn, Vector3.ZERO)]
	_unsquare_t = 0.0
	_square = {}


func _unsquaring(delta: float) -> void:
	_unsquare_t += delta
	var e := smoothstep(0.0, SQUARE_CUT, _unsquare_t)
	for jn in _unsquare.keys():
		_gait_rot[jn] = (_unsquare[jn][0] as Vector3).lerp(_gait_rot.get(jn, Vector3.ZERO), e)
		_gait_slide[jn] = (_unsquare[jn][1] as Vector3).lerp(_gait_slide.get(jn, Vector3.ZERO), e)
	if _unsquare_t >= SQUARE_CUT:
		_unsquare = {}
		_unsquare_t = -1.0


## The way a foot whose middle stands at `n` (the body's own frame) goes over the ground, units a second against
## the body: the travel (`speed` along `aim`, drive's) and the turn about the body's middle.
static func _path_way(n: Vector3, speed: float, aim: float, turn: float) -> Vector3:
	return Basis(Vector3.UP, aim) * Vector3(0.0, 0.0, -maxf(0.0, speed)) + Vector3(turn * n.z, 0.0, -turn * n.x)


## Where the machine will be once its stride has gone `dphi` of a cycle further, against where it is now:
## x and y its place in the body's own frame as it stands (x across, y along z), z the turn it will have
## made, w the stride it will have gone. By the way ahead its driver gave it (drive's `ahead`), which ends
## where the machine comes to rest; with none, by its speed, aim and turn held as they are.
func _ahead_at(dphi: float, stride: float, speed: float, aim: float, turn: float) -> Vector4:
	var far := dphi * stride
	if _ahead.is_empty():
		if _cycle_rate < 1e-3:
			return Vector4.ZERO
		var t := far / _cycle_rate   # seconds, at the rate its stride goes now
		var yaw := turn * t
		var v := Basis(Vector3.UP, aim + yaw * 0.5) * Vector3(0.0, 0.0, -maxf(0.0, speed) * t * (sin(yaw * 0.5) / (yaw * 0.5) if absf(yaw) > 1e-4 else 1.0))
		return Vector4(v.x, v.z, yaw, far)
	var was := Vector4.ZERO
	for a in _ahead:
		var now: Vector4 = a
		if now.w >= far:
			return was.lerp(now, (far - was.w) / maxf(1e-4, now.w - was.w))
		was = now
	return Vector4(was.x, was.y, was.z, far)


## How far an upright leg keeps a planted foot, in the body's own frame and units, for a planned footfall
## (_plan_land): x how far from under its hip (the plan's `hip`, the middle of its cycle) its bones span,
## never quite straight (PLANT_REACH) and PLAN_SHARE of that, with its end as low as its gait takes it
## (`low`); y and z how far in and out to its side its hip's roll takes it, which goes its ankle's tilt
## either way of the leg's own lean (_square_roll), PLAN_SHARE of it. Never less than its gait's own stance
## going straight takes of it, `stride` long, and PLAN_MARGIN more: a walk already reaches that far, and
## going straight its feet land where it puts them. A splayed leg (a spider's, `side` 1) keeps a foot as far out
## from its hip as its bones span (PLAN_SHARE of it) and as near in as its gait brings it, each never short of
## its gait's own and PLAN_MARGIN more (x out, y in); how far round, its bearings say (_square_plan's `bear`,
## _reach_over).
func _leg_reach(p: Dictionary, stride: float) -> Vector3:
	var trio: Array = p["trio"]
	var knee := _in_model(joints[trio[1]]).origin
	var span := (_in_model(joints[trio[0]]).origin.distance_to(knee) + knee.distance_to(_in_model(joints[trio[2]]).origin)) * PLANT_REACH
	var hip: Vector3 = p["hip"]
	var mid: Vector3 = p["mid"]
	var drop := maxf(1.0, hip.y - float(p["low"]))
	var out := signf(hip.x) * (mid.x - hip.x)
	var margin := PLAN_MARGIN * _size / maxf(0.001, body.scale.x)
	if int(p["side"]) == 1:
		var rad: Vector2 = p["rad"]
		return Vector3(maxf(sqrt(maxf(1.0, span * span - drop * drop)) * PLAN_SHARE, rad.y + margin), maxf(0.0, rad.x - margin), 0.0)
	var own := atan2(out, drop)
	var tilt := deg_to_rad(_ankle_tilt(str(p["foot"]))) * PLAN_SHARE
	var half := _stance_share(p) * stride * 0.5
	var walks := maxf(Vector2(out, mid.z - half - hip.z).length(), Vector2(out, mid.z + half - hip.z).length()) + margin
	return Vector3(maxf(sqrt(maxf(1.0, span * span - drop * drop)) * PLAN_SHARE, walks), minf(drop * tan(own - tilt), out - margin), maxf(drop * tan(minf(own + tilt, 1.4)), out + margin))


## How far ahead and how far behind an upright leg stands the middle of its sole, its foot straight, in the
## body's own frame (x the least along it, y the most): as far as its bones and its joints' limits take it (its
## plan's `env`), never short of its gait's own stance going straight, `stride` long, and PLAN_MARGIN more. None
## for a splayed leg, whose bearings say.
func _leg_span(p: Dictionary, stride: float) -> Variant:
	if int(p["side"]) == 1:
		return null
	var half := _stance_share(p) * stride * 0.5
	var margin := PLAN_MARGIN * _size / maxf(0.001, body.scale.x)
	var env: Array = p.get("env", [null, null])
	var mid: Vector3 = p["mid"]
	return Vector2(minf(float(env[0]) if env[0] != null else -INF, mid.z - half - margin), maxf(float(env[1]) if env[1] != null else INF, mid.z + half + margin))


## How far past its leg's reach (_leg_reach, _leg_span) a foot whose sole's middle is at `l`, in the body's own
## frame, stands: under nought within it. A splayed leg's out and in from its hip, and round it past the bearings
## its gait gives it and PLAN_SHARE of SQUARE_YAW (along the arc): on the spot its walk's own bearings held the
## Funnel-web's hind foot so tightly that the landing furthest within was a leg stretched out to the end of its
## reach, where the turn swings it round its hip the least. An upright leg's turned `yaw` from straight about the
## floor's up about the joint it turns at, whose reach is its end's: its sole's middle read as it would lie from
## where that joint is with its foot straight (the Cassowary's ankle stands 14 units behind the middle of its sole).
static func _reach_over(p: Dictionary, l: Vector3, yaw := 0.0) -> float:
	var hip: Vector3 = p["hip"]
	var reach: Vector3 = p["reach"]
	if int(p["side"]) == 1:
		var r := Vector2(l.x - hip.x, l.z - hip.z).length()
		var b := wrapf(atan2(l.x - hip.x, l.z - hip.z) - float(p["bmid"]), -PI, PI)
		var bear: Vector2 = p["bear"]
		var more := deg_to_rad(SQUARE_YAW) * PLAN_SHARE
		return maxf(maxf(r - reach.x, reach.y - r), maxf((b - bear.y - more) * r, (bear.x - more - b) * r))
	if yaw != 0.0 and p.has("lies"):
		var ft: Vector2 = p["lies"]
		var c := cos(yaw)
		var n := sin(yaw)
		l = Vector3(l.x + ft.x - (ft.x * c + ft.y * n), l.y, l.z + ft.y - (-ft.x * n + ft.y * c))
	var out := signf(hip.x) * (l.x - hip.x)
	var over := maxf(Vector2(l.x - hip.x, l.z - hip.z).length() - reach.x, maxf(out - reach.z, reach.y - out))
	if p.get("span") != null:
		var span: Vector2 = p["span"]
		over = maxf(over, maxf(l.z - span.y, span.x - l.z))
	return over


## Whether its pivot stance lifts a planted limb off the floor (_pivot_hold: the Ammit's hands), which so carries
## none of it.
func _pivot_lifts(p: Dictionary) -> bool:
	return (p["trio"] as Array).any(func(jn: String) -> bool: return _pivot_hold.has(jn))


## Whether any of its pivot stance shows: the stance itself, or a limb it has let go not yet down.
func _stance_in() -> bool:
	if _pivot_up > 0.0:
		return true
	for name in _pivot_share.keys():
		if float(_pivot_share[name]) > 0.0:
			return true
	return false


## Each joint of a planted limb its pivot stance lifts -> that limb's end, which its share of the stance goes by.
func _pivot_of() -> Dictionary:
	if _pivot_joints.is_empty():
		for p in _whole_plan("main"):
			if _pivot_lifts(p):
				for jn in p["trio"]:
					if _pivot_hold.has(jn):
						_pivot_joints[jn] = str(p["trio"][2])
	return _pivot_joints


## The share of its pivot stance's pose each planted limb the stance lifts has (_pivot_share, by its end): the
## stance's own, eased in and out (_pivot_up), until it walks out of it (_pivot_swings). Standing again, or its
## stance coming back, it goes to the stance's own no faster than that eases at its fastest (PIVOT_SLOPE).
func _pivot_shares(delta: float) -> void:
	var up := smoothstep(0.0, 1.0, _pivot_up)
	for p in _whole_plan("main"):
		if _pivot_lifts(p):
			var name := str(p["trio"][2])
			_pivot_swing.erase(name)
			_pivot_share[name] = move_toward(float(_pivot_share.get(name, 0.0)), up, PIVOT_SLOPE * delta / PIVOT_RISE)


## A limb its pivot stance lets go as it walks comes down with a swing of its own gait: with the one its gait has
## it in, where PIVOT_SWING of that is still to go, else with its next, in the stance's pose until its gait lifts
## it. Let go over PIVOT_RISE whatever its gait had it at, a hand its gait had standing came down onto a place
## going back with the ground, went 3 units along the floor within a unit of it (the Ammit's; the Baboon's 5) and
## lifted again as it got there (Ryan, 14 December, of the Ammit: "some really weird slides and jitters").
func _pivot_swings() -> void:
	var phase := fposmod((_dist + _main_offset) / maxf(1.0, float(gait.get("stride", 40.0))), 1.0)
	for p in _whole_plan("main"):
		var name := str(p["trio"][2])
		var had := float(_pivot_share.get(name, 0.0))
		if not _pivot_lifts(p) or had <= 0.0:
			continue
		if not _pivot_swing.has(name) and not _cycle_down(p, phase):
			var lands := fposmod(_cycle_lands(p, phase) - phase, 1.0)
			if lands >= PIVOT_SWING * float(p["swing"]):
				_pivot_swing[name] = {"from": phase, "to": phase + lands, "share": had}
		if not _pivot_swing.has(name):
			continue   # its gait has it down, or too near its landing: it waits for its next swing
		var sw: Dictionary = _pivot_swing[name]
		var u := clampf((fposmod(phase - float(sw["from"]) + 0.5, 1.0) - 0.5) / maxf(1e-4, float(sw["to"]) - float(sw["from"])), 0.0, 1.0)
		_pivot_share[name] = 0.0 if u >= 1.0 else float(sw["share"]) * (1.0 - smoothstep(0.0, 1.0, u))
		if u >= 1.0:
			_pivot_swing.erase(name)


## The share of a cycle a planted limb's foot stands each time it comes down: its plan's downs, over as many
## stances as it lifts. The Ammit's feet step twice a cycle and its hands three times, and counted as one
## stance its footfalls were planned two and three times too far ahead (Ryan, 12 December: "I'm assuming
## it's because of the desynced gait not actually working with the baboon's code").
static func _stance_share(p: Dictionary) -> float:
	var downs: Array = p["downs"]
	return float(downs.count(true)) / maxf(1.0, float(downs.size())) / maxf(1.0, float((p.get("lifts", []) as Array).size()))


## A planned footfall (a sidecar's `move.plan`; the bible's cadence row): how far from where its
## gait lands it a foot comes down, in the body's own axes as it lands, `dphi` of a cycle from now, and in y
## the turn the body makes while it stands. A gait lands every foot a half stance ahead of the middle of its
## cycle (the plan's `mid`), which is the middle of that point's way over the ground while the foot stands
## only going straight: in a corner the ground under an outer foot goes further and turns, under an inner
## one hardly at all or backward, and a foot landed for the straight was carried out of its leg's reach and
## stepped again (Ryan, of Version 423: "Lots of shuffling and dragging"). It lands where its stance, half
## through, has the joint its foot turns at under where the middle of its cycle has it instead (_ahead_at), which is the gait's
## own landing going straight, at the gait's own cadence (Ryan, 7 December: "there shouldn't be any cadence
## changes when turning"): through a turn its sole goes round the arc the ground does, which the middle of
## where that point stands as it lands and as it lifts lay inside by as much as the arc bows (the Ammit's
## feet, landed for that chord through a sharp corner, were carried to the end of their hips' reach before
## their stance was through); and where the stance to come would still carry it nearer the end of its leg's
## reach than PLAN_MARGIN (_reach_over, at PLAN_SAMPLES moments through it, its foot turned as it lands:
## what the body turns while it stands, as far as its ankle leads), as near that landing as keeps it within.
## Then it lands clear of each foot standing on its side where it comes down (`keep`: where that foot's
## middle stands in the body's frame now, across and along, and its limb's plan): along the body, on its
## own side of that foot, by as much as their soles overlap, across and along (a sole's corners rounded),
## whatever of its reach that costs it: in a tight corner an outer hind foot landed for its reach came down
## through the heel of the fore foot ahead of it (Ryan, 8 December, of the Polar Bear's: "the toes from the
## outer rear foot clip through the heel of the front"; 9 December, of landing it short and stepping it
## again before its gait lifts it: "We can try 2 and see how it looks"). Kept a circle of their two lengths
## apart, a foot beside another's (the Ammit's foot by its hand, a sole's width between them) was held a
## whole sole's length back off it.
func _plan_land(p: Dictionary, dphi: float, stride: float, speed: float, aim: float, turn: float, keep: Array = []) -> Vector3:
	if not p.has("reach"):
		p["reach"] = _leg_reach(p, stride)
		p["span"] = _leg_span(p, stride)
	var duty := _stance_share(p)
	var a := _ahead_at(dphi, stride, speed, aim, turn)
	var b := _ahead_at(dphi + duty, stride, speed, aim, turn)
	var mid := Vector3((p["mid"] as Vector3).x, 0.0, (p["mid"] as Vector3).z)
	var back := Basis(Vector3.UP, -a.z)
	# The turn its foot lands with (_heading_lead's): what the body turns while it stands, as far as its ankle leads.
	var stands_up := int(p["side"]) == 2
	var leads := 0.0
	if stands_up:
		var yl: Array = ((meta.get(str(p["foot"]), {}) as Dictionary).get("limits", {}) as Dictionary).get("yaw", [])
		if yl.size() == 2:
			leads = deg_to_rad(minf(absf(float(yl[0])), absf(float(yl[1])))) * ANKLE_LEAD_MOST
	var lead := clampf(b.z - a.z, -leads, leads)
	# The middle of its sole as its stance is half through, the joint its foot turns at under where the middle of its cycle has it.
	var c := _ahead_at(dphi + duty * 0.5, stride, speed, aim, turn)
	var ft: Vector2 = p.get("lies", Vector2.ZERO) if stands_up else Vector2.ZERO
	var lies := Vector3(ft.x, 0.0, ft.y)
	var half := Basis(Vector3.UP, c.z) * (mid + Basis(Vector3.UP, lead + a.z - c.z) * lies - lies)
	var gait := mid + Vector3(0.0, 0.0, -(b.w - a.w) * 0.5)   # where its gait lands it, in the body's frame as it lands
	var foot := back * (half + Vector3(c.x - a.x, 0.0, c.y - a.y))
	# The body's frames through the stance, against the one it lands in.
	var turns: Array = []
	var goes: Array = []
	for k in range(PLAN_SAMPLES):
		var q := _ahead_at(dphi + duty * float(k) / float(PLAN_SAMPLES - 1), stride, speed, aim, turn)
		turns.append(a.z - q.z)
		goes.append(back * Vector3(q.x - a.x, 0.0, q.y - a.y))
	var worst := func(f: Vector3) -> float:
		var w := -INF
		for k in range(PLAN_SAMPLES):
			w = maxf(w, _reach_over(p, Basis(Vector3.UP, float(turns[k])) * (f - (goes[k] as Vector3)), lead + float(turns[k])))
		return w
	var most := -PLAN_MARGIN * _size / maxf(0.001, body.scale.x)
	var from := foot
	var best: float = worst.call(foot)
	if best > most + 0.01:   # past it by more than a rounding (its own straight stance stands at it exactly)
		# The landing that keeps it furthest within, found a compass step at a time (what it stands past its
		# reach by, at its worst, has one hollow), and of the way there from the middle's landing only as much
		# as brings it within.
		var step := (p["reach"] as Vector3).x * 0.25
		while step > PLAN_FINE:
			var moved := false
			for k in range(8):
				var trial := foot + Vector3(cos(k * PI / 4.0), 0.0, sin(k * PI / 4.0)) * step
				var w: float = worst.call(trial)
				if w < best - 1e-4:
					best = w
					foot = trial
					moved = true
			if not moved:
				step *= 0.5
		if best < most:
			var lo := 0.0
			var hi := 1.0
			for k in range(PLAN_NEAR):
				var m := (lo + hi) * 0.5
				if float(worst.call(from.lerp(foot, m))) <= most:
					hi = m
				else:
					lo = m
			foot = from.lerp(foot, hi)
	for k in keep:
		var o: Dictionary = k[2]
		var stands := back * Vector3(float(k[0]) - a.x, 0.0, float(k[1]) - a.y)   # where that foot will be, in the body's frame as this one lands
		var dx := foot.x - stands.x
		var dz := foot.z - stands.z
		var wide := PLAN_CLEAR * (float(p["wide"]) + float(o["wide"]))
		if absf(dx) >= wide:
			continue   # their soles side by side
		var bow := sqrt(1.0 - dx * dx / (wide * wide))
		var behind := PLAN_CLEAR * bow * ((p["long"] as Vector2).x + (o["long"] as Vector2).y)
		var ahead := PLAN_CLEAR * bow * ((p["long"] as Vector2).y + (o["long"] as Vector2).x)
		if dz >= behind or dz <= -ahead:
			continue   # clear of it already, behind it or ahead
		# Along the body, on its own side of that foot (by where their cycles' middles lie: by where that foot
		# stood, a hand standing far back in a sharp corner flipped a hind foot's landing ahead of it as it came
		# down): pushed straight away from it, a hind foot came down under the belly.
		foot.z = stands.z + (behind if (p["mid"] as Vector3).z > (o["mid"] as Vector3).z else -ahead)
	return Vector3(foot.x - gait.x, b.z - a.z, foot.z - gait.z)


## Planting as it walks (the bible's walker row: a planted foot never slides): a foot its gait has down
## (_square_plan's downs) stays where it stands, carried with the ground through the machine's own travel
## and turn (`speed`, `aim` and `turn` as drive has them), its limb reaching for it (_reach_near, its root
## turning it into its plane, _square_roll, and the joint an upright leg's foot turns at, _foot_joint, turning it
## back as its gait turns it, _foot_kept, so the roll never tips it onto its edge; a turning ankle, _ankle_turns, holds its heading as it
## landed and steps where it would turn or tilt past its limit); let go as its gait lifts it, the gap to where the gait has it
## closes over its swing, up to the height its gait lifts it over PLANT_RISE of it and across the floor
## over the whole of it, so it lands where its gait puts it. Each foot keeps that gap, its correction to
## the gait, from frame to frame, so the gait's own motion always comes through whole (a walk under way
## corrects nothing) and a change of gait under it moves nothing; a foot put down over the floor that way
## comes down onto it over PLANT_DROP. Setting off from standing, the gait still coming in, a foot it has
## off the floor swings from where it stands on it, never dragged by the gait's own sweep coming in (a move
## that cuts a squaring short takes the squaring's pose back as ever). One its limb cannot keep where it
## stands (out of reach, past a limit, or turned further aside than its root turns: a machine turning on the
## spot), or whose root's turn would pass its most by the next frame, steps from where it got to, held in
## the body's own axes, to where its gait has it as the step goes, as a step squaring up does (square_arc).
## What stands is the middle of its sole (_sole_mid), so a foot that rolls onto its toes in its gait (the
## Cassowary's) rolls about them, and a splayed limb's end is aimed so that its sole's middle, swung round
## with its root's yaw, comes where it goes; its end goes where the gait has it, moved by the gap, and its
## height is the gait's own once the gait is wholly in. The plan is the gait the pose is most of: the one it starts in, the
## stride it changes gait in, or its own.
## Nothing for a gait that steps no limb (what it had each limb at gives way over SQUARE_CUT,
## _unsquaring). Poses the machine.
func _planting(speed: float, aim: float, turn: float, delta: float) -> void:
	var key := "turn" if _rounding and _spot_key() == "turn" else ("start" if start_weight() >= 0.5 else ("handoff" if changing() else "main"))
	var plan := _square_plan(key)
	if plan.is_empty():
		if _plants.has("rot"):
			_unsquare = {}
			for jn in (_plants["rot"] as Dictionary).keys():
				_unsquare[jn] = [_plants["rot"][jn], _gait_slide.get(jn, Vector3.ZERO)]
			_unsquare_t = 0.0
			_unsquaring(0.0)
		_plants = {}
		_pose()
		return
	if (_plants.get("limbs", []) as Array).size() != plan.size():
		# A plan that gains or loses limbs keeps what it had of each it still has: the Ammit's pivot stance, eased
		# out a second into its walk, gave it back its hands, and its feet, begun again, lost the headings they
		# stood at.
		var kept: Array = []
		var any := false
		if _plants.has("limbs") and _plants.has("of"):
			var of: Array = _plants["of"]
			for p in plan:
				var k := -1
				for j in range(of.size()):
					if is_same(of[j], p):
						k = j
						break
				kept.append(_plants["limbs"][k] if k >= 0 else {})
				any = any or k >= 0
		if any:
			_plants = _plants.duplicate()
			_plants["limbs"] = kept
		else:
			_plants = {"limbs": plan.map(func(_p) -> Dictionary: return {})}
	elif str(_plants.get("key", "")) != key:
		for st in _plants["limbs"]:
			# A foot in the air steps on from where it is, in the new gait's swing; one lifted early too: the phase
			# it would have lifted at is its old gait's, and the Clydesdale's hind foot, slowing into its trot, read
			# the trot's height by it, 5 units up and back in a frame.
			for k in ["off", "from", "to", "from_at", "lift", "early", "peak"]:
				(st as Dictionary).erase(k)
	_plants["key"] = key
	_plants["of"] = plan
	# How fast the turn grows, eased, so a foot landing as a corner begins leads the turn it will stand through.
	_plants["grow"] = lerpf(float(_plants.get("grow", 0.0)), (turn - float(_plants.get("turn", turn))) / maxf(delta, 1e-4), 1.0 - exp(-delta / ANKLE_LEAD_EASE))
	_plants["turn"] = turn
	var g := _gait_of(key)
	var stride := maxf(1.0, float(g.get("stride", 40.0)))
	var phase := fposmod((_dist + (_main_offset if key == "main" else (-_handoff_at if key == "handoff" else _start_offset))) / stride, 1.0)
	# The ground's move under the machine this frame, along the way it faces halfway through the frame's
	# turn, and where each sole stood as it began (the pose is still the last frame's), carried with it: a
	# foot's first frame corrects the whole gap to there.
	var way := Basis(Vector3.UP, aim + turn * delta * 0.5) * Vector3(0.0, 0.0, -speed * body.scale.x * delta)
	var spin := Basis(Vector3.UP, -turn * delta)
	var was: Array = []
	var aloft: Array = []   # the soles off the floor as the frame began (the gait's own measure of down: _square_plan's lifts)
	var reached: Array = []   # how far each limb reached as the frame began, which it keeps (_reach_in)
	var ramp := _blend < 1.0   # the gait not wholly in: setting off (and a run's stride shortening to a stop)
	for i in range(plan.size()):
		var st: Dictionary = _plants["limbs"][i]
		was.append(spin * (_sole_mid(plan[i]["sole"]) - way) if not st.has("corr") or st.has("short") or ramp or _rounding else null)
		aloft.append(_sole_low(plan[i]["sole"]) - float(plan[i]["floor"]) > SQUARE_TOUCH * float(plan[i]["rise"]))
		reached.append(_reach_of(plan[i]["trio"]))
	# A pivot stance that carries its body (the Ammit's, up off its hands) lifts it over its feet, never its feet
	# with it: they stand, step and land where its gait has them under its body as it would stand but for the
	# stance (Ryan, 14 December, of the Ammit: "some really weird slides and jitters"; its feet stood in the air
	# through its turn on the spot, as high as the stance lifts it, and a foot that stepped landed there). The
	# pose a squaring cut short left (_unsquaring) held its feet under the stance's body already, so the carry
	# comes off by the share of the pose its gait has (taken off the whole of it, a set-off straight after the
	# turn put its feet nine units under the floor). Its feet lie as they would too: tipped with the stance's
	# body, a sole stood half a unit into the floor at its toe.
	var bare := Transform3D.IDENTITY   # from where its gait has a sole to where it would but for the stance
	var own := 1.0   # the share of that carry to take off
	var flat := Quaternion.IDENTITY   # and the turn it takes off a foot, in the body's parent's frame (_lean in its own)
	_lean = Basis.IDENTITY
	var carried := _pivot_up > 0.0 and _pivot_body.size() == 6
	if carried:
		var up := smoothstep(0.0, 1.0, _pivot_up)
		var slid := _body_move_slide
		var turned := _body_move_rot
		_body_move_slide -= Vector3(float(_pivot_body[0]), float(_pivot_body[1]), float(_pivot_body[2])) * up
		_body_move_rot -= Vector3(float(_pivot_body[4]), float(_pivot_body[3]), float(_pivot_body[5])) * up
		_pose()
		bare = body.transform
		_body_move_slide = slid
		_body_move_rot = turned
	_pose()
	var inv := body.transform.affine_inverse()
	if carried:
		bare = bare * inv
		if _unsquare_t >= 0.0:
			own = smoothstep(0.0, SQUARE_CUT, _unsquare_t)
		flat = Quaternion.IDENTITY.slerp(bare.basis.get_rotation_quaternion(), own)
		var q := body.transform.basis.get_rotation_quaternion()
		_lean = Basis(q.inverse() * flat * q)
	var rot := {}
	# Turning on the spot, a run or a walker on turning ankles steps round a foot at a time (drive's _rounding):
	# each foot down while another steps, and the one furthest from where it would come down steps next, ahead
	# round the turn by half what the body turns while it stands (_round_lead), so the turn carries it through its
	# place at rest. Feet alike in how far they are (ROUND_TIE: a biped's two, as it starts) go the turn's side
	# first, never by a rounding error.
	var stepping := false
	var next := -1
	if _rounding:
		for st in _plants["limbs"]:
			stepping = stepping or (st as Dictionary).has("step")
		var best := -INF
		for i in range(plan.size() if not stepping else 0):
			var st: Dictionary = _plants["limbs"][i]
			if st.has("lock"):
				var lk: Vector3 = spin * ((st["lock"] as Vector3) - way)
				var mid := _sole_mid(plan[i]["sole"])
				mid = mid.lerp(bare * mid, own)
				var to := Basis(Vector3.UP, _round_lead(plan[i], plan.size(), stride, turn) * float(st.get("fit", 1.0))) * mid
				var far := Vector2(lk.x - to.x, lk.z - to.z).length()
				var score := far - ROUND_TIE * _size * signf(turn * mid.x)   # a left turn (positive) favours the left foot (x negative)
				if far > SQUARE_STILL * _size and score > best and _round_turned(i, turn) <= ROUND_DONE and range(plan.size()).all(func(j: int) -> bool: return j == i or _round_turned(j, turn) <= ROUND_WAIT):
					best = score
					next = i
	for i in range(plan.size()):
		var p: Dictionary = plan[i]
		var st: Dictionary = _plants["limbs"][i]
		var trio: Array = p["trio"]
		var posed := _sole_mid(p["sole"])   # where its gait has its sole
		var here := posed.lerp(bare * posed, own)   # and where it stands by (its pivot stance's carry taken off)
		# How high the middle of its sole stands set down on the floor as its pose has it turned: a foot down stands
		# there, and a step lands there. Its pose had it off the floor (a step squaring up, cut short by a turn on the
		# spot; a gait coming in as it set off) and it stood in the air where it was put down, the Ammit's for half a
		# second as its turn began. Every gait has its soles down within a few hundredths of the floor it stands on.
		var low := INF
		for q in _sole_points(p["sole"]):
			low = minf(low, (q as Vector3).lerp(bare * (q as Vector3), own).y)
		var ground := here.y - (low - float(p["floor"]))
		if st.has("from_at"):
			st["from_at"] = spin * ((st["from_at"] as Vector3) - way)   # carried with the ground
		if st.has("left"):
			if st.has("lock") or st.has("step"):
				st.erase("left")   # down again
			else:
				st["left"] = spin * ((st["left"] as Vector3) - way)   # carried with the ground
		if not st.has("corr"):
			st["corr"] = inv.basis * ((was[i] as Vector3) - here)   # in the body's own axes, so it turns with it
		if _rounding and (i == next or st.has("off")):
			st["short"] = true   # its turn to step round, or in its gait's swing as the step round began
		var want: Vector3   # where its sole goes
		# A planned foot its limb can keep no longer, with its gait's lift no more than PLAN_EARLY of a cycle off,
		# lifts into that swing now, the one swing so much the longer, rather than step and lift again (Ryan, 11
		# December, of the Nemesis, the Baboon and the Polar Bear in a corner: "the skipping"): an outer foot goes
		# further through a corner than its stance has leg for, and its step came a few frames before its lift.
		if st.has("early") and (_rounding or speed <= 0.5 or (st.has("off") and fposmod(phase - float(st["from"]), 1.0) >= float(st["to"]) - float(st["from"]))):
			st.erase("early")
		if st.get("short", false) and st.has("lock") and not st.has("early") and not _rounding and bool(move.get("plan", false)) and speed > 0.5 and _cycle_down(p, phase):
			var till := INF
			for l in p["lifts"]:
				till = minf(till, fposmod(float(l) - phase, 1.0))
			if till * (p["lifts"] as Array).size() <= PLAN_EARLY:   # of its own step's cycle: a foot that steps twice a cycle has half of one
				st["early"] = phase + till   # the phase its gait lifts it at
		if _rounding or (_cycle_down(p, phase) and not st.has("early")):
			if st.has("short") and (not _rounding or not stepping or not st.has("lock")):
				# Its limb could not keep it where it stood: it steps from where it got to, held in the
				# body's own axes so that it never trails behind a hip still turning, to where its gait has
				# it as the step goes, over its swing at the rate its stride goes now (a turn on the spot's
				# slow one too: at full speed's, the Whip Scorpion's hind feet flicked round in a sixth of a
				# second as the rest stepped at a third of its pace), lifted on _square_up's arc as high as
				# its gait lifts it at the most (a step round as high as a squaring's step: the Cassowary's
				# lope had flung its inner thigh up to its chest) and as a squaring's step lifts at the least.
				var from: Vector3 = was[i]
				var lead := Vector3.ZERO   # where it comes down from where its gait has it, in the body's own axes
				if _rounding:
					# As far round as its limb sets it down (_round_fit): the share of the step, and of the turn it lands
					# with, its reach takes.
					var round := _round_lead(p, plan.size(), stride, turn)
					st["fit"] = _round_fit(p, here, ground, flat, inv, round, _heading_lead(p, plan.size(), stride, turn, float(_plants["grow"]), speed, aim), (st.get("turn", Vector3.ZERO) as Vector3).z)
					lead = inv.basis * (Basis(Vector3.UP, round * float(st["fit"])) * here - here)
					stepping = true
				var to := here + body.transform.basis * lead
				var far := Vector2(to.x - from.x, to.z - from.z).length()
				var rise := float(p["rise"])
				st["step"] = {"off": inv.basis * (from - here), "t": 0.0, "dur": _step_time(p, stride), "lead": lead, "yaw": float(st.get("yaw", 0.0)),
					"top": clampf(SQUARE_REACH * far, SQUARE_LIFT_MIN * rise, (SQUARE_LIFT if _rounding else 1.0) * rise)}
				for k in ["short", "lock", "drop", "off", "from", "to", "from_at", "lift", "head", "twist", "land"]:
					st.erase(k)
			if st.has("step"):
				var sp: Dictionary = st["step"]
				sp["t"] = float(sp["t"]) + delta
				# Down where its gait has it (the arc's SQUARE_LAND), it stands: the arc's last share holds its
				# foot where the gait has it, which a turn carries round with the body, so it skidded as it landed.
				var to := here + body.transform.basis * (sp["lead"] as Vector3)
				to.y = minf(to.y, ground)
				if float(sp["t"]) >= float(sp["dur"]) * SQUARE_LAND:
					st["lock"] = to
					st["drop"] = 0.0
					st.erase("step")
				else:
					want = square_arc(here + body.transform.basis * (sp["off"] as Vector3), to, float(sp["top"]), float(sp["t"]) / float(sp["dur"]), false)
			if not st.has("step"):
				if st.has("lock"):
					st["lock"] = spin * ((st["lock"] as Vector3) - way)
					st["drop"] = float(st["drop"]) * exp(-delta / PLANT_DROP)
				else:
					var put: Vector3 = here + body.transform.basis * (st["corr"] as Vector3)   # where it comes down: where the gait puts it, as corrected
					st["lock"] = Vector3(put.x, minf(put.y, ground), put.z)
					st["drop"] = put.y - lerpf(minf(put.y, ground), ground, _blend)   # how far over the floor that leaves it
					for k in ["off", "from", "to", "from_at", "lift"]:
						st.erase(k)
				var lock: Vector3 = st["lock"]
				want = Vector3(lock.x, lerpf(lock.y, ground, _blend) + float(st["drop"]), lock.z)
		else:
			if not st.has("off"):
				# It lifts from where its limb left it: its correction, and what its reach fell short of that by
				# (a hind leg pinned at its limit as a tight turn drew its foot out held still, then threw itself
				# after a swing that had started from where it could not reach).
				st["off"] = (st["corr"] as Vector3) + (st.get("miss", Vector3.ZERO) as Vector3)
				st["yaw0"] = float(st.get("yaw", 0.0))
				st["roll0"] = st.get("turn", Vector3.ZERO)
				st["from"] = phase
				st["to"] = phase + fposmod(_cycle_lands(p, phase) - phase, 1.0)
				if st.has("early"):
					var top := -1.0
					for k in range(PLAN_PEAKS + 1):
						var at := lerpf(float(st["early"]), float(st["to"]), float(k) / PLAN_PEAKS)
						var h := _cycle_height(p, at)
						if h > top:
							top = h
							st["peak"] = at   # the phase its gait has it highest at
				if st.has("lock"):
					st["left"] = st["lock"]   # where it stood, which still counts for a footfall on its side for PLAN_CLEAR_LEAD after
					st["lifted_at"] = phase
				for k in ["lock", "drop", "short", "step", "head", "twist", "land"]:
					st.erase(k)
				if ramp and (_unsquare_t < 0.0 or not bool(aloft[i])):
					# The gait still coming in as it sets off from standing: its foot swings from its place on the
					# floor, never from where the coming gait has it, whose sweep in would drag it along the floor
					# (the Clydesdale's hind foot); the gap to it closes across the swing as ever. A foot on the
					# floor as a squaring is cut short too: its pose given back to the gait dragged the Ammit's foot
					# the same way. One the squaring had in the air mid-step goes back to the walk as it always did,
					# carried with the body: swung from a place on the ground it never stood at, it trailed the body
					# and caught up late (the Polar Bear's hind ankle at 9.7 degrees a frame, its walk's own most 9.1).
					st["from_at"] = was[i]
					st["lift"] = (was[i] as Vector3).y - here.y
			if st.has("early") and st.has("here_was") and fposmod(phase - float(st["from"]), 1.0) < float(st["early"]) - float(st["from"]):
				# Lifted early, it holds where it lifted from, against the body, until its gait lifts it too: its gait
				# has it going back with the ground until then, which took its mark on out of the reach it had just run
				# out of (the Ammit's foot, its hip pinned at its limit, dragged 7 units along the floor and 2 under
				# it). From the frame it lifts: a frame late, its mark went back a unit with its gait first, past what
				# its pinned hip reached, and its foot was pushed a unit under the floor.
				var hb := inv * here
				var hw: Vector3 = st["here_was"]
				var held_off: Vector3 = st["off"]
				st["off"] = Vector3(held_off.x + hw.x - hb.x, held_off.y, held_off.z + hw.z - hb.z)
			var u := clampf(fposmod(phase - float(st["from"]), 1.0) / maxf(1e-4, float(st["to"]) - float(st["from"])), 0.0, 1.0)
			var across := 1.0 - smoothstep(0.0, 1.0, u)
			var up := 1.0 - smoothstep(0.0, PLANT_RISE, u)
			if st.has("from_at"):
				var at: Vector3 = st["from_at"]
				want = Vector3(lerpf(here.x, at.x, across), here.y + float(st["lift"]) * up, lerpf(here.z, at.z, across))
			else:
				var off: Vector3 = st["off"]
				want = here + body.transform.basis * Vector3(off.x * across, off.y * up, off.z * across)
			if bool(move.get("plan", false)) and (key == "main" or speed <= 0.5 or (key == "start" and _start_settled())):
				# It comes down where the stance to come wants it (_plan_land), the gap to there opening across its
				# swing: travelling, and stepping round on the spot. Under way, in a gait's own stride alone: a
				# stride that sets it off or changes its gait is worked out foot by foot already, and a landing
				# planned over it flicked the Clydesdale's hind leg 70 degrees in a frame. Its trot slowed into a
				# sharp corner is planned (_start_settled): unplanned, its feet were carried out of reach and lifted
				# early, all four at once.
				var lands := (1.0 - u) * (float(st["to"]) - float(st["from"]))   # the share of a cycle until it lands
				var keep: Array = []   # the feet standing on its side as it lands, and how near it may land to each
				for j in range(plan.size()):
					var by: Dictionary = _plants["limbs"][j]
					var o: Dictionary = plan[j]
					# A foot standing there, or one lifted from there within PLAN_CLEAR_LEAD of the landing, which still
					# counts (Ryan, 9 December, option 2): let go as it lifted, a few frames before the landing, the
					# landing it had held back was thrown forward (the Ammit's hind feet, 4 to 6 units a frame).
					var stood: Variant = by["lock"] if by.has("lock") and not by.has("step") else (by["left"] if by.has("left") and fposmod(phase + lands - float(by["lifted_at"]), 1.0) <= PLAN_CLEAR_LEAD else null)
					# A limb its pivot stance stands on gives way to none the stance lifts (_pivot_lifts): the Ammit's feet
					# carry it, and a foot held back off its hand's place stood 3 units from where it had lifted and
					# stepped again, neither foot down.
					if j != i and stood != null and (o["mid"] as Vector3).x * (p["mid"] as Vector3).x > 0.0 and _cycle_down(o, phase + lands - PLAN_CLEAR_LEAD) and not (_pivot_lifts(o) and not _pivot_lifts(p)):
						var at := inv * (stood as Vector3)
						keep.append([at.x, at.z, o])
				# Eased, so a foot that lands in its way mid-swing swings its landing over, never throws it (Ryan, 12
				# December: "The baboon is kicking it's foot out in the first sharp corner": a hand landed in the way of a
				# hind foot aloft and its landing went 28 units back in a frame, then 40 the other way as it came down).
				var planned := _plan_land(p, lands, stride, speed, aim, turn, keep)
				var land: Vector3 = (st.get("land", planned) as Vector3).lerp(planned, 1.0 - exp(-delta / PLAN_LAND_EASE))
				st["land"] = land
				want += body.transform.basis * Vector3(land.x, 0.0, land.z) * (1.0 - across)
				st["twist"] = land.y
			else:
				st.erase("twist")
				st.erase("land")
			# Lifted early, it rises as its gait lifts it, from now (stretched over the longer swing it slid along the floor
			# three frames more: Ryan, 11 December, of the Polar Bear's: "the slightest amount of slide in its outer rear leg"),
			# and stays as high as its gait has it at the most until its gait is past that. From the sample its gait has
			# it down in last: its lift's own phase is the first it is up in, 5 units high already for the Ammit, whose
			# foot jumped there in a frame. As fast as its gait lifts it: eased in besides, it lay on the floor five to
			# ten frames, going with the body. The frame it lifts it rises a frame's worth, as its gait's own lift does
			# (held against the body from that frame, it went a frame over the floor at no height). A stride that
			# changes its gait ends where its own takes over, and reads no height past its last sample: its first is
			# another moment's (the Clydesdale's fore foot, 8 units in a frame).
			var high := phase
			var rise := up
			if st.has("early"):
				var samples := float((p["hs"] as Array).size())
				var gone := fposmod(phase - float(st["from"]), 1.0) + _cycle_rate * delta / stride
				var lifts := float(st["early"]) - 1.0 / samples
				high = lifts + gone if lifts + gone < float(st["peak"]) else maxf(float(st["peak"]), float(st["from"]) + gone)
				rise = 0.0
				if key == "handoff":
					high = minf(high, 1.0 - 1.0 / samples)
			# As high as its gait lifts it: a gait not yet wholly in lifts it less (a run's shortened stride as little
			# as it carries). Lifted early, over the floor as its pose has its sole lying: its gait has it rolling onto
			# its toes still, and they dipped a unit and a half under.
			want.y = maxf(want.y, (ground if st.has("early") else float(p["floor"])) + _cycle_height(p, high) * (1.0 - rise) * _stride_k)
		st["corr"] = inv.basis * (want - here)
		st["want"] = want
		st["here_was"] = inv * here   # where its gait had its sole, in the body's own frame (an early lift's hold)
		var foot := str(p["foot"])   # the joint its foot turns at: its end, or a joint under it (_foot_joint)
		var chain: Array = trio if foot == str(trio[2]) else trio + [foot]   # the joints it sets
		var stood := _in_model(joints[foot]).basis   # how its gait turns its foot
		if carried:
			stood = _lean * stood   # as it would but for its pivot stance
		var foot_at := body.transform * _in_model(joints[foot]).origin
		var swivel := int(p["side"]) == 2   # an upright leg stands on a turning ankle (_ankle_turns: the rig tests hold every one to it)
		var turning := swivel or bool((meta[foot] as Dictionary)["radial"])   # and a radial limb's end turns every way (lowforge's _radial_angles keys it so): either holds its foot's heading
		var yaw := 0.0   # radians its ankle turns its foot about the floor's up from where its gait has it
		var held := false   # a foot down, holding its heading
		var yaw_from := 0.0   # off the floor, the turn it lifted with,
		var still := 1.0      # and the share of it left,
		var lead := 0.0       # and the turn it lands with
		var yaw_was := float(st.get("yaw", 0.0))   # the turn its foot was set to last frame
		if turning:
			# A turning ankle (the bible's walker row): a foot down keeps the heading it landed at, carried
			# with the ground, whatever the body turns over it; off the floor, it turns from the heading it
			# lifted with, early in its swing or over its step, to the way the body will face as it lifts again,
			# so the foot leads the turn and the body turns into it (Ryan, 5 December, of the Nemesis: "pivoting
			# the foot BEFORE it hits the ground, giving it a larger degree of rotation and not requiring the
			# inner foot to drag and snap so much"; of a foot landed turned by half that, turning through
			# straight to as far the other way: "it looks to me like it's actually toeing OUTWARD"). A radial
			# limb's pad too (Ryan, 14 December, of the spiders: "really weird rotations with their ankles during
			# sharp turns and pivots"): carried round with its leg, a pad down turned on the floor up to 11° a
			# frame in a corner. It leads the turn as a foot does (_heading_lead): landed square to the body, it
			# stood behind the turn by all the body turned over it.
			var gh := heading_of(body.transform.basis * stood)
			held = st.has("lock") and not st.has("step")
			if held:
				if not st.has("head"):
					st["head"] = gh + float(st.get("yaw", 0.0)) * float(st.get("took", 1.0))   # the turn it came down with: the share of it its shin let it take (below)
				st["head"] = float(st["head"]) - turn * delta
				yaw = wrapf(float(st["head"]) - gh, -PI, PI)
				st.erase("most")
			elif st.has("step"):
				var sp: Dictionary = st["step"]
				yaw_from = float(sp.get("yaw", 0.0))
				still = 1.0 - smoothstep(0.0, SQUARE_LAND, float(sp["t"]) / float(sp["dur"]))
			elif st.has("off"):
				var u := clampf(fposmod(phase - float(st["from"]), 1.0) / maxf(1e-4, float(st["to"]) - float(st["from"])), 0.0, 1.0)
				yaw_from = float(st.get("yaw0", 0.0))
				still = 1.0 - smoothstep(0.0, ANKLE_LEAD, u)
			if not held:
				# Eased onto, so a turn begun at once turns no foot in a frame; never past the turn its ankle could
				# lay it flat at last frame (below).
				var most := float(st.get("most", INF))
				lead = lerpf(float(st.get("lead", 0.0)), clampf(_heading_lead(p, plan.size(), stride, turn, float(_plants["grow"]), speed, aim, float(st.get("twist", NAN))) * (float(st.get("fit", 1.0)) if _rounding else 1.0), -most, most), 1.0 - exp(-delta / ANKLE_LEAD_EASE))
				st["lead"] = lead
				yaw = yaw_from * still + lead * (1.0 - still)
				st.erase("kept")
			st["yaw"] = yaw
		# The joint its foot turns at, moved by the gap from where its gait has its sole, in the model's frame: a
		# turned foot swings its sole about that joint, by the turn the foot takes: off the floor, as far toward the
		# turn it goes to as a frame turns it, and the share of that its shin's lean lets it take (below, as it stood
		# last frame). By the whole turn it went to, a sole that lies far ahead of that joint under a shin leaning back
		# as it lands (the Ammit's turned at its hock then, 19 units behind its sole's middle) came down 3 units to the
		# side of where it had been aimed and was thrown there as it landed.
		var takes := yaw if held or not turning else (yaw_was + clampf(yaw - yaw_was, -deg_to_rad(ANKLE_TURN_RATE) * delta, deg_to_rad(ANKLE_TURN_RATE) * delta)) * float(st.get("took", 1.0))
		var tm := inv * (want - Basis(Vector3.UP, takes) * (Basis(flat) * (posed - foot_at))) if turning else inv * (foot_at + want - posed)
		var deg := {}
		for jn in chain:
			deg[jn] = (_act_rot.get(jn, Vector3.ZERO) as Vector3) + (_gait_rot.get(jn, Vector3.ZERO) as Vector3) + (_form_rot.get(jn, Vector3.ZERO) as Vector3)
		# Under a hinge, the way down to its foot's joint lies as it would but for its pivot stance too (_end_lean):
		# on the hinge as it stands, on its gait's pose and into `deg`, its reach's.
		var leant := _end_lean(trio, foot)
		if leant != Vector3.ZERO:
			(joints[trio[2]] as Node3D).rotation += euler_of(leant)
			deg[trio[2]] = (deg[trio[2]] as Vector3) + leant
			_gait_rot[trio[2]] = (_gait_rot.get(trio[2], Vector3.ZERO) as Vector3) + leant
		var had: Vector3 = st.get("turn", Vector3.ZERO)
		var splayed := int(p["side"]) == 1
		var base := 0.0 if splayed else (deg[trio[0]] as Vector3).z   # the roll its pose has of its own
		# A splayed leg's root turns it as far round as the bearings its gait gives it (_square_plan's `bear`) and
		# SQUARE_YAW beyond either way, from wherever its gait has it: onto its end's mark, as an upright leg's
		# (its foot holds its own heading, so its sole no longer swings round with its limb).
		var roll := _square_roll(trio, foot, tm, 1, had.y, 0.0, SQUARE_YAW * 2.0 + rad_to_deg((p["bear"] as Vector2).y - (p["bear"] as Vector2).x)) if splayed else _square_roll(trio, foot, tm, 2, had.z, base, _ankle_tilt(foot))
		var rolled := st.has("turn")
		var sway := SQUARE_SWAY * delta   # how far its root may swing this frame (below)
		if splayed:
			# A splayed foot down that would lie past those bearings by the next frame, at the rate the body turns it
			# round its hip now, steps from where it stands before its limb lets it slide (an upright leg's once its
			# roll is read again, below): against its gait's own bearings, never against where its gait has it now.
			# Its walk rows the leg round, and on the spot that turned the inside feet further than their root could
			# follow (Ryan, 14 December: "Funnel pivot has some really strange leg extensions").
			var hip: Vector3 = p["hip"]
			var bear: Vector2 = p["bear"]
			var wb := inv * want
			var b := wrapf(atan2(wb.x - hip.x, wb.z - hip.z) - float(p["bmid"]), -PI, PI)
			var will := 2.0 * b - float(st.get("bw", b))
			if st.has("lock") and (will > bear.y + deg_to_rad(SQUARE_YAW) or will < bear.x - deg_to_rad(SQUARE_YAW)):
				st["short"] = true
			var swung := rad_to_deg(absf(wrapf(b - float(st["bw"]), -PI, PI))) if st.has("bw") else 0.0   # how far its mark swung round its hip this frame
			st["bw"] = b
			# Its root's turn swings as far again as its gait swung its sole round its hip this frame: what the eye
			# sees swing is the leg, never a turn that only takes back its gait's own (on the spot an inside foot's
			# walking swing and its landing go opposite ways, and its root at SQUARE_SWAY set the Whip Scorpion's
			# middle foot down 13 units short); or as far as its mark swung round its hip, where that is further: a
			# foot down is where it stands and one in the air goes where it lands, so its leg follows it, and
			# SQUARE_SWAY is for what is left (in a sharp corner the Funnel-web's inside foot stood as its hip went
			# by and its root, 0.3° behind, let it slip a quarter of a unit and lift early; coming down it was 117°
			# of root from where it lifted, and behind by 9 units a frame before it landed).
			var hb := inv * here
			var gb := atan2(hb.x - hip.x, hb.z - hip.z)
			if st.has("gb"):
				sway += maxf(rad_to_deg(absf(wrapf(gb - float(st["gb"]), -PI, PI))), swung)
			st["gb"] = gb
		if swivel and st.has("off"):
			# Off the floor in its swing, its foot holds to no plane: the roll it lifted with gives way across
			# the swing. Reaching for its plane there, a foot tucked up behind its hip swung the roll from one
			# end of its range to the other (Ryan, 5 December, of the Cassowary's outer foot setting off: "almost
			# like it's ragdolling").
			var asked := roll
			roll = (st["roll0"] as Vector3) * still
			if bool(move.get("plan", false)):
				# A planned foot comes down to a side of where its gait has it (_plan_land), so its hip rolls it over
				# its landing as it comes down, from PLAN_ROLL of its swing: let go until it stood, it landed short
				# of its place by all the roll had still to swing and stepped again at once.
				var lands := smoothstep(PLAN_ROLL, 1.0, clampf(fposmod(phase - float(st["from"]), 1.0) / maxf(1e-4, float(st["to"]) - float(st["from"])), 0.0, 1.0))
				roll = roll.lerp(asked, lands)
				if rolled:
					roll = had + (roll - had).limit_length(SQUARE_SWAY * delta)   # swung to, never thrown: stepping round on the spot its landing lies well aside
		elif st.has("turn"):
			roll = (st["turn"] as Vector3) + (roll - (st["turn"] as Vector3)).limit_length(sway)   # swung to, never thrown
		st["turn"] = roll
		if roll != Vector3.ZERO:
			(joints[trio[0]] as Node3D).rotation += euler_of(roll)
			deg[trio[0]] = (deg[trio[0]] as Vector3) + roll
			_gait_rot[trio[0]] = (_gait_rot.get(trio[0], Vector3.ZERO) as Vector3) + roll
		# Its end reaches for where that puts its foot's joint (_end_for).
		var turns := _reach_near(trio, _reach_in(trio, _end_for(trio, foot, tm), PLANT_REACH, float(reached[i])), deg)
		if not splayed and st.has("lock") and roll.z != 0.0 and not turns.is_empty():
			# A planted upright leg's roll read again with its limb folded to its mark: the fold turns its hip
			# about an axle the roll has not tipped, so it swings the foot back out of the plane the roll brought
			# its mark into. Read once, the Polar Bear's fore foot stepping round on the spot came a hundredth of
			# its size aside of where it stood at 15° of roll, and stepped again.
			for jn in [trio[0], trio[1]]:
				(joints[jn] as Node3D).rotation += euler_of(turns.get(jn, Vector3.ZERO) as Vector3)
			var more := _square_roll(trio, foot, tm, 2, 0.0, base + roll.z, _ankle_tilt(foot))
			for jn in [trio[0], trio[1]]:
				(joints[jn] as Node3D).rotation -= euler_of(turns.get(jn, Vector3.ZERO) as Vector3)
			if rolled:
				more = had + (roll + more - had).limit_length(SQUARE_SWAY * delta) - roll   # swung to, never thrown
			if more.z != 0.0:
				(joints[trio[0]] as Node3D).rotation += euler_of(more)
				deg[trio[0]] = (deg[trio[0]] as Vector3) + more
				_gait_rot[trio[0]] = (_gait_rot.get(trio[0], Vector3.ZERO) as Vector3) + more
				roll += more
				st["turn"] = roll
				turns = _reach_near(trio, _reach_in(trio, _end_for(trio, foot, tm), PLANT_REACH, float(reached[i])), deg)
		if not splayed and roll.z != 0.0 and not turns.is_empty():
			# And its reach read again from where that answer folds it, its roll with it, while its end is off its
			# mark: a rolled hip still folds about the axle its roll has not tipped, which the reach takes for the one
			# it has, so one answer left the Ammit's outside foot 0.2 units short of where it stood by the end of a
			# corner's stance, its hip rolled 23°, and it lifted early with its other foot still in the air.
			var goal := _reach_in(trio, _end_for(trio, foot, tm), PLANT_REACH, float(reached[i]))
			for again in range(PLANT_AGAIN):
				for jn in [trio[0], trio[1]]:
					(joints[jn] as Node3D).rotation += euler_of(turns.get(jn, Vector3.ZERO) as Vector3)
				if foot != str(trio[2]):
					# A foot that turns under its end: its end's mark read again as that answer lays the way from its end
					# to its foot's joint, which a rolled hip's fold tips a little with the leg.
					(joints[trio[2]] as Node3D).rotation += euler_of(turns.get(trio[2], Vector3.ZERO) as Vector3)
					goal = _reach_in(trio, _end_for(trio, foot, tm), PLANT_REACH, float(reached[i]))
					(joints[trio[2]] as Node3D).rotation -= euler_of(turns.get(trio[2], Vector3.ZERO) as Vector3)
				var more := {}
				if _in_model(joints[trio[2]]).origin.distance_to(goal) > PLANT_NEAR:
					if st.has("lock"):
						var tip := _square_roll(trio, foot, tm, 2, 0.0, base + roll.z, _ankle_tilt(foot))
						if rolled:
							tip = had + (roll + tip - had).limit_length(SQUARE_SWAY * delta) - roll   # swung to, never thrown
						if tip.z != 0.0:
							(joints[trio[0]] as Node3D).rotation += euler_of(tip)
							deg[trio[0]] = (deg[trio[0]] as Vector3) + tip
							_gait_rot[trio[0]] = (_gait_rot.get(trio[0], Vector3.ZERO) as Vector3) + tip
							roll += tip
							st["turn"] = roll
					var folded := {}
					for jn in trio:
						folded[jn] = (deg[jn] as Vector3) + (turns.get(jn, Vector3.ZERO) as Vector3)
					more = _reach_limb(trio, goal, folded)
				for jn in [trio[0], trio[1]]:
					(joints[jn] as Node3D).rotation -= euler_of(turns.get(jn, Vector3.ZERO) as Vector3)
				if more.is_empty():
					break
				for jn in trio:
					turns[jn] = (turns.get(jn, Vector3.ZERO) as Vector3) + (more.get(jn, Vector3.ZERO) as Vector3)
		if not splayed and st.has("lock") and rolled:
			# A foot down whose root's roll, with its pose's own, would pass its most by the next frame, at the
			# rate it turns now, steps from where it stands before its limb lets it slide.
			var will := base + 2.0 * roll.z - had.z
			if absf(will) >= _ankle_tilt(foot) and absf(will) > absf(base):
				st["short"] = true
		if turning:
			# The joint its foot turns at (its ankle, or under a hock the joint at the ball of its foot) sets its
			# foot flat and to its heading from wherever the leg above it ends; a foot down it cannot turn or
			# tilt that far steps. Off the floor, the turn it lifted with gives way to the one it lands with,
			# about the floor's up.
			var q := body.transform.basis.get_rotation_quaternion()
			var upright := 1.0   # the share of its turn it takes, off the floor
			if not held:
				# Off the floor, turned the less as its shin lies back from upright: about the floor's up, a foot whose
				# shin lies back asks its yaw and its roll together past their limits, and clamped apart they threw
				# the Polar Bear's folded paw from one corner of its range to the other (25° to 38° in a frame).
				# Whole within ANKLE_UPRIGHT of upright, where every foot lifts and lands, so it lands as it turns. A
				# share that comes in as the turn it lifted with gives way: whole as it lifts, as it was down (the
				# Ammit's hand, its forearm never upright, lost four tenths of its turn the frame it lifted, 11° of its
				# wrist's yaw and 10° of its roll at once).
				upright = lerpf(smoothstep(0.0, cos(deg_to_rad(ANKLE_UPRIGHT)), (_foot_frame(trio, foot, deg, turns).inverse() * (q.inverse() * Vector3.UP)).y), 1.0, still)
			# The share it takes, for where its end is aimed next frame (above) and the heading it lands with: a planned
			# foot lands well ahead of its hip, its shin lying back, and held to the whole turn as it stood, its ankle
			# met its limits and tipped it.
			st["took"] = upright
			var turned := func(a: float) -> Vector3: return _foot_kept(trio, foot, Basis(q.inverse() * Quaternion(Vector3.UP, a * upright) * q) * stood, deg, turns)
			# Off the floor, its foot set to the turn easing from the one it lifted with to the one it lands with
			# (yaw), as its reach aims its sole for: carried as a gap in the ankle's own degrees from where it
			# stood, the shin moving under it pitched the Polar Bear's paw into the floor as a step began.
			var kept: Vector3 = turned.call(yaw)
			if not held:
				# Turned only as far as its ankle can lay it flat (a steep ankle's turn about the floor's up asks
				# its tilt too: the Polar Bear's paw, landed at its tilt, stepped again at once and dragged through
				# a step its ankle could not lay it flat in): the largest share of the turn that fits, and it lands
				# turned no further. Judged by its yaw and roll alone: its pitch is its gait's, and a wrist whose
				# gait pitched it past its limit found no turn that fit and snapped to straight and back (the
				# Baboon's, 17° a frame).
				var lim: Dictionary = (meta[foot] as Dictionary).get("limits", {})
				var fits := func(k: Vector3) -> bool: var o := k - clamp_degrees(k, lim); return Vector2(o.y, o.z).length() < 1e-3
				st["most"] = INF
				var go := yaw   # the turn it fits
				if not fits.call(kept):
					var lo := 0.0
					var hi := 1.0
					for k in range(ANKLE_FIT_STEPS):
						var mid := (lo + hi) * 0.5
						if fits.call(turned.call(yaw * mid)):
							lo = mid
						else:
							hi = mid
					go = yaw * lo
					st["most"] = absf(go)
				# Swung there, never thrown: a share that jumps (a wrist whose limit its gait pitches it across) turns
				# its foot no faster than ANKLE_TURN_RATE, and every step lasts long enough to get there as it lands.
				var set_to := yaw_was + clampf(go - yaw_was, -deg_to_rad(ANKLE_TURN_RATE) * delta, deg_to_rad(ANKLE_TURN_RATE) * delta)
				if set_to != yaw:
					kept = turned.call(set_to)
				st["yaw"] = set_to
			if held and swivel:
				# Steps before it gets there: where its limb's joints would be by the next frame, at the rate they
				# turn now, past a limit (a foot rolling onto its toes reads its held heading as a tilt, fast; the
				# Ammit's hip pinned at its pitch let its foot slide until it fell short). An upright leg's: a
				# splayed leg's foot steps by its bearings, above.
				var at: Array = []
				for jn in chain:
					at.append(kept if jn == foot else (deg[jn] as Vector3) + (turns.get(jn, Vector3.ZERO) as Vector3))
				var had_at: Array = st.get("kept", at)
				# One that would lift early (within PLAN_EARLY of its gait's lift) reads PLAN_EARLY_AHEAD on, and lifts
				# before the joint gets there (Ryan, 17 December, of the Polar Bear in a corner: "jerks a lot"): a leg
				# running out turns its knee faster every frame, 22 degrees in the last before its limit, and the foot
				# lifted from there threw it 40 back in one.
				var ahead := 1.0
				if bool(move.get("plan", false)) and speed > 0.5 and not _rounding and delta > 0.0 and absf(turn) > PLAN_EARLY_TURN:
					var till := INF
					for l in p["lifts"]:
						till = minf(till, fposmod(float(l) - phase, 1.0))
					till *= (p["lifts"] as Array).size()
					if till > PLAN_LATE and till <= PLAN_EARLY:
						ahead = maxf(1.0, PLAN_EARLY_AHEAD / delta)
				for k in range(chain.size()):
					var will: Vector3 = (at[k] as Vector3) + ((at[k] as Vector3) - (had_at[k] as Vector3)) * (ahead if chain[k] == trio[1] else 1.0)
					var over := (will - clamp_degrees(will, (meta[chain[k]] as Dictionary).get("limits", {}))).abs()
					if maxf(over.x, maxf(over.y, over.z)) > LIMIT_SLACK:
						st["short"] = true
				st["kept"] = at
			turns[foot] = kept - (deg[foot] as Vector3)
		for jn in chain:
			_gait_rot[jn] = (_gait_rot.get(jn, Vector3.ZERO) as Vector3) + (turns.get(jn, Vector3.ZERO) as Vector3)
			rot[jn] = _gait_rot[jn]
	_plants["rot"] = rot   # what it has each limb at, for a stride that changes gait to take over from
	_pose()
	# What each limb fell short of putting its sole where it went by, in its own plane (what its reach could
	# not take up, not what its root's turn has yet to swing it through) and the body's own axes, and a
	# planted foot its limb left short of where it stands steps next frame.
	for i in range(plan.size()):
		var st: Dictionary = _plants["limbs"][i]
		var real := _sole_mid(plan[i]["sole"])
		var u := (body.transform.basis * _in_model(joints[plan[i]["trio"][1]]).basis * axis_vector("pitch")).normalized()
		var gap := real - (st["want"] as Vector3)
		st["miss"] = inv.basis * (gap - u * gap.dot(u))
		if st.has("lock"):
			var lock: Vector3 = st["lock"]
			# A planned foot about to lift (within PLAN_LATE of it) goes short the frames left rather than step and lift
			# at once, and one that would lift early (within PLAN_EARLY) does so at PLAN_EARLY_MISS.
			var till := INF
			if bool(move.get("plan", false)) and speed > 0.5:
				for l in plan[i]["lifts"]:
					till = minf(till, fposmod(float(l) - phase, 1.0))
			till *= (plan[i]["lifts"] as Array).size()   # of its own step's cycle
			if till > PLAN_LATE and Vector2(real.x - lock.x, real.z - lock.z).length() > (PLAN_EARLY_MISS if till <= PLAN_EARLY else PLANT_MISS) * _size:
				st["short"] = true


## Whether a limb's end is a turning ankle (the bible's walker row): one its sidecar limits about the
## floor's up as well as bending, which keeps a planted foot's heading (_planting).
func _ankle_turns(jn: String) -> bool:
	return ((meta.get(jn, {}) as Dictionary).get("limits", {}) as Dictionary).has("yaw")


## How far a turning ankle tilts its foot either way, in degrees: an upright leg's hip rolls no further
## than its ankle can lay the foot back flat (_planting).
func _ankle_tilt(jn: String) -> float:
	var r: Array = ((meta[jn] as Dictionary).get("limits", {}) as Dictionary).get("roll", [0.0, 0.0])
	return minf(absf(float(r[0])), absf(float(r[1])))


## A basis's heading about the floor's up, in radians: the way its own pitch axis lies across the floor,
## which a bend about that axis leaves as it is (Basis(Vector3.UP, a) reads a).
static func heading_of(b: Basis) -> float:
	return atan2(-b.x.z, b.x.x)


## Seconds a planted limb's step takes (_planting): its swing at the rate its stride goes now, held between
## a squaring's step's least and most.
func _step_time(p: Dictionary, stride: float) -> float:
	return clampf(float(p["swing"]) * stride / maxf(1.0, _cycle_rate), SQUARE_STEP_MIN, SQUARE_STEP_MAX)


## The turn about the floor's up a turning ankle lands its foot with (_planting), in radians: what the body
## turns while it stands, the turn carried on as it is growing (`grow`, radians a second a second) and never
## past its end, so the body turns into it and it is never toed out of the turn till the body passes it: led
## by the turn of the moment alone, an inner foot landing as a sharp corner began was toed out of it before it
## lifted (Ryan, 5 December: "the inner foot ... it's still toeing the opposite way it needs to"); stepping round on the spot, twice as far round as the step puts it down (_round_lead: half that turn).
## Never past ANKLE_LEAD_MOST of its ankle's limit, so its leg's own set of the ankle as it lands leaves it
## room: at the whole of it, that carried it past the limit and it stepped again at once. A run's too (Ryan,
## 6 December, of the Cassowary: "the foot planting the turn direction at the ankle"): its held feet slid a
## twentieth of what they did landing straight in its corners, though more in a slow turn. A radial limb's
## pad leads the turn too (Ryan, 15 December, of the spiders' pads landing square to the body: "Turns in the
## air aren't noticeable, turns on the ground are. So I say land it into the turn"): by the whole turn its
## stance stands through, since its ankle turns every way, and never past RADIAL_LEAD_MOST.
func _heading_lead(p: Dictionary, n: int, stride: float, turn: float, grow: float, speed := 0.0, aim := 0.0, twist := NAN) -> float:
	var jn := str(p["foot"])   # the joint its foot turns at
	var radial := bool((meta[jn] as Dictionary)["radial"])
	var y: Array = ((meta[jn] as Dictionary).get("limits", {}) as Dictionary).get("yaw", [0.0, 0.0])
	var most := deg_to_rad(RADIAL_LEAD_MOST) if radial else deg_to_rad(minf(absf(float(y[0])), absf(float(y[1])))) * ANKLE_LEAD_MOST
	if _rounding:
		# Never past the turn still to come where its driver says (drive's `ahead`): a foot put down as the
		# turn ended stood turned past the way the body came to face (Ryan, 9 December, of the Nemesis: "after
		# the 180 turn, it points its toe in before even taking off").
		var round := 2.0 * _round_lead(p, n, stride, turn)
		if not _ahead.is_empty():
			var come := (_ahead[_ahead.size() - 1] as Vector4).z
			round = clampf(round, minf(0.0, come), maxf(0.0, come))
		return clampf(round, -most, most)
	var stands := _stance_share(p) * stride / maxf(1.0, _cycle_rate)   # seconds it stands
	var end := turn + grow * stands
	var lead: float
	if turn * end < 0.0:
		lead = turn * turn / -grow * 0.5 if absf(grow) > 1e-4 else 0.0   # it ends before the foot lifts
	else:
		lead = (turn + end) * 0.5 * stands
	if bool(move.get("plan", false)) and not is_nan(twist):
		lead = twist   # a planned footfall knows the turn it stands through (_plan_land)
	elif not _ahead.is_empty():
		# Never past the turn it will stand through where its driver says: a foot lifted as the turn onto its
		# way ran, and landed as it ended, stood toed into a turn the body never made (Ryan, 10 December, of
		# the Nemesis setting off: "a counter clockwise turn into a right corner, the toe goes the wrong way").
		var come := (_ahead[clampi(roundi(stands / AHEAD_STEP) - 1, 0, _ahead.size() - 1)] as Vector4).z
		lead = clampf(lead, minf(0.0, come), maxf(0.0, come))
	if bool(move.get("plan", false)) and speed > 0.5 and not radial:
		# A planned foot faces the way the ground under it goes where that is further into the turn: a long
		# body's inner fore foot steps in across the corner (Ryan, 7 December, of the Polar Bear: "the inner feet
		# aren't pointing in ... point the feet in the direction of the destinations"); a hind foot's path, swung
		# out as the body turns, never toes it out. A foot with toes: a pad under a plumb post goes no way of its
		# own, and far out at the side of a tight corner the ground under it goes sideways or back.
		var way := _path_way(p["mid"], speed, aim, turn)
		var along := atan2(-way.x, -way.z)
		if along * turn > 0.0 and absf(along) > absf(lead):
			lead = along
	return clampf(lead, -most, most)


## How far round the turn a run stepping round on the spot puts a foot down ahead of where its gait has it
## (_planting), in radians: half the turn it stands through (_round_span) on a turning ankle, and without one
## half what the body turns while it stands, through the steps of the other `n` - 1 each in its turn.
func _round_lead(p: Dictionary, n: int, stride: float, turn: float) -> float:
	var span := _round_span(p)
	return signf(turn) * span * 0.5 if span > 0.0 else turn * float(n - 1) * SQUARE_LAND * _step_time(p, stride) * 0.5


## The turn a foot on a turning ankle stands through stepping round on the spot, in radians: ROUND_SHARE of
## the most its ankle may land it with (at the whole of that the Nemesis's feet landed toes to toes; Ryan, 10
## December: "Steps on its own toes a bit. Can we go between"), so it lands turned that far into the turn and
## stands as the body turns onto it. Its feet
## step in turn, evenly: one steps once it has stood through its own landing turn (ROUND_DONE) and the others
## through most of theirs (ROUND_WAIT), so each lands ahead of the body and the body never leads its legs
## (Ryan, 10 December, of the Nemesis stepping as soon as its other foot was down: "A few too many steps in the
## pivot"; and of its feet both standing until the body had turned as far past them: "it's leading with its
## torso, so the legs cross before it steps quick to correct it. It's not technically incorrect, it just reads
## too graceful, not a machine"). None for a foot without one.
func _round_span(p: Dictionary) -> float:
	var y: Array = ((meta[str(p["foot"])] as Dictionary).get("limits", {}) as Dictionary).get("yaw", [])
	return deg_to_rad(minf(absf(float(y[0])), absf(float(y[1])))) * ANKLE_LEAD_MOST * ROUND_SHARE if y.size() == 2 else 0.0


## How far into the turn a foot stepping round on the spot stands turned, as a share of the turn its ankle
## stands through (_round_span) and its limb's reach let it land with (_round_fit): nought for a foot without a
## turning ankle, which steps whenever its turn comes.
func _round_turned(i: int, turn: float) -> float:
	var st: Dictionary = _plants["limbs"][i]
	var span := _round_span(_square_plan(str(_plants.get("key", "main")))[i]) * float(st.get("fit", 1.0))
	return float(st.get("yaw", 0.0)) * signf(turn) / span if span > 0.0 else 0.0


## The share of a step round on the spot an upright leg on a turning ankle takes (_planting): of `lead`, how
## far round the body's middle it puts its foot down from where its gait has it (`here`, the body's parent's
## frame), and of `head`, the turn its foot lands with (radians). All of it where its limb sets the middle of
## its sole down there on the floor, its root rolled to it (_square_roll, from `near`) within the tilt its
## ankle takes back and its limb folded to it within its bones and its joints' limits (_reach_in,
## _reach_limb), and a step 1 / ROUND_ROOM as far besides, so it lands short of the end of its reach; else
## ROUND_ROOM of the most that does, read over ROUND_FIT_STEPS halvings. Whole too where none does: its reach
## says nothing there. A turning foot swings the joint it turns at about the middle of its sole: the Ammit's
## turned at its hock then, 19 units behind, and a step landing its outside foot turned 20 degrees asked its
## hock 6 units out, past what its knee straightens to in its pivot stance; the foot came down half a unit
## over the floor and a unit off, and stepped again at once, its other foot drawn up off the floor behind it.
func _round_fit(p: Dictionary, here: Vector3, ground: float, flat: Quaternion, inv: Transform3D, lead: float, head: float, near: float) -> float:
	if int(p["side"]) != 2 or _round_span(p) <= 0.0:
		return 1.0
	var trio: Array = p["trio"]
	var j0 := joints[trio[0]] as Node3D
	var keep := j0.rotation
	var deg := {}
	for jn in trio:
		deg[jn] = (_act_rot.get(jn, Vector3.ZERO) as Vector3) + (_gait_rot.get(jn, Vector3.ZERO) as Vector3) + (_form_rot.get(jn, Vector3.ZERO) as Vector3)
	var base := (deg[trio[0]] as Vector3).z
	var foot := str(p["foot"])
	var tilt := _ankle_tilt(foot)
	var arm := Basis(flat) * (_sole_mid(p["sole"]) - body.transform * _in_model(joints[foot]).origin)   # from the joint its foot turns at to the middle of its sole, its foot flat
	var je := joints[trio[2]] as Node3D
	var kept := je.rotation
	var leant := _end_lean(trio, foot)   # under a hinge, the way down to its foot's joint as it would lie but for its pivot stance, as its planting lays it
	je.rotation = kept + euler_of(leant)
	deg[trio[2]] = (deg[trio[2]] as Vector3) + leant
	var fits := func(k: float) -> bool:
		var to := Basis(Vector3.UP, lead * k) * here
		to.y = minf(to.y, ground)
		var tm := inv * (to - Basis(Vector3.UP, head * k) * arm)   # where that joint goes, in the model's frame
		var roll := _square_roll(trio, foot, tm, 2, near, base, tilt)
		var at := deg.duplicate()
		at[trio[0]] = (deg[trio[0]] as Vector3) + roll
		j0.rotation = keep + euler_of(roll)
		var hip := _in_model(j0).origin
		var u := (_in_model(joints[trio[1]]).basis * axis_vector("pitch")).normalized()
		var aside := (tm - hip).dot(u) - (_in_model(joints[foot]).origin - hip).dot(u)   # what its roll left it out of its plane by
		var te := _end_for(trio, foot, tm)   # and where its end goes for it
		var ok := absf(aside) <= ROUND_ASIDE and _reach_in(trio, te, PLANT_REACH).distance_squared_to(te) <= 1e-6 and not _reach_limb(trio, te, at).is_empty()
		j0.rotation = keep
		return ok
	var fit := 1.0
	if not fits.call(1.0 / ROUND_ROOM):
		var lo := 0.0
		var hi := 1.0 / ROUND_ROOM
		for s in range(ROUND_FIT_STEPS):
			var mid := (lo + hi) * 0.5
			if fits.call(mid):
				lo = mid
			else:
				hi = mid
		if lo > 0.0:
			fit = lo * ROUND_ROOM
	je.rotation = kept
	return fit


## The gait alone at `at` (0 to 1) of its cycle, posed (_square_plan's samples): its tracks and body, its holds.
func _plan_pose(g: Dictionary, curves: Dictionary, stride: float, at: float) -> void:
	_gait_rot = {}
	_gait_slide = {}
	_blend = 1.0
	_dist = stride * at
	var cyc := [Vector3.ZERO, Vector3.ZERO]
	_add_cycles(g, curves, 1.0, 0.0, cyc)
	var hold: Dictionary = gait.get("hold", {})
	for name in hold.keys():
		if joints.has(name):
			var h: Array = hold[name]
			_gait_rot[name] = (_gait_rot.get(name, Vector3.ZERO) as Vector3) + Vector3(float(h[0]), float(h[1]), float(h[2]))
	var bh: Array = gait.get("body_hold", [])
	if bh.size() >= 6:
		cyc[0] += Vector3(float(bh[0]), float(bh[1]), float(bh[2]))
		cyc[1] += Vector3(float(bh[4]), float(bh[3]), float(bh[5]))
	_body_move_slide = cyc[0]
	_body_move_rot = cyc[1]
	_pose()


## The gait a plan's key names (_square_plan): the machine's own ("main"), the one it starts and stops in
## ("start"), or the stride it changes from that into its own in ("handoff").
func _gait_of(key: String) -> Dictionary:
	if key == "main":
		return gait
	if key == "turn":
		return _turn_gait["gait"]
	return _start_gait["handoff"] if key == "handoff" else _start_gait["gait"]


## How high a planted limb's sole is off the floor at `phase` of its gait's cycle: the plan's samples
## (_square_plan), read straight across between them.
func _cycle_height(p: Dictionary, phase: float) -> float:
	var hs: Array = p["hs"]
	var x := fposmod(phase, 1.0) * hs.size()
	var i := mini(int(x), hs.size() - 1)
	return lerpf(float(hs[i]), float(hs[(i + 1) % hs.size()]), x - float(i))


## Whether its gait has a planted limb's foot down at `phase` (0 to 1) of its cycle: its plan's downs, and
## where in the sample it lands or lifts in it stands (_square_plan).
func _cycle_down(p: Dictionary, phase: float) -> bool:
	var downs: Array = p["downs"]
	var n := downs.size()
	var x := fposmod(phase, 1.0) * n
	var i := mini(int(x), n - 1)
	if downs[i]:
		return true
	if (p["land"] as Dictionary).has(i):
		return x - float(i) >= float(p["land"][i])
	return (p["lift"] as Dictionary).has(i) and x - float(i) < float(p["lift"][i])


## The phase of its gait's cycle at which a planted limb's foot next comes down as it walks (its plan's
## downs, where in the sample it lands in) after `phase` (0 to 1); `phase` itself where it never does.
func _cycle_lands(p: Dictionary, phase: float) -> float:
	var downs: Array = p["downs"]
	var n := downs.size()
	var i := mini(int(fposmod(phase, 1.0) * n), n - 1)
	for step in range(1, n + 1):
		if downs[(i + step) % n] and not downs[(i + step - 1) % n]:
			return fposmod((float(i + step - 1) + float((p["land"] as Dictionary).get((i + step - 1) % n, 1.0))) / n, 1.0)
	return fposmod(phase, 1.0)


## Setting off from a standstill with a start gait that hands over: the start gait set to its
## handoff's moment, when it is not yet showing (a machine that stepped round on the spot
## first keeps its step, and the change counts from that moment of its stride nearest now),
## and the gait's own phase set to meet the change's end.
func _set_off(stood: bool) -> void:
	if not _start_gait.has("handoff"):
		return
	var s := maxf(1.0, float((_start_gait["gait"] as Dictionary).get("stride", 40.0)))
	if stood:
		_start_offset = float(_start_gait["from"]) * s - _dist
		_handoff_at = _dist
	else:
		var past := fposmod((_dist + _start_offset) / s - float(_start_gait["from"]) + 0.5, 1.0) - 0.5
		_handoff_at = _dist - past * s
	_main_offset = float(_start_gait["to"]) * maxf(1.0, float(gait.get("stride", 40.0))) - _handoff_at
	_handing = true


## How much of its moving is the gait it starts and stops in, by its share of its full
## speed: 1 under the start's `below`, 0 over its `full` (0 for a gait that names none); and
## wholly that gait standing, and off the mark until the stride it changes in begins.
func start_weight() -> float:
	if _start_gait.is_empty():
		return 0.0
	if _start_gait.has("handoff") and (not _handing or _dist < _handoff_at):
		return 1.0
	return 1.0 - smoothstep(float(_start_gait["below"]), float(_start_gait["full"]), _speed / maxf(1.0, top_speed))


## Whether the gait a machine starts and stops in shows past its setting off: the stride it changes gait in
## played out (or none to play), as it slows again under way.
func _start_settled() -> bool:
	return not _start_gait.is_empty() and (not _start_gait.has("handoff") or (_handing and _dist - _handoff_at >= float(_start_gait["handoff"]["stride"])))


## Whether the stride a machine changes gait in is playing (the twenty-second notes): from
## its handoff's start to its length, after which the gait's own cycle takes over where the
## change ends.
func changing() -> bool:
	return _handing and _start_gait.has("handoff") and _dist >= _handoff_at and _dist - _handoff_at < float(_start_gait["handoff"]["stride"])


## A gait's cycles at `k` (its tracks and its body's bob, each at its stride's phase, `offset`
## units on), added to the gait's joints and to `body` ([slide, turn]).
func _add_cycles(g: Dictionary, curves: Dictionary, k: float, offset: float, body_out: Array) -> void:
	if k <= 0.0:
		return
	var phase := fposmod((_dist + offset) / maxf(1.0, float(g.get("stride", 40.0))), 1.0)
	var tracks: Dictionary = g.get("tracks", {})
	for name in tracks.keys():
		if not joints.has(name) or not curves.has(name):
			continue
		var tr: Dictionary = tracks[name]
		var v := curve_at(curves[name], fposmod(phase + float(tr.get("phase", 0.0)), 1.0))
		if v.size() >= 3:
			_gait_rot[name] = _gait_rot.get(name, Vector3.ZERO) + Vector3(float(v[0]), float(v[1]), float(v[2])) * k
		if v.size() >= 6:
			_gait_slide[name] = _gait_slide.get(name, Vector3.ZERO) + Vector3(float(v[3]), float(v[4]), float(v[5])) * k
	if curves.has(BODY):
		var v := curve_at(curves[BODY], phase)
		if v.size() >= 6:
			body_out[0] += Vector3(float(v[0]), float(v[1]), float(v[2])) * k
			body_out[1] += Vector3(float(v[4]), float(v[3]), float(v[5])) * k   # authored (yaw, pitch, roll)


## Degrees a steered joint turns for `raw` (its gain times the turn rate): eased toward its
## limit on its axis that way rather than stopped hard at it, so a knuckle comes round to full
## lock as the turn builds.
func steer_soft(name: String, raw: float) -> float:
	var m: Dictionary = meta.get(name, {})
	var lim: Dictionary = m.get("limits", {})
	var axis := str(m.get("axis", "yaw"))
	if not (lim.has(axis) and lim[axis] is Array and (lim[axis] as Array).size() == 2):
		return raw
	var edge := absf(float(lim[axis][1] if raw > 0.0 else lim[axis][0]))
	return raw if edge <= 0.0 else edge * tanh(raw / edge)


func _evaluate_gait(aim: float, turn: float) -> void:
	_gait_rot.clear()
	_gait_slide.clear()
	# The cycles: a walk, stride by stride, and the gait it starts and stops in by its share
	# of the speed (use_gait), each at its own stride's phase.
	# Off the mark, the stride it changes gait in plays in place of its own (use_gait).
	var start_w := start_weight()
	var cyc_body := [Vector3.ZERO, Vector3.ZERO]   # the body's (slide, turn) from the cycles
	if changing():
		_add_cycles(_start_gait["handoff"], _start_gait["handoff"]["curves"], _blend * (1.0 - start_w), -_handoff_at, cyc_body)
	else:
		_add_cycles(gait, _gait_curves, _blend * (1.0 - start_w), _main_offset, cyc_body)
	if start_w > 0.0:
		_add_cycles(_start_gait["gait"], _start_gait["curves"], _blend * start_w, _start_offset, cyc_body)
	# Offsets held while moving: a claw carried clear of the ground, nacelles tilted.
	var hold: Dictionary = gait.get("hold", {})
	for name in hold.keys():
		if joints.has(name):
			var h: Array = hold[name]
			_gait_rot[name] = _gait_rot.get(name, Vector3.ZERO) + Vector3(float(h[0]), float(h[1]), float(h[2])) * _blend
	# The body: a bob over the cycle, a held attitude, the rock on pulling away and
	# stopping, and (below) the bank into a turn.
	var bh: Array = gait.get("body_hold", [])
	if bh.size() >= 6:
		cyc_body[0] += Vector3(float(bh[0]), float(bh[1]), float(bh[2])) * _blend
		cyc_body[1] += Vector3(float(bh[4]), float(bh[3]), float(bh[5])) * _blend
	var rock := float(gait.get("rock", 0.0))
	if rock != 0.0:
		cyc_body[1] += Vector3(rock * clampf(_accel / ROCK_ACCEL, -1.0, 1.0), 0.0, 0.0)   # pulling away rocks the nose up
	# Taking off and landing, the stride's pose of the whole machine takes the gait's place
	# (TAKEOFF_FADE), its light too.
	var glow := float(gait.get("glow", {}).get("k", 1.0)) * _blend
	if _off >= 0.0:
		var at := _off / float(_takeoff["length"])
		glow = _cross_stride(_takeoff, _off_w * (1.0 - smoothstep(TAKEOFF_FADE, 1.0, at)), at, cyc_body, glow)
	if not _landing.is_empty():
		glow = _cross_stride(_landing, smoothstep(0.0, LANDING_FADE, _landed), _landed, cyc_body, glow)
	# Wheels spin by their radius, forward a negative pitch, and never unwind.
	var wheels: Dictionary = gait.get("wheels", {})
	for name in wheels.keys():
		if joints.has(name):
			var r := maxf(0.1, float(wheels[name]))
			_gait_rot[name] = _gait_rot.get(name, Vector3.ZERO) + Vector3(-fposmod(rad_to_deg(_dist / r), 360.0), 0.0, 0.0)
	# Steering knuckles turn with the turn, each about its own axis (a knuckle yaws; the Buzzard's
	# nacelles pitch, vectoring through a turn: Ryan, 7 October, the eighteenth notes), as far
	# as their servo has followed it (drive); casters point along the travel.
	var steer: Dictionary = gait.get("steer", {})
	for name in steer.keys():
		if joints.has(name):
			var by := Vector3.ZERO
			by[maxi(0, ["pitch", "yaw", "roll"].find(str(meta.get(name, {}).get("axis", "yaw"))))] = float(_steer.get(name, 0.0)) * _blend
			_gait_rot[name] = _gait_rot.get(name, Vector3.ZERO) + by
	var casters: Dictionary = gait.get("aim", {})
	for name in casters.keys():
		if joints.has(name):
			_gait_rot[name] = _gait_rot.get(name, Vector3.ZERO) + Vector3(0.0, rad_to_deg(aim) * float(casters[name]) * _blend, 0.0)
	# Stepping round on the spot by its turn option (use_gait), its own held offsets with it, coming in and
	# going eased at both ends (TURN_BLEND_OUT).
	if _turn_blend > 0.0:
		var tg: Dictionary = _turn_gait["gait"]
		var tw := smoothstep(0.0, 1.0, _turn_blend)
		_add_cycles(tg, _turn_gait["curves"], tw, 0.0, cyc_body)
		var th: Dictionary = tg.get("hold", {})
		for name in th.keys():
			if joints.has(name):
				_gait_rot[name] = _gait_rot.get(name, Vector3.ZERO) + Vector3(float(th[name][0]), float(th[name][1]), float(th[name][2])) * tw
	# Its pivot stance, eased in and out: on the joints it holds its pose takes the gait's place, as a crossing stride's
	# does (_cross_stride), so a limb it lets go comes down on one path into its walk. Added to the gait's turn instead,
	# the Ammit's hand, let go as it set off, was thrown back 18 units in a quarter of a second by a gait that came in
	# in that time, then swung forward again to land.
	# A limb it holds off the floor by the share that limb has of it still (_pivot_shares).
	if _stance_in():
		var held := smoothstep(0.0, 1.0, _pivot_up)
		var of := _pivot_of()
		for name in _pivot_hold.keys():
			if joints.has(name):
				_gait_rot[name] = (_gait_rot.get(name, Vector3.ZERO) as Vector3).lerp(Vector3(float(_pivot_hold[name][0]), float(_pivot_hold[name][1]), float(_pivot_hold[name][2])), float(_pivot_share.get(of[name], 0.0)) if of.has(name) else held)
	var body_rot: Vector3 = cyc_body[1]
	var body_slide: Vector3 = cyc_body[0]
	if _pivot_up > 0.0 and _pivot_body.size() == 6:
		var up := smoothstep(0.0, 1.0, _pivot_up)
		body_slide += Vector3(float(_pivot_body[0]), float(_pivot_body[1]), float(_pivot_body[2])) * up
		body_rot += Vector3(float(_pivot_body[4]), float(_pivot_body[3]), float(_pivot_body[5])) * up
	body_rot.z += _bank + _tilt.y
	body_rot.x += _tilt.x
	body_slide.x += _drift
	_body_move_rot = body_rot
	_body_move_slide = body_slide
	# Treads scroll with the distance; boosters brighten with the move.
	var treads: Dictionary = gait.get("treads", {})
	if not _tread_mats.is_empty():
		var scroll := float(treads.get("scroll", 1.0)) * _dist / 14.0   # one tile (TILE_WORLD) per fourteen model units
		for row in _tread_mats:
			var m: StandardMaterial3D = row[0]
			m.uv1_offset = (row[1] as Vector3) + Vector3(fposmod(scroll, 1.0), 0.0, 0.0)
	if not _move_glow.is_empty():
		for row in _move_glow:
			_light_to(row[0], float(row[1]), 1.0 + glow)


## A stride's pose at `at` of its length (a takeoff, a landing) taking `weight` of the gait's
## place: every joint the gait or the stride moves, the body (`body_out`, [slide, turn]) and the
## light, the gait's `glow` (an offset over the glowing parts' rest) returned as it now stands.
func _cross_stride(s: Dictionary, weight: float, at: float, body_out: Array, glow: float) -> float:
	if weight <= 0.0:
		return glow
	var curves: Dictionary = s["curves"]
	var rot := {}
	var slide := {}
	for name in curves.keys():
		if name == BODY or not joints.has(name):
			continue
		var v := curve_at(curves[name], at)
		rot[name] = Vector3(float(v[0]), float(v[1]), float(v[2])) if v.size() >= 3 else Vector3.ZERO
		if v.size() >= 6:
			slide[name] = Vector3(float(v[3]), float(v[4]), float(v[5]))
	for name in rot.keys():
		if not _gait_rot.has(name):
			_gait_rot[name] = Vector3.ZERO
	for name in _gait_rot.keys():
		_gait_rot[name] = (_gait_rot[name] as Vector3).lerp(rot.get(name, Vector3.ZERO), weight)
	for name in slide.keys():
		if not _gait_slide.has(name):
			_gait_slide[name] = Vector3.ZERO
	for name in _gait_slide.keys():
		_gait_slide[name] = (_gait_slide[name] as Vector3).lerp(slide.get(name, Vector3.ZERO), weight)
	var bv := curve_at(curves[BODY], at) if curves.has(BODY) else []
	var want := [Vector3(float(bv[0]), float(bv[1]), float(bv[2])), Vector3(float(bv[4]), float(bv[3]), float(bv[5]))] if bv.size() >= 6 else [Vector3.ZERO, Vector3.ZERO]   # authored (yaw, pitch, roll)
	body_out[0] = (body_out[0] as Vector3).lerp(want[0], weight)
	body_out[1] = (body_out[1] as Vector3).lerp(want[1], weight)
	var light := float(curve_at(s["glow"], at)[0]) if s.has("glow") else 0.0
	return lerpf(glow, light, weight)


## A lit part's light as the screen shows it, given as a multiple of its light at rest (or
## the rest light itself). The phone's renderer (the Compatibility renderer, the desk's too)
## multiplies a lit tile as stored and clips each channel, so a flare past a few times the rest
## light went white; there the light is eased by LIGHT_EASE first, as the Vulkan renderer
## decoded a colour before it brightened it, so a flare builds in its own colour and nears
## white only at the very top (Ryan, 30 October: "a lot of these are supposed to be looking
## 'hot' instead of 'bright' and white doesn't really sell that"). The other renderers decode
## the tile themselves, so the multiple passes through.
static func light(m: float) -> float:
	if _eases_light < 0:
		_eases_light = 1 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0
	return pow(maxf(0.0, m), LIGHT_EASE) if _eases_light == 1 else maxf(0.0, m)


## Set a lit material's light: `base`, its light at rest, times `multiple` over that rest,
## eased (light()), and its halos with it, whose presence climbs with the multiple until it
## stands HALO_FULL rests over (_setup_halos).
func _light_to(m: StandardMaterial3D, base: float, multiple: float) -> void:
	multiple = maxf(multiple, float(_standing.get(m, 1.0)))
	var e := base * light(multiple)
	m.emission_energy_multiplier = e
	for mi in _beams.get(m, []):
		(mi as Node3D).visible = multiple > BEAM_SHOWS   # a part made of light is there only while it is lit
	for h in _halos.get(m, []):
		(h as ShaderMaterial).set_shader_parameter("light", e)
		(h as ShaderMaterial).set_shader_parameter("presence", clampf((multiple - 1.0) / HALO_FULL, 0.0, 1.0))


## The parts made of light a sidecar names (`beams`; Ryan, 16 November, of the Macaque: "beam
## blades mounted on its forearms, that can turn on and off", "a shield made of light"): each lit
## material of every mesh a beam labels and the meshes it lights, every one hidden, since a part made
## of light is unseen at its light at rest; _light_to shows it while a glow lights it over that
## (BEAM_SHOWS) and hides it as the glow lets it go. Its halo is its child and goes with it.
## MechView3D.hide_beams hides them as a model loads, before it is measured; this is the rig's own.
func _setup_beams(side: Dictionary) -> void:
	_beams.clear()
	_beam_lit.clear()
	var named = side.get("beams", [])
	if not (named is Array) or model == null:
		return
	for part in named:
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			if mi.has_meta("halo") or not labelled(str(mi.name), str(part)):
				continue
			(mi as Node3D).visible = false
			for i in range((mi as MeshInstance3D).get_surface_override_material_count()):
				var sm := (mi as MeshInstance3D).get_surface_override_material(i)
				if sm is StandardMaterial3D and (sm as StandardMaterial3D).emission_enabled:
					if not _beams.has(sm):
						_beams[sm] = []
					(_beams[sm] as Array).append(mi)


## Whether a part made of light shows now (a beam: _setup_beams): any mesh it labels drawn.
func beam_shown(part: String) -> bool:
	for m in _beams.keys():
		for mi in _beams[m]:
			if labelled(str((mi as Node).name), part) and (mi as Node3D).visible:
				return true
	return false


## The glows a sidecar holds always (`standing`: a lit part and how many rests over its own),
## an act's flare rising past them and settling back to them, their halos lit with them (Ryan,
## 31 October: the Stingray's fans "always on with heat glow"; the Arsenal's back vents "a creepy
## glowing exhaust").
func _setup_standing(side: Dictionary) -> void:
	_standing.clear()
	var st = side.get("standing", {})
	if not (st is Dictionary):
		return
	for part in st.keys():
		for m in _lit_materials(str(part)):
			var rest := _rest_of(m)
			_standing[m] = 1.0 + float(st[part])
			_light_to(m, rest, 1.0)


## A hot part hung after setup (a burn weapon's fire over its class: MechView3D.wear_burns) wears
## the halo as the sidecar's hot parts do.
func wear_hot(node: Node) -> void:
	if _halo_grow > 0.0:
		_halo_under(node, _halo_grow, HALO_REACH, {})


## Flare the lit parts under a node as a weapon fires (Ryan, 31 October: a burn weapon's fire
## "flaring as it fires"): up to FLASH_PEAK rests over their own, held, then easing back.
func flash_under(node: Node) -> void:
	var mats: Array = []
	_lit_under(node, mats)
	if mats.is_empty():
		return
	var base: Array = []
	for m in mats:
		base.append(_rest_of(m))
	_flashes.append({"mats": mats, "base": base, "t": 0.0})


## A flash's light over its rest at `t` seconds in, `peak` rests over at its top.
static func flash_k(t: float, peak: float = FLASH_PEAK) -> float:
	if t < FLASH_UP:
		return peak * t / FLASH_UP
	t -= FLASH_UP
	if t < FLASH_HOLD:
		return peak
	var u := clampf(1.0 - (t - FLASH_HOLD) / FLASH_DOWN, 0.0, 1.0)
	return peak * u * u


## Flare a lit part (a lowforge label, _lit_materials) as flash_under flares a node's, `peak` rests
## over its own at the top. False where the part has no light to raise.
func flash_part(part: String, peak: float = FLASH_PEAK) -> bool:
	var mats := _lit_materials(part)
	if mats.is_empty():
		return false
	var base: Array = []
	for m in mats:
		base.append(_rest_of(m))
	_flashes.append({"mats": mats, "base": base, "t": 0.0, "peak": peak})
	return true


## A status this machine lays leaving it (Ryan, 2 December, of the Echidna: "is there a way to
## actually incorporate the spines into when it applies Sonic Needle"): the next of the parts the
## sidecar names it leaving from (`emitters`), in turn, flares as it leaves, and its name comes back,
## for the caller to fly the status from it (MechView3D.emit); "" where the model names none, or the
## machine is lost.
func emit(sid: String) -> String:
	var parts = emitters.get(sid, [])
	if dead or not (parts is Array) or (parts as Array).is_empty():
		return ""
	var n := int(_emitted.get(sid, 0))
	_emitted[sid] = n + 1
	var part := str(parts[n % (parts as Array).size()])
	flash_part(part, EMIT_PEAK)
	return part


## Every part a status leaves from flaring at once (the Echidna's whole bristle as its needles' bolt
## fires): their names, empty where the model names none or the machine is lost.
func emit_all(sid: String) -> Array:
	var parts = emitters.get(sid, [])
	if dead or not (parts is Array):
		return []
	var out: Array = []
	for p in parts:
		flash_part(str(p), EMIT_PEAK)
		out.append(str(p))
	return out


## A lit material's light at rest, kept on the material the first time it is asked, so a standing
## glow that raises its light is never taken for its rest.
static func _rest_of(m: StandardMaterial3D) -> float:
	if not m.has_meta("rest_light"):
		m.set_meta("rest_light", m.emission_energy_multiplier)
	return float(m.get_meta("rest_light"))


## The halos (Ryan, 30 October, of a real bloom for lit parts: "Sure, let's try it"; the next
## day, on every machine's hot parts: "all glowing boosters and vents"). The lit parts a sidecar
## names (`halo`) wear round each lit surface a soft copy of the part grown out along its
## smoothed normals (halo.gdshader), in the part's colour held to its hue, added over what it
## lies on and faded in as the part's light climbs over its rest, so a flare spills past the
## part's edge and the machine's outline; Godot's own glow, on the phone's renderer, cannot tell
## a lit part from white paint and stops at the outline. It stands out a share of the machine's
## size (HALO_SPREAD), so it keeps its share of every machine however each is framed; a part
## named with a scale ([part, 2.0]) wears one that much larger and stronger, for a part only its
## spill shows (Ryan, 31 October, of the Puffin's repulsors: "too subtle"). RIFTGATE_HALO=off
## strips them to compare, =all puts them on every lit part of every model.
func _setup_halos(side: Dictionary) -> void:
	_halos.clear()
	var env := OS.get_environment("RIFTGATE_HALO")
	var named = side.get("glow_parts", []) if env == "all" else side.get("halo", [])
	_halo_grow = 0.0 if env == "off" else HALO_SPREAD * _model_size()
	if env == "off" or not (named is Array) or (named as Array).is_empty():
		return
	var grow := _halo_grow
	var done := {}
	for entry in named:
		if halo_skip.has(str(entry[0]) if entry is Array else str(entry)):
			continue   # a part that burns as a plume instead (MechView3D._setup_plumes)
		# A part, or [part, scale] for one larger, or [part, scale, ahead] for one drawn its own
		# distance toward the eye: nought for a part standing proud of a thin plate, whose halo the
		# usual three carried through the plate when it faced away (the Puffin's repulsors under
		# their plates, a violet wash over the blue).
		var p := str(entry[0]) if entry is Array else str(entry)
		var scale := float(entry[1]) if entry is Array and (entry as Array).size() > 1 else 1.0
		var ahead := float(entry[2]) if entry is Array and (entry as Array).size() > 2 else HALO_AHEAD
		var tag := parse_tag(p)
		if tag.size() == 2:
			var root: Node = joints.get(tag[1], null) if tag[0] == "joint" else hardpoints.get(tag[1], null)
			if root != null:
				_halo_under(root, grow * scale, minf(1.0, HALO_REACH * scale), done, ahead)
		else:
			_halo_named(model, p, grow * scale, minf(1.0, HALO_REACH * scale), done, ahead)


## The longest side of the model's bounds at rest, in its own units.
func _model_size() -> float:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.has_meta("halo") or m.has_meta("is_trace"):
			continue
		var to_model := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != model:
			if n is Node3D:
				to_model = (n as Node3D).transform * to_model
			n = n.get_parent()
		var b := to_model * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return maxf(box.size.x, maxf(box.size.y, box.size.z))


func _halo_named(node: Node, part: String, grow: float, reach: float, done: Dictionary, ahead := HALO_AHEAD) -> void:
	if node is MeshInstance3D and labelled(node.name, part):
		_halo_under(node, grow, reach, done, ahead)
	else:
		for c in node.get_children():
			_halo_named(c, part, grow, reach, done, ahead)


func _halo_under(node: Node, grow: float, reach: float, done: Dictionary, ahead := HALO_AHEAD) -> void:
	if node.has_meta("halo"):
		return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = node
		for i in range(mi.get_surface_override_material_count()):
			var sm := mi.get_surface_override_material(i)
			var key := "%d:%d" % [mi.get_instance_id(), i]
			if done.has(key) or not (sm is StandardMaterial3D and (sm as StandardMaterial3D).emission_enabled):
				continue
			done[key] = true
			var lit: StandardMaterial3D = sm
			var hm := ShaderMaterial.new()
			hm.shader = HALO_SHADER
			hm.set_shader_parameter("tile", lit.emission_texture if lit.emission_texture != null else lit.albedo_texture)
			hm.set_shader_parameter("light", lit.emission_energy_multiplier)
			hm.set_shader_parameter("grow", grow)
			hm.set_shader_parameter("reach", reach)
			hm.set_shader_parameter("ahead", ahead)
			var h := MeshInstance3D.new()
			h.name = "halo"
			h.mesh = _halo_mesh(mi.mesh, i)
			h.material_override = hm
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.layers = mi.layers
			h.set_meta("halo", true)   # no trace, no hull, no second halo
			mi.add_child(h)
			if not _halos.has(lit):
				_halos[lit] = []
			(_halos[lit] as Array).append(hm)
	for c in node.get_children():
		_halo_under(c, grow, reach, done, ahead)


## A surface's halo shell: its own triangles and UVs, each corner's normal the sum of the faces
## meeting there, so the shell grows out closed round a flat-shaded part; where the surface ends,
## at an edge one triangle alone uses, the corner leans outward in the surface's own plane too, so
## a flat disc's shell spreads round its rim rather than floating off its face (Ryan, 31 October,
## of the Puffin's repulsor discs: "extended way far out"). Built once a mesh.
static func _halo_mesh(mesh: Mesh, surface: int) -> ArrayMesh:
	var key := "%d:%d" % [mesh.get_instance_id(), surface]
	if _halo_meshes.has(key):
		return _halo_meshes[key]
	var arrays := mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var sums := {}
	for i in range(verts.size()):
		var at := Vector3i((verts[i] * 64.0).round())
		sums[at] = (sums.get(at, Vector3.ZERO) as Vector3) + normals[i]
	var edges := {}   # "a|b" -> [uses, outward in the face's plane, a, b]
	var corners := index.size() if index.size() > 0 else verts.size()
	for f in range(0, corners - 2, 3):
		var tri: Array[Vector3] = []
		for c in range(3):
			tri.append(verts[index[f + c]] if index.size() > 0 else verts[f + c])
		var fn := (tri[1] - tri[0]).cross(tri[2] - tri[0])
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		for e in range(3):
			var p: Vector3 = tri[e]
			var q: Vector3 = tri[(e + 1) % 3]
			var a := Vector3i((p * 64.0).round())
			var b := Vector3i((q * 64.0).round())
			var ek := "%s|%s" % [a, b] if str(a) < str(b) else "%s|%s" % [b, a]
			if edges.has(ek):
				edges[ek][0] = int(edges[ek][0]) + 1
				continue
			var out := (q - p).cross(fn).normalized()
			if out.dot(tri[(e + 2) % 3] - p) > 0.0:
				out = -out
			edges[ek] = [1, out, a, b]
	var rims := {}
	for ek in edges.keys():
		var e: Array = edges[ek]
		if int(e[0]) == 1:
			for at in [e[2], e[3]]:
				rims[at] = (rims.get(at, Vector3.ZERO) as Vector3) + (e[1] as Vector3)
	var smooth := PackedVector3Array()
	smooth.resize(verts.size())
	for i in range(verts.size()):
		var at := Vector3i((verts[i] * 64.0).round())
		var n: Vector3 = sums[at]
		n = n.normalized() if n.length() > 0.0001 else normals[i]
		var rim: Vector3 = rims.get(at, Vector3.ZERO)
		smooth[i] = (n + rim.normalized()).normalized() if rim.length() > 0.0001 else n
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = smooth
	out[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
	out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_halo_meshes[key] = am
	return am


## The tread materials, by the meshes' names: scrolling their first UV runs the tread.
func _tread_named(node: Node, part: String) -> void:
	if node is MeshInstance3D and labelled(node.name, part):
		var mi: MeshInstance3D = node
		for i in range(mi.get_surface_override_material_count()):
			var sm := mi.get_surface_override_material(i)
			if sm is StandardMaterial3D:
				_tread_mats.append([sm, (sm as StandardMaterial3D).uv1_offset])
	for c in node.get_children():
		_tread_named(c, part)


static func _strike_envelope(st: Dictionary) -> float:
	var t := float(st["t"])
	var up := float(st["up"])
	var down := float(st["down"])
	if t <= 0.0:
		return 0.0
	if t < up:
		var f := t / up
		return 1.0 - (1.0 - f) * (1.0 - f)   # out: fast away
	var g := clampf((t - up) / down, 0.0, 1.0)
	return 1.0 - g * g * (3.0 - 2.0 * g)   # in-out: settling back


## A blow. Melee: the joints that swing (the shoulders, by the sidecar or by name) throw the
## arms forward. Ranged: every joint that carries a weapon socket kicks about its own axis,
## a recoil, toward whichever side its limits allow (a mount held to one side kicks to it).
## `only` names the joints of the weapon that fired, and only they kick (Ryan, 31 October: "It
## would obviously be really cool if the actual weapon from the die fired"), a joint named that
## carries no socket included (a fixed gun's business end on a wrist: the Badger's fragmenter);
## `recoil`, given,
## kicks the whole machine back along a gun's line, for a gun on a mount on the body. `lead`
## holds the blow that many seconds, while the machine turns onto its target (aim). Does nothing
## on an untagged model.
func strike(ranged: bool, only: Array = [], recoil := Vector3.ZERO, lead := 0.0) -> void:
	if recoil != Vector3.ZERO:
		_strikes.append({"joint": BODY, "vec": Vector3.ZERO, "slide": recoil, "up": 0.05, "down": 0.22, "t": -lead})
	if joints.is_empty():
		_pose()
		return
	var armed := {}
	for n in hardpoints.keys():
		var owner := joint_of(hardpoints[n])
		if not owner.is_empty():
			armed[owner] = true
	var named := not only.is_empty() or recoil != Vector3.ZERO
	for name in joints.keys():
		if named and not only.has(name):
			continue
		var m: Dictionary = meta.get(name, {})
		var axis := str(m.get("axis", axis_for(name)))
		var swing_deg: float
		if ranged:
			if not armed.has(name) and not only.has(name):
				continue
			var line: Array = m.get("slide", [])
			if line.size() == 3:
				# A gun that only runs in and out of its port (the Polar Bear's, Ryan, 29 October:
				# "they should only move along their axis of firing") kicks back along its line.
				_strikes.append({"joint": name, "vec": Vector3.ZERO, "slide": -Vector3(float(line[0]), float(line[1]), float(line[2])) * RECOIL_SLIDE, "up": 0.05, "down": 0.2, "t": -lead})
				continue
			swing_deg = 5.0
		elif bool(m.get("swing", false)):
			swing_deg = -29.0
		elif named:
			swing_deg = -15.0   # a melee piece on a joint that is not an arm's: a jab, not a swing
		else:
			continue
		var lim: Dictionary = m.get("limits", {})
		if lim.has(axis) and lim[axis] is Array and (lim[axis] as Array).size() == 2:
			var lo := float(lim[axis][0])
			var hi := float(lim[axis][1])
			if swing_deg > 0.0 and hi <= 0.0 and lo < 0.0:
				swing_deg = -swing_deg
			elif swing_deg < 0.0 and lo >= 0.0 and hi > 0.0:
				swing_deg = -swing_deg
		var vec := Vector3.ZERO
		vec[["pitch", "yaw", "roll"].find(axis)] = swing_deg
		_strikes.append({"joint": name, "vec": vec, "up": 0.05 if ranged else 0.10, "down": 0.2 if ranged else 0.28, "t": -lead})
	_pose()


## A muzzle flare on its look's beat (MuzzleFlare), from `lead` seconds on.
func fire_flare(node: MeshInstance3D, look: String, lead := 0.0) -> void:
	var mat := node.material_override as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("spin", _rng.randf_range(0.0, TAU))
	_flares.append({"node": node, "mat": mat, "look": look, "t": -lead})


## Turn onto a target before firing (Ryan, 31 October: "If there's a cheap way of aiming (torso
## twist, hover pivot, gimbal) then yeah lets do that"): a joint turning about its up axis (a
## waist, a turret, a head with guns) or the whole machine (BODY, a hover's or a flyer's pivot)
## turns `deg` to its left over AIM_UP, holds `hold` seconds and turns back over AIM_DOWN. A
## joint's limits still clamp it.
func aim(joint: String, deg: float, hold: float) -> void:
	if joint != BODY and not joints.has(joint):
		return
	_aim = {"joint": joint, "deg": deg, "hold": maxf(0.0, hold), "t": 0.0}


## Keep a joint on a bearing, `deg` to the machine's left as aim takes it, for as long as it is asked,
## over what its acts would do with its yaw and with the body's own turn taken off it, so it holds its
## line on the field while the body turns under it: a Frame's guns on the staging ground's range,
## swept in a check or laid on a target (StagingWorks). It comes on, follows a moving bearing and lets
## go (release_aim) over HOLD_EASE; its limits still clamp it.
func hold_aim(joint: String, deg: float) -> void:
	if not joints.has(joint) or dead:
		return
	var h: Dictionary = _held_aim.get(joint, {"cur": deg, "k": 0.0})
	h["deg"] = deg
	h["on"] = true
	_held_aim[joint] = h


func release_aim(joint: String) -> void:
	if _held_aim.has(joint):
		_held_aim[joint]["on"] = false


## Whether a joint is held on a bearing now (hold_aim).
func aim_held(joint: String) -> bool:
	return _held_aim.has(joint) and bool(_held_aim[joint].get("on", false))


## The body's own turn from its rest now, degrees to its left: its act's, its gait's, its form's and a
## turn onto a target (aim on BODY). A held aim takes it off its joint (hold_aim).
func body_yaw() -> float:
	var y := _body_act_rot.y + _body_move_rot.y + _form_body_rot.y
	if not _aim.is_empty() and _aim["joint"] == BODY:
		y += float(_aim["deg"]) * aim_envelope()
	return y


func aim_envelope() -> float:
	if _aim.is_empty():
		return 0.0
	var t := float(_aim["t"])
	var hold := float(_aim["hold"])
	if t < AIM_UP:
		var f := t / AIM_UP
		return 1.0 - (1.0 - f) * (1.0 - f)
	if t < AIM_UP + hold:
		return 1.0
	var g := clampf((t - AIM_UP - hold) / AIM_DOWN, 0.0, 1.0)
	return 1.0 - g * g * (3.0 - 2.0 * g)


## The joint a machine turns to aim the gun on `node` (a pin): the nearest above it that turns
## about its up axis and is no spinner or steering knuckle; "" when there is none (a gun on the
## body, a quad's legs).
func aim_joint_over(node: Node) -> String:
	var steer: Dictionary = gait.get("steer", {})
	var p := node.get_parent()
	while p != null and p != model:
		var tag := parse_tag(p.name)
		if tag.size() == 2 and tag[0] == "joint":
			var name := str(tag[1])
			if joints.has(name) and str(meta.get(name, {}).get("axis", "")) == "yaw" and not spinners.has(name) and not steer.has(name):
				return name
		p = p.get_parent()
	return ""


## The joint a node hangs under, by name, or "" when it is on the body.
func joint_of(node: Node) -> String:
	var p := node.get_parent()
	while p != null and p != model:
		var tag := parse_tag(p.name)
		if tag.size() == 2 and tag[0] == "joint":
			return str(tag[1])
		p = p.get_parent()
	return ""


## The lit surfaces a glow track drives: every emissive override material on the meshes
## whose name begins with `part` (a lowforge label), or under the joint or socket named
## (`joint_turret`, `hp_3`). Per instance: MechView3D.toon duplicates every material.
func _lit_materials(part: String) -> Array:
	if _glow_cache.has(part):
		return _glow_cache[part]
	var out: Array = []
	var tag := parse_tag(part)
	if tag.size() == 2:
		var root: Node = joints.get(tag[1], null) if tag[0] == "joint" else hardpoints.get(tag[1], null)
		if root != null:
			_lit_under(root, out)
	else:
		_lit_named(model, part, out)
	_glow_cache[part] = out
	return out


## Whether a node carries a lowforge label: the label itself, or the label with the
## importer's numbering ("tread_001"), never another label that merely starts the same
## ("tread_deck").
static func labelled(node_name: String, part: String) -> bool:
	if node_name == part:
		return true
	if not node_name.begins_with(part):
		return false
	var rest := node_name.substr(part.length())
	return rest.begins_with("_") and rest.substr(1).is_valid_int() or (rest.begins_with(".") and rest.substr(1).is_valid_int())


func _lit_named(node: Node, part: String, out: Array) -> void:
	if node is MeshInstance3D and labelled(node.name, part):
		_lit_under(node, out)
	else:
		for c in node.get_children():
			_lit_named(c, part, out)


func _lit_under(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		for i in range(mi.get_surface_override_material_count()):
			var sm := mi.get_surface_override_material(i)
			if sm is StandardMaterial3D and (sm as StandardMaterial3D).emission_enabled and not out.has(sm):
				out.append(sm)
	for c in node.get_children():
		_lit_under(c, out)
