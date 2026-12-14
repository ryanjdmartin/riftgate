class_name StagingAirfield
extends StagingSet

## The airfield: CARE's field behind a front, where flyers are tried and what the front needs
## comes in by air (Ryan, 14 December, of the camp that stood in for a setting: "A firing range or
## airfield could be good options"; "Airfield fourth"). The Frames stand on the flight line side by
## side, each on its site on the apron facing north over the line they taxi on, east along it into
## their hangar at its east end. Close north of them runs the taxiway, and past it the runway, west
## and east, its lights along its edges and its approach's lights out past its east end, since the
## wind is from the west and everything lands and takes off into it. A transport is parked on the
## cargo apron past the Frames' hangar, its ramp down and its cargo coming off it, and the
## transports' own hangar stands past that, its door open onto the taxiway: one transport comes in
## over the approach's lights, lands, rolls out, turns off and taxis back along the taxiway past the
## line into it, and another comes out of it, taxis to the runway's east end, holds, lines up and
## takes off west over the field, one on the runway at a time. The control tower stands south-west
## of the line, its beacon turning after dark, with the fire station and the fuel farm off the
## line's west end, the pad by the tower, the work stand that a person's lens looks from off the
## line's west end, and a lamp mast north of the taxiway. Tugs bring cases from the cargo apron
## along the road behind the line to its west end and up the first site's flank, between the
## work stand and its Frame, a bowser runs between the fuel farm and the parked transport, a van
## between the tower and the cargo shed, and the roads outside the wire carry the field's traffic.

const PITCH := 32.0          # one site's middle from the next's, along the flight line
const LANE_Z := -36.0        # the line the Frames taxi on before their sites, east to their hangar's door
const HANGAR_AT := Vector3(124.0, 0.0, LANE_Z)   # the Frames' hangar's door: the middle of its threshold, facing west
const HANGAR := Vector3(72.0, 27.0, 64.0)        # its front's width, its eaves' height and its depth
const HANGAR_DOOR := Vector2(48.0, 23.0)
const APRON_Z := 32.0        # the road behind the line, from the cargo apron to the line's west end
const SERVICE_Z := 52.0      # the service road south of it, from the fuel farm to the cargo shed
const TAXI_Z := -110.0       # the taxiway's middle, close north of the lane: what taxis on it passes the line
const TAXI_W := 30.0
const RWY_Z := -220.0        # the runway's middle
const RWY_W := 60.0
const RWY_X := Vector2(-560.0, 780.0)   # its ends, west and east: what lands comes in over the east one, into the wind
const EXIT_X := -420.0       # where what has landed turns off it, south onto the taxiway
const ENTRY_X := 760.0       # where what takes off turns onto it, from the taxiway's east end
const TAXI_X := Vector2(EXIT_X - TAXI_W * 0.5, ENTRY_X + TAXI_W * 0.5)   # the taxiway's ends
const SHED_AT := Vector3(420.0, 0.0, -80.0)      # the transports' hangar's door, facing north onto the taxiway
const SHED := Vector3(90.0, 30.0, 86.0)
const SHED_DOOR := Vector2(78.0, 26.0)
const INSIDE := Vector3(420.0, 0.0, -36.0)       # where a transport stands in it
const PARKED := Vector3(270.0, 0.0, -36.0)       # the transport unloading on the cargo apron, nose east
const PALLETS := Vector3(214.0, 0.0, -36.0)      # the cargo's pallets, behind its ramp
const RAMP := Vector3(245.0, 0.0, -36.0)         # the foot of its ramp
const DESK := Vector3(224.0, 0.0, -45.0)         # the loadmaster's desk, off the way between them
const CARGO_AT := Vector3(270.0, 0.0, 100.0)     # the cargo shed's door, facing north onto the service road
const TOWER_AT := Vector3(-140.0, 0.0, 80.0)     # the control tower's foot, south-west of the line past the service road
const TOWER_H := 26.0        # its cab's floor
const FIRE_AT := Vector3(-236.0, 0.0, 14.0)      # the fire station's door, facing north
const FUEL := Vector3(-286.0, 0.0, 104.0)        # the fuel farm's middle
const PAD := Vector3(-90.0, 0.0, 112.0)
const FENCE_Z := 176.0       # the wire along the field's south side,
const ROAD_Z := 196.0        # the road outside it,
const NORTH_ROAD_Z := -330.0 # and the road past the runway
const MAST := Vector3(-21.0, 0.0, -151.0)        # the lamp mast north of the taxiway, clear of a transport's wingtip, lighting the taxiway east of it
const MAST_H := 24.0         # its lamp's height
const FOOT := Vector3(-98.0, 0.0, 20.0)          # the work stand that a person's lens stands on: off the line's west end, clear of every way
const FAR := 2600.0          # how far the lens draws here: what lands comes over the hills from well out
const BRAKE_A := 1.5         # metres a second, each second, a transport slows at to stop for what it waits on
const PICK_UP := 6.0         # and the most it gathers or loses speed by, each second
const CREEP := 1.5           # metres a second it goes at the least, under way

## The sites, in the order the eye should find a Frame on them: the west end's first, which every
## view is taken of, so that the line runs on from it into each picture's depth, then the next east,
## and on. Each faces north over the lane, its crew's kit on its right, toward the rest of the line,
## so that the west end is open to the eye.
const SITES := [
	[Vector3(-2.0 * PITCH, 0.0, 0.0), 0.0, 1.0],
	[Vector3(-PITCH, 0.0, 0.0), 0.0, 1.0],
	[Vector3(0.0, 0.0, 0.0), 0.0, 1.0],
	[Vector3(PITCH, 0.0, 0.0), 0.0, 1.0],
	[Vector3(2.0 * PITCH, 0.0, 0.0), 0.0, 1.0],
]

var _clock := 0.0
var _socks: Array = []       # the windsocks, each a node of its own to swing
var _beacon: Node3D = null   # the tower's beacon, turning after dark
var _rabbit: Array = []      # the approach's flashers, each its lamp, in order toward the runway
var _movers: Array = []      # the transports on their rounds (`_mover`)
var _tokens := {}            # what one transport holds at a time ("runway", "door": the transports' hangar's), and which


func rift() -> Array:
	return [Vector3(-640.0, 170.0, -860.0), 2.8]


func far() -> float:
	return FAR


func eye(view: String) -> Array:
	match view:
		"foot":   # from the work stand off the line's west end, at the first Frame's open flank and on east down the line past it; the crew who come out to it keep behind the line
			return foot_view(FOOT, Vector2(0.0, 5.0), FOOT_FILL.x, KIT_ROOM, -1.0)
		"roof":   # from the control tower's balcony, north-east over the first Frame and down the line past it to the lane, the taxiway and the runway
			return [Vector3(TOWER_AT.x + 4.8, TOWER_H + 2.4, TOWER_AT.z - 4.8), Vector3(-36.0, 0.0, -2.0), 56.0]
		"air":    # from high over the field's west end, east along the whole of it: the line, the taxiway and the runway running on past the hangars, what lands coming in at the far end
			return [Vector3(-320.0, 240.0, 60.0), Vector3(0.0, 0.0, -20.0), 50.0]
		_:        # from the lamp mast north of the taxiway, back south-south-west across it at the first Frame's nose: what taxis past near, the line, the roads behind it and the control tower
			return [MAST + Vector3(0.75, MAST_H - 3.0, 0.26), Vector3(-62.0, 0.0, -4.0), 46.0]


