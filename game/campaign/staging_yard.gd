class_name StagingYard
extends StagingSet

## The yard inside the capital's wall, seen from a mast at its south end: hangars either side, the
## city's blocks behind them, the Arsenal's gate at the far end. The Frames work round it between
## lay-bys in front of the hangars and a hold before the gate; the rest of the crew talk at the
## open doors, walk the fronts, carry from the depot when it is busy, and run a tug up the middle.

const FRONT := 16.5          # the hangars' fronts, either side of the yard's middle
const LANE := 4.4            # a lane's middle: north up the east one, south down the west
const BAY := 10.9            # a lay-by's middle
const SOUTH := 34.0          # where the lanes turn round, under the lens
const NORTH := -66.0         # and where they turn before the gate
const TURN := 8.0            # how far past its lanes' ends a turn's apex stands
const WALL_Z := -112.0       # the wall's line


func measures() -> Dictionary:
	return {"lane": LANE, "bay": BAY, "front": FRONT, "south": SOUTH, "north": NORTH, "turn": TURN}


func rift() -> Array:
	return [Vector3(-46.0, 52.0, WALL_Z - 330.0), 1.0]


func build() -> void:
	_build_ground()
	_build_rows()
	_build_city()
	_build_wall()
	_build_lamps()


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
	b.build(ground, false)


func stops() -> void:
	var paint := YardKit.Batch.new()
	var n := 1
	for z in [6.0, -25.0, -46.0]:   # the east side's lay-bys, north up the lane
		ground.lay_by(1.0, z)
		paint_bay(paint, Vector3(BAY, 0.0, z), -1.0, str(n))
		n += 1
	ground.hold()
	for z in [-47.0, -19.0, 5.0]:   # the west side's, south down it
		ground.lay_by(-1.0, z)
		paint_bay(paint, Vector3(-BAY, 0.0, z), 1.0, str(n))
		n += 1
	paint.build(ground, false)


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
	b.build(ground)


## A hangar on the yard's `side` (-1 west, 1 east) from `z0` north to `z1`: a shed of panels on a
## dark footing under a ridge roof, its door open on a lit floor with a crane's beam and racks.
func _hangar(b: YardKit.Batch, side: float, z0: float, z1: float, number: String) -> void:
	var shell := YardKit.skin("kite_panel", Color(0.78, 0.8, 0.82))
	var foot := YardKit.skin("gate_plate", Color(0.9, 0.9, 0.95))
	var roof := YardKit.skin("badger_plate", Color(0.6, 0.62, 0.66))
	var dark := YardKit.skin("gate_dark")
	var floor_m := YardKit.skin("concrete", Color(0.42, 0.43, 0.46), 4.0)
	var lamp := ground.inside(Color("ffe6b0"), 2.4)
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
	YardKit.words(ground, number, Vector3(x0 - side * 0.38, tall - 1.45, zc), 1.9, ground.painted(Color("f4f4ee")), Vector3(0.0, -side * PI * 0.5, 0.0))
	b.box(Vector3(0.2, 0.3, wide * 0.8), Vector3(x0 - side * 0.3, tall - 0.2, zc), ground.lit(Color("ffe6b0"), 2.4))   # a strip under the eaves
	# The shed's own light, out through its door onto the lay-by.
	ground.glow_light(Vector3(x0 + side * 6.0, 8.0, zc), Color("ffdca0"), 9.0 * ground.light("indoors"), 26.0)
	ground.blink(Vector3(xc, tall + 4.4, zc), Color("ff2a1a"), 2.4)


