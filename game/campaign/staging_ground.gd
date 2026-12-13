class_name StagingGround
extends SubViewport

## The staging ground behind the campaign's menu (Ryan, 12 December: "a 3D scene in the
## background, with Frames moving around or being guided by workers around a complex or mustering
## ground or staging area or something, between buildings and such. A real-life scene of the
## between-battles workings of CARE"; 13 December: "We should have a few different outdoor scenes,
## varying in setting, time of day, and general business"). A scene is three parts: its setting
## (a StagingSet: the yard inside the capital's wall, the rail head, a camp by a front), its hour
## (dawn, day, dusk or night: the sky, the sun or the moon, what is lit) and its bustle (quiet,
## steady or busy: how many Frames are under way at once, how long one stands, how many of the
## crew are out and what drives about). Whatever the scene, the run's own Frames work round it one
## way between stops: a marshal waves each one into its stop and crosses the wands as it halts, a
## mechanic comes out to a Frame that stands, and a Frame in the shop keeps its stop, under the
## mechanics' torch.
##
## It carries nothing the game reads: what it shows of the run is which Frames it holds, what they
## wear and which are in the shop. There is no loop to it: it is played, seeded by the run, for as
## long as it is looked at. Built by code (YardKit) and stepped by `tick`, so a tool can step it at
## a clip's pace. RIFTGATE_YARD_DEBUG=1 keeps every Frame moving, to judge it running;
## RIFTGATE_YARD_SCENE names a scene's parts, any of them in any order ("rail,night,busy"), to see
## each.

const SETTINGS := ["yard", "rail", "camp"]
const HOURS := ["dawn", "day", "dusk", "night"]
const BUSTLES := ["quiet", "steady", "busy"]

const STRUCTURE_M := 0.28    # metres a unit of the gate's and the wall's models
const PULL := 14.0           # how far along its lane a lay-by's way in and out runs
const LEAD := 8.0            # a route's corner is rounded within this of it
const STAND := Vector2(9.0, 20.0)   # seconds a Frame stands at a stop before it looks to move on, at a steady bustle
const MAX_FRAMES := 5        # of the seven stops, so two are always free to move into

## An hour's light: the sky from its top to its horizon and the ground under it, the sun (or the
## moon: its pitch down and its turn, a turn of 0 shining north from behind the lens), the light
## in the shade, the haze, and how far what is lit is lit: the lamps, the share of a block's
## windows and their light, a shed's or a tent's inside, the far rift, the stars; how much of its
## own colour paint that no lamp is on still shows; and the colour of cloud along an open sky.
const LIGHT := {
	"dawn": {"top": "22345e", "horizon": "f4b690", "ground": "5c4e52", "sun": Vector2(-12.0, 40.0), "sun_colour": "ffc9a4", "sun_energy": 2.6,
		"ambient": "8a96c6", "ambient_energy": 1.05, "haze": "caa9ae", "haze_density": 0.0017,
		"lamps": 0.75, "windows": 0.16, "window_energy": 1.3, "indoors": 0.85, "rift": 1.0, "stars": 0.18, "paint": 0.8, "cloud": "f2b8a8"},
	"day": {"top": "2a5ba6", "horizon": "c2d8ec", "ground": "6a6c70", "sun": Vector2(-58.0, -24.0), "sun_colour": "fff3de", "sun_energy": 3.3,
		"ambient": "a6bade", "ambient_energy": 1.3, "haze": "c6d4e2", "haze_density": 0.0005,
		"lamps": 0.0, "windows": 0.05, "window_energy": 0.5, "indoors": 0.4, "rift": 0.55, "stars": 0.0, "paint": 1.0, "cloud": "f4f6fa"},
	"dusk": {"top": "14234a", "horizon": "f29a5c", "ground": "5a4a48", "sun": Vector2(-17.0, -38.0), "sun_colour": "ffc890", "sun_energy": 3.2,
		"ambient": "7888c4", "ambient_energy": 1.15, "haze": "a8869c", "haze_density": 0.0008,
		"lamps": 1.0, "windows": 0.3, "window_energy": 1.6, "indoors": 1.0, "rift": 1.0, "stars": 0.0, "paint": 1.0, "cloud": "e08260"},
	"night": {"top": "04060e", "horizon": "1a2540", "ground": "0a0c12", "sun": Vector2(-40.0, -150.0), "sun_colour": "8ea6e2", "sun_energy": 0.7,
		"ambient": "3c4c80", "ambient_energy": 0.8, "haze": "0b1020", "haze_density": 0.001,
		"lamps": 1.3, "windows": 0.46, "window_energy": 2.2, "indoors": 1.25, "rift": 1.5, "stars": 1.0, "paint": 0.3, "cloud": "18223a"},
}

## What a bustle changes: how many Frames may be under way at once, how long one stands (a share
## of STAND), and how much of the crew and how many wheels a setting puts out (0, 1 or 2: `hands`
## and `wheels`, read by the setting).
const PACE := {
	"quiet": {"movers": 1, "stand": 1.8, "hands": 0, "wheels": 0},
	"steady": {"movers": 2, "stand": 1.0, "hands": 1, "wheels": 1},
	"busy": {"movers": 3, "stand": 0.5, "hands": 2, "wheels": 2},
}

