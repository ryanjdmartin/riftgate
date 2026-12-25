class_name StagingYard
extends StagingSet

## The yard inside the capital, the city on past its own wall. A taxi line runs up its middle to its gatehouse, and
## the Frames stand out of doors on painted sites either side of it: the hangars along the rows
## were built for the light ones and take nothing heavier. The great hall on the west takes any of
## them through its door, and is where a Frame goes when it leaves the scene. The pad is at the
## south-west beside the depot, the fuel farm and the vehicle park across the line from it, the
## operations block and its tower at the north-east, and the city's blocks stand close all round
## but the north, where the wall is, rising the further they stand. The city's line runs on its
## viaduct down the east side and on past the wall, its trains coming and going, with a road under
## it. The crew talk at the doors, walk the roads and cross the line, carry stores out to the first
## site from the apron, and run tugs, lifters, a tanker and a hauler about.

const LINE := 8.0            # half the taxi line's width, up the yard's middle
const STAND := 22.0          # a site's middle from the line's
const APRON := Vector2(-128.0, 80.0)   # the line's ends: before the gate, and at the yard's south
const HALL_AT := Vector3(-37.0, 0.0, -74.0)   # the great hall's door: the middle of its threshold, facing east
const HALL := Vector3(52.0, 24.0, 64.0)       # its front's width, its eaves' height and its depth
const HALL_DOOR := Vector2(28.0, 18.0)
const EAST := 48.0           # the east row's fronts,
const WEST := -48.0          # and the west's
const ROAD := 42.0           # a service road's middle, behind the sites either side
const CROSS := Vector2(-112.0, 50.0)   # where the roads cross the line: before the operations block, and at the south
const PAD := Vector3(-22.0, 0.0, 54.0)
const WALL_Z := -160.0       # the wall's line
const FOOT := Vector3(-20.0, 0.0, -43.0)   # where a person stands for the view from that height: between the great hall and the west row
const VIADUCT := Vector2(80.0, -200.0)     # the city's line on its viaduct: down the east side at this x, and past the wall at this z
const VIADUCT_Y := 24.0      # its deck's top, high enough that a train shows over the wall
const VIADUCT_R := 46.0      # the radius of its turn at the north-east corner
const METRO_SPEED := 13.0    # metres a second a train runs at
const STORES := Vector3(29.0, 0.0, -13.0)  # the stack on the apron that stores go out to the first site from
const STREET_Z := -144.0     # the street the road under the city's line turns east into, short of the wall
const SOUTH_STORE := Rect2(30.0, 92.0, 22.0, 14.0)   # the store at the east road's south end
const STORE_H := 22.0       # its roof

## The sites, in the order the eye should find a Frame on them: where, the way it faces, and the
## flank its crew's kit stands on.
const SITES := [
	[Vector3(STAND, 0.0, -42.0), PI * 0.5, -1.0],
	[Vector3(-STAND, 0.0, -26.0), -PI * 0.5, 1.0],
	[Vector3(-STAND, 0.0, 6.0), -PI * 0.5, 1.0],
	[Vector3(STAND, 0.0, -74.0), PI * 0.5, -1.0],
	[Vector3(STAND, 0.0, 30.0), PI * 0.5, 1.0],
]


func eye(view: String) -> Array:
	match view:
		"foot":   # from beside the great hall, across the line at the first site's Frame head on, the old hangars behind it: whoever is out before the lens stands off the line, and off the ground a Frame turns onto it over
			return foot_view(FOOT, Vector2(0.0, 6.5), FOOT_FILL.x, KIT_ROOM, 1.0, 8.6)
		"roof":   # from the great hall's roof, over the line at the east row: the old hangars' lit doors, the tower, the city's line on its viaduct behind them and the city close behind that
			return [Vector3(-40.0, 32.0, -50.0), Vector3(25.0, 6.0, -47.0), 58.0]
		"air":    # from over the west road, short of the city's blocks behind it by more than the lens's turn swings: across the line at the first site's Frame, the old hangars and the tower, the city's line behind them and the city behind that
			return [Vector3(-66.0, 66.0, 31.0), Vector3(28.0, 0.0, -42.0), 54.0]
		_:        # from a mast on the east row, across the line at the great hall's door, the first site's Frame before it
			return [Vector3(47.0, 13.0, -8.0), Vector3(8.0, 5.5, -52.5), 60.0]


func admits(wide: float, tall: float) -> bool:
	return through(HALL_DOOR, wide, tall)


## A roster's flyer passes over by the strip behind the north wall, south over the great hall,
## across the line at the south crossing and back north behind the east row, past the tower: above
## all that stands in the yard, and clear of the city's blocks on three sides of it.
func pass_way(over: Vector3) -> Array:
	var x := clampf(over.x, 68.0, 72.0)
	var y := clampf(over.y, 37.0, 40.0)
	return banked([Vector3(-300.0, 84.0, -168.0), Vector3(-48.0, 50.0, -168.0), Vector3(-44.0, y, 46.0), Vector3(x, y, 46.0), Vector3(x + 2.0, 52.0, -168.0), Vector3(225.0, 78.0, -168.0)], 52.0)