## The depot at the yard's south-west: a low store, containers stacked before it.
func _depot(b: YardKit.Batch) -> void:
	var shell := YardKit.skin("badger_panel", Color(0.72, 0.74, 0.76))
	b.box(Vector3(20.0, 8.0, 22.0), Vector3(-FRONT - 12.0, 4.0, 8.0), shell)
	b.box(Vector3(21.0, 0.5, 23.0), Vector3(-FRONT - 12.0, 8.25, 8.0), YardKit.skin("gate_plate"))
	b.box(Vector3(0.3, 0.5, 14.0), Vector3(-FRONT - 1.9, 6.4, 8.0), ground.lit(Color("ffe6b0"), 2.0))
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.78, 0.66, 0.24), Color(0.3, 0.52, 0.4), Color(0.7, 0.7, 0.72)]
	for k in range(7):
		var cz := -1.0 + (k % 4) * 6.6
		var cy := 1.3 + (2.6 if k >= 4 else 0.0)
		b.box(Vector3(2.4, 2.6, 6.0), Vector3(-FRONT - 1.3 + (0.3 if k >= 4 else 0.0), cy, cz + (2.2 if k >= 4 else 0.0)),
			YardKit.skin("clydesdale_panel", tints[k % tints.size()], 2.4))


## The operations block and the yard's tower at its north-east corner.
func _operations(b: YardKit.Batch) -> void:
	var shell := YardKit.skin("gate_panel", Color(1.5, 1.55, 1.7))
	var glass := ground.inside(Color("9fe8ff"), 1.5)
	b.box(Vector3(22.0, 9.0, 18.0), Vector3(FRONT + 11.0, 4.5, -53.0), shell)
	b.box(Vector3(23.0, 0.5, 19.0), Vector3(FRONT + 11.0, 9.25, -53.0), YardKit.skin("gate_plate"))
	for row in range(2):
		b.box(Vector3(0.2, 1.1, 15.0), Vector3(FRONT - 0.05, 3.0 + row * 3.4, -53.0), ground.inside(Color("ffe2a8"), 1.6))
	# The tower: a shaft, its cab's glass all round, a mast and a beacon over it.
	var tx := FRONT + 5.0
	var tz := -70.0
	b.box(Vector3(6.0, 25.0, 6.0), Vector3(tx, 12.5, tz), shell)
	b.box(Vector3(9.4, 0.6, 9.4), Vector3(tx, 25.3, tz), YardKit.skin("gate_plate"))
	b.box(Vector3(8.6, 2.6, 8.6), Vector3(tx, 26.9, tz), glass)
	b.box(Vector3(9.8, 0.7, 9.8), Vector3(tx, 28.5, tz), YardKit.skin("gate_plate"))
	b.box(Vector3(0.3, 7.0, 0.3), Vector3(tx + 2.0, 32.3, tz + 2.0), YardKit.skin("gate_dark"))
	b.cyl(1.6, 1.6, 0.4, 10, Vector3(tx - 2.0, 29.6, tz - 1.5), YardKit.skin("kite_plate"), Vector3(0.5, 0.0, 0.0))
	ground.blink(Vector3(tx + 2.0, 36.0, tz + 2.0), Color("ff2a1a"), 1.6)
	YardKit.words(ground, "CARE", Vector3(FRONT - 0.12, 7.4, -53.0), 1.5, Color("60ffb0"), Vector3(0.0, -PI * 0.5, 0.0))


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
	ground.blink(Vector3(FRONT + 6.0, 8.4, 7.0), Color("ff2a1a"), 2.0)


## The capital's blocks behind the rows, as many of their windows lit as the hour has: what the
## yard is inside of.
func _build_city() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var walls := [Color("3a3f4c"), Color("4a4650"), Color("343c48"), Color("50484a")]
	var lit := ground.light("windows")
	var energy := ground.light("window_energy")
	for side in [-1.0, 1.0]:
		var z := 34.0
		while z > WALL_Z + 14.0:
			var w := rng.randf_range(16.0, 26.0)
			var d := rng.randf_range(16.0, 24.0)
			var tall := rng.randf_range(26.0, 58.0)
			var x: float = side * (FRONT + 22.0 + d * 0.5 + rng.randf_range(0.0, 5.0))
			var skin := YardKit.facade(rng.randi_range(1, 6), walls[rng.randi_range(0, walls.size() - 1)], lit * rng.randf_range(0.67, 1.5), Color(1.0, 0.82, 0.5), 24.0, energy)
			b.box(Vector3(d, tall, w), Vector3(x, tall * 0.5, z - w * 0.5), skin)
			if rng.randf() < 0.6:
				var back := rng.randf_range(50.0, 96.0)
				b.box(Vector3(d, back, w * 0.8), Vector3(x + side * (d + 6.0), back * 0.5, z - w * 0.5),
					YardKit.facade(rng.randi_range(1, 6), walls[rng.randi_range(0, walls.size() - 1)], lit, Color(1.0, 0.82, 0.5), 24.0, energy))
			z -= w + rng.randf_range(3.0, 7.0)
	b.build(ground)