var setting := "yard"
var hour := "dusk"
var bustle := "steady"
var debug := false           # RIFTGATE_YARD_DEBUG: no standing about

# The lanes' measures, its setting's to set: the Frames go north up the east lane and south down the west.
var lane := 4.4              # a lane's middle, either side of the ground's
var bay := 10.9              # a lay-by's middle
var front := 16.5            # the fronts either side: where a lay-by's crew wait
var south := 34.0            # where the lanes turn round, under the lens
var north := -66.0           # and where they turn at the far end
var turn := 8.0              # how far past its lanes' ends a turn's apex stands

var db: ContentDB
var rng := RandomNumberGenerator.new()
var place: StagingSet = null

var _camera: Camera3D
var _eye := Vector3.ZERO
var _clock := 0.0
var _loop: Array = []        # the circuit's corners, [Vector2 (x, z), its distance round]
var _loop_m := 0.0           # the circuit's length
var _stations: Array = []    # each {"at", "in": [points], "out": [points], "in_s", "out_s", "from_s", "upto_s", "spot", "rest", "bench", "work", "marshal", "mechanic", "holder", "halt"}
var _frames: Array = []      # each {"actor", "station", "wait", "to", "arc", "shop"}
var _techs: Array = []
var _blinks: Array = []      # [a light's material, its period, its phase, its energy lit]
var _rift_glow: Array = []   # the far rift's two lights' materials
var _wheels: Array = []      # what drives about: each {"node", "route", "leg", "wait", "speed", "stops", "tows", "hitch", "trail"}
var _porters: Array = []     # who carry: each {"tech", "route", "wait", "out"}
var _repairs: Array = []     # a wreck's stop: {"nodes": what stands about it, "welder", "torch", "spark", "shower", "phase"}


## The scene a run shows at a step of its campaign: the setting changes with every step and the
## hour moves on a quarter of a day, each from where the run's seed starts it; the bustle is the
## step's own draw.
static func scene_of(seed_value: int, step: int) -> Dictionary:
	var start := hash("%d|staging" % seed_value)
	var draw := hash("%d|%d|bustle" % [seed_value, step])
	return {"setting": SETTINGS[posmod(start + step, SETTINGS.size())], "hour": HOURS[posmod((start >> 4) + step, HOURS.size())],
		"bustle": BUSTLES[posmod(draw, BUSTLES.size())]}


## A scene from its parts named in a line, any of them in any order ("rail,night"): the ones it
## names, over `base`.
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
	return out


## Build `scene` ({"setting", "hour", "bustle"}; a part it lacks is the first step's of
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
	bustle = str(parts["bustle"]) if BUSTLES.has(str(parts["bustle"])) else "steady"
	YardKit.stage(self, view_size, density)
	place = _set_of(setting)
	var m := place.measures()
	lane = float(m["lane"])
	bay = float(m["bay"])
	front = float(m["front"])
	south = float(m["south"])
	north = float(m["north"])
	turn = float(m["turn"])
	_build_air()
	place.build()
	_build_circuit()
	_build_crew()
	_build_frames(frames)
	_build_camera()
	for i in range(90):   # under way as the menu opens, never a place waking up
		tick(1.0 / 30.0)


func _process(delta: float) -> void:
	tick(delta)


func _set_of(name: String) -> StagingSet:
	var s: StagingSet
	match name:
		"rail":
			s = StagingRail.new()
		"camp":
			s = StagingCamp.new()
		_:
			s = StagingYard.new()
	s.ground = self
	return s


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
	sky_mat.ground_bottom_color = Color("0b0d12")
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	YardKit.air(self, Color(str(l["ambient"])), float(l["ambient_energy"]), sky, Color(str(l["haze"])), float(l["haze_density"]))
	YardKit.sun(self, l["sun"], Color(str(l["sun_colour"])), float(l["sun_energy"]), 230.0)
	_build_rift_light()
	if float(l["stars"]) > 0.0:
		_build_stars(float(l["stars"]))


## A rift's light low on the far sky: what the place is mustering against. A tall thin glow and a
## wider one about it, added over the sky, that waver (tick); where it stands and how large are
## the setting's.
func _build_rift_light() -> void:
	var where: Array = place.rift()
	var at: Vector3 = where[0]
	var size := float(where[1])
	for k in range(2):
		var quad := QuadMesh.new()
		quad.size = (Vector2(26.0, 150.0) if k == 0 else Vector2(120.0, 110.0)) * size
		var mat := YardKit.own(YardKit.glow(Color(0.72, 0.3, 1.0, (0.5 if k == 0 else 0.16) * minf(1.0, light("rift"))), 1.6, true))
		mat.albedo_texture = YardKit.falloff()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		mat.disable_fog = true
		var mi := YardKit.part(self, quad, mat, at - Vector3(0.0, 8.0 * size * float(k), 0.0), false)
		mi.sorting_offset = -100.0
		_rift_glow.append(mat)