func build() -> void:
	_build_ground()
	_build_sites()
	_build_hall()
	_build_rows()
	_build_city()
	_build_wall()
	_build_viaduct()
	_build_lamps()
	var stand := YardKit.Batch.new()
	work_stand(stand, FOOT, SITES[0][0])
	stand.build(ground)
	ground.clouds(18)


func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var slab := YardKit.skin("concrete", Color(0.72, 0.72, 0.74), 6.0)
	var tar := YardKit.skin("gravel", Color(0.3, 0.31, 0.34), 5.0)
	var road := YardKit.skin("gravel", Color(0.4, 0.41, 0.44), 5.0)
	var yellow := YardKit.flat(Color("e8b820"))
	var white := YardKit.flat(Color("d8d8d0"))
	b.box(Vector3(1000.0, 1.0, 1000.0), Vector3(0.0, -0.5, -40.0), slab)
	var run := APRON.y - APRON.x
	var mid := (APRON.x + APRON.y) * 0.5
	b.box(Vector3(2.0 * LINE, 0.04, run), Vector3(0.0, 0.02, mid), tar)                          # the line
	for edge in [-LINE, LINE]:
		b.box(Vector3(0.22, 0.02, run), Vector3(edge, 0.05, mid), yellow)
	b.box(Vector3(0.3, 0.02, run - 8.0), Vector3(0.0, 0.05, mid), yellow)                        # its middle
	# The way off the line into the great hall.
	b.box(Vector3(-HALL_AT.x - LINE, 0.04, HALL_DOOR.x), Vector3((HALL_AT.x - LINE) * 0.5, 0.02, HALL_AT.z), tar)
	b.box(Vector3(-HALL_AT.x, 0.02, 0.3), Vector3(HALL_AT.x * 0.5, 0.05, HALL_AT.z), yellow)
	# The hold before the gate, its chevrons pointing at it, and the road on to the gate.
	b.box(Vector3(26.0, 0.04, 24.0), Vector3(0.0, 0.02, APRON.x - 8.0), tar)
	for k in range(10):
		var z := APRON.x + 2.0 - k * 1.7
		b.box(Vector3(5.0, 0.02, 0.5), Vector3(-2.2, 0.06, z), yellow, Vector3(0.0, 0.5, 0.0))
		b.box(Vector3(5.0, 0.02, 0.5), Vector3(2.2, 0.06, z), yellow, Vector3(0.0, -0.5, 0.0))
	# The service roads behind the sites, and where they cross the line.
	for side in [-1.0, 1.0]:
		var z0 := CROSS.x if side > 0.0 else -46.0
		b.box(Vector3(10.0, 0.03, CROSS.y - z0 + 5.0), Vector3(side * ROAD, 0.015, (CROSS.y + z0) * 0.5 + 2.5), road)
		for edge in [-5.0, 5.0]:
			b.box(Vector3(0.16, 0.02, CROSS.y - z0), Vector3(side * ROAD + edge, 0.04, (CROSS.y + z0) * 0.5), white)
	for z in [CROSS.x, CROSS.y]:
		b.box(Vector3(ROAD + 5.0 - LINE, 0.03, 9.0), Vector3((ROAD + 5.0 + LINE) * 0.5, 0.015, z), road)
	# The open apron east of the line, hatched where nothing stands, south of the stores.
	var z1 := STORES.z + 6.0
	while z1 < 16.0:
		b.box(Vector3(14.0, 0.02, 0.3), Vector3(22.0, 0.05, z1), white, Vector3(0.0, 0.6, 0.0))
		z1 += 3.4
	# The road under the city's line, its median the piers stand on, and the street it turns east into
	# short of the wall.
	b.box(Vector3(13.0, 0.03, 700.0), Vector3(VIADUCT.x, 0.016, 200.0), tar)
	b.box(Vector3(2.2, 0.2, 680.0), Vector3(VIADUCT.x, 0.1, 210.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62), 4.0))
	for edge in [-6.3, 6.3]:
		b.box(Vector3(0.16, 0.02, 680.0), Vector3(VIADUCT.x + edge, 0.04, 210.0), white)
	b.box(Vector3(640.0, 0.03, 13.0), Vector3(VIADUCT.x - 6.5 + 320.0, 0.016, STREET_Z), tar)
	b.build(ground, false)


