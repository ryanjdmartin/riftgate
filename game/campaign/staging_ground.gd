class_name StagingGround
extends SubViewport

## The staging ground behind the campaign's menu (Ryan, 12 December: "a 3D scene in the
## background, with Frames moving around or being guided by workers around a complex or mustering
## ground or staging area or something, between buildings and such. A real-life scene of the
## between-battles workings of CARE"). A yard inside the capital's wall, seen from a mast at its
## south end at dusk: hangars either side, the city's blocks behind them, the Arsenal's gate at
## the far end. The run's own Frames work round it one way, north up the east lane and south down
## the west, between lay-bys in front of the hangars and a hold before the gate; a marshal waves
## each one into its stop and crosses the wands as it halts, a mechanic comes out to a Frame that
## stands, and the rest of the crew talk, walk the fronts and run a tug up the middle.
##
## It carries nothing the game reads: what it shows of the run is which Frames it holds and what
## they wear. Built by code (YardKit) and stepped by `tick`, so a tool can step it at a clip's
## pace; RIFTGATE_YARD_DEBUG=1 keeps every Frame moving, to judge it running.

const FRONT := 16.5          # the hangars' fronts, either side of the yard's middle
const LANE := 4.4            # a lane's middle: north up the east one, south down the west
const BAY := 10.9            # a lay-by's middle
const SOUTH := 34.0          # where the lanes turn round, under the lens
const NORTH := -66.0         # and where they turn before the gate
const TURN := 8.0            # how far past its lanes' ends a turn's apex stands
const WALL_Z := -112.0       # the wall's line
const STRUCTURE_M := 0.28    # metres a unit of the gate's and the wall's models
const PULL := 14.0           # how far along its lane a lay-by's way in and out runs
const LEAD := 8.0            # a route's corner is rounded within this of it
const STAND := Vector2(9.0, 20.0)   # seconds a Frame stands at a stop before it looks to move on
const MAX_FRAMES := 5        # of the seven stops, so two are always free to move into
const MAX_MOVERS := 2

var debug := false           # RIFTGATE_YARD_DEBUG: no standing about

var _db: ContentDB
var _rng := RandomNumberGenerator.new()
var _camera: Camera3D
var _eye := Vector3.ZERO
var _clock := 0.0
var _loop: Array = []        # the circuit's corners, [Vector2 (x, z), its distance round]
var _loop_m := 0.0           # the circuit's length
var _stations: Array = []    # each {"at", "in": [points], "out": [points], "in_s", "out_s", "from_s", "upto_s", "spot", "rest", "bench", "work", "marshal", "mechanic", "holder", "halt"}
var _frames: Array = []      # each {"actor", "station", "wait", "to", "arc"}
var _techs: Array = []
var _blinks: Array = []      # [a light's material, its period, its phase, its energy lit]
var _rift_glow: Array = []   # the far rift's two lights' materials
var _tug: Node3D = null
var _tug_route: PackedVector3Array = PackedVector3Array()
var _tug_leg := 0
var _tug_wait := 0.0


## Build the yard for `frames`, each {"chassis", "plan" (MechView3D.plan_for), "paint", "uid"}:
## the first MAX_FRAMES with a model stand in it.
func setup(db: ContentDB, frames: Array, view_size: Vector2, density: float = 1.0, seed_value: int = 1) -> void:
	_db = db
	_rng.seed = seed_value * 977 + 13
	debug = OS.get_environment("RIFTGATE_YARD_DEBUG") == "1"
	YardKit.stage(self, view_size, density)
	_build_air()
	_build_ground()
	_build_rows()
	_build_city()
	_build_wall()
	_build_lamps()
	_build_circuit()
	_build_crew()
	_build_frames(frames)
	_build_camera()
	for i in range(90):   # under way as the menu opens, never a yard waking up
		tick(1.0 / 30.0)


func _process(delta: float) -> void:
	tick(delta)


# ---------------------------------------------------------------- the place

func _build_air() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("14234a")
	sky_mat.sky_horizon_color = Color("f29a5c")
	sky_mat.sky_curve = 0.11
	sky_mat.sky_energy_multiplier = 1.0
	sky_mat.ground_horizon_color = Color("5a4a48")
	sky_mat.ground_bottom_color = Color("0b0d12")
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	YardKit.air(self, Color("7888c4"), 1.15, sky, Color("a8869c"), 0.0008)
	YardKit.sun(self, Vector2(-17.0, -38.0), Color("ffc890"), 3.2, 230.0)
	_build_rift_light()   # low in the south-west: the east row lit, the west row's doors glowing in its shade


