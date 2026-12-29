class_name StagingGround
extends SubViewport

## The staging ground behind the campaign's menu (Ryan, 12 December: "a 3D scene in the
## background, with Frames moving around or being guided by workers around a complex or mustering
## ground or staging area or something, between buildings and such. A real-life scene of the
## between-battles workings of CARE"; 13 December: "We should have a few different outdoor scenes,
## varying in setting, time of day, and general business", and of what goes on in one: "this is
## supposed to \"downtime\" between operations, not pre-battle checks and whatnot. So maintenance
## checks, repairs, adjustments, weapons checks, maybe some test flights"). A scene is four parts:
## its setting (a StagingSet: the yard inside the capital's wall, the rail head, the range under
## the wall, the air station: each a permanent installation inside its city, the city built up to
## its edge and the wall in sight, and what stands and drives in it of the Frames' own future:
## Ryan, 15 December, "These aren't forward deployment bases, these are permanent, built-up
## military installations built for rapid defense to the wall and gate"),
## its hour (dawn, day, dusk or night: the sky, the sun or the moon, what is lit), its
## bustle (busy or at a rush: how many of the crew are out on foot and what drives about) and its
## view (from a person's height among the Frames, from a mast, from a roof, or from the air).
##
## The run's own Frames stand in it stood down, playing none of their own acts, each on a site of
## its own with the crew's work about it built to it (StagingWorks), and at the sizes they are
## told at, the classes further apart than the map has room to draw them (YardKit.YARD_BULK_M: "Scale
## between frame sizes can be more exaggerated than in the actual game. Scale only upward"). A
## Frame moves only to leave the scene or to come back into it ("They don't need to move much at
## all, actually, unless they're going to taxi to exit the scene or enter it"): now and then one
## comes up, its way is closed and cleared, a marshal waves it off its site, it taxis into the
## setting's great bay, and later it comes out again, is halted on its site, turns to face the
## way it stood and stands down; whatever drives or walks keeps off its way until it has passed.
## The Frame on the first site, the largest, never leaves: every view of a setting is taken of
## it. A hovercraft taxis so on its cushion and settles where it stands down. A flyer hovers and
## has no gear to stand on: it rests on a cradle trailer built to it, and the one on the
## setting's pad lifts off for a test flight, passes over, and comes back down onto its trailer.
##
## It carries nothing the game reads: what it shows of the run is which Frames it holds, what they
## wear and which are in the shop. There is no loop to it: it is played, seeded by the run, for as
## long as it is looked at. Built by code (YardKit) and stepped by `tick`, so a tool can step it at
## a clip's pace. RIFTGATE_YARD_DEBUG=1 sends a Frame out or brings one in the moment the last has
## stood down and keeps the pad's flyer flying, to judge it running; RIFTGATE_YARD_SCENE names a
## scene's parts, any of them in any order ("rail,night,busy,foot"), to see each.

const SETTINGS := ["yard", "rail", "range", "airfield"]
const HOURS := ["dawn", "day", "dusk", "night"]
const BUSTLES := ["busy", "rush"]
const VIEWS := ["foot", "mast", "roof", "air"]

const STRUCTURE_M := 0.28    # metres a unit of the Arsenal's wall's model at a building's size
const WALL_STEP := 17.36     # a length of an installation's wall along its line (`rampart`),
const WALL_TOP := 20.7       # its pylons' tops over the ground,
const GATE_HALF := 29.0      # and half its gatehouse's width
const LEAD := 9.0            # a Frame cuts across a corner of its way from this far short of it to this far past it (`wide`),
const TURN := 6.0            # and one of the way of what runs past the place (`traffic`) is rounded off within this
const ROAD_CLEAR := 16.0     # metres what runs on a road keeps behind the tail of what went before it on its lane, its own length within it
const MAX_FRAMES := 5        # the Frames a place shows at the most
const SITE := Vector2(22.0, 28.0)   # the room a site keeps for its Frame: across it and along it, the largest chassis and a walk round it
const SPOT_PAST := 11.5      # a marshal stands this far past the line a Frame leaves its site onto, off to the side it turns from
const NOSE := 4.0            # something on wheels keeps the ground it covers over this much more of its way clear of anything else on wheels,
const BESIDE := 0.6          # and this either side of its body there;
const SPARE := 0.15          # past one that waits on it in turn, no more than this
const PIVOT := 4.0           # per second: how briskly it turns at a corner
const BRAKE := 7.0           # it waits for one of the crew crossing this near in front of it,
const LANE := 1.0            # within this of its sides,
const STEP := 1.2            # and one of the crew waits to step this far on
const STEP_CLEAR := 1.2      # where that is within this of something on wheels crossing its way, or of what that tows
const FAR_WHEELS := 13.0     # two things on wheels this far apart, or
const FAR_CREW := 12.0       # one of them and one of the crew, are nowhere near each other
const CROSSING := 0.7        # a way crosses a closed one where their headings' dot is under this either way: along it, it keeps off all of it
const ALONGSIDE := 0.9       # one of the crew and something on wheels go along together, or meet, where their headings' dot is over this either way: the one on foot goes round it
const PERSON := 0.4          # metres one of the crew keeps clear from its middle: its body, and a hand's breadth round it
const DRIVEN := 2.4          # and this far off the middle of where anything drives, where it has somewhere to stand to choose
const SHOULDER := 0.7        # two of the crew pass this far apart, middle to middle,
const LOOK := 1.5            # each looking this many seconds on for whoever and whatever is before it
const ROOM := 0.7            # and one who sets off round a Frame, its kit or what else stands in the way (`way_past`) walks this far off it
const TURNS := {             # radians it turns aside to go round them, by the side it is going round on (Tech.side): that side's before the other's, the least first
	0: [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7],
	1: [0.0, 0.25, 0.5, 0.8, 1.2, 1.7, -0.25, -0.5, -0.8, -1.2, -1.7],
	-1: [0.0, -0.25, -0.5, -0.8, -1.2, -1.7, 0.25, 0.5, 0.8, 1.2, 1.7],
}
const SHORT := 2.5           # one of the crew stops this far short of a closed way,
const PULLS_UP := 6.0        # and something on wheels this far
const AWAY := Vector2(35.0, 80.0)      # seconds a Frame gone into the great bay stays there
const BETWEEN := Vector2(40.0, 90.0)   # seconds from one Frame's standing down to the next one's being called
const GROUNDED := Vector2(30.0, 70.0)  # seconds the pad's flyer stands on its trailer between flights
const GONE := Vector2(9.0, 24.0)       # seconds it is out of sight between its lifting off, a pass and its coming down
const FLY_SPEED := 36.0      # metres a second it flies at
const FLY_OUT := 540.0       # how far off it comes into sight and goes out of it
const WAY_CLEAR := 3.0       # metres past a taxiing Frame's reach, either side of its way, that whatever drives or walks keeps out of
const CROSS_SPARE := 10.0    # metres of that way, past what one walking across it covers before the Frame comes, that whatever crosses it still waits for
const WAY_STEP := 2.5        # metres between the points a way is closed by
const HOLD_MOST := 90.0      # seconds a Frame come up holds for its way to clear, at the most
const TORCHES := 2           # the torches that throw light, of however many are struck (`flood`)
const FAR_M := 900.0         # how far the lens draws, where a setting has it draw no further (StagingSet.far): the stars and the far cloud stand out near the end of it
const WORK_LIGHT := Vector2(3.5, 4.5)   # the work light by the first site's Frame stands this far off its flank and this far ahead of its nose

## What a view asks: how near the lens draws, how far off the sun's shadows are still cast, and how
## far beyond what the lens looks at a flyer's pass would go over (metres, least and most).
const LENS := {
	"foot": {"near": 0.3, "shadows": 170.0, "over": Vector2(70.0, 170.0)},
	"mast": {"near": 0.5, "shadows": 240.0, "over": Vector2(10.0, 70.0)},
	"roof": {"near": 1.0, "shadows": 300.0, "over": Vector2(10.0, 70.0)},
	"air": {"near": 2.5, "shadows": 460.0, "over": Vector2(10.0, 70.0)},
}

## An hour's light: the sky from its top to its horizon and the ground under it, the sun (or the
## moon: its pitch down and its turn, a turn of 0 shining north), the light in the shade, the
## haze (a pale one over ground in the shade shows far past its share of the light, from the air
## most of all: it is judged drawn, never by its number), and how far what is lit is lit: the lamps, the share of a block's windows and their
## light, a shed's or a hall's inside, the sky's scars, the stars; how much of its own colour paint
## that no lamp is on still shows; and the colour of cloud along an open sky.
const LIGHT := {
	"dawn": {"top": "22345e", "horizon": "f4b690", "ground": "5c4e52", "sun": Vector2(-12.0, 40.0), "sun_colour": "ffc9a4", "sun_energy": 2.6,
		"ambient": "8a96c6", "ambient_energy": 1.05, "haze": "caa9ae", "haze_density": 0.0007,
		"lamps": 0.75, "windows": 0.16, "window_energy": 1.3, "indoors": 0.85, "scars": 0.8, "stars": 0.18, "paint": 0.8, "cloud": "f2b8a8"},
	"day": {"top": "2a5ba6", "horizon": "c2d8ec", "ground": "6a6c70", "sun": Vector2(-58.0, -24.0), "sun_colour": "fff3de", "sun_energy": 3.3,
		"ambient": "a6bade", "ambient_energy": 1.3, "haze": "c6d4e2", "haze_density": 0.0005,
		"lamps": 0.0, "windows": 0.05, "window_energy": 0.5, "indoors": 0.4, "scars": 0.45, "stars": 0.0, "paint": 1.0, "cloud": "f4f6fa"},
	"dusk": {"top": "14234a", "horizon": "f29a5c", "ground": "5a4a48", "sun": Vector2(-17.0, -38.0), "sun_colour": "ffc890", "sun_energy": 3.2,
		"ambient": "7888c4", "ambient_energy": 1.15, "haze": "a8869c", "haze_density": 0.0008,
		"lamps": 1.0, "windows": 0.3, "window_energy": 1.6, "indoors": 1.0, "scars": 0.9, "stars": 0.0, "paint": 1.0, "cloud": "e08260"},
	"night": {"top": "04060e", "horizon": "1a2540", "ground": "0a0c12", "sun": Vector2(-40.0, -150.0), "sun_colour": "8ea6e2", "sun_energy": 0.7,
		"ambient": "3c4c80", "ambient_energy": 0.8, "haze": "0b1020", "haze_density": 0.001,
		"lamps": 1.3, "windows": 0.46, "window_energy": 2.2, "indoors": 1.25, "scars": 1.2, "stars": 1.0, "paint": 0.3, "cloud": "18223a"},
}

## The minute of the day an hour's clock opens at, at the earliest, and the minutes past it a
## scene may open (`clock_text`).
const CLOCK := {"dawn": 5 * 60 + 30, "day": 12 * 60 + 40, "dusk": 19 * 60 + 5, "night": 1 * 60 + 15}
const CLOCK_SPREAD := 40

## What a bustle changes: how much of the crew and how many wheels a setting puts out (2 or 3:
## `hands` and `wheels`, read by the setting), and the share of the Frames out of the shop that
## are being worked on (`worked`). The least of them is as busy as the rail head at night from the
## water tower (Ryan, 14 December: "Rail roof busy night is by far the best. That's the minimum
## level of activity I want in all scenes"), and a rush is busier still. It changes nothing of
## how often a Frame moves ("Busy scenes can use more foot and vehicle traffic instead of more
## frame movement").
const PACE := {
	"busy": {"hands": 2, "wheels": 2, "worked": 1.0},
	"rush": {"hands": 3, "wheels": 3, "worked": 1.0},
}

var setting := "yard"
var hour := "dusk"
var bustle := "busy"
var view := "mast"
var debug := false           # RIFTGATE_YARD_DEBUG: no waiting between one move and the next

var db: ContentDB
var rng := RandomNumberGenerator.new()
var place: StagingSet = null

var _camera: Camera3D
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _fixed := false          # the lens put where a caller asked (look): it keeps still
var _look_room := 0.0        # metres the lens may carry its aim to either side with the first site's Frame still whole in the picture (StagingSet.look_room)
var _clock := 0.0
var _minute := 0             # the minute of the day the scene opened at (`clock_text`)
var _sites: Array = []       # each {"at", "yaw", "way": its way off the scene into the great bay, "kit": the flank its crew's kit stands on, "holder": its Frame's place in _frames or -1}
var _pad: Dictionary = {}    # the first pad: {"at", "yaw", "out": the bearing its flyer flies off on, "kit", "holder"}; empty where the setting has none
var _pads: Array = []        # every pad, in the order the setting gave them; a flyer to each, one of them in the air at a time
var _marshals: Array = []    # each {"tech", "home", "busy"}
var _feet: Array = []        # the ground that lamps, a crane's legs and the lens's work stand cover, which a marshal sent across the place walks round: a Rect2 each (`foot`)
var _frames: Array = []      # each {"actor", "site", "shop", "job", "works", "trailer": a flyer's, "rest": its lowest point over the ground}
var _techs: Array = []
var _stood := PackedVector3Array()   # where each of them stands as the frame begins
var _blinks: Array = []      # [a light's material, its period, its phase, its energy lit, its mesh]
var _scars: Array = []       # the sky's scars, each its materials and its round of coming and going (`_build_scars`)
var _wheels: Array = []      # what drives about: each {"node", "route", "leg", "wait", "speed", "stops", "tows", "hitch", "trail", "heading": the way it last drove, "prints": its footprint and each tow's (`_footprint`), "goes": driving now, not stood at a stop or held up}
var _traffic: Array = []     # what runs past the place out of everything's way (`traffic`): each {"nodes", "curve", "long", "speed", "gap", "behind": each node's metres behind the first, "both", "hides", "lane": the route's, for those that share it, "way", "run", "wait"}
var _porters: Array = []     # who go out along a route and back by it: each {"tech", "route", "wait", "out", "carries": a case on the way out, "job" and "toward": what it does at the route's end and what it looks at there, "idle": what it does back at its start, "stays" and "rests": seconds at the end and at the start, least and most}
var _torches: Array = []     # the torches' lights
var _near: Array = []        # the two of the crew by the lens, at a person's height,
var _runs: Array = []        # those who come and go between them and the first site's Frame,
var _near_kit: Node3D = null # and the cases a loader carries from a stack by them to another by the Frame
var _work_light: Node3D = null   # the work light on its stand by the first site's Frame
var _spots := 0              # the lamps built that throw a beam,
var _omnis := 0              # and the lights that throw none (`flood`)
var _errand: Dictionary = {} # the Frame taxiing out or in now: {"frame", "phase", "t", "marshal", "spot", "away"}
var _errand_wait := 0.0      # seconds until the next is called
var _called := -1            # the Frame last called away: the next is another, where another may go
var _flight: Dictionary = {} # the pads' flyer whose turn it is: {"frame", "phase", "t", "wait", "passes", "marshal", "spot"}
var _corridor := PackedVector2Array()   # the way the Frame called now has still to go, closed (`_tick_corridor`),
var _corridor_r := 0.0                  # and how far off it everything keeps,
var _corridor_near := 0                 # and how many of its points lie where whatever crosses it waits (`_tick_corridor`)
var _yielding := {}                     # those of the crew stopped short of it: each a key