## The sites and their marks, each site's way off the scene (onto the line, along it and in at the
## great hall's door), the pad, and the marshals' posts.
func _build_sites() -> void:
	var b := YardKit.Batch.new()
	var yellow := YardKit.flat(Color("e8b820"))
	var inside := HALL_AT + Vector3(-27.0, 0.0, 0.0)   # where a Frame stands in the hall
	var n := 1
	for s in SITES:
		var at: Vector3 = s[0]
		var way: Array = [Vector3(0.0, 0.0, at.z)]
		var spot: Variant = null
		if is_equal_approx(at.z, HALL_AT.z):   # straight across the line and in: its marshal stands by the door's south post
			spot = Vector3(HALL_AT.x + 7.0, 0.0, HALL_AT.z + HALL_DOOR.x * 0.5 + 4.0)
		else:
			way.append(Vector3(0.0, 0.0, HALL_AT.z))
		way.append(inside)
		ground.site(at, float(s[1]), way, float(s[2]), spot)
		mark_site(at, float(s[1]), str(n))
		b.box(Vector3(LINE, 0.02, 0.3), Vector3(signf(at.x) * LINE * 0.5, 0.05, at.z), yellow)   # its lead onto the line
		n += 1
	b.build(ground, false)
	ground.pad(PAD, 0.0, -PI / 12.0, -1.0)   # its flyer lifts off north over the line, between the city's blocks either side
	mark_pad(PAD, 0.0, Color("e8b820"), YardKit.skin("concrete", Color(0.5, 0.5, 0.53), 6.0))
	ground.post(Vector3(-LINE - 1.6, 0.0, -45.1), Vector3(0.0, 0.0, -45.1))
	ground.post(Vector3(LINE + 1.6, 0.0, -8.0), Vector3(0.0, 0.0, -8.0))
	ground.post(Vector3(-LINE - 2.0, 0.0, 18.0), Vector3(0.0, 0.0, 18.0))


## The great hall: the one roof in the yard a heavy Frame goes under. Portals over its bay, a
## gallery down each side, and stores along its walls.
func _build_hall() -> void:
	var b := YardKit.Batch.new()
	great_hall(b, HALL_AT, -PI * 0.5, HALL, HALL_DOOR, "01")
	b.build(ground)


## The rows either side: two of the old hangars, the operations block with its tower, the vehicle
## park and the fuel farm on the east; a hangar and the depot on the west; the stores on the apron
## east of the line, and the store at the east road's south end.
func _build_rows() -> void:
	var b := YardKit.Batch.new()
	hall(b, Vector3(EAST, 0.0, -62.0), PI * 0.5, Vector3(26.0, 13.0, 18.0), Vector2(15.0, 10.6), "03")
	hall(b, Vector3(EAST, 0.0, -30.0), PI * 0.5, Vector3(26.0, 13.0, 18.0), Vector2(15.0, 10.6), "04")
	hall(b, Vector3(WEST, 0.0, -22.0), -PI * 0.5, Vector3(26.0, 13.0, 18.0), Vector2(15.0, 10.6), "02")
	_depot(b)
	_operations(b)
	_fuel_farm(b)
	_south_store(b)
	_stores(b)
	b.build(ground)
	# The vehicle park: what is not out stands here.
	var parked := [["hauler_cargo", Vector3(EAST + 5.0, 0.0, -6.0)], ["tug", Vector3(EAST + 3.0, 0.0, 1.0)], ["sled_drums", Vector3(EAST + 6.6, 0.0, 1.0)],
		["loader", Vector3(EAST + 3.0, 0.0, 6.0)], ["hauler_tank", Vector3(EAST + 5.0, 0.0, 12.0)]]
	for p in parked:
		var v := YardWheels.make(str(p[0]))
		v.position = p[1]
		v.rotation.y = PI * 0.5   # its nose to the road
		ground.add_child(v)


## The depot on the west, south of its row: a low store, containers stacked before it.
func _depot(b: YardKit.Batch) -> void:
	var shell := YardKit.skin("badger_panel", Color(0.72, 0.74, 0.76))
	b.box(Vector3(20.0, 8.0, 22.0), Vector3(WEST - 14.0, 4.0, 14.0), shell)
	b.box(Vector3(21.0, 0.5, 23.0), Vector3(WEST - 14.0, 8.25, 14.0), YardKit.skin("gate_plate"))
	b.box(Vector3(0.3, 0.5, 14.0), Vector3(WEST - 3.9, 6.4, 14.0), ground.lit(Color("ffe6b0"), 2.0))
	var tints := [Color(0.75, 0.3, 0.2), Color(0.22, 0.4, 0.62), Color(0.78, 0.66, 0.24), Color(0.3, 0.52, 0.4), Color(0.7, 0.7, 0.72)]
	for k in range(7):
		var cz := 5.0 + (k % 4) * 6.6
		var cy := 1.3 + (2.6 if k >= 4 else 0.0)
		b.box(Vector3(2.4, 2.6, 6.0), Vector3(WEST - 1.6 + (0.3 if k >= 4 else 0.0), cy, cz + (2.2 if k >= 4 else 0.0)),
			YardKit.skin("clydesdale_panel", tints[k % tints.size()], 2.4))