## A rift's light beyond the wall, low on the sky: what the yard is mustering against. A tall
## thin glow and a wider one about it, added over the dusk, that waver (tick).
func _build_rift_light() -> void:
	for k in range(2):
		var quad := QuadMesh.new()
		quad.size = Vector2(26.0, 150.0) if k == 0 else Vector2(120.0, 110.0)
		var mat := YardKit.own(YardKit.glow(Color(0.72, 0.3, 1.0, 0.5 if k == 0 else 0.16), 1.6, true))
		mat.albedo_texture = YardKit.falloff()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		mat.disable_fog = true
		var mi := YardKit.part(self, quad, mat, Vector3(-46.0, 52.0 if k == 0 else 44.0, WALL_Z - 330.0), false)
		mi.sorting_offset = -100.0
		_rift_glow.append(mat)


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var slab := YardKit.skin("concrete", Color(0.72, 0.72, 0.74), 6.0)
	var tar := YardKit.skin("gravel", Color(0.3, 0.31, 0.34), 5.0)
	var yellow := YardKit.flat(Color("e8b820"))
	var white := YardKit.flat(Color("d8d8d0"))
	b.box(Vector3(360.0, 1.0, 300.0), Vector3(0.0, -0.5, -70.0), slab)
	var run := SOUTH - NORTH + 2.0 * TURN + 8.0
	var mid := (SOUTH + NORTH) * 0.5
	for side in [-1.0, 1.0]:
		b.box(Vector3(8.4, 0.04, run), Vector3(side * LANE, 0.02, mid), tar)
		for edge in [-4.3, 4.3]:
			b.box(Vector3(0.22, 0.02, run), Vector3(side * LANE + edge, 0.05, mid), yellow)
	# The lanes' turns, and the hold before the gate.
	b.box(Vector3(18.4, 0.04, 2.0 * TURN + 6.0), Vector3(0.0, 0.02, NORTH - TURN), tar)
	b.box(Vector3(22.0, 0.04, 22.0), Vector3(0.0, 0.02, -90.0), tar)
	for k in range(12):   # the hold's chevrons, pointing at the gate
		var z := -80.0 - k * 1.7
		b.box(Vector3(5.0, 0.02, 0.5), Vector3(-2.2, 0.06, z), yellow, Vector3(0.0, 0.5, 0.0))
		b.box(Vector3(5.0, 0.02, 0.5), Vector3(2.2, 0.06, z), yellow, Vector3(0.0, -0.5, 0.0))
	# The middle's hatching, where the tug runs.
	var z0 := NORTH + 14.0
	while z0 < SOUTH - 6.0:
		b.box(Vector3(1.6, 0.02, 0.35), Vector3(0.0, 0.05, z0), white, Vector3(0.0, 0.6, 0.0))
		z0 += 2.4
	b.build(self, false)


## A lay-by's paint: its outline, the stop bar at its far end and its number.
func _paint_bay(b: YardKit.Batch, at: Vector3, ahead: float, number: String) -> void:
	var white := YardKit.flat(Color("d8d8d0"))
	var side := signf(at.x)
	for z in [-8.0, 8.0]:
		b.box(Vector3(9.0, 0.02, 0.25), Vector3(at.x, 0.05, at.z + z), white)
	b.box(Vector3(0.25, 0.02, 16.0), Vector3(at.x + side * 4.5, 0.05, at.z), white)
	b.box(Vector3(9.0, 0.03, 0.9), Vector3(at.x, 0.05, at.z + ahead * 8.9), YardKit.hazard(1.2))
	YardKit.words(self, number, Vector3(at.x, 0.07, at.z - ahead * 5.5), 3.4, Color("d8d8d0"), Vector3(-PI * 0.5, 0.0, 0.0))


## The rows either side of the yard: two hangars and a depot on the west, the operations block
## with its tower, a hangar and the fuel farm on the east.
func _build_rows() -> void:
	var b := YardKit.Batch.new()
	_hangar(b, -1.0, -64.0, -38.0, "01")
	_hangar(b, -1.0, -34.0, -8.0, "02")
	_hangar(b, 1.0, -38.0, -12.0, "03")
	_depot(b)
	_operations(b)
	_fuel_farm(b)
	b.build(self)