## The stars: points of light on the sky's far side, over the north where the lens looks, as
## bright as the hour has them.
func _build_stars(strength: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stars := RandomNumberGenerator.new()
	stars.seed = 4099
	for i in range(420):
		var turn_a := stars.randf_range(-1.25, 1.25)
		var lift := stars.randf_range(0.06, 1.2)
		var d := Vector3(sin(turn_a) * cos(lift), sin(lift), -cos(turn_a) * cos(lift))
		var at := d * 540.0
		var across := d.cross(Vector3.UP).normalized()
		var up := across.cross(d).normalized()
		var half := stars.randf_range(0.35, 1.0) * (1.6 if stars.randf() < 0.06 else 1.0)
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


## One of the Arsenal's own structures (the gate, a length of the wall) at a building's size.
func structure(id: String) -> Node3D:
	var node: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
	MechView3D.toon(node, "arsenal", "clean", {}, false)
	node.scale = Vector3.ONE * STRUCTURE_M
	return node


## One of the crew, standing at `at`.
func tech(role: String, at: Vector3) -> Tech:
	var t := Tech.make(role, _techs.size() * 7 + 3)
	t.position = at
	add_child(t)
	_techs.append(t)
	return t


## One of the crew who rides: under `parent`, at `at` in its space.
func rider(role: String, parent: Node3D, at: Vector3, job: String = "sit") -> Tech:
	var t := Tech.make(role, _techs.size() * 7 + 5)
	t.position = at
	t.stand(job)
	parent.add_child(t)
	_techs.append(t)
	return t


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
	_porters.append({"tech": t, "route": route, "wait": rng.randf_range(0.0, 5.0), "out": true})
	return t


## A light that blinks: an aircraft warning on a roof, a beacon.
func blink(at: Vector3, colour: Color, period: float, parent: Node = null, radius: float = 0.35) -> void:
	var mat := YardKit.own(YardKit.glow(colour, 4.0))
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 6
	m.rings = 3
	YardKit.part(parent if parent != null else self, m, mat, at, false)
	_blinks.append([mat, period, rng.randf() * period, 4.0])


## A lamp on a mast at `at`, its head held out toward `toward` (-1 or 1 across the ground) and its
## light thrown on a pool `throw` further that way: lit, with its beam through the air, by the
## hour; a dead glass by day. The phone's renderer lights a mesh by eight lamps of a kind at the
## most, and a place's ground is one mesh: a setting stands eight of these or fewer, and six
## lights with no beam (`glow_light`), the two left being a wreck's torch's.
func lamp(b: YardKit.Batch, at: Vector3, toward: float, tall: float = 17.0, throw: float = 5.5) -> void:
	var k := light("lamps")
	var pole := YardKit.skin("gate_dark")
	b.box(Vector3(0.35, tall, 0.35), Vector3(at.x, tall * 0.5, at.z), pole)
	b.box(Vector3(2.6, 0.3, 0.5), Vector3(at.x + toward * 1.0, tall, at.z), pole)
	b.box(Vector3(1.5, 0.35, 1.1), Vector3(at.x + toward * 2.0, tall - 0.25, at.z), lit(Color("fff1d0"), 3.4))
	if k <= 0.0:
		return
	var head := Vector3(at.x + toward * 2.0, tall - 0.5, at.z)
	var pool := Vector3(head.x + toward * throw, 0.0, at.z)
	var cone := YardKit.beam(self, Vector3(0.0, head.y, 0.0), 6.0 * tall / 17.0, Color("ffe9c0"), 0.02 * k)
	cone.position = Vector3((head.x + pool.x) * 0.5, head.y * 0.5, at.z)
	cone.rotation.z = toward * atan2(absf(pool.x - head.x), head.y)
	var spot := SpotLight3D.new()
	spot.position = head
	spot.light_color = Color("ffe6bc")
	spot.light_energy = 16.0 * k
	spot.spot_range = 40.0
	spot.spot_angle = 34.0
	spot.spot_attenuation = 0.5
	spot.transform = Transform3D(Basis.looking_at(pool - spot.position, Vector3.FORWARD), spot.position)
	add_child(spot)


## A floodlight tower at `at`: a tapered mast with a rack of lamps at its head, turned toward
## `toward` across the ground and lighting a wide pool `throw` that way. One of a setting's eight
## lamps (`lamp`).
func tower(b: YardKit.Batch, at: Vector3, toward: float, tall: float = 26.0, throw: float = 12.0) -> void:
	var k := light("lamps")
	var dark := YardKit.skin("gate_dark")
	var lean := Vector3(0.0, 0.0, -toward * 0.35)
	var tilt := Basis.from_euler(lean)
	var head := Vector3(at.x + toward * 0.5, tall - 0.6, at.z)
	b.cyl(0.3, 0.85, tall, 4, Vector3(at.x, tall * 0.5, at.z), dark, Vector3(0.0, PI * 0.25, 0.0))
	b.box(Vector3(2.4, 0.14, 2.4), Vector3(at.x, tall - 2.4, at.z), dark)
	b.box(Vector3(0.5, 2.0, 4.6), head, dark, lean)
	for row in [-0.45, 0.45]:
		for col in range(4):
			b.box(Vector3(0.12, 0.7, 0.9), head + tilt * Vector3(toward * 0.27, row, -1.65 + col * 1.1), lit(Color("fff1d0"), 3.4), lean)
	if k <= 0.0:
		return
	var from := head + Vector3(toward * 0.4, 0.0, 0.0)
	var pool := Vector3(from.x + toward * throw, 0.0, at.z)
	var cone := YardKit.beam(self, Vector3(0.0, from.y, 0.0), 10.0, Color("ffe9c0"), 0.016 * k)
	cone.position = Vector3((from.x + pool.x) * 0.5, from.y * 0.5, at.z)
	cone.rotation.z = toward * atan2(absf(pool.x - from.x), from.y)
	var spot := SpotLight3D.new()
	spot.position = from
	spot.light_color = Color("ffe6bc")
	spot.light_energy = 26.0 * k
	spot.spot_range = tall * 2.6
	spot.spot_angle = 36.0
	spot.spot_attenuation = 0.5
	spot.transform = Transform3D(Basis.looking_at(pool - spot.position, Vector3.FORWARD), spot.position)
	add_child(spot)


## Hills along the far sky between `near` and `far` (z): ridges one behind another, each a plain
## shape in a tone between the hour's ground and its horizon, paler the further off as haze has
## it: a skyline, never a thing to look at.
func hills(b: YardKit.Batch, near: float, far: float) -> void:
	var l: Dictionary = LIGHT[hour]
	for row in range(3):
		var tone := Color(str(l["ground"])).darkened(0.3).lerp(Color(str(l["horizon"])), 0.12 + 0.13 * row)
		var mat := YardKit.own(YardKit.glow(tone, 0.0))
		mat.disable_fog = true
		var z := lerpf(near, far, row / 2.0)
		var x := -470.0 - rng.randf_range(0.0, 60.0)
		while x < 470.0:
			var wide := rng.randf_range(70.0, 170.0)
			var tall := rng.randf_range(11.0, 27.0) * (1.0 + 0.5 * row)
			b.prism(Vector3(wide, tall, 50.0), Vector3(x + wide * 0.5, tall * 0.5, z + rng.randf_range(-10.0, 10.0)), mat, Vector3.ZERO, rng.randf_range(-0.6, 0.6))
			x += wide * rng.randf_range(0.4, 0.75)


## Cloud along the far sky: long soft bars low over the north, in the hour's colour, for a
## setting whose sky is open to its horizon.
func clouds(count: int = 10) -> void:
	var tone := Color(str(LIGHT[hour]["cloud"]))
	for k in range(count):
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(160.0, 420.0), rng.randf_range(9.0, 26.0))
		var mat := YardKit.own(YardKit.glow(Color(tone, rng.randf_range(0.3, 0.6)), 0.0))
		mat.albedo_texture = YardKit.falloff()
		mat.disable_fog = true
		var mi := YardKit.part(self, quad, mat, Vector3(rng.randf_range(-330.0, 330.0), rng.randf_range(34.0, 170.0), -505.0 - k), false)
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