## The scene a run shows at a step of its campaign: the setting changes with every step, the hour
## moves on a quarter of a day and the view changes, each from where the run's seed starts it, and
## each round of the settings turns the hour on once more and the view back once more where their
## count is even, so that a setting come round again is seen at another hour and from another view
## until it has been seen at every one and from every one; the bustle is the step's own draw.
static func scene_of(seed_value: int, step: int) -> Dictionary:
	var start := hash("%d|staging" % seed_value)
	var draw := rand_from_seed(hash("%d|%d|bustle" % [seed_value, step]))[0]   # drawn, since the hash's low bits hardly turn from a step to the next
	var turn := (1 - SETTINGS.size() % 2) * int(step / float(SETTINGS.size()))
	return {"setting": SETTINGS[posmod(start + step, SETTINGS.size())], "hour": HOURS[posmod((start >> 4) + step + turn, HOURS.size())],
		"bustle": BUSTLES[posmod(draw, BUSTLES.size())], "view": VIEWS[posmod((start >> 8) - step - turn, VIEWS.size())]}


## A scene from its parts named in a line, any of them in any order ("rail,night,foot"): the ones
## it names, over `base`.
static func named(text: String, base: Dictionary = {}) -> Dictionary:
	var out := base.duplicate()
	for word in text.split(",", false):
		var w := word.strip_edges().to_lower()
		if SETTINGS.has(w):
			out["setting"] = w
		elif HOURS.has(w):
			out["hour"] = w
		elif BUSTLES.has(w):
			out["bustle"] = w
		elif VIEWS.has(w):
			out["view"] = w
	return out


## Build `scene` ({"setting", "hour", "bustle", "view"}; a part it lacks is the first step's of
## `seed_value`) for `frames`, each {"chassis", "plan" (MechView3D.plan_for), "paint", "uid" and
## "shop" (true for a wreck)}: the first MAX_FRAMES with a model stand in it.
func setup(content: ContentDB, frames: Array, view_size: Vector2, density: float = 1.0, seed_value: int = 1, scene: Dictionary = {}) -> void:
	db = content
	rng.seed = seed_value * 977 + 13
	debug = OS.get_environment("RIFTGATE_YARD_DEBUG") == "1"
	var parts := scene_of(seed_value, 0)
	parts.merge(scene, true)
	parts = named(OS.get_environment("RIFTGATE_YARD_SCENE"), parts)
	setting = str(parts["setting"]) if SETTINGS.has(str(parts["setting"])) else SETTINGS[0]
	hour = str(parts["hour"]) if HOURS.has(str(parts["hour"])) else "dusk"
	bustle = str(parts["bustle"]) if BUSTLES.has(str(parts["bustle"])) else BUSTLES[0]
	view = str(parts["view"]) if VIEWS.has(str(parts["view"])) else "mast"
	_minute = int(CLOCK[hour]) + posmod(hash("%d|%s|%s|clock" % [seed_value, setting, view]), CLOCK_SPREAD)
	YardKit.stage(self, view_size, density, Settings.yard_scale())
	place = _set_of(setting)
	_build_air()
	place.build()
	place.crew()
	_build_frames(frames)
	_build_camera()
	_build_dots()
	for i in range(90):   # under way as the menu opens, never a place waking up
		tick(1.0 / 30.0)
	_place_dots()


func _process(delta: float) -> void:
	tick(delta)
	_place_dots()


func _set_of(name: String) -> StagingSet:
	var s: StagingSet
	match name:
		"rail":
			s = StagingRail.new()
		"range":
			s = StagingRange.new()
		"airfield":
			s = StagingAirfield.new()
		_:
			s = StagingYard.new()
	s.ground = self
	return s


## The place's clock as a readout shows it, hours and minutes of the day: the hour's own time,
## running on as the scene does, its colon out every other half second.
func clock_text() -> String:
	var minutes := _minute + int(_clock / 60.0)
	return "%02d%s%02d" % [posmod(int(minutes / 60.0), 24), ":" if fmod(_clock, 1.0) < 0.5 else " ", posmod(minutes, 60)]


## The hour's measure of `what` (LIGHT's keys).
func light(what: String) -> float:
	return float(LIGHT[hour][what])


## The bustle's measure of `what` (PACE's keys).
func pace(what: String) -> float:
	return float(PACE[bustle][what])


# ---------------------------------------------------------------- the air

func _build_air() -> void:
	var l: Dictionary = LIGHT[hour]
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(str(l["top"]))
	sky_mat.sky_horizon_color = Color(str(l["horizon"]))
	sky_mat.sky_curve = 0.11
	sky_mat.sky_energy_multiplier = 1.0
	sky_mat.ground_horizon_color = Color(str(l["ground"]))
	sky_mat.ground_bottom_color = Color(str(l["ground"]))   # past the ground's own edge, seen from the air: more of it, in the hour's tone
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	YardKit.air(self, Color(str(l["ambient"])), float(l["ambient_energy"]), sky, Color(str(l["haze"])), float(l["haze_density"]))
	YardKit.sun(self, l["sun"], Color(str(l["sun_colour"])), float(l["sun_energy"]), float(LENS[view]["shadows"]))
	_build_scars()
	if float(l["stars"]) > 0.0:
		_build_stars(float(l["stars"]))


## What the sky carries of the world's harm (Ryan, 15 December: "Some artifacts in the sky to
## play up the \"world is not ok\" vibe couldn't hurt"; and no rift, since "if it was there then a
## battle would be underway"; 16 December: "way more subtle, and transient, so they come and
## go"): scars high on the far sky, each a hairline crack of pale light that branches, a breath
## of glow behind it and a few dark shards by it that nothing holds up. Where each stands and how
## large are the setting's (StagingSet.scars). Most of the time the sky has none: each comes up
## faint over some seconds, stays a few and goes, a long while between (tick; under
## RIFTGATE_YARD_DEBUG one follows another with no wait, to judge them running).
func _build_scars() -> void:
	var reach := place.far() / FAR_M   # out where the setting's lens draws to
	var marks := RandomNumberGenerator.new()
	var strength := light("scars")
	for scar in place.scars():
		var turn_a := float(scar[0])
		var lift := float(scar[1])
		var big := float(scar[2]) * reach
		marks.seed = hash("scar|%.3f|%.3f" % [turn_a, lift])
		var d := Vector3(sin(turn_a) * cos(lift), sin(lift), -cos(turn_a) * cos(lift))
		var across := d.cross(Vector3.UP).normalized()
		var up := across.cross(d).normalized()
		var middle := d * 520.0 * reach
		var lines: Array = []   # each a run of points on the sky's own plane there: across it and up it, in metres
		var main: Array = []
		for k in range(12):
			main.append(Vector2(marks.randf_range(-9.0, 9.0) + (k - 5.5) * marks.randf_range(-1.5, 1.5), 62.0 - k * 11.3))
		lines.append(main)
		for branch in range(3):
			var from: Vector2 = main[marks.randi_range(2, 9)]
			var way := Vector2((-1.0 if marks.randf() < 0.5 else 1.0) * marks.randf_range(5.0, 9.0), marks.randf_range(-7.0, -2.0))
			var run: Array = [from]
			for k in range(marks.randi_range(3, 5)):
				run.append((run[-1] as Vector2) + way + Vector2(marks.randf_range(-3.0, 3.0), marks.randf_range(-3.0, 3.0)))
			lines.append(run)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in range(lines.size()):
			var run: Array = lines[n]
			for k in range(run.size() - 1):
				var a: Vector2 = run[k]
				var b: Vector2 = run[k + 1]
				var side := Vector2(-(b - a).y, (b - a).x).normalized()
				var wide_a := (1.1 if n == 0 else 0.55) * sin(PI * (k + 0.15) / float(run.size())) + 0.12
				var wide_b := (1.1 if n == 0 else 0.55) * sin(PI * (k + 1.15) / float(run.size())) + 0.12
				var quad := [a - side * wide_a, a + side * wide_a, b + side * wide_b, b - side * wide_b]
				for q in [0, 1, 2, 0, 2, 3]:
					var on: Vector2 = quad[q]
					st.set_color(Color(0.93, 0.86, 1.0))
					st.add_vertex(middle + (across * on.x + up * on.y) * big)
		var crack := StandardMaterial3D.new()
		crack.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		crack.vertex_color_use_as_albedo = true
		crack.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		crack.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		crack.cull_mode = BaseMaterial3D.CULL_DISABLED
		crack.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		crack.disable_fog = true
		YardKit.part(self, st.commit(), crack, Vector3.ZERO, false).sorting_offset = -120.0
		var halo := QuadMesh.new()
		halo.size = Vector2(70.0, 150.0) * big
		var soft := YardKit.own(YardKit.glow(Color(0.62, 0.44, 1.0, 0.05), 1.0, true))
		soft.albedo_texture = YardKit.falloff()
		soft.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		soft.disable_fog = true
		var mi := YardKit.part(self, halo, soft, middle * 1.01, false)
		mi.basis = Basis(across, up, -d)
		mi.sorting_offset = -130.0
		var sh := SurfaceTool.new()   # the shards: flakes of something dark, still in the air about the crack
		sh.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(5):
			var at := Vector2(marks.randf_range(-22.0, 22.0), marks.randf_range(-50.0, 44.0))
			var size := marks.randf_range(1.0, 2.6)
			var spin := marks.randf_range(0.0, TAU)
			for q in range(3):
				var on := at + Vector2(cos(spin + q * 2.3), sin(spin + q * 2.3)) * size * (1.0 if q < 2 else 1.7)
				sh.add_vertex(middle * 0.99 + (across * on.x + up * on.y) * big)
		var dark := YardKit.own(YardKit.glow(Color(Color(str(LIGHT[hour]["top"])).darkened(0.45), 0.0), 0.0))
		dark.disable_fog = true
		YardKit.part(self, sh.commit(), dark, Vector3.ZERO, false).sorting_offset = -110.0
		var stay := marks.randf_range(7.0, 11.0)
		var every := stay * 1.5 if debug else marks.randf_range(38.0, 64.0)
		_scars.append({"crack": crack, "glow": soft, "shards": dark, "stay": stay, "every": every, "from": marks.randf_range(0.0, every), "strength": strength})


## How far a scar shows at `clock`, 0 none of it to 1 all it ever does: nothing for most of its
## round, then up, held and away over its stay.
static func scar_shown(scar: Dictionary, clock: float) -> float:
	var t := fmod(clock + float(scar["from"]), float(scar["every"]))
	var stay := float(scar["stay"])
	if t >= stay:
		return 0.0
	return smoothstep(0.0, 1.0, minf(1.0, minf(t, stay - t) / (stay * 0.4)))