## A hangar on the yard's `side` (-1 west, 1 east) from `z0` north to `z1`: a shed of panels on a
## dark footing under a ridge roof, its door open on a lit floor with a crane's beam and racks.
func _hangar(b: YardKit.Batch, side: float, z0: float, z1: float, number: String) -> void:
	var shell := YardKit.skin("kite_panel", Color(0.78, 0.8, 0.82))
	var foot := YardKit.skin("gate_plate", Color(0.9, 0.9, 0.95))
	var roof := YardKit.skin("badger_plate", Color(0.6, 0.62, 0.66))
	var dark := YardKit.skin("gate_dark")
	var floor_m := YardKit.skin("concrete", Color(0.42, 0.43, 0.46), 4.0)
	var lamp := YardKit.glow(Color("ffe6b0"), 2.4)
	var wide := z1 - z0
	var deep := 18.0
	var tall := 13.0
	var door_w := 15.0
	var door_h := 10.6
	var zc := (z0 + z1) * 0.5
	var x0 := side * FRONT
	var xc := side * (FRONT + deep * 0.5)
	b.box(Vector3(0.6, tall, wide), Vector3(side * (FRONT + deep), tall * 0.5, zc), shell)              # the back
	for z in [z0, z1]:
		b.box(Vector3(deep, tall, 0.6), Vector3(xc, tall * 0.5, z), shell)                              # the ends
	var jamb := (wide - door_w) * 0.5
	for k in [-1.0, 1.0]:
		b.box(Vector3(0.7, tall, jamb), Vector3(x0, tall * 0.5, zc + k * (door_w + jamb) * 0.5), shell)   # the front's two sides
		b.box(Vector3(0.9, door_h, 0.7), Vector3(x0 - side * 0.1, door_h * 0.5, zc + k * (door_w * 0.5 + 0.2)), YardKit.hazard())
		b.box(Vector3(0.85, 1.1, jamb - 0.7), Vector3(x0 - side * 0.08, 0.55, zc + k * (door_w + jamb + 0.7) * 0.5), foot)
	b.box(Vector3(0.7, tall - door_h, door_w), Vector3(x0, (tall + door_h) * 0.5, zc), shell)            # the lintel
	b.box(Vector3(1.4, 1.5, door_w + 0.6), Vector3(x0 + side * 0.7, door_h + 0.75, zc), dark)            # the shutter, rolled up
	b.box(Vector3(deep + 1.2, 0.5, wide + 1.2), Vector3(xc, tall + 0.25, zc), roof)                      # the eaves
	b.prism(Vector3(wide + 1.2, 3.6, deep + 1.2), Vector3(xc, tall + 2.3, zc), roof, Vector3(0.0, PI * 0.5, 0.0))
	b.box(Vector3(deep - 1.0, 0.06, wide - 1.0), Vector3(xc, 0.03, zc), floor_m)                         # the floor
	for k in range(3):   # the lamps under the roof, and the roof's vents over them
		var lx := x0 + side * (5.0 + k * 7.0)
		b.box(Vector3(0.5, 0.2, wide - 6.0), Vector3(lx, tall - 0.4, zc), lamp)
		b.box(Vector3(2.4, 1.2, 2.4), Vector3(lx, tall + 2.0, zc + (k - 1) * 6.0), YardKit.skin("gate_vent"))
	b.box(Vector3(1.0, 1.1, wide - 1.4), Vector3(x0 + side * 9.0, tall - 1.6, zc), YardKit.hazard())      # the crane's beam
	b.box(Vector3(1.6, 1.4, 1.6), Vector3(x0 + side * 9.0, tall - 3.0, zc + 4.0), dark)                   # and its block
	for k in range(4):   # racks along the back
		var rz := z0 + 3.0 + k * (wide - 6.0) / 3.0
		b.box(Vector3(1.6, 5.0 + (k % 2) * 1.5, 3.2), Vector3(side * (FRONT + deep - 1.6), 2.5 + (k % 2) * 0.75, rz), YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75)))
	b.box(Vector3(0.3, 2.2, 6.0), Vector3(x0 - side * 0.2, tall - 1.4, zc), YardKit.skin("gate_livery"))  # the number's board
	YardKit.words(self, number, Vector3(x0 - side * 0.38, tall - 1.45, zc), 1.9, Color("f4f4ee"), Vector3(0.0, -side * PI * 0.5, 0.0))
	b.box(Vector3(0.2, 0.3, wide * 0.8), Vector3(x0 - side * 0.3, tall - 0.2, zc), lamp)                 # a strip under the eaves
	var inside := OmniLight3D.new()   # the shed's own light, out through its door onto the lay-by
	inside.position = Vector3(x0 + side * 6.0, 8.0, zc)
	inside.light_color = Color("ffdca0")
	inside.light_energy = 9.0
	inside.omni_range = 26.0
	inside.omni_attenuation = 0.6
	add_child(inside)
	_blink(Vector3(xc, tall + 4.4, zc), Color("ff2a1a"), 2.4)