## The wall across the yard's north end and the gate in it, the Arsenal's own models at a
## building's size: the Frames sortie through it.
func _build_wall() -> void:
	if MechView3D.has_model("gate"):
		var g := ground.structure("gate")
		g.position = Vector3(0.0, 0.0, WALL_Z)
		g.rotation.y = PI   # its portcullis toward the yard
		ground.add_child(g)
	if MechView3D.has_model("wall"):
		var step := 62.0 * StagingGround.STRUCTURE_M
		var first := 104.0 * StagingGround.STRUCTURE_M + step * 0.5
		for k in range(9):
			for side in [-1.0, 1.0]:
				var w := ground.structure("wall")
				w.position = Vector3(side * (first + k * step), 0.0, WALL_Z)
				w.rotation.y = PI
				ground.add_child(w)


## The yard's lamps: masts along the fronts, each a pool of light on the ground and a beam
## through the dusk.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	for at in [Vector3(-FRONT + 1.0, 0.0, -36.0), Vector3(-FRONT + 1.0, 0.0, -5.0), Vector3(FRONT - 1.0, 0.0, -41.0), Vector3(FRONT - 1.0, 0.0, -9.0),
			Vector3(-FRONT + 1.0, 0.0, 11.0), Vector3(FRONT - 1.0, 0.0, 13.5)]:
		ground.lamp(b, at, -signf(at.x))
	b.build(ground, false)


func crew() -> void:
	var hands := int(ground.pace("hands"))
	# Two at an open door, talking: at every door unless it is quiet.
	var doors := [Vector3(-FRONT - 2.0, 0.0, -45.0), Vector3(-FRONT - 3.0, 0.0, -15.0), Vector3(FRONT + 2.5, 0.0, -31.0)]
	for k in range(doors.size() if hands > 0 else 1):
		ground.pair(doors[k])
	# One walking each front: the west's alone at a quiet hour, and at a busy one the west front is
	# the porters', the depot's stores carried up to the second hangar.
	for k in range(2 if hands > 0 else 1):
		if k == 0 and hands >= 2:
			continue
		var x := (-1.0 if k == 0 else 1.0) * (FRONT - 1.6)
		ground.walker("loader" if k == 0 else "officer", Vector3(x, 0.0, 12.0 - k * 30.0), [Vector3(x, 0.0, -62.0), Vector3(x, 0.0, 16.0)])
	if hands >= 2:
		for k in range(2):
			var x := -FRONT + 1.4 + k * 0.4
			ground.porter([Vector3(x, 0.0, -5.0 + k * 1.2), Vector3(x, 0.0, -14.5 - k * 1.4), Vector3(-FRONT - 3.0 - k * 0.8, 0.0, -19.0 - k * 1.6)])
		ground.tech("officer", Vector3(FRONT - 0.6, 0.0, -64.0)).stand("slate", -PI * 0.5)   # and an officer with a slate at the tower's foot
	var middle := [Vector3(0.9, 0.0, SOUTH - 9.0), Vector3(0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, NORTH + 13.0), Vector3(-0.9, 0.0, SOUTH - 9.0)]
	var wheels := int(ground.pace("wheels"))
	if wheels >= 1:
		ground.drive(ground.motor("tug"), middle, 3.2, Vector2(3.0, 9.0))
	if wheels >= 2:   # a second, with a train of stores behind it
		ground.drive(ground.motor("tug"), middle, 2.7, Vector2(4.0, 10.0), [YardWheels.make("trailer_crates"), YardWheels.make("trailer_drums")], 2)