## The store at the east road's south end: storeys of panels, a band of lit windows to each, its
## door to the yard, a parapet along its front and a rail round the rest of its roof.
func _south_store(b: YardKit.Batch) -> void:
	var r := SOUTH_STORE
	var at := Vector3(r.get_center().x, 0.0, r.get_center().y)
	var dark := YardKit.skin("gate_dark")
	b.box(Vector3(r.size.x, STORE_H, r.size.y), at + Vector3(0.0, STORE_H * 0.5, 0.0), YardKit.skin("badger_panel", Color(0.72, 0.74, 0.76)))
	b.box(Vector3(r.size.x + 0.6, 0.5, r.size.y + 0.6), at + Vector3(0.0, STORE_H + 0.25, 0.0), YardKit.skin("gate_plate"))
	for row in range(4):
		b.box(Vector3(r.size.x - 4.0, 1.2, 0.2), Vector3(at.x, 4.2 + row * 5.0, r.position.y - 0.06), ground.inside(Color("ffe2a8"), 1.5))
	b.box(Vector3(3.2, 2.8, 0.2), Vector3(r.end.x - 3.0, 1.4, r.position.y - 0.06), ground.inside(Color("ffe6b0"), 1.8))   # its door, open on a lit hall
	b.box(Vector3(4.0, 0.3, 1.4), Vector3(r.end.x - 3.0, 3.1, r.position.y - 0.7), dark)
	b.box(Vector3(r.size.x + 0.6, 0.5, 0.3), Vector3(at.x, STORE_H + 0.75, r.position.y), YardKit.skin("gate_plate"))   # the parapet
	b.box(Vector3(r.size.x, 0.08, 0.08), Vector3(at.x, STORE_H + 1.6, r.end.y), dark)   # the rail round the rest
	for side in [-1.0, 1.0]:
		b.box(Vector3(0.08, 0.08, r.size.y), Vector3(at.x + side * r.size.x * 0.5, STORE_H + 1.6, at.z), dark)
	for k in range(6):
		b.box(Vector3(0.08, 1.1, 0.08), Vector3(r.position.x + k * r.size.x / 5.0, STORE_H + 1.05, r.end.y), dark)


## The stores on the apron east of the line, that the first site's crew draw on: cases on pallets,
## crates two high, and a power cart standing by.
func _stores(b: YardKit.Batch) -> void:
	var tints := [Color(0.42, 0.46, 0.34), Color(0.5, 0.52, 0.56), Color(0.75, 0.3, 0.2)]
	for k in range(6):
		var at := STORES + Vector3(1.6 + (k % 3) * 1.9, 0.7 + int(k / 3.0) * 1.4, 2.6)
		b.box(Vector3(1.6, 1.4, 1.6), at, YardKit.skin("clydesdale_panel", tints[k % tints.size()], 1.6))
	for at in [STORES + Vector3(-0.6, 0.0, -0.4), STORES + Vector3(0.8, 0.0, -1.2), STORES + Vector3(2.4, 0.0, -0.3)]:
		ground.add_child(YardKit.cases(at, 0.3))
	var cart := YardWheels.make("cart_power")
	cart.position = STORES + Vector3(-3.2, 0.0, 3.0)
	cart.rotation.y = PI * 0.5
	ground.add_child(cart)


## The operations block and the yard's tower at its north-east corner.
func _operations(b: YardKit.Batch) -> void:
	var shell := YardKit.skin("gate_panel", Color(1.5, 1.55, 1.7))
	var glass := ground.inside(Color("9fe8ff"), 1.5)
	var zc := -104.0
	b.box(Vector3(22.0, 9.0, 18.0), Vector3(EAST + 11.0, 4.5, zc), shell)
	b.box(Vector3(23.0, 0.5, 19.0), Vector3(EAST + 11.0, 9.25, zc), YardKit.skin("gate_plate"))
	for row in range(2):
		b.box(Vector3(0.2, 1.1, 15.0), Vector3(EAST - 0.05, 3.0 + row * 3.4, zc), ground.inside(Color("ffe2a8"), 1.6))
	# The tower: a shaft, its cab's glass all round, a mast and a beacon over it.
	var tx := EAST + 5.0
	var tz := -86.0
	b.box(Vector3(6.0, 25.0, 6.0), Vector3(tx, 12.5, tz), shell)
	b.box(Vector3(9.4, 0.6, 9.4), Vector3(tx, 25.3, tz), YardKit.skin("gate_plate"))
	b.box(Vector3(8.6, 2.6, 8.6), Vector3(tx, 26.9, tz), glass)
	b.box(Vector3(9.8, 0.7, 9.8), Vector3(tx, 28.5, tz), YardKit.skin("gate_plate"))
	b.box(Vector3(0.3, 7.0, 0.3), Vector3(tx + 2.0, 32.3, tz + 2.0), YardKit.skin("gate_dark"))
	b.cyl(1.6, 1.6, 0.4, 10, Vector3(tx - 2.0, 29.6, tz - 1.5), YardKit.skin("kite_plate"), Vector3(0.5, 0.0, 0.0))
	ground.blink(Vector3(tx + 2.0, 36.0, tz + 2.0), Color("ff2a1a"), 1.6)
	YardKit.words(ground, "CARE", Vector3(EAST - 0.12, 7.4, zc), 1.5, Color("60ffb0"), Vector3(0.0, -PI * 0.5, 0.0))