## The depot at the yard's south-west: a low store, containers stacked before it.
func _depot(b: YardKit.Batch) -> void:
	var shell := YardKit.skin("badger_panel", Color(0.72, 0.74, 0.76))
	b.box(Vector3(20.0, 8.0, 22.0), Vector3(-FRONT - 12.0, 4.0, 8.0), shell)
	b.box(Vector3(21.0, 0.5, 23.0), Vector3(-FRONT - 12.0, 8.25, 8.0), YardKit.skin("gate_plate"))
	b.box(Vector3(0.3, 0.5, 14.0), Vector3(-FRONT - 1.9, 6.4, 8.0), YardKit.glow(Color("ffe6b0"), 2.0))
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.78, 0.66, 0.24), Color(0.3, 0.52, 0.4), Color(0.7, 0.7, 0.72)]
	for k in range(7):
		var cz := -1.0 + (k % 4) * 6.6
		var cy := 1.3 + (2.6 if k >= 4 else 0.0)
		b.box(Vector3(2.4, 2.6, 6.0), Vector3(-FRONT + 0.2 + (0.3 if k >= 4 else 0.0), cy, cz + (2.2 if k >= 4 else 0.0)),
			YardKit.skin("clydesdale_panel", tints[k % tints.size()], 2.4))


## The operations block and the yard's tower at its north-east corner.
func _operations(b: YardKit.Batch) -> void:
	var shell := YardKit.skin("gate_panel", Color(1.5, 1.55, 1.7))
	var glass := YardKit.glow(Color("9fe8ff"), 1.5)
	b.box(Vector3(22.0, 9.0, 18.0), Vector3(FRONT + 11.0, 4.5, -53.0), shell)
	b.box(Vector3(23.0, 0.5, 19.0), Vector3(FRONT + 11.0, 9.25, -53.0), YardKit.skin("gate_plate"))
	for row in range(2):
		b.box(Vector3(0.2, 1.1, 15.0), Vector3(FRONT - 0.05, 3.0 + row * 3.4, -53.0), YardKit.glow(Color("ffe2a8"), 1.6))
	# The tower: a shaft, its cab's glass all round, a mast and a beacon over it.
	var tx := FRONT + 5.0
	var tz := -70.0
	b.box(Vector3(6.0, 25.0, 6.0), Vector3(tx, 12.5, tz), shell)
	b.box(Vector3(9.4, 0.6, 9.4), Vector3(tx, 25.3, tz), YardKit.skin("gate_plate"))
	b.box(Vector3(8.6, 2.6, 8.6), Vector3(tx, 26.9, tz), glass)
	b.box(Vector3(9.8, 0.7, 9.8), Vector3(tx, 28.5, tz), YardKit.skin("gate_plate"))
	b.box(Vector3(0.3, 7.0, 0.3), Vector3(tx + 2.0, 32.3, tz + 2.0), YardKit.skin("gate_dark"))
	b.cyl(1.6, 1.6, 0.4, 10, Vector3(tx - 2.0, 29.6, tz - 1.5), YardKit.skin("kite_plate"), Vector3(0.5, 0.0, 0.0))
	_blink(Vector3(tx + 2.0, 36.0, tz + 2.0), Color("ff2a1a"), 1.6)
	YardKit.words(self, "CARE", Vector3(FRONT - 0.12, 7.4, -53.0), 1.5, Color("60ffb0"), Vector3(0.0, -PI * 0.5, 0.0))