## A thing on wheels of `kind` (YardWheels), its beacon blinking and its driver in its seat.
func motor(kind: String) -> Node3D:
	var node := YardWheels.make(kind)
	if YardWheels.BEACON.has(kind):
		blink(YardWheels.BEACON[kind], Color("ffb020"), 0.7, node, 0.11)
	if YardWheels.SEAT.has(kind):
		rider("loader", node, YardWheels.SEAT[kind])
	return node


## Something on wheels that drives `route` round and round at `speed` metres a second, from the
## route's point `start`, stopping at every second point for a time out of `stops` (seconds, least
## and most) and holding behind whatever stands ahead on its own line; `tows` follow it in a
## train, each `hitch` metres behind the one ahead.
func drive(node: Node3D, route: Array, speed: float, stops: Vector2, tows: Array = [], start: int = 0, hitch: float = 3.3) -> void:
	var at: Vector3 = route[start % route.size()]
	var to: Vector3 = route[(start + 1) % route.size()]
	var back := (at - to).normalized()
	node.position = at
	node.rotation.y = atan2(back.x, back.z)
	add_child(node)
	var trail: Array = []
	for k in range(int((tows.size() * hitch + 2.0) / 0.2)):
		trail.append(at + back * 0.2 * float(k))
	for tow in tows:
		add_child(tow)
	var w := {"node": node, "route": PackedVector3Array(route), "leg": (start + 1) % route.size(), "wait": rng.randf_range(0.0, stops.y),
		"speed": speed, "stops": stops, "tows": tows, "hitch": hitch, "trail": trail}
	_wheels.append(w)
	_tick_tows(w)