## The fuel farm at the yard's south-east: three tanks in a bund, piped together.
func _fuel_farm(b: YardKit.Batch) -> void:
	var tank := YardKit.skin("kite_plate", Color(0.85, 0.86, 0.88))
	var pipe := YardKit.skin("gate_plate")
	for k in range(3):
		var z := 58.0 + k * 8.0
		b.cyl(3.3, 3.3, 7.0, 12, Vector3(EAST + 8.0, 3.5, z), tank)
		b.cyl(0.4, 3.3, 1.0, 12, Vector3(EAST + 8.0, 7.5, z), tank)
		b.box(Vector3(6.8, 0.5, 0.5), Vector3(EAST + 8.0, 5.0, z), YardKit.hazard(1.0))
		b.box(Vector3(0.3, 0.3, 8.0), Vector3(EAST + 4.3, 1.0, z + 4.0), pipe)
	b.box(Vector3(0.5, 1.2, 28.0), Vector3(EAST + 3.2, 0.6, 66.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62)))
	b.box(Vector3(4.0, 3.2, 5.0), Vector3(EAST + 6.0, 1.6, 84.0), YardKit.skin("badger_panel"))
	ground.blink(Vector3(EAST + 8.0, 8.4, 66.0), Color("ff2a1a"), 2.0)


## The capital's blocks close round the yard on every side but the north, behind its rows and its
## south end, rising the further they stand from it, as many of their windows lit as the hour has:
## what the yard is inside of.
func _build_city() -> void:
	var b := YardKit.Batch.new()
	var rng := ground.rng
	var walls := [Color("3a3f4c"), Color("4a4650"), Color("343c48"), Color("50484a")]
	var roof := YardKit.flat(Color("23262c"))
	var lit := ground.light("windows")
	var energy := ground.light("window_energy")
	var east := VIADUCT.x + 12.0
	for region in [Rect2(east, STREET_Z + 8.0, 200.0, 334.0), Rect2(-300.0, WALL_Z + 10.0, 194.0, 340.0), Rect2(-104.0, -36.0, 24.0, 132.0),
			Rect2(-300.0, VIADUCT.y - 150.0, 288.0, 136.0), Rect2(12.0, VIADUCT.y - 150.0, 288.0, 136.0),
			Rect2(-104.0, SOUTH_STORE.end.y + 2.0, VIADUCT.x - 8.0 + 104.0, 160.0)]:
		var r: Rect2 = region
		var z := r.position.y
		while z < r.end.y - 8.0:
			var deep := minf(rng.randf_range(18.0, 28.0), r.end.y - z)
			var x := r.position.x + rng.randf_range(0.0, 6.0)
			while x < r.end.x - 10.0:
				var wide := minf(rng.randf_range(16.0, 30.0), r.end.x - x)
				var at := Vector3(x + wide * 0.5, 0.0, z + deep * 0.5)
				var off := Vector2(at.x, at.z + 40.0).length()   # from the yard's middle
				var tall := rng.randf_range(26.0, 64.0) * (1.5 if rng.randf() < 0.18 else 1.0) * (1.0 + maxf(0.0, off - 80.0) / 150.0)
				var skin := YardKit.facade(rng.randi_range(1, 6), walls[rng.randi_range(0, walls.size() - 1)], lit * [0.7, 1.0, 1.4][rng.randi_range(0, 2)], Color(1.0, 0.82, 0.5), 24.0, energy)
				b.box(Vector3(wide, tall, deep), at + Vector3(0.0, tall * 0.5, 0.0), skin)
				b.box(Vector3(wide + 0.6, 0.6, deep + 0.6), at + Vector3(0.0, tall + 0.3, 0.0), roof)
				if rng.randf() < 0.5:   # what stands on a roof: a plant room, a tank
					b.box(Vector3(wide * 0.3, 3.0, deep * 0.3), at + Vector3(wide * rng.randf_range(-0.2, 0.2), tall + 2.1, deep * rng.randf_range(-0.2, 0.2)), roof)
				if tall > 100.0:
					ground.blink(at + Vector3(0.0, tall + 1.2, 0.0), Color("ff2a1a"), rng.randf_range(1.8, 3.0), null, 0.6)
				x += wide + rng.randf_range(4.0, 9.0)
			z += deep + rng.randf_range(5.0, 10.0)
	ground.skyline(b, 400.0, 480.0)
	b.build(ground)


## The yard's own wall across its north end and the gatehouse in it, and the city's ground past it.
func _build_wall() -> void:
	ground.rampart(Vector3(0.0, 0.0, WALL_Z), PI, 15, true)
	var b := YardKit.Batch.new()
	b.box(Vector3(1000.0, 0.04, 372.0), Vector3(0.0, 0.0, WALL_Z - 194.0), YardKit.skin("concrete", Color(0.34, 0.34, 0.36), 6.0))
	b.box(Vector3(14.0, 0.04, 372.0), Vector3(0.0, 0.01, WALL_Z - 194.0), YardKit.skin("concrete", Color(0.25, 0.26, 0.29), 5.0))   # the avenue on from the gate
	b.build(ground, false)