## The Frames' hangar's door has square jambs.
func admits(wide: float, tall: float) -> bool:
	return through(HANGAR_DOOR, wide, tall)


## Each transport on the ground, by the corners of what it covers there.
func footprints() -> Array:
	var out: Array = []
	for m in _movers:
		var node: Node3D = m["node"]
		if not node.visible or node.position.y > 2.0:
			continue
		var box := (m["body"] as MeshInstance3D).get_aabb()
		var corners := PackedVector2Array()
		for p in [Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.position.z), Vector2(box.end.x, box.end.z), Vector2(box.position.x, box.end.z)]:
			var on: Vector3 = node.transform * Vector3(p.x, 0.0, p.y)
			corners.append(Vector2(on.x, on.z))
		out.append(corners)
	return out


func build() -> void:
	_build_ground()
	_build_runway()
	_build_sites()
	_build_hangars()
	_build_cargo()
	_build_tower()
	_build_west()
	_build_far()
	_build_lamps()
	_build_movers()
	ground.clouds()
	var glow := DirectionalLight3D.new()   # the rift's own light, faint, from the north-west
	glow.light_color = Color(0.72, 0.42, 1.0)
	glow.light_energy = 0.3 * ground.light("rift")
	glow.rotation_degrees = Vector3(-20.0, -140.0, 0.0)
	glow.shadow_enabled = false
	ground.add_child(glow)


## The grass the field is laid in, the aprons, and the roads across it.
func _build_ground() -> void:
	var b := YardKit.Batch.new()
	var grass := YardKit.skin("scrub", Color(0.44, 0.55, 0.32), 7.0)
	var rough := YardKit.skin("scrub", Color(0.36, 0.45, 0.27), 7.0)
	var slab := YardKit.skin("concrete", Color(0.64, 0.64, 0.66), 6.0)
	var tar := YardKit.skin("concrete", Color(0.34, 0.35, 0.38), 5.0)
	var line := YardKit.flat(Color("e8b820"))
	b.box(Vector3(6000.0, 1.0, 6000.0), Vector3(0.0, -0.51, 0.0), grass)   # out past the furthest the lens draws
	var rng := ground.rng
	for k in range(120):   # the grass mown in strips and left long in others, off the paved ground
		var at := Vector3(rng.randf_range(-900.0, 1200.0), 0.02, rng.randf_range(-700.0, 600.0))
		if at.z > TAXI_Z - 60.0 and at.z < FENCE_Z + 10.0 and at.x > -320.0 and at.x < 560.0:
			continue
		if absf(at.z - RWY_Z) < RWY_W * 0.5 + 20.0 or absf(at.z - TAXI_Z) < TAXI_W * 0.5 + 16.0:
			continue
		b.box(Vector3(rng.randf_range(40.0, 120.0), 0.03, rng.randf_range(16.0, 40.0)), at, rough)
	# The apron: the flight line, the Frames' hangar's front and the cargo apron, in one slab.
	b.box(Vector3(470.0, 0.04, 124.0), Vector3(125.0, 0.015, -28.0), slab)
	b.box(Vector3(110.0, 0.04, 30.0), Vector3(SHED_AT.x, 0.016, SHED_AT.z - 13.0), slab)            # before the transports' hangar
	b.box(Vector3(TAXI_W, 0.04, SHED_AT.z - TAXI_Z), Vector3(SHED_AT.x, 0.017, (SHED_AT.z + TAXI_Z) * 0.5), slab)
	# The roads behind the line: the apron's, and the service road from the fuel farm to the cargo shed.
	b.box(Vector3(PALLETS.x + 108.0, 0.04, 9.0), Vector3((PALLETS.x - 84.0) * 0.5, 0.02, APRON_Z), tar)
	b.box(Vector3(CARGO_AT.x - FUEL.x + 40.0, 0.04, 10.0), Vector3((CARGO_AT.x + FUEL.x + 10.0) * 0.5, 0.021, SERVICE_Z), tar)
	b.box(Vector3(10.0, 0.04, FUEL.z - SERVICE_Z), Vector3(FUEL.x + 30.0, 0.021, (FUEL.z + SERVICE_Z) * 0.5), tar)
	b.box(Vector3(12.0, 0.04, SERVICE_Z - 2.0), Vector3(PARKED.x + 6.0, 0.021, SERVICE_Z * 0.5 + 1.0), tar)   # up to the cargo apron
	b.box(Vector3(10.0, 0.04, CARGO_AT.z - SERVICE_Z), Vector3(CARGO_AT.x, 0.022, (CARGO_AT.z + SERVICE_Z) * 0.5), tar)
	# The lane the Frames taxi on, its middle marked to their hangar's door.
	b.box(Vector3(HANGAR_AT.x + 2.0 * PITCH + 12.0, 0.02, 0.35), Vector3((HANGAR_AT.x - 2.0 * PITCH - 12.0) * 0.5, 0.05, LANE_Z), line)
	b.build(ground, false)