## The fuel farm at the yard's south-east: three tanks in a bund, piped together.
func _fuel_farm(b: YardKit.Batch) -> void:
	var tank := YardKit.skin("kite_plate", Color(0.85, 0.86, 0.88))
	var pipe := YardKit.skin("gate_plate")
	for k in range(3):
		var z := -1.0 + k * 8.0
		b.cyl(3.3, 3.3, 7.0, 12, Vector3(FRONT + 6.0, 3.5, z), tank)
		b.cyl(0.4, 3.3, 1.0, 12, Vector3(FRONT + 6.0, 7.5, z), tank)
		b.box(Vector3(6.8, 0.5, 0.5), Vector3(FRONT + 6.0, 5.0, z), YardKit.hazard(1.0))
		b.box(Vector3(0.3, 0.3, 8.0), Vector3(FRONT + 2.3, 1.0, z + 4.0), pipe)
	b.box(Vector3(0.5, 1.2, 28.0), Vector3(FRONT + 1.2, 0.6, 7.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62)))
	b.box(Vector3(4.0, 3.2, 5.0), Vector3(FRONT + 4.0, 1.6, 20.0), YardKit.skin("badger_panel"))
	_blink(Vector3(FRONT + 6.0, 8.4, 7.0), Color("ff2a1a"), 2.0)


## The capital's blocks behind the rows, their windows lit: what the yard is inside of.
func _build_city() -> void:
	var b := YardKit.Batch.new()
	var walls := [Color("3a3f4c"), Color("4a4650"), Color("343c48"), Color("50484a")]
	for side in [-1.0, 1.0]:
		var z := 34.0
		while z > WALL_Z + 14.0:
			var w := _rng.randf_range(16.0, 26.0)
			var d := _rng.randf_range(16.0, 24.0)
			var tall := _rng.randf_range(26.0, 58.0)
			var x: float = side * (FRONT + 22.0 + d * 0.5 + _rng.randf_range(0.0, 5.0))
			var skin := YardKit.facade(_rng.randi_range(1, 6), walls[_rng.randi_range(0, walls.size() - 1)], _rng.randf_range(0.2, 0.45))
			b.box(Vector3(d, tall, w), Vector3(x, tall * 0.5, z - w * 0.5), skin)
			if _rng.randf() < 0.6:
				var back := _rng.randf_range(50.0, 96.0)
				b.box(Vector3(d, back, w * 0.8), Vector3(x + side * (d + 6.0), back * 0.5, z - w * 0.5), YardKit.facade(_rng.randi_range(1, 6), walls[_rng.randi_range(0, walls.size() - 1)], 0.3))
			z -= w + _rng.randf_range(3.0, 7.0)
	b.build(self)


## The wall across the yard's north end and the gate in it, the Arsenal's own models at a
## building's size: the Frames sortie through it.
func _build_wall() -> void:
	if MechView3D.has_model("gate"):
		var g := _structure("gate")
		g.position = Vector3(0.0, 0.0, WALL_Z)
		g.rotation.y = PI   # its portcullis toward the yard
		add_child(g)
	if MechView3D.has_model("wall"):
		var step := 62.0 * STRUCTURE_M
		var first := 104.0 * STRUCTURE_M + step * 0.5
		for k in range(9):
			for side in [-1.0, 1.0]:
				var w := _structure("wall")
				w.position = Vector3(side * (first + k * step), 0.0, WALL_Z)
				w.rotation.y = PI
				add_child(w)


func _structure(id: String) -> Node3D:
	var node: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
	MechView3D.toon(node, "arsenal", "clean", {}, false)
	node.scale = Vector3.ONE * STRUCTURE_M
	return node


## The yard's lamps: four masts between the hangars, each a pool of light on the ground and a
## beam through the dusk.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	var pole := YardKit.skin("gate_dark")
	var glass := YardKit.glow(Color("fff1d0"), 3.4)
	for at in [Vector3(-FRONT + 1.0, 0.0, -36.0), Vector3(-FRONT + 1.0, 0.0, -5.0), Vector3(FRONT - 1.0, 0.0, -41.0), Vector3(FRONT - 1.0, 0.0, -9.0)]:
		var side := signf(at.x)
		b.box(Vector3(0.35, 17.0, 0.35), Vector3(at.x, 8.5, at.z), pole)
		b.box(Vector3(2.6, 0.3, 0.5), Vector3(at.x - side * 1.0, 17.0, at.z), pole)
		b.box(Vector3(1.5, 0.35, 1.1), Vector3(at.x - side * 2.0, 16.75, at.z), glass)
		var pool := Vector3(at.x - side * 7.5, 0.0, at.z)
		var beam := YardKit.beam(self, Vector3(0.0, 16.6, 0.0), 6.0, Color("ffe9c0"), 0.02)
		beam.position = Vector3((at.x - side * 2.0 + pool.x) * 0.5, 8.3, at.z)
		beam.rotation.z = -side * atan2(absf(pool.x - (at.x - side * 2.0)), 16.6)
		var spot := SpotLight3D.new()
		spot.position = Vector3(at.x - side * 2.0, 16.5, at.z)
		spot.light_color = Color("ffe6bc")
		spot.light_energy = 16.0
		spot.spot_range = 40.0
		spot.spot_angle = 34.0
		spot.spot_attenuation = 0.5
		spot.transform = Transform3D(Basis.looking_at(pool - spot.position, Vector3.FORWARD), spot.position)
		add_child(spot)
	b.build(self, false)