## The stars: points of light all round the sky's far side, as bright as the hour has them.
func _build_stars(strength: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stars := RandomNumberGenerator.new()
	stars.seed = 4099
	var reach := place.far() / FAR_M   # out where the setting's lens draws to
	for i in range(900):
		var turn_a := stars.randf_range(-PI, PI)
		var lift := stars.randf_range(0.06, 1.2)
		var d := Vector3(sin(turn_a) * cos(lift), sin(lift), -cos(turn_a) * cos(lift))
		var at := d * 540.0 * reach
		var across := d.cross(Vector3.UP).normalized()
		var up := across.cross(d).normalized()
		var half := stars.randf_range(0.35, 1.0) * (1.6 if stars.randf() < 0.06 else 1.0) * reach
		var tint := Color(1.0, 1.0, 1.0).lerp(Color(0.7, 0.8, 1.0) if stars.randf() < 0.5 else Color(1.0, 0.86, 0.7), stars.randf() * 0.6)
		tint.a = stars.randf_range(0.35, 1.0)
		var quad := [at - across * half - up * half, at + across * half - up * half, at + across * half + up * half, at - across * half + up * half]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(tint)
			st.add_vertex(quad[k])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog = true
	mat.albedo_color = Color(1.0, 1.0, 1.0, strength)
	var mi := YardKit.part(self, st.commit(), mat, Vector3.ZERO, false)
	mi.sorting_offset = -200.0


# ---------------------------------------------------------------- what a setting builds with

## A lamp's glass out of doors, by the hour: lit after dark, a dead glass by day.
func lit(colour: Color, energy: float) -> StandardMaterial3D:
	var k := light("lamps")
	return YardKit.glow(colour, energy * k) if k > 0.0 else YardKit.flat(colour.darkened(0.5), 0.3)


## A light indoors seen from outside (a shed's strips, a window): as bright as the hour leaves it.
func inside(colour: Color, energy: float) -> StandardMaterial3D:
	return YardKit.glow(colour, energy * light("indoors"))


## Paint that no lamp is on (a number on the ground, a board's): its colour as the hour shows it.
func painted(colour: Color) -> Color:
	var k := light("paint")
	return Color(colour.r * k, colour.g * k, colour.b * k, colour.a)


## One of the Arsenal's own structures (the gate, a length of the wall) at a building's size,
## its parts welded a material: nothing of it moves here, and a phone pays a draw call a part.
func structure(id: String, metres: float = STRUCTURE_M) -> Node3D:
	var node: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
	MechView3D.toon(node, "arsenal", "clean", {}, false)
	MechWeld.weld(node)
	node.scale = Vector3.ONE * metres
	return node


## A site: where a Frame stands between operations, on the ground at `at` and facing `yaw`, with
## SITE's room about it. `way` is its way off the scene: from the line it leaves its site onto,
## into the setting's great bay; `kit` the flank its crew's kit stands on as it faces (-1 its
## left, 1 its right); `spot` where a marshal stands to wave it off and on, for a site whose way
## runs straight on from it (one that turns onto its line has its marshal past the line: _spot). A
## setting gives its sites in the order the eye should find a Frame on them: the largest stands
## on the first.
func site(at: Vector3, yaw: float, way: Array, kit: float = 1.0, spot: Variant = null) -> void:
	var s := {"at": at, "yaw": yaw, "way": way, "kit": kit, "holder": -1}
	if spot != null:
		s["spot"] = spot
	_sites.append(s)


## A pad: where a flyer lifts off and comes down, its trailer standing on it between. `out` is
## the bearing it flies off on and comes back in by (radians, 0 north and more than that west of
## it). A setting may give several: the roster's flyers take them in their order, and fly from
## them in turn.
func pad(at: Vector3, yaw: float, out: float, kit: float = 1.0) -> void:
	_pads.append({"at": at, "yaw": yaw, "out": out, "kit": kit, "holder": -1})
	_pad = _pads[0]


## Something stands on `over` of the ground that a marshal sent across the place walks round.
func foot(over: Rect2) -> void:
	_feet.append(over)


## A marshal's post: where one stands until a Frame is to move.
func post(at: Vector3, facing: Vector3) -> void:
	var t := tech("marshal", at)
	t.face(facing)
	_marshals.append({"tech": t, "home": at, "busy": false})


## One of the crew, standing at `at`.
func tech(role: String, at: Vector3) -> Tech:
	var t := Tech.make(role, _techs.size() * 7 + 3)
	t.position = at
	add_child(t)
	_techs.append(t)
	_far_shadow(t)
	return t


## One of the crew leaves the place, and the route it went out and back by with it.
func dismiss(t: Tech) -> void:
	_techs.erase(t)
	_porters = _porters.filter(func(p: Dictionary) -> bool: return p["tech"] != t)
	t.queue_free()


## One of the crew who rides: under `parent`, at `at` in its space.
func rider(role: String, parent: Node3D, at: Vector3, job: String = "sit") -> Tech:
	var t := Tech.make(role, _techs.size() * 7 + 5)
	t.position = at
	t.stand(job)
	parent.add_child(t)
	_techs.append(t)
	_far_shadow(t)
	return t


## From a lens that is not a person's, one of the crew casts no shadow of its own: every piece of
## it would be drawn a second time for a mark a few pixels long. `_place_dots` lays a soft dot
## under each in its place, all of them one draw. RIFTGATE_YARD_CREW_SHADOWS=real keeps the cast
## ones, to compare.
func _far_shadow(t: Tech) -> void:
	if not _dotted():
		return
	for part in t.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _dotted() -> bool:
	return view != "foot" and OS.get_environment("RIFTGATE_YARD_CREW_SHADOWS") != "real"


const DOTS := 128          # the most crew a dot is laid under
const DOT_M := 1.15        # a dot's width in metres
var _dots: MultiMesh = null


## The dots' one mesh, as dark as the hour's sun is strong.
func _build_dots() -> void:
	if not _dotted():
		return
	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	soft.colors = PackedColorArray([Color(0, 0, 0, 1), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = soft
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	mat.albedo_color = Color(0, 0, 0, clampf(float(LIGHT[hour]["sun_energy"]) / 3.3, 0.35, 1.0) * 0.8)
	var quad := PlaneMesh.new()
	quad.size = Vector2(DOT_M, DOT_M)
	quad.material = mat
	_dots = MultiMesh.new()
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.mesh = quad
	_dots.instance_count = DOTS
	_dots.visible_instance_count = 0
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = _dots
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.custom_aabb = AABB(Vector3(-FAR_M, -10.0, -FAR_M), Vector3(FAR_M * 2.0, 60.0, FAR_M * 2.0))   # its dots move: never culled by where they first lay
	add_child(holder)


## A dot under each of the crew on its own feet and in sight.
func _place_dots() -> void:
	if _dots == null:
		return
	var n := 0
	for t in _techs:
		var one: Tech = t
		if n >= DOTS:
			break
		if one.get_parent() != self or not one.visible:
			continue
		_dots.set_instance_transform(n, Transform3D(Basis.IDENTITY, one.position + Vector3(0.0, 0.04, 0.0)))
		n += 1
	_dots.visible_instance_count = n


## Two of the crew at `at`, talking.
func pair(at: Vector3, roles: Array = ["mechanic", "loader"]) -> void:
	var a := tech(str(roles[0]), at)
	var b := tech(str(roles[1]), at + Vector3(0.4, 0.0, 1.1))
	a.stand("talk")
	b.stand("talk")
	a.face(b.position)
	b.face(a.position)


## One of the crew who walks `route` round and round, from `at`.
func walker(role: String, at: Vector3, route: Array) -> Tech:
	var t := tech(role, at)
	t.walk(route, "stand", Tech.WALK_SPEED, true)
	return t


## A loader who takes a crate up at `route`'s first point, carries it along the route, puts it
## down at the end and walks back for another.
func porter(route: Array) -> Tech:
	var t := tech("loader", route[0])
	_porters.append({"tech": t, "route": route, "wait": rng.randf_range(0.0, 5.0), "out": true, "carries": true, "job": "stand", "toward": null, "idle": "stand",
		"stays": Vector2(1.5, 4.0), "rests": Vector2(1.5, 4.0)})
	return t


## One of the crew with somewhere to be: out along `route` from its first point, a while at `job`
## where it ends, looking at `toward`, back the way it came, and a while at `idle` there before it
## goes again (`stays` and `rests`: seconds, least and most).
func runner(role: String, route: Array, job: String, toward: Vector3, idle: String = "stand", stays: Vector2 = Vector2(8.0, 20.0), rests: Vector2 = Vector2(6.0, 16.0)) -> Tech:
	var t := tech(role, route[0])
	t.stand(idle)
	t.face(route[1])
	_porters.append({"tech": t, "route": route, "wait": rng.randf_range(0.0, rests.y), "out": true, "carries": false, "job": job, "toward": toward, "idle": idle,
		"stays": stays, "rests": rests})
	return t


## A light that blinks: an aircraft warning on a roof, a beacon.
func blink(at: Vector3, colour: Color, period: float, parent: Node = null, radius: float = 0.35) -> void:
	var mat := YardKit.own(YardKit.glow(colour, 4.0))
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 6
	m.rings = 3
	var mi := YardKit.part(parent if parent != null else self, m, mat, at, false)
	_blinks.append([mat, period, rng.randf() * period, 4.0, mi])


## What was built under `root` and is kept track of here is let go, `root` about to leave.
func forget(root: Node) -> void:
	_blinks = _blinks.filter(func(bl: Array) -> bool: return not root.is_ancestor_of(bl[4]))
	_torches = _torches.filter(func(l: Node) -> bool: return not root.is_ancestor_of(l))


## A lamp's beam from its `head` down to the `pool` it lights (`radius` across there), and the
## light itself, where the hour has the lamps lit: one of the place's lamps that throw one. The phone's renderer lights a mesh by
## eight lamps of a kind at the most, and a place's ground is one mesh: a setting stands eight of
## these or fewer (a `lamp` and a `tower` are each one), and six lights with no beam
## (`glow_light`), the two left being the torches'.
func flood(head: Vector3, pool: Vector3, radius: float, energy: float, reach: float, angle: float, strength: float) -> void:
	var k := light("lamps")
	if k <= 0.0:   # by day it throws none
		return
	var down := head - pool
	var cone := YardKit.beam(self, Vector3(0.0, down.length(), 0.0), radius, Color("ffe9c0"), strength * k)
	var up := down.normalized()
	var across := up.cross(Vector3.FORWARD).normalized()
	cone.transform = Transform3D(Basis(across, up, across.cross(up)), (head + pool) * 0.5)
	var spot := SpotLight3D.new()
	spot.light_color = Color("ffe6bc")
	spot.light_energy = energy * k
	spot.spot_range = reach
	spot.spot_angle = angle
	spot.spot_attenuation = 0.5
	spot.transform = Transform3D(Basis.looking_at(pool - head, Vector3.FORWARD), head)
	add_child(spot)
	_spots += 1


## A lamp on a mast at `at`, its head held out `toward` (a way across the ground, or -1 or 1 for
## west or east) and its light thrown on a pool `throw` further that way: lit, with its beam
## through the air, by the hour; a dead glass by day.
func lamp(b: YardKit.Batch, at: Vector3, toward: Variant, tall: float = 17.0, throw: float = 5.5) -> void:
	var way: Vector3 = (toward as Vector3).normalized() if toward is Vector3 else Vector3(float(toward), 0.0, 0.0)
	var turn := Vector3(0.0, atan2(-way.z, way.x), 0.0)
	var pole := YardKit.skin("gate_dark")
	foot(Rect2(at.x - 0.175, at.z - 0.175, 0.35, 0.35))
	b.box(Vector3(0.35, tall, 0.35), Vector3(at.x, tall * 0.5, at.z), pole)
	b.box(Vector3(2.6, 0.3, 0.5), Vector3(at.x, tall, at.z) + way * 1.0, pole, turn)
	b.box(Vector3(1.5, 0.35, 1.1), Vector3(at.x, tall - 0.25, at.z) + way * 2.0, lit(Color("fff1d0"), 3.4), turn)
	var head := Vector3(at.x, tall - 0.5, at.z) + way * 2.0
	flood(head, Vector3(head.x, 0.0, head.z) + way * throw, 6.0 * tall / 17.0, 16.0, 40.0 * maxf(1.0, tall / 17.0), 34.0, 0.02)


## A light tower at `at`: a tapered pylon with a collar and one tall bar of light in its head,
## turned `toward` (as a lamp's) and lighting a wide pool `throw` that way. One of a setting's
## eight lamps (`flood`).
func tower(b: YardKit.Batch, at: Vector3, toward: Variant, tall: float = 26.0, throw: float = 12.0) -> void:
	var way: Vector3 = (toward as Vector3).normalized() if toward is Vector3 else Vector3(float(toward), 0.0, 0.0)
	var turn := atan2(-way.z, way.x)
	var dark := YardKit.skin("gate_dark")
	var lean := Basis.from_euler(Vector3(0.0, turn, 0.0)) * Basis.from_euler(Vector3(0.0, 0.0, -0.3))
	var head := Vector3(at.x, tall - 1.0, at.z) + way * 0.5
	foot(Rect2(at.x - 0.6, at.z - 0.6, 1.2, 1.2))
	b.cyl(0.3, 0.85, tall, 4, Vector3(at.x, tall * 0.5, at.z), dark, Vector3(0.0, PI * 0.25, 0.0))
	b.cyl(0.75, 0.75, 0.5, 4, Vector3(at.x, tall * 0.42, at.z), YardKit.skin("gate_plate"), Vector3(0.0, PI * 0.25, 0.0))
	var hood := BoxMesh.new()
	hood.size = Vector3(0.7, 3.4, 2.0)
	b.add(hood, Transform3D(lean, head), dark)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.14, 2.9, 1.4)
	b.add(bar, Transform3D(lean, head + lean * Vector3(0.36, 0.0, 0.0)), lit(Color("eaf4ff"), 3.6))
	var from := head + way * 0.4
	flood(from, Vector3(from.x, 0.0, from.z) + way * throw, 10.0, 26.0, tall * 2.6, 36.0, 0.016)


## The city along the far sky all round, between `near` and `far` from `middle`: its towers one
## row behind another, stepped and spired, and here and there a block as wide as a hill, each a
## plain shape in a tone between the hour's ground and its horizon, paler the further off as haze
## has it: a skyline, never a thing to look at. A city has grown to its borders, so no setting's
## sky ends in open country.
func skyline(b: YardKit.Batch, near: float, far: float, middle: Vector3 = Vector3.ZERO) -> void:
	var l: Dictionary = LIGHT[hour]
	for row in range(3):
		var tone := Color(str(l["ground"])).darkened(0.3).lerp(Color(str(l["horizon"])), 0.14 + 0.14 * row)
		var mat := YardKit.own(YardKit.glow(tone, 0.0))
		mat.disable_fog = true
		var out := lerpf(near, far, row / 2.0)
		var a := -PI
		while a < PI:
			var great := rng.randf() < 0.07
			var wide := rng.randf_range(150.0, 260.0) if great else rng.randf_range(22.0, 64.0)
			var tall := (rng.randf_range(60.0, 110.0) if great else rng.randf_range(50.0, 150.0) * (1.7 if rng.randf() < 0.14 else 1.0)) * (1.0 + 0.35 * row) * out / 440.0
			var r := out + rng.randf_range(-14.0, 14.0)
			var at := middle + Vector3(sin(a) * r, 0.0, -cos(a) * r)
			var turn := Vector3(0.0, -a, 0.0)
			if great:   # a block as wide as a hill, its flanks sloped
				b.prism(Vector3(wide, tall, 60.0), at + Vector3(0.0, tall * 0.5, 0.0), mat, turn, rng.randf_range(-0.25, 0.25))
				b.box(Vector3(wide * 0.5, tall * 0.5, 60.0), at + Vector3(0.0, tall * 0.25, 0.0), mat, turn)
			else:
				b.box(Vector3(wide, tall, 40.0), at + Vector3(0.0, tall * 0.5, 0.0), mat, turn)
				if rng.randf() < 0.6:   # stepped in toward its top
					var step := tall * rng.randf_range(0.12, 0.3)
					b.box(Vector3(wide * 0.6, step, 40.0), at + Vector3(0.0, tall + step * 0.5, 0.0), mat, turn)
					if rng.randf() < 0.4:
						b.box(Vector3(wide * 0.08, step * 1.4, 4.0), at + Vector3(0.0, tall + step * 1.7, 0.0), mat, turn)
			a += wide * rng.randf_range(1.05, 1.5) / out


## The city's blocks over `regions` (each a Rect2 of the ground, x and z), rising the further
## they stand from `middle`: towers stepped in toward their tops, as many of their windows lit as
## the hour has, a plant room or a mast on a roof and a beacon on the tallest: what a setting is
## inside of, built to its edge. `low` and `high` are a block's height at the middle.
func city(b: YardKit.Batch, regions: Array, middle: Vector3 = Vector3.ZERO, low: float = 26.0, high: float = 64.0) -> void:
	var walls := [Color("3a3f4c"), Color("4a4650"), Color("343c48"), Color("50484a"), Color("2e3640")]
	var roof := YardKit.flat(Color("23262c"))
	var lit_share := light("windows")
	var energy := light("window_energy")
	for region in regions:
		var r: Rect2 = region
		var z := r.position.y
		while z < r.end.y - 8.0:
			var deep := minf(rng.randf_range(18.0, 30.0), r.end.y - z)
			var x := r.position.x + rng.randf_range(0.0, 5.0)
			while x < r.end.x - 10.0:
				var wide := minf(rng.randf_range(16.0, 32.0), r.end.x - x)
				var at := Vector3(x + wide * 0.5, 0.0, z + deep * 0.5)
				var off := Vector2(at.x - middle.x, at.z - middle.z).length()
				var tall := rng.randf_range(low, high) * (1.5 if rng.randf() < 0.18 else 1.0) * (1.0 + maxf(0.0, off - 80.0) / 150.0)
				var skin := YardKit.facade(rng.randi_range(1, 6), walls[rng.randi_range(0, walls.size() - 1)], lit_share * [0.7, 1.0, 1.4][rng.randi_range(0, 2)], Color(1.0, 0.82, 0.5), 24.0, energy)
				var top := tall
				b.box(Vector3(wide, tall, deep), at + Vector3(0.0, tall * 0.5, 0.0), skin)
				if rng.randf() < 0.45 and wide > 20.0:   # stepped in: a narrower stage on the first
					var more := tall * rng.randf_range(0.25, 0.5)
					b.box(Vector3(wide * 0.62, more, deep * 0.7), at + Vector3(0.0, tall + more * 0.5, 0.0), skin)
					b.box(Vector3(wide + 0.6, 0.6, deep + 0.6), at + Vector3(0.0, tall + 0.3, 0.0), roof)
					top = tall + more
					wide *= 0.62
					deep *= 0.7
				b.box(Vector3(wide + 0.6, 0.6, deep + 0.6), at + Vector3(0.0, top + 0.3, 0.0), roof)
				var on_roof := rng.randf()
				if on_roof < 0.4:
					b.box(Vector3(wide * 0.3, 3.0, deep * 0.3), at + Vector3(wide * rng.randf_range(-0.2, 0.2), top + 2.1, deep * rng.randf_range(-0.2, 0.2)), roof)
				elif on_roof < 0.6:
					b.box(Vector3(0.5, top * 0.22, 0.5), at + Vector3(0.0, top * 1.11, 0.0), roof)
				if top > 100.0:
					blink(at + Vector3(0.0, top * (1.22 if on_roof >= 0.4 and on_roof < 0.6 else 1.0) + 1.2, 0.0), Color("ff2a1a"), rng.randf_range(1.8, 3.0), null, 0.6)
				x += wide / (0.62 if top > tall else 1.0) + rng.randf_range(4.0, 9.0)
			z += deep + rng.randf_range(8.0, 14.0)


## An installation's own wall along a line through `at`, its inner face turned `yaw` (0 faces
## north): a reinforced compound wall of plate on a battered foot, a pylon at every joint with a
## slot of light, a walk along its top behind a parapet and a watch post with its mast every
## fourth joint (Ryan, 16 December: "not using the wall asset verbatim, and more of a compound
## wall"; the city goes on past it). `each_side` lengths of it run either way, each WALL_STEP long
## and WALL_TOP high, about a gatehouse where `gate` has one: two towers, a lintel and its doors
## shut.
func rampart(at: Vector3, yaw: float, each_side: int, gate: bool = false) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	add_child(holder)
	var b := YardKit.Batch.new()
	var plate := YardKit.skin("gate_plate", Color(0.6, 0.63, 0.7), 5.0)
	var heavy := YardKit.skin("badger_plate", Color(0.42, 0.44, 0.5), 3.2, 0.85, 0.25)
	var dark := YardKit.skin("gate_dark")
	var strip := lit(Color("bfe9ff"), 2.6)
	var body := WALL_TOP - 3.2
	var first := GATE_HALF if gate else 0.0
	for side in [-1.0, 1.0]:
		for k in range(each_side):
			var x: float = side * (first + (k + 0.5) * WALL_STEP)
			b.box(Vector3(WALL_STEP, body, 3.6), Vector3(x, body * 0.5, 0.0), plate)
			b.box(Vector3(WALL_STEP, 3.0, 6.4), Vector3(x, 1.5, 0.0), heavy)                 # its foot
			b.box(Vector3(WALL_STEP, 0.5, 5.0), Vector3(x, body + 0.25, 0.0), dark)          # the walk
			for face in [-1.0, 1.0]:
				b.box(Vector3(WALL_STEP, 1.3, 0.4), Vector3(x, body + 1.15, face * 2.3), heavy)   # the parapet
				b.box(Vector3(WALL_STEP - 3.4, 0.22, 0.12), Vector3(x, body - 1.4, face * 1.84), strip)
				b.box(Vector3(WALL_STEP - 3.4, 2.4, 0.3), Vector3(x, body * 0.5, face * 1.9), heavy)   # a band of heavier plate across its face
			var joint: float = side * (first + (k + 1) * WALL_STEP)
			var post := (k + 1) % 4 == 0
			var top := WALL_TOP + (7.0 if post else 0.0)
			b.box(Vector3(3.0, top, 7.4), Vector3(joint, top * 0.5, 0.0), heavy)
			b.prism(Vector3(3.0, 1.6, 7.4), Vector3(joint, top + 0.8, 0.0), dark, Vector3(0.0, PI * 0.5, 0.0))
			for face in [-1.0, 1.0]:
				b.box(Vector3(0.5, top * 0.5, 0.12), Vector3(joint, top * 0.56, face * 3.74), strip)
			if post:
				b.box(Vector3(5.0, 3.2, 9.0), Vector3(joint, top - 3.4, 0.0), dark)          # the post's gallery
				b.box(Vector3(4.2, 0.5, 9.1), Vector3(joint, top - 3.2, 0.0), strip)
				b.box(Vector3(0.3, 9.0, 0.3), Vector3(joint, top + 6.0, 0.0), dark)
				blink(Vector3(joint, top + 10.8, 0.0), Color("ff2a1a"), rng.randf_range(1.6, 2.8), holder, 0.5)
	if gate:
		var tall := WALL_TOP * 1.75
		for side in [-1.0, 1.0]:
			b.box(Vector3(10.0, tall, 13.0), Vector3(side * (GATE_HALF - 5.0), tall * 0.5, 0.0), heavy)
			b.box(Vector3(11.0, 2.4, 14.0), Vector3(side * (GATE_HALF - 5.0), tall + 1.2, 0.0), dark)
			b.box(Vector3(10.2, 4.0, 13.2), Vector3(side * (GATE_HALF - 5.0), 2.0, 0.0), dark)
			for face in [-1.0, 1.0]:
				b.box(Vector3(0.7, tall * 0.6, 0.12), Vector3(side * (GATE_HALF - 5.0), tall * 0.55, face * 6.56), strip)
			blink(Vector3(side * (GATE_HALF - 5.0), tall + 3.4, 0.0), Color("ff2a1a"), 2.2, holder, 0.6)
			b.box(Vector3(GATE_HALF - 10.2, tall - 9.0, 2.4), Vector3(side * (GATE_HALF - 10.0) * 0.5, (tall - 9.0) * 0.5, 0.0), plate)   # a door's leaf
			for face in [-1.0, 1.0]:
				for band in range(3):
					b.box(Vector3(GATE_HALF - 12.0, 1.4, 0.2), Vector3(side * (GATE_HALF - 10.0) * 0.5, 3.0 + band * (tall - 15.0) * 0.5, face * 1.3), YardKit.hazard(2.4) if band == 0 else heavy)
		b.box(Vector3(2.0 * GATE_HALF - 18.0, 8.0, 10.0), Vector3(0.0, tall - 4.0, 0.0), heavy)   # the lintel
		for face in [-1.0, 1.0]:
			b.box(Vector3(2.0 * GATE_HALF - 24.0, 0.5, 0.12), Vector3(0.0, tall - 7.0, face * 5.06), strip)
			b.box(Vector3(0.3, tall - 9.4, 0.12), Vector3(0.0, (tall - 9.0) * 0.5, face * 1.26), strip)   # the seam where the leaves meet
	b.build(holder)


## Cloud along the far sky all round: long soft bars low over the horizon, in the hour's colour,
## for a setting whose sky is open to it.
func clouds(count: int = 26) -> void:
	var tone := Color(str(LIGHT[hour]["cloud"]))
	var reach := place.far() / FAR_M   # out where the setting's lens draws to
	for k in range(count):
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(160.0, 420.0), rng.randf_range(9.0, 26.0)) * reach
		var mat := YardKit.own(YardKit.glow(Color(tone, rng.randf_range(0.3, 0.6)), 0.0))
		mat.albedo_texture = YardKit.falloff()
		mat.disable_fog = true
		var a := rng.randf_range(-PI, PI)
		var r := (505.0 + k) * reach
		var mi := YardKit.part(self, quad, mat, Vector3(sin(a) * r, rng.randf_range(34.0, 170.0) * reach, -cos(a) * r), false)
		mi.rotation.y = -a
		mi.sorting_offset = -150.0


## A light with no beam to it: a shed's inside out through its door, a tent's lantern. Returns
## it, for a setting whose light is its own to move, or null where the hour leaves it dark.
func glow_light(at: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	if energy <= 0.0:
		return null
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 0.6
	add_child(l)
	_omnis += 1
	return l


## A plume from `at` (a chimney's mouth, an exhaust): soft puffs that rise, spread and drift off
## downwind, lit as the hour lights everything else; `size` how wide a puff grows, `colour` the
## smoke's own (a works' grey, a fire's dark).
func smoke(at: Vector3, size: float = 7.0, colour: Color = Color(0.7, 0.7, 0.72), rise: float = 2.6) -> CPUParticles3D:
	var puff := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = YardKit.falloff()
	mat.albedo_color = colour
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	puff.material = mat
	var p := CPUParticles3D.new()
	p.mesh = puff
	p.amount = 16
	p.lifetime = 16.0
	p.preprocess = 16.0
	p.direction = Vector3.UP
	p.spread = 10.0
	p.initial_velocity_min = rise * 0.8
	p.initial_velocity_max = rise * 1.2
	p.damping_min = 0.08
	p.damping_max = 0.14
	p.gravity = Vector3(1.6, 0.1, 0.7)   # the wind, from the west and a little north
	p.scale_amount_min = size * 0.35
	p.scale_amount_max = size * 0.5
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.75), Color(1.0, 1.0, 1.0, 0.0)])
	p.color_ramp = fade
	p.position = at
	add_child(p)
	return p