## The city's line on its viaduct: down the east side over the road's median, round the yard's
## north-east corner over the wall, and west past it, two tracks on a deck with its parapets and
## lamps; and its trains, three cars each, two to a track, each way along its own.
func _build_viaduct() -> void:
	var b := YardKit.Batch.new()
	var conc := YardKit.skin("concrete", Color(0.66, 0.66, 0.7), 4.0)
	var dark := YardKit.skin("gate_dark")
	var steel := YardKit.flat(Color("a8aeb6"), 0.3, 0.85)
	var centre := Vector2(VIADUCT.x - VIADUCT_R, VIADUCT.y + VIADUCT_R)   # its turn's middle
	var south := 420.0
	var west := -460.0
	var spans: Array = [[Vector3(VIADUCT.x, 0.0, south), Vector3(VIADUCT.x, 0.0, centre.y)]]   # its line, length by length
	var arc := _arc(centre, VIADUCT_R, 12)
	for k in range(arc.size() - 1):
		spans.append([arc[k], arc[k + 1]])
	spans.append([Vector3(centre.x, 0.0, VIADUCT.y), Vector3(west, 0.0, VIADUCT.y)])
	for span in spans:
		var a: Vector3 = span[0]
		var c: Vector3 = span[1]
		var d := c - a
		var long := d.length()
		var mid := (a + c) * 0.5
		var rot := Vector3(0.0, atan2(d.x, d.z), 0.0)
		var across := Vector3(d.z, 0.0, -d.x).normalized()
		b.box(Vector3(10.0, 1.6, long + 0.4), mid + Vector3(0.0, VIADUCT_Y - 0.8, 0.0), conc, rot)
		for side in [-1.0, 1.0]:
			b.box(Vector3(0.4, 1.0, long + 0.4), mid + across * side * 4.8 + Vector3(0.0, VIADUCT_Y + 0.5, 0.0), conc, rot)
			b.box(Vector3(YardWheels.GAUGE * 2.0, YardWheels.RAIL_TOP, long + 0.4), mid + across * side * 2.2 + Vector3(0.0, VIADUCT_Y + YardWheels.RAIL_TOP * 0.5, 0.0), steel, rot)   # a track's guide beam
	# The piers, clear of the wall, and the lamps along the parapet, lit as the hour has them.
	var piers: Array = []
	var z := south - 10.0
	while z > WALL_Z + 18.0:
		piers.append(Vector3(VIADUCT.x, 0.0, z))
		z -= 34.0
	piers.append(arc[4])
	piers.append(arc[8])
	var x := centre.x - 20.0
	while x > west + 10.0:
		piers.append(Vector3(x, 0.0, VIADUCT.y))
		x -= 34.0
	for p in piers:
		b.box(Vector3(2.0, VIADUCT_Y - 1.6, 2.6), (p as Vector3) + Vector3(0.0, (VIADUCT_Y - 1.6) * 0.5, 0.0), conc)
		b.box(Vector3(3.6, 1.0, 3.6), (p as Vector3) + Vector3(0.0, VIADUCT_Y - 2.1, 0.0), dark)
	for k in range(0, piers.size(), 2):
		var p: Vector3 = piers[k]
		b.box(Vector3(0.5, 0.3, 0.5), p + Vector3(0.0, VIADUCT_Y + 1.15, 0.0), ground.lit(Color("fff1d0"), 3.0))
	b.build(ground)
	# The trains: up the east side and west past the wall on the outer track, east and down on the inner.
	var outer: Array = [Vector3(VIADUCT.x + 2.2, VIADUCT_Y, south)]
	for p in _arc(centre, VIADUCT_R + 2.2, 12):
		outer.append((p as Vector3) + Vector3(0.0, VIADUCT_Y, 0.0))
	outer.append(Vector3(west, VIADUCT_Y, VIADUCT.y - 2.2))
	var inner: Array = [Vector3(west, VIADUCT_Y, VIADUCT.y + 2.2)]
	var round := _arc(centre, VIADUCT_R - 2.2, 12)
	round.reverse()
	for p in round:
		inner.append((p as Vector3) + Vector3(0.0, VIADUCT_Y, 0.0))
	inner.append(Vector3(VIADUCT.x - 2.2, VIADUCT_Y, south))
	for route in [outer, inner]:
		for k in range(2):
			var cars: Array = []
			for c in range(3):
				cars.append(YardWheels.make("metro"))
			ground.flare(cars[0], Vector3(0.0, 1.3, -8.8), 3.0)
			ground.traffic(cars, route, METRO_SPEED, Vector2(10.0, 30.0), YardWheels.METRO_PITCH)


## The points of the viaduct's turn about `centre` at `radius`, from the east side to the line past
## the wall, in `steps` lengths.
static func _arc(centre: Vector2, radius: float, steps: int) -> Array:
	var out: Array = []
	for k in range(steps + 1):
		var a := PI * 0.5 * k / float(steps)
		out.append(Vector3(centre.x + cos(a) * radius, 0.0, centre.y - sin(a) * radius))
	return out