## A lay-by on the `side` (-1 west, 1 east) of the lanes at `z`: a stop, with its marshal's and
## its mechanic's places.
func lay_by(side: float, z: float) -> void:
	var ahead := -side   # the east lane runs north (-z), the west lane south
	var s := _lane_s(side, z)
	_stations.append({
		"at": Vector3(side * bay, 0.0, z), "from_s": s - 3.0, "upto_s": s + 3.0, "in_s": s - PULL, "out_s": s + PULL,
		"in": [Vector3(side * lane, 0.0, z - ahead * PULL), Vector3(side * bay, 0.0, z - ahead * 4.0), Vector3(side * bay, 0.0, z)],
		"out": [Vector3(side * bay, 0.0, z + ahead * 4.0), Vector3(side * lane, 0.0, z + ahead * PULL)],
		"spot": Vector3(side * (front - 2.4), 0.0, z + ahead * 9.5), "rest": Vector3(side * (front - 0.8), 0.0, z + ahead * 12.0),
		"bench": Vector3(side * (front - 0.9), 0.0, z - ahead * 3.0), "work": Vector3(side * (bay + 4.6), 0.0, z - ahead * 1.2),
		"marshal": null, "mechanic": null, "holder": -1, "halt": 0.0})


## The hold past the lanes' north end: off the east lane's end, standing square to what lies
## north; out of it a Frame turns about and takes the west lane.
func hold() -> void:
	_stations.append({
		"at": Vector3(0.0, 0.0, north - 24.0), "from_s": _lane_s(1.0, north + 4.0), "upto_s": _lane_s(-1.0, north + 2.0),
		"in_s": _lane_s(1.0, north + 4.0), "out_s": _lane_s(-1.0, north + 2.0),
		"in": [Vector3(lane, 0.0, north + 4.0), Vector3(1.5, 0.0, north - 14.0), Vector3(0.0, 0.0, north - 24.0)],
		"out": [Vector3(-1.5, 0.0, north - 14.0), Vector3(-lane, 0.0, north + 2.0)],
		"spot": Vector3(6.5, 0.0, north - 32.0), "rest": Vector3(10.0, 0.0, north - 33.0),
		"bench": Vector3.ZERO, "work": Vector3.ZERO,
		"marshal": null, "mechanic": null, "holder": -1, "halt": 0.0})


# ---------------------------------------------------------------- the circuit

## The Frames' way round the ground and the stops along it: the circuit's corners with their
## distance round; and for a stop where a Frame stands (`at`), its way in off its lane and out
## onto it again (`in`, `out`, leaving the lane at `in_s` round the circuit and joining it at
## `out_s`), the stretch a move out of it holds from (`from_s`) and a move into it holds up to
## (`upto_s`), where its marshal waves from and waits (`spot`, `rest`), and where its mechanic
## waits and works (`bench`, `work`).
func _build_circuit() -> void:
	var corners := [Vector2(lane, south), Vector2(lane, north), Vector2(0.0, north - turn), Vector2(-lane, north), Vector2(-lane, south), Vector2(0.0, south + turn)]
	var s := 0.0
	for i in range(corners.size()):
		_loop.append([corners[i], s])
		s += (corners[(i + 1) % corners.size()] as Vector2).distance_to(corners[i])
	_loop_m = s
	place.stops()


## Where on the circuit a lane's point at `z` stands: the east lane (`side` 1) counts north from
## its south end, the west lane south from its north end.
func _lane_s(side: float, z: float) -> float:
	return (south - z) if side > 0.0 else float(_loop[3][1]) + (z - north)


## The way from stop `from` to stop `to`: out onto the lane, round the circuit's corners between
## them, and in.
func _route(from: int, to: int) -> Array:
	var a: Dictionary = _stations[from]
	var b: Dictionary = _stations[to]
	var pts: Array = (a["out"] as Array).duplicate()
	var s0 := float(a["out_s"])
	var s1 := float(b["in_s"])
	while s1 < s0:
		s1 += _loop_m
	for lap in range(2):
		for c in _loop:
			var s := float(c[1]) + lap * _loop_m
			if s > s0 + 0.5 and s < s1 - 0.5:
				pts.append(Vector3((c[0] as Vector2).x, 0.0, (c[0] as Vector2).y))
	pts.append_array(b["in"])
	return pts


## A route with a point either side of each corner, so the corner is rounded within LEAD of it
## and a long straight stays straight (MovePath rounds a corner over a share of its legs).
static func eased(from: Vector3, route: Array, lead: float = LEAD) -> Array:
	var pts: Array = [from]
	pts.append_array(route)
	var out: Array = []
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var p: Vector3 = pts[i]
		var span := a.distance_to(p)
		if span > 2.4 * lead:
			if i > 1:
				out.append(a + (p - a) / span * lead)
			if i < pts.size() - 1:
				out.append(p - (p - a) / span * lead)
		out.append(p)
	return out


## Whether two stretches of the circuit, each from a distance round it on to another, share any of it.
func _clash(a: Vector2, b: Vector2) -> bool:
	for lap in [-1.0, 0.0, 1.0]:
		if a.x < b.y + lap * _loop_m and b.x + lap * _loop_m < a.y:
			return true
	return false


# ---------------------------------------------------------------- the crew

## Each stop's own: its marshal, and at a lay-by a mechanic at a bench (every lay-by's at a busy
## bustle, two in three at a steady one, one in three at a quiet); then whoever else the setting
## puts out.
func _build_crew() -> void:
	var benches := YardKit.Batch.new()
	var hands := int(pace("hands"))
	for i in range(_stations.size()):
		var st: Dictionary = _stations[i]
		var marshal := tech("marshal", st["rest"])
		marshal.face(st["at"])
		st["marshal"] = marshal
		var manned := hands >= 2 or (i % 3 != 0 if hands == 1 else i % 3 == 1)
		if (st["bench"] as Vector3) != Vector3.ZERO and manned:
			_man(st, benches)
	benches.build(self)
	place.crew()