## A light that blinks: an aircraft warning on a roof, a beacon.
func _blink(at: Vector3, colour: Color, period: float) -> void:
	var mat := YardKit.own(YardKit.glow(colour, 4.0))
	var m := SphereMesh.new()
	m.radius = 0.35
	m.height = 0.7
	m.radial_segments = 6
	m.rings = 3
	YardKit.part(self, m, mat, at, false)
	_blinks.append([mat, period, _rng.randf() * period, 4.0])


# ---------------------------------------------------------------- the circuit

## The Frames' way round the yard and the stops along it: the circuit's corners with their
## distance round; and for a stop where a Frame stands (`at`), its way in off its lane and out
## onto it again (`in`, `out`, leaving the lane at `in_s` round the circuit and joining it at
## `out_s`), the stretch a move out of it holds from (`from_s`) and a move into it holds up to
## (`upto_s`), where its marshal waves from and waits (`spot`, `rest`), and where its mechanic
## waits and works (`bench`, `work`).
func _build_circuit() -> void:
	var corners := [Vector2(LANE, SOUTH), Vector2(LANE, NORTH), Vector2(0.0, NORTH - TURN), Vector2(-LANE, NORTH), Vector2(-LANE, SOUTH), Vector2(0.0, SOUTH + TURN)]
	var s := 0.0
	for i in range(corners.size()):
		_loop.append([corners[i], s])
		s += (corners[(i + 1) % corners.size()] as Vector2).distance_to(corners[i])
	_loop_m = s
	var paint := YardKit.Batch.new()
	var n := 1
	for z in [6.0, -25.0, -46.0]:   # the east side's lay-bys, north up the lane
		_lay_by(1.0, z)
		_paint_bay(paint, Vector3(BAY, 0.0, z), -1.0, str(n))
		n += 1
	_hold()
	for z in [-47.0, -19.0, 5.0]:   # the west side's, south down it
		_lay_by(-1.0, z)
		_paint_bay(paint, Vector3(-BAY, 0.0, z), 1.0, str(n))
		n += 1
	paint.build(self, false)


## Where on the circuit a lane's point at `z` stands: the east lane (`side` 1) counts north from
## its south end, the west lane south from its north end.
func _lane_s(side: float, z: float) -> float:
	return (SOUTH - z) if side > 0.0 else float(_loop[3][1]) + (z - NORTH)


func _lay_by(side: float, z: float) -> void:
	var ahead := -side   # the east lane runs north (-z), the west lane south
	var s := _lane_s(side, z)
	_stations.append({
		"at": Vector3(side * BAY, 0.0, z), "from_s": s - 3.0, "upto_s": s + 3.0, "in_s": s - PULL, "out_s": s + PULL,
		"in": [Vector3(side * LANE, 0.0, z - ahead * PULL), Vector3(side * BAY, 0.0, z - ahead * 4.0), Vector3(side * BAY, 0.0, z)],
		"out": [Vector3(side * BAY, 0.0, z + ahead * 4.0), Vector3(side * LANE, 0.0, z + ahead * PULL)],
		"spot": Vector3(side * (FRONT - 2.4), 0.0, z + ahead * 9.5), "rest": Vector3(side * (FRONT - 1.6), 0.0, z + ahead * 12.0),
		"bench": Vector3(side * (FRONT - 0.9), 0.0, z - ahead * 3.0), "work": Vector3(side * (BAY + 4.6), 0.0, z - ahead * 1.2),
		"marshal": null, "mechanic": null, "holder": -1, "halt": 0.0})