## A torch's light at `where` under `parent`: the first TORCHES struck throw one, the rest their
## sparks alone (`flood`). Null for one that throws none.
func torch(parent: Node3D, where: Vector3) -> OmniLight3D:
	if _torches.size() >= TORCHES:
		return null
	var l := OmniLight3D.new()
	l.position = where
	l.light_color = Color("a8d0ff")
	l.omni_range = StagingWorks.TORCH_REACH
	l.omni_attenuation = 0.9
	l.light_energy = 0.0
	parent.add_child(l)
	_torches.append(l)
	return l


## A lamp's flare seen from far off (a headlamp, a searchlight's glass), on `on` at `at` in its
## space: as bright as the hour leaves it.
func flare(on: Node3D, at: Vector3, size: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := YardKit.own(YardKit.glow(Color(1.0, 0.94, 0.78, 0.25 + 0.6 * minf(1.0, light("lamps"))), 2.4, true))
	mat.albedo_texture = YardKit.falloff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	YardKit.part(on, quad, mat, at, false)


## A thing on wheels of `kind` (YardWheels), its beacon blinking and its driver in its seat; under
## `parent` where it stands parked, or left for `drive` to put out.
func motor(kind: String, parent: Node = null) -> Node3D:
	var node := YardWheels.make(kind)
	if parent != null:
		parent.add_child(node)
	if YardWheels.BEACON.has(kind):
		blink(YardWheels.BEACON[kind], Color("ffb020"), 0.7, node, 0.11)
	if YardWheels.SEAT.has(kind):
		rider("loader", node, YardWheels.SEAT[kind])
	return node


## Something on wheels that drives `route` round and round at `speed` metres a second, from the
## route's point `start`, where it stands as it came to it, stopping at every second point for a
## time out of `stops` (seconds, least and most), holding behind whatever stands ahead on its own
## line and out of a taxiing Frame's way; `tows` follow it in a train, each `hitch` metres behind
## the one ahead.
func drive(node: Node3D, route: Array, speed: float, stops: Vector2, tows: Array = [], start: int = 0, hitch: float = 3.3) -> void:
	var at: Vector3 = route[start % route.size()]
	var back := ((route[(start - 1 + route.size()) % route.size()] as Vector3) - at).normalized()
	node.position = at
	node.rotation.y = atan2(back.x, back.z)
	add_child(node)
	var trail: Array = []
	for k in range(int((tows.size() * hitch + 2.0) / 0.2)):
		trail.append(at + back * 0.2 * float(k))
	for tow in tows:
		add_child(tow)
	var prints: Array = [_footprint(node)]
	for tow in tows:
		prints.append(_footprint(tow))
	var w := {"node": node, "route": PackedVector3Array(route), "leg": (start + 1) % route.size(), "wait": rng.randf_range(0.0, stops.y),
		"speed": speed, "stops": stops, "tows": tows, "hitch": hitch, "trail": trail, "heading": -back, "prints": prints, "goes": false}
	_wheels.append(w)
	_tick_tows(w)


## What runs along `route` past the place, out of the way of everything in it and of nothing
## else's way: a convoy on a road outside, a train on a viaduct or a far line, a shunter on its
## siding. `nodes` run nose to tail along a smooth way through the route's points, `spacing` metres
## apart (or each the metres in `spacing` behind the first), at `speed` metres a second; at the
## way's end they wait a time out of `gap` (seconds,
## least and most). Where `hides` they are out of sight while they wait, and come again from the
## start, or from the end the other way round where `both`; otherwise they wait where they
## stopped, and where `both` go back the way they came (a shunter's push and pull). Under way, or
## part of the way through their wait, as the scene opens. Those that come and go one way along the
## same route keep to it as a lane at the one speed: none sets out, or is under way as the scene
## opens, within ROAD_CLEAR of another's tail, so none ever runs through another.
func traffic(nodes: Array, route: Array, speed: float, gap: Vector2, spacing: Variant = 0.0, both: bool = false, hides: bool = true) -> void:
	var curve := rounded(route, TURN)
	for n in nodes:
		if (n as Node).get_parent() == null:
			add_child(n)
	var behind: Array = []
	for k in range(nodes.size()):
		behind.append(float((spacing as Array)[k]) if spacing is Array else float(spacing) * k)
	var t := {"nodes": nodes, "curve": curve, "long": curve.get_baked_length(), "speed": speed, "gap": gap, "behind": behind, "both": both, "hides": hides,
		"lane": route.hash() if hides and not both else 0, "way": 1.0, "run": 0.0, "wait": rng.randf_range(0.0, gap.x)}
	if rng.randf() < 0.6:
		for _try in range(6):
			var run := rng.randf() * _traffic_end(t)
			if _lane_clear(t, run):
				t["run"] = run
				t["wait"] = 0.0
				break
	_traffic.append(t)
	_place_traffic(t)
	if float(t["wait"]) > 0.0 and bool(t["hides"]):
		for n in nodes:
			(n as Node3D).visible = false


## Whether `t` (one of `_traffic`) may have its lead `run` metres along its way, clear of every
## other under way on its lane by ROAD_CLEAR, ahead of it and behind.
func _lane_clear(t: Dictionary, run: float) -> bool:
	if int(t["lane"]) == 0:
		return true
	var tail := float((t["behind"] as Array).back())
	for o in _traffic:
		if o == t or int(o["lane"]) != int(t["lane"]) or float(o["wait"]) > 0.0:
			continue
		var at := float(o["run"])
		if run + ROAD_CLEAR > at - float((o["behind"] as Array).back()) and at + ROAD_CLEAR > run - tail:
			return false
	return true


## How far the lead of `t` (one of `_traffic`) goes in a run: until the last of them is past the
## way's end where they go out of sight, or until they stand at the other end of it.
func _traffic_end(t: Dictionary) -> float:
	var train := float((t["behind"] as Array).back())
	return float(t["long"]) + train if bool(t["hides"]) else maxf(0.0, float(t["long"]) - train)


func _tick_traffic(delta: float) -> void:
	for t in _traffic:
		if float(t["wait"]) > 0.0:
			t["wait"] = float(t["wait"]) - delta
			if float(t["wait"]) <= 0.0 and float(t["run"]) == 0.0 and not _lane_clear(t, 0.0):
				t["wait"] = 0.5   # the one ahead is not yet clear of the lane's start
			continue
		var end := _traffic_end(t)
		t["run"] = minf(float(t["run"]) + float(t["speed"]) * delta, end)
		_place_traffic(t)
		if float(t["run"]) >= end:
			var gap: Vector2 = t["gap"]
			t["wait"] = 2.0 if debug else rng.randf_range(gap.x, gap.y)
			t["run"] = 0.0
			if bool(t["both"]):
				t["way"] = -float(t["way"])
			if bool(t["hides"]):
				for n in t["nodes"]:
					(n as Node3D).visible = false


## `t`'s nodes where its run has them: each along the way, facing along it (the way it goes, for
## those that come and go out of sight; the way it was laid, for a shunter's rake).
func _place_traffic(t: Dictionary) -> void:
	var nodes: Array = t["nodes"]
	var curve: Curve3D = t["curve"]
	var long := float(t["long"])
	var behind: Array = t["behind"]
	var back := float(t["way"]) < 0.0
	var run := float(t["run"])
	for k in range(nodes.size()):
		var node: Node3D = nodes[k]
		var off: float
		if bool(t["hides"]):
			off = run - float(behind[k])
			node.visible = off >= 0.0 and off <= long
			if back:
				off = long - off
		else:
			off = (long - run if back else float(behind.back()) + run) - float(behind[k])
		off = clampf(off, 0.0, long)
		var ahead := curve.sample_baked(minf(long, off + 1.0), true) - curve.sample_baked(maxf(0.0, off - 1.0), true)
		if back and bool(t["hides"]):
			ahead = -ahead
		node.position = curve.sample_baked(off, true)
		node.rotation.y = atan2(-ahead.x, -ahead.z)


## A line along `route` with each of its corners rounded off, from `lead` metres short of it to as
## far past it, or from just short of the middle of a leg that is less than two of those long.
static func rounded(route: Array, lead: float) -> Curve3D:
	var line := Curve3D.new()
	line.bake_interval = 0.5
	line.add_point(route[0])
	for k in range(1, route.size() - 1):
		var at: Vector3 = route[k]
		var back := (((route[k - 1] as Vector3) - at) * 0.49).limit_length(lead)
		var on := (((route[k + 1] as Vector3) - at) * 0.49).limit_length(lead)
		line.add_point(at + back, Vector3.ZERO, back * -0.55)
		line.add_point(at + on, on * -0.55)
	line.add_point(route[-1])
	return line


## A Frame's way from `from` along `route`, each corner of it cut across from LEAD short of it to as
## far past it, or from just short of the middle of a leg too short for that: a long Frame's nose and
## tail swing over no more of the ground beside its line than they must. A long leg has a point as far
## again along it, so that it stays straight (MovePath rounds a corner over a share of its legs).
static func wide(from: Vector3, route: Array) -> Array:
	var pts: Array = [from]
	pts.append_array(route)
	var out: Array = []
	for i in range(1, pts.size() - 1):
		var at: Vector3 = pts[i]
		var back: Vector3 = (pts[i - 1] as Vector3) - at
		var on: Vector3 = (pts[i + 1] as Vector3) - at
		if back.normalized().dot(on.normalized()) < -0.999:   # straight on
			out.append(at)
			continue
		if back.length() > 4.4 * LEAD:
			out.append(at + back.limit_length(2.0 * LEAD))
		out.append(at + (back * 0.45).limit_length(LEAD))
		out.append(at + (on * 0.45).limit_length(LEAD))
		if on.length() > 4.4 * LEAD:
			out.append(at + on.limit_length(2.0 * LEAD))
	out.append(pts[-1])
	return out


# ---------------------------------------------------------------- the crew and the wheels

## Those who go out along a route and back by it (`porter`, `runner`): each sets out when its wait
## is up, and one who waits where a closed way's Frame is coming (`in_way`) stays until it has passed.
func _tick_porters(delta: float) -> void:
	for p in _porters:
		var t: Tech = p["tech"]
		if t.moving:
			continue
		p["wait"] = float(p["wait"]) - delta
		if float(p["wait"]) > 0.0:
			continue
		var out: bool = p["out"]
		var route: Array = (p["route"] as Array).duplicate()
		if not out:
			route.reverse()
		route.remove_at(0)
		if in_way(t.position, PackedVector3Array(route)):
			continue
		t.carry(out and bool(p["carries"]))
		t.walk(route, str(p["job"]) if out else str(p["idle"]))
		if out:
			var toward: Variant = p["toward"]
			t.arrived = func() -> void:
				t.carry(false)
				if toward != null:
					t.face(toward)
		var wait: Vector2 = p["stays"] if out else p["rests"]
		p["out"] = not out
		p["wait"] = rng.randf_range(wait.x, wait.y)


func _tick_wheels(delta: float) -> void:
	for k in range(_wheels.size()):
		var w: Dictionary = _wheels[k]
		var node: Node3D = w["node"]
		w["goes"] = false
		if float(w["wait"]) > 0.0:
			if not in_way(node.position, _before(w)):
				w["wait"] = float(w["wait"]) - delta
				continue
			w["wait"] = 0.0   # stopped where a closed way's Frame is coming: it moves on, off it
		var route: PackedVector3Array = w["route"]
		var to := route[int(w["leg"])]
		var d := to - node.position
		var go := float(w["speed"]) * delta
		if d.length() <= go:
			node.position = to
			w["leg"] = (int(w["leg"]) + 1) % route.size()
			if int(w["leg"]) % 2 == 1:
				var stops: Vector2 = w["stops"]
				w["wait"] = 0.0 if debug else rng.randf_range(stops.x, stops.y)   # a stop at every second point
			continue
		var heading := d.normalized()
		w["heading"] = heading
		var ahead := _ground_ahead(w)
		if _gives_way(node.position, _before(w), PULLS_UP) or _foot_ahead(w, ahead) or _wheels_ahead(k, ahead):
			continue
		w["goes"] = true
		node.position += heading * go
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * PIVOT))
		_tick_tows(w)