## A stop's bench and the mechanic at it.
func _man(st: Dictionary, benches: YardKit.Batch) -> void:
	var bench: Vector3 = st["bench"]
	var out := signf(bench.x)
	benches.box(Vector3(0.7, 1.0, 1.6), Vector3(bench.x + out * 0.7, 0.5, bench.z), YardKit.skin("clydesdale_panel", Color(0.75, 0.3, 0.2), 1.6))
	var mech := tech("mechanic", bench)
	mech.stand("work", -out * PI * 0.5)
	st["mechanic"] = mech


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
		t.carry(out)
		t.walk(route)
		if out:
			t.arrived = func() -> void: t.carry(false)
		p["out"] = not out
		p["wait"] = rng.randf_range(1.5, 4.0)


func _tick_wheels(delta: float) -> void:
	for w in _wheels:
		if float(w["wait"]) > 0.0:
			w["wait"] = float(w["wait"]) - delta
			continue
		var node: Node3D = w["node"]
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
		if _held(w, heading):
			continue
		node.position += heading * go
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 4.0))
		_tick_tows(w)


## Whether something on wheels stands close ahead of `w` on the line it is driving.
func _held(w: Dictionary, heading: Vector3) -> bool:
	for o in _wheels:
		if is_same(o, w):
			continue
		var d: Vector3 = (o["node"] as Node3D).position - (w["node"] as Node3D).position
		var ahead := d.dot(heading)
		var room := 6.0 + (o["tows"] as Array).size() * float(o["hitch"])
		if ahead > 0.0 and ahead < room and (d - heading * ahead).length() < 1.2:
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


# ---------------------------------------------------------------- the Frames

## The Frames in the place are `frames` now (as `setup`'s): the ones that stood there leave it and
## these stand at stops of their own, the place as it was.
func show_frames(frames: Array) -> void:
	for f in _frames:
		(f["actor"] as Node).queue_free()
	_frames = []
	for r in _repairs:
		for n in r["nodes"]:
			(n as Node).queue_free()
		_techs.erase(r["welder"])
		(r["welder"] as Node).queue_free()
	_repairs = []
	for st in _stations:
		st["holder"] = -1
		st["halt"] = 0.0
	_build_frames(frames)


func _build_frames(frames: Array) -> void:
	var free: Array = range(_stations.size())
	for f in frames:
		if _frames.size() >= MAX_FRAMES:
			break
		var shop := bool(f.get("shop", false))
		var actor := FrameActor.make(db, str(f.get("chassis", "")), f.get("plan", []), f.get("paint", {}), int(f.get("uid", _frames.size())), "map", shop)
		if actor == null:
			continue
		var open: Array = free
		if shop:   # a wreck stands where a mechanic can get at it: a lay-by, never the hold
			open = free.filter(func(k: int) -> bool: return (_stations[k]["bench"] as Vector3) != Vector3.ZERO)
			if open.is_empty():
				open = free
		var at: int = open[rng.randi_range(0, open.size() - 1)]
		free.erase(at)
		var st: Dictionary = _stations[at]
		add_child(actor)
		actor.put(st["at"], _stop_yaw(st))
		st["holder"] = _frames.size()
		_frames.append({"actor": actor, "station": at, "wait": INF if shop else rng.randf_range(1.0, STAND.y), "to": -1, "arc": Vector2.ZERO, "shop": shop})
		if shop and (st["bench"] as Vector3) != Vector3.ZERO:
			_repair(st, actor)