## The hold before the gate: off the east lane's end, standing square to the gate; out of it a
## Frame turns about and takes the west lane.
func _hold() -> void:
	_stations.append({
		"at": Vector3(0.0, 0.0, -90.0), "from_s": _lane_s(1.0, NORTH + 4.0), "upto_s": _lane_s(-1.0, NORTH + 2.0),
		"in_s": _lane_s(1.0, NORTH + 4.0), "out_s": _lane_s(-1.0, NORTH + 2.0),
		"in": [Vector3(LANE, 0.0, NORTH + 4.0), Vector3(1.5, 0.0, -80.0), Vector3(0.0, 0.0, -90.0)],
		"out": [Vector3(-1.5, 0.0, -80.0), Vector3(-LANE, 0.0, NORTH + 2.0)],
		"spot": Vector3(6.5, 0.0, -98.0), "rest": Vector3(10.0, 0.0, -99.0),
		"bench": Vector3.ZERO, "work": Vector3.ZERO,
		"marshal": null, "mechanic": null, "holder": -1, "halt": 0.0})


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

func _build_crew() -> void:
	var benches := YardKit.Batch.new()
	for i in range(_stations.size()):
		var st: Dictionary = _stations[i]
		if (st["bench"] as Vector3) != Vector3.ZERO and i % 3 != 0:
			var bx := signf((st["bench"] as Vector3).x)
			benches.box(Vector3(0.7, 1.0, 1.6), Vector3(bx * (FRONT - 0.2), 0.5, (st["bench"] as Vector3).z), YardKit.skin("clydesdale_panel", Color(0.75, 0.3, 0.2), 1.6))
		var marshal := _tech("marshal", st["rest"])
		marshal.face(st["at"])
		st["marshal"] = marshal
		if (st["bench"] as Vector3) != Vector3.ZERO and i % 3 != 0:
			var mech := _tech("mechanic", st["bench"])
			mech.stand("work", -signf((st["bench"] as Vector3).x) * PI * 0.5)
			st["mechanic"] = mech
	benches.build(self)
	# Two at each open door, talking; two walking the fronts.
	for door in [Vector3(-FRONT - 2.0, 0.0, -45.0), Vector3(-FRONT - 3.0, 0.0, -15.0), Vector3(FRONT + 2.5, 0.0, -31.0)]:
		var a := _tech("mechanic", door)
		var b := _tech("loader", door + Vector3(0.4, 0.0, 1.1))
		a.stand("talk")
		b.stand("talk")
		a.face(b.position)
		b.face(a.position)
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var x := side * (FRONT - 0.7)
		var walker := _tech("loader" if k == 0 else "officer", Vector3(x, 0.0, 12.0 - k * 30.0))
		walker.walk([Vector3(x, 0.0, -62.0), Vector3(x, 0.0, 16.0)], "stand", Tech.WALK_SPEED, true)
	_build_tug()


func _tech(role: String, at: Vector3) -> Tech:
	var t := Tech.make(role, _techs.size() * 7 + 3)
	t.position = at
	add_child(t)
	_techs.append(t)
	return t


## The tug: a cab and a flat bed with a crate on it, shuttling up and down the yard's middle.
func _build_tug() -> void:
	_tug = Node3D.new()
	var b := YardKit.Batch.new()
	var paint := YardKit.flat(Color("e8b820"))
	var dark := YardKit.flat(Color("17181a"))
	b.box(Vector3(1.5, 0.5, 3.6), Vector3(0.0, 0.55, 0.0), paint)
	b.box(Vector3(1.4, 1.0, 1.1), Vector3(0.0, 1.2, -1.1), paint)
	b.box(Vector3(1.2, 0.5, 0.1), Vector3(0.0, 1.35, -1.66), YardKit.flat(Color("0a0d12"), 0.1, 0.5))
	b.box(Vector3(1.3, 0.9, 1.6), Vector3(0.0, 1.25, 0.7), YardKit.skin("clydesdale_panel", Color(0.8, 0.5, 0.3), 1.6, 0.92, 0.0, true))
	for x in [-0.8, 0.8]:
		for z in [-1.2, 1.2]:
			b.cyl(0.38, 0.38, 0.3, 8, Vector3(x, 0.38, z), dark, Vector3(0.0, 0.0, PI * 0.5))
	b.build(_tug)
	var beacon := YardKit.own(YardKit.glow(Color("ffb020"), 4.0))
	YardKit.part(_tug, YardKit.box_mesh(Vector3(0.25, 0.2, 0.25)), beacon, Vector3(0.0, 1.85, -1.1), false)
	_blinks.append([beacon, 0.7, 0.0, 4.0])
	var driver := Tech.make("loader", 5)
	driver.position = Vector3(0.0, 0.25, -0.2)
	driver.stand("crouch")
	_tug.add_child(driver)
	_techs.append(driver)
	_tug_route = PackedVector3Array([Vector3(0.9, 0.0, SOUTH - 9.0), Vector3(0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, SOUTH - 9.0)])
	_tug.position = _tug_route[0]
	add_child(_tug)