## The points something on wheels (`w`, one of `_wheels`) has still to come to, in their order, once
## round its route.
static func _before(w: Dictionary) -> PackedVector3Array:
	var route: PackedVector3Array = w["route"]
	var leg := int(w["leg"])
	return route.slice(leg) + route.slice(0, leg)


## The ground `w` is about to cover: the stances (`_stance`) its body goes through over the next
## NOSE metres of its route, swinging round a corner as it does (`_tick_wheels`), and no further on
## than its next stop.
func _ground_ahead(w: Dictionary) -> Array:
	var node: Node3D = w["node"]
	var route: PackedVector3Array = w["route"]
	var at := node.position
	var yaw := node.rotation.y
	var leg := int(w["leg"])
	var left := NOSE
	var out: Array = []
	while left > 0.01:
		var d := route[leg] - at
		var run := d.length()
		var way := atan2(-d.x, -d.z)
		var step := minf(minf(left, run), 1.5 if absf(wrapf(way - yaw, -PI, PI)) < 0.1 else 0.25)   # a straight is covered by a few of them, a swing by many
		if run > 0.01:
			at += d / run * step
			yaw = lerp_angle(yaw, way, 1.0 - exp(-step / float(w["speed"]) * PIVOT))
			out.append(Transform2D(-yaw, Vector2(at.x, at.z)))
			left -= step
		if run - step < 0.01:
			leg = (leg + 1) % route.size()
			if leg % 2 == 1:
				break
	return out


## Whether something else on wheels, or what it tows, stands on the ground the `k`th of `_wheels` is
## about to cover (`ahead`: `_ground_ahead`), or within BESIDE of it: it waits there for that to move
## on, behind it on its own way or short of where it crosses. Where each waits on the other the first
## of them in `_wheels` goes on by, if it has SPARE to do it in; where it has not, the other does.
func _wheels_ahead(k: int, ahead: Array) -> bool:
	var w: Dictionary = _wheels[k]
	for j in range(_wheels.size()):
		var o: Dictionary = _wheels[j]
		if j == k or not _stands_on(o, w, ahead, BESIDE):
			continue
		if float(o["wait"]) <= 0.0 and not _stands_on(o, w, ahead, SPARE):
			var theirs := _ground_ahead(o)
			if _stands_on(w, o, theirs, BESIDE) and (k < j or _stands_on(w, o, theirs, SPARE)):
				continue
		return true
	return false


## Whether `o` (one of `_wheels`), or anything it tows, stands on the ground `w` is about to cover
## (`ahead`), or within `beside` metres of its body's sides there.
func _stands_on(o: Dictionary, w: Dictionary, ahead: Array, beside: float) -> bool:
	var from := (w["node"] as Node3D).position
	var print := ((w["prints"] as Array)[0] as Rect2).grow_individual(beside, 0.0, beside, 0.0)
	var things: Array = [o["node"]]
	things.append_array(o["tows"])
	for k in range(things.size()):
		var thing: Node3D = things[k]
		if absf(thing.position.y - from.y) > 1.0 or absf(thing.position.x - from.x) > FAR_WHEELS or absf(thing.position.z - from.z) > FAR_WHEELS:
			continue
		var stands := _stance(thing)
		for stance in ahead:
			if _overlap(stance, print, stands, (o["prints"] as Array)[k]):
				return true
	return false


## How a thing stands on the ground, from above: its place there and its turn.
static func _stance(node: Node3D) -> Transform2D:
	return Transform2D(-node.rotation.y, Vector2(node.position.x, node.position.z))


## Whether footprint `print` at stance `at` and footprint `other` at `by` overlap: no line along a
## side of either parts them.
static func _overlap(at: Transform2D, print: Rect2, by: Transform2D, other: Rect2) -> bool:
	return not _parts(at.affine_inverse() * by, print, other) and not _parts(by.affine_inverse() * at, other, print)


## Whether a line along a side of `print` parts it from `other`, which stands at `at` in its space.
static func _parts(at: Transform2D, print: Rect2, other: Rect2) -> bool:
	var half := other.size * 0.5
	var reach := (at.x * half.x).abs() + (at.y * half.y).abs() + print.size * 0.5
	var off := (at * other.get_center() - print.get_center()).abs()
	return off.x > reach.x or off.y > reach.y


## Where a thing on wheels stands on the ground in its own space: its body's bounds across (x) and
## along (y, its z).
static func _footprint(node: Node3D) -> Rect2:
	var body := node as MeshInstance3D
	if body == null or body.mesh == null:
		return Rect2(-0.5, -0.5, 1.0, 1.0)
	var b := body.get_aabb()
	return Rect2(b.position.x, b.position.z, b.size.x, b.size.z)


## How far `p` is off footprint `print` at stance `at`: less than nothing inside it.
static func clearance(p: Vector2, at: Transform2D, print: Rect2) -> float:
	var d := (p * at - print.get_center()).abs() - print.size * 0.5
	return d.max(Vector2.ZERO).length() if d.x > 0.0 or d.y > 0.0 else maxf(d.x, d.y)


## Whether something on wheels drives over `p`, or by it so near as to wait for whoever stands there.
func driven(p: Vector3) -> bool:
	return _wheels.any(func(w: Dictionary) -> bool:
		var route: PackedVector3Array = w["route"]
		for k in range(route.size()):
			if Geometry3D.get_closest_point_to_segment(p, route[k - 1], route[k]).distance_to(p) < DRIVEN:
				return true
		return false)


## Whether something on wheels (`w`, one of `_wheels`) waits for one of the crew: whoever stands or
## walks on the ground it is about to cover (`ahead`: `_ground_ahead`), and whoever is crossing
## before it (`_crosses`).
func _foot_ahead(w: Dictionary, ahead: Array) -> bool:
	var node: Node3D = w["node"]
	var print := ((w["prints"] as Array)[0] as Rect2).grow(PERSON)
	var from := node.position
	for k in range(_techs.size()):
		if absf(_stood[k].x - from.x) > FAR_CREW or absf(_stood[k].z - from.z) > FAR_CREW or absf(_stood[k].y - from.y) > 0.6:
			continue
		var one: Tech = _techs[k]
		if one.get_parent() != self:
			continue
		if _crosses(w, one):
			return true
		var on := Vector2(one.position.x, one.position.z)
		for stance in ahead:
			if print.has_point(on * (stance as Transform2D)):
				return true
	return false


## Whether `one` of the crew is crossing before `w`: walking before its nose as it faces, within
## BRAKE and within LANE of its sides, across its way or the way it goes (one coming at it head on
## goes round it). One beside its path whose own way would run into it is no one it waits for: that
## one stops for it to pass (`_way_on`). Nor is one stopped short of a closed way (`_yielding`)
## crossing anything.
func _crosses(w: Dictionary, one: Tech) -> bool:
	var node: Node3D = w["node"]
	var heading: Vector3 = w["heading"]
	if not one.moving or one.onward().dot(heading) < -ALONGSIDE or _yielding.has(one):
		return false
	var print: Rect2 = (w["prints"] as Array)[0]
	var local := Vector2(one.position.x, one.position.z) * _stance(node)
	if local.x < print.position.x - LANE or local.x > print.end.x + LANE or local.y > print.position.y or local.y < print.position.y - BRAKE:
		return false
	return (local.x > print.position.x - PERSON and local.x < print.end.x + PERSON) or not _runs_into(one, node, print)


## Whether `one` of the crew, walking on the way it is bound, would run into `node`'s footprint
## `print`, its own body (PERSON) round it, were the thing to stand where it is.
static func _runs_into(one: Tech, node: Node3D, print: Rect2) -> bool:
	var from := node.transform.affine_inverse() * one.position
	var way := node.transform.basis.inverse() * one.onward()
	var near := 0.0
	var far := INF
	for axis in [[from.x, way.x, print.position.x, print.end.x], [from.z, way.z, print.position.y, print.end.y]]:
		var at: float = axis[0]
		var go: float = axis[1]
		var lo := float(axis[2]) - PERSON
		var hi := float(axis[3]) + PERSON
		if absf(go) < 0.0001:
			if at < lo or at > hi:
				return false
			continue
		near = maxf(near, minf((lo - at) / go, (hi - at) / go))
		far = minf(far, maxf((lo - at) / go, (hi - at) / go))
	return near <= far