## The runway, the taxiway and the ways between them, their marks, their lights after dark (white
## along the runway's edges, green across its threshold and red across its far end, blue along the
## taxiway's), the approach's lights out past the threshold, the lamps by the touchdown that show a
## pilot the slope, and the windsock.
func _build_runway() -> void:
	var b := YardKit.Batch.new()
	var tar := YardKit.skin("concrete", Color(0.3, 0.31, 0.34), 5.0)
	var white := YardKit.flat(Color("e4e4dc"))
	var yellow := YardKit.flat(Color("e8b820"))
	var post := YardKit.skin("gate_dark")
	var long := RWY_X.y - RWY_X.x
	var mid := (RWY_X.x + RWY_X.y) * 0.5
	b.box(Vector3(long + 40.0, 0.05, RWY_W), Vector3(mid, 0.025, RWY_Z), tar)
	b.box(Vector3(TAXI_X.y - TAXI_X.x, 0.05, TAXI_W), Vector3((TAXI_X.x + TAXI_X.y) * 0.5, 0.024, TAXI_Z), tar)
	for way_x in [EXIT_X, ENTRY_X]:   # the ways between them
		b.box(Vector3(TAXI_W, 0.05, TAXI_Z - RWY_Z), Vector3(way_x, 0.023, (RWY_Z + TAXI_Z) * 0.5), tar)
	# The runway's marks: its edges, its middle dashed, its thresholds barred, its numbers, its aiming points.
	for z in [RWY_Z - RWY_W * 0.5 + 1.2, RWY_Z + RWY_W * 0.5 - 1.2]:
		b.box(Vector3(long, 0.02, 0.9), Vector3(mid, 0.06, z), white)
	var x := RWY_X.x + 120.0
	while x < RWY_X.y - 120.0:
		b.box(Vector3(30.0, 0.02, 0.9), Vector3(x + 15.0, 0.06, RWY_Z), white)
		x += 50.0
	for end in [-1.0, 1.0]:
		var edge: float = RWY_X.y if end > 0.0 else RWY_X.x
		for k in range(8):
			for side in [-1.0, 1.0]:
				b.box(Vector3(30.0, 0.02, 1.8), Vector3(edge - end * 21.0, 0.06, RWY_Z + side * (4.0 + k * 3.2)), white)
		for side in [-1.0, 1.0]:   # the aiming points
			b.box(Vector3(45.0, 0.02, 6.0), Vector3(edge - end * 300.0, 0.06, RWY_Z + side * 11.0), white)
		YardKit.words(ground, "27" if end > 0.0 else "09", Vector3(edge - end * 60.0, 0.08, RWY_Z), 30.0, ground.painted(Color("e4e4dc")), Vector3(-PI * 0.5, end * PI * 0.5, 0.0))
	# The taxiway's middle, and its ways on and off.
	b.box(Vector3(TAXI_X.y - TAXI_X.x, 0.02, 0.4), Vector3((TAXI_X.x + TAXI_X.y) * 0.5, 0.06, TAXI_Z), yellow)
	for x2 in [EXIT_X, ENTRY_X, SHED_AT.x]:
		var from: float = RWY_Z if x2 != SHED_AT.x else SHED_AT.z
		b.box(Vector3(0.4, 0.02, absf(from - TAXI_Z)), Vector3(x2, 0.06, (from + TAXI_Z) * 0.5), yellow)
	for x2 in [EXIT_X, ENTRY_X]:   # the holding bars short of the runway
		for k in range(4):
			b.box(Vector3(TAXI_W - 4.0, 0.02, 0.3), Vector3(x2, 0.06, RWY_Z + RWY_W * 0.5 + 20.0 + k * 0.9), yellow)
	# The lights.
	var edge_light := ground.lit(Color("fff4dc"), 3.4)
	var blue := ground.lit(Color("4a78ff"), 3.6)
	var green := ground.lit(Color("40ff70"), 3.6)
	var red := ground.lit(Color("ff3020"), 3.6)
	x = RWY_X.x
	while x <= RWY_X.y + 0.1:
		for z in [RWY_Z - RWY_W * 0.5 - 1.5, RWY_Z + RWY_W * 0.5 + 1.5]:
			b.box(Vector3(1.0, 0.7, 1.0), Vector3(x, 0.35, z), edge_light)
		x += 60.0
	for k in range(13):
		var z := RWY_Z - RWY_W * 0.5 + 2.0 + k * (RWY_W - 4.0) / 12.0
		b.box(Vector3(1.2, 0.5, 1.2), Vector3(RWY_X.y + 1.5, 0.25, z), green)
		b.box(Vector3(1.2, 0.5, 1.2), Vector3(RWY_X.x - 1.5, 0.25, z), red)
	x = TAXI_X.x
	while x <= TAXI_X.y + 0.1:
		for z in [TAXI_Z - TAXI_W * 0.5 - 1.2, TAXI_Z + TAXI_W * 0.5 + 1.2]:
			if absf(x - EXIT_X) > TAXI_W * 0.6 and absf(x - ENTRY_X) > TAXI_W * 0.6 and absf(x - SHED_AT.x) > TAXI_W * 0.6:
				b.box(Vector3(0.9, 0.6, 0.9), Vector3(x, 0.3, z), blue)
		x += 40.0
	for x2 in [EXIT_X, ENTRY_X]:
		var z := RWY_Z + RWY_W * 0.5 + 6.0
		while z < TAXI_Z - TAXI_W * 0.5:
			for side in [-1.0, 1.0]:
				b.box(Vector3(0.9, 0.6, 0.9), Vector3(x2 + side * (TAXI_W * 0.5 + 1.2), 0.3, z), blue)
			z += 30.0
	# The approach's lights: a bar every thirty metres out past the threshold on its post, white, and
	# along their middle the flashers that run in toward it after dark (tick).
	for k in range(1, 11):
		var at := Vector3(RWY_X.y + k * 30.0, 0.0, RWY_Z)
		var high := 1.0 + k * 0.5
		b.box(Vector3(0.3, high, 0.3), at + Vector3(0.0, high * 0.5, 0.0), post)
		b.box(Vector3(0.5, 0.3, 14.0 if k % 5 == 0 else 6.0), at + Vector3(0.0, high, 0.0), post)
		for z in ([-6.0, -3.0, 3.0, 6.0] if k % 5 == 0 else [-2.0, 2.0]):
			b.box(Vector3(0.8, 0.6, 0.9), at + Vector3(0.0, high + 0.4, z), edge_light)
		if ground.light("lamps") > 0.0:
			var m := SphereMesh.new()
			m.radius = 1.1
			m.height = 2.2
			m.radial_segments = 6
			m.rings = 3
			var flash := YardKit.part(ground, m, YardKit.glow(Color(1.0, 1.0, 1.0), 6.0), at + Vector3(0.0, high + 0.6, 0.0), false)
			flash.visible = false
			_rabbit.push_front(flash)
	# The lamps beside the touchdown that show the slope: two white and two red.
	for k in range(4):
		var at := Vector3(RWY_X.y - 300.0, 0.0, RWY_Z + RWY_W * 0.5 + 14.0 + k * 9.0)
		b.box(Vector3(1.6, 1.0, 2.0), at + Vector3(0.0, 0.5, 0.0), post)
		b.box(Vector3(0.2, 0.5, 1.4), at + Vector3(0.82, 0.75, 0.0), edge_light if k < 2 else red)
	b.build(ground, false)
	_windsock(Vector3(RWY_X.y - 420.0, 0.0, RWY_Z + RWY_W * 0.5 + 30.0))   # the windsock by the touchdown


## A windsock on its pole at `at`: the pole and its striped sock, the sock a node of its own to swing
## (tick), streaming east-south-east on the wind from the west that the smoke drifts on.
func _windsock(at: Vector3) -> void:
	var b := YardKit.Batch.new()
	b.box(Vector3(0.18, 8.0, 0.18), at + Vector3(0.0, 4.0, 0.0), YardKit.skin("gate_dark"))
	b.build(ground)
	var sock := Node3D.new()
	var s := YardKit.Batch.new()
	for k in range(4):
		s.cyl(lerpf(0.6, 0.24, (k + 1) / 4.0), lerpf(0.6, 0.24, k / 4.0), 0.95, 8, Vector3(0.0, 0.0, 0.48 + k * 0.95),
			YardKit.flat(Color("ff6a14") if k % 2 == 0 else Color("f4f4ee")), Vector3(PI * 0.5, 0.0, 0.0))
	s.build(sock, false)
	sock.position = at + Vector3(0.0, 7.9, 0.0)
	ground.add_child(sock)
	_socks.append(sock)