## A wreck's stop: coned off, a work stand against its flank with a mechanic on it at the torch,
## and the stop's own mechanic at its bench if it had none. The torch is a light that spits, a
## point of it and the sparks it throws, struck and rested as the work goes (tick). A flyer in
## the shop is set down.
func _repair(st: Dictionary, actor: FrameActor) -> void:
	if st["mechanic"] == null:
		var bench := YardKit.Batch.new()
		_man(st, bench)
		bench.build(self)
	var at: Vector3 = st["at"]
	var out := signf(at.x)
	var ahead := -out
	var half := actor.extent * 0.5
	var b := YardKit.Batch.new()
	var cone := YardKit.flat(Color("ff6a14"))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var c := Vector3(at.x + x * (half.x + 1.0), 0.0, at.z + z * (half.z + 1.2))
			b.cyl(0.04, 0.2, 0.62, 8, c + Vector3(0.0, 0.33, 0.0), cone)
			b.box(Vector3(0.44, 0.04, 0.44), c + Vector3(0.0, 0.02, 0.0), cone)
			b.cyl(0.1, 0.13, 0.12, 8, c + Vector3(0.0, 0.36, 0.0), YardKit.flat(Color("f4f4ee")))
	# The work stand: a deck on four legs with a rail on its far side, its steps down ahead.
	var deck := clampf(actor.extent.y * 0.38, 1.2, 2.6)
	var sx := at.x + out * (half.x + 1.25)
	var sz := at.z + ahead * 2.2
	var steel := YardKit.skin("gate_plate", Color(1.5, 1.3, 0.5), 1.6)
	b.box(Vector3(1.3, 0.1, 2.2), Vector3(sx, deck, sz), steel)
	for x in [-0.58, 0.58]:
		for z in [-1.02, 1.02]:
			b.box(Vector3(0.09, deck, 0.09), Vector3(sx + x, deck * 0.5, sz + z), steel)
	for z in [-1.02, 1.02]:
		b.box(Vector3(0.06, 1.0, 0.06), Vector3(sx + out * 0.6, deck + 0.55, sz + z), steel)
	b.box(Vector3(0.06, 0.06, 2.1), Vector3(sx + out * 0.6, deck + 1.05, sz), steel)
	var steps := int(ceil(deck / 0.3))
	for k in range(steps):
		b.box(Vector3(0.8, 0.06, 0.32), Vector3(sx + out * 0.2, deck - (k + 1) * deck / float(steps + 1), sz + ahead * (1.25 + k * 0.3)), steel)
	var nodes: Array = [b.build(self)]
	var welder := tech("mechanic", Vector3(sx, deck + 0.05, sz))
	welder.face(Vector3(at.x, 0.0, sz))
	welder.stand("work")
	var where := Vector3(sx - out * 0.5, deck + 1.25, sz)
	var torch: OmniLight3D = null
	if _repairs.size() < 2:   # two torches' light at the most (`lamp`), the rest their sparks alone
		torch = OmniLight3D.new()
		torch.position = where
		torch.light_color = Color("a8d0ff")
		torch.omni_range = 9.0
		torch.omni_attenuation = 0.9
		torch.light_energy = 0.0
		add_child(torch)
		nodes.append(torch)
	var m := QuadMesh.new()
	m.size = Vector2(0.9, 0.9)
	var mat := YardKit.own(YardKit.glow(Color(0.8, 0.9, 1.0, 0.9), 5.0, true))
	mat.albedo_texture = YardKit.falloff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var spark := YardKit.part(self, m, mat, where, false)
	nodes.append(spark)
	var shower := CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(0.07, 0.07)
	var hot := YardKit.own(YardKit.glow(Color(1.0, 0.82, 0.5, 1.0), 4.0, true))
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bit.material = hot
	shower.mesh = bit
	shower.amount = 14
	shower.lifetime = 0.7
	shower.direction = Vector3(out, 0.6, 0.0)
	shower.spread = 50.0
	shower.initial_velocity_min = 1.2
	shower.initial_velocity_max = 3.4
	shower.gravity = Vector3(0.0, -7.0, 0.0)
	shower.position = where
	shower.emitting = false
	add_child(shower)
	nodes.append(shower)
	_repairs.append({"nodes": nodes, "welder": welder, "torch": torch, "spark": spark, "shower": shower, "phase": rng.randf() * 10.0})


## The way a Frame faces at a stop: along the last stretch of the way in.
func _stop_yaw(st: Dictionary) -> float:
	var way: Array = st["in"]
	var d: Vector3 = (way[way.size() - 1] as Vector3) - (way[way.size() - 2] as Vector3)
	return atan2(-d.x, -d.z)


func _tick_frames(delta: float) -> void:
	var movers := 0
	for f in _frames:
		if int(f["to"]) >= 0:
			movers += 1
	for i in range(_frames.size()):
		var f: Dictionary = _frames[i]
		var actor: FrameActor = f["actor"]
		actor.tick(delta)
		if int(f["to"]) >= 0 or bool(f["shop"]):
			continue
		f["wait"] = float(f["wait"]) - delta
		if float(f["wait"]) > 0.0 or movers >= int(pace("movers")):
			continue
		if _depart(i):
			movers += 1
		else:
			f["wait"] = 1.0


## Send Frame `i` on to a free stop ahead of it, if the way there is clear of every Frame under
## way: the nearest free one, or now and then the one past it.
func _depart(i: int) -> bool:
	var f: Dictionary = _frames[i]
	var from := int(f["station"])
	var open: Array = []
	for k in range(1, _stations.size()):
		var j := (from + k) % _stations.size()
		if int(_stations[j]["holder"]) < 0:
			open.append(j)
	if open.is_empty():
		return false
	var to: int = open[1] if open.size() > 1 and rng.randf() < 0.3 else open[0]
	var s0 := float(_stations[from]["from_s"])
	var s1 := float(_stations[to]["upto_s"])
	while s1 < s0:
		s1 += _loop_m
	var arc := Vector2(s0, s1)
	for other in _frames:
		if int(other["to"]) >= 0 and _clash(arc, other["arc"]):
			return false
	var actor: FrameActor = f["actor"]
	actor.walk(eased(actor.position, _route(from, to)))
	if not actor.moving:
		return false
	_stations[from]["holder"] = -1
	_stations[to]["holder"] = i
	f["to"] = to
	f["arc"] = arc
	actor.arrived = _arrive.bind(i)
	return true