## The way one of the crew stopped short of a closed way steps to let something on wheels by that
## is about to drive over where it stands: square off that one's way to the nearer side of it, or
## to the other where the nearer is on the closed way. Nowhere (Vector3.ZERO) where nothing is.
func _off_path(one: Tech) -> Vector3:
	var at := Vector2(one.position.x, one.position.z)
	for w in _wheels:
		var node: Node3D = w["node"]
		if float(w["wait"]) > 0.0 or absf(node.position.x - at.x) > FAR_CREW or absf(node.position.z - at.y) > FAR_CREW or absf(node.position.y - one.position.y) > 0.6:
			continue
		var print := ((w["prints"] as Array)[0] as Rect2).grow(PERSON + SPARE)
		for stance in _ground_ahead(w):
			var on := at * (stance as Transform2D)
			if not print.has_point(on):
				continue
			var off := on.x - print.get_center().x
			var way := (stance as Transform2D).x * (1.0 if off >= 0.0 else -1.0)
			var clear := at + way * (print.size.x * 0.5 - absf(off))
			if _in_corridor(Vector3(clear.x, 0.0, clear.y)):
				way = -way
			return Vector3(way.x, 0.0, way.y)
	return Vector3.ZERO


## The way `one` of the crew goes on now to go `along`, over the ground: that, or turned aside from
## it as little as takes it by whoever and whatever is before it (`_blocked`), on the one side
## (Tech.side) until it is by. Where two walk across each other's ways the one who comes to the
## crossing first goes on (`_goes_first`), and the other round behind it. Nowhere (Vector3.ZERO)
## where it waits: for something driving across its way to pass, within STEP_CLEAR of its next step,
## or for a way round to open.
func _way_on(one: Tech, along: Vector3) -> Vector3:
	var at := Vector2(one.position.x, one.position.z)
	var bound := Vector2(one.bound().x, one.bound().z)
	var way := Vector2(along.x, along.z)
	var bodies: Array = []   # what is about it on wheels: each [its stance, its footprint]
	for w in _wheels:
		if absf((w["node"] as Node3D).position.y - one.position.y) > 0.6:
			continue
		var heading: Vector3 = w["heading"]
		var across := bool(w["goes"]) and absf(way.dot(Vector2(heading.x, heading.z))) <= ALONGSIDE
		var things: Array = [w["node"]]
		things.append_array(w["tows"])
		for k in range(things.size()):
			var thing: Node3D = things[k]
			if absf(thing.position.x - at.x) > FAR_CREW or absf(thing.position.z - at.y) > FAR_CREW:
				continue
			var stands := _stance(thing)
			var print: Rect2 = (w["prints"] as Array)[k]
			if across and clearance(at + way * STEP, stands, print) < STEP_CLEAR:
				return Vector3.ZERO
			bodies.append([stands, print])
	var others: Array = []   # and who: each [where it is from here, how it walks, how far from it to keep]
	var reach := LOOK * 2.0 * Tech.BRISK_SPEED + SHOULDER
	var ahead := false   # whether it is ahead of those still to come in the crew's own order, which settles a tie
	for k in range(_techs.size()):
		var off := Vector2(_stood[k].x - at.x, _stood[k].z - at.y)
		if absf(off.x) > reach or absf(off.y) > reach or absf(_stood[k].y - one.position.y) > 0.6:
			continue
		var other: Tech = _techs[k]
		if other == one:
			ahead = true
		if other == one or other.get_parent() != self:
			continue
		var walks := other.moving and not other.held
		var goes := other.onward() * other.speed if walks else Vector3.ZERO
		if walks and _goes_first(one, way, off, other, Vector2(goes.x, goes.z), ahead):
			continue
		others.append([off, Vector2(goes.x, goes.z), SHOULDER if walks else clampf(off.distance_to(bound) - 0.01, PERSON, SHOULDER)])   # one who stands by where it is going it comes as near as that is
	var far := minf(one.speed * LOOK, bound.length())
	var side := one.side
	if side == 0:
		for other in others:
			if _blocked(at, way, far, one.speed, [], [other]):
				side = -roundi(way.cross((other[1] as Vector2).normalized()))
				break
	for turn in TURNS[side]:
		var to := way.rotated(turn)
		if not _blocked(at, to, far, one.speed, bodies, others):
			one.side = int(signf(turn))
			return Vector3(to.x, 0.0, to.y)
	return Vector3.ZERO


## Whether `one` of the crew, going `way`, comes before `other`, `off` from it and going `goes`, to
## where their ways cross, or with it there and `ahead` of it in the crew's order; nobody does where
## those run together, or where the two are all but there.
static func _goes_first(one: Tech, way: Vector2, off: Vector2, other: Tech, goes: Vector2, ahead: bool) -> bool:
	var to := goes.normalized()
	var across := way.cross(to)
	if absf(across) < 0.5 or off.length() < 1.5 * SHOULDER:
		return false
	var sooner := (off.cross(way) / other.speed - off.cross(to) / one.speed) / across
	return sooner > 0.1 or (sooner > -0.1 and ahead)


## Whether walking on from `at` along `way`, `far` metres at `speed`, comes within PERSON of any of
## `bodies` or as near any of `others` as that is to be kept from (`_way_on`), and nearer than it is now.
static func _blocked(at: Vector2, way: Vector2, far: float, speed: float, bodies: Array, others: Array) -> bool:
	for body in bodies:
		var now := clearance(at, body[0], body[1])
		if now > far + PERSON:
			continue
		for step in [0.25, 1.0, far]:
			var then := clearance(at + way * minf(step, far), body[0], body[1])
			if then < PERSON and then < now:
				return true
	for other in others:
		var off: Vector2 = other[0]
		var closing: Vector2 = way * speed - (other[1] as Vector2)
		var nearest := clampf(off.dot(closing) / maxf(closing.length_squared(), 0.0001), 0.0, far / speed)
		var by := (off - closing * nearest).length()
		if by < float(other[2]) and by < off.length() - 0.001:
			return true
	return false


## What `w` tows: each along the way its tug has come, a hitch behind the one ahead.
func _tick_tows(w: Dictionary) -> void:
	var tows: Array = w["tows"]
	if tows.is_empty():
		return
	var lead: Node3D = w["node"]
	var trail: Array = w["trail"]
	if (trail[0] as Vector3).distance_to(lead.position) > 0.2:
		trail.push_front(lead.position)
		trail.pop_back()
	var hitch := float(w["hitch"])
	var want := hitch
	var along := 0.0
	var from := lead.position
	var ahead := lead.position
	var k := 0
	for p in trail:
		var span := from.distance_to(p)
		while k < tows.size() and along + span >= want:
			var tow: Node3D = tows[k]
			tow.position = from.lerp(p, (want - along) / maxf(span, 1e-4))
			var d := ahead - tow.position
			if d.length_squared() > 1e-4:
				tow.rotation.y = atan2(-d.x, -d.z)
			ahead = tow.position
			want += hitch
			k += 1
		along += span
		from = p


## The nearest marshal with nothing on, called out to `spot`; none where every one is out.
func _call(spot: Vector3) -> Dictionary:
	var best := {}
	for m in _marshals:
		if bool(m["busy"]):
			continue
		if best.is_empty() or (m["tech"] as Tech).position.distance_to(spot) < (best["tech"] as Tech).position.distance_to(spot):
			best = m
	if not best.is_empty():
		best["busy"] = true
		var t: Tech = best["tech"]
		t.walk(_way_to(t.position, spot), "stand", Tech.BRISK_SPEED)
	return best


## A marshal's work done: back to the post.
func _release(m: Dictionary) -> void:
	if m.is_empty() or not bool(m["busy"]):
		return
	m["busy"] = false
	var t: Tech = m["tech"]
	t.walk(_way_to(t.position, m["home"]), "stand")


## The way on foot across the place from `from` to `to`, round what stands in it: `_feet`, and every
## Frame and its kit.
func _way_to(from: Vector3, to: Vector3) -> Array:
	var way := way_past(Vector2(from.x, from.z), Vector2(to.x, to.z), _feet).map(func(p: Vector2) -> Vector3: return Vector3(p.x, to.y, p.y))
	for f in _frames:
		var on: Array = []
		var at := from
		for p in way:
			on.append_array((f["works"] as StagingWorks).way_round(at, p))
			at = p
		way = on
	return way


## The way on foot over the ground from `from` to `to`, its end the last of it: straight where that
## is clear, and the shortest way round the corners of `solids` (the ground that things cover, a
## Rect2 each), ROOM off them, where it is not. Whoever stands nearer to one of them than that comes
## and goes as near as that, and whoever is on one walks out from there.
static func way_past(from: Vector2, to: Vector2, solids: Array) -> Array:
	var ways := AStar2D.new()
	ways.add_point(0, from)
	ways.add_point(1, to)
	var bars: Array = []   # what it does not go through: a box each, for the test
	for r in solids:
		var over: Rect2 = r
		var room := minf(ROOM, minf(clearance(from, Transform2D.IDENTITY, over), clearance(to, Transform2D.IDENTITY, over)))
		if room <= 0.0:
			continue
		var bar := over.grow(room - 0.05)
		bars.append(AABB(Vector3(bar.position.x, -1.0, bar.position.y), Vector3(bar.size.x, 2.0, bar.size.y)))
		var past := over.grow(ROOM)
		for corner in [past.position, Vector2(past.end.x, past.position.y), past.end, Vector2(past.position.x, past.end.y)]:
			ways.add_point(ways.get_point_count(), corner)
	var open := func(i: int, k: int) -> bool:
		var a := ways.get_point_position(i)
		var z := ways.get_point_position(k)
		return not bars.any(func(bar: AABB) -> bool: return bar.intersects_segment(Vector3(a.x, 0.0, a.y), Vector3(z.x, 0.0, z.y)) != null)
	if open.call(0, 1):
		return [to]
	for i in range(ways.get_point_count()):
		for k in range(i):
			if open.call(i, k):
				ways.connect_points(k, i)
	var way := Array(ways.get_point_path(0, 1)).slice(1)
	return way if not way.is_empty() else [to]


## Whether a marshal called to `spot` has got there; true where there was none to call.
func _on_spot(m: Dictionary, spot: Vector3) -> bool:
	return m.is_empty() or (not (m["tech"] as Tech).moving and (m["tech"] as Tech).position.distance_to(spot) < 0.6)


func _signal(m: Dictionary, job: String, at: Vector3) -> void:
	if m.is_empty():
		return
	var t: Tech = m["tech"]
	if not t.moving:
		if t.job != job:
			t.stand(job)
		t.face(at)


# ---------------------------------------------------------------- the Frames

## The Frames in the place are `frames` now (as `setup`'s): the ones that stood there leave it and
## these stand on sites of their own, the place as it was.
func show_frames(frames: Array) -> void:
	for f in _frames:
		if f["works"] != null:
			(f["works"] as StagingWorks).free_all()
		if f["trailer"] != null:
			(f["trailer"] as Node).queue_free()
		(f["actor"] as Node).queue_free()
	_frames = []
	for s in _sites:
		s["holder"] = -1
	for p in _pads:
		p["holder"] = -1
	for m in [_errand.get("marshal", {}), _flight.get("marshal", {})]:
		_release(m)
	_errand = {}
	_called = -1
	_flight = {}
	_corridor = PackedVector2Array()
	_build_frames(frames)
	if _camera != null and not _fixed:
		_frame_view()


func _build_frames(frames: Array) -> void:
	for f in frames:
		if _frames.size() >= MAX_FRAMES:
			break
		var actor := FrameActor.make(db, str(f.get("chassis", "")), f.get("plan", []), f.get("paint", {}), int(f.get("uid", _frames.size())), "map", YardKit.YARD_BULK_M)
		if actor == null:
			continue
		actor.rig.idles = false
		add_child(actor)
		_frames.append({"actor": actor, "site": {}, "shop": bool(f.get("shop", false)), "job": "rest", "works": null, "trailer": null, "rest": 0.0})
	# The pads are the flyers' that are out of the shop, in their order, while another Frame is
	# left to stand on the first site, which every view is taken of; the rest take the sites in
	# their order, the largest first.
	var order: Array = range(_frames.size())
	for p in _pads:
		if order.size() < 2:
			break
		for i in order:
			if (_frames[i]["actor"] as FrameActor).flyer and not bool(_frames[i]["shop"]):
				_stand(i, p, "flight")
				order.erase(i)
				break
	order.sort_custom(func(a: int, b: int) -> bool: return _bulk(a) > _bulk(b) or (_bulk(a) == _bulk(b) and a < b))
	var jobs: Array = place.jobs()
	var turn := rng.randi_range(0, jobs.size() - 1)
	var fit := 0
	for i in order:
		if not bool(_frames[i]["shop"]):
			fit += 1
	var worked := int(ceil(pace("worked") * fit))
	var k := 0
	for i in order:
		if k >= _sites.size():
			break
		var job := "rest"
		if bool(_frames[i]["shop"]):
			job = "repair"
		elif worked > 0:
			job = jobs[turn % jobs.size()]
			turn += 1
			worked -= 1
		_stand(i, _sites[k], job)
		k += 1
	for i in range(_frames.size() - 1, -1, -1):   # one that found no site leaves
		if (_frames[i]["site"] as Dictionary).is_empty():
			(_frames[i]["actor"] as Node).queue_free()
			_frames.remove_at(i)
			for s in _sites + _pads:
				if int(s["holder"]) > i:
					s["holder"] = int(s["holder"]) - 1
	_stand_work_light()
	_open_scene()


## A work light on a stand by the first site's Frame, off the corner of its nose its kit is not
## on, its head as high as the Frame's shoulder: the site's tower stands astern of the Frame, so
## after dark this is what lights the side of it the views are taken of. Its light is one of the
## place's six with no beam (`flood`); by day it stands there dark.
func _stand_work_light() -> void:
	if _work_light != null:
		if _work_light.has_meta("lit"):
			_omnis -= 1
		_work_light.queue_free()
		_work_light = null
	if _sites.is_empty() or int(_sites[0]["holder"]) < 0:
		return
	var h := hero()
	var size: Vector2 = h["size"]
	var at: Vector3 = h["at"]
	var foot := StagingSet.by(at, float(h["yaw"]), -float(h["kit"]) * minf(size.x * 0.5 + WORK_LIGHT.x, SITE.x * 0.5 - 0.6), minf(size.y * 0.5 + WORK_LIGHT.y, SITE.y * 0.5 - 1.0))
	var head := clampf(float(h["top"]) * 0.6, 3.6, 8.0)
	var to := at - foot
	_work_light = Node3D.new()
	_work_light.position = foot
	_work_light.rotation.y = atan2(-to.x, -to.z)
	add_child(_work_light)
	var b := YardKit.Batch.new()
	var dark := YardKit.skin("gate_dark")
	b.box(Vector3(1.5, 0.5, 1.1), Vector3(0.0, 0.55, 0.0), YardKit.skin("badger_plate", Color(1.9, 1.45, 0.35), 1.6))   # its cart
	for x in [-0.6, 0.6]:
		b.cyl(0.3, 0.3, 0.22, 8, Vector3(x, 0.3, 0.0), dark, Vector3(0.0, 0.0, PI * 0.5))
	for side in [-1.0, 1.0]:   # its outriggers
		b.box(Vector3(0.1, 0.1, 1.9), Vector3(side * 0.8, 0.16, 0.0), dark, Vector3(0.0, side * 0.6, 0.0))
	b.box(Vector3(0.16, head - 0.8, 0.16), Vector3(0.0, 0.8 + (head - 0.8) * 0.5, 0.0), dark)
	b.box(Vector3(2.5, 0.12, 0.12), Vector3(0.0, head, 0.0), dark)
	for x in [-0.85, 0.0, 0.85]:
		b.box(Vector3(0.7, 0.5, 0.14), Vector3(x, head, -0.1), dark)
		b.box(Vector3(0.6, 0.4, 0.06), Vector3(x, head, -0.19), lit(Color("fff1d0"), 3.4))
	b.build(_work_light)
	var k := light("lamps")
	if k <= 0.0:
		return
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, head, -1.2)
	lamp.light_color = Color("ffe6bc")
	lamp.light_energy = 4.0 * k
	lamp.omni_range = maxf(26.0, 2.2 * maxf(maxf(size.x, size.y), float(h["top"])))
	lamp.omni_attenuation = 0.6
	_work_light.add_child(lamp)
	_work_light.set_meta("lit", true)
	_omnis += 1