## The sites on the flight line, each with its marks and its way off the scene (north onto the
## lane, east along it and in at the Frames' hangar's door); the pad; and the marshals' posts north
## of the lane, clear of every way off it.
func _build_sites() -> void:
	var inside := HANGAR_AT + Vector3(30.0, 0.0, 0.0)   # where a Frame stands in the hangar
	var n := 1
	for s in SITES:
		var at: Vector3 = s[0]
		var yaw := float(s[1])
		ground.site(at, yaw, [Vector3(at.x, 0.0, LANE_Z), Vector3(HANGAR_AT.x, 0.0, LANE_Z), inside], float(s[2]))
		mark_site(at, yaw, str(n), Color("e8b820"))
		n += 1
	ground.pad(PAD, 0.0, PI * 0.5, 1.0)
	mark_pad(PAD, 0.0, Color("e8b820"), YardKit.skin("concrete", Color(0.5, 0.5, 0.53), 6.0))
	for x in [-PITCH * 0.5, PITCH * 0.5, PITCH * 1.5]:
		ground.post(Vector3(x, 0.0, LANE_Z - 21.0), Vector3(x, 0.0, LANE_Z))


## The Frames' hangar at the lane's east end, and the transports' hangar past the cargo apron, open
## onto the taxiway.
func _build_hangars() -> void:
	var b := YardKit.Batch.new()
	great_hall(b, HANGAR_AT, PI * 0.5, HANGAR, HANGAR_DOOR, "2")
	hall(b, SHED_AT, 0.0, SHED, SHED_DOOR, "1", YardKit.skin("kite_panel", Color(0.72, 0.75, 0.8)))
	b.build(ground)


## The cargo apron: the transport parked with its ramp down, the pallets off it behind the ramp
## with a loadmaster's desk, and the cargo shed south of it on the service road.
func _build_cargo() -> void:
	var parked := Node3D.new()
	parked.position = PARKED
	parked.rotation.y = -PI * 0.5
	parked.add_child(YardWheels.make("transport_open"))
	parked.add_child(YardWheels.make("transport_gear"))
	ground.add_child(parked)
	for k in range(6):   # the pallets, two rows
		ground.add_child(YardKit.cases(PALLETS + Vector3(-6.0 + (k % 3) * 3.4, 0.0, -8.0 - int(k / 3.0) * 3.0), 0.0))
		ground.add_child(YardKit.cases(PALLETS + Vector3(-6.0 + (k % 3) * 3.4, 0.0, 6.0 + int(k / 3.0) * 3.0), 0.0))
	var b := YardKit.Batch.new()
	var cone := YardKit.flat(Color("ff6a14"))
	for at in [Vector3(0.0, 0.0, -34.0), Vector3(0.0, 0.0, 34.0), Vector3(35.0, 0.0, 0.0), Vector3(-18.0, 0.0, -22.0), Vector3(-18.0, 0.0, 22.0)]:   # cones at the parked transport's wingtips, its nose and its tailplanes
		b.cyl(0.05, 0.25, 0.7, 6, PARKED + at + Vector3(0.0, 0.35, 0.0), cone)
	b.box(Vector3(1.4, 1.0, 0.8), DESK + Vector3(0.0, 0.5, 0.0), YardKit.skin("gate_plate"))   # the loadmaster's desk
	hall(b, CARGO_AT, 0.0, Vector3(60.0, 14.0, 40.0), Vector2(24.0, 10.0), "", YardKit.skin("kite_panel", Color(0.85, 0.8, 0.72)))
	b.build(ground)


## The control tower south-west of the line: its shaft, the cab of glass on top with its balcony
## round it, its beacon over that, its aerials, and the low block at its foot.
func _build_tower() -> void:
	var b := YardKit.Batch.new()
	var wall := YardKit.skin("concrete", Color(0.82, 0.82, 0.8), 6.0)
	var dark := YardKit.skin("gate_dark")
	var panel := YardKit.skin("badger_panel", Color(0.7, 0.72, 0.75))
	var at := TOWER_AT
	var cab := Vector3(at.x, TOWER_H, at.z)
	b.box(Vector3(6.0, TOWER_H, 6.0), Vector3(at.x, TOWER_H * 0.5, at.z), wall)
	b.box(Vector3(11.0, 0.5, 11.0), cab, panel)                                                          # the cab's floor and the balcony
	b.box(Vector3(8.2, 1.1, 8.2), cab + Vector3(0.0, 0.8, 0.0), panel)                                  # its sill
	b.box(Vector3(8.0, 2.6, 8.0), cab + Vector3(0.0, 2.65, 0.0), ground.inside(Color("cfe6ff"), 1.4), Vector3.ZERO)   # its glass, lit from inside after dark
	b.box(Vector3(9.2, 0.45, 9.2), cab + Vector3(0.0, 4.15, 0.0), dark)                                  # its roof
	for k in range(4):   # the balcony's rail
		var turn := k * PI * 0.5
		b.box(Vector3(11.0, 1.0, 0.1), cab + Vector3(sin(turn), 0.0, cos(turn)) * 5.45 + Vector3(0.0, 0.75, 0.0), dark, Vector3(0.0, turn, 0.0))
	b.box(Vector3(1.0, 2.2, 1.0), cab + Vector3(0.0, 5.4, 0.0), dark)                                    # the beacon's plinth
	for k in range(2):   # the aerials
		b.box(Vector3(0.14, 7.0, 0.14), cab + Vector3(-3.2 + k * 6.4, 7.6, 3.2), dark)
		ground.blink(cab + Vector3(-3.2 + k * 6.4, 11.2, 3.2), Color("ff2a1a"), 1.4 + k * 0.5, null, 0.22)
	b.box(Vector3(30.0, 7.0, 13.0), Vector3(at.x - 4.0, 3.5, at.z + 9.0), YardKit.facade(3, Color(0.7, 0.7, 0.68), ground.light("windows") * 1.4, Color(1.0, 0.82, 0.5), 18.0, ground.light("window_energy")))   # the block at its foot
	b.box(Vector3(30.6, 0.4, 13.6), Vector3(at.x - 4.0, 7.2, at.z + 9.0), dark)
	b.box(Vector3(36.0, 0.05, 24.0), Vector3(at.x - 4.0, 0.02, at.z + 4.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62), 6.0))
	b.build(ground)
	# The beacon: two lamps back to back, white and green, turning after dark and sweeping their beams round.
	if ground.light("lamps") > 0.0:
		_beacon = Node3D.new()
		_beacon.position = cab + Vector3(0.0, 6.9, 0.0)
		ground.add_child(_beacon)
		for k in range(2):
			var colour := Color(0.95, 1.0, 0.95) if k == 0 else Color(0.4, 1.0, 0.55)
			var reach := 60.0
			var cone := CylinderMesh.new()
			cone.top_radius = 0.5
			cone.bottom_radius = 8.0
			cone.height = reach
			cone.radial_segments = 10
			cone.rings = 1
			cone.cap_top = false
			cone.cap_bottom = false
			var beam := YardKit.part(_beacon, cone, YardKit.glow(Color(colour, 0.035 * ground.light("lamps")), 1.0, true), Vector3(0.0, 0.0, (reach * 0.5 + 0.4) * (1.0 if k == 0 else -1.0)), false)
			beam.rotation.x = PI * 0.5 * (-1.0 if k == 0 else 1.0)
			var glass := BoxMesh.new()
			glass.size = Vector3(0.9, 0.7, 0.2)
			YardKit.part(_beacon, glass, YardKit.glow(colour, 4.0), Vector3(0.0, 0.0, 0.5 * (1.0 if k == 0 else -1.0)), false)
	else:
		var b2 := YardKit.Batch.new()
		b2.box(Vector3(0.9, 0.7, 1.1), cab + Vector3(0.0, 6.9, 0.0), YardKit.flat(Color("5a6a60"), 0.4))
		b2.build(ground, false)