func _tick_tug(delta: float) -> void:
	if _tug_wait > 0.0:
		_tug_wait -= delta
		return
	var to := _tug_route[_tug_leg]
	var d := to - _tug.position
	var go := 3.2 * delta
	if d.length() <= go:
		_tug.position = to
		_tug_leg = (_tug_leg + 1) % _tug_route.size()
		if _tug_leg % 2 == 1:
			_tug_wait = 0.0 if debug else _rng.randf_range(3.0, 9.0)   # a stop at each end
		return
	_tug.position += d.normalized() * go
	_tug.rotation.y = lerp_angle(_tug.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 4.0))


# ---------------------------------------------------------------- the Frames

## The Frames in the yard are `frames` now (as `setup`'s): the ones that stood there leave it and
## these stand at stops of their own, the place as it was.
func show_frames(frames: Array) -> void:
	for f in _frames:
		(f["actor"] as Node).queue_free()
	_frames = []
	for st in _stations:
		st["holder"] = -1
		st["halt"] = 0.0
	_build_frames(frames)


func _build_frames(frames: Array) -> void:
	var free: Array = range(_stations.size())
	for f in frames:
		if _frames.size() >= MAX_FRAMES:
			break
		var actor := FrameActor.make(_db, str(f.get("chassis", "")), f.get("plan", []), f.get("paint", {}), int(f.get("uid", _frames.size())), "map")
		if actor == null:
			continue
		var at: int = free[_rng.randi_range(0, free.size() - 1)]
		free.erase(at)
		var st: Dictionary = _stations[at]
		add_child(actor)
		actor.put(st["at"], _stop_yaw(st))
		st["holder"] = _frames.size()
		_frames.append({"actor": actor, "station": at, "wait": _rng.randf_range(1.0, STAND.y), "to": -1, "arc": Vector2.ZERO})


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
		if int(f["to"]) >= 0:
			continue
		f["wait"] = float(f["wait"]) - delta
		if float(f["wait"]) > 0.0 or movers >= MAX_MOVERS:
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
	var to: int = open[1] if open.size() > 1 and _rng.randf() < 0.3 else open[0]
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
	f["wait"] = 0.5 if debug else _rng.randf_range(STAND.x, STAND.y)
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
			work.x = signf(work.x) * (BAY + actor.extent.x * 0.5 + 0.9)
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
	_camera = Camera3D.new()
	_camera.fov = 64.0
	_camera.near = 0.5
	_camera.far = 600.0
	_eye = Vector3(0.8, 15.5, 40.0)
	_camera.transform = Transform3D(Basis.looking_at(Vector3(0.0, 1.5, -34.0) - _eye, Vector3.UP), _eye)
	add_child(_camera)
	_camera.add_child(MechView3D.sheen_light())
	_camera.current = true


## Look from `eye` at `target` through a lens of `fov` degrees, top to bottom.
func look(eye: Vector3, target: Vector3, fov: float) -> void:
	_eye = eye
	_camera.fov = fov
	_camera.transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)


## A frame of the yard.
func tick(delta: float) -> void:
	_clock += delta
	_tick_frames(delta)
	_tick_crew(delta)
	_tick_tug(delta)
	for t in _techs:
		(t as Tech).tick(delta)
	for bl in _blinks:
		var on := fmod(_clock + float(bl[2]), float(bl[1])) < float(bl[1]) * 0.35
		(bl[0] as StandardMaterial3D).emission_energy_multiplier = float(bl[3]) if on else 0.15
	for k in range(_rift_glow.size()):
		(_rift_glow[k] as StandardMaterial3D).emission_energy_multiplier = 1.5 + 0.5 * sin(_clock * (1.3 + k * 0.9)) + 0.25 * sin(_clock * 7.1 + k)
	if _camera != null:   # the mast sways a hand's breadth
		_camera.position = _eye + Vector3(sin(_clock * 0.21) * 0.25, sin(_clock * 0.33) * 0.12, 0.0)