## The yard's lamps: a floodlight tower to each site and to the pad, a mast at the hold before
## the gate and one over the vehicle park.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	for s in SITES:
		site_tower(b, s[0], float(s[1]), -float(s[2]))
	site_tower(b, PAD, 0.0, 1.0)
	ground.lamp(b, Vector3(-LINE - 5.0, 0.0, APRON.x - 6.0), 1.0)
	ground.lamp(b, Vector3(EAST - 0.6, 0.0, 3.0), -1.0)
	b.build(ground, false)


func crew() -> void:
	var door := HALL_AT + Vector3(4.0, 0.0, HALL_DOOR.x * 0.5 + 2.0)
	ground.pair(door)                                                              # at the great hall's door post
	ground.tech("officer", Vector3(EAST + 1.4, 0.0, -82.0)).stand("slate", PI * 0.5)   # at the tower's foot
	ground.walker("loader", Vector3(EAST - 1.6, 0.0, -20.0), [Vector3(EAST - 1.6, 0.0, -96.0), Vector3(EAST - 1.6, 0.0, 16.0)])   # along the east row
	ground.pair(Vector3(EAST - 2.4, 0.0, -53.0))                                # at an old hangar's door
	ground.pair(Vector3(WEST + 3.0, 0.0, 4.0), ["loader", "officer"])           # at the depot
	ground.walker("mechanic", Vector3(WEST + 2.25, 0.0, 20.0), [Vector3(WEST + 2.25, 0.0, -42.0), Vector3(WEST + 2.25, 0.0, 28.0)])   # along the west road, short of the great hall's buttresses
	# One crossing the line from the great hall, short of its buttresses, to the east row and back.
	var across: Array = [Vector3(-9.5, 0.0, -46.4), Vector3(9.5, 0.0, -57.0), Vector3(EAST - 2.2, 0.0, -57.0), Vector3(9.5, 0.0, -57.0), Vector3(-9.5, 0.0, -46.4), Vector3(HALL_AT.x + 3.0, 0.0, -46.4)]
	ground.walker("mechanic", across[-1], across)
	for k in range(2):   # stores carried from the depot's stacks up to the hangar on the west row, and square in at its door
		var x := WEST + 3.6 + k * 0.5
		var z := -16.0 - k * 1.6
		ground.porter([Vector3(x, 0.0, 2.0 + k * 1.2), Vector3(x, 0.0, z), Vector3(WEST + 0.4, 0.0, z)])
	for k in range(2):   # and from the apron's stores out to the first site's kit
		ground.porter([STORES + Vector3(-1.4 + k * 1.1, 0.0, -1.6), Vector3(STORES.x - 2.8 + k * 1.3, 0.0, -27.0 - k * 0.6)])
	ground.pair(STORES + Vector3(-3.6, 0.0, 5.6), ["officer", "loader"])        # at the stores, by the power cart
	ground.pair(Vector3(EAST + 0.6, 0.0, 9.0), ["mechanic", "mechanic"])        # at the vehicle park
	ground.pair(Vector3(-LINE - 4.0, 0.0, 36.0), ["officer", "mechanic"])       # by the pad
	ground.walker("officer", Vector3(ROAD - 1.8, 0.0, 34.0), [Vector3(ROAD - 1.8, 0.0, -100.0), Vector3(ROAD - 1.8, 0.0, 40.0)])   # up the east road, between the lifter's way and the tugs'
	ground.walker("loader", Vector3(12.0, 0.0, CROSS.y - 6.5), [Vector3(-1.5, 0.0, CROSS.y - 6.5), Vector3(ROAD - 12.0, 0.0, CROSS.y - 6.5)])   # along the south crossing's edge, short of where the bowser turns at either end
	ground.walker("mechanic", Vector3(HALL_AT.x + 5.0, 0.0, -92.0), [Vector3(HALL_AT.x + 5.0, 0.0, -56.0), Vector3(HALL_AT.x + 5.0, 0.0, -94.0)])   # across the great hall's mouth
	ground.walker("loader", Vector3(-9.5, 0.0, 23.2), [Vector3(9.5, 0.0, 12.0), Vector3(EAST - 2.2, 0.0, 12.0), Vector3(9.5, 0.0, 12.0), Vector3(-9.5, 0.0, 23.2), Vector3(-ROAD + 7.0, 0.0, 26.0), Vector3(-9.5, 0.0, 23.2)])   # and one more across the line and back, to the west road's edge
	ground.walker("officer", Vector3(WEST + 1.5, 0.0, -40.0), [Vector3(WEST + 1.5, 0.0, 26.0), Vector3(WEST + 1.5, 0.0, -42.0)])   # a second along the west road, between the first and the wall
	# The loop the tugs run: up the east road, across before the operations block, down the line's
	# east edge and back across at the south, on the crossing's south side.
	var loop := [Vector3(ROAD + 2.0, 0.0, CROSS.y + 2.5), Vector3(ROAD + 2.0, 0.0, CROSS.x), Vector3(LINE - 3.0, 0.0, CROSS.x), Vector3(LINE - 3.0, 0.0, CROSS.y + 2.5)]
	ground.drive(ground.motor("tug"), loop, 3.0, Vector2(3.0, 9.0), [YardWheels.make("sled_cases"), YardWheels.make("sled_drums")])
	ground.drive(ground.motor("tug"), loop, 2.6, Vector2(4.0, 10.0), [YardWheels.make("sled_drums")], 2)
	ground.drive(ground.motor("tug"), loop, 2.8, Vector2(3.0, 9.0), [YardWheels.make("sled_cases")], 3)
	var x := -ROAD + 3.5   # up the west road and back down it, clear of the porters' way from the depot and short of the great hall's buttress
	var west := [Vector3(x, 0.0, 26.0), Vector3(x, 0.0, -40.5), Vector3(x - 3.0, 0.0, -40.5), Vector3(x - 3.0, 0.0, 26.0)]
	ground.drive(ground.motor("loader"), west, 2.4, Vector2(4.0, 9.0))
	ground.drive(ground.motor("loader"), west, 2.2, Vector2(5.0, 11.0), [], 2)   # and a second, from the loop's far corner
	# A lifter between the stores and the old hangar's door behind them, across the east road.
	var fx := STORES.x + 7.6
	ground.drive(ground.motor("loader"), [Vector3(fx, 0.0, STORES.z + 7.0), Vector3(fx, 0.0, -26.0), Vector3(EAST + 1.6, 0.0, -30.0), Vector3(fx + 1.0, 0.0, -27.5)], 2.2, Vector2(5.0, 12.0))
	# The tanker, between the fuel farm and the pad, out across the line on the crossing's north side,
	# where it stands between the tugs' way behind it and the last site's light tower before it, and
	# back south of where the tugs turn onto it, turning short of a flyer's wings on the pad; and a
	# hauler up the line to the gate and back, its lanes clear of the tugs' and of the tanker's turn.
	ground.drive(ground.motor("hauler_tank"), [Vector3(ROAD - 3.5, 0.0, CROSS.y - 2.8), Vector3(-LINE, 0.0, CROSS.y - 2.8), Vector3(-LINE, 0.0, CROSS.y + 7.5), Vector3(ROAD - 3.5, 0.0, CROSS.y + 7.5)], 2.6, Vector2(8.0, 20.0))
	ground.drive(YardWheels.make("hauler_cargo"), [Vector3(-LINE + 4.0, 0.0, APRON.y - 6.0), Vector3(-LINE + 4.0, 0.0, APRON.x - 26.0), Vector3(1.0, 0.0, APRON.x - 26.0), Vector3(1.0, 0.0, APRON.y - 6.0)], 3.4, Vector2(10.0, 30.0), [], 0)
	# The road under the city's line: cars and vans each way, and a convoy up it.
	var north := [Vector3(VIADUCT.x + 3.6, 0.0, 420.0), Vector3(VIADUCT.x + 3.6, 0.0, STREET_Z + 2.0), Vector3(700.0, 0.0, STREET_Z + 2.0)]
	var south := [Vector3(700.0, 0.0, STREET_Z - 2.0), Vector3(VIADUCT.x - 3.6, 0.0, STREET_Z - 2.0), Vector3(VIADUCT.x - 3.6, 0.0, 420.0)]
	var kinds := ["pod_grey", "pod_blue", "pod_van", "pod_red", "pod_white"]
	for k in range(4):
		for route in [north, south]:
			var v := YardWheels.make(kinds[(k + ground.rng.randi_range(0, kinds.size() - 1)) % kinds.size()])
			ground.flare(v, Vector3(0.0, 0.72, -2.3), 1.6)
			ground.traffic([v], route, 9.0, Vector2(4.0, 18.0))
	var column: Array = []
	for kind in ["hauler_cargo", "hauler_tank", "hauler_cargo"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		column.append(v)
	ground.traffic(column, north, 9.0, Vector2(20.0, 50.0), 11.5)
	if ground.pace("hands") > 2.0:   # at a rush: a third carrying out to the first site, and more of the crew about
		ground.porter([STORES + Vector3(0.9, 0.0, -1.8), Vector3(STORES.x - 0.2, 0.0, -28.6)])
		ground.pair(Vector3(SOUTH_STORE.end.x - 3.0, 0.0, SOUTH_STORE.position.y - 3.0), ["loader", "officer"])   # at the south store's door
		ground.pair(Vector3(WEST - 8.0, 0.0, 30.0), ["mechanic", "loader"])      # at the depot's south end
		ground.walker("officer", Vector3(ROAD - 0.4, 0.0, -60.0), [Vector3(ROAD - 0.4, 0.0, -108.0), Vector3(ROAD - 0.4, 0.0, 30.0)])   # a second up the east road, beside the first's way
	if ground.pace("wheels") > 2.0:   # and a fourth tug's train on the loop
		ground.drive(ground.motor("tug"), loop, 2.8, Vector2(4.0, 12.0), [YardWheels.make("sled_cases")], 1)