## West of the line: the fire station with its tenders out on its apron, the fuel farm's tanks in
## their bund with its bowsers parked, the work stand a person's lens stands on, and the windsock
## by the pad.
func _build_west() -> void:
	var b := YardKit.Batch.new()
	hall(b, FIRE_AT, 0.0, Vector3(40.0, 10.0, 22.0), Vector2(30.0, 7.5), "", YardKit.skin("kite_panel", Color(0.9, 0.5, 0.42)))
	b.box(Vector3(46.0, 0.05, 28.0), Vector3(FIRE_AT.x, 0.02, FIRE_AT.z - 14.0), YardKit.skin("concrete", Color(0.6, 0.6, 0.62), 6.0))
	var tank := YardKit.skin("badger_plate", Color(1.6, 1.6, 1.6), 3.0, 0.6, 0.3)
	var bund := YardKit.skin("concrete", Color(0.7, 0.7, 0.68), 4.0)
	var pipe := YardKit.flat(Color("c8a020"), 0.5, 0.4)
	b.box(Vector3(70.0, 0.05, 56.0), Vector3(FUEL.x, 0.02, FUEL.z), YardKit.skin("gravel", Color(0.55, 0.52, 0.5), 5.0))
	for side in [-1.0, 1.0]:   # the bund's walls
		b.box(Vector3(70.0, 1.4, 0.6), Vector3(FUEL.x, 0.7, FUEL.z + side * 28.0), bund)
		b.box(Vector3(0.6, 1.4, 56.0), Vector3(FUEL.x + side * 35.0, 0.7, FUEL.z), bund)
	for k in range(4):
		var at := FUEL + Vector3(-17.0 + (k % 2) * 34.0, 0.0, -12.0 + int(k / 2.0) * 24.0)
		b.cyl(9.0, 9.0, 11.0, 20, at + Vector3(0.0, 5.5, 0.0), tank)
		b.cyl(8.6, 9.2, 1.4, 20, at + Vector3(0.0, 11.6, 0.0), tank)
		b.box(Vector3(0.5, 0.5, 24.0), at + Vector3(0.0, 1.0, 10.0 if k < 2 else -10.0), pipe)
	b.box(Vector3(3.0, 6.0, 14.0), FUEL + Vector3(53.5, 3.0, -22.0), YardKit.skin("gate_plate"))   # the loading rack beside the bowsers' bay by the road,
	b.box(Vector3(9.0, 0.4, 18.0), FUEL + Vector3(48.5, 6.2, -22.0), YardKit.skin("gate_dark"))    # its canopy over the bay
	work_stand(b, FOOT, SITES[0][0])
	b.build(ground)
	for k in range(2):   # the tenders, out on the apron facing the runway
		var tender := ground.motor("lorry_tank", ground)
		tender.position = FIRE_AT + Vector3(-7.0 + k * 14.0, 0.0, -14.0)
		var red := YardKit.Batch.new()
		red.box(Vector3(2.6, 0.5, 2.0), Vector3(0.0, 3.3, -2.5), YardKit.flat(Color("d42a1e")))
		red.build(tender, false)
		ground.blink(Vector3(0.0, 3.7, -2.5), Color("3a7cff"), 0.6 + k * 0.1, tender, 0.18)
	for k in range(3):   # the bowsers parked by the farm
		var bowser := YardWheels.make("lorry_tank")
		bowser.position = FUEL + Vector3(-20.0 + k * 5.0, 0.0, -40.0)
		ground.add_child(bowser)
	_windsock(PAD + Vector3(0.0, 0.0, 22.0))


## Past the field: the wire round it, the roads outside, the town's lights to the south, and the
## hills along the sky well out past the runway's ends.
func _build_far() -> void:
	var b := YardKit.Batch.new()
	var tar := YardKit.skin("concrete", Color(0.34, 0.35, 0.38), 5.0)
	var wire := YardKit.flat(Color("6a6e74"))
	var post := YardKit.skin("gate_dark")
	b.box(Vector3(3000.0, 0.04, 10.0), Vector3(0.0, 0.02, ROAD_Z), tar)
	b.box(Vector3(3000.0, 0.04, 10.0), Vector3(0.0, 0.02, NORTH_ROAD_Z), tar)
	for z in [FENCE_Z, NORTH_ROAD_Z + 16.0]:
		b.box(Vector3(2000.0, 2.4, 0.06), Vector3(100.0, 1.2, z), wire)
		var x := -900.0
		while x <= 1100.0:
			b.box(Vector3(0.16, 2.8, 0.16), Vector3(x, 1.4, z), post)
			x += 12.0
	var rng := ground.rng
	var walls := [Color(0.62, 0.6, 0.58), Color(0.7, 0.66, 0.6), Color(0.55, 0.56, 0.6)]
	for k in range(36):   # the town past the south road: low blocks, their windows lit as the hour has them
		var at := Vector3(rng.randf_range(-700.0, 900.0), 0.0, rng.randf_range(ROAD_Z + 30.0, ROAD_Z + 240.0))
		var size := Vector3(rng.randf_range(16.0, 40.0), rng.randf_range(6.0, 22.0), rng.randf_range(12.0, 30.0))
		var lit: float = ground.light("windows") * [0.7, 1.0, 1.4][rng.randi_range(0, 2)]
		b.box(size, at + Vector3(0.0, size.y * 0.5, 0.0), YardKit.facade(rng.randi_range(1, 6), walls[rng.randi_range(0, 2)], lit, Color(1.0, 0.82, 0.5), 18.0, ground.light("window_energy")))
	ground.hills(b, 1200.0, 1500.0)
	b.build(ground, false)


## The lamps: a floodlight tower off the line's west end lighting the first site's open flank, two
## behind the line lighting the rest, one over the cargo apron, a lamp at the pad, the mast north of
## the taxiway, one at the transports' hangar's door and one at the fuel farm. Eight, every one the
## setting has.
func _build_lamps() -> void:
	var b := YardKit.Batch.new()
	ground.tower(b, (SITES[0][0] as Vector3) + Vector3(-20.0, 0.0, -10.0), Vector3(1.0, 0.0, 0.3), 26.0, 16.0)
	for x in [-0.5 * PITCH, 1.5 * PITCH]:
		ground.tower(b, Vector3(x, 0.0, 22.0), Vector3(0.0, 0.0, -1.0), 28.0, 22.0)
	ground.tower(b, Vector3(PALLETS.x - 22.0, 0.0, 4.0), Vector3(1.0, 0.0, -0.8), 28.0, 30.0)
	ground.lamp(b, PAD + Vector3(StagingGround.SITE.x * 0.5 + 4.0, 0.0, 0.0), -1.0, 15.0, 10.0)
	ground.lamp(b, MAST, Vector3(1.0, 0.0, 0.55), MAST_H, 40.0)   # east-south-east along the taxiway, its beam clear of the lens on the mast
	ground.lamp(b, SHED_AT + Vector3(-SHED.x * 0.5 - 6.0, 0.0, -6.0), Vector3(1.0, 0.0, -0.4), 17.0, 14.0)
	ground.lamp(b, FUEL + Vector3(36.0, 0.0, -32.0), Vector3(1.0, 0.0, 0.0), 15.0, 8.0)
	b.build(ground, false)