func _bulk(i: int) -> float:
	var e: Vector3 = (_frames[i]["actor"] as FrameActor).extent
	return e.x * e.y * e.z


## Frame `i` stands on `where` (a site, or the pad) stood down, a flyer on a cradle trailer built
## to it, with the crew's work of `job` about it.
func _stand(i: int, where: Dictionary, job: String) -> void:
	var f: Dictionary = _frames[i]
	var actor: FrameActor = f["actor"]
	var at: Vector3 = where["at"]
	var rest := 0.0
	var base := Vector2.ZERO
	if actor.flyer:
		var built := _cradle(actor)
		var trailer: Node3D = built[0]
		rest = float(built[1])
		base = built[2]
		trailer.position = at
		trailer.rotation.y = float(where["yaw"])
		add_child(trailer)
		f["trailer"] = trailer
	actor.put(at + Vector3(0.0, rest, 0.0), float(where["yaw"]))
	actor.stand_down(true)
	where["holder"] = i
	f["site"] = where
	f["job"] = job
	f["rest"] = rest
	f["works"] = StagingWorks.make(self, actor, where, job, _goes(f), rest, base)


## A flyer's cradle trailer, built to its belly: [the trailer, the height its lowest point rests
## at over the ground, half the trailer's own size across and along].
func _cradle(actor: FrameActor) -> Array:
	var long := clampf(actor.extent.z * 0.8, 5.0, 15.0)
	var wide := clampf(actor.extent.x * 0.34, 2.6, 4.4)
	var pad := wide * 0.8
	var bellies: Array = []
	var least := INF
	for along in [long * 0.28, -long * 0.28]:
		var belly := actor.belly(0.0, along, Vector2(pad * 0.5, 0.3))
		if belly < INF:
			bellies.append([along, belly])
			least = minf(least, belly)
	if bellies.is_empty():   # nothing of it over either saddle: one under its middle
		bellies.append([0.0, 0.0])
		least = 0.0
	var rest := YardWheels.DECK + maxf(0.15, 0.5 - least)   # its lowest point clear of the deck, its lowest saddle half a metre off it
	var saddles: Array = []
	for bl in bellies:
		saddles.append([bl[0], rest + float(bl[1]), pad])
	return [YardWheels.cradle(long, wide, saddles), rest, Vector2(wide * 0.5, long * 0.5 + 1.2)]


## How the scene opens: now and then with a Frame already gone into the great bay and soon to come
## out, or with the pad's flyer already up.
func _open_scene() -> void:
	_errand_wait = 3.0 if debug else rng.randf_range(12.0, 45.0)
	var going := _errand_frames()
	if not going.is_empty() and (debug or rng.randf() < 0.35):
		var i: int = going[rng.randi_range(0, going.size() - 1)]
		var f: Dictionary = _frames[i]
		var actor: FrameActor = f["actor"]
		var way: Array = f["site"]["way"]
		var into := (way[way.size() - 1] as Vector3) - (way[way.size() - 2] as Vector3)
		actor.put(way[way.size() - 1], atan2(-into.x, -into.z))
		(f["works"] as StagingWorks).stand_clear(true)
		_errand = {"frame": i, "phase": "away", "t": 0.0, "away": 2.0 if debug else rng.randf_range(4.0, 20.0), "marshal": {}, "spot": _spot(f["site"])}
		_called = i
	if not _pad.is_empty() and int(_pad["holder"]) >= 0:
		var up := debug or rng.randf() < 0.35
		_flight = {"frame": int(_pad["holder"]), "phase": "gone" if up else "down", "t": 0.0, "passes": rng.randi_range(1, 2), "marshal": {},
			"wait": (2.0 if debug else rng.randf_range(3.0, 12.0)) if up else (4.0 if debug else rng.randf_range(10.0, 40.0)),
			"spot": _pad_spot(_pad)}
		if up:
			(_frames[int(_pad["holder"])]["actor"] as FrameActor).visible = false
			(_frames[int(_pad["holder"])]["actor"] as FrameActor).stand_up()
			(_frames[int(_pad["holder"])]["works"] as StagingWorks).stand_clear(true)


## The way a thing facing `yaw` looks, along the ground.
static func _ahead(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Whether one of `_frames` may taxi out: on the ground, out of the shop, and never the one on the
## first site, which every view of a setting is taken of.
func _goes(f: Dictionary) -> bool:
	return not (f["actor"] as FrameActor).flyer and not bool(f["shop"]) and not (f["site"] as Dictionary).get("way", []).is_empty() and not is_same(f["site"], _sites[0])


func _errand_frames() -> Array:
	return range(_frames.size()).filter(func(i: int) -> bool: return _goes(_frames[i]))


## Where a marshal stands to wave a Frame off `where` and back onto it: past the line it leaves
## its site onto, as far past it along the Frame's way out as stands SPOT_PAST clear of the line
## however the way meets it, and off to the side the Frame turns from.
func _spot(where: Dictionary) -> Vector3:
	if where.has("spot"):
		return where["spot"]
	var way: Array = where["way"]
	var entry: Vector3 = way[0]
	var out := (entry - (where["at"] as Vector3)).normalized()
	var turned := ((way[1] as Vector3) - entry).normalized() if way.size() > 1 else Vector3.ZERO
	var square := maxf(0.5, absf(out.cross(turned).y))   # 1 where its way out meets the line square on
	return entry + out * (SPOT_PAST / square) - turned * 2.5


func _next(e: Dictionary, phase: String) -> void:
	e["phase"] = phase
	e["t"] = 0.0


## The Frame taxiing out of the scene or back into it: one at a time, called when the wait is up,
## and never the one that went last while another may go.
func _tick_errand(delta: float) -> void:
	if _errand.is_empty():
		_errand_wait -= delta
		if _errand_wait > 0.0:
			return
		_errand_wait = 4.0   # no one to send: ask again soon
		var going := _errand_frames()
		if going.is_empty():
			return
		if going.size() > 1:
			going.erase(_called)
		var pick: int = going[rng.randi_range(0, going.size() - 1)]
		_called = pick
		var where: Dictionary = _frames[pick]["site"]
		(_frames[pick]["works"] as StagingWorks).stand_clear()
		_errand = {"frame": pick, "phase": "call", "t": 0.0, "spot": _spot(where), "marshal": _call(_spot(where)), "away": 0.0}
		return
	var e := _errand
	var f: Dictionary = _frames[int(e["frame"])]
	var actor: FrameActor = f["actor"]
	var site: Dictionary = f["site"]
	var works: StagingWorks = f["works"]
	var marshal: Dictionary = e["marshal"]
	var spot: Vector3 = e["spot"]
	e["t"] = float(e["t"]) + delta
	var t := float(e["t"])
	match str(e["phase"]):
		"call":   # its crew stand clear and a marshal comes out to it
			if (works.stood_clear() and _on_spot(marshal, spot)) or t > 45.0:
				actor.stand_up()
				_next(e, "up")
		"up":     # it comes up and is held until its way is clear; then the marshal waves it off
			_signal(marshal, "stand", actor.position)
			if actor.settled() and t > FrameActor.POWER_S + 1.5 and (_way_clear() or t > HOLD_MOST):
				_signal(marshal, "wave", actor.position)
				actor.walk(wide(actor.position, site["way"]))
				_next(e, "out")
		"out":    # across its site, onto the line and away into the great bay
			_signal(marshal, "wave" if actor.position.distance_to(site["at"]) < SITE.y else "stand", actor.position)
			if not actor.moving:
				actor.stand_down()
				_release(marshal)
				e["marshal"] = {}
				e["away"] = 2.0 if debug else rng.randf_range(AWAY.x, AWAY.y)
				_next(e, "away")
		"away":   # gone; then it comes up again where it stands and a marshal goes out to its site
			if t > float(e["away"]):
				actor.stand_up()
				e["marshal"] = _call(spot)
				_next(e, "back")
		"back":   # held in the bay until its way back is clear and its marshal is out
			if actor.settled() and t > FrameActor.POWER_S + 1.0 and ((_on_spot(marshal, spot) and _way_clear()) or t > HOLD_MOST):
				actor.walk(wide(actor.position, _way_back(site)))
				_next(e, "in")
		"in":     # out of the bay and back along the line, waved onto its site as it nears and halted on it
			_signal(marshal, "wave" if actor.position.distance_to(site["at"]) < 46.0 else "stand", actor.position)
			if not actor.moving:
				_signal(marshal, "halt", actor.position)
				actor.turn_to(float(site["yaw"]))
				_next(e, "turn")
		"turn":   # round to face the way it stood
			if t > 2.6:
				_release(marshal)
			if t > 1.0 and absf(wrapf(actor.yaw() - float(site["yaw"]), -PI, PI)) < 0.01:
				actor.stand_down()
				_next(e, "down")
		"down":   # stood down; its crew come back to it
			if actor.settled():
				_release(marshal)
				works.resume()
				_errand = {}
				_errand_wait = 2.0 if debug else rng.randf_range(BETWEEN.x, BETWEEN.y)


## Where a pad's marshal stands to wave its flyer up and down: off its nose.
func _pad_spot(p: Dictionary) -> Vector3:
	return (p["at"] as Vector3) + _ahead(float(p["yaw"])) * (SITE.y * 0.5 + 6.0)


## The pad the next flight is from: the next one after `p` that holds a flyer, round again to `p`.
func _next_pad(p: Dictionary) -> Dictionary:
	var at := _pads.find(p)
	for k in range(1, _pads.size() + 1):
		var q: Dictionary = _pads[(at + k) % _pads.size()]
		if int(q["holder"]) >= 0:
			return q
	return p


## The flyer whose turn it is: on its trailer between flights; then up, off along its pad's
## bearing and out of sight, back over the place in a pass or two, and in the way it went off,
## turning about as it comes down on its trailer. The next flight is the next pad's flyer's.
func _tick_flight(delta: float) -> void:
	if _flight.is_empty():
		return
	var e := _flight
	var f: Dictionary = _frames[int(e["frame"])]
	var actor: FrameActor = f["actor"]
	var works: StagingWorks = f["works"]
	var marshal: Dictionary = e["marshal"]
	var spot: Vector3 = e["spot"]
	var pad_of: Dictionary = f["site"]
	var rest: Vector3 = (pad_of["at"] as Vector3) + Vector3(0.0, float(f["rest"]), 0.0)
	var yaw := float(pad_of["yaw"])
	e["t"] = float(e["t"]) + delta
	var t := float(e["t"])
	match str(e["phase"]):
		"down":
			if t > float(e["wait"]):
				works.stand_clear()
				e["marshal"] = _call(spot)
				_next(e, "call")
		"call":
			if (works.stood_clear() and _on_spot(marshal, spot)) or t > 45.0:
				actor.stand_up()
				_next(e, "up")
		"up":
			_signal(marshal, "wave", actor.position)
			if actor.settled() and t > FrameActor.POWER_S + 2.0:
				var out := _ahead(float(pad_of["out"]))
				var side := out.cross(Vector3.UP)
				actor.fly([rest + Vector3(0.0, 15.0, 0.0), rest + Vector3(0.0, 24.0, 0.0) + out * 50.0, rest + Vector3(0.0, 55.0, 0.0) + out * 200.0 + side * 30.0,
					rest + Vector3(0.0, 100.0, 0.0) + out * FLY_OUT], FLY_SPEED)
				_next(e, "lift")
		"lift":
			_signal(marshal, "stand", actor.position)
			if t > 14.0:
				_release(marshal)
				e["marshal"] = {}
			if not actor.moving:
				_gone(e, actor)
		"gone":
			if t > float(e["wait"]):
				actor.visible = true
				if int(e["passes"]) > 0:
					e["passes"] = int(e["passes"]) - 1
					_pass(actor)
					e.erase("was")
					_next(e, "pass")
				else:
					var out := _ahead(float(pad_of["out"]))
					actor.put(rest + out * FLY_OUT + Vector3(0.0, 80.0, 0.0), atan2(out.x, out.z))
					actor.fly([rest + out * 220.0 + Vector3(0.0, 44.0, 0.0), rest + out * 70.0 + Vector3(0.0, 22.0, 0.0), rest + Vector3(0.0, 13.0, 0.0), rest], FLY_SPEED, true, FLY_SPEED, yaw)
					e["marshal"] = _call(spot)
					_next(e, "land")
		"pass":
			_strafe(e, actor, delta)
			if not actor.moving:
				_gone(e, actor)
		"land":
			_signal(marshal, "wave" if actor.position.distance_to(rest) > 3.0 else "halt", actor.position)
			if not actor.moving:
				actor.put(rest, yaw)
				actor.stand_down()
				_next(e, "settle")
		"settle":
			_signal(marshal, "halt", actor.position)
			if actor.settled() and t > 2.5:
				_release(marshal)
				e["marshal"] = {}
				works.resume()
				e["wait"] = 4.0 if debug else rng.randf_range(GROUNDED.x, GROUNDED.y)
				e["passes"] = rng.randi_range(1, 2)
				var turn := _next_pad(pad_of)
				e["frame"] = int(turn["holder"])
				e["spot"] = _pad_spot(turn)
				_next(e, "down")


func _gone(e: Dictionary, actor: FrameActor) -> void:
	actor.visible = false
	e["wait"] = 2.0 if debug else rng.randf_range(GONE.x, GONE.y)
	_next(e, "gone")


## A pass: in from out of sight, low over the place by the way the setting lays it
## (StagingSet.pass_way) for a point beyond what the lens looks at, and off out of sight again,
## either way round.
func _pass(actor: FrameActor) -> void:
	var look := _aim - _eye
	var beyond: Vector2 = LENS[view]["over"]
	var over := Vector3(_aim.x, rng.randf_range(30.0, 46.0), _aim.z) + Vector3(look.x, 0.0, look.z).normalized() * rng.randf_range(beyond.x, beyond.y)
	var way: Array = place.pass_way(over)
	if rng.randf() < 0.5:
		way.reverse()
	var heading: Vector3 = (way[1] as Vector3) - (way[0] as Vector3)
	actor.put(way[0], atan2(-heading.x, -heading.z))
	actor.fly(way.slice(1), FLY_SPEED, false, FLY_SPEED)


## The pad's flyer on a pass, where the setting has a range under it to fire into
## (StagingSet.strafe): bursts from one of its guns that shoots straight at what it flies over, a
## breath apart.
func _strafe(e: Dictionary, actor: FrameActor, delta: float) -> void:
	var was: Vector3 = e.get("was", actor.position)
	e["was"] = actor.position
	e["burst"] = float(e.get("burst", 0.0)) - delta
	if float(e["burst"]) > 0.0 or delta <= 0.0:
		return
	var guns := actor.guns.filter(func(g: Dictionary) -> bool: return int(g["kind"]) != ShotTrail.ARC)
	if guns.is_empty():
		return
	var aim := place.strafe(actor.position, (actor.position - was) / delta)
	if aim.is_empty():
		return
	var gun: Dictionary = guns[rng.randi_range(0, guns.size() - 1)]
	var rounds := rng.randi_range(StagingWorks.ROUNDS.x, StagingWorks.ROUNDS.y) if int(gun["kind"]) == ShotTrail.TRACER else 1
	for k in range(rounds):
		actor.fire(gun, k * StagingWorks.ROUND_GAP)
		place.shot(actor.muzzle(gun), aim, int(gun["kind"]), gun["colour"], k * StagingWorks.ROUND_GAP)
	e["burst"] = rng.randf_range(0.3, 0.6)


## A site's way back from the great bay: its way out the other way round, and onto the site.
static func _way_back(site: Dictionary) -> Array:
	var back: Array = (site["way"] as Array).duplicate()
	back.reverse()
	back.remove_at(0)
	back.append(site["at"])
	return back


## The points of the way from `from` along `route`, WAY_STEP apart.
static func _way_points(from: Vector3, route: Array) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(from.x, from.z)])
	var last := from
	for p in route:
		var to: Vector3 = p
		var steps := maxi(1, int(ceil(last.distance_to(to) / WAY_STEP)))
		for k in range(1, steps + 1):
			var at := last.lerp(to, float(k) / steps)
			out.append(Vector2(at.x, at.z))
		last = to
	return out