func _arrive(i: int) -> void:
	var f: Dictionary = _frames[i]
	var to := int(f["to"])
	f["station"] = to
	f["to"] = -1
	f["wait"] = 0.5 if debug else rng.randf_range(STAND.x, STAND.y) * pace("stand")
	_stations[to]["halt"] = 2.6


## Each stop's marshal and mechanic, by what its Frame is doing: a Frame bound for it brings the
## marshal out to the stop's far end, waving once it is near and holding it as it halts; a Frame
## standing brings the mechanic out to its flank until it is about to go.
func _tick_crew(delta: float) -> void:
	for i in range(_stations.size()):
		var st: Dictionary = _stations[i]
		var marshal: Tech = st["marshal"]
		var holder := int(st["holder"])
		var inbound := holder >= 0 and int(_frames[holder]["to"]) == i
		var actor: FrameActor = _frames[holder]["actor"] if holder >= 0 else null
		st["halt"] = maxf(0.0, float(st["halt"]) - delta)
		if inbound:
			var near := actor.position.distance_to(st["at"]) < 34.0
			if marshal.position.distance_to(st["spot"]) > 0.3:
				if not marshal.moving:
					marshal.walk([st["spot"]], "wave" if near else "stand", Tech.JOG_SPEED)
			else:
				marshal.stand("wave" if near else "stand")
				marshal.face(actor.position)
		elif float(st["halt"]) > 0.0:
			marshal.stand("halt")
			marshal.face(st["at"])
		elif marshal.position.distance_to(st["rest"]) > 0.3:
			if not marshal.moving:
				marshal.walk([st["rest"]], "stand")
		elif marshal.job != "stand":
			marshal.stand("stand")
			marshal.face(st["at"])
		var mech: Tech = st["mechanic"]
		if mech == null:
			continue
		var standing := holder >= 0 and not inbound and float(_frames[holder]["wait"]) > 4.0 and float(st["halt"]) <= 0.0
		var work: Vector3 = st["work"]
		if standing:
			work.x = signf(work.x) * (bay + actor.extent.x * 0.5 + 0.9)
			if mech.position.distance_to(work) > 0.3:
				if not mech.moving:
					mech.walk([work], "crouch" if i % 2 == 0 else "work")
			else:
				mech.face(st["at"])
		elif mech.position.distance_to(st["bench"]) > 0.3:
			if not mech.moving:
				mech.walk([st["bench"]], "work", Tech.JOG_SPEED if holder >= 0 else Tech.WALK_SPEED)
		elif not mech.moving:
			mech.stand("work", -signf((st["bench"] as Vector3).x) * PI * 0.5)


func _build_camera() -> void:
	var lens: Array = place.eye()
	_camera = Camera3D.new()
	_camera.fov = float(lens[2])
	_camera.near = 0.5
	_camera.far = 600.0
	_eye = lens[0]
	_camera.transform = Transform3D(Basis.looking_at((lens[1] as Vector3) - _eye, Vector3.UP), _eye)
	add_child(_camera)
	_camera.add_child(MechView3D.sheen_light())
	_camera.current = true


## Look from `eye` at `target` through a lens of `fov` degrees, top to bottom.
func look(eye: Vector3, target: Vector3, fov: float) -> void:
	_eye = eye
	_camera.fov = fov
	_camera.transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)


## A frame of the place.
func tick(delta: float) -> void:
	_clock += delta
	_tick_frames(delta)
	_tick_crew(delta)
	_tick_wheels(delta)
	_tick_porters(delta)
	place.tick(delta)
	for t in _techs:
		(t as Tech).tick(delta)
	for bl in _blinks:
		var on := fmod(_clock + float(bl[2]), float(bl[1])) < float(bl[1]) * 0.35
		(bl[0] as StandardMaterial3D).emission_energy_multiplier = float(bl[3]) if on else 0.15
	var rift := light("rift")
	for k in range(_rift_glow.size()):
		(_rift_glow[k] as StandardMaterial3D).emission_energy_multiplier = rift * (1.5 + 0.5 * sin(_clock * (1.3 + k * 0.9)) + 0.25 * sin(_clock * 7.1 + k))
	for r in _repairs:
		# The torch: struck for a few seconds and rested for a few, spitting while it is struck.
		var struck := fmod(_clock * 0.21 + float(r["phase"]), 1.0) < 0.62
		var spit := 0.55 + 0.45 * sin(_clock * 47.0 + float(r["phase"])) * sin(_clock * 31.0)
		if r["torch"] != null:
			(r["torch"] as OmniLight3D).light_energy = 7.0 * spit if struck else 0.0
		(r["spark"] as MeshInstance3D).visible = struck
		(r["spark"] as MeshInstance3D).scale = Vector3.ONE * (0.6 + 0.8 * spit)
		var shower: CPUParticles3D = r["shower"]
		if shower.is_inside_tree() and shower.emitting != struck:   # a ground built out of the tree throws no sparks
			shower.emitting = struck
	if _camera != null:   # the mast sways a hand's breadth
		_camera.position = _eye + Vector3(sin(_clock * 0.21) * 0.25, sin(_clock * 0.33) * 0.12, 0.0)