# ---------------------------------------------------------------- the transports

## The two transports on their rounds, one to land and one to take off. A transport's round is its
## script of steps: {"wait": seconds out of sight, least and most, and "need": what it holds when it
## shows}, {"go": its points, "speeds": metres a second at each, "lifts": radians its nose is up at
## each, over the way its path climbs, "lead": metres each corner is rounded within, and "need": what
## it stops at the end for, where that is held}, or {"free": what it no longer holds}. One holds the
## runway from the moment it is cleared onto it until it is off it, and one the transports' hangar's
## door from the moment it is cleared through it until it is through, and each lets one go before it
## asks for the other, so neither ever waits on the other for good.
func _build_movers() -> void:
	var z := RWY_Z
	var arrive := [
		{"wait": Vector2(10.0, 40.0), "need": "runway"},
		{"go": [Vector3(2100.0, 84.0, z), Vector3(1400.0, 44.0, z), Vector3(960.0, 18.0, z), Vector3(720.0, 3.5, z), Vector3(640.0, 0.0, z)],
			"speeds": [72.0, 68.0, 66.0, 63.0, 62.0], "lifts": [0.04, 0.05, 0.06, 0.1, 0.08]},
		{"go": [Vector3(640.0, 0.0, z), Vector3(-60.0, 0.0, z), Vector3(-340.0, 0.0, z), Vector3(EXIT_X, 0.0, z), Vector3(EXIT_X, 0.0, RWY_Z + RWY_W * 0.5 + 40.0)],
			"speeds": [62.0, 22.0, 12.0, 8.0, 8.0], "lifts": [0.06, 0.0, 0.0, 0.0, 0.0], "lead": 24.0},
		{"free": "runway"},
		{"go": [Vector3(EXIT_X, 0.0, RWY_Z + RWY_W * 0.5 + 40.0), Vector3(EXIT_X, 0.0, TAXI_Z), Vector3(SHED_AT.x - 180.0, 0.0, TAXI_Z)],
			"speeds": [8.0, 8.0, 10.0], "lead": 24.0, "need": "door"},
		{"go": [Vector3(SHED_AT.x - 180.0, 0.0, TAXI_Z), Vector3(SHED_AT.x, 0.0, TAXI_Z), INSIDE], "speeds": [10.0, 5.0, 0.0], "lead": 30.0},
		{"free": "door"},
	]
	var depart := [
		{"wait": Vector2(20.0, 60.0), "need": "door"},
		{"go": [INSIDE, Vector3(SHED_AT.x, 0.0, TAXI_Z), Vector3(SHED_AT.x + 160.0, 0.0, TAXI_Z)], "speeds": [0.0, 5.0, 9.0], "lead": 30.0},
		{"free": "door"},
		{"go": [Vector3(SHED_AT.x + 160.0, 0.0, TAXI_Z), Vector3(ENTRY_X, 0.0, TAXI_Z), Vector3(ENTRY_X, 0.0, TAXI_Z - 20.0)],
			"speeds": [9.0, 5.0, 3.0], "lead": 16.0, "need": "runway"},
		{"go": [Vector3(ENTRY_X, 0.0, TAXI_Z - 20.0), Vector3(ENTRY_X, 0.0, z), Vector3(700.0, 0.0, z)], "speeds": [3.0, 5.0, 4.0], "lead": 26.0},
		{"go": [Vector3(700.0, 0.0, z), Vector3(40.0, 0.0, z), Vector3(-110.0, 0.0, z), Vector3(-300.0, 16.0, z)],
			"speeds": [4.0, 68.0, 75.0, 80.0], "lifts": [0.0, 0.0, 0.14, 0.13]},
		{"free": "runway"},
		{"go": [Vector3(-300.0, 16.0, z), Vector3(-700.0, 62.0, z), Vector3(-1300.0, 140.0, z), Vector3(-2200.0, 250.0, z)],
			"speeds": [80.0, 85.0, 90.0, 95.0], "lifts": [0.13, 0.1, 0.08, 0.06]},
	]
	_movers = [_mover(arrive), _mover(depart)]


## A transport on its round (`_build_movers`): {"node", "body", "gear", "steps", "step": the one it
## is at, "t": seconds left of a wait, "curve", "long", "keys": each point's [metres along it,
## metres a second, its nose's lift], "run": metres along, "speed", "yaw", "held": what it holds},
## out of sight, waiting to begin.
func _mover(steps: Array) -> Dictionary:
	var node := Node3D.new()
	var body := YardWheels.make("transport")
	node.add_child(body)
	var gear := YardWheels.make("transport_gear")
	node.add_child(gear)
	node.visible = false
	ground.add_child(node)
	ground.blink(YardWheels.TOP_BEACON, Color("ff2a1a"), 1.1, node, 0.3)
	for side in [-1.0, 1.0]:
		ground.blink(Vector3(side * YardWheels.WINGTIP.x, YardWheels.WINGTIP.y, YardWheels.WINGTIP.z + 0.6), Color("f4f8ff"), 1.3, node, 0.45)
	var lamp := QuadMesh.new()
	lamp.size = Vector2(7.0, 7.0)
	var mat := YardKit.own(YardKit.glow(Color(1.0, 0.95, 0.8, 0.3 + 0.6 * minf(1.0, ground.light("lamps"))), 2.6, true))
	mat.albedo_texture = YardKit.falloff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true   # seen coming in from well out, through the haze
	YardKit.part(node, lamp, mat, YardWheels.LANDING_LAMP, false)
	var first: Vector2 = steps[0]["wait"]
	return {"node": node, "body": body, "gear": gear, "steps": steps, "step": 0, "t": ground.rng.randf_range(0.0, first.x),
		"curve": null, "long": 0.0, "keys": [], "run": 0.0, "speed": 0.0, "yaw": 0.0, "held": []}


## A frame of a transport's round: on through the steps that take no time, as far as one that does.
func _tick_mover(m: Dictionary, delta: float) -> void:
	for _step in range(8):
		var s: Dictionary = (m["steps"] as Array)[int(m["step"])]
		if s.has("wait"):
			m["t"] = float(m["t"]) - delta
			if float(m["t"]) > 0.0 or not _take(m, str(s.get("need", ""))):
				return
		elif s.has("free"):
			_free(m, str(s["free"]))
		elif not _go(m, s, delta):
			return
		delta = 0.0
		_next_step(m)


## A transport on to its next step: out of sight for a wait, its way laid for a go.
func _next_step(m: Dictionary) -> void:
	var steps: Array = m["steps"]
	m["step"] = (int(m["step"]) + 1) % steps.size()
	var s: Dictionary = steps[int(m["step"])]
	if s.has("wait"):
		var w: Vector2 = s["wait"]
		m["t"] = 3.0 if ground.debug else ground.rng.randf_range(w.x, w.y)
		(m["node"] as Node3D).visible = false
	elif s.has("go"):
		_lay(m, s)