## The way the Frame called now has still to go, closed from its call until it is through: off its
## site, along its line and into the great bay, or back out and onto its site; what it has passed
## is open again behind it. Whatever goes along a closed way keeps off all of it, and whatever
## crosses it keeps off the part of it the Frame would come to while one walked across it, its reach
## and CROSS_SPARE more (only its own reach while it is still being called, stood down), and crosses
## further on (`_gives_way`); what was on it as it closed goes on and off it, and the Frame holds
## until it is clear (`_way_clear`): nothing meets one head-on on its line, and nothing crosses before it.
func _tick_corridor() -> void:
	_corridor = PackedVector2Array()
	_corridor_near = 0
	if _errand.is_empty():
		return
	var f: Dictionary = _frames[int(_errand["frame"])]
	var actor: FrameActor = f["actor"]
	match str(_errand["phase"]):
		"call", "up":
			_corridor = _way_points(actor.position, wide(actor.position, f["site"]["way"]))
		"back":
			_corridor = _way_points(actor.position, wide(actor.position, _way_back(f["site"])))
		"out", "in":
			_corridor = actor.way_ahead()
	_corridor_r = actor.radius() + WAY_CLEAR
	var near := 0.0
	if str(_errand["phase"]) != "call":
		near = actor.cruise * 2.0 * _corridor_r / Tech.WALK_SPEED + _corridor_r + CROSS_SPARE
	_corridor_near = _corridor.size()
	var run := 0.0
	for k in range(1, _corridor.size()):
		run += _corridor[k].distance_to(_corridor[k - 1])
		if run > near:
			_corridor_near = k
			break


## Whether `p` is on the closed way: anywhere on it, or (`near`) where whatever crosses it waits.
func _in_corridor(p: Vector3, near: bool = false) -> bool:
	for k in range(mini(_corridor_near, _corridor.size()) if near else _corridor.size()):
		if Vector2(p.x, p.z).distance_to(_corridor[k]) < _corridor_r:
			return true
	return false


## Whether what goes on from `p` by `way` (the points it has still to come to) goes along the closed
## way, not across it: along it where it is nearest, still on it after further than any crossing of
## it runs (by a bend in either, where the one runs on along the other), or no further than on it.
func _along(p: Vector3, way: PackedVector3Array) -> bool:
	var at := Vector2(p.x, p.z)
	var best := 0
	for k in range(1, _corridor.size()):
		if at.distance_squared_to(_corridor[k]) < at.distance_squared_to(_corridor[best]):
			best = k
	var line := (_corridor[mini(best + 1, _corridor.size() - 1)] - _corridor[maxi(best - 1, 0)]).normalized()
	if way.is_empty() or line == Vector2.ZERO or absf(line.dot((Vector2(way[0].x, way[0].z) - at).normalized())) > CROSSING:
		return true
	var left := 2.0 * _corridor_r / sqrt(1.0 - CROSSING * CROSSING)   # the furthest a crossing runs on the way
	for point in way:
		var to := Vector2(point.x, point.z)
		while at != to:
			var go := minf(_corridor_r * 0.5, at.distance_to(to))
			at = at.move_toward(to, go)
			left -= go
			if left <= 0.0:
				return true
			if not _in_corridor(Vector3(at.x, 0.0, at.y)):
				return false
	return true


## Whether a thing at `at` that goes on by `way` (the points it has still to come to) is in the way
## of the closed way's Frame: on the way where whatever crosses it waits, or anywhere on it going
## along it.
func in_way(at: Vector3, way: PackedVector3Array) -> bool:
	return not _corridor.is_empty() and (_in_corridor(at, true) or (_in_corridor(at) and _along(at, way)))


## Whether going on `by` metres from `from` along `way` (the points it has still to come to) would
## put a thing in the closed way's Frame's way (`in_way`) from off the way. One already on it goes
## on and off.
func _gives_way(from: Vector3, way: PackedVector3Array, by: float) -> bool:
	if _corridor.is_empty() or _in_corridor(from):
		return false
	var at := from
	for k in range(way.size()):
		var far := at.distance_to(way[k])
		if far > by:
			return in_way(at.move_toward(way[k], by), way.slice(k))
		at = way[k]
		by -= far
	return in_way(at, PackedVector3Array())


## Whether nothing that drives or walks is in the way of the closed way's Frame (`in_way`): what
## a Frame come up is held for. Its own marshal, walking out to wave it, is no one in its way.
func _way_clear() -> bool:
	var waved: Tech = (_errand.get("marshal", {}) as Dictionary).get("tech")
	for w in _wheels:
		var lead: Node3D = w["node"]
		var way := _before(w)
		if in_way(lead.position, way):
			return false
		way.insert(0, lead.position)
		for tow in w["tows"]:
			if in_way((tow as Node3D).position, way):
				return false
	for t in _techs:
		var one: Tech = t
		if one.moving and one != waved and one.get_parent() == self and in_way(one.position, one.before()):
			return false
	return true


# ---------------------------------------------------------------- the lens

## The Frame the view from a person's height is taken of: {"at", "yaw", "kit": its site's, "top":
## its height over the ground, "size": how far it stands across and along}; the first site's, or
## failing one there the first Frame's, or the first site empty.
func hero() -> Dictionary:
	var pick := -1
	if not _sites.is_empty() and int(_sites[0]["holder"]) >= 0:
		pick = int(_sites[0]["holder"])
	elif not _frames.is_empty():
		pick = 0
	if pick < 0:
		var bare: Dictionary = _sites[0] if not _sites.is_empty() else {"at": Vector3.ZERO, "yaw": 0.0, "kit": 1.0}
		return {"at": bare["at"], "yaw": bare["yaw"], "kit": bare["kit"], "top": 8.0, "size": Vector2(8.0, 8.0)}
	var f: Dictionary = _frames[pick]
	var actor: FrameActor = f["actor"]
	var where: Dictionary = f["site"]
	return {"at": where["at"], "yaw": where["yaw"], "kit": where["kit"], "top": float(f["rest"]) + actor.extent.y, "size": Vector2(actor.extent.x, actor.extent.z)}


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.near = float(LENS[view]["near"])
	_camera.far = place.far()
	add_child(_camera)
	_camera.add_child(MechView3D.sheen_light())
	_camera.current = true
	_frame_view()


## The lens where the setting has this view of it; where the view has two of the crew by the lens
## (a person's height: StagingSet.foot_view), they stand there talking, so near that the picture's
## edge cuts them, and the place is at work before them: one of the crew goes out from them to the
## first site's Frame, looks it over from off its nose and comes back, and a loader carries cases
## out to it from a stack beside them, two side by side at a rush, each round its crew's kit.
func _frame_view() -> void:
	var lens: Array = place.lens(view)
	_eye = lens[0]
	_aim = lens[1]
	_camera.fov = float(lens[2])
	_look_room = place.look_room(_eye, _aim, _camera.fov)
	for t in _near + _runs:
		dismiss(t)
	_near = []
	_runs = []
	if _near_kit != null:
		_near_kit.queue_free()
		_near_kit = null
	if lens.size() > 3:
		var at: Vector3 = lens[3]
		var look := Vector3(_aim.x - _eye.x, 0.0, _aim.z - _eye.z).normalized()
		var inward := (Vector3(_eye.x, 0.0, _eye.z) + look * (at - Vector3(_eye.x, 0.0, _eye.z)).dot(look) - at).normalized()   # toward the picture's middle
		_near = [tech("officer", at), tech("mechanic", at + look * 1.3 + inward * 0.45)]
		(_near[0] as Tech).stand("slate")
		(_near[1] as Tech).stand("talk")
		(_near[0] as Tech).face((_near[1] as Tech).position)
		(_near[1] as Tech).face((_near[0] as Tech).position)
		var hands := int(pace("hands")) if not _frames.is_empty() else 0
		var h := hero()
		var far: Vector3 = lens[4]
		var body := (h["at"] as Vector3) + Vector3(0.0, float(h["top"]) * 0.6, 0.0)
		var out := func(from: Vector3, to: Vector3) -> Array:
			return [from] + (_frames[int(_sites[0]["holder"])]["works"] as StagingWorks).way_round(from, to)
		if hands >= 1:
			_runs.append(runner("mechanic", out.call(at + look * 3.1 + inward * 1.7, far), "point", body, "talk"))
		if hands >= 2:   # the cases come from a stack behind the two and are set down on another off the Frame's nose
			var stack := at + look * 2.6 - inward * 0.2
			var from := stack + inward * 1.0 + look * 0.5
			var drop: Vector3 = lens[5]
			var on := Vector3(drop.x - from.x, 0.0, drop.z - from.z).normalized()
			_near_kit = Node3D.new()
			add_child(_near_kit)
			_near_kit.add_child(YardKit.cases(stack, atan2(-look.x, -look.z)))
			_near_kit.add_child(YardKit.cases(drop + on * 0.95, atan2(-on.x, -on.z)))
			_runs.append(porter(out.call(from, drop)))
			if hands >= 3:   # at a rush a second loader carries from the stack's far face and sets down beside the first
				var beside := Vector3(-on.z, 0.0, on.x) * 0.9
				_runs.append(porter(out.call(stack + look * 1.3, drop + (beside if beside.dot(inward) < 0.0 else -beside))))
	_place_lens()


## Look from `eye` at `target` through a lens of `fov` degrees, top to bottom, and keep still.
func look(eye: Vector3, target: Vector3, fov: float) -> void:
	_eye = eye
	_aim = target
	_fixed = true
	_camera.fov = fov
	_place_lens()


## The lens as it is this moment: each view keeps a little life of its own, a person's breathing
## and slow look along, a mast's sway, a roof's slow look across, and from the air a slow turn
## about what it looks at; a look to the side goes no further than leaves the first site's Frame
## whole in the picture (`_look_room`).
func _place_lens() -> void:
	var eye := _eye
	var aim := _aim
	if not _fixed:
		var look_way := aim - eye
		var across := Vector3(look_way.z, 0.0, -look_way.x).normalized()
		match view:
			"air":
				eye = aim + (eye - aim).rotated(Vector3.UP, sin(_clock * 0.045) * 0.16) + Vector3(0.0, sin(_clock * 0.07) * 3.0, 0.0)
			"roof":
				aim += across * sin(_clock * 0.11) * minf(3.0, _look_room)
			"mast":
				eye += Vector3(sin(_clock * 0.21) * 0.25, sin(_clock * 0.33) * 0.12, 0.0)
			_:
				eye += Vector3(sin(_clock * 0.5) * 0.04, sin(_clock * 0.83) * 0.025, 0.0)
				aim += across * sin(_clock * 0.09) * minf(1.2, _look_room) + Vector3(0.0, sin(_clock * 0.13) * 0.3, 0.0)
	_camera.transform = Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)


## A frame of the place.
func tick(delta: float) -> void:
	_clock += delta
	_tick_errand(delta)
	_tick_flight(delta)
	_tick_corridor()
	for f in _frames:
		(f["actor"] as FrameActor).tick(delta)
		if f["works"] != null:
			(f["works"] as StagingWorks).tick(delta)
	_stood.resize(_techs.size())
	for k in range(_techs.size()):
		_stood[k] = (_techs[k] as Tech).position
	_tick_wheels(delta)
	_tick_traffic(delta)
	_tick_porters(delta)
	place.tick(delta)
	var waved: Tech = (_errand.get("marshal", {}) as Dictionary).get("tech")
	_yielding = {}
	for t in _techs:
		var one: Tech = t
		one.held = false
		var way := one.onward()
		if way != Vector3.ZERO:   # nothing where it stands, or is at the very point it walks to and goes on from there
			if one != waved and _gives_way(one.position, one.before(), SHORT):
				_yielding[one] = true
				way = _off_path(one)
			one.aside = _way_on(one, way) if way != Vector3.ZERO else way
			one.held = one.aside == Vector3.ZERO
		one.tick(delta)
	for bl in _blinks:
		var on := fmod(_clock + float(bl[2]), float(bl[1])) < float(bl[1]) * 0.35
		(bl[0] as StandardMaterial3D).emission_energy_multiplier = float(bl[3]) if on else 0.15
	for scar in _scars:
		var shown := scar_shown(scar, _clock)
		var waver := 0.85 + 0.15 * sin(_clock * 5.1 + float(scar["from"]))
		(scar["crack"] as StandardMaterial3D).albedo_color = Color(1.0, 1.0, 1.0, minf(1.0, 0.16 * shown * waver * float(scar["strength"])))
		(scar["glow"] as StandardMaterial3D).emission_energy_multiplier = shown * float(scar["strength"])
		(scar["shards"] as StandardMaterial3D).albedo_color.a = 0.5 * shown
	if _camera != null:
		_place_lens()