## The way of a go: a smooth path through its points, each corner rounded within its lead, and
## each point's speed and lift where the path passes it.
func _lay(m: Dictionary, s: Dictionary) -> void:
	var pts: Array = s["go"]
	var way: Array = [pts[0]]
	var lead := float(s.get("lead", 0.0))
	way.append_array(StagingGround.eased(pts[0], pts.slice(1), lead) if lead > 0.0 else pts.slice(1))
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	for i in range(way.size()):   # through each point along the line of its neighbours, no handle reaching past a third of its leg
		var at: Vector3 = way[i]
		var back: Vector3 = way[maxi(0, i - 1)]
		var on: Vector3 = way[mini(way.size() - 1, i + 1)]
		var lean := (on - back) / 6.0
		var dir := lean.normalized() if lean.length() > 0.001 else Vector3.ZERO
		curve.add_point(at, -dir * minf(lean.length(), at.distance_to(back) / 3.0), dir * minf(lean.length(), at.distance_to(on) / 3.0))
	var long := curve.get_baked_length()
	var speeds: Array = s["speeds"]
	var lifts: Array = s.get("lifts", [])
	var keys: Array = []
	for i in range(pts.size()):
		var along := 0.0 if i == 0 else (long if i == pts.size() - 1 else curve.get_closest_offset(pts[i]))
		keys.append([along, float(speeds[i]), float(lifts[i]) if i < lifts.size() else 0.0])
	m["curve"] = curve
	m["long"] = long
	m["keys"] = keys
	m["run"] = 0.0
	if not (m["node"] as Node3D).visible:   # one that shows comes on at its first point's speed
		m["speed"] = float(speeds[0])
	(m["node"] as Node3D).visible = true
	_place_mover(m)


## A frame of a go: on along its way at its speed, slowing to stop at its end for what it needs and
## does not yet hold. True once it is at the end, with nothing to wait for.
func _go(m: Dictionary, s: Dictionary, delta: float) -> bool:
	var long := float(m["long"])
	var run := float(m["run"])
	var speed := float(m["speed"])
	var want := maxf(CREEP, _key(m["keys"], run, 1))
	var need := str(s.get("need", ""))
	var waits := false
	if need != "" and not (m["held"] as Array).has(need) and long - run <= speed * speed / (2.0 * BRAKE_A) + 30.0:
		waits = not _take(m, need)
		if waits:
			want = minf(want, sqrt(2.0 * BRAKE_A * maxf(0.0, long - run - 0.5)))
	speed = move_toward(speed, want, PICK_UP * delta)
	m["speed"] = speed
	m["run"] = minf(long, run + speed * delta)
	_place_mover(m)
	if waits:
		return false
	return float(m["run"]) >= long


## What a go's `keys` give at `run` metres along: its speed (1), gathered or lost evenly between
## two points, or its nose's lift (2).
static func _key(keys: Array, run: float, i: int) -> float:
	for k in range(1, keys.size()):
		var a: Array = keys[k - 1]
		var b: Array = keys[k]
		if run <= float(b[0]) or k == keys.size() - 1:
			var u := clampf((run - float(a[0])) / maxf(0.01, float(b[0]) - float(a[0])), 0.0, 1.0)
			if i == 1:
				return sqrt(lerpf(float(a[1]) * float(a[1]), float(b[1]) * float(b[1]), u))
			return lerpf(float(a[i]), float(b[i]), u)
	return float(keys[0][i])


## A transport where its run has it: along its way, facing along it, its nose up by the way's climb
## and its lift (on the ground it rocks back on its aft wheels to lift it), its gear down until it
## is well up.
func _place_mover(m: Dictionary) -> void:
	var curve: Curve3D = m["curve"]
	var long := float(m["long"])
	var run := float(m["run"])
	var node: Node3D = m["node"]
	var at := curve.sample_baked(run, true)
	var ahead := curve.sample_baked(minf(long, run + 3.0), true) - curve.sample_baked(maxf(0.0, run - 3.0), true)
	var flat := Vector2(ahead.x, ahead.z).length()
	if flat > 0.1:
		m["yaw"] = atan2(-ahead.x, -ahead.z)
	var climb := atan2(ahead.y, flat) if flat > 0.1 else 0.0
	if at.y < 0.5:
		climb = maxf(0.0, climb)
	var pitch := climb + _key(m["keys"], run, 2)
	var low := clampf(1.0 - at.y / 8.0, 0.0, 1.0)
	at.y = maxf(0.0, at.y) + low * YardWheels.AFT_AXLE * sin(maxf(0.0, pitch))
	node.position = at
	node.rotation = Vector3(pitch, float(m["yaw"]), 0.0)
	(m["gear"] as Node3D).visible = at.y < 60.0


## Whether a transport holds `token` now, taking it where no other does; true for none.
func _take(m: Dictionary, token: String) -> bool:
	if token == "":
		return true
	var holder: Variant = _tokens.get(token)
	if holder != null and not is_same(holder, m):
		return false
	_tokens[token] = m
	if not (m["held"] as Array).has(token):
		(m["held"] as Array).append(token)
	return true


func _free(m: Dictionary, token: String) -> void:
	if is_same(_tokens.get(token), m):
		_tokens.erase(token)
	(m["held"] as Array).erase(token)


# ---------------------------------------------------------------- the crew and the wheels

func crew() -> void:
	var hands := ground.pace("hands")
	var wheels := ground.pace("wheels")
	ground.pair(FIRE_AT + Vector3(18.0, 0.0, -6.0), ["officer", "mechanic"])           # on the fire station's apron
	ground.pair(PAD + Vector3(-18.0, 0.0, 6.0), ["officer", "mechanic"])               # by the pad
	ground.pair(HANGAR_AT + Vector3(-6.0, 0.0, 30.0), ["mechanic", "loader"])          # by the Frames' hangar's door, clear of the lane
	ground.pair(TOWER_AT + Vector3(10.0, 0.0, -6.0), ["officer", "mechanic"])          # at the tower's foot
	ground.pair(FUEL + Vector3(60.0, 0.0, -30.0), ["mechanic", "loader"])              # by the fuel farm's rack
	var master := ground.tech("officer", DESK + Vector3(0.0, 0.0, 1.3))               # the loadmaster at the desk
	master.stand("slate")
	master.face(PARKED)
	# Cases carried off the ramp's foot to the pallets, and back for more.
	for k in range(2):
		ground.porter([RAMP + Vector3(0.0, 0.0, -1.6 + k * 3.2), PALLETS + Vector3(5.0, 0.0, -1.6 + k * 3.2)])
	# The line's officers, up and down behind the sites, and back.
	ground.walker("officer", Vector3(-40.0, 0.0, 18.0), [Vector3(-2.0 * PITCH - 6.0, 0.0, 18.0), Vector3(PITCH, 0.0, 18.0)])
	ground.walker("officer", Vector3(60.0, 0.0, 18.0), [Vector3(2.0 * PITCH + 8.0, 0.0, 18.0), Vector3(0.0, 0.0, 18.0)])
	var by_tower := Vector3(TOWER_AT.x + 20.0, 0.0, SERVICE_Z + 14.0)
	ground.walker("mechanic", Vector3(FIRE_AT.x + 30.0, 0.0, by_tower.z), [Vector3(FIRE_AT.x + 30.0, 0.0, by_tower.z), by_tower, PAD + Vector3(-16.0, 0.0, -8.0), by_tower])   # between the fire station and the pad, past the tower
	if hands > 2.0:   # at a rush: more of the crew about
		ground.pair(PALLETS + Vector3(-18.0, 0.0, -10.0), ["loader", "officer"])
		ground.walker("loader", PALLETS + Vector3(4.0, 0.0, -18.0), [PALLETS + Vector3(4.0, 0.0, -18.0), Vector3(PARKED.x + 44.0, 0.0, PALLETS.z - 18.0)])   # under the parked transport's wing to its nose
		ground.pair(Vector3(0.0, 0.0, 24.0), ["mechanic", "loader"])
	# The tugs: cases from the pallets south to the road behind the line and west along its north
	# side to the first site, up its west flank to set cases down by it, across and back down to
	# the road, east along its south side and north to the pallets again, stopping at the pallets,
	# behind the first site, by its flank and at the turn onto the road. The flank's lane runs
	# between the work stand and the Frame, under the person's lens.
	var up := -2.0 * PITCH - StagingGround.SITE.x * 0.5 - 5.0   # clear of the first site's room
	var down := up - 7.0
	var loop := [Vector3(PALLETS.x + 6.0, 0.0, -20.0), Vector3(PALLETS.x + 6.0, 0.0, APRON_Z - 2.2), Vector3(-2.0 * PITCH - 6.0, 0.0, APRON_Z - 2.2),
		Vector3(up, 0.0, APRON_Z - 2.2), Vector3(up, 0.0, 6.0), Vector3(down, 0.0, 6.0), Vector3(down, 0.0, APRON_Z + 2.2),
		Vector3(PALLETS.x - 18.0, 0.0, APRON_Z + 2.2), Vector3(PALLETS.x - 18.0, 0.0, -20.0), Vector3(PALLETS.x - 6.0, 0.0, -20.0)]
	ground.drive(ground.motor("tug"), loop, 3.2, Vector2(3.0, 9.0), [YardWheels.make("trailer_crates"), YardWheels.make("trailer_drums")])
	ground.drive(ground.motor("tug"), loop, 2.8, Vector2(4.0, 10.0), [YardWheels.make("trailer_crates")], 2)
	ground.drive(ground.motor("tug"), loop, 3.0, Vector2(4.0, 12.0), [YardWheels.make("trailer_drums")], 6)
	if wheels > 2.0:
		ground.drive(ground.motor("tug"), loop, 3.1, Vector2(3.0, 9.0), [YardWheels.make("trailer_drums"), YardWheels.make("trailer_crates")], 8)
	# A forklift at the ramp's foot, between it and the pallets.
	ground.drive(ground.motor("forklift"), [PALLETS + Vector3(14.0, 0.0, 6.0), RAMP + Vector3(-4.0, 0.0, 6.0), RAMP + Vector3(-4.0, 0.0, 9.0), PALLETS + Vector3(14.0, 0.0, 9.0)], 2.2, Vector2(5.0, 12.0))
	# The bowser: from its bay under the fuel farm's rack along the service road to the parked
	# transport's wing, and back, giving way where it turns off the road.
	var east := Vector3(PARKED.x + 8.0, 0.0, SERVICE_Z + 2.0)
	var bay := FUEL + Vector3(46.0, 0.0, -20.0)
	ground.drive(YardWheels.make("lorry_tank"), [bay, Vector3(bay.x, 0.0, SERVICE_Z + 2.0), east, Vector3(east.x, 0.0, 10.0),
		Vector3(east.x - 4.4, 0.0, 10.0), Vector3(east.x - 4.4, 0.0, SERVICE_Z - 2.0), Vector3(bay.x - 4.0, 0.0, SERVICE_Z - 2.0), Vector3(bay.x - 4.0, 0.0, bay.z)], 4.0, Vector2(8.0, 20.0))
	# A van between the tower and the cargo shed's door along the service road, and a car with it at a rush.
	var run := [Vector3(TOWER_AT.x + 30.0, 0.0, SERVICE_Z + 2.0), Vector3(CARGO_AT.x - 5.0, 0.0, SERVICE_Z + 2.0), Vector3(CARGO_AT.x - 5.0, 0.0, CARGO_AT.z - 8.0),
		Vector3(CARGO_AT.x + 1.0, 0.0, CARGO_AT.z - 8.0), Vector3(CARGO_AT.x + 1.0, 0.0, SERVICE_Z - 2.0), Vector3(TOWER_AT.x + 30.0, 0.0, SERVICE_Z - 2.0)]
	ground.drive(YardWheels.make("van"), run, 6.0, Vector2(6.0, 16.0), [], 2)
	if wheels > 2.0:
		ground.drive(YardWheels.make("car_white"), run, 7.0, Vector2(5.0, 14.0), [], 5)
	# The roads outside the wire: lorries and cars both ways along the south road, and along the north road past the runway.
	for k in range(2):
		var line: Array = []
		for kind in (["lorry_tilt", "car_grey", "car_white", "lorry_tank"] if k == 0 else ["car_blue", "van", "lorry_tilt"]):
			var v := YardWheels.make(kind)
			ground.flare(v, Vector3(0.0, 1.2, -2.4), 3.0)
			line.append(v)
		var lane := ROAD_Z + (2.0 if k == 0 else -2.0)
		var ends := [Vector3(-1200.0, 0.0, lane), Vector3(1200.0, 0.0, lane)]
		if k == 1:
			ends.reverse()
		ground.traffic(line, ends, 12.0, Vector2(6.0, 18.0) if wheels > 2.0 else Vector2(10.0, 26.0), 24.0)
	var far: Array = []
	for kind in ["lorry_tilt", "lorry_tilt", "lorry_tank"]:
		var v := YardWheels.make(kind)
		ground.flare(v, Vector3(0.0, 1.45, -3.75), 3.0)
		far.append(v)
	ground.traffic(far, [Vector3(1200.0, 0.0, NORTH_ROAD_Z + 2.0), Vector3(-1200.0, 0.0, NORTH_ROAD_Z + 2.0)], 9.0, Vector2(12.0, 30.0), 16.0)


func tick(delta: float) -> void:
	_clock += delta
	for k in range(_socks.size()):
		var t := _clock + k * 3.7
		(_socks[k] as Node3D).rotation = Vector3(0.2 + 0.07 * sin(t * 1.7), 1.16 + 0.25 * sin(t * 0.5) + 0.08 * sin(t * 2.9), 0.0)
	if _beacon != null:
		_beacon.rotation.y = _clock * TAU / 5.0
	for k in range(_rabbit.size()):   # the flashers run in toward the threshold twice a second
		(_rabbit[k] as Node3D).visible = absf(fmod(_clock * 2.0, 1.0) * 1.4 - float(k) / _rabbit.size()) < 0.06
	for m in _movers:
		_tick_mover(m, delta)
